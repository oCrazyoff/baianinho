class_name CueModels
extends RefCounted
## Os tacos do jogo: o comum e um para cada adversário, vendidos na loja depois de vencê-lo.
## Só visual. O taco fica no eixo Y, com a ponta em -Y e o meio na origem; mesa, personagem e
## loja usam este mesmo modelo.
##
## Taco novo: uma entrada em SKINS e, se quiser, enfeites em `_extras`.
## Cada um é uma pilha de trechos, da ponta para o cabo:
##   [comprimento em metros (-1 = o que sobrar), raio na frente, raio atrás, tinta]
## Tinta: [cor, segunda cor, desenho do cue_skin.gdshader, repetições por metro, repetições na
##   volta, aspereza, metal, brilho próprio]; só a primeira é obrigatória.
## "bend": quanto o cabo entorta, em metros. A metade da frente é sempre reta, para a mira
##   continuar honesta.

const SHADER := preload("res://game/shaders/cue_skin.gdshader")
const SEGMENTS: int = 20
const PLAIN: int = 0
const WOOD: int = 1
const SPIRAL: int = 2
const DIAMONDS: int = 3
const RINGS: int = 4
const CARBON: int = 5
const RAINBOW: int = 6
const PEARL: int = 7
const STARS: int = 8
const LEATHER: int = 9
const OLD_WOOD: int = 10
const CHALKY: int = 11

const CHALK_TIP: Array = [Color(0.2, 0.45, 0.9), Color.BLACK, PLAIN, 1.0, 1.0, 0.9]
const IVORY: Array = [Color(0.97, 0.96, 0.92), Color.BLACK, PLAIN, 1.0, 1.0, 0.25]
const MAPLE: Array = [Color(0.93, 0.8, 0.58), Color(0.82, 0.64, 0.4), WOOD, 1.0, 1.0, 0.25]
const BRASS: Array = [Color(0.92, 0.75, 0.38), Color.BLACK, PLAIN, 1.0, 1.0, 0.2, 0.35]
const STEEL: Array = [Color(0.85, 0.87, 0.92), Color.BLACK, PLAIN, 1.0, 1.0, 0.2, 0.35]
const GOLD: Array = [Color(1.0, 0.74, 0.22), Color.BLACK, PLAIN, 1.0, 1.0, 0.18, 0.35]
const RUBBER: Array = [Color(0.05, 0.05, 0.05), Color.BLACK, PLAIN, 1.0, 1.0, 0.9]

