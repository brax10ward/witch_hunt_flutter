// Tests worker.js through dev.mjs: node server/test.mjs [port]
import assert from 'node:assert/strict';

const base = `http://127.0.0.1:${process.argv[2] ?? 8787}`;
const { WebSocket: Ws } = await import('node:module').then((m) => m.createRequire(import.meta.url)(process.env.WS ?? 'ws'));
const wait = (ms) => new Promise((done) => setTimeout(done, ms));
const guestId = (n) => `guest-${n}-`.padEnd(20, 'x');

async function open(origin = base) {
  const response = await fetch(`${base}/tables`, { method: 'POST', headers: { origin } });
  return { status: response.status, ...(await response.json()) };
}
async function join(code, query, origin = base) {
  const socket = new Ws(`${base.replace('http', 'ws')}/tables/${code}?${query}`, { origin });
  const phone = { got: [], closed: null, send: (m) => socket.send(typeof m === 'string' ? m : JSON.stringify(m)), leave: () => socket.close() };
  socket.on('message', (data) => phone.got.push(String(data) === 'pong' ? 'pong' : JSON.parse(data)));
  socket.on('close', (code, reason) => (phone.closed = [code, String(reason)]));
  socket.on('error', (error) => (phone.error = error.message));
  await wait(60);
  phone.take = async () => { await wait(40); return phone.got.splice(0); };
  return phone;
}
const tests = {
  async 'guests see what the host shows, even if they come late'() {
    const { code, key } = await open();
    assert.match(code, /^[B-DF-HJ-NPR-TV-XZ]{5}$/);
    const host = await join(code, `key=${key}`);
    const early = await join(code, `guest=${guestId(1)}`);
    await early.take();
    host.send({ t: 'show', s: { n: 1 } });
    assert.deepEqual(await early.take(), [{ t: 'show', s: { n: 1 } }]);
    const late = await join(code, `guest=${guestId(2)}`);
    assert.deepEqual(await late.take(), [{ t: 'host', on: true }, { t: 'show', s: { n: 1 } }]);
    assert.deepEqual((await host.take()).at(-1), { t: 'guests', ids: [guestId(1), guestId(2)] });
  },
  async 'taps go to the host only, with the real sender'() {
    const { code, key } = await open();
    const host = await join(code, `key=${key}`), a = await join(code, `guest=${guestId(1)}`), b = await join(code, `guest=${guestId(2)}`);
    await Promise.all([host.take(), a.take(), b.take()]);
    a.send({ t: 'do', from: guestId(2), a: { pick: 3 } });
    assert.deepEqual(await host.take(), [{ t: 'do', from: guestId(1), a: { pick: 3 } }]);
    assert.deepEqual(await b.take(), []);
    host.send({ t: 'tell', to: guestId(2), m: 'hello' });
    assert.deepEqual(await b.take(), [{ t: 'told', m: 'hello' }]);
    assert.deepEqual(await a.take(), []);
    host.send({ t: 'all', m: 'everyone' });
    assert.deepEqual([...(await a.take()), ...(await b.take())], [{ t: 'told', m: 'everyone' }, { t: 'told', m: 'everyone' }]);
    assert.deepEqual(await (await join(code, `guest=${guestId(3)}`)).take(), [{ t: 'host', on: true }], 'not kept for later');
  },
  async 'a guest cannot act as the host'() {
    const { code, key } = await open();
    const host = await join(code, `key=${key}`), a = await join(code, `guest=${guestId(1)}`), b = await join(code, `guest=${guestId(2)}`);
    await Promise.all([a.take(), b.take()]);
    a.send({ t: 'show', s: 'fake' }); a.send({ t: 'tell', to: guestId(2), m: 'fake' }); a.send({ t: 'all', m: 'fake' }); a.send({ t: 'close' }); a.send('not json');
    assert.deepEqual(await b.take(), []);
    assert.equal(host.closed, null);
    assert.deepEqual((await join(code, 'key=wrong')).closed, [4000, 'wrong key']);
    assert.deepEqual((await join(code, 'guest=short')).closed, [4000, 'bad guest']);
  },
  async 'phones hear when the host leaves and comes back'() {
    const { code, key } = await open();
    const host = await join(code, `key=${key}`), a = await join(code, `guest=${guestId(1)}`);
    await a.take(); host.leave();
    assert.deepEqual(await a.take(), [{ t: 'host', on: false }]);
    const again = await join(code, `key=${key}`);
    assert.deepEqual(await a.take(), [{ t: 'host', on: true }]);
    a.leave();
    assert.deepEqual((await again.take()).at(-1), { t: 'guests', ids: [] });
  },
  async 'a phone that reconnects replaces itself'() {
    const { code, key } = await open();
    const host = await join(code, `key=${key}`), a = await join(code, `guest=${guestId(1)}`);
    const again = await join(code, `guest=${guestId(1)}`);
    assert.deepEqual(a.closed, [4001, 'replaced']);
    assert.deepEqual((await host.take()).at(-1), { t: 'guests', ids: [guestId(1)] });
    assert.equal(again.closed, null);
  },
  async 'a closed table is gone'() {
    const { code, key } = await open();
    const host = await join(code, `key=${key}`), a = await join(code, `guest=${guestId(1)}`);
    host.send({ t: 'close' }); await wait(60);
    assert.deepEqual(a.closed, [4002, 'closed']);
    assert.deepEqual((await join(code, `guest=${guestId(1)}`)).closed, [4000, 'no such table']);
    assert.deepEqual((await join('BBBBB', `guest=${guestId(1)}`)).closed, [4000, 'no such table']);
  },
  async 'other sites are turned away'() {
    assert.equal((await open('https://elsewhere.example')).status, 403);
    const { code } = await open();
    assert.match((await join(code, `guest=${guestId(1)}`, 'https://elsewhere.example')).error, /403/);
  },
  async 'a table holds sixteen guests, and floods are cut off'() {
    const { code, key } = await open();
    const host = await join(code, `key=${key}`);
    const guests = await Promise.all(Array.from({ length: 16 }, (_, n) => join(code, `guest=${guestId(n)}`)));
    assert.ok(guests.every((g) => g.closed === null));
    assert.deepEqual((await join(code, `guest=${guestId(99)}`)).closed, [4000, 'full']);
    for (let n = 0; n < 70; n++) guests[0].send({ t: 'do', a: n });
    await wait(80);
    assert.deepEqual(guests[0].closed, [4008, 'too much']);
    guests[1].send({ t: 'do', a: 'x'.repeat(17000) }); await wait(60);
    assert.deepEqual(guests[1].closed, [4008, 'too much']);
    guests[2].send('ping');
    assert.ok((await guests[2].take()).includes('pong'));
    assert.equal(host.closed, null);
  },
};
tests['the short address leads to the join page'] = async () => {
  const response = await fetch(`${base}/bcdfg`, { redirect: 'manual' });
  assert.equal(response.headers.get('location'), `${base}/#/join/BCDFG`);
};
let failed = 0;
for (const [name, test] of Object.entries(tests)) {
  try { await test(); console.log('ok   ', name); } catch (error) { failed++; console.log('FAILED', name, '\n', error.message); }
}
process.exit(failed ? 1 : 0);
