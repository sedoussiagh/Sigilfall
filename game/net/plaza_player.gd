class_name PlazaPlayer
extends RefCounted
## One player on the plaza, as the relay describes them.

var id: String
var name: String
## A key of GameData.heroes (a hero and its style).
var hero: StringName
var tile: Vector2i
## In a match: can't be challenged.
var busy: bool = false


static func create(player_id: String, player_name: String, hero_key: StringName, at: Vector2i) -> PlazaPlayer:
	var player: PlazaPlayer = PlazaPlayer.new()
	player.id = player_id
	player.name = player_name
	player.hero = hero_key
	player.tile = at
	return player


## Null if anything is missing or wrong.
static func read(source: Variant) -> PlazaPlayer:
	if not source is Dictionary:
		return null
	var tile: Variant = PlazaLink.read_tile(source)
	var id: Variant = source.get("id")
	var name: Variant = source.get("name")
	var hero: Variant = source.get("hero")
	if tile == null or not id is String or id == "" or not name is String or not PlayerName.is_valid(name) or not hero is String:
		return null
	var player: PlazaPlayer = create(id, name, StringName(hero), tile)
	player.busy = source.get("busy") == true
	return player
