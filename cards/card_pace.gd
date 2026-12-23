class_name CardPace
extends RefCounted
## Ritmo das cartas: quantas cartas e quanto giz entram, e se a partida tem barra de poder
## e bolas especiais. Mora em `MatchState.pace` e só quem roda a partida (CardSystem) lê.
##
##  - start_hand / start_chalk: mão e giz antes da primeira vez.
##  - chalk_per_turn: giz no começo de cada vez.
##  - cards_per_turn: cartas compradas no começo de cada vez, mesmo sem encaçapar nada.
##  - legendary: chance de cada carta comprada ser uma lendária.
##  - eight_returns: a 8 que cai antes da hora volta para a mesa e é só falta.
##  - power: liga a barra de poder. specials: liga as bolas especiais.

## "Cartas: normal" — carta nova só para quem encaçapa.
const CLASSIC: Dictionary = {"start_hand": 3, "start_chalk": 1, "chalk_per_turn": 1, "cards_per_turn": 0,
	"legendary": 0.02, "power": false, "specials": false}
## "Caótico", o padrão: carta em toda vez, poder e bolas especiais.
const CHAOS: Dictionary = {"start_hand": 4, "start_chalk": 1, "chalk_per_turn": 2, "cards_per_turn": 1,
	"legendary": 0.03, "eight_returns": true, "power": true, "specials": true}


static func of(chaos: bool) -> Dictionary:
	return CHAOS if chaos else CLASSIC


## O que dá para escolher na sala, na ordem dos botões.
const CHOICES: Array[String] = ["Sem", "Normal", "Caótico"]
const ABOUT: Array[String] = ["Só sinuca", "Cartas no ritmo calmo", "Carta em toda vez, barra de poder e bolas especiais"]


static func choice(cards_on: bool, chaos: bool) -> int:
	return 0 if not cards_on else 2 if chaos else 1
