#!/usr/bin/env bash
# Abre o app num Android simulado (builds.yml, opção "emulador"), passa pelas telas e entra numa
# sala criada por um jogo de PC, pelo servidor de verdade. Prints e registros vão para $OUT.
# A tela fica em 1280x720, igual à base da interface: os toques usam as medidas dela.
set -uo pipefail
APK=$1
OUT=${OUT:-android-test}
PKG=com.ocrazyoff.tacotorto
mkdir -p "$OUT"
tap() { adb shell input tap "$1" "$2"; sleep "${3:-1.5}"; }
shot() { adb exec-out screencap -p > "$OUT/$1.png"; echo "print $1"; }
alive() { adb shell pidof $PKG > /dev/null || { echo "::error::o app fechou em: $1"; adb logcat -d > "$OUT/logcat.txt"; exit 1; }; }
open_app() { adb shell monkey -p $PKG -c android.intent.category.LAUNCHER 1 > /dev/null; }

adb shell wm size 720x1280
adb shell wm density 240
adb shell settings put global window_animation_scale 0
adb shell settings put secure show_ime_with_hard_keyboard 1
mkdir -p "$OUT/site"
echo '{"version": "999.0.0", "protocol": 999, "apk": "https://ocrazyoff.github.io/baianinho/TacoTorto.apk", "files": []}' > "$OUT/site/version.json"
python3 -m http.server 8088 --directory "$OUT/site" > "$OUT/site.log" 2>&1 &
adb install "$APK" || exit 1
sleep 25 # recém-ligado, o Android ainda troca chip e tema, e isso reabre o app no meio da carga
adb logcat -c
open_app
for i in $(seq 60); do
	sleep 2
	adb logcat -d | grep -q "OpenGL API" && break
done
sleep 25
alive "abrir"; shot 1_aviso
# Atualizar tem de abrir o endereço do app no navegador. O simulador é lento: tenta até o aviso aparecer
opened=
for i in $(seq 40); do
	shot 1_aviso
	tap 738 407 4
	opened=$(adb logcat -d | grep -E "START .*VIEW dat=https:..ocrazyoff" | head -1 | cut -c1-200)
	[ -n "$opened" ] && break
done
adb logcat -d | grep "version.json"
if [ -z "$opened" ]; then
	echo "::error::Atualizar não abriu o endereço do app"
	echo "rede do simulador:"; adb shell "ping -c 1 -W 3 10.0.2.2; echo -e 'GET /version.json HTTP/1.0\r\n\r\n' | nc -w 4 10.0.2.2 8088"
	echo "no PC:"; curl -sS -m 5 http://127.0.0.1:8088/version.json
	adb logcat -d > "$OUT/logcat.txt"
	exit 1
fi
echo "$opened"
shot 1_atualizar
cat "$OUT/site.log"
open_app; sleep 6
tap 492 407 # Depois
shot 1_lobby

tap 1113 464; shot 2_personalizar
tap 600 499 9; shot 3_teclado
adb shell input text "Celular"; sleep 5; shot 4_nome
adb shell input keyevent BACK; sleep 1.5
adb shell input keyevent BACK; sleep 1.5; alive "voltar"; shot 5_voltou

# Sala criada por outro jogo, igual a quem está no PC
rm -f "$OUT/sala.txt"
./godot --headless --script res://tests/online_check.gd -- --role=host --people=2 --shots=9 --file="$PWD/$OUT/sala.txt" > "$OUT/host.log" 2>&1 &
HOST=$!
for i in $(seq 30); do [ -s "$OUT/sala.txt" ] && break; sleep 1; done
CODE=$(cat "$OUT/sala.txt")
echo "sala $CODE"
tap 178 662 2
KEYS=ABCDEFGHJKLMNPQRSTUVWXYZ23456789
for i in 0 1 2 3 4; do
	before=${KEYS%%"${CODE:$i:1}"*}
	n=${#before}
	tap $((363 + 79 * (n % 8))) $((362 + 63 * (n / 8))) 0.6
done
shot 6_codigo
tap 848 621 8; shot 7_sala
sleep 6; alive "entrar na sala"; shot 8_partida
for i in 1 2 3 4 5 6; do
	adb shell input swipe 1220 300 1220 480 900 # barra de força
	sleep 7; shot "9_jogo$i"
	if [ "$i" = 3 ]; then # trocar de aplicativo e voltar
		adb shell input keyevent HOME; sleep 8; open_app; sleep 5; alive "voltar ao app"; shot 9_retorno
	fi
done
alive "partida"
adb install -r "$APK" && echo "instalou por cima" # como numa atualização
wait_for() { for i in $(seq 40); do kill -0 "$1" 2>/dev/null || return 0; sleep 1; done; kill "$1"; }
wait_for $HOST
adb logcat -d > "$OUT/logcat.txt"
grep -E "ROOM|RESULT|FIM|VISTAS" "$OUT/host.log" | cut -c1-90
grep -q "^ROOM" "$OUT/host.log" || { echo "::error::o app não entrou na sala"; exit 1; }
grep -E "godot *: .*(ERROR|SCRIPT)" "$OUT/logcat.txt" | sort | uniq -c | head -20
exit 0
