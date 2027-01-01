// Keeps the phones around a table in sync. Runs on Cloudflare Workers.
//
// The phone that opened the table (the host) runs the game. This only passes
// messages along: what the host shows goes to every guest, and what guests tap
// goes to the host. It knows nothing about the rules.
//
//   POST /tables             opens a table: {code, key}
//   GET  /tables/CODE        joins it over a WebSocket, as the host with
//                            ?key=KEY or as a guest with ?guest=ID
//   GET  /CODE               is the short address people type to join

const LETTERS = 'BCDFGHJKLMNPRSTVWXZ'; // No vowels, so no words by accident. No Q: it's hard to read.
const CODE = /^[B-DF-HJ-NPR-TV-XZ]{5}$/;
const GUEST = /^[A-Za-z0-9_-]{16,40}$/;

const MAX_GUESTS = 16;
const MAX_BYTES = 16 * 1024;
const MAX_MESSAGES = 60; // From one phone, in ten seconds.
const HOURS_KEPT = 12;

const json = (value, status = 200) =>
  new Response(JSON.stringify(value), {
    status,
    headers: { 'content-type': 'application/json', 'cache-control': 'no-store' },
  });

function randomText(length, letters) {
  const bytes = crypto.getRandomValues(new Uint8Array(length));
  return Array.from(bytes, (byte) => letters[byte % letters.length]).join('');
}

// Cloudflare adds a script to pages unless they say no-transform. The offline
// copy checks every file, so it would refuse a page that isn't as it was built.
function unchanged(response) {
  const copy = new Response(response.body, response);
  copy.headers.set('cache-control', `${response.headers.get('cache-control') ?? 'no-cache'}, no-transform`);
  return copy;
}

