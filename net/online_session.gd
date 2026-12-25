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
	"in_match": "A partida (ou o torneio) dessa sala já começou.",
	"version": "A sala está em outra versão do jogo. Quando todos atualizarem, entre de novo.",
	"host_left": "Quem criou a sala saiu.",
	"offline": "Não deu para conectar. Confira a internet e tente de novo.",
	"replaced": "Você entrou nesta sala em outro lugar.",
	"server_error": "O servidor teve um problema. Tente de novo daqui a pouco.",
}

const FREEZE_LIMIT: float = 3.0 # o jogo ficou parado por mais que isso: pode ter perdido coisa
const BEAT_EVERY: float = 4.0 # quem manda dá sinal de vida, se não tiver nada para dizer
const HOST_SILENCE: float = 11.0

var server: MatchServer # só para quem criou a sala
## Campeonato contra bots: o MatchServer roda aqui e nada passa pela internet.
var solo: bool = false
## Até quando o online está parado pelo limite grátis do dia (0 = funcionando).
var closed_until: int = 0
var _client := RoomClient.new()
var _hello: Dictionary = {}
var _loopback: Array[Dictionary] = []
var _entered: bool = false
var _refused: Dictionary = {} # sala que me recusou por estar em outra versão
var _resumed: bool = false # refiz a minha sala depois de atualizar o jogo
var _lost: bool = false # a internet daqui caiu
var _host_away: bool = false # a internet de quem criou a sala caiu
var _refreshing: bool = false # ficou parado e está pedindo a partida de novo
var _seen_at: float = 0.0 # hora do último quadro
var _calm_until: float = 0.0 # montar a mesa pode travar uns segundos: não conta
var _host_quiet: float = 0.0 # há quanto tempo quem manda não diz nada
var _unheard: Dictionary = {} # em quem criou: assento -> há quanto tempo não recebe nada


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_client)
	_client.joined.connect(_on_joined)
	_client.peer_changed.connect(_on_peer_changed)
	_client.message.connect(_on_message)
	_client.dropped.connect(func() -> void:
		_lost = true
		trouble.emit(true))
	_client.alive.connect(func() -> void:
		if server != null:
			_refreshing = false)
	_client.closed.connect(func(reason: String) -> void: _end(reason))


func is_active() -> bool:
	return solo or _client.is_active()


## Por que esta tela está desatualizada ("" = está em dia).
func problem() -> String:
	if not _entered or solo:
		return ""
	if _lost:
		return "A internet caiu. Tentando voltar..."
	if _refreshing:
		return "Atualizando a partida..."
	if _host_away or _host_quiet > HOST_SILENCE:
		return "Esperando quem criou a sala voltar..."
	return ""


## A tacada foi e a resposta não vem: confere se a conexão ainda vale. Se não valer, ela é
## refeita, e a partida inteira chega de novo.
func check_connection() -> void:
	if not solo:
		_client.check_alive()


## O jogo ficou parado (celular guardado, computador dormindo): pede a partida como está agora.
func _refresh() -> void:
	_refreshing = true
	_client.check_alive()
	if server == null:
		_client.send({"type": "sync"})


func _process(delta: float) -> void:
	if solo:
		return
	var now: float = Time.get_unix_time_from_system()
	if _entered and now - _seen_at > FREEZE_LIMIT and now > _calm_until:
		_refresh()
	_seen_at = now
	if not _entered or _lost:
		return
	delta = minf(delta, 0.25)
	if server == null:
		_host_quiet += delta
	elif server.in_match():
		# Conta por pessoa: falar com uma não é falar com todas (quem mira não recebe a própria mira)
		for seat: int in server.seats:
			if seat == 1:
				continue
			_unheard[seat] = float(_unheard.get(seat, 0.0)) + delta
			if _unheard[seat] > BEAT_EVERY:
				_deliver(seat, {"type": "beat"})


## Na Web, a aba escondida para de andar. Com a sala aberta isso travaria os outros.
func _keep_awake(on: bool) -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window.keepGameAwake && window.keepGameAwake(%s)" % on, true)


func room_code() -> String:
	return _client.code


## Por que as versões não combinam e quem precisa atualizar. `theirs`: protocolo de quem criou a
## sala (0 = versão antiga, que ainda não dizia).
static func version_text(theirs: int, mine: int, web: bool) -> String:
	if theirs > mine:
		return "Seu jogo está desatualizado. " + ("Recarregue a página para jogar." if web else "Baixe a versão nova para jogar.")
	if theirs > 0:
		return "Quem criou a sala está com uma versão antiga e precisa atualizar o jogo."
	return String(REASONS["version"])


## Cria uma sala ou, com `code`, entra na de alguém.
func open(profile: PlayerProfile, code: String = "") -> void:
	leave()
	_keep_awake(true)
	_set_hello(profile)
	if code == "":
		_create_server(profile.map, profile.cards_on, 1, 7)
		_client.create_room()
	else:
		_client.join_room(code)


## Campeonato contra bots, com `places` vagas (4 ou 8). Funciona sem internet.
func open_solo(profile: PlayerProfile, places: int, difficulty: int, balls: int) -> void:
	leave()
	solo = true
	_set_hello(profile)
	_create_server(profile.map, profile.cards_on, difficulty, balls)
	server.solo = true
	server.set_size(places, true)
	send(_hello)
	_loopback.clear() # aqui não há sala para mostrar: vai direto para a chave
	_entered = true
	server.start()


