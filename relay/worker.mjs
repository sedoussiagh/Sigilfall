// Passes messages between two players who are not on the same network (docs/09 §10).
//   GET /host        opens a room, answers {"type":"code","code":"K7QFM"}
//   GET /join/K7QFM  enters it; both then receive {"type":"joined"}
// After that, what one player sends goes to the other as it is. Nothing is stored or logged.
import { DurableObject } from 'cloudflare:workers';

// No 0/O, 1/I/L: a code is often read aloud.
const LETTERS = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';
const CODE = new RegExp(`^[${LETTERS}]{5}$`);
const WAIT_MS = 30 * 60 * 1000;
const MAX_LENGTH = 4096;
const MAX_PER_10_S = 200;
// Reasons for closing, known by game/net/match_link.gd.
const LEFT = 4001, TOO_LATE = 4002, NO_ROOM = 4404, ABUSE = 4008;

const newCode = () => [...crypto.getRandomValues(new Uint32Array(5))].map((n) => LETTERS[n % LETTERS.length]).join('');

export default {
  async fetch(request, env) {
    if (request.headers.get('Upgrade') !== 'websocket') return new Response('Sigilfall relay\n');
    const path = new URL(request.url).pathname;
    if (path === '/host') {
      for (let i = 0; i < 5; i++) {
        const code = newCode();
        const answer = await env.ROOMS.getByName(code).fetch(new Request(`https://room/host/${code}`, request));
        if (answer.status !== 409) return answer;
      }
      return new Response('No free room', { status: 503 });
    }
    const code = path.match(/^\/join\/(\w+)$/)?.[1].toUpperCase();
    if (!code || !CODE.test(code)) return refuse();
    return env.ROOMS.getByName(code).fetch(new Request(`https://room/join/${code}`, request));
  },
};

/** The game can't read the status of a refused connection: accept it, then close it with a reason. */
function refuse() {
  const [client, server] = Object.values(new WebSocketPair());
  server.accept();
  server.close(NO_ROOM, 'No such room');
  return new Response(null, { status: 101, webSocket: client });
}

export class Room extends DurableObject {
  count = 0;
  since = 0;

  async fetch(request) {
    const [, role, code] = new URL(request.url).pathname.split('/');
    const players = this.ctx.getWebSockets();
    if (role === 'host' && players.length > 0) return new Response('Taken', { status: 409 });
    if (role === 'join' && players.length !== 1) return refuse();
    const [client, server] = Object.values(new WebSocketPair());
    this.ctx.acceptWebSocket(server);
    if (role === 'host') {
      await this.ctx.storage.setAlarm(Date.now() + WAIT_MS);
      server.send(JSON.stringify({ type: 'code', code }));
    } else {
      await this.ctx.storage.deleteAlarm();
      for (const player of [...players, server]) player.send('{"type":"joined"}');
    }
    return new Response(null, { status: 101, webSocket: client });
  }

  webSocketMessage(from, message) {
    if (Date.now() - this.since > 10_000) [this.since, this.count] = [Date.now(), 0];
    if (typeof message !== 'string' || message.length > MAX_LENGTH || ++this.count > MAX_PER_10_S) return this.empty(ABUSE);
    for (const player of this.ctx.getWebSockets()) if (player !== from) player.send(message);
  }

  webSocketClose(from) { this.empty(LEFT, from); }
  webSocketError(from) { this.empty(LEFT, from); }

  /** Nobody joined in time. */
  alarm() { this.empty(TOO_LATE); }

  empty(reason) {
    for (const player of this.ctx.getWebSockets()) try { player.close(reason); } catch { /* already closed */ }
  }
}
