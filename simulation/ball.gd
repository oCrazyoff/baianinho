class_name SimBall
extends RefCounted
## Estado de uma bola na simulação 2D.
##
## Além da velocidade, a bola guarda o giro:
##  - `spin`: velocidade da "superfície" da bola no sentido de rolar (m/s).
##    Rolando sem deslizar, spin == vel. Com spin != vel a bola está deslizando.
##    Ex.: bola com efeito para trás tem spin apontando ao contrário de vel.
##  - `side`: efeito lateral (giro em torno do eixo vertical), em m/s na borda.
##    Positivo = lado direito da bola andando para frente (efeito à direita).

var id: int = 0
var pos: Vector2 = Vector2.ZERO
var vel: Vector2 = Vector2.ZERO
var spin: Vector2 = Vector2.ZERO
var side: float = 0.0
var pocketed: bool = false
## Pulo (tacada com o taco inclinado): altura do fundo da bola acima do pano e velocidade vertical.
var z: float = 0.0
var vz: float = 0.0


func _init(p_id: int = 0, p_pos: Vector2 = Vector2.ZERO) -> void:
	id = p_id
	pos = p_pos


func copy() -> SimBall:
	var b := SimBall.new(id, pos)
	b.vel = vel
	b.spin = spin
	b.side = side
	b.pocketed = pocketed
	b.z = z
	b.vz = vz
	return b


## No ar: não bate em bola parada no pano nem cai na caçapa.
func is_airborne() -> bool:
	return z > 0.0


func is_moving() -> bool:
	return not pocketed and (vel != Vector2.ZERO or spin != Vector2.ZERO or vz != 0.0 or z > 0.0)


func stop() -> void:
	vel = Vector2.ZERO
	spin = Vector2.ZERO
	side = 0.0
	z = 0.0
	vz = 0.0


func to_dict() -> Dictionary:
	return {"id": id, "x": pos.x, "y": pos.y, "p": pocketed}


static func from_dict(d: Dictionary) -> SimBall:
	var b := SimBall.new(int(d["id"]), Vector2(float(d["x"]), float(d["y"])))
	b.pocketed = bool(d["p"])
	return b
