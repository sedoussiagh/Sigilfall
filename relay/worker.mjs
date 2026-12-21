// Passes messages between two players who are not on the same network (docs/09 §10).
//   GET /host        opens a room, answers {"type":"code","code":"K7QFM"}
//   GET /join/K7QFM  enters it; both then receive {"type":"joined"}
// After that, what one player sends goes to the other as it is. Nothing is stored or logged.
//   GET /plaza/0_4_1  enters the plaza of that game version (class Plaza below)
import { DurableObject } from 'cloudflare:workers';

// No 0/O, 1/I/L: a code is often read aloud.
const LETTERS = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';
const CODE = new RegExp(`^[${LETTERS}]{5}$`);
const WAIT_MS = 30 * 60 * 1000;
const MAX_LENGTH = 4096;
const MAX_PER_10_S = 200;
// Reasons for closing, known by game/net/match_link.gd.
const LEFT = 4001, TOO_LATE = 4002, NO_ROOM = 4404, ABUSE = 4008, FULL = 4009;
const PLAZA_MAX = 50;
const PLAZA_LENGTH = 512;
const PLAZA_PER_10_S = 60;
const VERSION = /^[\w.-]{1,40}$/;
// Same letters as PlayerName.clean() in the game.
const NAME = /^[\p{L}\p{N} _-]{3,16}$/u;
const HERO = /^[a-z0-9_]{1,24}$/;
// A chat line: 1 to 120 letters, no control character (same as ChatText.clean() in the game); one per second per player.
const SAY = /^[^\p{Cc}\p{Cf}\p{Zl}\p{Zp}]{1,120}$/u;
const SAY_GAP_MS = 1000;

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
    const version = path.match(/^\/plaza\/(.+)$/)?.[1];
    if (version !== undefined) {
      if (!VERSION.test(version)) return refuse();
      return env.PLAZAS.getByName(version).fetch(new Request('https://plaza/', request));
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

/** One shared map per game version: who is there, where, busy or not; challenges passed between two players (docs/09 §11). */
export class Plaza extends DurableObject {
  constructor(ctx, env) {
    super(ctx, env);
    // Answered by Cloudflare without waking the object.
    ctx.setWebSocketAutoResponse(new WebSocketRequestResponsePair('{"type":"beat"}', '{"type":"beat"}'));
  }

  async fetch() {
    const [client, server] = Object.values(new WebSocketPair());
    if (this.ctx.getWebSockets().length >= PLAZA_MAX) {
      server.accept();
      server.close(FULL, 'Plaza full');
    } else {
      this.ctx.acceptWebSocket(server);
      server.serializeAttachment({ id: '', count: 0, since: 0 });
    }
    return new Response(null, { status: 101, webSocket: client });
  }

  webSocketMessage(from, text) {
    const me = from.deserializeAttachment();
    if (Date.now() - me.since > 10_000) [me.since, me.count] = [Date.now(), 0];
    if (typeof text !== 'string' || text.length > PLAZA_LENGTH || ++me.count > PLAZA_PER_10_S) return from.close(ABUSE);
    let message;
    try { message = JSON.parse(text); } catch { return from.serializeAttachment(me); }
    if (message === null || typeof message !== 'object') return from.serializeAttachment(me);
    const others = this.players().filter(([socket]) => socket !== from);
    if (me.id === '') {
      if (message.type === 'enter' && NAME.test(message.name ?? '') && HERO.test(message.hero ?? '') && isTile(message.x, message.y)) {
        Object.assign(me, { id: newId(), name: message.name, hero: message.hero, x: message.x, y: message.y, busy: false });
        from.send(JSON.stringify({ type: 'welcome', id: me.id, players: others.map(([, player]) => shown(player)) }));
        send(others, { type: 'came', player: shown(me) });
      }
      return from.serializeAttachment(me);
    }
    const to = others.find(([, player]) => player.id === message.to);
    switch (message.type) {
      case 'move':
        if (isTile(message.x, message.y)) {
          [me.x, me.y] = [message.x, message.y];
          send(others, { type: 'moved', id: me.id, x: me.x, y: me.y });
        }
        break;
      case 'busy':
        if (typeof message.busy === 'boolean' && message.busy !== me.busy) {
          me.busy = message.busy;
          send(others, { type: 'busy', id: me.id, busy: me.busy });
        }
        break;
      case 'say':
        if (typeof message.text === 'string' && SAY.test(message.text) && message.text.trim() !== '' && Date.now() - (me.said ?? 0) >= SAY_GAP_MS) {
          me.said = Date.now();
          send(others, { type: 'said', id: me.id, text: message.text });
        }
        break;
      case 'challenge':
        if (to && !me.busy && !to[1].busy) send([to], { type: 'challenge', from: me.id });
        break;
      case 'answer':
        if (to && typeof message.yes === 'boolean') send([to], { type: 'answer', from: me.id, yes: message.yes });
        break;
      case 'code':
        if (to && CODE.test(message.code ?? '')) send([to], { type: 'code', from: me.id, code: message.code });
        break;
    }
    from.serializeAttachment(me);
  }

  webSocketClose(from) { this.leave(from); }
  webSocketError(from) { this.leave(from); }

  leave(from) {
    const { id } = from.deserializeAttachment() ?? {};
    try { from.close(LEFT); } catch { /* already closed */ }
    if (id) send(this.players().filter(([socket]) => socket !== from), { type: 'left', id });
  }

  /** Sockets that have entered, with what they said. */
  players() {
    return this.ctx.getWebSockets().map((socket) => [socket, socket.deserializeAttachment()]).filter(([, player]) => player?.id);
  }
}

const shown = ({ id, name, hero, x, y, busy }) => ({ id, name, hero, x, y, busy });
const isTile = (x, y) => Number.isInteger(x) && Number.isInteger(y) && x >= 0 && y >= 0 && x <= 63 && y <= 63;
const newId = () => [...crypto.getRandomValues(new Uint32Array(8))].map((n) => LETTERS[n % LETTERS.length]).join('');

function send(players, message) {
  const text = JSON.stringify(message);
  for (const [socket] of players) try { socket.send(text); } catch { /* gone */ }
}
