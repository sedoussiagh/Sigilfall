extends GutTest
## The plaza (docs/09 §11): its map, what the game accepts from the relay, and a challenge seen from both sides.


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
		{"id": "BOB", "name": "Bob_7", "hero": "kael", "x": 3, "y": 4, "busy": false},
		{"id": "BAD", "name": "<script>", "hero": "kael", "x": 3, "y": 4},
		{"id": "FAR", "name": "Faraway", "hero": "kael", "x": 300, "y": 4}]})


func test_map_has_room_to_walk() -> void:
	var map: MapDef = PlazaScreen.load_map(Fixture.data().rules)
	assert_eq(map.size, Vector2i(21, 15))
	assert_true(screen.world.is_walkable(map.center))
	var steps: Array[Vector2i] = screen.world.path(Vector2i(0, 0), Vector2i(20, 14))
	assert_between(steps.size(), 20, 26, "in 8 directions, around ruins and ponds")
	var from: Vector2i = Vector2i(0, 0)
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
	assert_eq(screen.world.path(Vector2i(0, 0), Vector2i(1, 1)), [] as Array[Vector2i], "no way onto a wall")
	assert_true(map.is_floor(screen.world.free_tile(Vector2i(1, 1))))


func test_only_readable_players_are_shown() -> void:
	assert_eq(plaza.state, PlazaLink.State.IN)
	assert_eq(plaza.players.keys(), ["BOB"])
	assert_true(screen.world.has_hero("ME") and screen.world.has_hero("BOB"))
	plaza.handle({"type": "moved", "id": "BOB", "x": 2.5, "y": 4})
	plaza.handle({"type": "moved", "id": "NOBODY", "x": 2, "y": 4})
	assert_eq(plaza.players["BOB"].tile, Vector2i(3, 4), "half a tile refused")
	plaza.handle({"type": "moved", "id": "BOB", "x": 5, "y": 4})
	assert_eq(screen.world.goal_of("BOB"), Vector2i(5, 4))
	plaza.handle({"type": "came", "player": {"id": "CAT", "name": "Cathy", "hero": "nyra", "x": 9, "y": 9}})
	assert_eq(screen._count.text, tr("PLAZA_ONLINE") % 3)
	plaza.handle({"type": "left", "id": "CAT"})
	assert_false(screen.world.has_hero("CAT"))


func test_click_walks_and_tells_the_relay() -> void:
	screen.world.walk("ME", Vector2i(12, 7))
	plaza.move_to(screen.world.goal_of("ME"))
	assert_eq(plaza.last(), {"type": "move", "x": 12, "y": 7})
	screen.world._process(10.0)
	assert_eq(screen.world.tile_of("ME"), Vector2i(12, 7))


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