const SKINS: Dictionary = {
	# O comum: o seu taco torto da história, com só um leve empeno no cabo
	"": {"bend": 0.013, "parts": [
		[0.012, 0.0062, 0.0062, CHALK_TIP],
		[0.022, 0.0063, 0.0064, IVORY],
		[0.812, 0.0064, 0.0105, MAPLE],
		[0.025, 0.0108, 0.0108, BRASS],
		[0.2, 0.0108, 0.0122, [Color(0.25, 0.1, 0.06), Color(0.12, 0.05, 0.03), WOOD, 1.0, 1.0, 0.2]],
		[0.26, 0.0124, 0.0136, [Color(0.08, 0.07, 0.08), Color(0.16, 0.14, 0.15), LEATHER, 70.0, 1.0, 0.75]],
		[0.012, 0.0137, 0.0137, BRASS],
		[-1.0, 0.0138, 0.0145, [Color(0.25, 0.1, 0.06), Color(0.12, 0.05, 0.03), WOOD, 1.0, 1.0, 0.2]],
		[0.02, 0.0145, 0.0135, RUBBER],
	]},
	# Beto: vermelho do balcão, pano xadrez na empunhadura e a caneta azul presa no cabo
	"cue_beto": {"parts": [
		[0.012, 0.0062, 0.0062, CHALK_TIP],
		[0.022, 0.0063, 0.0064, IVORY],
		[0.8, 0.0064, 0.0105, MAPLE],
		[0.012, 0.0108, 0.0108, BRASS],
		[0.012, 0.011, 0.011, [Color(0.96, 0.92, 0.82)]],
		[0.012, 0.0112, 0.0112, BRASS],
		[0.19, 0.0112, 0.0125, [Color(0.72, 0.08, 0.08), Color(0.5, 0.04, 0.05), WOOD, 1.0, 1.0, 0.2]],
		[0.23, 0.013, 0.0142, [Color(0.95, 0.91, 0.82), Color(0.8, 0.12, 0.12), DIAMONDS, 55.0, 4.0, 0.8]],
		[0.012, 0.0144, 0.0144, BRASS],
		[-1.0, 0.0142, 0.015, [Color(0.72, 0.08, 0.08), Color(0.5, 0.04, 0.05), WOOD, 1.0, 1.0, 0.2]],
		[0.025, 0.0153, 0.0145, RUBBER],
	]},
	# Dona Cleide: rosa e lilás em espiral, madrepérola e um colar de pérolas
	"cue_cleide": {"parts": [
		[0.012, 0.0062, 0.0062, [Color(0.95, 0.4, 0.65), Color.BLACK, PLAIN, 1.0, 1.0, 0.9]],
		[0.022, 0.0063, 0.0064, GOLD],
		[0.8, 0.0064, 0.0105, [Color(0.98, 0.88, 0.8), Color(0.92, 0.74, 0.68), WOOD, 1.0, 1.0, 0.25]],
		[0.02, 0.0108, 0.0112, GOLD],
		[0.2, 0.0112, 0.0125, [Color(1.0, 0.42, 0.68), Color(0.56, 0.28, 0.85), SPIRAL, 14.0, 1.0, 0.25]],
		[0.012, 0.0132, 0.0132, GOLD],
		[0.22, 0.0128, 0.0138, [Color(0.98, 0.93, 0.95), Color(0.93, 0.72, 0.88), PEARL, 1.0, 1.0, 0.15]],
		[0.012, 0.0144, 0.0144, GOLD],
		[-1.0, 0.014, 0.015, [Color(1.0, 0.42, 0.68), Color(0.56, 0.28, 0.85), SPIRAL, 14.0, 1.0, 0.25]],
		[0.02, 0.0153, 0.0135, GOLD],
	]},
	# Juninho: cabo de aviso amarelo e preto, fita isolante e fio de cobre enrolado
	"cue_juninho": {"parts": [
		[0.012, 0.0062, 0.0062, CHALK_TIP],
		[0.022, 0.0063, 0.0064, [Color(0.95, 0.5, 0.25), Color.BLACK, PLAIN, 1.0, 1.0, 0.25, 0.35]],
		[0.46, 0.0064, 0.0088, MAPLE],
		[0.05, 0.0095, 0.0098, [Color(0.08, 0.08, 0.09), Color(0.2, 0.2, 0.22), LEATHER, 45.0, 1.0, 0.5]],
		[0.28, 0.009, 0.0105, MAPLE],
		[0.03, 0.0114, 0.0116, [Color(0.12, 0.55, 0.25), Color(0.08, 0.4, 0.18), LEATHER, 60.0, 1.0, 0.5]],
		[0.15, 0.0106, 0.0116, [Color(0.15, 0.15, 0.17)]],
		[0.03, 0.0128, 0.0128, [Color(0.85, 0.12, 0.1), Color(0.6, 0.06, 0.06), LEATHER, 60.0, 1.0, 0.5]],
		[-1.0, 0.0126, 0.0148, [Color(1.0, 0.78, 0.05), Color(0.06, 0.06, 0.07), SPIRAL, 11.0, 1.0, 0.35]],
		[0.03, 0.0152, 0.0152, [Color(0.08, 0.08, 0.09), Color(0.2, 0.2, 0.22), LEATHER, 45.0, 1.0, 0.5]],
		[0.015, 0.0148, 0.012, [Color(0.95, 0.5, 0.25), Color.BLACK, PLAIN, 1.0, 1.0, 0.25, 0.35]],
	]},
	# Seu Zé: o taco torto de madeira velha, sola gasta, barbante e fita
	"cue_ze": {"bend": 0.02, "parts": [
		[0.007, 0.0058, 0.0062, [Color(0.36, 0.45, 0.58), Color(0.3, 0.22, 0.16), CHALKY, 1.0, 1.0, 0.95]],
		[0.022, 0.0063, 0.0064, [Color(0.82, 0.76, 0.6), Color(0.6, 0.52, 0.38), CHALKY, 1.0, 1.0, 0.6]],
		[0.52, 0.0064, 0.0092, [Color(0.72, 0.52, 0.3), Color(0.42, 0.27, 0.14), OLD_WOOD, 1.0, 1.0, 0.65]],
		[0.045, 0.0099, 0.0102, [Color(0.86, 0.82, 0.7), Color(0.68, 0.62, 0.5), LEATHER, 50.0, 1.0, 0.85]],
		[0.27, 0.0094, 0.0112, [Color(0.72, 0.52, 0.3), Color(0.42, 0.27, 0.14), OLD_WOOD, 1.0, 1.0, 0.65]],
		[0.2, 0.0112, 0.0128, [Color(0.4, 0.24, 0.13), Color(0.2, 0.11, 0.06), OLD_WOOD, 1.0, 1.0, 0.6]],
		[0.2, 0.0142, 0.0152, [Color(0.78, 0.62, 0.4), Color(0.45, 0.32, 0.18), LEATHER, 160.0, 1.0, 0.95]],
		[-1.0, 0.0138, 0.0152, [Color(0.4, 0.24, 0.13), Color(0.2, 0.11, 0.06), OLD_WOOD, 1.0, 1.0, 0.6]],
		[0.02, 0.0152, 0.0142, RUBBER],
	]},
	# Kyle: preto com luzes que mudam de cor
	"cue_kyle": {"parts": [
		[0.012, 0.0062, 0.0062, [Color(0.55, 0.25, 1.0), Color.BLACK, PLAIN, 1.0, 1.0, 0.9]],
		[0.022, 0.0063, 0.0064, [Color(0.1, 0.1, 0.12), Color.BLACK, PLAIN, 1.0, 1.0, 0.3]],
		[0.8, 0.0064, 0.0105, [Color(0.14, 0.14, 0.17), Color(0.24, 0.24, 0.29), CARBON, 130.0, 6.0, 0.3]],
		[0.03, 0.0108, 0.011, [Color.WHITE, Color.WHITE, RAINBOW, 1.0, 1.0, 0.3, 0.0, 1.3]],
		[0.16, 0.011, 0.0122, [Color(0.09, 0.09, 0.11), Color(0.17, 0.17, 0.21), CARBON, 110.0, 8.0, 0.3]],
		[0.012, 0.0128, 0.0128, [Color.WHITE, Color.WHITE, RAINBOW, 1.0, 1.0, 0.3, 0.0, 1.3]],
		[0.22, 0.0128, 0.0138, [Color(0.06, 0.06, 0.07), Color(0.2, 0.2, 0.23), DIAMONDS, 90.0, 6.0, 0.8]],
		[0.012, 0.0143, 0.0143, [Color.WHITE, Color.WHITE, RAINBOW, 1.0, 1.0, 0.3, 0.0, 1.3]],
		[-1.0, 0.0138, 0.0148, [Color(0.09, 0.09, 0.11), Color(0.17, 0.17, 0.21), CARBON, 110.0, 8.0, 0.3]],
		[0.03, 0.015, 0.0145, [Color.WHITE, Color.WHITE, RAINBOW, 1.0, 1.0, 0.3, 0.0, 1.3]],
	]},
	# Brenda: fibra azul-escura com marcas de medida e metal escovado
	"cue_brenda": {"parts": [
		[0.012, 0.0062, 0.0062, CHALK_TIP],
		[0.022, 0.0063, 0.0064, [Color(0.95, 0.96, 1.0), Color.BLACK, PLAIN, 1.0, 1.0, 0.25]],
		[0.8, 0.0064, 0.0105, [Color(0.9, 0.92, 0.96), Color(0.1, 0.3, 0.62), RINGS, 20.0, 1.0, 0.25]],
		[0.03, 0.0108, 0.011, STEEL],
		[0.2, 0.011, 0.0124, [Color(0.07, 0.16, 0.36), Color(0.12, 0.27, 0.55), CARBON, 110.0, 8.0, 0.25]],
		[0.01, 0.013, 0.013, STEEL],
		[0.24, 0.0128, 0.0138, [Color(0.09, 0.1, 0.13), Color(0.3, 0.33, 0.4), RINGS, 60.0, 1.0, 0.85]],
		[0.01, 0.0143, 0.0143, STEEL],
		[-1.0, 0.0138, 0.0148, [Color(0.07, 0.16, 0.36), Color(0.12, 0.27, 0.55), CARBON, 110.0, 8.0, 0.25]],
		[0.03, 0.015, 0.0145, STEEL],
	]},
	# Tony "Chalk": couro com tachas de latão e a frente toda suja de giz azul
	"cue_tony": {"parts": [
		[0.018, 0.0066, 0.0066, [Color(0.25, 0.5, 0.95), Color(0.4, 0.65, 1.0), CHALKY, 1.0, 1.0, 0.95]],
		[0.022, 0.0063, 0.0064, [Color(0.95, 0.93, 0.85), Color(0.35, 0.58, 0.95), CHALKY, 1.0, 1.0, 0.5]],
		[0.14, 0.0064, 0.0072, [Color(0.86, 0.66, 0.42), Color(0.35, 0.58, 0.95), CHALKY, 1.0, 1.0, 0.4]],
		[0.65, 0.0072, 0.0105, [Color(0.86, 0.66, 0.42), Color(0.66, 0.44, 0.24), WOOD, 1.0, 1.0, 0.28]],
		[0.025, 0.0109, 0.0111, BRASS],
		[0.17, 0.0111, 0.0124, [Color(0.45, 0.12, 0.07), Color(0.25, 0.05, 0.03), WOOD, 1.0, 1.0, 0.18]],
		[0.012, 0.0132, 0.0132, BRASS],
		[0.27, 0.0134, 0.0144, [Color(0.1, 0.07, 0.065), Color(0.24, 0.17, 0.15), LEATHER, 32.0, 1.0, 0.55]],
		[0.012, 0.0148, 0.0148, BRASS],
		[-1.0, 0.0141, 0.015, [Color(0.45, 0.12, 0.07), Color(0.25, 0.05, 0.03), WOOD, 1.0, 1.0, 0.18]],
		[0.025, 0.0153, 0.0145, BRASS],
	]},
	# Rex e Mitch: o mesmo taco de campeão com as cores trocadas
	"cue_rex": {"parts": [
		[0.012, 0.0062, 0.0062, CHALK_TIP],
		[0.022, 0.0063, 0.0064, GOLD],
		[0.8, 0.0064, 0.0105, [Color(0.97, 0.96, 0.94), Color(0.88, 0.87, 0.86), WOOD, 1.0, 1.0, 0.2]],
		[0.025, 0.0109, 0.0112, GOLD],
		[0.2, 0.0112, 0.0125, [Color(0.05, 0.12, 0.48), Color(1.0, 0.78, 0.25), STARS, 38.0, 3.0, 0.2]],
		[0.012, 0.0133, 0.0133, GOLD],
		[0.22, 0.0129, 0.0139, [Color(0.95, 0.95, 0.97), Color(0.8, 0.1, 0.16), SPIRAL, 9.0, 1.0, 0.5]],
		[0.012, 0.0145, 0.0145, GOLD],
		[-1.0, 0.014, 0.015, [Color(0.05, 0.12, 0.48), Color(1.0, 0.78, 0.25), STARS, 38.0, 4.0, 0.2]],
		[0.03, 0.0154, 0.0145, GOLD],
	]},
	"cue_mitch": {"parts": [
		[0.012, 0.0062, 0.0062, CHALK_TIP],
		[0.022, 0.0063, 0.0064, STEEL],
		[0.8, 0.0064, 0.0105, [Color(0.1, 0.17, 0.5), Color(0.06, 0.1, 0.36), WOOD, 1.0, 1.0, 0.2]],
		[0.025, 0.0109, 0.0112, STEEL],
		[0.2, 0.0112, 0.0125, [Color(0.95, 0.95, 0.97), Color(0.8, 0.1, 0.16), STARS, 38.0, 3.0, 0.2]],
		[0.012, 0.0133, 0.0133, STEEL],
		[0.22, 0.0129, 0.0139, [Color(0.05, 0.12, 0.48), Color(0.95, 0.95, 0.97), SPIRAL, 9.0, 1.0, 0.5]],
		[0.012, 0.0145, 0.0145, STEEL],
		[-1.0, 0.014, 0.015, [Color(0.95, 0.95, 0.97), Color(0.8, 0.1, 0.16), STARS, 38.0, 4.0, 0.2]],
		[0.03, 0.0154, 0.0145, STEEL],
	]},
	# Kenji: bambu claro com nós e o cabo enrolado em fita vermelha
	"cue_kenji": {"parts": [
		[0.012, 0.0062, 0.0062, CHALK_TIP],
		[0.022, 0.0063, 0.0064, IVORY],
		[0.95, 0.0064, 0.011, [Color(0.86, 0.8, 0.52), Color(0.62, 0.55, 0.3), RINGS, 4.0, 1.0, 0.4]],
		[0.012, 0.0112, 0.0112, [Color(0.1, 0.1, 0.12), Color.BLACK, PLAIN, 1.0, 1.0, 0.4]],
		[-1.0, 0.0125, 0.0145, [Color(0.82, 0.12, 0.15), Color(0.55, 0.06, 0.08), DIAMONDS, 60.0, 6.0, 0.7]],
		[0.025, 0.015, 0.0145, [Color(0.1, 0.1, 0.12), Color.BLACK, PLAIN, 1.0, 1.0, 0.4]],
	]},
	# Aoi: laca preta com um brilho roxo em espiral, como pena de corvo
	"cue_aoi": {"parts": [
		[0.012, 0.0062, 0.0062, CHALK_TIP],
		[0.022, 0.0063, 0.0064, STEEL],
		[0.8, 0.0064, 0.0105, [Color(0.07, 0.06, 0.1), Color(0.3, 0.22, 0.55), SPIRAL, 6.0, 1.0, 0.15]],
		[0.02, 0.0108, 0.011, STEEL],
		[-1.0, 0.011, 0.0148, [Color(0.05, 0.05, 0.07), Color(0.22, 0.17, 0.4), CARBON, 110.0, 8.0, 0.2]],
		[0.03, 0.015, 0.0145, STEEL],
	]},
	# Ryuji: roxo com ondas brancas e o cabo preto emborrachado
	"cue_ryuji": {"parts": [
		[0.012, 0.0062, 0.0062, CHALK_TIP],
		[0.022, 0.0063, 0.0064, IVORY],
		[0.8, 0.0064, 0.0105, [Color(0.45, 0.25, 0.8), Color(0.95, 0.95, 0.97), RINGS, 14.0, 1.0, 0.3]],
		[0.02, 0.0108, 0.011, GOLD],
		[0.2, 0.011, 0.0125, [Color(0.35, 0.18, 0.65), Color(0.95, 0.95, 0.97), SPIRAL, 10.0, 1.0, 0.3]],
		[-1.0, 0.0128, 0.0148, [Color(0.08, 0.08, 0.1), Color(0.2, 0.2, 0.24), LEATHER, 32.0, 1.0, 0.85]],
		[0.03, 0.015, 0.0145, GOLD],
	]},
	# Mestre Kurosawa: a espada longa no lugar do taco. Lâmina de aço, guarda redonda,
	# cabo trançado preto e branco. A ponta ainda bate na branca como a de um taco.
	"cue_kurosawa": {"parts": [
		[0.03, 0.0035, 0.0085, [Color(0.92, 0.94, 0.98), Color.BLACK, PLAIN, 1.0, 1.0, 0.12, 0.9]],
		[-1.0, 0.0085, 0.0095, [Color(0.86, 0.88, 0.93), Color(0.98, 0.98, 1.0), RINGS, 3.0, 1.0, 0.12, 0.9]],
		[0.025, 0.0105, 0.0105, GOLD],
		[0.008, 0.0105, 0.0105, [Color(0.1, 0.08, 0.08), Color.BLACK, PLAIN, 1.0, 1.0, 0.3, 0.5]],
		[0.3, 0.0125, 0.0135, [Color(0.06, 0.06, 0.07), Color(0.95, 0.94, 0.9), DIAMONDS, 45.0, 6.0, 0.8]],
		[0.025, 0.0138, 0.0128, GOLD],
	]},
}

