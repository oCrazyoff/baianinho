class_name UpdateCheck
extends Node
## Saiu versão nova? Lê o version.json do site (nunca o servidor de salas, que tem limite por
## dia) e faz a atualização de cada plataforma:
##   - Web: baixa os arquivos novos e recarrega a página (tools/web_warmup/update.js);
##   - Android: abre o endereço "apk" do version.json; vazio = esta versão saiu sem app.
##   - PC: abre a página de downloads.
## version.json: {"version": "0.15.0", "protocol": 9, "apk": "", "files": [...]}.

## Tem versão mais nova que esta.
signal found(version: String)
signal failed
## Só na Web: tudo baixado, já dá para recarregar com `restart`.
signal ready_to_restart

const EVERY: float = 120.0
const RETRY: float = 10.0 # não respondeu: no celular o primeiro pedido pode vencer enquanto o jogo carrega
const FILE: String = "version.json"
const DOWNLOADS: String = "https://github.com/oCrazyoff/baianinho/releases/latest"

## Confere só quando alguém pode ver o aviso (menu e sala).
var watching: bool = false
var latest: Dictionary = {}
var _http := HTTPRequest.new()
var _next: float = 0.0
var _busy: bool = false
var _downloading: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_http.timeout = 15.0
	# O site manda o arquivo compactado. No navegador ele já chega aberto, e a Godot falha ao abrir de novo
	_http.accept_gzip = not OS.has_feature("web")
	add_child(_http)
	_http.request_completed.connect(_on_answer)


static func current() -> String:
	return String(ProjectSettings.get_setting("application/config/version", "0.0.0"))


## "0.10.0" é mais nova que "0.9.5". Texto que não é versão nunca é mais novo.
static func is_newer(version: String, than: String) -> bool:
	var a: PackedStringArray = version.split(".")
	var b: PackedStringArray = than.split(".")
	if a.size() != 3 or b.size() != 3:
		return false
	for i: int in 3:
		if not a[i].is_valid_int() or not b[i].is_valid_int():
			return false
		if int(a[i]) != int(b[i]):
			return int(a[i]) > int(b[i])
	return false


## Confere já, sem esperar a próxima vez.
func check_now() -> void:
	_next = 0.0


func _process(delta: float) -> void:
	if _downloading:
		_follow_download()
	_next -= minf(delta, 1.0)
	if not watching or _next > 0.0 or _busy or _site() == "":
		return
	_next = EVERY
	# O número no fim impede que o navegador responda com um arquivo guardado
	_busy = _http.request("%s%s?t=%d" % [_site(), FILE, int(Time.get_unix_time_from_system())]) == OK


## Pasta do site ("" = não confere: no editor e rodando o projeto direto).
func _site() -> String:
	if OS.has_feature("web"):
		return str(JavaScriptBridge.eval("location.origin + location.pathname.replace(/[^\\/]*$/, '')", true))
	return NetConfig.WEB_GAME if OS.has_feature("template") else ""


func _on_answer(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	_busy = false
	if result == HTTPRequest.RESULT_SUCCESS and code == 200:
		read(body.get_string_from_utf8())
	else:
		_next = RETRY


func read(text: String) -> void:
	var json := JSON.new()
	if json.parse(text) != OK or not json.data is Dictionary:
		return
	var d: Dictionary = json.data
	if not is_newer(NetProtocol.text(d, "version"), current()):
		return
	if OS.has_feature("android") and not NetProtocol.text(d, "apk", 300).begins_with("https://"):
		return
	latest = d
	found.emit(NetProtocol.text(d, "version"))


## Começa a atualizar. Na Web responde com `ready_to_restart` ou `failed`; nas outras já abriu
## o endereço de baixar.
func update() -> void:
	if OS.has_feature("web"):
		_downloading = true
		JavaScriptBridge.eval("gameUpdate.download(%s)" % JSON.stringify(NetProtocol.list(latest, "files")), true)
	elif OS.has_feature("android"):
		OS.shell_open(NetProtocol.text(latest, "apk", 300))
	else:
		OS.shell_open(DOWNLOADS)


## 0 a 1, enquanto baixa.
func progress() -> float:
	return float(JavaScriptBridge.eval("gameUpdate.done / gameUpdate.total", true)) if _downloading else 0.0


func _follow_download() -> void:
	match str(JavaScriptBridge.eval("gameUpdate.state", true)):
		"ready":
			_downloading = false
			ready_to_restart.emit()
		"error":
			_downloading = false
			failed.emit()


## Recarrega na versão nova. `room` = OnlineSession.ticket(), para voltar à mesma sala.
func restart(room: Dictionary) -> void:
	JavaScriptBridge.eval("gameUpdate.restart(%s)" % JSON.stringify("" if room.is_empty() else JSON.stringify(room)), true)


## A sala em que a pessoa estava antes de atualizar ({} = nenhuma).
static func room_to_resume() -> Dictionary:
	if not OS.has_feature("web"):
		return {}
	var text: Variant = JavaScriptBridge.eval("window.gameUpdate ? gameUpdate.takeRoom() : ''", true)
	return NetProtocol.decode(text) if text is String and text != "" else {}
