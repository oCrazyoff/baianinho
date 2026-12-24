class_name MapTour
extends RefCounted
## Passeio pelos cenários, só na montagem do site: o tools/web_warmup/build.mjs abre o jogo num
## navegador sem tela, liga `window.mapTour` e anota os shaders que aparecem. O lobby mostra só um
## cenário, e os da história e dos outros mapas travavam a primeira partida em cada um. Mapa novo
## no MapCatalog ou ato novo na Story entra sozinho aqui.

const FRAMES: int = 12 # sem placa de vídeo cada quadro demora
const SECONDS: float = 2.5 # o aviso da vez, o taco e as cartas chegam aos poucos


static func wanted() -> bool:
	return OS.has_feature("web") and bool(JavaScriptBridge.eval("!!window.mapTour", true))


## `main` é o main.gd, com o lobby já na tela.
static func run(main: Node) -> void:
	await _look(main)
	for act: int in Story.locate(Story.playable() - 1)["act"] + 1:
		var index: int = Story.first_of(act)
		main._mode = "story"
		main._story_fight = index
		main._story_table = Story.table_of(index)
		main._enter_menu_scene(Story.ACTS[act]["map"]) # o lugar vazio, atrás do mapa da história
		main._clear_characters(main._lobby_characters)
		await _look(main)
		main._start_story_match()
		await _look(main)
	for m: Dictionary in MapCatalog.MAPS:
		main.profile.map = m["id"]
		main._back_to_menu()
		await _look(main)
		main._start_match("vs_bot", 0)
		await _look(main)
	main._back_to_menu()
	JavaScriptBridge.eval("window.mapTourDone = true", true)


static func _look(main: Node) -> void:
	await main.get_tree().create_timer(SECONDS).timeout
	ChibiCharacter.warm_ghosts(main.get_tree(), true) # bonecos meio transparentes na frente da mesa
	for i: int in FRAMES:
		await main.get_tree().process_frame
	ChibiCharacter.warm_ghosts(main.get_tree(), false)
