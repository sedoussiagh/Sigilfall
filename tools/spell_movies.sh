#!/usr/bin/env bash
# Every spell of the game filmed (tools/movie.sh), then one sheet per hero in game/build/movies/spells/<hero>.png:
# one row per spell, 6 frames from 0.1 s after the click (0.2 s apart). To review how the spells look, all at once.
# SHEETS_ONLY=1: the sheets again from the movies already there, without filming.
# Usage: tools/spell_movies.sh [hero filter, e.g. pyra]
set -uo pipefail
cd "$(dirname "$0")/.."
out=game/build/movies/spells; mkdir -p "$out"
here="$(pwd -W 2>/dev/null || pwd)"
# hero(:style) spell [options]. Ultimates take a longer cast and the whole picture (the camera comes near).
spells=(
"kael basic from=7,6" "kael shield_bash from=7,6" "kael chain_hook from=5,6" "kael iron_skin at=5,6" "kael bull_rush at=7,6"
"kael earthbreaker from=6,6"
"kael:breaker war_cry at=5,6" "kael:breaker shockwave at=6,6"
"morgrave basic from=7,6" "morgrave red_waltz from=7,6 at=7,6" "morgrave black_rush at=7,6" "morgrave blood_tithe at=5,6"
"morgrave quench from=6,6 at=7,6" "morgrave tyrants_fall from=4,6 at=7,6"
"morgrave:headsman sentence at=6,6" "morgrave:headsman crimson_harvest from=7,6"
"nyra basic" "nyra spear_throw" "nyra recall spear=10,6 at=10,6" "nyra vault spear=7,4 at=7,4" "nyra high_guard at=5,6" "nyra skylance at=6,6"
"nyra:tempest lightning_rod spear=8,5 at=8,5" "nyra:tempest arc spear=10,6 at=10,6"
"pyra basic" "pyra fireball" "pyra comet" "pyra ember_shield at=5,6" "pyra flame_dash at=7,6" "pyra inferno at=6,6"
"pyra:explosive detonation" "pyra:explosive blast_jump at=7,5"
"shade basic" "shade backstab from=7,6" "shade shadow_swap shadow=7,4 at=7,4" "shade smoke_bomb at=5,6" "shade shadow_step at=7,5"
"shade assassinate from=7,6"
"shade:illusionist trap at=7,5" "shade:illusionist shadow_burst shadow=8,5 at=8,5"
"warden basic" "warden frost_ward at=5,6" "warden glide at=6,6" "warden blizzard from=6,6"
"warden:frost nova from=7,6" "warden:frost ice_lance"
)
ults=" tyrants_fall earthbreaker skylance inferno assassinate blizzard "
declare -A rows
for line in "${spells[@]}"; do
	read -r hero spell rest <<<"$line"
	[[ $# -gt 0 && "$hero" != *"$1"* ]] && continue
	name="${hero/:/_}_$spell"; cast=1.6; crop="470,170,400,250"
	if [[ "$ults" == *" $spell "* ]]; then cast=2.4; crop=""; fi
	if [[ -z "${SHEETS_ONLY:-}" ]]; then
		rm -rf "$out/$name"
		tools/movie.sh "spells/$name" match hero="$hero" spell="$spell" cast=$cast $rest >/dev/null 2>&1
	fi
	count=$(ls "$out/$name" | grep -c '^f.*\.png$')
	click=$((count - ${cast/./} * 2))
	"${GODOT:-godot}" --headless --path game -s "$here/tools/view/sheet.gd" -- "$here/$out/$name" "$here/$out/$name.png" \
		$((click + 2)) $((click + 22)) 4 6 330 $crop 2>&1 | grep -E "frames|no frames"
	rows[${hero%%:*}]+=" $here/$out/$name.png"
done
for hero in "${!rows[@]}"; do
	"${GODOT:-godot}" --headless --path game -s "$here/tools/view/sheet.gd" -- stack "$here/$out/$hero.png" ${rows[$hero]} 2>&1 | grep pictures
done
