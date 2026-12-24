class_name CardEffect
extends Resource
## Base dos efeitos de carta. Cada tipo de efeito é um script em cards/effects/
## que sobrescreve só os ganchos de que precisa. Código puro: nada de nós de cena.
##
## Um "modificador" (mod) é o efeito ativo na partida, um Dictionary simples:
##   {"card": id, "player": quem é afetado (-1 = todos), "shots": tacadas que
##    faltam (-1 = a partida toda), "data": dados do efeito,
##    "by": quem usou, só para contar na tela (falta quando veio da própria mesa)}

enum Target { SELF, ENEMY, EVERYONE, INSTANT }

## Quem a carta afeta. INSTANT acontece na hora e não deixa modificador.
@export var target: Target = Target.SELF
## Quantas tacadas o efeito dura.
@export var shots: int = 1
## Em vez de tacadas, quantas vezes inteiras de quem está com o efeito: ele acaba quando a pessoa perde a vez
## (0 = conta em tacadas). Com isto, `shots` é -1.
@export var turns: int = 0


## Dá para jogar esta carta agora? `_victim`: o inimigo escolhido (-1 se a carta não pede).
func can_play(_state: MatchState, _player: int, _victim: int = -1) -> bool:
	return true


## O motivo, quando `can_play` diz que não: aparece para quem tentou.
func why_not(_state: MatchState, _player: int, _victim: int = -1) -> String:
	return "Não teria efeito agora"


## É jogada na vez do inimigo, e não na sua? Só as que atrapalham a tacada dele: tirar algo
## dele para você (TakeEffect) é jogada da sua vez.
func can_react() -> bool:
	return target == Target.ENEMY


## Cai em um inimigo só? No 2 contra 2, quem joga escolhe em qual.
func needs_enemy() -> bool:
	return target == Target.ENEMY


## Pega num inimigo, mesmo sem ser carta de atrapalhar? (os poderes contra alguém)
func hits_enemy() -> bool:
	return needs_enemy()


## O inimigo é sorteado, em vez de escolhido por quem joga?
func random_enemy() -> bool:
	return false


## Quem joga precisa escolher uma caçapa?
func needs_pocket() -> bool:
	return false


## Quem joga precisa escolher um dos 4 lados da mesa? Vai no lugar da caçapa: 0 direita, 1 baixo, 2 esquerda, 3 cima
## (na mesa vista de cima; `SimTable.side_dir`).
func needs_side() -> bool:
	return false


## O lado que o bot escolhe (ou o de quem não escolheu).
func pick_side(_state: MatchState, _player: int) -> int:
	return 0


## Quantas bolas quem joga precisa escolher na mesa.
func needs_balls() -> int:
	return 0


## Quem joga pode escolher esta bola? (Fora a branca e a 8, que nunca valem.)
func ball_ok(_state: MatchState, _player: int, _id: int) -> bool:
	return true


## Estas duas combinam? (cartas que pedem 2 bolas)
func pair_ok(_state: MatchState, _player: int, _a: int, _b: int) -> bool:
	return true


## A escolha do bot (ou de quem não escolheu).
func pick_balls(_state: MatchState, _player: int) -> Array[int]:
	return []


## Mexe nas bolas na hora de jogar? Então não vale com elas rolando.
func changes_table() -> bool:
	return false


## Fica esperando uma carta do inimigo: "" = não, "blocked" = anula, "reflected" = devolve.
func guards() -> String:
	return ""


## Dados do modificador, sorteados quando a carta é jogada. Só números inteiros (vão pela rede).
func new_data(_state: MatchState, _player: int) -> Dictionary:
	return {}


## Efeito na hora de jogar.
func on_play(_state: MatchState, _player: int, _victim: int = -1) -> void:
	pass


## Na hora de jogar, com as bolas escolhidas (cartas INSTANT).
func on_balls(_state: MatchState, _balls: Array[int]) -> void:
	pass


## Começou a vez de um jogador afetado (a mesa já está parada).
func on_turn_start(_state: MatchState, _mod: Dictionary) -> void:
	pass


## Começou uma vez nova de quem está com o efeito (continuar jogando não conta).
func on_new_turn(_mod: Dictionary) -> void:
	pass


## A vez de quem está com o efeito acabou: ele vai embora?
func is_spent(mod: Dictionary) -> bool:
	return turns > 0 and int((mod["data"] as Dictionary).get("turns", 1)) <= 0


## Muda a intenção da tacada: {"angle", "power", "spin"}.
func modify_shot(_shot: Dictionary, _state: MatchState, _mod: Dictionary) -> void:
	pass


## Muda a física da tacada.
func modify_params(_params: ShotParams, _state: MatchState, _mod: Dictionary) -> void:
	pass


## Muda a física também na tacada dos outros, e não só na de quem está com o efeito?
func always_on() -> bool:
	return false


## Muda o resultado das regras (falta, continuar jogando), antes de passar a vez.
func modify_result(_result: Dictionary, _state: MatchState, _mod: Dictionary) -> void:
	pass


## Nada do que esta pessoa encaçapa conta, nem a 8 que ganharia a partida? (Maldição)
func voids_pockets() -> bool:
	return false


## Nesta tacada, a 8 que cairia fazendo alguém perder volta para a mesa?
func saves_eight() -> bool:
	return false


## O que muda na mira de quem é afetado. Chaves conhecidas:
## "guide" (1 = tracejado curto, 2 = até logo depois da batida, 3 = a tacada inteira), "one_eye", "shaky", "inverted".
func aim_flags() -> Dictionary:
	return {}


## Quanto o erro de mira do bot muda sob este efeito.
func bot_error_scale() -> float:
	return 1.0


## Vontade do bot de jogar esta carta agora (0 = não vale a pena).
func bot_value(_state: MatchState, _player: int) -> float:
	return 1.0
