class_name EventPlayer
extends Node
## Shows events one by one. Updates the board's copy of the state as it goes.

signal shown_changed
signal logged(text: String)
## Just before the event is shown.
signal event_started(event: GameEvent)

const STEP: float = 0.24
const DASH: float = 0.32
## How long the winner of a round shows its joy, under the banner.
const ROUND_CHEER: float = 1.6
## Tiles covered in that time; a longer slide takes longer.
const DASH_TILES: float = 4.0
## Over everything: this long, and this much more per tile. Then a small shake where it lands.
const JUMP: float = 0.36
const JUMP_PER_TILE: float = 0.12
const LANDING_SHAKE: float = 0.45
## Half of a teleport: the hero goes, then comes back elsewhere.
const VANISH: float = 0.2
## Time before the effect: attack clips hit then.
const CAST: float = HeroModel.IMPACT
## An ultimate takes its time: before the effect, then while it goes on.
const ULTIMATE: float = HeroModel.ULTIMATE
const ULTIMATE_AFTER: float = 0.3
## The text of the points kept from the last turn stays longer: it explains.
const KEPT_TIME: float = 1.6
## The ultimate that flies to its target while it is cast: longer, for the time in the air, and a harder landing.
const LEAP: StringName = &"tyrants_fall"
const LEAP_TIME: float = 1.4
const LEAP_SHAKE: float = 1.6
const DEATH: float = 0.8
const HIT: float = 0.35
const FLOAT: float = 0.9
## A critical hit stays longer on screen, in bigger letters.
const CRITICAL_TIME: float = 1.6
const CRITICAL_SIZE: int = 30
## Font size a blow of `HARD` damage adds to a number (a critical hit stays bigger).
const DAMAGE_GROWS: int = 8
## Damage of the hardest blows: more doesn't shake more.
const HARD: float = 110.0
## The camera shakes from this damage on, and for every critical or final blow.
const SHAKE_FROM: int = 40
const SHAKE_TIME: float = 0.45
const CRITICAL_POWER: float = 0.45
## Everything stops when a blow lands: seconds for the weakest and the hardest.
const HOLD: Vector2 = Vector2(0.04, 0.12)
## Final blow: how much slower, time for the camera to come and to go back.
const SLOW: float = 0.35
const CLOSE_IN: float = 0.35
const CLOSE_OUT: float = 0.5
## Damage that comes from the ground or the Sigil, not from a blow.
## A push into an obstacle jolts the camera, whatever the damage.
const COLLISION_SHAKE: float = 0.6
## A hero pushed to the edge of a chasm sways this long.
const BRINK: float = 0.9
const SOFT: Array[StringName] = [&"fire", &"burn"]
const BANNER: float = 1.4
## Spells that leave a hidden trap.
const TRAPS: Array[StringName] = [&"trap", &"wolf_trap"]
const FALL: float = 0.3
## A barrel blows up, a pillar comes down, a slab goes.
const EXPLOSION: float = 0.28
const TOPPLE: float = 0.45
const CRUMBLE: float = 0.3

var board: BoardDisplay
var banner: Label
## 1 = normal, smaller = faster, 0 = no animation.
var time_scale: float = 1.0
var is_playing: bool = false

## Who cast the last ability of this turn, or -1.
var _caster: int = -1
## The last spell cast, for what its jump does where it lands.
var _ability: StringName = &""
## Where the last push went, one tile long: zero before any.
var _push_way: Vector2i = Vector2i.ZERO


func play(events: Array[GameEvent], final_state: MatchState) -> void:
	is_playing = true
	for event: GameEvent in events:
		var line: String = EventText.describe(event, board.shown)
		if line != "":
			logged.emit(line)
		event_started.emit(event)
		await _show(event)
		shown_changed.emit()
		board.refresh()
	board.show_state(final_state)
	is_playing = false