static var _paints: Dictionary = {} # tinta -> material, dividido entre todos os tacos


static func build(id: String, length: float) -> Node3D:
	var root := Node3D.new()
	var skin: Dictionary = SKINS.get(id, SKINS[""])
	var bend: float = float(skin.get("bend", 0.0))
	var used: float = 0.0
	for p: Array in skin["parts"]:
		used += maxf(float(p[0]), 0.0)
	var at: float = 0.0
	for p: Array in skin["parts"]:
		var h: float = float(p[0]) if p[0] > 0.0 else length - used
		_show(root, _tube(at, h, p[1], p[2], length, bend), paint(p[3]))
		at += h
	_extras(root, id, length)
	return root


## Friso de luz que muda de cor (também na mesa do Kyle).
static func rainbow() -> ShaderMaterial:
	return paint([Color.WHITE, Color.WHITE, RAINBOW, 1.0, 1.0, 0.3, 0.0, 1.3])


static func paint(p: Array) -> ShaderMaterial:
	if not _paints.has(p):
		var m := ShaderMaterial.new()
		m.shader = SHADER
		var keys: Array[String] = ["color_a", "color_b", "pattern", "repeat_y", "repeat_x", "rough", "metal", "glow"]
		for i: int in p.size():
			m.set_shader_parameter(keys[i], p[i])
		_paints[p] = m
	return _paints[p]


