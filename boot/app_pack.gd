class_name AppPack
extends RefCounted
## O jogo que o app Android baixou sozinho. O botão Atualizar traz só o pacote (.pck) da versão
## nova, e a cena de abertura (boot.gd) o carrega por cima do jogo que veio no .apk.
## Só entra pacote assinado com a chave do app (tools/app_pack.sh) e feito para este mesmo .apk
## (`BASE`). Se ele não abrir, volta para o último que funcionou ou para o jogo do .apk.
##
## Esta pasta já está na memória quando o pacote entra: o que mudar aqui só vale com um .apk
## novo, e por isso ela conta no cálculo do `BASE`. Não use classes do jogo aqui.
##
## manifest: {"version", "base", "file", "size", "sha256"} em texto, assinado como está.

## Preenchidos na exportação (tools/app_pack.sh). "dev" = não aceita pacote nenhum.
const BASE: String = "dev"
const PUBLIC_KEY: String = ""

const VERSION_KEY: String = "application/config/version"
const TRIES: int = 2 ## aberturas sem chegar ao menu até desistir de um pacote novo
const TRIES_GOOD: int = 5 ## o mesmo, para um que já funcionou

static var dir: String = "user://update/"
static var base: String = BASE
static var public_key: String = PUBLIC_KEY
## Versão que veio no .apk e a do pacote em uso ("" = o jogo do .apk).
static var apk_version: String = ""
static var running: String = ""
static var confirmed: bool = false


## Carrega o pacote guardado, se houver um que sirva. Antes de qualquer coisa do jogo.
static func mount() -> void:
	apk_version = String(ProjectSettings.get_setting(VERSION_KEY, "0.0.0"))
	running = ""
	confirmed = false
	var s: Dictionary = _state()
	while not (s["now"] as Dictionary).is_empty():
		var p: Dictionary = s["now"]
		var m: Dictionary = read_manifest(p["manifest"], p["sign"])
		if not m.is_empty() and m["base"] == base and is_newer(m["version"], apk_version):
			if int(p["tries"]) >= (TRIES_GOOD if p["good"] else TRIES):
				s["bad"].append(m["version"])
			elif file_ok(dir + m["file"], m, not p["good"]):
				p["tries"] = int(p["tries"]) + 1
				_save(s)
				if ProjectSettings.load_resource_pack(dir + m["file"], true):
					ProjectSettings.set_setting(VERSION_KEY, m["version"])
					running = m["version"]
					break
				s["bad"].append(m["version"])
		s["now"] = s["before"]
		s["before"] = {}
	s["bad"] = (s["bad"] as Array).filter(func(v: String) -> bool: return is_newer(v, apk_version))
	_save(s)
	_clean(s)


## O jogo chegou ao menu: este pacote funciona.
static func confirm() -> void:
	if running == "" or confirmed:
		return
	confirmed = true
	var s: Dictionary = _state()
	if (s["now"] as Dictionary).is_empty():
		return
	s["now"]["good"] = true
	s["now"]["tries"] = 0
	_save(s)


## O pacote em uso não abriu o jogo. Depois disto, `restart` volta para o anterior.
static func reject() -> void:
	var s: Dictionary = _state()
	if running == "" or (s["now"] as Dictionary).is_empty():
		return
	s["bad"].append(running)
	s["now"] = s["before"]
	s["before"] = {}
	_save(s)


## O manifesto do pacote, se este app puder usá-lo; {} = precisa do .apk inteiro.
static func offer(manifest: String, sign: String) -> Dictionary:
	var m: Dictionary = read_manifest(manifest, sign)
	if m.is_empty() or m["base"] != base or m["version"] in _state()["bad"]:
		return {}
	return m


