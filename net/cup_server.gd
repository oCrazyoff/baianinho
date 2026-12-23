class_name CupServer
extends RefCounted
## Roda o torneio dentro da sala (MatchServer em Step.CUP). Cada confronto é um MatchServer só
## dele. Os confrontos da mesma fase correm ao mesmo tempo; quem acaba (ou já perdeu) assiste a
## uma mesa que ainda está jogando, e a final junta todo mundo. Bot contra bot é decidido na hora.
##
## Quem sai no meio perde a partida; se já tinha vencido a fase, um bot fica no lugar.

const INTRO: float = 8.0 # a chave na tela antes da primeira fase
const SHOW_RESULT: float = 5.0 # o resultado na tela antes de ir para outra mesa
const BREAK: float = 9.0
const BREAK_BOTS: float = 3.5 # fase só de bots
const DONE_LIMIT: float = 90.0 # ninguém voltou para a sala: volta sozinho

enum Phase { BREAK, PLAY, DONE }

var cup: Cup
var games: int # cada partida tem um número só dela
var phase: int = Phase.BREAK
var finished: bool = false # hora de voltar para a sala
var out: Callable
var seats: Dictionary # os mesmos assentos da sala
var options: Dictionary # {"map", "cards", "difficulty", "balls", "solo"}
var _rng := RandomNumberGenerator.new()
var _tables: Array[MatchServer] = [] # um por confronto da fase; null = decidido e fechado
var _over: Array[float] = [] # há quanto tempo cada mesa acabou (-1 = jogando)
var _at: Dictionary = {} # assento -> mesa em que está, jogando ou assistindo
var _time: float = 0.0
var _wait: float = INTRO


func _init(p_out: Callable, p_seats: Dictionary, people: Array[Dictionary], p_options: Dictionary, p_games: int, seed_value: int) -> void:
	out = p_out
	seats = p_seats
	options = p_options
	games = p_games
	_rng.seed = seed_value
	cup = Cup.create(people, _rng)


func tick(dt: float) -> void:
	_time += dt
	match phase:
		Phase.BREAK:
			if _time > _wait:
				_open_round()
		Phase.PLAY:
			_tick_tables(dt)
		Phase.DONE:
			finished = finished or _time > DONE_LIMIT


# --- fases ------------------------------------------------------------------------------

func _open_round() -> void:
	phase = Phase.PLAY
	_time = 0.0
	_tables.clear()
	_over.clear()
	_at.clear()
	for m: Dictionary in cup.matches():
		_tables.append(_make_table(m))
		_over.append(-1.0)
	for seat: int in seats:
		if not _at.has(seat):
			_take_seat(seat, _next_table(-1))
	_tell()
	for t: MatchServer in _tables:
		if t != null:
			t.start()
	if _at.is_empty() and cup.is_round_over():
		_close_round()


## A mesa de um confronto (null = dois bots: decidido na hora, um tem tanta chance quanto o outro).
func _make_table(m: Dictionary) -> MatchServer:
	var two: Array[Dictionary] = [cup.entrants[m["a"]], cup.entrants[m["b"]]]
	if int(two[0]["seat"]) == 0 and int(two[1]["seat"]) == 0:
		m["winner"] = m[["a", "b"][_rng.randi_range(0, 1)]]
		return null
	var t := MatchServer.new(out, int(_rng.randi()))
	t.in_cup = true
	t.map = options["map"]
	t.cards_on = options["cards"]
	t.difficulty = options["difficulty"]
	t.balls = options["balls"]
	t.solo = options["solo"]
	t.first_game = games
	games += 1
	t.slots = [int(two[0]["seat"]), int(two[1]["seat"])]
	t.faces = two
	for seat: int in t.slots:
		if seat > 0:
			seats[seat]["away"] = 0.0
			t.seats[seat] = seats[seat]
			_at[seat] = _tables.size()
	return t


