---
name: balance
description: Measure or tune Sigilfall gameplay numbers with the duel simulator. Use when asked about win-rates, class strength or changing stats.
---

# Balance

1. Baseline: `java tools/balance/DuelSim.java v04 40` (about a minute).
2. Try values from the command line, without editing files: `... v04 40 HP=18,20,20,22 backstab=5`.
   Arrays are ordered Pyra, Warden, Shade, Kael. Tunables are the static fields at the top of the file.
3. Change one or two numbers at a time. Differences under 10 points at 40 matches are noise.
4. Targets: every matchup 40–60%, first player 45–55%.
5. Show the before/after table and get the user's agreement before changing numbers.
6. Then update together: `game/data/classes/*.json`, docs 02/03, the simulator defaults, `CHANGELOG.md`.

Tune numbers, not rules. A rule change needs an ADR. Bots are crude: human playtests win over simulations.
