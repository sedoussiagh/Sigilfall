class_name EventText
extends RefCounted
## Turns events into lines for the log.


## What hurts without being a spell.
const SOURCES: Dictionary[StringName, String] = {
	&"fire": "LOG_FIRE", &"strike": "LOG_COMET", &"sentence": "LOG_SENTENCE", &"explosion": "LOG_EXPLOSION", &"pillar": "LOG_PILLAR", &"trap": "LOG_TRAP"}

## Chosen names of the two players. Empty = "Player 1".
static var names: Array[String] = ["", ""]


static func translate(key: String) -> String:
	return TranslationServer.translate(key)


static func player_name(player: int) -> String:
	return names[player] if names[player] != "" else translate("UI_PLAYER") % (player + 1)


static func ability_name(class_id: StringName, ability_id: StringName) -> String:
	return translate("ABILITY_%s_%s" % [class_id, ability_id])


static func style_name(def: ClassDef) -> String:
	return translate("STYLE_%s_%s" % [def.id, def.style])


## "26 to 34", or one number if they are the same.
static func numbers(low: int, high: int) -> String:
	return str(low) if low == high else translate("UI_FROM_TO") % [low, high]


## What the ability does, and its critical hits.
## `more_crit` is what the bonuses of the hero add.
static func ability_detail(class_id: StringName, ability: AbilityDef, rules: RulesDef, more_crit: int = 0) -> String:
	var text: String = ability_text(class_id, ability)
	var crit: String = ability_crit(ability, rules, more_crit)
	return text if crit == "" else text + " " + crit


## What the spell does, without its critical chance.
static func ability_text(class_id: StringName, ability: AbilityDef) -> String:
	return translate("DETAIL_%s_%s" % [class_id, ability.id])


## Chance and damage of a critical hit, or nothing for a spell that can't have one.
static func ability_crit(ability: AbilityDef, rules: RulesDef, more_crit: int = 0) -> String:
	if ability.crit == 0:
		return ""
	var limits: Array = ability.damage_range().map(func(amount: int) -> int: return amount * rules.critical_damage_pct / 100)
	return translate("DETAIL_CRIT") % [ability.crit + more_crit, numbers(limits[0], limits[1])]


static func boon(id: StringName) -> String:
	return translate("BOON_%s" % id)


static func boon_detail(id: StringName) -> String:
	return translate("BOON_DETAIL_%s" % id)


static func status(id: String, amount: int) -> String:
	return translate("STATUS_%s" % id) % amount


## Empty for events that don't need a line.
static func describe(event: GameEvent, state: MatchState) -> String:
	var data: Dictionary = event.data
	var who: String = player_name(data["player"]) if data.has("player") else ""
	match event.type:
		&"TurnStarted":
			return "— %s · %s" % [translate("UI_TURN") % data["round_turn"], who]
		&"AbilityCast":
			return "%s : %s" % [who, ability_name(state.units[data["player"]].class_id, data["ability"])]
		&"DamageDealt":
			var text: String = translate("LOG_DAMAGE") % [who, data["amount"]]
			if data["critical"]:
				text += translate("LOG_CRITICAL")
			if SOURCES.has(data["source"]):
				text += translate(SOURCES[data["source"]])
			if data["smoke"] > 0:
				text += translate("LOG_SMOKE") % data["smoke"]
			return text + (translate("LOG_ABSORBED") % data["absorbed"] if data["absorbed"] > 0 else "")
		&"SigilBurned":
			return translate("LOG_BURN") % [who, data["amount"]]
		&"Healed":
			return translate("LOG_HEAL") % [who, data["amount"]]
		&"ShieldGained":
			return translate("LOG_SHIELD") % [who, data["shield"]]
		&"StatusApplied":
			return "%s : %s" % [who, status(data["status"], data["amount"])]
		&"UnitFrozen":
			return translate("LOG_FROZEN") % who
		&"WallRaised":
			return translate("LOG_WALL") % who
		&"WallDamaged":
			return translate("LOG_WALL_DAMAGE") % [data["amount"], data["hp"]]
		&"WallMelted":
			return translate("LOG_WALL_BROKEN")
		&"WallShattered":
			return translate("LOG_WALL_SHATTERED") % who
		&"BarrelExploded":
			return translate("LOG_BARREL")
		&"PillarDamaged":
			return translate("LOG_PILLAR_DAMAGE") % [data["amount"], data["hp"]]
		&"PillarFell":
			return translate("LOG_PILLAR_FELL")
		&"SlabFell":
			return translate("LOG_SLAB")
		&"SpearPlanted":
			return translate("LOG_SPEAR") % who
		&"SpearBack":
			return translate("LOG_SPEAR_BACK") % who
		&"LifePaid":
			return translate("LOG_LIFE_PAID") % [who, data["amount"]]
		&"ShadowPlaced":
			return translate("LOG_SHADOW") % who
		&"ShadowFaded":
			return translate("LOG_SHADOW_FADED") % who
		&"SmokeCreated":
			return translate("LOG_SMOKE_CREATED") % who
		&"TrapSet":
			return translate("LOG_TRAP_SET") % who
		&"TrapSprung":
			return translate("LOG_TRAP_SPRUNG") % who
		&"StrikeMarked":
			return translate("LOG_SWORD_RAISED" if data.has("way") else "LOG_STRIKE") % who + (translate("LOG_CRITICAL") if data["critical"] else "")
		&"ShardBeam":
			return translate("LOG_BEAM") % translate("SHARD_%s" % data["type"])
		&"ShardSpawned":
			return translate("LOG_LANDED") % translate("SHARD_%s" % data["type"])
		&"ShardCollected":
			return translate("LOG_COLLECTED") % [who, translate("SHARD_%s" % data["type"])]
		&"UnitEliminated":
			return translate("LOG_ELIMINATED") % who
		&"LastBreath":
			return translate("LOG_LAST_BREATH") % [who, data["amount"]]
		&"StyleShown":
			return translate("LOG_STYLE") % [who, translate("STYLE_%s_%s" % [state.units[data["player"]].class_id, data["style"]])]
		&"BoonPicked":
			return translate("BOON_THEY_TOOK") % [who, boon(data["boon"])]
		&"RoundEnded":
			return translate("UI_ROUND_WON") % player_name(data["winner"])
	return ""