func _set_hello(profile: PlayerProfile) -> void:
	_hello = {"type": "hello", "v": NetProtocol.VERSION, "name": profile.name, "level": profile.level, "title": Titles.worn(profile), "character": profile.worn_character(), "power": profile.power_in(not solo), "deck": profile.deck_in(not solo), "story": profile.unlock_step(not solo), "outfit": profile.worn_outfit()}


func _create_server(map: String, cards: bool, difficulty: int, balls: int = 7) -> void:
	server = MatchServer.new(_deliver, int(Time.get_unix_time_from_system() * 1000.0))
	server.set_options(map, cards, difficulty, balls)


## O que é preciso para voltar a esta sala depois de atualizar o jogo ({} = fora de sala).
func ticket() -> Dictionary:
	if not _entered or solo:
		return _refused
	var t: Dictionary = {"code": _client.code, "token": _client.token()}
	if server != null:
		t.merge({"host": true, "map": server.map, "cards": server.cards_on, "difficulty": server.difficulty, "size": server.slots.size(), "cup": server.cup_on, "balls": server.balls})
	return t


## Volta para a sala de um `ticket`. Quem criou refaz a sala e pede para todos se apresentarem.
func resume(profile: PlayerProfile, t: Dictionary) -> void:
	leave()
	_keep_awake(true)
	_set_hello(profile)
	if bool(t.get("host", false)):
		_create_server(NetProtocol.text(t, "map"), bool(t.get("cards", true)), NetProtocol.integer(t, "difficulty", 1), NetProtocol.integer(t, "balls", 7))
		server.set_size(NetProtocol.integer(t, "size", 2), bool(t.get("cup", false)))
		_resumed = true
	_client.resume(NetProtocol.text(t, "code"), NetProtocol.text(t, "token", 64))


## A pessoa mudou o nome ou o personagem com a sala aberta.
func update_profile(profile: PlayerProfile) -> void:
	if solo or not is_active():
		return
	_hello["name"] = profile.name
	_hello["character"] = profile.worn_character()
	_hello["power"] = profile.power_in(true)
	_hello["deck"] = profile.deck_in(true)
	_hello["outfit"] = profile.worn_outfit()
	send({"type": "profile", "name": profile.name, "character": profile.worn_character(), "power": _hello["power"], "deck": _hello["deck"], "outfit": profile.worn_outfit()})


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
	_refused = {}
	server = null
	solo = false
	_entered = false
	_resumed = false
	_lost = false
	_host_away = false
	_refreshing = false
	_host_quiet = 0.0
	_loopback.clear()
	_unheard.clear()
	_keep_awake(false)


func _end(reason: String, text: String = "") -> void:
	if reason == "daily_limit":
		closed_until = _client.back_at
	var room: Dictionary = {"code": _client.code, "token": _client.token()} if reason == "version" else {}
	_client.leave()
	_clear()
	_refused = room
	if text != "":
		ended.emit(text)
		return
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
		_unheard[seat] = 0.0
		_client.send(data, seat)


func _on_joined(seat: int, _code: String, peers: Array[int]) -> void:
	var back: bool = _entered
	_entered = true
	_lost = false
	_host_quiet = 0.0
	_host_away = server == null and not 1 in peers
	if server != null:
		_refreshing = false
	_seen_at = Time.get_unix_time_from_system()
	if server == null:
		send(_hello) # na volta, isso também pede a partida inteira de novo
	elif not back:
		send(_hello)
		if _resumed:
			_client.send({"type": "who"})
	else:
		for other: int in server.seats.keys():
			server.set_online(other, other == seat or other in peers)
		server.sync_all()
	if back:
		trouble.emit(false)


func _on_peer_changed(seat: int, online: bool, left: bool) -> void:
	if server == null:
		if seat == 1:
			_host_away = not online # quando volta, ele manda a partida de novo
		return
	if left:
		server.remove(seat)
	elif not online:
		server.set_online(seat, false)
	# Quem chega se apresenta com "hello"


func _on_message(from: int, data: Dictionary) -> void:
	if server != null:
		server.handle(from, data)
		return
	_host_quiet = 0.0
	_host_away = false # se chegou mensagem dele, ele está aí
	if NetProtocol.text(data, "type") in ["start", "room"]:
		_refreshing = false
		_calm_until = Time.get_unix_time_from_system() + 6.0
	if NetProtocol.text(data, "type") == "beat":
		return
	elif NetProtocol.text(data, "type") == "who":
		send(_hello)
	elif NetProtocol.text(data, "type") == "refused":
		var why: String = NetProtocol.text(data, "reason")
		if why == "version":
			_end(why, version_text(NetProtocol.integer(data, "v"), NetProtocol.VERSION, OS.has_feature("web")))
		else:
			_end(why)
	else:
		message.emit(data)


func _physics_process(_delta: float) -> void:
	if solo and get_tree().paused:
		return
	if server != null and _entered:
		server.tick()
	while not _loopback.is_empty():
		message.emit(_loopback.pop_front())
