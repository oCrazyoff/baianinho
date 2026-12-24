extends Node
## Primeira cena do app Android (run/main_scene.android): põe o pacote baixado no lugar e só então
## abre o jogo. Fica de vigia até o jogo chegar ao menu; se não chegar, volta para a versão anterior.

const MAIN: String = "res://game/main.tscn"
const WAIT: float = 30.0
const FRAMES: int = 60 # celular lento desenha poucos quadros: não é defeito

var _time: float = 0.0
var _frames: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	AppPack.mount()
	_open.call_deferred()


func _open() -> void:
	var scene := load(MAIN) as PackedScene
	var game: Node = scene.instantiate() if scene != null else null
	if AppPack.running != "" and (game == null or game.get_script() == null or not (game.get_script() as Script).can_instantiate()):
		_go_back()
		return
	get_tree().root.add_child(game)
	get_tree().current_scene = game
	if AppPack.running == "":
		queue_free()


func _process(delta: float) -> void:
	_time += delta
	_frames += 1
	if AppPack.confirmed:
		queue_free()
	elif AppPack.running != "" and _time > WAIT and _frames > FRAMES:
		_go_back()


func _go_back() -> void:
	set_process(false)
	push_warning("A versão %s não abriu: voltando para a anterior" % AppPack.running)
	AppPack.reject()
	# Defeito conhecido: no Android, a Godot 4.8 cai aqui (sinal 11) em vez de reiniciar. O pacote ruim já
	# foi recusado: ao tocar no ícone, abre a versão anterior. Esperar 2 s ou segurar a cena não resolveu.
	AppPack.restart()
