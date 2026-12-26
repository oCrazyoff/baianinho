#!/usr/bin/env bash
# Usa o app de teste (tools/android_test_build.sh) num Android simulado, uma parte por vez:
#   aviso     aviso de versão nova, nome, sala com um jogo de PC e troca de aplicativo
#   historia  instala por cima da versão anterior com progresso, loja, mapa e partida do Ato 2
#   torneio   tela da sala com os botões do torneio e um torneio de 8 com três jogos de PC
#   cartas    cartas lendárias na mão e na escolha, aviso de giz com a mão cheia e Mesa Torta
#   solo      sem internet: menu Solo, seletor de efeito com o dedo, pausa e um Campeonato inteiro
#   ato1      história do zero: abertura, mesa do Beto, mão de 3 cartas que passa adiante, e todas as cenas
#   final     final em dupla do Ato 2: cena, Mesa dos Campeões, troféu e poder novo
#   ato3      instala por cima da anterior com o Ato 2 vencido: os quatro confrontos do Ato 3, o final e a loja
#   entrada   com o 3D ligado, mede a travada ao entrar no pátio do Ato 3, comparando com a arena e o boteco
#   atualizar botão Atualizar: pacote adulterado, pacote bom, pacote que não abre, volta à sala e .apk inteiro
#   chegar    da versão anterior (0.20.0 em diante) para esta pelo botão Atualizar: progresso, história e uma partida online
#   instalar  botão Atualizar quando muda o app inteiro: baixa o .apk e instala por cima, com o pacote velho ainda lá
#   deck      montar o deck com o toque, aviso de deck incompleto, balão dos efeitos ativos, e a música abaixando
#   fundo     com o 3D sempre ligado: a vitória contra o Kurosawa e o começo da final em dupla, três vezes cada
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
	sed -i "s/^story_step=.*/story_step=${1:-4}/; s/^story_intros=.*/story_intros=${2:-1}/; s/^power=.*/power=\"${3:-whirlpool}\"/" "$OUT/antes.cfg"
	[ "${1:-4}" = 0 ] && sed -i "s/^story_acts_done=.*/story_acts_done=0/" "$OUT/antes.cfg"
	adb push "$OUT/antes.cfg" $DATA/profile.cfg > /dev/null
	adb shell "chown \$(stat -c %u:%g $DATA) $DATA/profile.cfg; chmod 600 $DATA/profile.cfg; restorecon $DATA/profile.cfg; touch $DATA/rapido"
}
stage() { # stage cena [segundos] : monta a cena de tests/android_spy.gd e espera ficar pronta
	local end=$((SECONDS + ${2:-200}))
	echo $1 > "$OUT/cena"
	adb push "$OUT/cena" $DATA/cena > /dev/null; adb shell chmod 666 $DATA/cena
	until adb shell cat $DATA/cena.log 2>/dev/null | tr -d '\r' | grep -qx "pronta $1"; do
		[ $SECONDS -gt $end ] && { bad "a cena não acabou: $1"; return 1; }
		alive "cena $1"; sleep 2
	done
	say "cena $1"
}
scene_photos() {
	adb shell cat $DATA/cena.log | tr -d '\r' | tee "$OUT/cena.log"
	for f in $(adb shell ls $DATA | tr -d '\r' | grep "^cena_"); do adb exec-out cat $DATA/$f > "$OUT/$f"; done
}
check() { # check chave valor descrição
	[ "$(state "$1")" = "$2" ] || bad "$3: esperava $1=$2 e veio $(state "$1")"
}
play_out() { # joga sozinho até a partida acabar, por até $1 segundos
	local end=$((SECONDS + $1))
	adb shell touch $DATA/autoplay
	while [ $SECONDS -lt $end ] && [ "$(state fase)" != 6 ]; do alive partida; sleep 5; done
	adb shell rm -f $DATA/autoplay
	[ "$(state fase)" = 6 ]
}
talk_on() { # espera a conversa ou a cena, que demoram no primeiro 3D
	for i in $(seq 60); do [ -n "$(where Pular)" ] && break; sleep 1; done; sleep 3
}
has_text() { [ -n "$(where "$1")" ] || bad "$2: não vi \"$1\""; }
find_scrolled() { # rola a lista da loja até o item aparecer inteiro
	local n; for n in $(seq 12); do [ -n "$(where "$1")" ] && return 0; adb shell input swipe 1150 480 1150 330 800; sleep 2; done
	bad "não achei na loja: $1"; return 1
}
news() { # no mapa da história: espera sossegar e fecha o aviso de cartas novas, se vier
	local free=0
	for i in $(seq 40); do
		[ -n "$(where "Montar deck")" ] && [ -n "$(where Continuar)" ] && { shot "${1:-novas_cartas}"; press Continuar; sleep 3; return; }
		[ -n "$(where "Usar este poder")" ] && return
		[ "$(state ocupado)" = false ] && free=$((free + 1)) || free=0
		[ $free -ge 4 ] && return
		sleep 1
	done
}
fight() { # fight confronto nome mesa mapa [segundos jogando de verdade antes da cena montada]
	local step=$1 name=$2 try
	for try in 1 2 3; do
		press Jogar; talk_on; shot "f${step}_${name}_antes$try"; press Pular
		wait_state fase 1 400 || { bad "a partida não começou: $name"; shot "f${step}_preso"; finish; }
		sleep 4; shot "f${step}_${name}_mesa$try"; say "mão: $(state mao)"
		check mesa "$3" "mesa de $name"; check mapa "$4" "lugar de $name"
		at=$(where "[camera]"); [ -n "$at" ] && { adb shell input tap $at; sleep 4; shot "f${step}_${name}_cima$try"; adb shell input tap $at; sleep 3; }
		if [ $try = 1 ] && [ "${5:-0}" -gt 0 ] && play_out $5; then say "$name: partida inteira jogada"; else
			sleep 6; wait_state fase 1 200; sleep 2; adb shell rm -f $DATA/cena.log; stage final 90; wait_state fase 6 150 || bad "a partida não acabou: $name"
		fi
		shot "f${step}_${name}_fim$try"
		press Continuar; talk_on; shot "f${step}_${name}_depois$try"
		[ "$(state historia)" = $((step + 1)) ] && return 0
		press Pular; sleep 5; news
	done
	bad "não venceu: $name"; finish
}
relay() {
	(cd server/relay && npx wrangler dev --port 8799 > "../../$OUT/relay.log" 2>&1) &
	for i in $(seq 40); do curl -s -m 2 http://127.0.0.1:8799/ > /dev/null && break; sleep 1; done
}
pc() { # pc nome opções... : um jogo de PC sem tela
	local name=$1; shift
	./godot --headless --script res://tests/online_check.gd -- --server=ws://127.0.0.1:8799 --name="$name" --file="$PWD/$OUT/sala.txt" "$@" > "$OUT/pc_$name.log" 2>&1 &
}
go_online() { # até a 0.20.0 era um botão do menu; depois, Jogar e Online
	if [ -n "$(where "Desafie seus amigos*")" ]; then press "Desafie seus amigos*"; else press Jogar; press Online; fi
}
join_room() {
	for i in $(seq 60); do [ -s "$OUT/sala.txt" ] && break; sleep 1; done
	local code; code=$(cat "$OUT/sala.txt"); say "sala $code"
	go_online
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
	echo '{"version": "999.0.0", "protocol": 999, "apk": "http://10.0.2.2:8088/TacoTorto.apk", "files": []}' > "$OUT/site/version.json"
	python3 -m http.server 8088 --directory "$OUT/site" > "$OUT/site.log" 2>&1 &
	relay
	seed_profile
	pc Dono --role=host --people=2 --shots=14
	start_app
	press Atualizar 200; sleep 3; shot aviso # o arquivo não existe: tem de avisar e deixar tentar de novo
	press Depois; for i in $(seq 30); do [ -z "$(where Depois)" ] && break; sleep 1; done # depois do primeiro 3D o toque demora
	[ -z "$(where Depois)" ] || bad "o aviso continuou aberto depois de Depois"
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
	press "Continuar história"; sleep 5; news c2_novas; talk_on; shot c3_chegada
	press "Pular"; sleep 5; shot c4_mapa
	press "Jogar"; sleep 3; shot c5_conversa
	press "Pular"
	wait_state fase 1 120 || bad "a partida do Ato 2 não começou"
	sleep 5; shot d1_partida
	[ "$(state mapa)" = arena ] || bad "a partida não foi na arena"
	check mesa table_kyle "a partida não foi na mesa do adversário"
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
	press "Pular"; sleep 6; news e3_novas; shot e3_mapa
	say "história: $(state historia)  moedas: $(state moedas)"
	;;
torneio)
	relay
	seed_profile
	start_app
	go_online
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
	stage torta; stage torta8; stage lendarias 500
	shot a1_mao
	press "Parar o Tempo"; shot a2_balao # no toque, o primeiro mostra o balão
	press "Mão Leve"; sleep 1; press "Mão Leve"; sleep 3; shot a3_escolha
	press "Troca de Destino*" 20; sleep 2; shot a4_roubou
	press "Buraco Negro"; sleep 1; press "Buraco Negro"; sleep 1; shot a5_jogou
	stage poder; shot p2_botao
	press "[poder]"; shot p3_cena; sleep 3; shot p4_depois; sleep 5; shot p5_mais_tarde
	hold() { # hold nome x y : segura o dedo, solta, e nada de dica nem balão, segurando ou depois
		adb shell input swipe $2 $3 $2 $3 2500 & sleep 1.8; adb exec-out screencap -p > "$OUT/q_$1_segurando.png"; check dica nao "dica segurando: $1"
		wait $!; sleep 3; shot "q_$1"; check dica nao "dica depois de tocar: $1"
	}
	hold poder 163 486; hold angulo 1458 400; hold forca 1540 180; hold chat 1542 665
	hold camera $(where "[camera]"); hold camera_volta $(where "[camera]"); hold esconder $(where "Esconder")
	hold pausa $(where "[pause]"); press Continuar
	adb shell input tap 163 486; sleep 3; shot q_poder_de_novo; check dica nao "dica no poder"
	scene_photos
	grep -q '^torta: viu \["caiu", "volta", "reta", "aviso", "turno"\] | giz [3-5], cartas 5, mesa torta ativa false' "$OUT/cena.log" || bad "Mesa Torta ou aviso de giz diferente do esperado"
	grep -q '^torta8: .*8 na mesa true, fase [12]$' "$OUT/cena.log" || bad "a 8 não voltou para a mesa com a Mesa Torta"
	adb shell am force-stop $PKG
	start_app
	press "Meu deck"; sleep 4; shot b1_colecao
	for n in 2 3 4 5; do adb shell input swipe 800 600 800 150 900; sleep 3; shot b${n}_colecao; done
	;;