func _show(event: GameEvent) -> void:
	var data: Dictionary = event.data
	var unit: UnitState = board.shown.units[data["player"]] if data.has("player") else null
	match event.type:
		&"UnitSpawned":
			unit.pos = data["tile"]
			board.unit_tiles[unit.player] = Vector2(unit.pos)
			board.face_foes()
			board.shown.active_player = board.shown.first_player
		&"TurnStarted":
			board.shown.phase = MatchState.Phase.TURN
			board.shown.active_player = unit.player
			board.shown.round_turn = data["round_turn"]
			_caster = -1
			board.begin_turn(unit.player)
		&"TurnReady":
			board.shown.ap = data["ap"]
			board.shown.move_left = data["move"]
			# Points kept from the last turn: where they come from, over the hero. The first turn of a round, the loser's bonus.
			if data.get("saved", 0) > 0:
				var text: String = tr("UI_AP_COMEBACK" if board.shown.round_turn == 1 else "UI_AP_KEPT") % data["saved"]
				board.float_text(unit.player, text, Palette.AP, FLOAT * KEPT_TIME * time_scale, 22, true)
				await _wait(HIT)
		&"UnitMoved":
			for tile: Vector2i in data["path"]:
				# The leap of an ultimate has already brought him there.
				if board.unit_tiles[unit.player] == Vector2(tile):
					unit.pos = tile
					continue
				board.begin_move(unit.player, tile, HeroModel.Move.DASH if data["dash"] else HeroModel.Move.WALK)
				var far: float = maxf(1.0, MapDef.distance(unit.pos, tile) / DASH_TILES)
				if data.get("jump", false):
					var tiles: int = MapDef.distance(unit.pos, tile)
					var flight: float = JUMP + JUMP_PER_TILE * tiles
					board.begin_jump(unit.player, flight * time_scale, tiles)
					await _slide(unit, tile, flight)
					board.show_landing(unit.player, _ability, HIT * time_scale)
					board.shake(LANDING_SHAKE, SHAKE_TIME * time_scale)
				else:
					await _slide(unit, tile, DASH * far if data["dash"] else STEP)
		&"UnitTeleported":
			await _fade(unit.player, 1.0, 0.0, VANISH)
			unit.pos = data["to"]
			board.unit_tiles[unit.player] = Vector2(unit.pos)
			await _fade(unit.player, 0.0, 1.0, VANISH)
		&"ShadowPlaced":
			unit.shadow = data["tile"]
			unit.shadow_timer = data["timer"]
		&"SpearPlanted":
			unit.spear = data["tile"]
			board.refresh()
		&"SpearBack":
			unit.spear = UnitState.NO_POS
			board.refresh()
			if data["flies"]:
				board.begin_spear_back(unit.player, data["from"], HIT * time_scale)
				await _wait(HIT)
		&"LifePaid":
			unit.hp = data["hp"]
			board.float_text(unit.player, "-%d" % data["amount"], Palette.DANGER, FLOAT * time_scale)
			await _wait(HIT * 0.5)
		&"ThirstChanged":
			var more: bool = data["thirst"] > unit.thirst
			unit.thirst = data["thirst"]
			board.refresh()
			if more:
				board.float_text(unit.player, EventText.status("thirst", unit.thirst), Palette.DANGER.lightened(0.3), FLOAT * time_scale)
				await _wait(HIT * 0.5)
		&"ShadowFaded":
			unit.clear_shadow()
		&"SmokeCreated":
			var smoke: Dictionary[Vector2i, Dictionary] = board.shown.board.smoke
			for tile: Vector2i in smoke.keys():
				if smoke[tile]["owner"] == unit.player:
					smoke.erase(tile)
			for tile: Vector2i in data["tiles"]:
				smoke[tile] = {"owner": unit.player, "timer": data["timer"], "reduction": 0}
			board.refresh()
			await _wait(HIT)
		&"WallRaised":
			for tile: Vector2i in data["tiles"]:
				board.shown.board.fire.erase(tile)
				board.shown.board.walls[tile] = {"hp": data["hp"], "owner": unit.player, "timer": data["timer"]}
			board.refresh()
			await _wait(HIT)
		&"WallDamaged":
			board.shown.board.walls[data["tile"]]["hp"] = data["hp"]
			board.refresh()
			board.float_text_at(data["tile"], "-%d" % data["amount"], Palette.SHIELD.lightened(0.4), FLOAT * time_scale)
			await _wait(HIT)
		&"WallMelted", &"WallShattered":
			board.shown.board.walls.erase(data["tile"])
			board.refresh()
			await _wait(HIT * 0.5)
		&"BarrelExploded":
			board.shown.board.props.erase(data["tile"])
			board.begin_explosion(data["tile"], EXPLOSION * time_scale)
			board.shake(0.8, SHAKE_TIME * time_scale)
			board.refresh()
			await _wait(EXPLOSION * 0.5)
		&"PillarDamaged":
			board.shown.board.props[data["tile"]]["hp"] = data["hp"]
			board.float_text_at(data["tile"], "-%d" % data["amount"], Palette.TEXT, FLOAT * time_scale)
			board.refresh()
			await _wait(HIT)
		&"PillarFell":
			board.begin_fall(data["tile"], data["direction"], data["tiles"], TOPPLE * time_scale)
			await _wait(TOPPLE)
			board.shown.board.props.erase(data["tile"])
			board.shake(0.9, SHAKE_TIME * time_scale)
			board.refresh()
		&"SlabFell":
			board.shown.board.props.erase(data["tile"])
			board.shown.board.holes[data["tile"]] = true
			board.shown.board.fire.erase(data["tile"])
			board.begin_crumble(data["tile"], CRUMBLE * time_scale)
			board.refresh()
			await _wait(CRUMBLE * 0.5)
		&"UnitFrozen":
			unit.chill = 0
			unit.root = 1
			board.refresh()
			board.float_text(unit.player, tr("STATUS_frozen"), Palette.SHIELD.lightened(0.4), FLOAT * time_scale)
			await _wait(HIT)
		&"UnitPushed":
			if data["to"] != data["from"]:
				_push_way = Vector2i((data["to"] - data["from"]).sign())
			board.begin_move(unit.player, data["to"], HeroModel.Move.PUSH)
			board.begin_push(unit.player, data["from"], data["to"], DASH * time_scale)
			await _slide(unit, data["to"], DASH)
		&"AbilityCast":
			if board.shown.ap > data["ap"]:
				board.float_text(unit.player, tr("UI_AP_CHANGE") % (data["ap"] - board.shown.ap), Palette.AP, FLOAT * time_scale)
			board.shown.ap = data["ap"]
			_caster = unit.player
			_ability = data["ability"]
			_push_way = Vector2i.ZERO
			var ultimate: bool = board.is_ultimate(unit.player, data["ability"])
			var leap: bool = data["ability"] == LEAP
			var before: float = LEAP_TIME if leap else ULTIMATE if ultimate else CAST
			# Where a hidden trap goes is only for its owner.
			var secret: bool = data["ability"] in TRAPS and not board.viewer in [-1, unit.player]
			board.begin_cast(unit.player, data["ability"], unit.pos if secret else data["target"], before * time_scale)
			if leap and time_scale > 0.0:
				board.begin_leap(unit.player, before * time_scale)
				var flight: Tween = create_tween()
				flight.tween_interval(before * HeroModel.LEAP_OFF * time_scale)
				flight.tween_method(_set_tile.bind(unit.player), board.unit_tiles[unit.player], Vector2(data["target"]), before * (1.0 - HeroModel.LEAP_OFF) * time_scale)
			await _wait(before)
			if ultimate:
				board.shake(LEAP_SHAKE if leap else 1.1, SHAKE_TIME * 1.6 * time_scale)
				await _wait(ULTIMATE_AFTER)
			board.end_cast()
		&"DamageDealt", &"SigilBurned":
			unit.hp = data["hp"]
			unit.shield = data.get("shield", unit.shield)
			if event.type == &"SigilBurned" or data["source"] in SOFT:
				board.show_hit(unit.player, HIT * time_scale)
			else:
				if data.get("critical", false):
					board.show_critical(unit.player, HIT * CRITICAL_TIME * time_scale)
				if data["source"] == &"collision":
					board.show_collision(unit.player, _pushed_way(unit), HIT * time_scale)
					board.shake(COLLISION_SHAKE, SHAKE_TIME * time_scale)
				if _caster >= 0 and data["source"] == _ability:
					board.show_cut(_caster, unit.player, _ability, CAST * time_scale)
				await _blow(unit, data)
				if data["source"] == &"chasm":
					board.show_brink(unit.player, _pushed_way(unit), BRINK * time_scale)
			if data.get("critical", false):
				var text: String = tr("UI_CRITICAL") % data["amount"]
				board.float_text(unit.player, text, Palette.CRITICAL, FLOAT * CRITICAL_TIME * time_scale, CRITICAL_SIZE, true)
				await _wait(HIT * CRITICAL_TIME)
			else:
				# The harder the blow, the bigger the number and the more it pops.
				var weight: float = clampf(data["amount"] / HARD, 0.0, 1.0)
				board.float_text(unit.player, "-%d" % data["amount"], Palette.DANGER, FLOAT * time_scale, 20 + roundi(weight * DAMAGE_GROWS),
					true, 1.2 + weight * 0.4)
				await _wait(HIT)
		&"Healed":
			unit.hp = data["hp"]
			board.float_text(unit.player, "+%d" % data["amount"], Palette.HEAL, FLOAT * time_scale)
			await _wait(HIT)
		&"ShieldGained":
			unit.shield = data["shield"]
			board.float_text(unit.player, tr("UI_SHIELD_GAINED") % data["shield"], Palette.SHIELD.lightened(0.3), FLOAT * time_scale)
			await _wait(HIT * 0.5)
		&"ShieldBroken", &"ShieldExpired":
			unit.clear_shield()
		&"SigilStackGained":
			unit.sigil_stacks = data["stacks"]
			board.float_text(unit.player, tr("UI_STACK_GAINED"), Palette.SIGIL, FLOAT * time_scale, 20, true)
			await _wait(HIT * 0.5)
		&"FireLit":
			for tile: Vector2i in data["tiles"]:
				board.shown.board.fire[tile] = {"owner": unit.player, "timer": 1}
			board.refresh()
			await _wait(HIT * 0.5)
		&"TileEffectExpired":
			for layer: Dictionary in [board.shown.board.walls, board.shown.board.smoke, board.shown.board.fire]:
				# The smoke of one player and the wall of the other can share a tile.
				if layer.get(data["tile"], {}).get("owner", -1) == board.shown.active_player:
					layer.erase(data["tile"])
		&"StrikeMarked":
			board.shown.board.strikes.append({
				"pos": data["tile"], "owner": unit.player, "amount": data["amount"], "radius": data["radius"]})
			if data.has("way"):
				board.shown.board.strikes.back().merge({"way": data["way"], "length": data["length"]})
			board.refresh()
			await _wait(HIT)
		&"TrapSet":
			board.shown.board.traps.append({"pos": data["tile"], "owner": unit.player})
			board.refresh()
		&"TrapSprung":
			board.shown.board.traps = board.shown.board.traps.filter(func(trap: Dictionary) -> bool: return trap["pos"] != data["tile"])
			board.begin_trap(data["tile"], data["player"], EXPLOSION * time_scale)
			board.refresh()
			await _wait(EXPLOSION * 0.4)
		&"MoveChanged":
			# After the text of what came before.
			await _wait(HIT)
			board.shown.move_left = data["move"]
			board.float_text(unit.player, tr("UI_MP_CHANGE") % data["amount"], Palette.MP, FLOAT * time_scale)
			await _wait(HIT * 0.5)
		&"StrikeLanded":
			board.begin_strike(data["tile"], FALL * time_scale)
			await _wait(FALL)
			_remove_strike(data["tile"], unit.player)
			board.shake(1.0, SHAKE_TIME * time_scale)
		&"StatusApplied":
			unit.set(data["status"], data["amount"])
			board.refresh()
			var text: String = EventText.status(data["status"], data["amount"])
			board.float_text(unit.player, text, Palette.RANGE, FLOAT * time_scale)
			await _wait(HIT * 0.5)
		&"ShardBeam":
			board.shown.board.beam = {"pos": data["tile"], "type": data["type"]}
			await _wait(HIT)
		&"ShardSpawned":
			board.shown.board.beam = {}
			board.shown.board.shards[data["tile"]] = {"type": String(data["type"]), "greater": data["greater"]}
			board.show_shard_landed(data["tile"], StringName(data["type"]), HIT * time_scale)
			await _wait(HIT)
		&"ShardCollected":
			var shard: Dictionary = board.shown.board.shards.get(data["tile"], {})
			board.shown.board.shards.erase(data["tile"])
			if not shard.is_empty():
				board.show_shard_taken(unit.player, StringName(shard["type"]), HIT * time_scale)
			await _wait(HIT * 0.5)
		&"UnitEliminated":
			board.close_up(unit.player, CLOSE_IN * time_scale, SLOW)
			board.begin_death(unit.player, DEATH / SLOW * 0.6 * time_scale)
			await _wait(DEATH / SLOW * 0.6)
			await _fade(unit.player, 1.0, 0.0, HIT * 2.0)
			board.end_close_up(CLOSE_OUT * time_scale)
		&"LastBreath":
			board.float_text(unit.player, tr("UI_LAST_BREATH") % data["amount"], Palette.AP, FLOAT * time_scale)
			await _wait(HIT)
		&"BoonPicked":
			await _show_banner(EventText.describe(event, board.shown))
		&"RoundEnded":
			board.shown.score.assign(data["score"])
			shown_changed.emit()
			board.show_round_won(data["winner"], ROUND_CHEER * time_scale)
			await _show_banner(tr("UI_ROUND_WON") % EventText.player_name(data["winner"]))


