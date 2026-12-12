class_name FakeRelay
extends Node
## Does what relay/worker.mjs does, for one match, inside the tests.

const CODE: String = "K7QFM"

var _server: TCPServer = TCPServer.new()
var _greeted: Array[bool] = []
var _players: Array[WebSocketPeer] = []


func start(port: int) -> void:
	_server.listen(port)


func _process(_delta: float) -> void:
	if _server.is_connection_available():
		var socket: WebSocketPeer = WebSocketPeer.new()
		socket.accept_stream(_server.take_connection())
		_players.append(socket)
		_greeted.append(false)
	for i: int in _players.size():
		var player: WebSocketPeer = _players[i]
		player.poll()
		if player.get_ready_state() == WebSocketPeer.STATE_OPEN and not _greeted[i]:
			_greeted[i] = true
			_welcome(i)
		while player.get_available_packet_count() > 0:
			var text: String = player.get_packet().get_string_from_utf8()
			if _players.size() > 1:
				_players[1 - i].send_text(text)
		if player.get_ready_state() == WebSocketPeer.STATE_CLOSED and _players.size() > 1:
			_players[1 - i].close(4001)


func _welcome(i: int) -> void:
	if i == 0 and _players[0].get_requested_url().ends_with("/host"):
		_players[0].send_text(JSON.stringify({"type": "code", "code": CODE}))
	elif i == 1 and _players[1].get_requested_url().ends_with("/join/" + CODE):
		for player: WebSocketPeer in _players:
			player.send_text('{"type":"joined"}')
	else:
		_players[i].close(4404)