## O que não é cilindro: caneta, pérolas, fio de cobre e tachas.
static func _extras(root: Node3D, id: String, length: float) -> void:
	var top: float = length * 0.5 # fim do cabo
	match id:
		"cue_beto":
			var y: float = top - 0.4
			_show(root, _rod(0.0042, 0.0042, 0.1), paint([Color(0.95, 0.95, 0.92), Color.BLACK, PLAIN, 1.0, 1.0, 0.3]), Vector3(0, y, 0.0172))
			_show(root, _rod(0.0046, 0.0046, 0.042), paint([Color(0.12, 0.28, 0.85), Color.BLACK, PLAIN, 1.0, 1.0, 0.3]), Vector3(0, y + 0.058, 0.0172))
			_show(root, _rod(0.004, 0.001, 0.014), paint(BRASS), Vector3(0, y - 0.057, 0.0172))
			for dy: float in [-0.03, 0.03]: # elásticos que seguram a caneta
				_show(root, _ring(0.0128, 0.0025), paint(RUBBER), Vector3(0, y + dy, 0.0042), Vector3(1.0, 1.0, 1.38))
		"cue_cleide":
			var pearl: ShaderMaterial = paint([Color(1.0, 0.97, 0.95), Color(0.95, 0.85, 0.92), PEARL, 1.0, 1.0, 0.12])
			for y: float in [top - 0.4, top - 0.17]:
				for i: int in 12:
					var a: float = TAU * i / 12.0
					_show(root, _bead(0.0037), pearl, Vector3(cos(a) * 0.0143, y, sin(a) * 0.0143))
		"cue_juninho":
			_show(root, _coil(0.0128, 0.0014, 0.14, 13), paint([Color(0.95, 0.5, 0.25), Color.BLACK, PLAIN, 1.0, 1.0, 0.25, 0.35]), Vector3(0, -top + 0.929, 0))
		"cue_kurosawa":
			# Guarda (tsuba) entre a lâmina e o cabo
			var y: float = top - 0.3 - 0.025 - 0.004
			_show(root, _rod(0.034, 0.034, 0.008), paint([Color(0.12, 0.1, 0.1), Color.BLACK, PLAIN, 1.0, 1.0, 0.35, 0.6]), Vector3(0, y, 0))
			_show(root, _ring(0.03, 0.003), paint(GOLD), Vector3(0, y, 0))
		"cue_tony":
			for row: int in 5:
				for i: int in 6:
					var a: float = TAU * (i + 0.5 * (row % 2)) / 6.0
					_show(root, _bead(0.0024), paint(BRASS), Vector3(cos(a) * 0.0139, top - 0.41 + row * 0.055, sin(a) * 0.0139))



