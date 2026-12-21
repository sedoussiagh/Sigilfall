extends GutTest
## Two windows in one process: what one player does reaches the other, and nothing unreadable does.

const PORT: int = 24299

var host: MatchLink
var guest: MatchLink
var screens: Array[MatchScreen] = []


func before_each() -> void:
	Strings.install()
	screens.clear()
	host = _link(&"pyra", "Alice")
	host.map_id = &"ashen_ruins"
	guest = _link(&"kael", "Bob")


func after_each() -> void:
	EventText.names = ["", ""]


func _link(hero: StringName, player_name: String) -> MatchLink:
	var link: MatchLink = MatchLink.new()
	link.setup(Fixture.data(), hero, player_name)
	link.use_timer = false
	link.started.connect(_on_started)
	add_child_autofree(link)
	return link


func _on_started(options: MatchOptions, match_seed: int) -> void:
	options.save_replay = false
	options.view = MatchOptions.View.TOP
	var screen: MatchScreen = MatchScreen.new()
	screen.size = Vector2(1280, 720)
	add_child_autofree(screen)
	screen.start(options, Fixture.data(), match_seed)
	screen.player.time_scale = 0.0
	screens.append(screen)


func _connect() -> void:
	assert_true(host.host(PORT))
	assert_true(guest.join("127.0.0.1", PORT))
	await wait_until(func() -> bool: return screens.size() == 2, 5.0)
	screens.sort_custom(func(a: MatchScreen, b: MatchScreen) -> bool: return a.options.local_player < b.options.local_player)


func _hashes_agree() -> bool:
	return screens[0].controller.state.state_hash() == screens[1].controller.state.state_hash()


func test_full_match_between_two_windows() -> void:
	await _connect()
	assert_eq(screens[0].options.names, ["Alice", "Bob"] as Array[String])
	assert_eq(screens[1].options.class_ids, [&"pyra", &"kael"] as Array[StringName])
	assert_eq(screens[1].controller.state.board.map.id, &"ashen_ruins", "the host chooses the map")
	var bot: GreedyBot = GreedyBot.new(screens[0].controller.engine, 1)
	for i: int in 400:
		var state: MatchState = screens[0].controller.state
		if state.phase == MatchState.Phase.MATCH_END:
			break
		var mine: MatchScreen = screens[state.active_player]
		if state.phase != MatchState.Phase.SPAWN_PICK:
			assert_false(screens[1 - state.active_player].is_playable(), "only the active player's window obeys")
		mine._submit(bot.choose(mine.controller.state))
		await wait_until(_hashes_agree, 2.0, 0.005)
		if not _hashes_agree():
			fail_test("The windows no longer agree")
			return
	assert_eq(screens[0].controller.state.phase, MatchState.Phase.MATCH_END)
	screens[0]._ask_rematch()
	host.ask_rematch()
	await wait_frames(5)
	assert_eq(screens.size(), 2, "both must agree")
	guest.ask_rematch()
	await wait_until(func() -> bool: return screens.size() == 4, 3.0)
	assert_eq(screens.size(), 4)


func test_the_friend_stays_while_choosing_another_hero() -> void:
	await _connect()
	var saved: String = GameSettings.path
	GameSettings.path = "user://test_rematch_settings.cfg"
	var launch: LaunchScreen = LaunchScreen.new()
	launch.size = Vector2(1280, 720)
	add_child_autofree(launch)
	launch.setup(Fixture.data())
	launch.name_field.text = "Bob"
	launch._update_name()
	launch.offer_rematch(guest)
	assert_string_contains(launch.friend_button.text, "Alice")
	launch._choose(&"warden")
	launch.friend_button.pressed.emit()
	assert_true(launch.friend_button.disabled, "waits for the friend")
	host.ask_rematch()
	await wait_until(func() -> bool: return screens.size() == 4, 3.0)
	GameSettings.path = saved
	DirAccess.remove_absolute("user://test_rematch_settings.cfg")
	assert_eq(screens.size(), 4)
	assert_eq(screens[2].options.class_ids[1], &"warden")


func _relay() -> void:
	var relay: FakeRelay = FakeRelay.new()
	add_child_autofree(relay)
	relay.start(PORT + 2)
	for link: MatchLink in [host, guest]:
		link.relay_url = "ws://127.0.0.1:%d" % (PORT + 2)


func test_a_code_links_two_players_through_the_relay() -> void:
	_relay()
	watch_signals(host)
	host.host_online()
	await wait_for_signal(host.code_received, 5.0)
	assert_signal_emitted_with_parameters(host, "code_received", [FakeRelay.CODE])
	guest.join_online(FakeRelay.CODE)
	await wait_until(func() -> bool: return screens.size() == 2, 5.0)
	assert_eq(screens.size(), 2)
	screens.sort_custom(func(a: MatchScreen, b: MatchScreen) -> bool: return a.options.local_player < b.options.local_player)
	var bot: GreedyBot = GreedyBot.new(screens[0].controller.engine, 1)
	for i: int in 12:
		var mine: MatchScreen = screens[screens[0].controller.state.active_player]
		mine._submit(bot.choose(mine.controller.state))
		await wait_until(_hashes_agree, 2.0, 0.005)
	assert_true(_hashes_agree())
	guest.leave()
	await wait_until(func() -> bool: return screens[0].result.visible, 3.0)
	assert_signal_emitted_with_parameters(host, "closed", ["NET_LEFT"])