## A blow lands: the hero is thrown back, everything stops an instant, then the camera shakes.
func _blow(unit: UnitState, data: Dictionary) -> void:
	var critical: bool = data["critical"]
	var last: bool = unit.hp <= 0
	var power: float = minf(data["amount"] / HARD, 1.0) + (CRITICAL_POWER if critical else 0.0)
	var from: Vector2i = BoardDisplay.NO_TILE
	if _caster >= 0 and _caster != unit.player and not data["source"] in [&"strike", &"sentence", &"explosion", &"pillar", &"trap"]:
		from = board.shown.units[_caster].pos
	board.show_hit(unit.player, HIT * time_scale / (SLOW if last else 1.0), from, power)
	if last:
		board.close_up(unit.player, CLOSE_IN * time_scale, SLOW)
	var still: float = HOLD.y if critical or last else lerpf(HOLD.x, HOLD.y, minf(power, 1.0))
	if time_scale > 0.0:
		board.hold(true)
		await _wait(still * (0.4 if GameSettings.reduce_motion else 1.0))
		board.hold(false)
	if critical or last or data["amount"] >= SHAKE_FROM:
		board.shake(power + (0.3 if last else 0.15), SHAKE_TIME * time_scale)


## The way of the last push; without one (blocked at once), from the caster to the unit, on the longer axis.
func _pushed_way(unit: UnitState) -> Vector2i:
	if _push_way != Vector2i.ZERO or _caster < 0 or _caster == unit.player:
		return _push_way
	var gap: Vector2i = unit.pos - board.shown.units[_caster].pos
	return Vector2i(signi(gap.x), 0) if absi(gap.x) >= absi(gap.y) else Vector2i(0, signi(gap.y))


