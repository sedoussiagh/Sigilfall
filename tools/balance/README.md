# Balance tools

`run.sh` plays bot-vs-bot matches without a window, with the real engine and the numbers of `game/data/`:

```
tools/balance/run.sh         # 40 matches per pair of playable classes
tools/balance/run.sh 10 500  # 10 matches, first seed 500
tools/balance/run.sh 40 1 pyra kael   # only this pair
```

For each pair: matches and rounds won, turns per round, biggest turn, uses of each ability, damage by source.
To try a value, edit `game/data/`, run, compare, and revert if it isn't kept.

Limits: `GreedyBot` plans its own turn (combos included) but doesn't foresee the enemy's answer, so delayed or zoning
abilities look weaker than they are. One map. Trust large gaps, not differences under 10 points.
The old `DuelSim.java` followed the v0.4 rules; it is in the Git history.