solo)
	seed_profile
	adb shell svc wifi disable; adb shell svc data disable; sleep 3
	adb shell ping -c 1 -W 2 8.8.8.8 > /dev/null 2>&1 && bad "o simulador continuou com internet"
	start_app
	press Jogar; press Solo; shot a1_solo
	press "1v1 com IA"; shot a2_1v1; press Voltar
	[ -n "$(where "2v2 com IA")" ] || { press Jogar; press Solo; }
	press "2v2 com IA"; shot a3_2v2; press Voltar
	[ -n "$(where Campeonato)" ] || { press Jogar; press Solo; }
	press Campeonato; press 8; shot a4_oito
	press Fácil; press 4; press 3; shot a5_quatro
	press "Começar campeonato"; sleep 6; shot b1_chave
	wait_state fase 1 200 || bad "a sua vez no campeonato não chegou"
	sleep 5; shot b2_vez
	[ -n "$(where Pronto)" ] && { press Pronto; sleep 2; } # veio de uma falta: a branca está na mão
	before=$(state tacadas)
	press "[efeito]"; shot c1_grande
	check grande true "tocar no efeito não abriu a bola grande"
	check efeito "(0.0,0.0)" "o toque que abre mudou o efeito"
	read -r x y <<< "$(where "[bola grande]")"
	adb shell input swipe $x $y $((x + 90)) $((y + 110)) 900; sleep 3; shot c2_arrastou; say "efeito: $(state efeito)"
	[ "$(state efeito)" != "(0.0,0.0)" ] || bad "arrastar na bola grande não mudou o efeito"
	adb shell input tap $x $((y - 130)); sleep 3; shot c3_tocou; say "efeito: $(state efeito)"
	press "Voltar ao meio"; check efeito "(0.0,0.0)" "Voltar ao meio"
	adb shell input tap $((x - 100)) $y; sleep 2; say "efeito: $(state efeito)"
	press Pronto; shot c4_pronto; check grande false "Pronto não fechou"
	press "[efeito]"; check grande true "não abriu de novo"; adb shell input tap 60 330; sleep 3; check grande false "tocar fora não fechou"
	press "[efeito]"; check grande true "não abriu pela terceira vez"; adb shell input keyevent BACK; sleep 3; alive "voltar do Android"; say "depois do voltar: grande=$(state grande) fase=$(state fase)"; shot c5_voltar
	[ "$(state grande)" = true ] && press Pronto
	[ -n "$(where Continuar)" ] && press Continuar
	check tacadas "$before" "mexer no efeito deu tacada"
	press "[pause]"; shot d1_pausa; sleep 15; press Continuar; sleep 2
	check fase 1 "a pausa tirou a vez"
	adb shell touch $DATA/autoplay
	for try in 1 2 3; do # até ser campeão
		last=
		for n in $(seq 200); do
			sleep 4; alive campeonato
			key="$(state torneio)_$(state fase)_$(state jogo)"
			case $key in *_6_*|break_*|done_*) [ "$key" != "$last" ] && { last=$key; shot "e${try}_$n"; };; esac
			[ "$(state torneio)" = done ] && break
		done
		sleep 5; shot "f${try}_fim"; say "moedas: $(state moedas)"
		check torneio done "o campeonato sem internet não acabou"
		[ "$(state moedas)" -ge 1050 ] && { say "campeão"; break; }
		[ $try = 3 ] || { press "Jogar outro"; press "Começar campeonato"; }
	done
	press "Jogar outro"; sleep 2; shot g1_sala
	press "Começar campeonato"; wait_state fase 1 300; stage perder; scene_photos
	;;
