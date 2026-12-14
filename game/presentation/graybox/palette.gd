class_name Palette
extends RefCounted
## Interface and graybox colors. Each meaning also has a shape, so color is never the only cue.

const BACKGROUND: Color = Color("14161c")
const PANEL: Color = Color("1f232d")
const PANEL_ACTIVE: Color = Color("2b3242")
const TEXT: Color = Color("e8eaf0")
const TEXT_DIM: Color = Color("9aa1b2")
const FLOOR_A: Color = Color("39404f")
const FLOOR_B: Color = Color("343a48")
const OBSTACLE: Color = Color("8b8f99")
const CHASM: Color = Color("08090c")
const GRASS: Color = Color("3f6b45")
const SIGIL: Color = Color("c9a6ff")
const RANGE: Color = Color("e8a24c")
## Tiles a spell reaches: blue as in Dofus, it stands out on sand, grass and stone alike.
const SPELL_RANGE: Color = Color("2f74e0")
const DANGER: Color = Color("ee5a5a")
const CRITICAL: Color = Color("ffd24a")
const HEAL: Color = Color("6fd08c")
const SHIELD: Color = Color("8fd3ff")
## Health, like blood.
const HP: Color = Color("d3202f")
## Action points and steps.
const AP: Color = Color("ffd23f")
const MP: Color = Color("5fd068")
## Tiles a hero can walk to: the green of the steps that pay for it, deeper to be seen on sand and snow.
const REACH: Color = Color("2fb344")
const FIRE: Color = Color("ff7a2a")
const ICE: Color = Color("8fd6f7")
const SMOKE: Color = Color("8a7fb5")
const SHADOW: Color = Color("7b4fd6")
const PLAYERS: Array[Color] = [Color("3fd0ff"), Color("ff6b5a")]
const SHARDS: Dictionary[StringName, Color] = {
	&"power": Color("ff6b5e"), &"haste": Color("ffd75e"), &"energy": Color("b98cff"),
	&"ward": Color("8fd3ff"), &"mend": Color("6fd08c"),
}
