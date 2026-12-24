class_name UpdateCheck
extends Node
## Saiu versão nova? Lê o version.json do site (nunca o servidor de salas, que tem limite por
## dia) e faz a atualização de cada plataforma:
##   - Web: baixa os arquivos novos e recarrega a página (tools/web_warmup/update.js);
##   - Android: baixa só o pacote do jogo ("pack") e reabre (boot/app_pack.gd); se ele não servir
##     para o app instalado, baixa o "apk" e abre a instalação. Sem nenhum dos dois, não avisa.
##   - PC: abre a página de downloads.
## version.json: {"version": "0.15.0", "protocol": 9, "apk": "",
## "pack": {"manifest": "...", "sign": "..."}, "files": [...]}.

## Tem versão mais nova que esta.
signal found(version: String)
signal failed
## Na Web e no Android: tudo baixado, já dá para recarregar com `restart`.
signal ready_to_restart
## Só no Android: a tela de instalação do sistema abriu.
signal installer_opened

const EVERY: float = 120.0
const RETRY: float = 10.0 # não respondeu: no celular o primeiro pedido pode vencer enquanto o jogo carrega
const STALL: float = 30.0 # o download parou de andar
const ROOM_FOR: float = 180.0 # por quanto tempo a sala de antes de atualizar ainda vale
const FILE: String = "version.json"
const DOWNLOADS: String = "https://github.com/oCrazyoff/baianinho/releases/latest"

## Confere só quando alguém pode ver o aviso (menu e sala).
var watching: bool = false
var latest: Dictionary = {}
var _http := HTTPRequest.new()
var _next: float = 0.0
var _busy: bool = false
var _downloading: bool = false
var _file := HTTPRequest.new() # o pacote ou o .apk
var _part: String = ""
var _size: int = 0
var _got: int = 0
var _still: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_http.timeout = 15.0
	# O site manda o arquivo compactado. No navegador ele já chega aberto, e a Godot falha ao abrir de novo
	_http.accept_gzip = not OS.has_feature("web")
	add_child(_http)
	_http.request_completed.connect(_on_answer)
	_file.use_threads = true
	_file.download_chunk_size = 1 << 18
	add_child(_file)
	_file.request_completed.connect(_on_file)


static func current() -> String:
	return String(ProjectSettings.get_setting("application/config/version", "0.0.0"))


static func is_newer(version: String, than: String) -> bool:
	return AppPack.is_newer(version, than)


## Confere já, sem esperar a próxima vez.
func check_now() -> void:
	_next = 0.0


func _process(delta: float) -> void:
	if _downloading:
		if OS.has_feature("web"):
			_follow_download()
		else:
			_follow_file(minf(delta, 1.0))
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
	if OS.has_feature("android") and _pack(d).is_empty() and _apk(d) == "":
		return
	latest = d
	found.emit(NetProtocol.text(d, "version"))


## O pacote desta versão, se este app puder usá-lo ({} = não pode).
static func _pack(d: Dictionary) -> Dictionary:
	var p: Variant = d.get("pack")
	if not p is Dictionary:
		return {}
	var m: Dictionary = AppPack.offer(NetProtocol.text(p, "manifest", 1000), NetProtocol.text(p, "sign", 2000))
	return m if m.get("version") == NetProtocol.text(d, "version") else {}


## O .apk só vale vindo do nosso site ("" = esta versão saiu sem app).
static func _apk(d: Dictionary) -> String:
	var url: String = NetProtocol.text(d, "apk", 300)
	return url if url.begins_with(NetConfig.WEB_GAME) else ""


## Atualizar traz a pessoa de volta para a sala? Só quando o jogo reabre sozinho.
func keeps_room() -> bool:
	return OS.has_feature("web") or (OS.has_feature("android") and not _pack(latest).is_empty())


