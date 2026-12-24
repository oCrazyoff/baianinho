#!/usr/bin/env bash
# O pacote (.pck) que o botão Atualizar do app baixa sozinho (boot/app_pack.gd). Uso no builds.yml:
#   app_pack.sh base                             -> código do .apk: igual = o pacote novo serve nele
#   app_pack.sh prepare <chave>                  -> põe esse código e a chave pública no projeto, antes de exportar
#   app_pack.sh export <godot> <chave> <pasta>   -> exporta o pacote, assina e deixa o pack.json na pasta
# <chave>: o mesmo keystore do .apk (PKCS12), com a senha em $GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD.
set -euo pipefail
cd "$(dirname "$0")/.."
export PASS=${GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD:-}

# Tudo o que o pacote não consegue trocar: motor, configurações do projeto, opções do Android,
# ícone e a cena de abertura. Lido do commit, sem o que a exportação muda nos arquivos.
base() {
	{
		git show HEAD:.github/workflows/builds.yml | grep '^  GODOT_VERSION:'
		git show HEAD:project.godot | grep -v '^config/version='
		git show HEAD:export_presets.cfg | awk '/^\[preset\.[0-9]+\]/ { on = 0 } /^name="Android"/ { on = 1 } on && !/^version\//'
		git ls-tree -r HEAD boot assets/app_icon icon.png
	} | tr -d '\r' | sha256sum | cut -c1-16
}

case "$1" in
	base) base ;;
	prepare)
		public=$(openssl pkcs12 -in "$2" -passin env:PASS -nokeys -clcerts | openssl x509 -pubkey -noout | grep -v -- '-----' | tr -d '\r\n')
		[ -n "$public" ] || { echo "não li a chave pública" >&2; exit 1; }
		sed -i "s#^const BASE: String = .*#const BASE: String = \"$(base)\"#; s#^const PUBLIC_KEY: String = .*#const PUBLIC_KEY: String = \"$public\"#" boot/app_pack.gd
		;;
	export)
		version=$(sed -n 's/^config\/version="\([0-9.]*\)"\r\?$/\1/p' project.godot)
		file=TacoTorto-$version.pck
		mkdir -p "$4"
		"$2" --headless --export-pack "Android" "$(realpath "$4")/$file"
		size=$(stat -c %s "$4/$file")
		[ "$size" -gt 1000000 ] || { echo "o pacote saiu vazio" >&2; exit 1; }
		manifest=$(printf '{"version": "%s", "base": "%s", "file": "%s", "size": %s, "sha256": "%s"}' "$version" "$(base)" "$file" "$size" "$(sha256sum "$4/$file" | cut -d' ' -f1)")
		sign=$(printf %s "$manifest" | openssl dgst -sha256 -sign <(openssl pkcs12 -in "$3" -passin env:PASS -nocerts -nodes) | base64 -w0)
		jq -n --arg manifest "$manifest" --arg sign "$sign" '{manifest: $manifest, sign: $sign}' > "$4/pack.json"
		;;
	*) exit 1 ;;
esac
