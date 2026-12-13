# Balance tools

`run.sh` plays bot-vs-bot matches without a window, with the real engine and the numbers of `game/data/`:

```
tools/balance/run.sh         # 40 matches per pair of playable classes
tools/balance/run.sh 10 500  # 10 matches, first seed 500
tools/balance/run.sh 40 1 pyra kael   # only this pair
```

For each pair: matches and rounds won, turns per round, biggest turn, uses of each ability, damage by source.
To try a value, edit `game/data/`, run, compare, and revert if it isn't kept.

`styles.sh` compares the 8 heroes (both styles) on the three maps, with `CarefulBot`, which also plays the enemy's answer:

```
tools/balance/styles.sh duel 24 1 all out.jsonl          # every pair, 24 matches each: about an hour, in the background
tools/balance/styles.sh ban 6 1 shade,pyra out.jsonl     # these heroes without each of their spells
node tools/balance/report.mjs out.jsonl                  # win table, first player, uses and damage of each spell
```

Use a multiple of 6 matches: it covers both sides and the three maps.

## Tournament and report page

`tournament.sh` plays every hero and style against every other, with the 3 levels of the computer (Apprentice,
Duelist, Master: `game/ai/bot_level.gd`), each level against itself and against the others, then writes one page:
duels out of 40–60% first, wins by duel at each level, levels against each other, first player, length of the rounds,
damage and spells of each hero, and each map.

```
tools/balance/tournament.sh                    # 6 matches per duel and pair of levels: about 40 minutes
tools/balance/tournament.sh -n 2 -h pyra       # a quick look: Pyra's duels only, 2 matches each
tools/balance/tournament.sh -l same -n 12      # only same-level matches, 12 each
tools/balance/tournament.sh -l apprentice:master -n 6 -o levels   # how much Master beats Apprentice
tools/balance/tournament.sh -t tools/balance/proposal.json -o proposal   # other numbers, without changing the game
```

Or double-click `tournament.cmd` (asks the number of matches). It needs Git for Windows, Node.js and `GODOT`.
The page opens by itself: `game/build/balance/<name>.html`, with the matches in `<name>.jsonl` and the console tables in `<name>.txt`.
Hero balance is read on same-level matches only; matches between two levels measure the levels.
`styles.sh` and `try.sh` take the levels as their last argument (default `master:master`, the bot used before).

Limits: `GreedyBot` plans its own turn (combos included) but doesn't foresee the enemy's answer, so delayed or zoning
abilities look weaker than they are, and `run.sh` uses one map. Trust large gaps, not differences under 10 points.
The old `DuelSim.java` followed the v0.4 rules; it is in the Git history.
