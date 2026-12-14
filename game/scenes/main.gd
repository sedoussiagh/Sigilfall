extends Control
## Entry point: launch screen, then match, then back.

var _screen: Control
## Connection to a friend's window. Lives as long as the friend plays, rematches included.
var _link: MatchLink


func _ready() -> void:
	Strings.install()
	GameSettings.read()
	if GameSettings.locale in Strings.LOCALES:
		TranslationServer.set_locale(GameSettings.locale)
	GameSettings.apply_window(get_window())
	_show_launch()


func _show_launch() -> void:
	_drop_link()
	var launch: LaunchScreen = LaunchScreen.new()
	theme = null
	_replace(launch)
	launch.setup(Data.game)
	launch.match_requested.connect(func(options: MatchOptions) -> void:
		options.entrance = true
		_start_match(options, randi()))
	launch.link_created.connect(_keep_link)
	launch.language_changed.connect(func() -> void:
		_show_launch()
		(_screen as LaunchScreen).open_settings())


func _keep_link(link: MatchLink) -> void:
	_link = link
	add_child(link)
	link.started.connect(_start_match)


func _drop_link() -> void:
	if is_instance_valid(_link):
		_link.queue_free()
	_link = null


func _start_match(options: MatchOptions, match_seed: int) -> void:
	var screen: MatchScreen = MatchScreen.new()
	theme = GrayboxTheme.create()
	_replace(screen)
	screen.menu_requested.connect(_show_launch)
	screen.rematch_requested.connect(func() -> void:
		if options.opponent == MatchOptions.Opponent.FRIEND:
			_link.ask_rematch(options.class_ids[options.local_player])
		else:
			_start_match(options, randi()))
	screen.start(options, Data.game, match_seed)


func _replace(screen: Control) -> void:
	if _screen != null:
		_screen.queue_free()
	_screen = screen
	_screen.size = size
	add_child(_screen)
