class_name MatchLink
extends Node
## Connection between two windows of the game: one creates the match, the other joins it. Either directly (same PC or
## same network), or through the relay (relay/worker.mjs), where a short code finds the match.
## Only commands travel; both sides run the same rules (docs/09 section 2). Messages are JSON texts,
## checked before use: what comes from the other side is never trusted.

## Both players and their heroes are known: the match can start.
signal started(options: MatchOptions, match_seed: int)
signal command_received(cmd: Command, state_hash: int)
## The friend wants to play again.
signal rematch_asked
## A chat line of the friend, already cleaned (ChatText).
signal said(text: String)
## The relay has opened a match: the friend needs this code.
signal code_received(code: String)
## `reason` is a key of strings.json.
signal closed(reason: String)

## CALLING: waiting for the code of the relay.
enum State { IDLE, CALLING, WAITING, JOINING, GREETING, READY }

const PORT: int = 24242
const JOIN_SECONDS: float = 6.0
const RELAY_SECONDS: float = 15.0
const CODE_LENGTH: int = 5
## A sign of life every BEAT seconds. Nothing at all for SILENCE seconds: the friend is gone.
const BEAT: float = 10.0
const SILENCE: float = 45.0
## Why the relay closes: relay/worker.mjs.
const CLOSE_REASONS: Dictionary[int, String] = {4001: "NET_LEFT", 4002: "NET_TOO_LATE", 4404: "NET_NO_CODE"}

var state: State = State.IDLE
var is_host: bool = false
## Hero (a key of GameData.heroes) and name chosen in this window.
var hero: StringName
var player_name: String
var use_timer: bool = true
## Chosen by the host: a map, or MatchOptions.RANDOM_MAP.
var map_id: StringName = MatchOptions.RANDOM_MAP

var relay_url: String = ProjectSettings.get_setting("network/relay_url", "")

var _data: GameData
var _server: TCPServer
var _stream: StreamPeerTCP
var _socket: WebSocketPeer
## Reads from _stream or _socket.
var _packets: PacketPeer
var _silence: float
var _beat: float
var _since: float
var _friend_hero: StringName
var _friend_name: String
var _wants_again: bool = false
var _friend_wants_again: bool = false


func setup(game_data: GameData, my_hero: StringName, my_name: String) -> void:
	_data = game_data
	hero = my_hero
	player_name = my_name


## False if another window already waits on this PC.
func host(port: int = PORT) -> bool:
	_server = TCPServer.new()
	is_host = true
	if _server.listen(port) != OK:
		_server = null
		return false
	state = State.WAITING
	return true


func join(address: String, port: int = PORT) -> bool:
	_stream = StreamPeerTCP.new()
	is_host = false
	if _stream.connect_to_host(address.strip_edges(), port) != OK:
		return false
	state = State.JOINING
	_since = 0.0
	return true


## Through the relay: code_received gives what the friend must type.
func host_online() -> bool:
	is_host = true
	return _call("/host", State.CALLING)


func join_online(code: String) -> bool:
	is_host = false
	return _call("/join/" + code, State.JOINING)


## The code in what a player typed, or "" if it looks like something else.
static func read_code(text: String) -> String:
	var code: String = text.replace(" ", "").replace("-", "").to_upper()
	if code.length() != CODE_LENGTH:
		return ""
	for letter: String in code:
		if not letter in "ABCDEFGHJKMNPQRSTUVWXYZ23456789":
			return ""
	return code


func _call(path: String, next: State) -> bool:
	_socket = WebSocketPeer.new()
	# Keeps the box and the relay from closing a quiet connection.
	_socket.heartbeat_interval = 20.0
	if _socket.connect_to_url(relay_url + path) != OK:
		_socket = null
		return false
	state = next
	_since = 0.0
	return true


## Addresses a friend on the same network can type.
static func local_addresses() -> Array[String]:
	var found: Array[String] = []
	for address: String in IP.get_local_addresses():
		if address.begins_with("192.168.") or address.begins_with("10.") or address.get_slice(".", 0) == "172":
			found.append(address)
	return found


func friend_name() -> String:
	return _friend_name


func friend_player() -> int:
	return 1 if is_host else 0


func send_command(cmd: Command, state_hash: int) -> void:
	_send({"type": "command", "command": cmd.to_dict(), "hash": state_hash})