ato1)
	seed_profile 0 0 master_hand
	start_app
	press Jogar; press Solo; press "Modo história"; sleep 4; shot a1_abertura
	check cena bar_door "a cena de abertura não apareceu"
	press Pular; sleep 6; shot a2_mapa
	press Jogar; sleep 3; shot a3_conversa; press Pular
	wait_state fase 1 200 || bad "a partida contra o Beto não começou"
	sleep 5; shot b1_beto; say "mão: $(state mao)"
	check mesa table_beto "não é a mesa do Beto"; check mapa boteco "o Ato 1 não é no boteco"
	[ "$(state mao | tr ',' '\n' | sort -u | grep -cxE "long_aim|turbo|shaky_hand|chalk_shield|extra_chalk")" = 3 ] || bad "a primeira mão não são 3 cartas do deck: $(state mao)"
	for try in 1 2 3; do
		play_out 600 || { bad "a partida do Beto não acabou"; shot b2_preso; finish; }
		shot "b2_fim$try"; hand=$(state mao); say "mão no fim: $hand  história: $(state historia)"
		press Continuar; sleep 2; press Pular; sleep 6; news "c0_novas$try"
		[ "$(state historia)" = 1 ] && break
		press Jogar; press Pular; wait_state fase 1 200
	done
	check historia 1 "não venceu o Beto em 3 tentativas"
	shot c1_mapa; adb exec-out cat $DATA/profile.cfg | tee "$OUT/depois.cfg" | grep -A3 deck
	press Jogar; sleep 3; press Pular
	wait_state fase 1 300 || bad "a partida contra a Cleide não começou"
	sleep 4; shot c2_cleide; say "mão: $(state mao)"
	check mesa table_cleide "não é a mesa da Cleide"
	adb shell am force-stop $PKG; start_app
	stage cenas 300; scene_photos
	[ "$(grep -c "desenho true" "$OUT/cena.log")" -ge 17 ] || bad "faltou desenho em alguma cena"
	;;
