class_name CardPace
extends RefCounted
## Ritmo das cartas: quantas cartas e quanto giz entram, e se a partida tem barra de poder
## e bolas especiais. Mora em `MatchState.pace` e só quem roda a partida (CardSystem) lê.
##
##  - start_hand / start_chalk: mão e giz antes da primeira vez.
##  - chalk_per_turn: giz no começo de cada vez.
##  - chalk_per_hit: giz por tacada que encaçapa bola sua, sem falta. Quem emenda uma tacada na outra não
##    ganha giz de vez nova, e sem isso ficava com a mão cheia e sem poder jogar.
##  - cards_per_turn: cartas compradas no começo de cada vez, mesmo sem encaçapar nada. A primeira vez
##    de cada um não conta: ele joga com a mão com que começou, e sobra lugar para ganhar carta.
##  - legendary: chance de cada carta comprada ser uma lendária.
##  - power: liga a barra de poder. specials: liga as bolas especiais.

## Toda partida com cartas é assim (pedido do dono, 23/12/2026: não existe ritmo calmo).
const CHAOS: Dictionary = {"start_hand": 3, "start_chalk": 1, "chalk_per_turn": 2, "cards_per_turn": 1, "chalk_per_hit": 1,
	"legendary": 0.03, "power": true, "specials": true}

## A história (pedido do dono, 23/12/2026): você traz a mão da partida anterior e ela só cresce
## encaçapando, para dar para guardar uma carta forte para um adversário difícil. Nunca começa com
## menos de `Story.START_HAND`. As cartas que saem dependem do ato (`Story.deck` e `Story.pace`).
const STORY: Dictionary = {"start_hand": 0, "start_chalk": 1, "chalk_per_turn": 2, "cards_per_turn": 0, "chalk_per_hit": 1,
	"legendary": 0.03, "power": true, "specials": true}

## Os modos da sala, na ordem dos botões: sem cartas (0) ou com cartas (1).
const CHOICES: Array[String] = ["Normal", "Caótico"]
const ABOUT: Array[String] = ["Só sinuca, sem cartas", "Cartas, barra de poder e bolas especiais"]