## `my_hero`: a ClassDef.key, maybe another one than in the last match.
## `text` must come from ChatText.clean().
func say(text: String) -> void:
	_send({"type": "say", "text": text})


func ask_rematch(my_hero: StringName = hero) -> void:
	hero = my_hero
	_wants_again = true
	_send({"type": "again", "hero": String(hero)})
	_start_if_both_agree()


## Leaves without a signal: for this window's own choice.
func leave() -> void:
	state = State.IDLE
	if _stream != null:
		_stream.disconnect_from_host()
		_stream = null
	if _server != null:
		_server.stop()
		_server = null
	if _socket != null:
		_socket.close()
		# Sends the goodbye now: nobody polls after this.
		_socket.poll()
		_socket = null
	_packets = null


func _exit_tree() -> void:
	leave()


func _process(delta: float) -> void:
	if _socket != null and state not in [State.GREETING, State.READY]:
		_wait_for_relay(delta)
		return
	match state:
		State.WAITING:
			if _server.is_connection_available():
				_stream = _server.take_connection()
				_greet()
		State.JOINING:
			_since += delta
			_stream.poll()
			if _stream.get_status() == StreamPeerTCP.STATUS_CONNECTED:
				_greet()
			elif _stream.get_status() != StreamPeerTCP.STATUS_CONNECTING or _since > JOIN_SECONDS:
				_close("NET_NOBODY")
		State.GREETING, State.READY:
			_silence += delta
			_beat += delta
			if _beat > BEAT:
				_beat = 0.0
				_send({"type": "ping"})
			_receive()


func _wait_for_relay(delta: float) -> void:
	_since += delta
	_socket.poll()
	while state in [State.CALLING, State.WAITING, State.JOINING] and _socket.get_available_packet_count() > 0:
		var message: Variant = JSON.parse_string(_socket.get_packet().get_string_from_utf8())
		var kind: Variant = message.get("type") if message is Dictionary else null
		if kind == "code" and state == State.CALLING:
			state = State.WAITING
			code_received.emit(str(message.get("code")))
		elif kind == "joined" and state != State.CALLING:
			_packets = _socket
			_greet()
			return
	if _socket == null:
		return
	if _socket.get_ready_state() == WebSocketPeer.STATE_CLOSED:
		_close(CLOSE_REASONS.get(_socket.get_close_code(), "NET_NO_RELAY"))
	elif state != State.WAITING and _since > RELAY_SECONDS:
		_close("NET_NO_RELAY")


func _greet() -> void:
	if _stream != null:
		_stream.set_no_delay(true)
		_packets = PacketPeerStream.new()
		(_packets as PacketPeerStream).stream_peer = _stream
	state = State.GREETING
	_silence = 0.0
	_beat = 0.0
	_send({"type": "hello", "rules": _version(), "name": player_name, "hero": String(hero)})


## Two builds with different numbers would not agree: both the rules and the game must be the same.
func _version() -> String:
	return version_of(_data)


## Two games can play together only with the same rules and the same build.
static func version_of(data: GameData) -> String:
	return "%s/%s" % [data.rules.rules_version, ProjectSettings.get_setting("application/config/version", "")]


func _is_open() -> bool:
	if _socket != null:
		return _socket.get_ready_state() == WebSocketPeer.STATE_OPEN
	return _stream != null and _stream.get_status() == StreamPeerTCP.STATUS_CONNECTED


func _receive() -> void:
	if _socket != null:
		_socket.poll()
	else:
		_stream.poll()
	while state in [State.GREETING, State.READY] and _packets.get_available_packet_count() > 0:
		_silence = 0.0
		var message: Variant = JSON.parse_string(_packets.get_packet().get_string_from_utf8())
		if not message is Dictionary or not _handle(message):
			_lose("NET_BAD_MESSAGE")
			return
	if state not in [State.GREETING, State.READY]:
		return
	if not _is_open():
		_lose("NET_LEFT" if _socket == null else CLOSE_REASONS.get(_socket.get_close_code(), "NET_CUT"))
	elif _silence > SILENCE:
		_lose("NET_CUT")