final)
	seed_profile 7 2
	start_app
	press Jogar; press Solo; press "Continuar história"; sleep 5; news a0_novas; shot a1_mapa
	for try in 1 2 3; do
		press Jogar; for i in $(seq 40); do [ -n "$(where Pular)" ] && break; sleep 1; done; sleep 3; shot "a2_conversa$try"
		check cena final_faceoff "a cena da final não apareceu"
		press Pular
		wait_state fase 1 300 || bad "a sua vez na final não chegou"
		sleep 4; shot "b1_final$try"; check mapa arena "a final não é na arena"; say "mesa: $(state mesa)  mão: $(state mao)"
		if [ $try = 1 ] && play_out 420; then :; else
			sleep 6; wait_state fase 1 200; sleep 2; stage final 60; wait_state fase 6 150 || bad "a final não acabou"
		fi
		shot "c1_fim$try"
		press Continuar; sleep 4; shot "c2_depois$try"
		[ "$(state historia)" = 8 ] && break
		press Pular; sleep 5; news
	done
	check historia 8 "não venceu a final"
	check cena trophy "a cena do troféu não apareceu"
	press Pular; sleep 6; news d0_novas; sleep 4; shot d1_festa
	press "Usar este poder"; sleep 5; shot d2_chegada
	check cena neon_gate "a chegada a Neo-Tóquio não apareceu"
	press Pular; sleep 5; shot d3_mapa; has_text "Poder: Assalto" "nome do poder no mapa"
	adb exec-out cat $DATA/profile.cfg | tee "$OUT/depois.cfg" | grep -E "power|story"
	grep -q 'power="heist"' "$OUT/depois.cfg" || bad "o poder novo não ficou escolhido"
	;;
