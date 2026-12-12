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
  };
}

setTimeout(() => { console.error('Too slow'); process.exit(1); }, 30_000).unref();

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
console.log('Relay OK');
process.exit(0);
