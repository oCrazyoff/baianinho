class_name TiltEffect
extends CardEffect
## A mesa inclina: o que estiver rolando escorrega para um lado. Serve para bagunçar e ajudar numa
## tacada, não para acabar a partida (pedido do dono, 23/12/2026): a primeira bola que cai deixa a
## mesa reta de novo e gasta a carta, e a 8 não faz ninguém perder nessa tacada.


@export var strength: float = 0.4
## Quanto disso puxa a branca: ela entorta, mas não escorrega até uma caçapa (caía em metade das tacadas).
const CUE_PULL: float = 0.3


## 0 a 7: o lado, em oitavos de volta. Fica igual enquanto o efeito durar.
func new_data(state: MatchState, _player: int) -> Dictionary:
	return {"side": state.card_rng.randi_range(0, 7)}


func modify_params(params: ShotParams, _state: MatchState, mod: Dictionary) -> void:
	params.tilt = Vector2.from_angle(TAU * int((mod["data"] as Dictionary).get("side", 0)) / 8.0) * strength
	params.forces.append(func(b: SimBall, dt: float) -> void:
		if params.tilt != Vector2.ZERO:
			ShotParams.push(b, params.tilt * dt * (CUE_PULL if PhysicsStep.is_cue(b.id) else 1.0)))
	params.on_pocket.append(func(_b: SimBall) -> void: params.tilt = Vector2.ZERO)


func saves_eight() -> bool:
	return true


## Caiu bola: a mesa já voltou ao plano, e a carta acaba aqui.
func modify_result(result: Dictionary, _state: MatchState, mod: Dictionary) -> void:
	if not (result["pocketed"] as Array).is_empty() or result.get("eight_saved", false):
		mod["shots"] = 1


func bot_error_scale() -> float:
	return 1.3


func bot_value(_state: MatchState, _player: int) -> float:
	return 0.5
