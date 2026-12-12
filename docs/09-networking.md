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