## On the same network, a stranger who leaves or talks nonsense before the match doesn't stop the host from waiting.
func _lose(reason: String) -> void:
	if is_host and state == State.GREETING and _socket == null:
		_stream.disconnect_from_host()
		_stream = null
		state = State.WAITING
	else:
		_close(reason)


## False if the message isn't one this window can accept now.
func _handle(message: Dictionary) -> bool:
	match message.get("type"):
		"ping":
			return true
		"hello":
			return state == State.GREETING and _on_hello(message)
		"start":
			return not is_host and state != State.IDLE and _on_start(message)
		"command":
			var cmd: Command = read_command(message.get("command"))
			if state != State.READY or cmd == null or cmd.player != friend_player():
				return false
			command_received.emit(cmd, int(_number(message.get("hash"))))
			return true
		"say":
			# A bad line is dropped, never a reason to stop the match.
			var text: String = ChatText.clean(str(message.get("text", "")))
			if state == State.READY and text != "":
				said.emit(text)
			return true
		"again":
			if state != State.READY:
				return false
			# Older windows send no hero: the friend keeps the same.
			var next: StringName = StringName(str(message.get("hero", _friend_hero)))
			if not _data.heroes.has(next) or not AbilityResolver.supports(_data.heroes[next]):
				return false
			_friend_hero = next
			_friend_wants_again = true
			rematch_asked.emit()
			_start_if_both_agree()
			return true
	return false


func _on_hello(message: Dictionary) -> bool:
	if message.get("rules") != _version():
		_close("NET_OTHER_VERSION")
		return true
	_friend_hero = StringName(str(message.get("hero")))
	if not _data.heroes.has(_friend_hero) or not AbilityResolver.supports(_data.heroes[_friend_hero]):
		return false
	_friend_name = PlayerName.clean(str(message.get("name")))
	state = State.READY
	if _server != null:
		_server.stop()
		_server = null
	if is_host:
		_start(randi() & 0x7FFFFFFF)
	return true


func _on_start(message: Dictionary) -> bool:
	if state != State.READY:
		return false
	map_id = StringName(str(message.get("map")))
	if map_id != MatchOptions.RANDOM_MAP and not _data.maps.has(map_id):
		return false
	use_timer = message.get("timer") == true
	_emit_start(int(_number(message.get("seed"))))
	return true


func _start_if_both_agree() -> void:
	if is_host and _wants_again and _friend_wants_again:
		_start(randi() & 0x7FFFFFFF)


func _start(match_seed: int) -> void:
	_send({"type": "start", "seed": match_seed, "timer": use_timer, "map": String(map_id)})
	_emit_start(match_seed)


func _emit_start(match_seed: int) -> void:
	_wants_again = false
	_friend_wants_again = false
	var options: MatchOptions = MatchOptions.new()
	options.opponent = MatchOptions.Opponent.FRIEND
	options.link = self
	options.use_timer = use_timer
	options.map_id = map_id
	options.local_player = 1 - friend_player()
	options.class_ids = [hero, _friend_hero]
	options.names = [player_name, _friend_name]
	if not is_host:
		options.class_ids.reverse()
		options.names.reverse()
	started.emit(options, match_seed)


func _send(message: Dictionary) -> void:
	if _packets == null or not _is_open():
		return
	if _socket != null:
		_socket.send_text(JSON.stringify(message))
	else:
		_packets.put_packet(JSON.stringify(message).to_utf8_buffer())


func _close(reason: String) -> void:
	leave()
	closed.emit(reason)


static func _number(value: Variant) -> float:
	return value if value is float or value is int else 0.0


## Null if the text doesn't describe a command. The rules engine then says if it is legal.
static func read_command(source: Variant) -> Command:
	if not source is Dictionary or not source.get("type") is String or not source.get("player") is float:
		return null
	if source.has("ability") and not source["ability"] is String:
		return null
	if source.has("boon") and not source["boon"] is String:
		return null
	var tiles: Array = []
	if source.has("target"):
		tiles.append(source["target"])
	if source.has("second"):
		tiles.append(source["second"])
	if source.has("path"):
		if not source["path"] is Array:
			return null
		tiles.append_array(source["path"])
	for tile: Variant in tiles:
		if not tile is Array or tile.size() != 2 or not tile[0] is float or not tile[1] is float:
			return null
	return Command.from_dict(source)
