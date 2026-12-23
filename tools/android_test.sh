#!/usr/bin/env bash
# Usa o app de teste (tools/android_test_build.sh) num Android simulado, uma parte por vez:
#   aviso     aviso de versão nova, nome, sala com um jogo de PC e troca de aplicativo
#   historia  instala por cima da versão anterior com progresso, loja, mapa e partida do Ato 2
#   torneio   tela da sala com os botões do torneio e um torneio de 8 com três jogos de PC
#   cartas    cartas lendárias na mão e na escolha, aviso de giz com a mão cheia e Mesa Torta
# Uso: android_test.sh <parte> <app.apk> [app da versão anterior.apk]. Prints e registros em $OUT.
# Os toques procuram o botão pelo texto, em spy.txt (tests/android_spy.gd). Tela de celular 20:9.
set -uo pipefail
PART=$1
APK=$2
OLD=${3:-}
OUT=${OUT:-android-test}
PKG=com.ocrazyoff.tacotorto
DATA=/data/data/$PKG/files
mkdir -p "$OUT"
BAD=0
say() { echo "[$(date +%T)] $*"; }
bad() { echo "::error::$*"; BAD=1; }
shot() { adb shell touch $DATA/show3d; sleep 4; adb exec-out screencap -p > "$OUT/$1.png"; adb shell rm -f $DATA/show3d; spy > "$OUT/$1.txt"; say "print $1 | $(head -1 "$OUT/$1.txt")"; crops "$1"; }
crops() { grep -E "^B [-0-9]+ [-0-9]+ [a-z]*[fc]" "$OUT/$1.txt" | sed "s/^/  fora da tela em $1: /" | tee -a "$OUT/fora.log"; }
spy() { adb shell cat $DATA/spy.txt 2>/dev/null | tr -d '\r'; }
state() { spy | head -1 | grep -o " $1=[^ ]*" | cut -d= -f2; }
alive() { adb shell pidof $PKG > /dev/null || { bad "o app fechou em: $1"; finish; }; }
open_app() { adb shell monkey -p $PKG -c android.intent.category.LAUNCHER 1 > /dev/null 2>&1; }
finish() {
	kill $(jobs -p) 2>/dev/null
	adb logcat -d > "$OUT/logcat.txt"
	echo "erros do jogo:"; grep -E "godot *: .*(ERROR|SCRIPT)" "$OUT/logcat.txt" | cut -c1-240 | sed 's/^.*godot *: //' | sort | uniq -c | head -20
	exit $BAD
}
# Lugar do botão ligado com este texto (o último é o que está por cima)
where() { spy | awk -v t="$1" '$1=="B" && $4 !~ /[dr]/ { n=$0; sub(/^B [^ ]+ [^ ]+ [^ ]+ /, "", n); if (t ~ /\*$/ ? index(n, substr(t,1,length(t)-1))==1 : n==t) p=$2" "$3 } END { print p }'; }
# press "texto" [segundos esperando] : "texto*" vale pelo começo
press() {
	local at= end=$((SECONDS + ${2:-60}))
	while [ $SECONDS -lt $end ]; do
		at=$(where "$1")
		if [ -n "$at" ]; then
			sleep 1.2; at=$(where "$1") # o lugar depois de a tela assentar
			[ -n "$at" ] && { adb shell input tap $at; say "toque: $1 ($at)"; sleep 2.5; return 0; }
		fi
		sleep 1
	done
	bad "não achei o botão: $1"; shot "faltou_${1//[^A-Za-z0-9]/_}"; alive "$1"
	return 1
}
wait_state() { # wait_state chave valor segundos
	local end=$((SECONDS + $3))
	while [ $SECONDS -lt $end ]; do [ "$(state "$1")" = "$2" ] && return 0; sleep 1; done
	return 1
}
ready() { # espera o lobby da abertura
	local end=$((SECONDS + 120))
	while [ $SECONDS -lt $end ]; do [ -n "$(where Jogar)" ] && { sleep 6; return 0; }; sleep 2; done
	bad "o lobby não abriu"; alive "abrir"; shot sem_lobby; finish
}
start_app() { adb shell rm -f $DATA/spy.txt; open_app; ready; }
# Quem já venceu o Ato 1 na versão anterior, tem moedas e usa uma peça que agora é da loja.
# "rapido": o 3D só é desenhado na hora dos prints, senão o simulador fica a 1 quadro por segundo.
seed_profile() {
	start_app
	adb shell am force-stop $PKG
	cat > "$OUT/antes.cfg" <<'CFG'
[player]

name="Testador"
level=5
xp=70
coins=900
character=2
top_color=-1
outfit={
"hat": "straw_hat"
}
map="neon"
bought_maps=[]
runs_won=0
story_step=4
story_intros=1
story_acts_done=1
power="whirlpool"

[settings]

music_volume=0.3
sfx_volume=0.4
ui_volume=0.5
aim_sensitivity=1.25
cards_on=true
CFG
	adb push "$OUT/antes.cfg" $DATA/profile.cfg > /dev/null
	adb shell "chown \$(stat -c %u:%g $DATA) $DATA/profile.cfg; chmod 600 $DATA/profile.cfg; restorecon $DATA/profile.cfg; touch $DATA/rapido"
}
relay() {
	(cd server/relay && npx wrangler dev --port 8799 > "../../$OUT/relay.log" 2>&1) &
	for i in $(seq 40); do curl -s -m 2 http://127.0.0.1:8799/ > /dev/null && break; sleep 1; done
}
pc() { # pc nome opções... : um jogo de PC sem tela
	local name=$1; shift
	./godot --headless --script res://tests/online_check.gd -- --server=ws://127.0.0.1:8799 --name="$name" --file="$PWD/$OUT/sala.txt" "$@" > "$OUT/pc_$name.log" 2>&1 &
}
join_room() {
	for i in $(seq 60); do [ -s "$OUT/sala.txt" ] && break; sleep 1; done
	local code; code=$(cat "$OUT/sala.txt"); say "sala $code"
	press "Desafie seus amigos*"
	for i in 0 1 2 3 4; do press "${code:$i:1}" 60; done
	shot codigo
	press Entrar; sleep 6
}

