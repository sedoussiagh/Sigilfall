---
name: balance
description: Measure or tune Sigilfall gameplay numbers with the duel simulator. Use when asked about win-rates, class strength or changing stats.
---

# Balance

## Measure
- Quick: `tools/balance/run.sh 12 1 pyra kael:breaker`. `GreedyBot` stops at its own turn: it underrates Shade, traps, shields and walls.
- Serious: `tools/balance/styles.sh duel 24 1 all <file>`, then `node tools/balance/report.mjs <file>`. `CarefulBot` plays the enemy's answer. Up to an hour: in the background.
  Give the heroes changed (`pyra,kael:breaker`) to replay only their matches.
- What a spell is worth: `styles.sh ban 6`, the wins of each hero without each spell.
- Full report for the user: `tools/balance/tournament.sh [-n 6] [-l all|same|master:master,apprentice:master] [-h heroes] [-t changes.json] [-o name]`,
  or `tools/balance/tournament.cmd` (double-click). The 3 levels of the computer (BotLevel), against themselves and each other.
  Result: `game/build/balance/<name>.html` (duels out of 40–60% first, levels, first player, rounds, spells, maps). 6 matches: ~40 min, in the background.
  `styles.sh` and `try.sh` also take the levels as last argument; default `master:master`, the same bot as before.
- Seeds: a multiple of 6 matches covers both sides and the three maps.

## Decide
1. Try a value by editing `game/data/`, then measure again with the same seeds. One or two numbers per hero at a time.
2. Targets: every matchup 40–60%, first player 45–55%. Under 10 points at 40 matches is noise.
3. Change numbers before rules. A new or replaced spell is a rule: the user approves it first.
4. Show the before/after table and get the user's agreement before committing numbers.
5. Then update together: `game/data/classes/*.json`, docs 02/03, `CHANGELOG.md`, `rules_version`.

Bots are crude: human playtests win over simulations.