## Guarda o pacote baixado em `part`. Ele passa a valer na próxima abertura.
static func install(manifest: String, sign: String, part: String) -> bool:
	var m: Dictionary = offer(manifest, sign)
	if m.is_empty() or not file_ok(part, m, true):
		DirAccess.remove_absolute(part)
		return false
	if DirAccess.rename_absolute(part, dir + m["file"]) != OK:
		return false
	var s: Dictionary = _state()
	if not (s["now"] as Dictionary).is_empty() and s["now"]["good"]:
		s["before"] = s["now"]
	s["now"] = {"manifest": manifest, "sign": sign, "good": false, "tries": 0}
	return _save(s)


static func restart() -> void:
	OS.create_instance([]) # no Android, fecha e abre o app de novo


## {} se o texto não foi assinado com a chave do app ou não faz sentido.
static func read_manifest(text: String, sign: String) -> Dictionary:
	if base == "dev" or public_key == "" or text == "":
		return {}
	var key := CryptoKey.new()
	if key.load_from_string("-----BEGIN PUBLIC KEY-----\n%s\n-----END PUBLIC KEY-----\n" % "\n".join(_lines(public_key)), true) != OK:
		return {}
	var signature: PackedByteArray = Marshalls.base64_to_raw(sign) if sign != "" else PackedByteArray()
	if signature.is_empty() or not Crypto.new().verify(HashingContext.HASH_SHA256, text.sha256_buffer(), signature, key):
		return {}
	var json := JSON.new()
	if json.parse(text) != OK or not json.data is Dictionary:
		return {}
	var m: Dictionary = json.data
	for k: String in ["version", "base", "file", "sha256"]:
		if not m.get(k) is String:
			return {}
	if not (m.get("size") is float or m.get("size") is int) or not String(m["file"]).is_valid_filename() or not is_newer(m["version"], "0.0.0"):
		return {}
	return m


## `full`: confere o conteúdo inteiro, e não só o tamanho.
static func file_ok(path: String, m: Dictionary, full: bool) -> bool:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null or f.get_length() != int(m["size"]):
		return false
	return not full or FileAccess.get_sha256(path) == m["sha256"]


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


static func _lines(text: String) -> PackedStringArray:
	var out: PackedStringArray = []
	for i: int in range(0, text.length(), 64):
		out.append(text.substr(i, 64))
	return out


## "now" = o que abre, "before" = o último que funcionou, "bad" = versões que não abriram.
static func _state() -> Dictionary:
	var cfg := ConfigFile.new()
	cfg.load(dir + "state.cfg")
	var out: Dictionary = {"bad": []}
	if cfg.get_value("packs", "bad", []) is Array:
		out["bad"] = (cfg.get_value("packs", "bad", []) as Array).filter(func(v: Variant) -> bool: return v is String)
	for slot: String in ["now", "before"]:
		var p: Variant = cfg.get_value("packs", slot, {})
		var ok: bool = p is Dictionary and p.get("manifest") is String and p.get("sign") is String and p.get("good") is bool and p.get("tries") is int
		out[slot] = p if ok else {}
	return out


## Grava ao lado e troca: se o celular desligar no meio, sobra um dos dois inteiro.
static func _save(s: Dictionary) -> bool:
	DirAccess.make_dir_recursive_absolute(dir)
	var cfg := ConfigFile.new()
	for k: String in s:
		cfg.set_value("packs", k, s[k])
	return cfg.save(dir + "state.tmp") == OK and DirAccess.rename_absolute(dir + "state.tmp", dir + "state.cfg") == OK


## Apaga pacotes que não servem mais, downloads pela metade e o .apk que já foi instalado.
static func _clean(s: Dictionary) -> void:
	var keep: Array[String] = ["state.cfg", "room.json"]
	for slot: String in ["now", "before"]:
		var p: Dictionary = s[slot]
		if not p.is_empty():
			keep.append(String(read_manifest(p["manifest"], p["sign"]).get("file", "")))
	for f: String in DirAccess.get_files_at(dir):
		if not f in keep:
			DirAccess.remove_absolute(dir + f)