adb root > /dev/null; adb wait-for-device; sleep 2
adb shell wm size 720x1600
adb shell wm density 280
adb shell cmd overlay enable com.android.internal.display.cutout.emulation.tall
adb shell cmd overlay list | grep -i cutout | head; adb shell dumpsys display | grep -io 'cutout[^}]*}' | sort -u | head -3
adb shell settings put global window_animation_scale 0
adb shell settings put secure show_ime_with_hard_keyboard 1
adb install "${OLD:-$APK}" > /dev/null || { bad "não instalou"; exit 1; }
sleep 25 # recém-ligado, o Android ainda troca chip e tema, e isso reabre o app no meio da carga
adb logcat -c

case $PART in
aviso)
	mkdir -p "$OUT/site"
	echo '{"version": "999.0.0", "protocol": 999, "apk": "https://ocrazyoff.github.io/baianinho/TacoTorto.apk", "files": []}' > "$OUT/site/version.json"
	python3 -m http.server 8088 --directory "$OUT/site" > "$OUT/site.log" 2>&1 &
	relay
	seed_profile
	pc Dono --role=host --people=2 --shots=14
	start_app
	press Atualizar 200; shot aviso; sleep 3
	adb logcat -d | grep -qE "START .*VIEW dat=https:..ocrazyoff" || bad "Atualizar não abriu o endereço do app"
	open_app; sleep 6
	[ -z "$(where Depois)" ] || bad "o aviso continuou aberto depois de Atualizar"
	press Personalizar; shot personalizar
	press Pronto
	join_room; shot sala
	wait_state modo online 90 || bad "a partida não começou"
	adb shell touch $DATA/autoplay
	sleep 15; shot partida
	adb shell input keyevent HOME; sleep 8; open_app; sleep 6; alive "voltar ao app"; shot retorno
	[ "$(state modo)" = online ] || bad "saiu da partida ao trocar de aplicativo"
	for i in $(seq 40); do grep -q "^FIM" "$OUT/pc_Dono.log" && break; sleep 5; done
	shot fim
	grep -E "^(ROOM|RESULT|FIM|VISTAS)" "$OUT/pc_Dono.log" | cut -c1-90
	grep -q "^FIM" "$OUT/pc_Dono.log" || bad "a partida não chegou ao fim"
	;;
historia)
	seed_profile # ainda na versão anterior
	start_app; shot a1_antes
	adb install -r "$APK" || bad "não instalou por cima"
	start_app; shot a2_depois
	[ "$(state historia)" = 4 ] && [ "$(state moedas)" = 900 ] || bad "o progresso mudou: $(spy | head -1)"

	press "Loja"; sleep 5; shot b1_loja_tacos
	press "Taco do Caixa"; sleep 4; shot b2_taco
	press "Comprar por 150"; sleep 2; shot b3_confirmar
	press "Comprar"; sleep 3; shot b4_comprado
	press "Usar"; sleep 2; shot b5_usando
	[ "$(state moedas)" = 750 ] || bad "a compra não tirou 150 moedas: $(state moedas)"
	adb shell input swipe 1150 560 1150 200 700; sleep 3; shot b6_rolada
	press "Roupas e acessórios"; sleep 7; shot b7_roupas
	press "Avental"; sleep 4; shot b8_avental
	press "Mesas"; sleep 7; shot b9_mesas
	press "Mesa Florida"; sleep 5; shot b10_mesa
	press "Voltar"
	adb exec-out cat $DATA/profile.cfg | tee "$OUT/depois.cfg"
	for line in 'name="Testador"' 'level=5' 'story_step=4' 'power="whirlpool"' 'music_volume=0.3' 'aim_sensitivity=1.25' '"straw_hat"' 'cue_beto'; do
		grep -qF -- "$line" "$OUT/depois.cfg" || bad "sumiu do progresso: $line"
	done

	press "Jogar"; shot c1_modos
	press "Solo"; sleep 1; shot c2_solo
	press "Continuar história"; sleep 5; shot c3_chegada
	press "Pular"; sleep 5; shot c4_mapa
	press "Jogar"; sleep 3; shot c5_conversa
	press "Pular"
	wait_state fase 1 120 || bad "a partida do Ato 2 não começou"
	sleep 5; shot d1_partida
	[ "$(state mapa)" = arena ] || bad "a partida não foi na arena"
	at=$(where "[camera]"); [ -n "$at" ] && { adb shell input tap $at; sleep 4; shot d2_vista; adb shell input tap $at; sleep 2; }
	adb shell input swipe 1540 300 1540 480 900; sleep 12; shot d3_tacada
	[ "$(state tacadas)" -ge 1 ] || say "aviso: o gesto na barra de força não deu tacada"
	adb shell touch $DATA/autoplay
	for n in $(seq 60); do
		sleep 8
		[ $((n % 8)) = 0 ] && shot "d4_jogo$n"
		[ "$(state fase)" = 6 ] && break
	done
	sleep 3; shot e1_fim
	[ "$(state fase)" = 6 ] || bad "a partida do Ato 2 não acabou: $(spy | head -1)"
	adb shell rm -f $DATA/autoplay
	press "Continuar"; sleep 2; shot e2_conversa
	press "Pular"; sleep 6; shot e3_mapa
	say "história: $(state historia)  moedas: $(state moedas)"
	;;
