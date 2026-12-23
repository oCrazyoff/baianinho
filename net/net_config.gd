class_name NetConfig
extends RefCounted
## Onde fica o servidor de salas e como se faz o link de convite.
## O endereço mora em project.godot (network/room_server), para trocar de servidor sem
## mexer no código. No PC dá para testar outro com `-- --server=ws://127.0.0.1:8799`;
## na Web, com `?servidor=`, só quando a página está no próprio computador.

const WEB_GAME: String = "https://ocrazyoff.github.io/baianinho/"
## Sempre a última versão do app Android, publicada junto com o site.
const APP_DOWNLOAD: String = WEB_GAME + "TacoTorto.apk"
const CODE_LENGTH: int = 5
const ALPHABET: String = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"


## No app do celular (hoje só existe o de Android).
static func is_app() -> bool:
	return OS.get_name() == "Android"


## "" = o online ainda não tem servidor.
static func server_url() -> String:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--server="):
			return arg.trim_prefix("--server=").trim_suffix("/")
	if OS.has_feature("web"):
		var host: String = str(JavaScriptBridge.eval("location.hostname", true))
		if host in ["localhost", "127.0.0.1"]:
			var other: String = _query("servidor")
			if other != "":
				return other.trim_suffix("/")
	return String(ProjectSettings.get_setting("network/room_server", "")).trim_suffix("/")


static func invite_link(code: String) -> String:
	return "%s?sala=%s" % [WEB_GAME, code]


## Código que veio no link de convite ("" = nenhum).
static func invited_code() -> String:
	if OS.has_feature("web"):
		return clean_code(_query("sala"))
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--sala="):
			return clean_code(arg.trim_prefix("--sala="))
	return ""


static func _query(key: String) -> String:
	var v: Variant = JavaScriptBridge.eval("new URLSearchParams(location.search).get('%s') || ''" % key, true)
	return v if v is String else ""


## Código digitado ou colado (vale o link inteiro). "" se não for um código.
static func clean_code(typed: String) -> String:
	var t: String = typed.strip_edges()
	var at: int = t.find("sala=")
	if at >= 0:
		t = t.substr(at + 5, CODE_LENGTH)
	t = t.to_upper()
	if t.length() != CODE_LENGTH:
		return ""
	for c: String in t:
		if not c in ALPHABET:
			return ""
	return t
