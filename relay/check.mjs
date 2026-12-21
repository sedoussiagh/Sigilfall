// Checks a relay, here or online. Usage: node relay/check.mjs [ws://127.0.0.1:8787]
import assert from 'node:assert/strict';

const URL_ = process.argv[2] ?? 'ws://127.0.0.1:8787';

function open(path) {
  const socket = new WebSocket(URL_ + path);
  const inbox = [], waiting = [];
  socket.onmessage = (e) => (waiting.shift() ?? ((m) => inbox.push(m)))(e.data);
  return {
    socket,
    next: () => inbox.length ? Promise.resolve(inbox.shift()) : new Promise((ok) => waiting.push(ok)),
    closed: new Promise((ok) => { socket.onclose = (e) => ok(e.code); }),
    opened: new Promise((ok) => { socket.onopen = ok; }),
  };
}

// Kept (not unref): an open socket alone did not always keep Node waiting.
setTimeout(() => { console.error('Too slow'); process.exit(1); }, 30_000);

const host = open('/host');
const { type, code } = JSON.parse(await host.next());
assert.equal(type, 'code');
assert.match(code, /^[A-Z2-9]{5}$/);

assert.equal(await open('/join/AAAAA').closed, 4404, 'unknown room');
assert.equal(await open('/join/..').closed, 4404, 'not a code');

const guest = open(`/join/${code.toLowerCase()}`);
assert.equal(await guest.next(), '{"type":"joined"}');
assert.equal(await host.next(), '{"type":"joined"}');
assert.equal(await open(`/join/${code}`).closed, 4404, 'room full');

const start = performance.now();
guest.socket.send('é1');
host.socket.send('2');
assert.deepEqual([await host.next(), await guest.next()], ['é1', '2']);
console.log(`message: ${Math.round(performance.now() - start)} ms`);

guest.socket.close();
assert.equal(await host.closed, 4001, 'the other player left');
assert.equal(await open(`/join/${code}`).closed, 4404, 'the room is gone');

const loud = open('/host');
await loud.next();
loud.socket.send('x'.repeat(5000));
assert.equal(await loud.closed, 4008, 'too long');

// The plaza (docs/09 §11).
const json = async (peer) => JSON.parse(await peer.next());
const say = (peer, message) => peer.socket.send(typeof message === 'string' ? message : JSON.stringify(message));
const version = `check_${Date.now()}`;
const ana = open(`/plaza/${version}`);
await ana.opened;
say(ana, { type: 'move', x: 1, y: 1 });
say(ana, { type: 'enter', name: 'Ana', hero: 'pyra', x: 3, y: 4 });
const welcome = await json(ana);
assert.equal(welcome.type, 'welcome', 'moving before entering is ignored');
assert.deepEqual(welcome.players, []);
const bo = open(`/plaza/${version}`);
await bo.opened;
say(bo, { type: 'enter', name: '<b>', hero: 'kael', x: 1, y: 1 });
say(bo, { type: 'enter', name: 'Boris', hero: 'kael', x: 99, y: 1 });
say(bo, { type: 'enter', name: 'Boris', hero: 'kael', x: 5, y: 6 });
const seen = await json(bo);
assert.deepEqual(seen.players, [{ id: welcome.id, name: 'Ana', hero: 'pyra', x: 3, y: 4, busy: false }], 'bad names and tiles refused');
assert.deepEqual(await json(ana), { type: 'came', player: { id: seen.id, name: 'Boris', hero: 'kael', x: 5, y: 6, busy: false } });
say(bo, { type: 'say', text: 'Salut 👋' });
say(bo, { type: 'say', text: 'too soon' });
say(bo, { type: 'say', text: 'x'.repeat(121) });
say(bo, { type: 'move', x: 7, y: 2 });
assert.deepEqual(await json(ana), { type: 'said', id: seen.id, text: 'Salut 👋' }, 'one line per second, 120 letters at most');
assert.deepEqual(await json(ana), { type: 'moved', id: seen.id, x: 7, y: 2 });
say(ana, { type: 'challenge', to: seen.id });
assert.deepEqual(await json(bo), { type: 'challenge', from: welcome.id });
say(bo, { type: 'answer', to: welcome.id, yes: true });
assert.deepEqual(await json(ana), { type: 'answer', from: seen.id, yes: true });
say(ana, { type: 'code', to: seen.id, code: 'bad' });
say(ana, { type: 'code', to: seen.id, code: 'K7QFM' });
assert.deepEqual(await json(bo), { type: 'code', from: welcome.id, code: 'K7QFM' }, 'bad code dropped');
say(bo, { type: 'busy', busy: true });
assert.deepEqual(await json(ana), { type: 'busy', id: seen.id, busy: true });
say(ana, { type: 'challenge', to: seen.id });
say(ana, 'not json');
say(ana, { type: 'move', x: 0, y: 0 });
assert.equal((await json(bo)).type, 'moved', 'no challenge to a busy player');
say(ana, { type: 'beat' });
assert.equal(await ana.next(), '{"type":"beat"}');
bo.socket.close();
assert.deepEqual(await json(ana), { type: 'left', id: seen.id });
assert.equal(await open('/plaza/a b').closed, 4404, 'not a version');
ana.socket.close();
console.log('Relay OK');
process.exit(0);