func _tick_tables(dt: float) -> void:
	for i: int in _tables.size():
		var t: MatchServer = _tables[i]
		if t == null:
			continue
		if t.step != MatchServer.Step.OVER:
			t.tick(dt)
		if t.step != MatchServer.Step.OVER:
			continue
		if _over[i] < 0.0:
			_over[i] = 0.0
			var m: Dictionary = cup.matches()[i]
			m["winner"] = m["a"] if t.state.winner_side == 0 else m["b"]
			_tell()
		_over[i] += dt
		if _over[i] > SHOW_RESULT:
			_close_table(i)
	if _tables.all(func(t: MatchServer) -> bool: return t == null):
		_close_round()


## O resultado já foi visto: quem estava aqui vai assistir a outra mesa, se houver.
func _close_table(i: int) -> void:
	_tables[i] = null
	for seat: int in seats:
		if _at.get(seat, -1) == i:
			_at.erase(seat)
			var to: int = _next_table(i)
			if to >= 0:
				_take_seat(seat, to)
				_tables[to]._sync(seat)


func _close_round() -> void:
	_time = 0.0
	_tables.clear()
	_at.clear()
	if cup.advance():
		phase = Phase.BREAK
		_wait = BREAK_BOTS if _only_bots() else BREAK
	else:
		phase = Phase.DONE
	_tell()


func _only_bots() -> bool:
	for m: Dictionary in cup.matches():
		if int(cup.entrants[m["a"]]["seat"]) + int(cup.entrants[m["b"]]["seat"]) > 0:
			return false
	return true


# --- quem está em cada mesa ------------------------------------------------------------------

func _table_of(seat: int) -> MatchServer:
	var i: int = _at.get(seat, -1)
	return _tables[i] if i >= 0 and i < _tables.size() else null


## A próxima mesa jogando, depois da `from` (-1 = nenhuma).
func _next_table(from: int) -> int:
	for step: int in range(1, _tables.size() + 1):
		var i: int = posmod(from + step, _tables.size())
		if _tables[i] != null and _tables[i].step != MatchServer.Step.OVER:
			return i
	return -1


func _take_seat(seat: int, table: int) -> void:
	if table >= 0:
		_tables[table].seats[seat] = seats[seat]
		_at[seat] = table


## Quem só assiste escolhe outra mesa.
func _switch(seat: int) -> void:
	var from: int = _at.get(seat, -1)
	if from < 0 or seat in _tables[from].slots:
		return
	var to: int = _next_table(from)
	if to < 0 or to == from:
		return
	_tables[from].seats.erase(seat)
	_take_seat(seat, to)
	_tables[to]._sync(seat)


func handle(seat: int, type: String, d: Dictionary) -> void:
	match type:
		"sync":
			sync(seat)
		"watch":
			_switch(seat)
		"rematch":
			finished = finished or (phase == Phase.DONE and seat == 1)
		_:
			var t: MatchServer = _table_of(seat)
			if t != null:
				t.handle(seat, d)


func set_online(seat: int, online: bool) -> void:
	var t: MatchServer = _table_of(seat)
	if t != null and t.seats.has(seat):
		t.set_online(seat, online)
	seats[seat]["online"] = online
	seats[seat]["away"] = 0.0


## Saiu de vez (a sala já tirou o assento).
func remove(seat: int, left_name: String) -> void:
	var i: int = cup.entrant_of(seat)
	if i >= 0:
		cup.entrants[i]["seat"] = 0
		cup.entrants[i]["name"] = "%s (Bot)" % left_name
	var t: MatchServer = _table_of(seat)
	_at.erase(seat)
	if t != null and t.seats.has(seat):
		t.remove(seat)
	_tell()


# --- mensagens ----------------------------------------------------------------------------------

func sync(seat: int) -> void:
	out.call(seat, _message(seat))
	var t: MatchServer = _table_of(seat)
	if t != null:
		t._sync(seat)


func _tell() -> void:
	for seat: int in seats:
		out.call(seat, _message(seat))


func _message(seat: int) -> Dictionary:
	var playing: int = 0
	for t: MatchServer in _tables:
		if t != null and t.step != MatchServer.Step.OVER:
			playing += 1
	return {"type": "cup", "phase": ["break", "play", "done"][phase], "next": maxf(_wait - _time, 0.0) if phase == Phase.BREAK else 0.0,
		"you": cup.entrant_of(seat), "host": seat == 1, "tables": playing, "cup": cup.pack()}
