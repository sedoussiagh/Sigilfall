class_name PlazaLink
extends Node
## Connection to the plaza of the relay (relay/worker.mjs, class Plaza; docs/09 §11): who is online, where they stand,
## challenges. The match itself goes through a MatchLink. What comes from the relay is checked before use.

signal entered(my_id: String)
signal player_came(player: PlazaPlayer)
signal player_moved(id: String, tile: Vector2i)
signal player_busy(id: String, busy: bool)
signal player_left(id: String)
signal challenged(from_id: String)
signal answered(from_id: String, yes: bool)
signal code_received(from_id: String, code: String)
## A chat line of someone else, already cleaned. Never sent for a muted player.
signal player_said(id: String, text: String)
## `reason` is a key of strings.json.
signal closed(reason: String)

enum State { IDLE, CONNECTING, ENTERING, IN }

const CONNECT_SECONDS: float = 15.0
## A beat every BEAT seconds keeps the connection open; the relay answers it without waking up.
const BEAT: float = 20.0
const SILENCE: float = 60.0
## Tiles the relay accepts.
const TILE_MAX: int = 63
const CLOSE_REASONS: Dictionary[int, String] = {4009: "PLAZA_FULL", 4008: "PLAZA_LOST", 4404: "PLAZA_NO_RELAY"}

var state: State = State.IDLE
var my_id: String = ""
## Everyone else on the plaza, by id.
var players: Dictionary[String, PlazaPlayer] = {}
## Ids of the players whose lines are not shown. Kept here so it lasts through a match.
var muted: Dictionary[String, bool] = {}
var relay_url: String = ProjectSettings.get_setting("network/relay_url", "")

var _socket: WebSocketPeer
var _me: PlazaPlayer
var _since: float
var _beat: float
var _silence: float


## `version`: only players of the same game version meet.
func enter(version: String, me: PlazaPlayer) -> bool:
	if relay_url == "" or state != State.IDLE:
		return false
	_me = me
	_socket = WebSocketPeer.new()
	_socket.inbound_buffer_size = 1 << 18
	if _socket.connect_to_url("%s/plaza/%s" % [relay_url.trim_suffix("/"), version.replace("/", "_")]) != OK:
		_socket = null
		return false
	state = State.CONNECTING
	_since = 0.0
	return true


func move_to(tile: Vector2i) -> void:
	_me.tile = tile
	_send({"type": "move", "x": tile.x, "y": tile.y})


func set_busy(busy: bool) -> void:
	_me.busy = busy
	_send({"type": "busy", "busy": busy})


## `text` must come from ChatText.clean().
func say(text: String) -> void:
	_send({"type": "say", "text": text})


func challenge(id: String) -> void:
	_send({"type": "challenge", "to": id})


func answer(id: String, yes: bool) -> void:
	_send({"type": "answer", "to": id, "yes": yes})


func send_code(id: String, code: String) -> void:
	_send({"type": "code", "to": id, "code": code})


func leave() -> void:
	if _socket != null:
		_socket.close(1000)
	_socket = null
	state = State.IDLE
	players.clear()


func _exit_tree() -> void:
	leave()


func _process(delta: float) -> void:
	if _socket == null:
		return
	_socket.poll()
	match _socket.get_ready_state():
		WebSocketPeer.STATE_CLOSED:
			var reason: String = CLOSE_REASONS.get(_socket.get_close_code(), "PLAZA_LOST" if state == State.IN else "PLAZA_NO_RELAY")
			_lose(reason)
			return
		WebSocketPeer.STATE_OPEN:
			if state == State.CONNECTING:
				state = State.ENTERING
				_send({"type": "enter", "name": _me.name, "hero": String(_me.hero), "x": _me.tile.x, "y": _me.tile.y})
	if state != State.IN:
		_since += delta
		if _since > CONNECT_SECONDS:
			_lose("PLAZA_NO_RELAY")
			return
	while _socket != null and _socket.get_available_packet_count() > 0:
		_silence = 0.0
		var parsed: Variant = JSON.parse_string(_socket.get_packet().get_string_from_utf8())
		if parsed is Dictionary:
			handle(parsed)
	if state == State.IN:
		_beat += delta
		_silence += delta
		if _beat >= BEAT:
			_beat = 0.0
			_send({"type": "beat"})
		if _silence > SILENCE:
			_lose("PLAZA_LOST")


## One message of the relay. Public for the tests.
func handle(message: Dictionary) -> void:
	var kind: Variant = message.get("type")
	if state == State.ENTERING:
		if kind == "welcome" and message.get("id") is String and message.get("players") is Array:
			my_id = message["id"]
			state = State.IN
			for source: Variant in message["players"]:
				_add(source)
			entered.emit(my_id)
		return
	if state != State.IN:
		return
	var id: Variant = message.get("from", message.get("id"))
	match kind:
		"came":
			var player: PlazaPlayer = _add(message.get("player"))
			if player != null:
				player_came.emit(player)
		"moved":
			var tile: Variant = read_tile(message)
			if players.has(str(id)) and tile != null:
				players[id].tile = tile
				player_moved.emit(id, tile)
		"busy":
			if players.has(str(id)) and message.get("busy") is bool:
				players[id].busy = message["busy"]
				player_busy.emit(id, message["busy"])
		"left":
			if players.erase(str(id)):
				player_left.emit(id)
		"challenge":
			if players.has(str(id)):
				challenged.emit(id)
		"answer":
			if players.has(str(id)) and message.get("yes") is bool:
				answered.emit(id, message["yes"])
		"said":
			var text: String = ChatText.clean(str(message.get("text", "")))
			if players.has(str(id)) and text != "" and not muted.has(str(id)):
				player_said.emit(id, text)
		"code":
			var code: String = MatchLink.read_code(str(message.get("code", "")))
			if players.has(str(id)) and code != "":
				code_received.emit(id, code)


func _add(source: Variant) -> PlazaPlayer:
	var player: PlazaPlayer = PlazaPlayer.read(source)
	if player == null or player.id == my_id:
		return null
	players[player.id] = player
	return player


## A tile from a message, or null.
static func read_tile(source: Dictionary) -> Variant:
	var x: Variant = source.get("x")
	var y: Variant = source.get("y")
	if not (x is float or x is int) or not (y is float or y is int):
		return null
	var tile: Vector2i = Vector2i(int(x), int(y))
	if tile.x != x or tile.y != y or tile.x < 0 or tile.y < 0 or tile.x > TILE_MAX or tile.y > TILE_MAX:
		return null
	return tile


func _send(message: Dictionary) -> void:
	if _socket != null and _socket.get_ready_state() == WebSocketPeer.STATE_OPEN:
		_socket.send_text(JSON.stringify(message))


func _lose(reason: String) -> void:
	leave()
	closed.emit(reason)
