class_name MapCatalog
extends RefCounted
## Lugares onde se joga. Cada mapa libera por nível ou comprando com moedas, e a
## jornada passa pelos três primeiros mesmo sem liberar.

const MAPS: Array[Dictionary] = [
	{"id": "neon", "name": "Salão Neon", "level": 1, "price": 0,
		"felt": Color(0.05, 0.42, 0.28), "bg": Color(0.08, 0.05, 0.12),
		"ambient": Color(0.7, 0.55, 0.9), "ambient_energy": 0.45,
		"fog": Color(0.32, 0.18, 0.42), "fog_density": 0.035,
		"sun": Color(0.9, 0.85, 1.0), "sun_energy": 0.3, "sun_rotation": Vector3(-65, 30, 0)},
	{"id": "beach", "name": "Praia", "level": 3, "price": 300,
		"felt": Color(0.03, 0.4, 0.52), "bg": Color(0.95, 0.6, 0.45),
		"ambient": Color(0.95, 0.72, 0.72), "ambient_energy": 0.6,
		"fog": Color(1.0, 0.62, 0.5), "fog_density": 0.006,
		"sun": Color(1.0, 0.72, 0.48), "sun_energy": 1.0, "sun_rotation": Vector3(-24, 205, 0)},
	{"id": "cabin", "name": "Chalé", "level": 5, "price": 600,
		"felt": Color(0.27, 0.045, 0.075), "bg": Color(0.07, 0.04, 0.03),
		"ambient": Color(1.0, 0.72, 0.5), "ambient_energy": 0.36,
		"fog": Color(0.35, 0.18, 0.08), "fog_density": 0.03,
		"sun": Color(0.7, 0.8, 1.0), "sun_energy": 0.15, "sun_rotation": Vector3(-60, 30, 0)},
	{"id": "future", "name": "Salão Futurista", "level": 7, "price": 1000,
		"felt": Color(0.05, 0.1, 0.42), "bg": Color(0.01, 0.03, 0.09),
		"ambient": Color(0.45, 0.65, 1.0), "ambient_energy": 0.45,
		"fog": Color(0.05, 0.16, 0.4), "fog_density": 0.03,
		"sun": Color(0.7, 0.85, 1.0), "sun_energy": 0.3, "sun_rotation": Vector3(-65, 30, 0)},
]

## Lugares que só existem na história: não aparecem na Sala de Jogo nem à venda.
const STORY_MAPS: Array[Dictionary] = [
	{"id": "boteco", "name": "Boteco do Seu Zé",
		"felt": Color(0.1, 0.36, 0.16), "bg": Color(0.12, 0.08, 0.05),
		"ambient": Color(1.0, 0.86, 0.66), "ambient_energy": 0.5,
		"fog": Color(0.55, 0.38, 0.2), "fog_density": 0.012,
		"sun": Color(1.0, 0.82, 0.6), "sun_energy": 0.35, "sun_rotation": Vector3(-60, 30, 0)},
	{"id": "arena", "name": "Arena da Liga EUA",
		"felt": Color(0.03, 0.2, 0.46), "bg": Color(0.03, 0.05, 0.1),
		"ambient": Color(0.74, 0.8, 1.0), "ambient_energy": 0.5,
		"fog": Color(0.14, 0.2, 0.36), "fog_density": 0.012,
		"sun": Color(1.0, 0.95, 0.88), "sun_energy": 0.4, "sun_rotation": Vector3(-60, 30, 0)},
	{"id": "temple", "name": "Pátio do Templo",
		"felt": Color(0.08, 0.09, 0.11), "bg": Color(0.03, 0.035, 0.09),
		"ambient": Color(0.68, 0.72, 1.0), "ambient_energy": 0.62,
		"fog": Color(0.16, 0.13, 0.32), "fog_density": 0.014,
		"sun": Color(0.7, 0.78, 1.0), "sun_energy": 0.35, "sun_rotation": Vector3(-60, 30, 0)},
]


static func get_map(id: String) -> Dictionary:
	for m: Dictionary in MAPS + STORY_MAPS:
		if m["id"] == id:
			return m
	return MAPS[0]


static func create_room(id: String) -> RoomView:
	match id:
		"beach":
			return BeachRoom.new()
		"cabin":
			return CabinRoom.new()
		"future":
			return FutureRoom.new()
		"boteco":
			return BotecoRoom.new()
		"arena":
			return ArenaRoom.new()
		"temple":
			return TempleRoom.new()
	return RoomView.new()
