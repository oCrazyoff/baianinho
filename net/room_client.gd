class_name RoomClient
extends Node
## Conexão com o servidor de salas (WebSocket, igual no PC, no celular e na Web).
## Cria ou entra numa sala, entrega as mensagens e, se a internet cair, volta sozinho
## para o mesmo lugar. Não conhece as regras do jogo.

## Entrou (ou voltou) na sala. `peers` são os outros assentos conectados.
signal joined(seat: int, code: String, peers: Array[int])
signal peer_changed(seat: int, online: bool, left: bool)
signal message(from: int, data: Dictionary)
## A internet caiu e estamos tentando voltar.
signal dropped
## Acabou: "room_not_found", "room_full", "host_left", "offline"...
signal closed(reason: String)

const PING_EVERY: float = 10.0
const PONG_LIMIT: float = 25.0
const CONNECT_LIMIT: float = 10.0
const RETRY_LIMIT: float = 80.0 # o servidor guarda o lugar por 90 s

var seat: int = 0
var code: String = ""

var _socket: WebSocketPeer
var _token: String = ""
var _active: bool = false
var _connect_time: float = 0.0
var _silence: float = 0.0
var _ping: float = 0.0
var _lost_time: float = -1.0 # há quanto tempo caiu (-1 = conectado)
var _retry_in: float = 0.0


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func create_room() -> void:
	_begin("")


func join_room(p_code: String) -> void:
	_begin(p_code)


func is_active() -> bool:
	return _active


func is_host() -> bool:
	return seat == 1


## `to`: assento de destino (só quem criou a sala escolhe; 0 = todos).
func send(data: Dictionary, to: int = 0) -> void:
	if seat == 0 or _socket == null or _socket.get_ready_state() != WebSocketPeer.STATE_OPEN:
		return # quem volta recebe tudo de novo
	var envelope: Dictionary = {"d": data}
	if is_host():
		envelope["to"] = to
	_socket.send_text(NetProtocol.encode(envelope))


## Sai de vez (o servidor libera o lugar; se for quem criou, a sala acaba).
func leave() -> void:
	if _socket != null:
		_socket.close(1000, "left")
		_drain(_socket)
	_reset()


## A despedida ainda precisa sair pela rede depois que esquecemos a conexão.
func _drain(socket: WebSocketPeer) -> void:
	for i: int in 60:
		socket.poll()
		if socket.get_ready_state() == WebSocketPeer.STATE_CLOSED or not is_inside_tree():
			return
		await get_tree().process_frame


func _reset() -> void:
	_active = false
	_socket = null
	seat = 0
	code = ""


func _begin(p_code: String) -> void:
	leave()
	code = p_code
	_token = Crypto.new().generate_random_bytes(16).hex_encode()
	_active = true
	_lost_time = -1.0
	_open()


func _open() -> void:
	var url: String = NetConfig.server_url()
	url += "/create?token=%s" % _token if code == "" else "/join?code=%s&token=%s" % [code, _token]
	_socket = WebSocketPeer.new()
	_socket.inbound_buffer_size = 1 << 18
	_connect_time = 0.0
	_silence = 0.0
	_ping = 0.0
	if _socket.connect_to_url(url) != OK:
		_socket = null


func _process(delta: float) -> void:
	if not _active:
		return
	# Uma parada longa do jogo (aba escondida) não é queda da internet
	delta = minf(delta, 1.0)
	if _lost_time >= 0.0:
		_lost_time += delta
		if _lost_time > RETRY_LIMIT:
			_finish("offline")
			return
	if _socket == null:
		_retry_in -= delta
		if _retry_in <= 0.0:
			_open()
		return
	_socket.poll()
	match _socket.get_ready_state():
		WebSocketPeer.STATE_CONNECTING:
			_connect_time += delta
			if _connect_time > CONNECT_LIMIT:
				_connection_lost()
		WebSocketPeer.STATE_OPEN:
			_connect_time = 0.0
			_silence += delta
			_ping += delta
			if _ping > PING_EVERY:
				_ping = 0.0
				_socket.send_text("ping")
			_read()
			if _socket != null and _silence > PONG_LIMIT:
				_connection_lost()
		WebSocketPeer.STATE_CLOSING:
			_connect_time += delta
			if _connect_time > CONNECT_LIMIT:
				_connection_lost() # o outro lado nem se despediu
		WebSocketPeer.STATE_CLOSED:
			_read()
			if _active and _socket != null:
				if _socket.get_close_code() == 4409:
					_finish("replaced")
				else:
					_connection_lost()


func _read() -> void:
	while _active and _socket != null and _socket.get_available_packet_count() > 0:
		var packet: String = _socket.get_packet().get_string_from_utf8()
		_silence = 0.0
		if packet == "pong":
			continue
		var d: Dictionary = NetProtocol.decode(packet)
		match NetProtocol.text(d, "sys"):
			"welcome":
				seat = NetProtocol.integer(d, "id")
				code = NetProtocol.text(d, "code")
				_lost_time = -1.0
				joined.emit(seat, code, NetProtocol.ints(NetProtocol.list(d, "peers")))
			"peer":
				peer_changed.emit(NetProtocol.integer(d, "id"), bool(d.get("on", false)), bool(d.get("left", false)))
			"closed":
				_finish(NetProtocol.text(d, "reason"))
			"":
				var data: Dictionary = NetProtocol.dict(d, "d")
				if not data.is_empty():
					message.emit(NetProtocol.integer(d, "from"), data)


func _connection_lost() -> void:
	if seat == 0:
		_finish("offline") # nem chegou a entrar
		return
	_socket.close()
	_socket = null
	_retry_in = 1.5
	if _lost_time < 0.0:
		_lost_time = 0.0
		dropped.emit()


func _finish(reason: String) -> void:
	_reset()
	closed.emit(reason)
