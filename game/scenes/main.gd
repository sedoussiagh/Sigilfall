extends Control
## Entry point: menu, then match, then back.

var options: MatchOptions = MatchOptions.new()
var _screen: Control


func _ready() -> void:
	Strings.install()
	ViewSettings.read()
	theme = GrayboxTheme.create()
	_show_menu()


func _show_menu() -> void:
	var menu: MainMenu = MainMenu.new()
	_replace(menu)
	menu.setup(Data.game, options)
	menu.play_requested.connect(_start_match)
	menu.language_changed.connect(_show_menu)


func _start_match() -> void:
	var screen: MatchScreen = MatchScreen.new()
	_replace(screen)
	screen.menu_requested.connect(_show_menu)
	screen.rematch_requested.connect(_start_match)
	screen.start(options, Data.game, randi())


func _replace(screen: Control) -> void:
	if _screen != null:
		_screen.queue_free()
	_screen = screen
	_screen.size = size
	add_child(_screen)
