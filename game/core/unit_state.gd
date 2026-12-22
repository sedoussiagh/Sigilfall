class_name UnitState
extends RefCounted

const NO_POS: Vector2i = Vector2i(-1, -1)

var player: int
var class_id: StringName
## Class and style: ClassDef.key.
var hero: StringName
var pos: Vector2i = NO_POS
var hp: int
var max_hp: int
var move: int
var shield: int
var shield_expires_in: int
## What the shield does when an attack breaks it.
var shield_break_damage: int
var shield_break_bonus: int
var shield_break_chill: int
## Action points kept for the next turn.
var saved_ap: int
var sigil_stacks: int
var slow: int
var root: int
## Marks of cold. Enough of them turn into a root at the start of the next turn.
var chill: int
var power: int
var haste: int
## Extra action points on the next turn.
var energy: int
var next_basic_bonus: int
## What Shade leaves behind, or NO_POS. Blocks nothing.
var shadow: Vector2i = NO_POS
var shadow_timer: int
## Where the spear of Nyra is planted, or NO_POS: in her hand. Blocks nothing.
var spear: Vector2i = NO_POS
## What the sword of Morgrave has drunk, and whether it has hit since the start of the turn.
var thirst: int
var has_fed: bool
var cooldowns: Dictionary[StringName, int] = {}
## Uses of each ability this turn.
var uses: Dictionary[StringName, int] = {}
## What the bonuses of this player add, by effect (see BoonDef). Never changes during a round.
var boosts: Dictionary[StringName, int] = {}
var last_breath_used: bool


static func create(owner: int, def: ClassDef, with_boosts: Dictionary[StringName, int] = {}) -> UnitState:
	var unit: UnitState = UnitState.new()
	unit.player = owner
	unit.class_id = def.id
	unit.hero = def.key
	unit.boosts = with_boosts
	unit.max_hp = def.hp + unit.boost(&"max_hp")
	unit.hp = unit.max_hp
	unit.move = def.move + unit.boost(&"move")
	for ability: AbilityDef in def.abilities:
		unit.cooldowns[ability.id] = ability.start_cooldown
		unit.uses[ability.id] = 0
	return unit


## Another style of the same hero, before the round starts: same HP and Move, other spells (docs/15 section 13).
func set_style(def: ClassDef) -> void:
	hero = def.key
	cooldowns.clear()
	uses.clear()
	for ability: AbilityDef in def.abilities:
		cooldowns[ability.id] = ability.start_cooldown
		uses[ability.id] = 0


func boost(effect: StringName) -> int:
	return boosts.get(effect, 0)


func is_placed() -> bool:
	return pos != NO_POS


func has_shadow() -> bool:
	return shadow != NO_POS


func is_spear_planted() -> bool:
	return spear != NO_POS


func clear_shadow() -> void:
	shadow = NO_POS
	shadow_timer = 0


func clear_shield() -> void:
	shield = 0
	shield_expires_in = 0
	shield_break_damage = 0
	shield_break_bonus = 0
	shield_break_chill = 0


func duplicate_state() -> UnitState:
	var copy: UnitState = UnitState.new()
	copy.player = player
	copy.class_id = class_id
	copy.hero = hero
	copy.pos = pos
	copy.hp = hp
	copy.max_hp = max_hp
	copy.move = move
	copy.shield = shield
	copy.shield_expires_in = shield_expires_in
	copy.shield_break_damage = shield_break_damage
	copy.shield_break_bonus = shield_break_bonus
	copy.shield_break_chill = shield_break_chill
	copy.saved_ap = saved_ap
	copy.sigil_stacks = sigil_stacks
	copy.slow = slow
	copy.root = root
	copy.chill = chill
	copy.power = power
	copy.haste = haste
	copy.energy = energy
	copy.next_basic_bonus = next_basic_bonus
	copy.shadow = shadow
	copy.shadow_timer = shadow_timer
	copy.spear = spear
	copy.thirst = thirst
	copy.has_fed = has_fed
	copy.cooldowns = cooldowns.duplicate()
	copy.uses = uses.duplicate()
	copy.boosts = boosts.duplicate()
	copy.last_breath_used = last_breath_used
	return copy


func to_dict() -> Dictionary:
	var cooldown_dict: Dictionary = {}
	var use_dict: Dictionary = {}
	var boost_dict: Dictionary = {}
	for effect: StringName in boosts:
		boost_dict[String(effect)] = boosts[effect]
	for id: StringName in cooldowns:
		cooldown_dict[String(id)] = cooldowns[id]
		use_dict[String(id)] = uses[id]
	return {
		"player": player, "class_id": String(class_id), "hero": String(hero), "pos": [pos.x, pos.y], "hp": hp, "max_hp": max_hp,
		"move": move, "shield": shield, "shield_expires_in": shield_expires_in,
		"shield_break_damage": shield_break_damage, "shield_break_bonus": shield_break_bonus,
		"shield_break_chill": shield_break_chill, "chill": chill,
		"shadow": [shadow.x, shadow.y], "shadow_timer": shadow_timer, "spear": [spear.x, spear.y],
		"thirst": thirst, "has_fed": has_fed,
		"saved_ap": saved_ap, "sigil_stacks": sigil_stacks,
		"slow": slow, "root": root, "power": power, "haste": haste, "energy": energy,
		"next_basic_bonus": next_basic_bonus,
		"cooldowns": cooldown_dict, "uses": use_dict,
		"boosts": boost_dict, "last_breath_used": last_breath_used,
	}


## Reverse of to_dict().
static func from_dict(source: Dictionary) -> UnitState:
	var unit: UnitState = UnitState.new()
	for key: String in source:
		if key not in ["class_id", "hero", "pos", "shadow", "spear", "cooldowns", "uses", "boosts"]:
			unit.set(key, source[key])
	unit.class_id = StringName(source["class_id"])
	unit.hero = StringName(source.get("hero", source["class_id"]))
	unit.pos = Vector2i(source["pos"][0], source["pos"][1])
	unit.shadow = Vector2i(source["shadow"][0], source["shadow"][1])
	var planted: Array = source.get("spear", [NO_POS.x, NO_POS.y])
	unit.spear = Vector2i(planted[0], planted[1])
	for id: String in source["cooldowns"]:
		unit.cooldowns[StringName(id)] = source["cooldowns"][id]
		unit.uses[StringName(id)] = source["uses"][id]
	for effect: String in source.get("boosts", {}):
		unit.boosts[StringName(effect)] = source["boosts"][effect]
	return unit
