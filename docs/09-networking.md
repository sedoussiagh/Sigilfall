# 09 — Networking

> **Doc version:** 0.6.0 · **Status:** Draft · **Last updated:** 2026-12-12

## 1. Strategy

1. **Async online first** (correspondence play), then **live online** once there's demand ([ADR-0006](decisions/ADR-0006-async-before-live.md)).
2. Turn-based + deterministic engine = we only send **commands**, never state streams.
3. Same rules engine on client and server.

## 2. What travels on the wire

```json
{ "match_id": "…", "seq": 17, "player": 1,
  "commands": [ {"type":"move","path":[[4,5],[5,5]]},
                {"type":"ability","id":"fireball","target":[8,5]},
                {"type":"end_turn"} ],
  "state_hash": "a1b2c3…" }
```

- A **turn submission** = the full list of commands for one turn + hash of the resulting state.
- `seq` increases by 1 per turn; out-of-order or duplicate submissions are rejected.
- Initial match record: map id, data version, class ids, cosmetic data of both players.

## 3. Phase 1 — Async (M5)

**Backend:** [Nakama](https://heroiclabs.com/nakama/) (open-source game server, official Godot 4 client)
self-hosted on a small VPS, or a managed alternative. Provides accounts, storage, notifications, matchmaking.

**Flow**
1. Player A creates/joins an async match (friend code or open queue).
2. Server creates the match record and keeps a server-generated **seed** secret.
3. On their turn, a player loads the command log, replays it locally (deterministic), plays, submits.
4. **Validation:** a server-side check replays the turn with the rules engine and verifies `state_hash`.
   - Simplest path: a small **headless Godot validator** process (same `core/` code) called by Nakama via HTTP.
   - Fallback for the very first version: opponent's client validates on load and flags mismatches (acceptable for friends-only beta, not for public play).
5. The opponent gets a notification. Turn deadline: **24 h** (configurable 8 h / 24 h / 72 h); missing it twice = forfeit.

**Why first:** no real-time infra, works with few players, perfect for a premium early access, and it's nearly free once the engine is deterministic.

## 4. Phase 2 — Live (M7)

- **Authoritative server:** headless Godot dedicated server running `core/`, one process hosting many matches (matches are cheap: a few KB of state).
- Transport: Godot `WebSocketMultiplayerPeer` (works for desktop and future web build) or ENet for desktop-only.
- Client sends commands; server validates and broadcasts **events** (or commands + hash).
- Turn timer runs **on the server** (45 s + 60 s reserve per round); the client only displays it.
- **Reconnect:** client reconnects with match id + last `seq`; server sends missing commands. 60 s grace before the turn auto-passes as usual.
- Matchmaking: simple MMR (Glicko-2) queue; widen the search over time; offer a bot match after 60 s.

## 5. Security & fairness

- Never trust client state: the server's replay is the truth.
- The seed stays on the server until the match ends, otherwise a modified client could predict shards.
  The server sends each shard roll (spot + type) when its beam appears. In `core/`, rolls come from a `ShardSource`:
  seeded RNG offline, server-provided list online.
- Rate-limit submissions; validate cosmetic IDs and names.
- Store full replays (tiny) for disputes and for players to watch.

## 6. Versioning

- Every match records `rules_version` (docs/data version). Clients with a different `rules_version` can't join; async matches finish on the version they started on (keep old data files bundled for 1 version).

## 7. Data stored per player

Account id, display name, characters (JSON from [04](04-character-creator.md)), match history,
MMR (live only), cosmetic unlocks, settings sync (optional). GDPR: export & delete account from the settings menu.

## 8. Milestone checklist

- [ ] M0–M4: commands serializable, replays work offline, state hash implemented
- [ ] M5: Nakama + async + validator + notifications
- [ ] M7: dedicated server + live queue + reconnect

## 9. Two windows, same PC or same network (done)

`game/net/match_link.gd`, no server and no account: one player creates the match, the other joins its address (TCP, port 24242).

- Messages are JSON texts: `hello` (rules version, hero, name) → `start` (seed, map, heroes, names, timer) → `command` (one command and the state hash after it) → `again` (rematch).
- The one who creates is player 1. Each side checks the version, the shape of every message, whose turn it is, `validate`, then the hash. Anything wrong stops the match with a message.
- No reconnection, and the address is trusted: this is for friends, not for public play.

## 10. Two players anywhere, with a code (done)

Home routers refuse incoming connections, so both games call a relay: `relay/worker.mjs`, a Cloudflare Worker with one Durable Object per match
([ADR-0019](decisions/ADR-0019-relay-for-friends.md)). Its address is `network/relay_url` in `project.godot`.

- `/host` opens a room and answers `{"type":"code","code":"K7QFM"}`; `/join/K7QFM` enters it; both then get `{"type":"joined"}`. From there the messages are those of §9.
- The relay only passes texts on: at most 4 KB each and 200 per 10 s. It stores and logs nothing. A room nobody joins closes after 30 minutes.
- `ping` every 10 s; after 45 s without any message, the friend is considered gone. No reconnection yet: a cut ends the match.
- Both must have the same rules version **and** the same game version: change `config/version` for every build given to players.
- Publish: `cd relay && npx wrangler@4 deploy`. Check: `node relay/check.mjs wss://<address>`. Measured on 2026-12-12: about 50 ms per message.

## 11. The plaza: everyone online, no code (M2-21)

A shared map where players walk and challenge each other. The relay keeps one Durable Object `Plaza` per game version:
`/plaza/<version>` (`MatchLink._version()`, `/` written `_`), so players who could not play together never meet. At most 50 players;
the 51st is closed with 4009. The plaza passes no match message: the match itself still goes through a room of §10.

Every message is one JSON text, checked by the relay (the bad ones are dropped; too many or too long close with 4008).

| From the game | Relay does |
|---|---|
| `{"type":"enter","name","hero","x","y"}`, first and once | answers `welcome` to it, sends `came` to the others |
| `{"type":"move","x","y"}` (only when a tile is clicked) | `moved` to everyone else |
| `{"type":"busy","busy":true}` (in a match or not) | `busy` to everyone else |
| `{"type":"say","text"}` (1 to 120 letters, no control character; one per second) | `said` with `id` to everyone else |
| `{"type":"challenge","to"}` | `challenge` with `from` to that player, if neither is busy |
| `{"type":"answer","to","yes"}` | `answer` with `from` to that player |
| `{"type":"code","to","code"}` | `code` with `from` to that player (code of 5 letters, §10) |

The relay sends `{"type":"welcome","id","players":[{id,name,hero,x,y,busy}]}`, `came` (one player), `moved`, `busy`, `left` (`id`).
Names: 1 to 16 letters, heroes: `[a-z0-9_]`, tiles: 0 to 63. `{"type":"beat"}` is answered without waking the object.

A challenge: A sends `challenge`; B accepts within 30 s (`answer` yes); A opens a room (§10) and sends its `code` to B, who joins it.
Both set `busy` while they play and come back to the same tile. The game trusts nothing it receives: who challenged, who accepted
and the code are checked against what it is waiting for. Nothing is stored or logged.

Check: `node relay/check.mjs <address>` (rooms and plaza), then `tools/plaza_online.sh [address]`: two games meet, one challenges, both start the match.
Chat: lines are cleaned the same way on both sides (`ChatText.clean()`), shown as a bubble over the hero and in the chat box (Enter to write). "Hide their messages" on a player's card hides them in this window only, until the game is closed. During a match with a friend, `{"type":"say","text"}` goes through the room of §10 like the other messages; a bad line is dropped and never stops the match (`MatchChat`).
The plaza has no visible tiles: its map only says where one can walk, heroes walk in 8 directions (never across a corner).
Its scene and map are made in Blender ([19 §8c](19-plaza.md)); tiles stay between 0 and 63. Without the relay the plaza stays,
alone, and its places for solo play still work.
Code: `game/net/plaza_link.gd`, `game/ui/plaza/plaza_screen.gd`, `game/presentation/world3d/plaza_world.gd`, map `game/data/plaza.map.json`.