export default {
  async fetch(request, env) {
    const url = new URL(request.url);
    // Working offline and keeping the screen on need a secure page. Only
    // Cloudflare sets cf, so this leaves dev.mjs alone.
    if (request.cf && url.protocol === 'http:') {
      url.protocol = 'https:';
      return Response.redirect(url.href, 301);
    }
    const [, root, code, ...rest] = url.pathname.split('/');
    if (request.method === 'GET' && code === undefined && CODE.test(root.toUpperCase())) {
      return Response.redirect(`${url.origin}/#/join/${root.toUpperCase()}`, 302);
    }
    if (root !== 'tables') return env.ASSETS ? unchanged(await env.ASSETS.fetch(request)) : json({ error: 'not found' }, 404);

    // Only this site's own pages may open and join tables.
    const origin = request.headers.get('origin');
    if (origin !== url.origin && !(env.ORIGINS ?? '').split(' ').includes(origin)) {
      return json({ error: 'wrong site' }, 403);
    }

    if (!code && request.method === 'POST') {
      for (let attempt = 0; attempt < 5; attempt++) {
        const name = randomText(5, LETTERS);
        const key = randomText(32, 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz012345');
        const room = env.TABLES.get(env.TABLES.idFromName(name));
        const opened = await room.fetch('https://table/open', { method: 'POST', body: key });
        if (opened.ok) return json({ code: name, key }, 201);
      }
      return json({ error: 'busy' }, 503);
    }

    if (code && CODE.test(code) && rest.length === 0 && request.method === 'GET') {
      if (request.headers.get('upgrade')?.toLowerCase() !== 'websocket') return json({ error: 'expected a websocket' }, 426);
      return env.TABLES.get(env.TABLES.idFromName(code)).fetch(request);
    }
    return json({ error: 'not found' }, 404);
  },
};

// One table. Cloudflare puts it to sleep between messages, so anything that
// must last is in storage or attached to a phone's connection.
export class Table {
  constructor(state) {
    this.state = state;
    this.counts = new Map();
    // Answers "are you there?" without waking up.
    state.setWebSocketAutoResponse(new WebSocketRequestResponsePair('ping', 'pong'));
  }

  async fetch(request) {
    const url = new URL(request.url);

    if (url.pathname === '/open') {
      if (await this.state.storage.get('key')) return json({ error: 'taken' }, 409);
      await this.state.storage.put('key', await request.text());
      await this.keepAlive();
      return json({}, 201);
    }

    const [mine, theirs] = Object.values(new WebSocketPair());
    const reject = (reason) => {
      // A refusal has to be a real connection, or the page can't read why.
      theirs.accept();
      theirs.close(4000, reason);
      return new Response(null, { status: 101, webSocket: mine });
    };

    const key = await this.state.storage.get('key');
    if (!key) return reject('no such table');

    const guest = url.searchParams.get('guest');
    if (guest === null) {
      if (url.searchParams.get('key') !== key) return reject('wrong key');
      for (const old of this.sockets('host')) old.close(4001, 'replaced');
      this.state.acceptWebSocket(theirs, ['host']);
      theirs.serializeAttachment({ host: true });
      this.tellGuests({ t: 'host', on: true });
      this.send(theirs, { t: 'guests', ids: this.guestIds() });
    } else {
      if (!GUEST.test(guest)) return reject('bad guest');
      for (const old of this.sockets(`guest:${guest}`)) old.close(4001, 'replaced');
      if (this.guestIds(guest).length >= MAX_GUESTS) return reject('full');
      this.state.acceptWebSocket(theirs, ['guest', `guest:${guest}`]);
      theirs.serializeAttachment({ guest });
      this.send(theirs, { t: 'host', on: this.sockets('host').length > 0 });
      const shown = await this.state.storage.get('shown');
      if (shown) theirs.send(shown);
      this.tellHost({ t: 'guests', ids: this.guestIds() });
    }
    await this.keepAlive();
    return new Response(null, { status: 101, webSocket: mine });
  }

  async webSocketMessage(socket, text) {
    if (typeof text !== 'string' || text.length > MAX_BYTES || this.isTooFast(socket)) {
      socket.close(4008, 'too much');
      return;
    }
    let message;
    try {
      message = JSON.parse(text);
    } catch {
      return;
    }
    const { host, guest } = socket.deserializeAttachment() ?? {};

    if (host && message?.t === 'show') {
      // Kept for phones that join later.
      await this.state.storage.put('shown', text);
      for (const each of this.sockets('guest')) this.sendText(each, text);
    } else if (host && message?.t === 'tell') {
      for (const each of this.sockets(`guest:${message.to}`)) this.send(each, { t: 'told', m: message.m });
    } else if (host && message?.t === 'all') {
      // Only for phones that are here now, like a line being said.
      this.tellGuests({ t: 'told', m: message.m });
    } else if (host && message?.t === 'close') {
      for (const each of this.state.getWebSockets()) each.close(4002, 'closed');
      await this.state.storage.deleteAlarm();
      await this.state.storage.deleteAll();
    } else if (guest && message?.t === 'do') {
      this.tellHost({ t: 'do', from: guest, a: message.a });
    }
  }

  webSocketClose(socket, code) {
    this.left(socket);
    // Only these codes can be sent back; others just describe a close.
    try {
      socket.close(code === 1000 || code >= 3000 ? code : 1000);
    } catch {
      // Cloudflare already answered for us.
    }
  }

  webSocketError(socket) {
    this.left(socket);
  }

  left(socket) {
    this.counts.delete(socket);
    const { host } = socket.deserializeAttachment() ?? {};
    if (host) {
      if (this.sockets('host', socket).length === 0) this.tellGuests({ t: 'host', on: false });
    } else {
      this.tellHost({ t: 'guests', ids: this.guestIds(null, socket) });
    }
  }

  // Forgets the table when nobody has been at it for a while.
  async alarm() {
    if (this.state.getWebSockets().length > 0) await this.keepAlive();
    else await this.state.storage.deleteAll();
  }

  keepAlive() {
    return this.state.storage.setAlarm(Date.now() + HOURS_KEPT * 3600 * 1000);
  }

  sockets(tag, except) {
    return this.state.getWebSockets(tag).filter((each) => each !== except && each.readyState === 1);
  }

  guestIds(besides = null, except) {
    const ids = this.sockets('guest', except).map((each) => each.deserializeAttachment()?.guest);
    return [...new Set(ids)].filter((id) => id && id !== besides);
  }

  tellHost(message) {
    for (const each of this.sockets('host')) this.send(each, message);
  }

  tellGuests(message) {
    for (const each of this.sockets('guest')) this.send(each, message);
  }

  send(socket, message) {
    this.sendText(socket, JSON.stringify(message));
  }

  sendText(socket, text) {
    try {
      socket.send(text);
    } catch {
      // It just left. webSocketClose tells everyone.
    }
  }

  isTooFast(socket) {
    const now = Date.now();
    let count = this.counts.get(socket);
    if (!count || now - count.since > 10000) this.counts.set(socket, (count = { since: now, n: 0 }));
    return ++count.n > MAX_MESSAGES;
  }
}
