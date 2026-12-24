class_name PackTests
extends RefCounted
## O pacote que o app baixa sozinho (boot/app_pack.gd). `mount` carrega um pacote de verdade por
## cima do projeto, por isso este teste fica por último.

const DIR: String = "user://test_update/"

static var _key: CryptoKey


static func full() -> String:
	var version: String = String(ProjectSettings.get_setting(AppPack.VERSION_KEY))
	var crypto := Crypto.new()
	_key = crypto.generate_rsa(2048)
	AppPack.dir = DIR
	AppPack.base = "b1"
	AppPack.public_key = "".join(Array(_key.save_to_string(true).split("\n")).filter(func(l: String) -> bool: return not l.begins_with("-")))
	DirAccess.make_dir_recursive_absolute(DIR)
	_wipe()
	var error: String = _steps(version)
	_wipe()
	DirAccess.remove_absolute(DIR)
	ProjectSettings.set_setting(AppPack.VERSION_KEY, version)
	AppPack.dir = "user://update/"
	AppPack.base = AppPack.BASE
	AppPack.public_key = AppPack.PUBLIC_KEY
	AppPack.running = ""
	return error


static func _steps(apk: String) -> String:
	var a: Dictionary = _make("90.0.0")
	if AppPack.offer(a["manifest"], a["sign"]).is_empty():
		return "recusou um pacote bom"
	if not AppPack.offer(String(a["manifest"]).replace("90.0.0", "91.0.0"), a["sign"]).is_empty() or not AppPack.offer(a["manifest"], "").is_empty() or not AppPack.offer(a["manifest"], "lixo").is_empty():
		return "aceitou manifesto sem a nossa assinatura"
	if not AppPack.offer(_make("90.0.0", "b2")["manifest"], _make("90.0.0", "b2")["sign"]).is_empty():
		return "aceitou pacote de outro .apk"
	# Conteúdo trocado, mesmo tamanho
	var bytes: PackedByteArray = FileAccess.get_file_as_bytes(DIR + "part")
	bytes[bytes.size() - 1] ^= 1
	_write(bytes)
	if AppPack.install(a["manifest"], a["sign"], DIR + "part") or FileAccess.file_exists(DIR + "part"):
		return "aceitou pacote adulterado"
	# Baixa, abre e funciona
	var error: String = _open(_make("90.0.0"), apk, "90.0.0")
	if error != "":
		return error
	if FileAccess.get_file_as_string("res://pack_test.txt") != "90.0.0":
		return "o conteúdo do pacote não entrou"
	AppPack.confirm()
	# A seguinte não chega ao menu duas vezes: volta para a que funcionava e não insiste
	var b: Dictionary = _make("90.1.0")
	error = _open(b, apk, "90.1.0")
	if error == "":
		error = _reopen(apk, "90.1.0")
	if error == "":
		error = _reopen(apk, "90.0.0")
	if error != "":
		return error
	if not AppPack.offer(b["manifest"], b["sign"]).is_empty():
		return "ofereceu de novo a versão que não abriu"
	# Recusada na hora pela cena de abertura
	error = _open(_make("90.2.0"), apk, "90.2.0")
	AppPack.reject()
	if error == "":
		error = _reopen(apk, "90.0.0")
	if error != "":
		return error
	# Um .apk mais novo que o pacote: apaga o pacote
	error = _reopen("95.0.0", "")
	if error != "":
		return error
	if Array(DirAccess.get_files_at(DIR)).any(func(f: String) -> bool: return f.ends_with(".pck")):
		return "o pacote velho ficou guardado"
	return ""


static func _open(p: Dictionary, apk: String, expected: String) -> String:
	if not AppPack.install(p["manifest"], p["sign"], DIR + "part"):
		return "não guardou o pacote %s" % expected
	return _reopen(apk, expected)


static func _reopen(apk: String, expected: String) -> String:
	ProjectSettings.set_setting(AppPack.VERSION_KEY, apk)
	AppPack.mount()
	if AppPack.running != expected or ProjectSettings.get_setting(AppPack.VERSION_KEY) != (expected if expected != "" else apk):
		return "abriu '%s' em vez de '%s'" % [AppPack.running, expected]
	return ""


static func _make(version: String, base: String = "b1") -> Dictionary:
	var txt := FileAccess.open(DIR + "in.txt", FileAccess.WRITE)
	txt.store_string(version)
	txt.close()
	var packer := PCKPacker.new()
	packer.pck_start(DIR + "part")
	packer.add_file("res://pack_test.txt", DIR + "in.txt")
	packer.flush()
	packer = null
	var manifest: String = JSON.stringify({"version": version, "base": base, "file": "t-%s.pck" % version,
		"size": FileAccess.get_file_as_bytes(DIR + "part").size(), "sha256": FileAccess.get_sha256(DIR + "part")})
	var signature: PackedByteArray = Crypto.new().sign(HashingContext.HASH_SHA256, manifest.sha256_buffer(), _key)
	return {"manifest": manifest, "sign": Marshalls.raw_to_base64(signature)}


static func _write(bytes: PackedByteArray) -> void:
	var f := FileAccess.open(DIR + "part", FileAccess.WRITE)
	f.store_buffer(bytes)
	f.close()


static func _wipe() -> void:
	for f: String in DirAccess.get_files_at(DIR):
		DirAccess.remove_absolute(DIR + f)
