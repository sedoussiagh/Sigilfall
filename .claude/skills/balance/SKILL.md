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
- Seeds: a multiple of 6 matches covers both sides and the three maps.

## Decide
1. Try a value by editing `game/data/`, then measure again with the same seeds. One or two numbers per hero at a time.
2. Targets: every matchup 40–60%, first player 45–55%. Under 10 points at 40 matches is noise.
3. Change numbers before rules. A new or replaced spell is a rule: the user approves it first.
4. Show the before/after table and get the user's agreement before committing numbers.
5. Then update together: `game/data/classes/*.json`, docs 02/03, `CHANGELOG.md`, `rules_version`.

Bots are crude: human playtests win over simulations.