## Começa a atualizar. Na Web e no Android responde com `ready_to_restart`, `installer_opened` ou
## `failed`; no PC já abriu a página de baixar.
func update() -> void:
	if OS.has_feature("web"):
		_downloading = true
		JavaScriptBridge.eval("gameUpdate.download(%s)" % JSON.stringify(NetProtocol.list(latest, "files")), true)
	elif OS.has_feature("android"):
		_get_file()
	else:
		OS.shell_open(DOWNLOADS)


func _get_file() -> void:
	var m: Dictionary = _pack(latest)
	var url: String = NetConfig.WEB_GAME + String(m["file"]) if not m.is_empty() else _apk(latest)
	_size = int(m.get("size", 0))
	_part = AppPack.dir + ("pack.part" if not m.is_empty() else "TacoTorto.apk")
	_got = 0
	_still = 0.0
	DirAccess.make_dir_recursive_absolute(AppPack.dir)
	_file.download_file = _part
	_downloading = _file.request(url) == OK
	if not _downloading:
		failed.emit.call_deferred()


func _on_file(result: int, code: int, _headers: PackedStringArray, _body: PackedByteArray) -> void:
	_downloading = false
	_file.download_file = "" # solta o arquivo antes de conferir
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		DirAccess.remove_absolute(_part)
		failed.emit()
		return
	var p: Variant = latest.get("pack")
	if not _part.ends_with(".apk"):
		if AppPack.install(NetProtocol.text(p, "manifest", 1000), NetProtocol.text(p, "sign", 2000), _part):
			ready_to_restart.emit()
		else:
			failed.emit()
	# Quem confere a assinatura do .apk é o próprio Android
	elif OS.shell_open(ProjectSettings.globalize_path(_part)) == OK:
		installer_opened.emit()
	else:
		OS.shell_open(_apk(latest)) # pelo navegador, como antes
		installer_opened.emit()


## 0 a 1, enquanto baixa.
func progress() -> float:
	if OS.has_feature("android"):
		var total: int = _size if _size > 0 else _file.get_body_size()
		return clampf(float(_file.get_downloaded_bytes()) / total, 0.0, 1.0) if _downloading and total > 0 else 0.0
	return float(JavaScriptBridge.eval("gameUpdate.done / gameUpdate.total", true)) if _downloading else 0.0


## Parou de chegar: desiste, para a pessoa poder tentar de novo.
func _follow_file(delta: float) -> void:
	var got: int = _file.get_downloaded_bytes()
	_still = 0.0 if got != _got else _still + delta
	_got = got
	if _still > STALL:
		_file.cancel_request()
		_file.download_file = ""
		_downloading = false
		DirAccess.remove_absolute(_part)
		failed.emit()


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
	if OS.has_feature("android"):
		if not room.is_empty():
			var f := FileAccess.open(AppPack.dir + "room.json", FileAccess.WRITE)
			if f != null:
				f.store_string(JSON.stringify({"room": room, "at": Time.get_unix_time_from_system()}))
				f.close()
		AppPack.restart()
		return
	JavaScriptBridge.eval("gameUpdate.restart(%s)" % JSON.stringify("" if room.is_empty() else JSON.stringify(room)), true)


## A sala em que a pessoa estava antes de atualizar ({} = nenhuma).
static func room_to_resume() -> Dictionary:
	if OS.has_feature("android"):
		var path: String = AppPack.dir + "room.json"
		var saved: Dictionary = NetProtocol.decode(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else {}
		DirAccess.remove_absolute(path)
		var fresh: bool = absf(Time.get_unix_time_from_system() - float(saved.get("at", 0.0))) < ROOM_FOR
		return saved["room"] if fresh and saved.get("room") is Dictionary else {}
	if not OS.has_feature("web"):
		return {}
	var text: Variant = JavaScriptBridge.eval("window.gameUpdate ? gameUpdate.takeRoom() : ''", true)
	return NetProtocol.decode(text) if text is String and text != "" else {}
