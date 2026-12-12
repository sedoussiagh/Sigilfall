# ADR-0019 — A relay with codes to play with a friend anywhere

- **Status:** Accepted
- **Date:** 2026-12-12
- **Docs version:** 0.9.0
- **Affects:** docs/09, docs/10, docs/13

## Context
Testers live in different homes. Two windows could only meet on the same network, and the online mode of docs/09 (M5) is months away.

## Options considered
1. **Open a port in the router automatically (UPnP)**: no server, but fails on many routers and on shared addresses, and shows the player's address.
2. **A private network (Tailscale)**: nothing to code, but each tester installs and sets up another program.
3. **A small relay on Cloudflare, with a 5-letter code**: one free account for the owner, nothing for the testers.

## Decision
Option 3. The relay knows no rule: it passes on the messages the two windows already exchange. Each window still checks everything it receives.

## Consequences
Anyone with the game and a code can join. Each window knows the seed, so a modified game could read the next draws: fine between friends, not for
public play. The relay is no step towards the server of M5, but little code is lost if it goes. The free plan stops for the day when its limit is reached.

## Revisit when
Strangers play each other, cuts spoil tests (add reconnection), or the free limit is reached.
