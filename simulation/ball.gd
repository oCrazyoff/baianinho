class_name SimBall
extends RefCounted
## Estado de uma bola na simulação 2D.

var id: int = 0
var pos: Vector2 = Vector2.ZERO
var vel: Vector2 = Vector2.ZERO
var pocketed: bool = false


func _init(p_id: int = 0, p_pos: Vector2 = Vector2.ZERO) -> void:
	id = p_id
	pos = p_pos


func copy() -> SimBall:
	var b := SimBall.new(id, pos)
	b.vel = vel
	b.pocketed = pocketed
	return b


func is_moving() -> bool:
	return not pocketed and vel != Vector2.ZERO


func to_dict() -> Dictionary:
	return {"id": id, "x": pos.x, "y": pos.y, "p": pocketed}


static func from_dict(d: Dictionary) -> SimBall:
	var b := SimBall.new(int(d["id"]), Vector2(float(d["x"]), float(d["y"])))
	b.pocketed = bool(d["p"])
	return b
