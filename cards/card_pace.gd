class_name CardPace
extends RefCounted
## Ritmo das cartas: quantas cartas e quanto giz entram na partida. Mora em
## `MatchState.pace` e só quem roda a partida (CardSystem) lê. Para deixar o jogo mais
## caótico, é aqui que se mexe, não nas regras.
##
##  - start_hand / start_chalk: mão e giz antes da primeira vez.
##  - chalk_per_turn: giz no começo de cada vez.
##  - cards_per_turn: cartas compradas no começo de cada vez, mesmo sem encaçapar nada.

## O ritmo de hoje: carta nova só para quem encaçapa.
const CLASSIC: Dictionary = {"start_hand": 3, "start_chalk": 1, "chalk_per_turn": 1, "cards_per_turn": 0}
## Rascunho do modo caótico (ainda não usado no jogo): carta em toda vez.
const CHAOS: Dictionary = {"start_hand": 4, "start_chalk": 1, "chalk_per_turn": 2, "cards_per_turn": 1}
