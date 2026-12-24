#!/usr/bin/env bash
# Versões de mentira para testar o botão Atualizar no Android simulado (parte "atualizar" de
# tools/android_test.sh). Roda na cópia do projeto que android_test_build.sh já preparou.
# Uso: android_test_update.sh <godot> <pasta de saída>
set -euo pipefail
game=$1 out=$2 key=$GODOT_ANDROID_KEYSTORE_RELEASE_PATH
version() { sed -i "s/^config\/version=.*/config\/version=\"$1\"/" project.godot; }
info() { printf '{"version": "%s", "protocol": 999, "apk": "%s", "pack": %s, "files": []}\n' "$1" "$2" "$3"; }
pack() { # pack versão pasta
	version "$1"
	tools/app_pack.sh export "$game" "$key" "$out/$2"
	info "$1" "" "$(cat "$out/$2/pack.json")" > "$out/$2/version.json"
}
pack 0.99.0 boa
# O mesmo pacote com um byte trocado no meio
mkdir -p "$out/adulterada"
cp "$out/boa/"* "$out/adulterada/"
printf 'X' | dd of="$out/adulterada/TacoTorto-0.99.0.pck" bs=1 seek=9000000 conv=notrunc status=none
# Assinado e inteiro, mas o jogo não abre
cp game/main.gd "$out/main.gd.bom"
printf '\nfunc quebrado(\n' >> game/main.gd
pack 0.99.1 quebrada
mv "$out/main.gd.bom" game/main.gd
# O app inteiro
version 0.99.5
sed -i "s/^version\/code=.*/version\/code=$(tools/app_version.sh code)/" export_presets.cfg
mkdir -p "$out/app"
flock /tmp/exportar.lock "$game" --headless --export-release "Android" "$out/app/TacoTorto.apk"
[ -s "$out/app/TacoTorto.apk" ]
info 0.99.5 http://10.0.2.2:8088/TacoTorto.apk null > "$out/app/version.json"
ls -l "$out"/*
