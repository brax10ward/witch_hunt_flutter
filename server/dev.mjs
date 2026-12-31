// Runs worker.js on this computer, for trying things out and for the tests.
// It imitates the few parts of Cloudflare that the worker uses.
//
//   node server/dev.mjs [port] [folder with the built web app]
//
// Needs Node 22 and the "ws" package (set WS to its folder if it isn't found).
import { createReadStream, existsSync, statSync } from 'node:fs';
import { createServer } from 'node:http';
import { createRequire } from 'node:module';
import { extname, join, normalize } from 'node:path';

const { WebSocketServer } = createRequire(import.meta.url)(process.env.WS ?? 'ws');
const port = Number(process.argv[2] ?? 8787);
const folder = process.argv[3];

class FakeSocket {
  readyState = 1;
  sendQueue = [];
  accept() {}
  serializeAttachment(value) { this.attachment = structuredClone(value); }
  deserializeAttachment() { return this.attachment; }
  send(text) { this.real ? this.real.send(text) : this.sendQueue.push(text); }
  close(code, reason) {
    if (this.readyState !== 1) return;
    this.readyState = 2;
    this.closing = [code, reason];
    this.real?.close(code, reason);
  }
  connect(real, table) {
    this.real = real;
    for (const text of this.sendQueue.splice(0)) real.send(text);
    if (this.closing) return real.close(...this.closing);
    real.on('message', (data, isBinary) => {
      if (String(data) === 'ping') return real.send('pong');
      table.webSocketMessage(this, isBinary ? data : String(data));
    });
    real.on('close', (code) => {
      this.readyState = 3;
      table.state.remove(this);
      table.webSocketClose(this, code);
    });
  }
}
globalThis.WebSocketPair = class { constructor() { this[0] = {}; this[1] = new FakeSocket(); this[0].server = this[1]; } };
globalThis.WebSocketRequestResponsePair = class {};
const RealResponse = globalThis.Response;
globalThis.Response = class extends RealResponse {
  constructor(body, init = {}) {
    super(body, init.status === 101 ? { ...init, status: 200 } : init);
    this.webSocket = init.webSocket;
  }
};

const { default: worker, Table } = await import('./worker.js');

class FakeState {
  data = new Map();
  accepted = [];
  storage = {
    get: async (key) => this.data.get(key),
    put: async (key, value) => void this.data.set(key, value),
    deleteAll: async () => this.data.clear(),
    setAlarm: async () => {},
    deleteAlarm: async () => {},
  };
  setWebSocketAutoResponse() {}
  acceptWebSocket(socket, tags) { this.accepted.push({ socket, tags }); }
  getWebSockets(tag) { return this.accepted.filter((each) => !tag || each.tags.includes(tag)).map((each) => each.socket); }
  remove(socket) { this.accepted = this.accepted.filter((each) => each.socket !== socket); }
}
const tables = new Map();
const env = {
  ORIGINS: process.env.ORIGINS ?? '',
  TABLES: {
    idFromName: (name) => name,
    get: (name) => {
      if (!tables.has(name)) tables.set(name, new Table(new FakeState()));
      const table = tables.get(name);
      return { fetch: async (request, init) => Object.assign(await table.fetch(new Request(request, init)), { table }) };
    },
  },
};

const TYPES = { '.html': 'text/html', '.js': 'text/javascript', '.json': 'application/json', '.wasm': 'application/wasm', '.png': 'image/png', '.webp': 'image/webp', '.mp3': 'audio/mpeg' };
const asRequest = (req) => new Request(`http://${req.headers.host}${req.url}`, { method: req.method, headers: req.headers });

const http = createServer(async (req, res) => {
  const path = new URL(req.url, 'http://x').pathname;
  if (path.startsWith('/tables') || /^\/[A-Za-z]{5}$/.test(path)) {
    const response = await worker.fetch(asRequest(req), env);
    res.writeHead(response.status, Object.fromEntries(response.headers));
    return res.end(Buffer.from(await response.arrayBuffer()));
  }
  let file = folder && join(folder, normalize(decodeURIComponent(path)));
  if (file && existsSync(file) && statSync(file).isDirectory()) file = join(file, 'index.html');
  if (!file || !existsSync(file)) return res.writeHead(404).end('not found');
  res.writeHead(200, { 'content-type': TYPES[extname(file)] ?? 'application/octet-stream', 'cache-control': 'no-cache' });
  createReadStream(file).pipe(res);
});
const sockets = new WebSocketServer({ noServer: true });
http.on('upgrade', async (req, socket, head) => {
  const response = await worker.fetch(asRequest(req), env);
  if (!response.webSocket) return socket.end(`HTTP/1.1 ${response.status} Refused\r\nconnection: close\r\n\r\n`);
  sockets.handleUpgrade(req, socket, head, (real) => response.webSocket.server.connect(real, response.table));
});
http.listen(port, () => console.log(`http://127.0.0.1:${port}`));
