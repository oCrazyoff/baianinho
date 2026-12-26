#!/usr/bin/env bash
# Exporta o app de teste para o Android simulado (builds.yml, opção "emulador"): x86_64, com o
# espião de tests/android_spy.gd, o site de versões e o servidor de salas da própria máquina.
# Uso, na pasta do projeto e com a chave já no ambiente: android_test_build.sh <godot> <espião> <saída.apk>
set -euo pipefail
sed -i 's/^architectures\/arm\(.*\)=true/architectures\/arm\1=false/; s/^architectures\/x86_64=false/architectures\/x86_64=true/' export_presets.cfg
sed -i "s/^version\/code=.*/version\/code=$(tools/app_version.sh code)/" export_presets.cfg
sed -i 's#^const WEB_GAME: String = .*#const WEB_GAME: String = "http://10.0.2.2:8088/"#' net/net_config.gd
sed -i 's#^room_server=.*#room_server="ws://10.0.2.2:8799"#' project.godot
cp "$2" android_spy.gd
# O espião usa classes do jogo. Se fosse ele o autoload, elas viriam do .apk antes de o pacote baixado
# entrar (boot/boot.gd), o que não acontece no app de verdade: quem abre junto só espera o jogo.
cat > android_spy_start.gd <<'GD'
extends Node
func _process(_delta: float) -> void:
	var scene: Node = get_tree().current_scene
	if scene != null and scene.scene_file_path == "res://game/main.tscn":
		set_process(false)
		add_child((load("res://android_spy.gd") as GDScript).new())
GD
printf '\n[autoload]\n\nAndroidSpy="*res://android_spy_start.gd"\n' >> project.godot
if [ -f tools/app_pack.sh ]; then tools/app_pack.sh prepare "$GODOT_ANDROID_KEYSTORE_RELEASE_PATH"; fi
"$1" --headless --import || true
# Uma exportação por vez: a Godot usa o mesmo .apk provisório em /tmp para todas
flock /tmp/exportar.lock "$1" --headless --export-release "Android" "$3"
[ -s "$3" ]