func _remove_strike(tile: Vector2i, owner_player: int) -> void:
	var strikes: Array[Dictionary] = board.shown.board.strikes
	for i: int in strikes.size():
		if strikes[i]["pos"] == tile and strikes[i]["owner"] == owner_player:
			strikes.remove_at(i)
			return


func _slide(unit: UnitState, tile: Vector2i, duration: float) -> void:
	var player: int = unit.player
	var to: Vector2 = Vector2(tile)
	if time_scale > 0.0 and to != board.unit_tiles[player]:
		var tween: Tween = create_tween()
		tween.tween_method(_set_tile.bind(player), board.unit_tiles[player], to, duration * time_scale)
		await tween.finished
	_set_tile(to, player)
	unit.pos = tile


func _set_tile(tile: Vector2, player: int) -> void:
	board.unit_tiles[player] = tile
	board.refresh()


func _fade(player: int, from: float, to: float, duration: float) -> void:
	if time_scale > 0.0:
		var tween: Tween = create_tween()
		tween.tween_method(_set_alpha.bind(player), from, to, duration * time_scale)
		await tween.finished
	_set_alpha(to, player)


func _set_alpha(alpha: float, player: int) -> void:
	board.unit_alpha[player] = alpha
	board.refresh()


func _show_banner(text: String) -> void:
	banner.text = text
	banner.show()
	await _wait(BANNER)
	banner.hide()


## A tween, not a scene timer: it dies with this node when the match is left.
func _wait(duration: float) -> void:
	if time_scale > 0.0:
		var tween: Tween = create_tween()
		tween.tween_interval(duration * time_scale)
		await tween.finished
