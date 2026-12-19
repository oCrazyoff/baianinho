class_name CharacterPresets
extends RefCounted
## Personagens iniciais (inspirados na arte de referência em docs/concept).

const PRESETS: Array[Dictionary] = [
	{
		"name": "Cacheado",
		"skin": Color(0.96, 0.78, 0.64), "hair": Color(0.07, 0.05, 0.05), "hair_style": "curly",
		"top": Color(0.09, 0.09, 0.11), "accent": Color(1.0, 0.6, 0.15), "pants": Color(0.09, 0.09, 0.11),
		"shoes": Color(0.95, 0.95, 0.95), "accessory": "none", "logo": true,
	},
	{
		"name": "Rubi",
		"skin": Color(0.98, 0.82, 0.72), "hair": Color(0.92, 0.25, 0.42), "hair_style": "long",
		"top": Color(0.1, 0.1, 0.12), "accent": Color(0.92, 0.25, 0.42), "pants": Color(0.1, 0.1, 0.12),
		"shoes": Color(0.95, 0.95, 0.95), "accessory": "none", "logo": false, "brow_angle": 0.4,
	},
	{
		"name": "DJ",
		"skin": Color(0.9, 0.72, 0.58), "hair": Color(0.1, 0.07, 0.06), "hair_style": "short",
		"top": Color(0.94, 0.94, 0.94), "accent": Color(0.85, 0.15, 0.15), "pants": Color(0.12, 0.12, 0.14),
		"shoes": Color(0.15, 0.15, 0.17), "accessory": "cap_headphones", "logo": true,
	},
	{
		"name": "Sombra",
		"skin": Color(0.45, 0.29, 0.2), "hair": Color(0.05, 0.04, 0.04), "hair_style": "short",
		"top": Color(0.65, 0.1, 0.12), "accent": Color(0.08, 0.08, 0.1), "pants": Color(0.08, 0.08, 0.1),
		"shoes": Color(0.9, 0.9, 0.9), "accessory": "sunglasses", "logo": false,
	},
]

const TOP_COLORS: Array[Color] = [
	Color(0.09, 0.09, 0.11), Color(0.94, 0.94, 0.94), Color(0.65, 0.1, 0.12),
	Color(0.15, 0.3, 0.75), Color(0.45, 0.2, 0.7), Color(0.1, 0.5, 0.3),
]


static func get_look(index: int, top_color: int = -1) -> Dictionary:
	var look: Dictionary = PRESETS[clampi(index, 0, PRESETS.size() - 1)].duplicate()
	if top_color >= 0 and top_color < TOP_COLORS.size():
		look["top"] = TOP_COLORS[top_color]
	return look
