extends GutTest
## The plaza (docs/09 §11, doc 19): its map and places, what the game accepts from the relay, a challenge seen from
## both sides, and the plaza without the relay.


## Keeps what would go to the relay.
class FakePlaza:
	extends PlazaLink
	var sent: Array[Dictionary] = []

	func _send(message: Dictionary) -> void:
		sent.append(message)

	func last() -> Dictionary:
		return sent[-1] if not sent.is_empty() else {}


var plaza: FakePlaza
var screen: PlazaScreen
var links: Array[MatchLink] = []


func before_each() -> void:
	Strings.install()
	links.clear()
	plaza = FakePlaza.new()
	add_child_autofree(plaza)
	plaza.state = PlazaLink.State.ENTERING
	var me: PlazaPlayer = PlazaPlayer.create("", "Alice", &"pyra", Vector2i(10, 7))
	plaza._me = me
	screen = PlazaScreen.new()
	screen.size = Vector2(1280, 720)
	add_child_autofree(screen)
	screen.setup(Fixture.data(), plaza, me)
	screen.link_created.connect(func(link: MatchLink) -> void:
		# No call to the real relay from a test.
		link.relay_url = "ws://127.0.0.1:9"
		add_child_autofree(link)
		links.append(link))
	plaza.handle({"type": "welcome", "id": "ME", "players": [
		{"id": "BOB", "name": "Bob_7", "hero": "kael", "x": 16, "y": 21, "busy": false},
		{"id": "BAD", "name": "<script>", "hero": "kael", "x": 16, "y": 21},
		{"id": "FAR", "name": "Faraway", "hero": "kael", "x": 300, "y": 4}]})


func test_map_has_room_to_walk() -> void:
	var map: MapDef = PlazaScreen.load_map(Fixture.data().rules)
	assert_true(map.size.x <= PlazaLink.TILE_MAX + 1 and map.size.y <= PlazaLink.TILE_MAX + 1, "tiles the relay accepts")
	assert_true(screen.world.is_walkable(screen.world.arrival()), "the arrival")
	var gate: Vector2i = screen.world.near_place("gate")
	var steps: Array[Vector2i] = screen.world.path(screen.world.arrival(), gate)
	assert_between(steps.size(), 11, 24, "from the arrival to the Gate, in 8 directions, around the Sigil")
	var from: Vector2i = screen.world.arrival()
	var diagonals: int = 0
	for step: Vector2i in steps:
		assert_true(map.is_floor(step))
		var gap: Vector2i = step - from
		assert_true(gap.abs().x <= 1 and gap.abs().y <= 1, "one step at a time")
		if gap.x != 0 and gap.y != 0:
			diagonals += 1
			assert_true(map.is_floor(from + Vector2i(gap.x, 0)) and map.is_floor(from + Vector2i(0, gap.y)), "never across a corner")
		from = step
	assert_gt(diagonals, 0)
	assert_eq(screen.world.path(screen.world.arrival(), Vector2i(0, 0)), [] as Array[Vector2i], "no way off the island")
	assert_eq(screen.world.free_tile(Vector2i(0, 0)), screen.world.arrival(), "off the island: the arrival")
	for place: String in PlazaWorld.USABLE:
		assert_false(screen.world.is_walkable(screen.world.places[place]), place + " stands in the way")
		assert_false(screen.world.path(screen.world.arrival(), screen.world.near_place(place)).is_empty(), place + " can be reached")


func test_only_readable_players_are_shown() -> void:
	assert_eq(plaza.state, PlazaLink.State.IN)
	assert_eq(plaza.players.keys(), ["BOB"])
	assert_true(screen.world.has_hero("ME") and screen.world.has_hero("BOB"))
	plaza.handle({"type": "moved", "id": "BOB", "x": 16.5, "y": 21})
	plaza.handle({"type": "moved", "id": "NOBODY", "x": 17, "y": 22})
	assert_eq(plaza.players["BOB"].tile, Vector2i(16, 21), "half a tile refused")
	plaza.handle({"type": "moved", "id": "BOB", "x": 20, "y": 22})
	assert_eq(screen.world.goal_of("BOB"), Vector2i(20, 22))
	plaza.handle({"type": "came", "player": {"id": "CAT", "name": "Cathy", "hero": "nyra", "x": 20, "y": 16}})
	assert_eq(screen._count.text, tr("PLAZA_ONLINE") % 3)
	plaza.handle({"type": "left", "id": "CAT"})
	assert_false(screen.world.has_hero("CAT"))


