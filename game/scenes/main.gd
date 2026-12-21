extends Control
## Entry point: the plaza once the player has a name (doc 19), else the launch screen; then a match, then back.

var _screen: Control
## Connection to a friend's window. Lives as long as the friend plays, rematches included.
var _link: MatchLink
## Connection to the plaza, kept during a match started there (docs/09 §11). Null when not on the plaza.
var _plaza: PlazaLink
var _plaza_me: PlazaPlayer


func _ready() -> void:
	Strings.install()
	GameSettings.read()
	if GameSettings.locale in Strings.LOCALES:
		TranslationServer.set_locale(GameSettings.locale)
	GameSettings.apply_window(get_window())
	if PlayerName.is_valid(GameSettings.player_name) and LaunchScreen.playable(Data.game).has(GameSettings.hero):
		_show_plaza()
	else:
		_show_launch()


## `keep_friend`: after a match with a friend, who stays connected for a rematch with other heroes.
func _show_launch(keep_friend: bool = false) -> void:
	_leave_plaza()
	if not keep_friend:
		_drop_link()
	var launch: LaunchScreen = LaunchScreen.new()
	theme = null
	_replace(launch)
	launch.setup(Data.game)
	if keep_friend and is_instance_valid(_link):
		launch.offer_rematch(_link)
		launch.session_left.connect(func() -> void: _show_launch())
	# Against the computer, a tutorial or a replay: the friend, if any, is left, and the plaza.
	launch.match_requested.connect(func(options: MatchOptions) -> void:
		_drop_link()
		_leave_plaza()
		options.entrance = true
		_start_match(options, randi()))
	launch.link_created.connect(_keep_link)
	launch.world_requested.connect(_show_plaza)
	launch.language_changed.connect(func() -> void:
		_show_launch()
		(_screen as LaunchScreen).open_settings())


func _show_plaza() -> void:
	_drop_link()
	if _plaza == null or _plaza.state == PlazaLink.State.IDLE:
		_leave_plaza()
		_plaza = PlazaLink.new()
		add_child(_plaza)
		var at: Vector2i = _plaza_me.tile if _plaza_me != null else PlazaScreen.load_places().get("arrival", Vector2i.ZERO)
		_plaza_me = PlazaPlayer.create("", GameSettings.player_name, GameSettings.hero_key(Data.game), at)
		if not _plaza.enter(MatchLink.version_of(Data.game), _plaza_me):
			_plaza.closed.emit.call_deferred("PLAZA_NO_RELAY")
	elif _plaza_me.busy:
		_plaza.set_busy(false)
	var screen: PlazaScreen = PlazaScreen.new()
	theme = null
	_replace(screen)
	screen.setup(Data.game, _plaza, _plaza_me)
	screen.menu_requested.connect(func() -> void:
		_leave_plaza()
		_show_launch())
	screen.link_created.connect(_keep_link)
	screen.match_requested.connect(func(options: MatchOptions) -> void:
		options.entrance = true
		_start_match(options, randi()))
	screen.reconnect_requested.connect(func() -> void:
		_leave_plaza()
		_show_plaza())


func _leave_plaza() -> void:
	if is_instance_valid(_plaza):
		_plaza.queue_free()
	_plaza = null


func _keep_link(link: MatchLink) -> void:
	_drop_link()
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
	if _plaza != null:
		# Started from the plaza: the others see it, and the hero comes back there.
		_plaza.set_busy(true)
		screen.menu_requested.connect(_show_plaza)
		screen.heroes_requested.connect(_show_plaza)
	else:
		screen.menu_requested.connect(_show_launch)
		screen.heroes_requested.connect(func() -> void: _show_launch(options.opponent == MatchOptions.Opponent.FRIEND))
	screen.rematch_requested.connect(func() -> void:
		if options.opponent == MatchOptions.Opponent.FRIEND:
			_link.ask_rematch(options.class_ids[options.local_player])
		else:
			_start_match(options, randi()))
	screen.start(options, Data.game, match_seed)
	if options.opponent == MatchOptions.Opponent.FRIEND and is_instance_valid(_link):
		MatchChat.attach(screen, _link)


func _replace(screen: Control) -> void:
	if _screen != null:
		_screen.queue_free()
	_screen = screen
	_screen.size = size
	add_child(_screen)