torneio)
	relay
	seed_profile
	start_app
	press "Desafie seus amigos*"
	press "Criar sala"; sleep 5
	press "Torneio de 8" 40; sleep 2; shot a1_sala_8
	sleep 25 # o primeiro 3D desenhado prende o simulador por vários segundos
	press "Torneio de 4"; sleep 8; shot a2_sala_4
	press "3 bolas"; press "2 x 2"; sleep 2; shot a3_sala_2x2
	press "Sair da sala"; sleep 3; shot a4_saiu
	[ -n "$(where "Criar sala")" ] && press Voltar
	pc Dono --role=host --people=4 --cup=8 --balls=3 --limit_s=1000 --hold=6
	pc Ana --role=guest --cup=8 --limit_s=1000
	pc Bia --role=guest --cup=8 --limit_s=1000
	join_room; shot b1_na_sala
	for i in $(seq 60); do [ "$(state torneio)" != nao ] && break; sleep 1; done
	shot b2_chave
	wait_state modo online 60 || bad "a partida do torneio não começou"
	sleep 6; shot b3_partida
	adb shell touch $DATA/autoplay
	last=
	for n in $(seq 180); do
		sleep 4
		now="$(state torneio) fase=$(state fase) eu=$(state eu) jogo=$(state jogo)"
		key="$(state torneio)_$(state fase)_$(state eu)"
		case $key in *_6_*|break_*|done_*|play_*_-1) [ "$key" != "$last" ] && { last=$key; shot "c_$n"; say "$now"; };; esac
		alive "torneio"
		grep -q "NA SALA" "$OUT/pc_Dono.log" && break
	done
	sleep 3; shot d1_final
	grep -hE "^(ROOM|TORNEIO|NA SALA|PESO)" "$OUT/pc_Dono.log" | cut -c1-160
	grep -q "NA SALA" "$OUT/pc_Dono.log" || bad "o torneio não chegou ao fim"
	;;
cartas)
	seed_profile
	start_app
	for scene in torta torta8 lendarias; do
		echo $scene > "$OUT/cena"
		adb push "$OUT/cena" $DATA/cena > /dev/null; adb shell chmod 666 $DATA/cena
		end=$((SECONDS + 200))
		until adb shell cat $DATA/cena.log 2>/dev/null | tr -d '\r' | grep -qx "pronta $scene"; do
			[ $SECONDS -gt $end ] && { bad "a cena não acabou: $scene"; break; }
			alive "cena $scene"; sleep 2
		done
		say "cena $scene"
	done
	shot a1_mao
	press "Parar o Tempo"; shot a2_balao # no toque, o primeiro mostra o balão
	press "Mão Leve"; sleep 1; press "Mão Leve"; sleep 3; shot a3_escolha
	press "Troca de Destino*" 20; sleep 2; shot a4_roubou
	press "Buraco Negro"; sleep 1; press "Buraco Negro"; sleep 1; shot a5_jogou
	adb shell cat $DATA/cena.log | tr -d '\r' | tee "$OUT/cena.log"
	for f in $(adb shell ls $DATA | tr -d '\r' | grep "^cena_"); do adb exec-out cat $DATA/$f > "$OUT/$f"; done
	grep -q '^torta: viu \["caiu", "volta", "reta", "aviso", "turno"\] | giz 2, cartas 5, mesa torta ativa false' "$OUT/cena.log" || bad "Mesa Torta ou aviso de giz diferente do esperado"
	grep -q '^torta8: .*8 na mesa true, fase [12]$' "$OUT/cena.log" || bad "a 8 não voltou para a mesa com a Mesa Torta"
	adb shell am force-stop $PKG
	start_app
	press "Cartas"; sleep 4; shot b1_colecao
	for n in 2 3 4 5; do adb shell input swipe 800 600 800 150 900; sleep 3; shot b${n}_colecao; done
	;;
esac
alive "fim"
finish