ato3)
	seed_profile 8 2 heist # ainda na versão anterior, com o Ato 2 vencido
	sed -i "s/^story_acts_done=.*/story_acts_done=2/; s/^coins=.*/coins=3000/" "$OUT/antes.cfg"
	adb shell "cat > $DATA/profile.cfg" < "$OUT/antes.cfg"
	start_app; press Jogar; press Solo; press "Continuar história"; sleep 6; shot a1_antes
	adb shell am force-stop $PKG
	adb install -r "$APK" || bad "não instalou por cima"
	start_app; shot a2_depois; check historia 8 "o progresso mudou"; check moedas 3000 "as moedas mudaram"
	press Jogar; press Solo; press "Continuar história"; sleep 5; news b0_novas; talk_on; shot b1_chegada
	check cena neon_gate "a chegada a Neo-Tóquio não apareceu"
	press Pular; sleep 6; shot b2_mapa
	fight 8 kenji table_kenji temple 420; press Pular; sleep 6; news b3_novas; shot b3_mapa
	fight 9 aoi table_aoi temple; press Pular; sleep 6; news
	fight 10 ryuji table_ryuji temple; press Pular; sleep 6; news
	fight 11 kurosawa table_kurosawa temple 300
	check cena reverence "a entrega da espada não apareceu"
	press Pular; sleep 7; news c1_novas; sleep 4; shot c1_festa
	check cena "" "o boteco veio antes do poder novo"
	press "Usar este poder"; talk_on; shot c2_outro
	check cena tell_ze "o boteco não apareceu depois do poder novo"
	for n in $(seq 30); do [ "$(state cena)" = rift ] && break; adb shell input tap 800 620; sleep 2; done
	sleep 3; shot c3_fenda; check cena rift "a fenda não apareceu"
	press Pular; sleep 6; shot c4_mapa; has_text "Poder: Corte do Samurai" "nome do poder no mapa"
	press Voltar; press Jogar; press Solo; press "Modo história"; sleep 12; shot c5_de_novo
	[ -z "$(where Pular)" ] || bad "o final repetiu ao voltar ao mapa"
	adb shell am force-stop $PKG; start_app
	press Jogar; press Solo; press "Modo história"; sleep 12; shot c6_reaberto
	[ -z "$(where Pular)" ] || bad "o final repetiu ao reabrir o app"
	adb exec-out cat $DATA/profile.cfg | tee "$OUT/depois.cfg" | grep -E "^(power|story|coins)"
	grep -q 'power="samurai_cut"' "$OUT/depois.cfg" || bad "o Corte do Samurai não ficou escolhido"
	press Voltar
	press Loja; sleep 8; find_scrolled "Espada do Mestre"; shot d1_tacos
	press "Espada do Mestre"; sleep 5; shot d2_espada
	press "Comprar por 700"; press Comprar; sleep 3; press Usar; shot d3_usando
	press "Roupas e acessórios"; sleep 10; shot d4_roupas
	for item in "Jaqueta jeans" "Capa de corvo" "Casaco haori" "Traje do mestre"; do
		find_scrolled "$item" && { press "$item"; sleep 5; shot "d5_${item// /_}"; }
	done
	press Mesas; sleep 10; find_scrolled "Mesa do Clã" && { press "Mesa do Clã"; sleep 5; shot d6_mesas; }
	press Voltar
	press Jogar; press Solo; press "1v1 com IA"; press "Começar partida"
	wait_state fase 1 300 || bad "o 1v1 não começou"
	sleep 4; shot e1_espada
	adb shell rm -f $DATA/cena.log; stage poder; press "[poder]"; shot e2_corte; sleep 6; shot e3_corte
	scene_photos
	;;
