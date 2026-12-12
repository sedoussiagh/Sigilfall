---
name: balance
description: Measure or tune Sigilfall gameplay numbers with the duel simulator. Use when asked about win-rates, class strength or changing stats.
---

# Balance

1. Baseline: `tools/balance/run.sh 40` (about 4 minutes, run it in the background).
2. Try a value by editing `game/data/`, then run again with the same seeds.
3. Change one or two numbers at a time. Differences under 10 points at 40 matches are noise.
4. Targets: every matchup 40–60%, first player 45–55%.
5. Show the before/after table and get the user's agreement before changing numbers.
6. Then update together: `game/data/classes/*.json`, docs 02/03, `CHANGELOG.md`.

Tune numbers, not rules. A rule change needs an ADR. Bots are crude: human playtests win over simulations.
