class_name Command
extends RefCounted
## What a player wants to do. Use the static builders.

const MOVE: StringName = &"move"
const ABILITY: StringName = &"ability"
const END_TURN: StringName = &"end_turn"
const PICK_SPAWN: StringName = &"pick_spawn"
const PICK_BOON: StringName = &"pick_boon"

var type: StringName
var player: int
## Move: start tile excluded.
var path: Array[Vector2i] = []
var ability_id: StringName
## Bonus taken between two rounds.
var boon_id: StringName
## Ability and spawn pick. See Targeting.legal_targets for what it means per targeting type.
var target: Vector2i
## Spawn pick: the key of the style chosen for the round (GameData.heroes), empty to keep the one the hero has.
var style: StringName
## Second tile of a Frozen Wall, NO_POS for everything else.
var second: Vector2i = UnitState.NO_POS


static func move(by: int, along: Array[Vector2i]) -> Command:
	var cmd: Command = _create(MOVE, by)
	cmd.path = along
	return cmd


static func ability(by: int, id: StringName, at: Vector2i, and_at: Vector2i = UnitState.NO_POS) -> Command:
	var cmd: Command = _create(ABILITY, by)
	cmd.ability_id = id
	cmd.target = at
	cmd.second = and_at
	return cmd


static func end_turn(by: int) -> Command:
	return _create(END_TURN, by)


static func pick_spawn(by: int, at: Vector2i, with_style: StringName = &"") -> Command:
	var cmd: Command = _create(PICK_SPAWN, by)
	cmd.target = at
	cmd.style = with_style
	return cmd


static func pick_boon(by: int, id: StringName) -> Command:
	var cmd: Command = _create(PICK_BOON, by)
	cmd.boon_id = id
	return cmd


static func _create(command_type: StringName, by: int) -> Command:
	var cmd: Command = Command.new()
	cmd.type = command_type
	cmd.player = by
	return cmd


func to_dict() -> Dictionary:
	var result: Dictionary = {"type": String(type), "player": player}
	if type == MOVE:
		result["path"] = path.map(func(tile: Vector2i) -> Array: return [tile.x, tile.y])
	if type == ABILITY:
		result["ability"] = String(ability_id)
	if type == PICK_BOON:
		result["boon"] = String(boon_id)
	if type == ABILITY or type == PICK_SPAWN:
		result["target"] = [target.x, target.y]
	if style != &"":
		result["style"] = String(style)
	if second != UnitState.NO_POS:
		result["second"] = [second.x, second.y]
	return result


static func from_dict(source: Dictionary) -> Command:
	var cmd: Command = _create(StringName(source["type"]), int(source["player"]))
	cmd.ability_id = StringName(source.get("ability", ""))
	cmd.boon_id = StringName(source.get("boon", ""))
	cmd.style = StringName(source.get("style", ""))
	for step: Array in source.get("path", []):
		cmd.path.append(Vector2i(int(step[0]), int(step[1])))
	if source.has("target"):
		cmd.target = Vector2i(int(source["target"][0]), int(source["target"][1]))
	if source.has("second"):
		cmd.second = Vector2i(int(source["second"][0]), int(source["second"][1]))
	return cmd
