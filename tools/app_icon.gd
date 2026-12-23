extends SceneTree
## Faz os ícones do app Android a partir do desenho do dono (assets/app_icon/original.png):
## tira a sujeira em volta da moldura dourada e monta as camadas do ícone adaptável.
##   Godot --headless --path . --script res://tools/app_icon.gd
## Cada celular recorta o ícone num formato (círculo, quadrado redondo...). A moldura inteira
## fica dentro do menor deles, e o fundo é o mesmo pano verde, então nunca sobra branco.

const DIR: String = "res://assets/app_icon/"
const FRAME := Rect2(147.0, 147.0, 730.0, 730.0) # borda de fora da moldura no original
const CORNER: float = 150.0
const LAYER: int = 432 # 108 dp; só os 72 dp do meio aparecem
const FRAME_SIZE: int = 220 # a moldura cabe no círculo de 72 dp
const FELT := Color(0.063, 0.235, 0.137)


func _init() -> void:
	var art := Image.load_from_file(ProjectSettings.globalize_path(DIR + "original.png"))
	art.convert(Image.FORMAT_RGBA8)
	print("alfa na moldura: ", art.get_pixel(155, 512), " fora: ", art.get_pixel(60, 60), art.get_pixel(140, 512))
	var clean := Image.create_empty(int(FRAME.size.x), int(FRAME.size.y), false, Image.FORMAT_RGBA8)
	for y: int in clean.get_height():
		for x: int in clean.get_width():
			var c: Color = art.get_pixel(x + int(FRAME.position.x), y + int(FRAME.position.y))
			c.a = _inside(Vector2(x + 0.5, y + 0.5), FRAME.size, CORNER)
			clean.set_pixel(x, y, c)
	var legacy := clean.duplicate() as Image
	legacy.resize(184, 184, Image.INTERPOLATE_LANCZOS)
	var main := Image.create_empty(192, 192, false, Image.FORMAT_RGBA8)
	main.blit_rect(legacy, Rect2i(0, 0, 184, 184), Vector2i(4, 4))
	main.save_png(DIR + "icon_192.png")
	var small := clean.duplicate() as Image
	small.resize(FRAME_SIZE, FRAME_SIZE, Image.INTERPOLATE_LANCZOS)
	var front := Image.create_empty(LAYER, LAYER, false, Image.FORMAT_RGBA8)
	var at: int = (LAYER - FRAME_SIZE) / 2
	front.blit_rect(small, Rect2i(0, 0, FRAME_SIZE, FRAME_SIZE), Vector2i(at, at))
	front.save_png(DIR + "foreground_432.png")
	var back := Image.create_empty(LAYER, LAYER, false, Image.FORMAT_RGBA8)
	for y: int in LAYER:
		for x: int in LAYER:
			var d: float = Vector2(x, y).distance_to(Vector2(LAYER, LAYER) * 0.5) / (LAYER * 0.5)
			back.set_pixel(x, y, FELT.lightened(0.10 * (1.0 - minf(d, 1.0))))
	back.save_png(DIR + "background_432.png")
	_preview(back, front)
	quit()


## Quanto do ponto está dentro do quadrado de cantos redondos (0 a 1, com a borda suave).
func _inside(p: Vector2, size: Vector2, r: float) -> float:
	var q: Vector2 = (p - size * 0.5).abs() - size * 0.5 + Vector2(r, r)
	return clampf(0.5 - (Vector2(maxf(q.x, 0.0), maxf(q.y, 0.0)).length() + minf(maxf(q.x, q.y), 0.0) - r) - 1.5, 0.0, 1.0)


## Como fica no celular: círculo, quadrado redondo e ícone antigo, em fundo claro (só para conferir).
func _preview(back: Image, front: Image) -> void:
	var out: String = OS.get_environment("ICON_PREVIEW")
	if out == "":
		return
	var full := back.duplicate() as Image
	full.blend_rect(front, Rect2i(0, 0, LAYER, LAYER), Vector2i.ZERO)
	var sheet := Image.create_empty(960, 320, false, Image.FORMAT_RGBA8)
	sheet.fill(Color(0.85, 0.87, 0.92))
	var n: int = 288 # 72 dp
	for i: int in 2:
		var cut: Image = full.get_region(Rect2i(72, 72, n, n))
		for y: int in n:
			for x: int in n:
				var c: Color = cut.get_pixel(x, y)
				c.a = _inside(Vector2(x + 0.5, y + 0.5), Vector2(n, n), [n * 0.5, n * 0.28][i])
				cut.set_pixel(x, y, c)
		sheet.blend_rect(cut, Rect2i(0, 0, n, n), Vector2i(16 + 320 * i, 16))
	var old := Image.load_from_file(ProjectSettings.globalize_path(DIR + "icon_192.png"))
	sheet.blend_rect(old, Rect2i(0, 0, 192, 192), Vector2i(704, 64))
	sheet.save_png(out)
