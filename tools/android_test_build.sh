#!/usr/bin/env bash
# Exporta o app de teste para o Android simulado (builds.yml, opção "emulador"): x86_64, com o
# espião de tests/android_spy.gd, o site de versões e o servidor de salas da própria máquina.
# Uso, na pasta do projeto e com a chave já no ambiente: android_test_build.sh <godot> <espião> <saída.apk>
set -euo pipefail
export XDG_CACHE_HOME="$PWD/.cache_export" # duas exportações ao mesmo tempo não podem dividir o .apk provisório
mkdir -p "$XDG_CACHE_HOME" && touch "$XDG_CACHE_HOME/.gdignore"
sed -i 's/^architectures\/arm\(.*\)=true/architectures\/arm\1=false/; s/^architectures\/x86_64=false/architectures\/x86_64=true/' export_presets.cfg
sed -i "s/^version\/code=.*/version\/code=$(tools/app_version.sh code)/" export_presets.cfg
sed -i 's#^const WEB_GAME: String = .*#const WEB_GAME: String = "http://10.0.2.2:8088/"#' net/net_config.gd
sed -i 's#^room_server=.*#room_server="ws://10.0.2.2:8799"#' project.godot
cp "$2" android_spy.gd
printf '\n[autoload]\n\nAndroidSpy="*res://android_spy.gd"\n' >> project.godot
"$1" --headless --import || true
"$1" --headless --export-release "Android" "$3"
[ -s "$3" ]