static func _show(root: Node3D, mesh: Mesh, mat: Material, at: Vector3 = Vector3.ZERO, size: Vector3 = Vector3.ONE) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = at
	mi.scale = size
	root.add_child(mi)


## Desvio do meio do taco a `y` metros da ponta: zero na metade da frente, uma barriga no cabo.
static func _curve(y: float, length: float, bend: float) -> float:
	var t: float = clampf((y / length - 0.5) * 2.0, 0.0, 1.0)
	return bend * (1.0 - cos(t * TAU)) * 0.5


## Trecho do taco: tubo de `y` a `y + h` (contando da ponta), com tampas. UV.y vai em metros.
static func _tube(y: float, h: float, r0: float, r1: float, length: float, bend: float) -> ArrayMesh:
	var rows: int = 1 if bend == 0.0 else maxi(1, ceili(h / 0.03))
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	var slope: float = (r0 - r1) / h
	for row: int in rows + 1:
		var f: float = float(row) / rows
		var r: float = lerpf(r0, r1, f)
		var center := Vector3(_curve(y + h * f, length, bend), y + h * f - length * 0.5, 0.0)
		for i: int in SEGMENTS + 1:
			var a: float = TAU * i / SEGMENTS
			var out := Vector3(cos(a), 0.0, sin(a))
			v.append(center + out * r)
			n.append((out + Vector3.UP * slope).normalized())
			uv.append(Vector2(float(i) / SEGMENTS, y + h * f))
	for row: int in rows:
		for i: int in SEGMENTS:
			var a: int = row * (SEGMENTS + 1) + i
			var b: int = a + SEGMENTS + 1
			idx.append_array([a, a + 1, b, a + 1, b + 1, b])
	for end: int in 2: # tampas: aparecem onde um trecho é mais grosso que o vizinho
		var first: int = v.size()
		var ring: int = end * rows * (SEGMENTS + 1)
		var up := Vector3.UP if end == 1 else Vector3.DOWN
		v.append(Vector3(_curve(y + h * end, length, bend), y + h * end - length * 0.5, 0.0))
		n.append(up)
		uv.append(Vector2(0.0, y + h * end))
		for i: int in SEGMENTS + 1:
			v.append(v[ring + i])
			n.append(up)
			uv.append(uv[ring + i])
		for i: int in SEGMENTS:
			var pair: Array = [first + 1 + i, first + 2 + i]
			if end == 0:
				pair.reverse()
			idx.append_array([first, pair[0], pair[1]])
	return _mesh(v, n, uv, idx)