func test_a_wrong_code_is_announced() -> void:
	_relay()
	watch_signals(guest)
	guest.join_online("AAAAA")
	await wait_for_signal(guest.closed, 5.0)
	assert_signal_emitted_with_parameters(guest, "closed", ["NET_NO_CODE"])


func test_a_silent_friend_is_gone() -> void:
	await _connect()
	watch_signals(host)
	host._silence = MatchLink.SILENCE + 1.0
	await wait_for_signal(host.closed, 2.0)
	assert_signal_emitted_with_parameters(host, "closed", ["NET_CUT"])


func test_both_choose_their_start_tile_at_the_same_time() -> void:
	await _connect()
	var tiles: Array[Vector2i] = []
	for screen: MatchScreen in screens:
		assert_true(screen.is_playable())
		var mine: int = screen.options.local_player
		tiles.append(screen.controller.engine.legal_spawns(screen.controller.state, mine)[0])
		screen.click_tile(tiles[mine])
	# Both are ready before anything has travelled: each window hears about the other one last.
	screens[0].end_turn()
	assert_false(screens[0].is_playable())
	screens[1].end_turn()
	await wait_until(func() -> bool: return screens.all(func(screen: MatchScreen) -> bool:
		return screen.controller.state.phase == MatchState.Phase.TURN), 3.0)
	assert_true(_hashes_agree())
	assert_eq([screens[0].controller.state.units[0].pos, screens[0].controller.state.units[1].pos], tiles)


func test_codes() -> void:
	assert_eq(MatchLink.read_code(" k7q-fm "), "K7QFM")
	for wrong: String in ["", "K7QF", "K7QFMA", "K7Q0M", "127.0.0.1", "../.."]:
		assert_eq(MatchLink.read_code(wrong), "", wrong)


func test_leaving_is_announced() -> void:
	await _connect()
	guest.leave()
	await wait_until(func() -> bool: return screens[0].result.visible, 3.0)
	assert_true(screens[0].result.visible)
	assert_false(screens[0].is_playable())


func test_cheating_stops_the_match() -> void:
	await _connect()
	var wrong: Command = Command.pick_spawn(1, Vector2i(8, 6))
	guest.send_command(wrong, 0)
	await wait_until(func() -> bool: return screens[0].result.visible, 3.0)
	assert_true(screens[0].result.visible)
	assert_true(screens[0].controller.replay.commands.is_empty())


func test_nobody_there() -> void:
	watch_signals(guest)
	guest.join("127.0.0.1", PORT + 1)
	await wait_for_signal(guest.closed, 8.0)
	assert_signal_emitted_with_parameters(guest, "closed", ["NET_NOBODY"])


func test_unreadable_commands_are_refused() -> void:
	for source: Variant in [null, 3.0, {}, {"type": "pick_boon", "player": 0.0, "boon": 3.0}, {"type": "move"}, {"type": "move", "player": "0"},
			{"type": "move", "player": 0.0, "path": 4.0}, {"type": "move", "player": 0.0, "path": [[1.0]]},
			{"type": "ability", "player": 0.0, "ability": [], "target": [1.0, 2.0]},
			{"type": "ability", "player": 0.0, "ability": "basic", "target": ["a", 2.0]},
			{"type": "ability", "player": 0.0, "ability": "frozen_wall", "target": [1.0, 2.0], "second": 3.0}]:
		assert_null(MatchLink.read_command(source), str(source))
	var cmd: Command = Command.move(1, [Vector2i(2, 3), Vector2i(2, 4)])
	var read: Command = MatchLink.read_command(JSON.parse_string(JSON.stringify(cmd.to_dict())))
	assert_eq(read.to_dict(), cmd.to_dict())
	cmd = Command.pick_boon(0, &"keen_eye")
	assert_eq(MatchLink.read_command(JSON.parse_string(JSON.stringify(cmd.to_dict()))).to_dict(), cmd.to_dict())


func test_names() -> void:
	assert_true(PlayerName.is_valid("Zoé_42"))
	assert_true(PlayerName.is_valid("Le Grand-Duc"))
	for wrong: String in ["", "ab", "a  b", " abc", "<b>abc</b>", "12345678901234567"]:
		assert_false(PlayerName.is_valid(wrong), wrong)
	assert_eq(PlayerName.clean("  [b]Bob[/b]  \n"), "bBobb")


func test_chat_between_two_windows() -> void:
	await _connect()
	var chats: Array[MatchChat] = [MatchChat.attach(screens[0], host), MatchChat.attach(screens[1], guest)]
	chats[0].say("Bonne\nchance [b]toi[/b]")
	assert_true(chats[0].is_saying(0), "one's own bubble at once")
	await wait_until(func() -> bool: return chats[1].is_saying(0), 2.0)
	assert_true(chats[1].is_saying(0), "the friend sees it over the hero who spoke")
	assert_false(chats[1].is_saying(1))
	var line: RichTextLabel = chats[1].chat._history.get_child(0)
	assert_string_contains(line.get_parsed_text(), "[b]toi[/b]", "never read as markup")
	chats[1].chat.open()
	await wait_frames(1)
	assert_false(screens[1].is_processing_input(), "no shortcut while writing")
	chats[1].chat.field.release_focus()
	await wait_frames(1)
	assert_true(screens[1].is_processing_input())
	guest._handle({"type": "say", "text": "\u0007\t  "})
	assert_true(host.state == MatchLink.State.READY and guest.state == MatchLink.State.READY, "a bad line doesn't stop the match")