entrada)
	seed_profile 11 3
	adb shell rm -f $DATA/rapido
	for step in 4 8 0; do
		adb shell am force-stop $PKG; start_app; stage "entrada_$step" 400
	done
	scene_photos
	;;
deck)
	relay
	seed_profile
	start_app
	check deck 5 "o deck do começo"
	press "Meu deck"; sleep 3; shot a1_deck; sleep 10 # o primeiro 3D prende o simulador
	press "Turbo"; wait_state deck 4 20; check deck 4 "tocar numa carta do deck não tirou"; shot a2_quatro
	press "Caçapas Gulosas"; check deck 4 "uma carta trancada entrou"; shot a2_trancada
	adb shell input swipe 800 600 800 480 700; sleep 2; check deck 4 "arrastar a lista mexeu no deck"
	press Pronto; shot a3_menu
	press Jogar; press Solo; press "1v1 com IA"; shot b1_sala
	press "Começar partida"; shot b2_aviso; check fase 0 "a partida começou com o deck incompleto"
	has_text "Montar deck" "aviso de deck com menos de 5 cartas"
	press "Agora não"; check fase 0 "Agora não começou a partida"
	press "Começar partida"; press "Montar deck"; sleep 2; shot b3_montar
	press "Soluço"; wait_state deck 5 20; check deck 5 "a carta liberada não entrou"
	press "Reciclagem"; shot b4_troca; check deck 5 "com o deck cheio, a sexta carta entrou"
	press "Sai?"; sleep 5; shot b5_trocou; check deck 5 "a troca mudou o tamanho do deck"
	adb shell am force-stop $PKG; start_app
	adb shell cat $DATA/profile.cfg | tee "$OUT/depois.cfg" | grep -E "^deck"
	grep -E "^deck" "$OUT/depois.cfg" | grep recycle | grep -qv hiccup || bad "a troca não ficou guardada"
	check deck 5 "o deck depois de reabrir"
	press "Meu deck"; sleep 2; shot b6_reaberto; sleep 10
	press "Escudo de Giz"; wait_state deck 4 20; check deck 4 "não tirou"
	press Pronto
	go_online; press "Criar sala" 60; sleep 15; shot c1_sala_quatro
	press "Deck 4/5"; sleep 2; press "Escudo de Giz"; wait_state deck 5 20; check deck 5 "não montou pela sala"; press Pronto; shot c2_sala_cinco
	has_text "Seu deck" "o botão da sala não voltou"
	press "Sair da sala"; sleep 3; [ -n "$(where "Criar sala")" ] && press Voltar

	stage efeitos 400; shot d1_efeitos
	angle=$(state angulo)
	for n in 1 2 3 4; do
		press "[efeito ativo $n]"; adb exec-out screencap -p > "$OUT/d2_balao_$n.png"; say "balão $n: $(state balao)"
		[ -n "$(state balao)" ] || bad "tocar no efeito $n não abriu o balão"
	done
	press "[efeito ativo 4]"; check balao "" "tocar de novo não fechou o balão"
	press "[efeito ativo 1]"; adb shell input tap 800 330; sleep 2; check balao "" "tocar fora não fechou o balão"
	check angulo "$angle" "os toques mexeram na mira"

	stage poder; press "[poder]"; sleep 12
	adb shell am force-stop $PKG; start_app
	stage final 400; wait_state fase 6 200 || bad "a vitória não veio"; sleep 10; shot e1_vitoria
	adb shell am force-stop $PKG; start_app
	stage derrota 400; wait_state fase 6 200 || bad "a derrota não veio"; sleep 10; shot e2_derrota
	scene_photos
	[ "$(grep -c "^som: música abaixou 9 dB" "$OUT/cena.log")" -ge 4 ] || bad "a música não abaixou nos quatro momentos (poder pronto, poder, vitória e derrota)"
	;;