## Fio enrolado em volta do taco.
static func _coil(radius: float, wire: float, h: float, turns: int) -> ArrayMesh:
	const SIDES: int = 5
	const STEPS: int = 14
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	var count: int = turns * STEPS
	for s: int in count + 1:
		var a: float = TAU * s / STEPS
		var out := Vector3(cos(a), 0.0, sin(a))
		var center: Vector3 = out * radius + Vector3(0, h * (float(s) / count - 0.5), 0)
		for i: int in SIDES:
			var b: float = TAU * i / SIDES
			var normal: Vector3 = out * cos(b) + Vector3.UP * sin(b)
			v.append(center + normal * wire)
			n.append(normal)
			uv.append(Vector2(0, 0))
	for s: int in count:
		for i: int in SIDES:
			var a: int = s * SIDES + i
			var b: int = s * SIDES + (i + 1) % SIDES
			idx.append_array([a, a + SIDES, b, b, a + SIDES, b + SIDES])
	return _mesh(v, n, uv, idx)


static func _mesh(v: PackedVector3Array, n: PackedVector3Array, uv: PackedVector2Array, idx: PackedInt32Array) -> ArrayMesh:
	var a: Array = []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m


static func _rod(top: float, bottom: float, h: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = top
	c.bottom_radius = bottom
	c.height = h
	c.radial_segments = 10
	c.rings = 1
	return c


static func _bead(r: float) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = 8
	s.rings = 5
	return s


static func _ring(radius: float, wire: float) -> TorusMesh:
	var t := TorusMesh.new()
	t.inner_radius = radius
	t.outer_radius = radius + wire
	t.rings = 16
	t.ring_segments = 6
	return t
