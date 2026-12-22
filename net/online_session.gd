class_name OnlineSession
extends Node
## Junta a conexão (RoomClient) com quem roda a partida (MatchServer, só no aparelho de
## quem criou a sala). Para o jogo tanto faz de que lado ele está: manda com `send` e
## recebe por `message`, inclusive as próprias tacadas.

signal message(data: Dictionary)
## A internet caiu (true) ou voltou (false).
signal trouble(lost: bool)
## Acabou, com o motivo já escrito para a pessoa.
signal ended(text: String)

const REASONS: Dictionary = {
	"room_not_found": "Não achei essa sala. Confira o código.",
	"room_full": "Essa sala já está cheia.",
	"in_match": "A partida dessa sala já começou.",
	"version": "As versões do jogo são diferentes. Atualizem os dois para jogar juntos.",
	"host_left": "Quem criou a sala saiu.",
	"offline": "Não deu para conectar. Confira a internet e tente de novo.",
	"replaced": "Você entrou nesta sala em outro lugar.",
	"server_error": "O servidor teve um problema. Tente de novo daqui a pouco.",
}

var server: MatchServer # só para quem criou a sala
## Até quando o online está parado pelo limite grátis do dia (0 = funcionando).
var closed_until: int = 0
var _client := RoomClient.new()
var _hello: Dictionary = {}
var _loopback: Array[Dictionary] = []
var _entered: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_client)
	_client.joined.connect(_on_joined)
	_client.peer_changed.connect(_on_peer_changed)
	_client.message.connect(_on_message)
	_client.dropped.connect(func() -> void: trouble.emit(true))
	_client.closed.connect(func(reason: String) -> void: _end(reason))


func is_active() -> bool:
	return _client.is_active()


func room_code() -> String:
	return _client.code


## Cria uma sala ou, com `code`, entra na de alguém.
func open(profile: PlayerProfile, code: String = "") -> void:
	leave()
	_hello = {"type": "hello", "v": NetProtocol.VERSION, "name": profile.name, "level": profile.level, "character": profile.character}
	if code == "":
		server = MatchServer.new(_deliver, int(Time.get_unix_time_from_system() * 1000.0))
		server.map = profile.map
		server.cards_on = profile.cards_on
		_client.create_room()
	else:
		_client.join_room(code)


## A pessoa mudou o nome ou o personagem com a sala aberta.
func update_profile(profile: PlayerProfile) -> void:
	if not is_active():
		return
	_hello["name"] = profile.name
	_hello["character"] = profile.character
	send({"type": "profile", "name": profile.name, "character": profile.character})


func send(data: Dictionary) -> void:
	if server != null:
		server.handle(1, NetProtocol.decode(NetProtocol.encode(data)))
	else:
		_client.send(data)


func leave() -> void:
	if server != null and _entered:
		server.remove(1) # no 1v1, os outros ainda recebem o fim da partida
	_client.leave()
	_clear()


func _clear() -> void:
	server = null
	_entered = false
	_loopback.clear()


func _end(reason: String) -> void:
	if reason == "daily_limit":
		closed_until = _client.back_at
	_client.leave()
	_clear()
	ended.emit(limit_text() if reason == "daily_limit" else String(REASONS.get(reason, "A conexão com a sala acabou.")))


## Aviso enquanto o online está parado ("" = pode jogar).
func limit_text() -> String:
	var now: float = Time.get_unix_time_from_system()
	if now >= closed_until:
		return ""
	return back_text(closed_until, int(now), int(Time.get_time_zone_from_system()["bias"]))


## `bias`: minutos do fuso da pessoa em relação ao UTC.
static func back_text(back_at: int, now: int, bias: int) -> String:
	var local: int = back_at + bias * 60
	var days: int = local / 86400 - (now + bias * 60) / 86400
	var clock: Dictionary = Time.get_datetime_dict_from_unix_time(local)
	return "O online atingiu o limite grátis do dia. Volta %s às %02d:%02d." % ["hoje" if days == 0 else "amanhã", clock["hour"], clock["minute"]]


## Mensagem do MatchServer para um assento.
func _deliver(seat: int, data: Dictionary) -> void:
	if seat == 1:
		_loopback.append(NetProtocol.decode(NetProtocol.encode(data)))
	else:
		_client.send(data, seat)


func _on_joined(seat: int, _code: String, peers: Array[int]) -> void:
	var back: bool = _entered
	_entered = true
	if server == null:
		send(_hello) # na volta, isso também pede a partida inteira de novo
	elif not back:
		send(_hello)
	else:
		for other: int in server.seats.keys():
			server.set_online(other, other == seat or other in peers)
		server.sync_all()
	if back:
		trouble.emit(false)


func _on_peer_changed(seat: int, online: bool, left: bool) -> void:
	if server == null:
		return
	if left:
		server.remove(seat)
	elif not online:
		server.set_online(seat, false)
	# Quem chega se apresenta com "hello"


func _on_message(from: int, data: Dictionary) -> void:
	if server != null:
		server.handle(from, data)
	elif NetProtocol.text(data, "type") == "refused":
		_end(NetProtocol.text(data, "reason"))
	else:
		message.emit(data)


func _physics_process(_delta: float) -> void:
	if server != null and _entered:
		server.tick()
	while not _loopback.is_empty():
		message.emit(_loopback.pop_front())