fundo)
	burst() { # burst nome : seis fotos seguidas, sem mexer no 3D
		local k; for k in 1 2 3 4 5 6; do adb exec-out screencap -p > "$OUT/$1_$k.png"; sleep 2; done; say "fotos $1 | $(spy | head -1)"
	}
	for n in 1 2 3; do
		for step in 11 7; do
			adb shell am force-stop $PKG
			seed_profile $step 3
			[ $step = 11 ] && sed -i "s/^story_acts_done=.*/story_acts_done=2/" "$OUT/antes.cfg" && adb shell "cat > $DATA/profile.cfg" < "$OUT/antes.cfg"
			adb shell rm -f $DATA/rapido $DATA/show3d $DATA/cena.log
			start_app; press Jogar; press Solo; press "Continuar história"; sleep 8; news
			press Jogar; talk_on; press Pular
			wait_state fase 1 300 || bad "a partida não começou: $step, vez $n"
			burst "g${n}_${step}_comeco"
			[ $step = 7 ] && continue
			stage final 150; wait_state fase 6 200 || bad "a partida não acabou: $step, vez $n"
			burst "g${n}_${step}_vitoria"
		done
	done
	;;
chegar)
	mkdir -p "$OUT/site"
	python3 -m http.server 8088 --directory "$OUT/site" > "$OUT/site.log" 2>&1 &
	relay
	seed_profile
	start_app; shot a1_antes; before=$(state versao); say "instalada: $before"
	cp "$(dirname "$APK")/versoes/boa/"* "$OUT/site/"
	adb shell am force-stop $PKG; start_app
	press Atualizar 200; for i in 1 2 3 4; do adb exec-out screencap -p > "$OUT/a2_baixando_$i.png"; done
	for i in $(seq 180); do [ "$(state pacote)" = 0.99.0/true ] && break; sleep 1; done
	check pacote 0.99.0/true "a versão nova não abriu pelo botão"; check versao 0.99.0 "a versão não mudou"
	alive "atualizar"; ready; shot b1_menu
	check historia 4 "a história mudou"; check moedas 900 "as moedas mudaram"
	press "Meu deck"; sleep 4; shot b2_deck
	adb shell am force-stop $PKG; start_app; check pacote 0.99.0/true "não ficou na versão nova ao reabrir"
	adb exec-out cat $DATA/profile.cfg > "$OUT/depois.cfg"
	for line in 'name="Testador"' 'level=5' 'story_step=4' 'power="whirlpool"' 'music_volume=0.3' 'aim_sensitivity=1.25' '"straw_hat"'; do
		grep -qF -- "$line" "$OUT/depois.cfg" || bad "sumiu do progresso: $line"
	done
	adb shell dumpsys package $PKG | grep -m1 versionName # o .apk continua o antigo
	pc Dono --role=host --people=2 --shots=8
	join_room; shot c1_sala
	wait_state modo online 120 || bad "a partida com o PC não começou"
	adb shell touch $DATA/autoplay; sleep 20; shot c2_partida
	for i in $(seq 40); do grep -q "^FIM" "$OUT/pc_Dono.log" && break; sleep 5; done
	grep -E "^(ROOM|RESULT|FIM)" "$OUT/pc_Dono.log" | cut -c1-90
	grep -q "^FIM" "$OUT/pc_Dono.log" || bad "a partida com o PC não chegou ao fim"
	adb shell am force-stop $PKG; adb shell rm -f $DATA/autoplay; start_app
	press Jogar; press Solo; press "Continuar história"; sleep 8; shot d1_historia
	;;
