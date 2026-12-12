# Balance tools

`DuelSim.java` plays bot-vs-bot matches with the real rules on `graybox_01` and prints win-rates.
One file, no dependency, needs Java 17+:

```
java tools/balance/DuelSim.java v04 40
java tools/balance/DuelSim.java v04 40 HP=18,20,20,22 backstab=5
```

Arguments: preset (`v03` or `v04` rules), matches per ordered matchup, then any tunable as `name=value`
(static fields at the top of the file; arrays are ordered Pyra, Warden, Shade, Kael).

Limits: simple one-turn bots, one map, class numbers written in the file (not read from `game/data/`), bots don't
attack Frozen Walls. Trust large gaps, not differences under 10 points. Docs 15 wins if the two disagree.
Replaced in M1 by the headless Godot runner ([08](../../docs/08-ai-design.md) §8).
