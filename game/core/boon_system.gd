class_name BoonSystem
extends RefCounted
## Draws the bonuses offered between two rounds and adds up the ones a player has. Docs/15 section 14.

var data: GameData


func _init(game_data: GameData) -> void:
	data = game_data


## Different bonuses this player can take and doesn't have yet: for a spell of any style of the hero, since the style can change each round.
func draw(state: MatchState, player: int) -> Array[StringName]:
	var hero: ClassDef = data.heroes[state.units[player].hero]
	var pool: Array[StringName] = []
	for boon: BoonDef in data.boons.values():
		if boon.class_id in [&"", hero.id] and (boon.needs == &"" or data.styles_of(hero.id).any(func(def: ClassDef) -> bool: return def.ability(boon.needs) != null)) and not boon.id in state.boons[player]:
			pool.append(boon.id)
	var offer: Array[StringName] = []
	while offer.size() < data.boon_choices and not pool.is_empty():
		offer.append(pool.pop_at(state.rng.roll(pool.size())))
	return offer


## Everything the bonuses of this player add, by effect.
func total(state: MatchState, player: int) -> Dictionary[StringName, int]:
	var sum: Dictionary[StringName, int] = {}
	for id: StringName in state.boons[player]:
		var effect: Dictionary[StringName, int] = data.boons[id].effect
		for key: StringName in effect:
			sum[key] = sum.get(key, 0) + effect[key]
	return sum
