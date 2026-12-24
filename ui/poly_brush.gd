class_name PolyBrush
extends RefCounted
## Junta polígonos, linhas e discos numa malha só, desenhada com uma chamada. Cada `draw_polygon` ou
## `draw_circle` da Godot vira uma chamada separada à placa de vídeo, refeita em todo quadro, mesmo com nada
## mudando: uma carta tinha umas 50, e a tela do deck passava de 1000, o que derrubava os fps no navegador.
## A borda macia das linhas e dos discos imita a da Godot.

const FEATHER: float = 1.25 ## largura da borda macia, em pixels
const INSET: float = 0.5 ## e quanto dela cabe por dentro da largura pedida
const DISC_CUTS: int = 12

var points := PackedVector2Array()
var colors := PackedColorArray()
var uvs := PackedVector2Array() ## só com `color_loop`
var indices := PackedInt32Array()


func is_empty() -> bool:
	return indices.is_empty()


## Polígono com uma cor por ponta. `order` são os triângulos; sem ele, um leque a partir da primeira ponta (só
## serve para polígono sem reentrância).
func poly(shape: PackedVector2Array, tints: PackedColorArray, order := PackedInt32Array()) -> void:
	var first: int = points.size()
	points.append_array(shape)
	colors.append_array(tints)
	if order.is_empty():
		for i: int in range(1, shape.size() - 1):
			indices.append(first)
			indices.append(first + i)
			indices.append(first + i + 1)
	else:
		for i: int in order:
			indices.append(first + i)


func flat(shape: PackedVector2Array, tint: Color, order := PackedInt32Array()) -> void:
	var tints := PackedColorArray()
	tints.resize(shape.size())
	tints.fill(tint)
	poly(shape, tints, order)


func disc(at: Vector2, r: float, tint: Color, cuts: int = DISC_CUTS) -> void:
	var first: int = points.size()
	var clear := Color(tint, 0.0)
	points.append(at)
	colors.append(tint)
	for k: int in cuts:
		var dir := Vector2.from_angle(TAU * k / cuts)
		points.append(at + dir * r)
		points.append(at + dir * (r + FEATHER))
		colors.append(tint)
		colors.append(clear)
		var a: int = first + 1 + k * 2
		var b: int = first + 1 + (k + 1) % cuts * 2
		indices.append_array(PackedInt32Array([first, a, b, a, a + 1, b + 1, a, b + 1, b]))


## Linha fechada (sem repetir o primeiro ponto), com uma cor por ponto. `round_joins` arredonda as pontas.
func loop(line: PackedVector2Array, tints: PackedColorArray, thick: float, round_joins: bool = true) -> void:
	var n: int = line.size()
	var half: float = maxf(thick * 0.5 - INSET, 0.1)
	var first: int = points.size()
	for i: int in n:
		var before: Vector2 = (line[i] - line[(i + n - 1) % n]).normalized().orthogonal()
		var after: Vector2 = (line[(i + 1) % n] - line[i]).normalized().orthogonal()
		var side: Vector2 = (before + after).normalized()
		side /= maxf(side.dot(after), 0.75 if round_joins else 0.5) # a quina mais fechada quem completa é o disco
		var tint: Color = tints[i]
		var clear := Color(tint, 0.0)
		for reach: float in [half + FEATHER, half, -half, -half - FEATHER]:
			points.append(line[i] + side * reach)
		colors.append(clear)
		colors.append(tint)
		colors.append(tint)
		colors.append(clear)
		var a: int = first + i * 4
		var b: int = first + (i + 1) % n * 4
		for k: int in 3:
			indices.append_array(PackedInt32Array([a + k, b + k, b + k + 1, a + k, b + k + 1, a + k + 1]))
	if round_joins:
		for i: int in n:
			disc(line[i], half, tints[i])


func flat_loop(line: PackedVector2Array, tint: Color, thick: float) -> void:
	var tints := PackedColorArray()
	tints.resize(line.size())
	tints.fill(tint)
	loop(line, tints, thick)


## Um `loop` branco que pega a cor de uma textura: ela dá uma volta no contorno. Andar com a cor é só passar
## `shift` no `paint`, que a Godot faz de uma vez, sem conta ponto a ponto aqui.
func color_loop(line: PackedVector2Array, thick: float, round_joins: bool = true) -> void:
	var n: int = line.size()
	var white := PackedColorArray()
	white.resize(n)
	white.fill(Color.WHITE)
	loop(line, white, thick, round_joins)
	for i: int in n:
		for k: int in 4:
			uvs.append(Vector2(float(i) / n, 0.5))
	if round_joins:
		for i: int in n:
			for k: int in 1 + DISC_CUTS * 2:
				uvs.append(Vector2(float(i) / n, 0.5))
	# O último pedaço ganha pontas próprias, com a textura no fim da volta
	var end: int = points.size()
	for k: int in 4:
		points.append(points[k])
		colors.append(colors[k])
		uvs.append(Vector2(1.0, 0.5))
	var last: int = (n - 1) * 18
	for k: int in 18:
		if indices[last + k] < 4:
			indices[last + k] += end


## Chame dentro do `_draw` de `ci`. `look` e `shift` são do `color_loop`, e pedem `texture_repeat` ligado em `ci`.
func paint(ci: CanvasItem, look: Texture2D = null, shift: float = 0.0) -> void:
	if indices.is_empty():
		return
	if look == null:
		RenderingServer.canvas_item_add_triangle_array(ci.get_canvas_item(), indices, points, colors)
	else:
		RenderingServer.canvas_item_add_triangle_array(ci.get_canvas_item(), indices, points, colors,
			Transform2D(0.0, Vector2(shift, 0.0)) * uvs, PackedInt32Array(), PackedFloat32Array(), look.get_rid())


## Faixa de cor para o `color_loop`: `at` diz a cor de cada ponto da volta, de 0 a 1.
static func strip(at: Callable, wide: int = 256) -> Texture2D:
	var img := Image.create_empty(wide, 1, false, Image.FORMAT_RGBA8)
	for x: int in wide:
		img.set_pixel(x, 0, at.call((x + 0.5) / wide))
	return ImageTexture.create_from_image(img)