atualizar|instalar)
	V=$(dirname "$APK")/versoes
	mkdir -p "$OUT/site"
	python3 -m http.server 8088 --directory "$OUT/site" > "$OUT/site.log" 2>&1 &
	publish() { cp "$V/$1"/*.pck "$V/$1"/*.apk "$OUT/site/" 2>/dev/null; cp "$V/$1/version.json" "$OUT/site/"; say "no ar: $1"; }
	is_version() { # is_version versão pacote segundos o quê
		local end=$((SECONDS + $3))
		while [ $SECONDS -lt $end ]; do [ "$(state versao)" = "$1" ] && [ "$(state pacote)" = "$2" ] && { say "$4: versão $1, pacote $2"; return 0; }; sleep 1; done
		bad "$4: esperava $1 ($2) e está $(state versao) ($(state pacote))"; shot "versao_errada_${1//./_}"; return 1
	}
	kept() { [ "$(state historia)" = 4 ] && [ "$(state moedas)" = 900 ] || bad "o progresso mudou: $1: $(spy | head -1)"; }
	ui() { adb shell uiautomator dump /sdcard/ui.xml > /dev/null 2>&1; adb shell cat /sdcard/ui.xml | tr '>' '\n' | grep -oE "text=\"$1\".*bounds=\"[^\"]*\"" | head -1 | grep -oE '\[[0-9]+,[0-9]+\]\[[0-9]+,[0-9]+\]' | tr '[],' '   ' | awk '{ print int(($1+$3)/2), int(($2+$4)/2) }'; }
	relay
	seed_profile
	start_app
	base=$(state versao); is_version "$base" /false 5 "app instalado"

	if [ $PART = atualizar ]; then
	publish adulterada
	press Atualizar 200; for i in $(seq 20); do adb exec-out screencap -p > "$OUT/b_baixando_$i.png"; [ -n "$(where Atualizar)" ] && break; sleep 1; done
	sleep 2; shot b_recusado; is_version "$base" /false 5 "pacote adulterado"
	adb shell ls -l $DATA/update
	press Depois; rm "$OUT/site/version.json"; adb shell am force-stop $PKG; start_app
	fi

	go_online; press "Criar sala" 60; for i in $(seq 60); do [ -n "$(state sala)" ] && break; sleep 1; done
	room=$(state sala); [ -n "$room" ] || bad "a sala não abriu"; shot c1_sala
	publish boa
	press Atualizar 200; say "tocou em Atualizar"
	is_version 0.99.0 0.99.0/true 180 "depois do botão"
	for i in $(seq 60); do [ "$(state sala)" = "$room" ] && break; sleep 1; done
	[ "$(state sala)" = "$room" ] || bad "não voltou para a sala $room: '$(state sala)'"
	sleep 5; shot c2_atualizado; kept "pacote"
	adb shell ls -l $DATA/update
	adb shell am force-stop $PKG; start_app; is_version 0.99.0 0.99.0/true 60 "fechar e abrir"; shot c3_reaberto; kept "reabrir"

	if [ $PART = atualizar ]; then
	press Jogar; press Solo; press "Continuar história"; sleep 5; news; talk_on; press Pular; sleep 6; shot c4_mapa; press Voltar

	publish quebrada
	press Atualizar 200; sleep 1; adb shell rm -f $DATA/spy.txt; sleep 4
	for i in $(seq 40); do [ -n "$(state versao)" ] && break; sleep 1; done
	if ! adb shell pidof $PKG > /dev/null; then
		say "aviso, defeito conhecido (boot/boot.gd): com um pacote que não abre, o app fechou em vez de reabrir sozinho"; open_app # a pessoa toca no ícone
	fi
	is_version 0.99.0 0.99.0/true 180 "pacote que não abre"; alive "voltar da versão que não abre"; ready; shot d_voltou; kept "volta"
	adb logcat -d | grep -E "godot *: .*(0.99.1|voltando)" | tail -3
	adb shell cat $DATA/update/state.cfg | grep -E "^bad"; adb shell ls -l $DATA/update
	sleep 130; [ -z "$(where Atualizar)" ] || bad "ofereceu de novo a versão que não abre"
	finish
	fi

	publish app
	press Atualizar 200; sleep 40; adb exec-out screencap -p > "$OUT/e1_permissao.png"
	adb shell uiautomator dump /sdcard/ui.xml > /dev/null; adb shell cat /sdcard/ui.xml > "$OUT/e1.xml"
	adb shell input keyevent BACK; sleep 3
	adb shell appops set $PKG REQUEST_INSTALL_PACKAGES allow # o que a pessoa liga na tela do Android
	adb shell pidof $PKG > /dev/null || { open_app; ready; }
	sleep 3; shot e2_recado
	press Atualizar 200; sleep 40; adb exec-out screencap -p > "$OUT/e3_instalar.png"
	adb shell uiautomator dump /sdcard/ui.xml > /dev/null; adb shell cat /sdcard/ui.xml > "$OUT/e3.xml"
	at=$(ui "(Update|UPDATE|Install|INSTALL)"); say "botão do Android: $at"; [ -n "$at" ] && adb shell input tap $at
	for i in $(seq 60); do adb shell dumpsys package $PKG | grep -q "versionName=0.99.5" && break; sleep 2; done
	adb shell dumpsys package $PKG | grep -E "versionName|versionCode" | head -2
	sleep 3; adb exec-out screencap -p > "$OUT/e4_instalado.png"
	adb shell am force-stop $PKG; start_app; is_version 0.99.5 /false 60 "app inteiro"; shot e5_novo_app; kept "app inteiro"
	adb shell ls -l $DATA/update
	;;
esac
alive "fim"
finish