func test_click_walks_and_tells_the_relay() -> void:
	screen._walk(Vector2i(20, 20))
	assert_eq(plaza.last(), {"type": "move", "x": 20, "y": 20})
	screen.world._process(10.0)
	assert_eq(screen.world.tile_of("ME"), Vector2i(20, 20))


func test_far_runs_near_walks() -> void:
	var hero: HeroModel = screen.world._heroes["ME"]
	var from: Vector2i = screen.world.tile_of("ME")
	screen.world.walk("ME", from + Vector2i(-2, 0))
	assert_eq(hero.move_kind(), HeroModel.Move.WALK, "2 tiles: walks")
	screen.world._process(10.0)
	screen.world.walk("ME", Vector2i(20, 20))
	assert_eq(hero.move_kind(), HeroModel.Move.DASH, "far: runs")
	var start: Vector2 = screen.world._at["ME"]
	screen.world._process(0.2)
	assert_gt(screen.world._at["ME"].distance_to(start), PlazaWorld.WALK_SPEED * 0.2 * 1.5, "faster than walking")


func test_zoom_follows_ones_hero() -> void:
	screen.world.zoom_by(5, false)
	assert_eq(screen.world.zoom, PlazaWorld.ZOOMS.size() - 1, "no closer than the last zoom")
	var hero: Vector3 = screen.world._heroes["ME"].position
	assert_almost_eq(screen.world.camera.unproject_position(hero), Vector2(screen.world._viewport.size) * 0.5, Vector2(80, 80), "in the middle")
	screen.world.zoom_by(-5, false)
	assert_eq(screen.world.zoom, 0)


func test_dummy_starts_a_match_against_the_computer() -> void:
	watch_signals(screen)
	screen.go_to_place("dummy")
	assert_eq(plaza.last()["type"], "move", "the others see the hero go")
	screen.world._process(30.0)
	screen._process(0.1)
	assert_eq(screen.world.tile_of("ME"), screen.world.near_place("dummy"))
	assert_not_null(screen._popup, "used on arrival")
	screen._start(LaunchScreen.computer_options(Fixture.data()))
	assert_signal_emitted(screen, "match_requested")
	var options: MatchOptions = get_signal_parameters(screen, "match_requested")[0]
	assert_eq(options.opponent, MatchOptions.Opponent.COMPUTER)


func test_without_the_relay_the_plaza_stays() -> void:
	plaza.handle({"type": "came", "player": {"id": "CAT", "name": "Cathy", "hero": "nyra", "x": 20, "y": 16}})
	plaza.closed.emit("PLAZA_LOST")
	assert_true(screen.world.has_hero("ME"), "one's hero stays")
	assert_false(screen.world.has_hero("BOB") or screen.world.has_hero("CAT"), "the others are gone")
	assert_true(screen._retry.visible)
	plaza.state = PlazaLink.State.IDLE
	var before: int = plaza.sent.size()
	screen._walk(Vector2i(20, 20))
	assert_eq(screen.world.goal_of("ME"), Vector2i(20, 20), "still walks")
	assert_eq(plaza.sent.size(), before, "nothing sent")


func test_challenge_refused() -> void:
	screen.select("BOB")
	assert_true(screen._card.visible)
	screen.challenge()
	assert_eq(plaza.last(), {"type": "challenge", "to": "BOB"})
	assert_true(screen.challenge_button.disabled, "one challenge at a time")
	plaza.handle({"type": "answer", "from": "BOB", "yes": false})
	assert_eq(screen.asked, "")
	assert_eq(links.size(), 0)


func test_challenge_accepted_opens_a_room() -> void:
	screen.select("BOB")
	screen.challenge()
	plaza.handle({"type": "answer", "from": "BOB", "yes": true})
	assert_eq(links.size(), 1, "the room of the relay is asked for")
	assert_true(links[0].is_host)
	assert_true(screen.me.busy, "can't be challenged meanwhile")
	links[0].closed.emit("NET_NO_RELAY")
	assert_false(screen.me.busy, "no room: back to walking")
	assert_eq(plaza.last(), {"type": "busy", "busy": false})


