class_name MatchChat
extends Control
## Talk during a match with a friend: a chat box, a bubble over the hero who speaks, the line in the match log.
## Added on top of a MatchScreen by main.gd; only the two players see it, through their MatchLink.

const NAME_COLORS: Array[Color] = [Color("8fc7ff"), Color("ff9a8f")]

var screen: MatchScreen
var link: MatchLink
var chat: ChatBox = ChatBox.new()
## Per player: what they say now, and for how many seconds more.
var _said: Array[Array] = [[], []]


static func attach(match_screen: MatchScreen, match_link: MatchLink) -> MatchChat:
	var overlay: MatchChat = MatchChat.new()
	overlay.screen = match_screen
	overlay.link = match_link
	overlay.size = match_screen.size
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	match_screen.add_child(overlay)
	return overlay


func _ready() -> void:
	add_child(chat)
	var area: Rect2 = screen.hud.board_rect()
	chat.position = Vector2(area.position.x + 8.0, area.end.y - 230.0)
	chat.size = Vector2(ChatBox.WIDTH, 222.0)
	chat.alignment = BoxContainer.ALIGNMENT_END
	chat.sent.connect(say)
	# The match reads its keys before any field: none of them while writing.
	chat.field.focus_entered.connect(func() -> void: screen.set_process_input(false))
	chat.field.focus_exited.connect(func() -> void: screen.set_process_input(true))
	link.said.connect(func(text: String) -> void: hear(1 - screen.options.local_player, text))


func say(text: String) -> void:
	hear(screen.options.local_player, text)
	link.say(text)


## A line of either player: bubble, chat box, log.
func hear(player: int, text: String) -> void:
	_said[player] = [text, ChatText.bubble_seconds(text)]
	var who: String = EventText.player_name(player)
	chat.add_line(who, text, NAME_COLORS[player])
	screen.hud.add_log("%s : %s" % [who, text])


func is_saying(player: int) -> bool:
	return not _said[player].is_empty()


func _process(delta: float) -> void:
	for player: int in 2:
		if not _said[player].is_empty():
			_said[player][1] -= delta
			if _said[player][1] <= 0.0:
				_said[player] = []
	queue_redraw()


func _draw() -> void:
	if screen.board == null:
		return
	var tips: Array[Vector2] = [screen.board.head_of(0) - position, screen.board.head_of(1) - position]
	var lifts: Array[float] = [0.0, 0.0]
	if is_saying(0) and is_saying(1):
		# Heroes side by side: the bubble of the one higher on screen goes over the other one.
		var boxes: Array[Rect2] = [SpeechBubble.box(self, tips[0], _said[0][0]), SpeechBubble.box(self, tips[1], _said[1][0])]
		if boxes[0].grow(4.0).intersects(boxes[1]):
			var upper: int = 0 if tips[0].y <= tips[1].y else 1
			lifts[upper] = boxes[upper].end.y - boxes[1 - upper].position.y + 6.0
	for player: int in 2:
		if is_saying(player):
			SpeechBubble.draw(self, tips[player], _said[player][0], clampf(_said[player][1] * 2.0, 0.0, 1.0), lifts[player])


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_ENTER, KEY_KP_ENTER]:
		chat.open()
		get_viewport().set_input_as_handled()
