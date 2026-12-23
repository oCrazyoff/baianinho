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

## Toda partida com cartas é assim (pedido do dono, 23/12/2026: não existe ritmo calmo).
const CHAOS: Dictionary = {"start_hand": 4, "start_chalk": 1, "chalk_per_turn": 2, "cards_per_turn": 1,
	"legendary": 0.03, "eight_returns": true, "power": true, "specials": true}

## Os modos da sala, na ordem dos botões: sem cartas (0) ou com cartas (1).
const CHOICES: Array[String] = ["Normal", "Caótico"]
const ABOUT: Array[String] = ["Só sinuca, sem cartas", "Cartas, barra de poder e bolas especiais"]