func test_challenged_accept_then_code() -> void:
	plaza.handle({"type": "challenge", "from": "BOB"})
	assert_eq(screen.asking, "BOB")
	plaza.handle({"type": "challenge", "from": "BOB"})
	assert_eq(plaza.last(), {"type": "answer", "to": "BOB", "yes": false}, "a second challenge meanwhile is refused")
	screen.accept_challenge()
	assert_eq(plaza.sent[-2], {"type": "answer", "to": "BOB", "yes": true})
	assert_true(screen.me.busy)
	plaza.handle({"type": "code", "from": "NOBODY", "code": "K7QFM"})
	plaza.handle({"type": "code", "from": "BOB", "code": "nope"})
	assert_eq(links.size(), 0, "only Bob's code, and only a code")
	plaza.handle({"type": "code", "from": "BOB", "code": "K7QFM"})
	assert_eq(links.size(), 1)
	assert_false(links[0].is_host)


func test_unanswered_challenge_is_refused() -> void:
	plaza.handle({"type": "challenge", "from": "BOB"})
	screen._process(PlazaScreen.ANSWER_SECONDS + 1.0)
	assert_eq(plaza.last(), {"type": "answer", "to": "BOB", "yes": false})
	assert_eq(screen.asking, "")


func test_launch_has_the_world_button() -> void:
	var launch: LaunchScreen = LaunchScreen.new()
	launch.size = Vector2(1280, 720)
	add_child_autofree(launch)
	launch.setup(Fixture.data())
	launch.name_field.text = "Alice"
	launch._update_name()
	watch_signals(launch)
	launch.friend_button.pressed.emit()
	assert_signal_emitted(launch, "world_requested")
	assert_true(launch.code_button.visible)


func test_chat_on_the_plaza() -> void:
	screen.say("Qui veut se battre ?")
	assert_eq(plaza.last(), {"type": "say", "text": "Qui veut se battre ?"})
	assert_true(screen.world.is_saying("ME"))
	plaza.handle({"type": "said", "id": "BOB", "text": "Moi !"})
	assert_true(screen.world.is_saying("BOB"))
	plaza.handle({"type": "said", "id": "NOBODY", "text": "hé"})
	assert_eq(screen.chat._history.get_child_count(), 2, "only players on the plaza")
	screen.select("BOB")
	screen.toggle_mute()
	assert_false(screen.world.is_saying("BOB"), "muted: the bubble goes")
	plaza.handle({"type": "said", "id": "BOB", "text": "encore"})
	assert_false(screen.world.is_saying("BOB"))
	assert_eq(screen.chat._history.get_child_count(), 2)
	screen.world._process(ChatText.bubble_seconds("Qui veut se battre ?") + 0.1)
	assert_false(screen.world.is_saying("ME"), "the bubble goes after a while")


func test_life_follows_quality() -> void:
	var quality: GameSettings.Quality = GameSettings.quality
	var calm: bool = GameSettings.reduce_motion
	var marks: Dictionary[String, Array] = {"fire": [Vector3.ZERO], "sigil": [Vector3.ZERO], "meadow": [Vector3.ZERO]}
	var counts: Array[int] = []
	for level: GameSettings.Quality in [GameSettings.Quality.LOW, GameSettings.Quality.MEDIUM, GameSettings.Quality.HIGH]:
		GameSettings.quality = level
		var life: PlazaLife = PlazaLife.new()
		add_child_autofree(life)
		life.setup(marks)
		counts.append(life.get_child_count())
	GameSettings.reduce_motion = true
	var still: PlazaLife = PlazaLife.new()
	add_child_autofree(still)
	still.setup(marks)
	GameSettings.quality = quality
	GameSettings.reduce_motion = calm
	assert_eq(counts[0], 1, "low: the fire only")
	assert_gt(counts[1], counts[0])
	assert_gt(counts[2], counts[1], "high: more of it")
	assert_eq(still.get_child_count(), 0, "less motion: nothing moves")
