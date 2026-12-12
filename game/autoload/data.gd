extends Node
## Autoload `Data`: every definition, loaded and checked at boot.

var game: GameData


func _ready() -> void:
	game = GameData.load_all()
	for message: String in game.errors:
		push_error("Data: %s" % message)
