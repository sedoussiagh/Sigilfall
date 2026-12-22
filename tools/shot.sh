#!/usr/bin/env bash
# One picture of the game in game/build/shots/<name>.png, 900 pixels wide. Opens a window for 3 seconds.
# Usage: tools/shot.sh <name> launch [hero=shade:illusionist] [lang=fr|en]
#        tools/shot.sh <name> match  [hero=] [foe=] [map=graybox_01] [seed=5]            choice of the start tiles
#        tools/shot.sh <name> match  hero= spell=trap [from=5,6] [to=8,6] [at=x,y] [cast=0.6] [shadow=x,y] [spear=x,y] [smoke=x,y] [zoom=2]
#              spell being aimed; with cast, the picture this many seconds after the click
#        tools/shot.sh <name> plaza  [zoom=1|2] [place=dummy|lectern] [walk=x,y] [ask=1] [say=1] [offline=1]   the plaza with made-up players
#        tools/shot.sh <name> figure [hero=pyra] [clip=fidget_pyra_1] [views=front,bust,back,side] [stage=1] [heroes=pyra,warden]   the hero alone; stage: dark backdrop, stone pedestal, cold rim light; heroes: one front view each
#        tools/shot.sh <name> match result [hero=] [foe=]   the last screen of a lost match, made-up numbers
#        tools/shot.sh <name> match  walk=x,y [wait=0.4]   the hero walking there, this many seconds after the click
#        tools/shot.sh <name> match  hover=x,y   the mouse over that tile (path, enemy moves...); buffs=1 gives the enemy Power, Haste, Energy, Chill
#        tools/shot.sh <name> match  chat=1   two chat lines, bubbles over both heroes
#        tools/shot.sh <name> match  shards=1   the five shards on the board and a beam (add hover=x,y on one)
#        tools/shot.sh <name> match  kept=2 [wait=0.6] [round_turn=2]   the hero starts a turn with 2 AP kept (round_turn=1: the bonus of the loser)
#        (any match option) wide=1   the wide column of the hero, tactical=1   the tactical mode
#        tools/shot.sh <name> match  victory=1 [wait=1.5]   the camera on the winner, cheering
#        tools/shot.sh <name> match  look=fireball   the mouse over that spell button: its range
#        tools/shot.sh <name> match  lesson=0   a tutorial lesson (0 to 4)
#        tools/shot.sh <name> launch friend=Bob   the launch screen after a match with a friend (rematch)
#        tools/shot.sh <name> match  fx=critical|collision|brink|shard|stacks|cracks [wait=0.15]   an effect on the enemy
#        match: [view=world|isometric|top] [foe_name=] the enemy's name. All: [crop=x,y,width,height] (in 1280x720) [width=900] [wait=seconds]
set -uo pipefail
cd "$(dirname "$0")/.."
name="${1:?name}"; shift
mkdir -p game/build/shots; touch game/build/.gdignore
out="$(cd game/build/shots && (pwd -W 2>/dev/null || pwd))/$name.png"
rm -f "$out"
timeout 60 "${GODOT:-godot}" --path game --resolution 1280x720 -s "$(pwd -W 2>/dev/null || pwd)/tools/view/shot.gd" -- "out=$out" "$@" 2>&1 | grep -E "SCRIPT ERROR|ERROR:|   at:" | head -n 10
[ -s "$out" ] && echo "$out" || { echo "NO PICTURE"; exit 1; }
