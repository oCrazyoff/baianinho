class_name ShopCatalog
extends RefCounted
## O que a loja vende, só dados. Tudo aqui é visual: nada muda a física nem as regras.
##
## Cada item tem um dono (id de `Story.PEOPLE`) e só pode ser comprado depois de vencer o
## confronto dele na história. Os itens de um ato aparecem quando o ato abre (`Story.OPEN_ACTS`).
##
## Tipos: "cue" (desenho em `CueModels`), "table" (desenho em `TableSkins`) e "part" (peça do
## `CharacterKit`, com o mesmo id de lá; enquanto a peça não existir no kit, o item não aparece).
## Peça do kit que não está nesta lista é livre para todos.

const CUE := "cue"
const PART := "part"
const TABLE := "table"

## Uma vitória rápida dá 50 moedas e uma da história também: o primeiro item sai em duas.
const ITEMS: Array[Dictionary] = [
	# Ato 1: O Boteco
	{"id": "cue_beto", "type": CUE, "owner": "beto", "price": 150, "name": "Taco do Caixa", "about": "Vermelho do balcão, com a caneta sempre à mão."},
	{"id": "pen_ear", "type": PART, "owner": "beto", "price": 60, "name": "Caneta na orelha", "about": "Para anotar o fiado de quem perder."},
	{"id": "apron", "type": PART, "owner": "beto", "price": 120, "name": "Avental", "about": "Manchado de café, molho e vitória."},
	{"id": "table_beto", "type": TABLE, "owner": "beto", "price": 250, "name": "Mesa Xadrez", "about": "Pano xadrez, igual à toalha do boteco."},
	{"id": "cue_cleide", "type": CUE, "owner": "cleide", "price": 180, "name": "Taco de Pérolas", "about": "Rosa, com um colar de pérolas no cabo."},
	{"id": "glasses_cord", "type": PART, "owner": "cleide", "price": 80, "name": "Óculos no cordão", "about": "Só vai para o rosto na hora da tabela."},
	{"id": "guarana", "type": PART, "owner": "cleide", "price": 100, "name": "Copo de guaraná", "about": "Geladinho, em copo americano."},
	{"id": "table_cleide", "type": TABLE, "owner": "cleide", "price": 280, "name": "Mesa Florida", "about": "Pano roxo com florzinhas e madeira rosada."},
	{"id": "cue_juninho", "type": CUE, "owner": "juninho", "price": 200, "name": "Taco Fio Terra", "about": "Fio de cobre e fita isolante. Dá choque, mas de estilo."},
	{"id": "cap_back", "type": PART, "owner": "juninho", "price": 100, "name": "Boné virado", "about": "Aba para trás, confiança para a frente."},
	{"id": "table_juninho", "type": TABLE, "owner": "juninho", "price": 300, "name": "Mesa Alta Tensão", "about": "Raios no pano e madeira amarela de aviso."},
	{"id": "cue_ze", "type": CUE, "owner": "ze", "price": 280, "name": "Taco do Seu Zé", "about": "Torto também, igual ao seu. Ele jura que é de tanto ganhar."},
	{"id": "towel", "type": PART, "owner": "ze", "price": 120, "name": "Pano no ombro", "about": "Seca o copo, a mesa e a lágrima do rival."},
	{"id": "tank", "type": PART, "owner": "ze", "price": 120, "name": "Regata", "about": "O uniforme oficial de quem é dono do bar."},
	{"id": "table_ze", "type": TABLE, "owner": "ze", "price": 400, "name": "Mesa do Seu Zé", "about": "Pano gasto, marca de queimado e muita história."},
	# Ato 2: Liga EUA
	{"id": "cue_kyle", "type": CUE, "owner": "kyle", "price": 320, "name": "Taco Streamer", "about": "Luzes que mudam de cor. Cliparam isso."},
	{"id": "headset", "type": PART, "owner": "kyle", "price": 180, "name": "Fone no pescoço", "about": "Para ouvir a torcida do chat."},
	{"id": "phone", "type": PART, "owner": "kyle", "price": 150, "name": "Celular", "about": "Sempre transmitindo, até quando perde."},
	{"id": "table_kyle", "type": TABLE, "owner": "kyle", "price": 480, "name": "Mesa Streamer", "about": "Pano escuro em grade e friso com luz que muda de cor."},
	{"id": "cue_brenda", "type": CUE, "owner": "brenda", "price": 340, "name": "Taco de Precisão", "about": "Fibra escura com marcas de medida, como o caderno dela."},
	{"id": "notebook", "type": PART, "owner": "brenda", "price": 180, "name": "Caderno", "about": "Todas as suas jogadas já estão aqui."},
	{"id": "table_brenda", "type": TABLE, "owner": "brenda", "price": 500, "name": "Mesa de Torneio", "about": "Azul oficial, com as linhas marcadas."},
	{"id": "cue_tony", "type": CUE, "owner": "tony", "price": 380, "name": "Taco Chalk", "about": "Couro, tachas e giz azul até o talo."},
	{"id": "jacket", "type": PART, "owner": "tony", "price": 220, "name": "Jaqueta de couro", "about": "Trinta anos de salão em cada dobra."},
	{"id": "chalk", "type": PART, "owner": "tony", "price": 150, "name": "Giz", "about": "Mais um pouquinho nunca é demais."},
	{"id": "table_tony", "type": TABLE, "owner": "tony", "price": 540, "name": "Mesa do Salão", "about": "Pano petróleo acolchoado, madeira escura e latão."},
	{"id": "cue_rex", "type": CUE, "owner": "rex", "price": 450, "name": "Campeão Azul", "about": "Estrelas douradas. Metade da dupla campeã."},
	{"id": "cue_mitch", "type": CUE, "owner": "mitch", "price": 450, "name": "Campeão Branco", "about": "A outra metade da dupla campeã."},
	{"id": "jersey_r", "type": PART, "owner": "rex", "price": 240, "name": "Uniforme (capitão)", "about": "O do Rex. Sorriso de comercial não incluso."},
	{"id": "jersey_m", "type": PART, "owner": "mitch", "price": 240, "name": "Uniforme", "about": "O do Mitch. Com um amigo de R, vira dupla."},
	{"id": "table_rex", "type": TABLE, "owner": "rex", "price": 650, "name": "Mesa dos Campeões", "about": "Azul-marinho, estrela no centro e friso de ouro."},
	# Ato 3: Neo-Tóquio (só aparece quando o ato abrir)
	{"id": "cue_kenji", "type": CUE, "owner": "kenji", "price": 480, "name": "Bambu Apressado", "about": "Bambu claro e fita vermelha. Corta antes de pensar."},
	{"id": "hachimaki", "type": PART, "owner": "kenji", "price": 200, "name": "Faixa de treino", "about": "Torta de propósito. Ou não."},
	{"id": "gi", "type": PART, "owner": "kenji", "price": 260, "name": "Quimono de treino", "about": "Faixa preta mal amarrada."},
	{"id": "denim_jacket", "type": PART, "owner": "kenji", "price": 260, "name": "Jaqueta jeans", "about": "Aberta, por cima da camiseta branca."},
	{"id": "thin_blade", "type": PART, "owner": "kenji", "price": 240, "name": "Lâmina nas costas", "about": "Fina, curta e sempre na bainha."},
	{"id": "table_kenji", "type": TABLE, "owner": "kenji", "price": 680, "name": "Mesa do Dojô", "about": "Tatame no pano e bambu na borda. Pode pisar descalço."},
	{"id": "cue_aoi", "type": CUE, "owner": "aoi", "price": 510, "name": "Pena de Corvo", "about": "Laca preta com brilho roxo, em silêncio."},
	{"id": "crow_cape", "type": PART, "owner": "aoi", "price": 300, "name": "Capa de corvo", "about": "Penas nos ombros e a barra recortada."},
	{"id": "table_aoi", "type": TABLE, "owner": "aoi", "price": 720, "name": "Mesa do Corvo", "about": "Penas caídas no pano preto. Ninguém ouviu cair."},
	{"id": "cue_ryuji", "type": CUE, "owner": "ryuji", "price": 540, "name": "Onda Roxa", "about": "Roxo, ondas brancas e cabo de borracha."},
	{"id": "haori", "type": PART, "owner": "ryuji", "price": 300, "name": "Casaco haori", "about": "Com a onda nas costas."},
	{"id": "round_shades", "type": PART, "owner": "ryuji", "price": 160, "name": "Óculos escuros redondos", "about": "Até na chuva. Principalmente na chuva."},
	{"id": "umbrella", "type": PART, "owner": "ryuji", "price": 240, "name": "Guarda-chuva", "about": "Transparente, para não esconder os óculos escuros."},
	{"id": "table_ryuji", "type": TABLE, "owner": "ryuji", "price": 760, "name": "Mesa das Ondas", "about": "Ondas brancas no pano roxo, faça chuva ou faça chuva."},
	{"id": "cue_kurosawa", "type": CUE, "owner": "kurosawa", "price": 700, "name": "Espada do Mestre", "about": "Lâmina de aço e cabo trançado. A ponta ainda acerta a branca."},
	{"id": "kamishimo", "type": PART, "owner": "kurosawa", "price": 360, "name": "Traje do mestre", "about": "Ombreiras duras e o brasão do clã."},
	{"id": "topknot", "type": PART, "owner": "kurosawa", "price": 260, "name": "Coque de samurai", "about": "Amarrado do mesmo jeito há quarenta anos."},
	{"id": "table_kurosawa", "type": TABLE, "owner": "kurosawa", "price": 950, "name": "Mesa do Clã", "about": "Areia riscada em volta do brasão, laca vermelha e ouro."},
	# Ato 4: O Submundo (só aparece quando o ato abrir; faltam os tacos, as mesas e o resto)
	{"id": "horns", "type": PART, "owner": "lucifer", "price": 480, "name": "Chifres", "about": "Quem perde a alma ao menos ganha estilo."},
	# Ato 5: Além da Mesa
	{"id": "halo_rings", "type": PART, "owner": "vazio", "price": 800, "name": "Anéis de luz", "about": "Giram em volta de quem dobrou o espaço."},
	{"id": "void", "type": PART, "owner": "vazio", "price": 1200, "name": "Vazio", "about": "O corpo de quem engoliu a última bola."},
]


static func find(id: String) -> Dictionary:
	for it: Dictionary in ITEMS:
		if it["id"] == id:
			return it
	return {}


## Para que lado a loja vira o boneco ao mostrar a peça (a capa de corvo, de costas).
static func view_of(it: Dictionary) -> float:
	return float((CharacterKit.PARTS.get(it["id"], {}) as Dictionary).get("view", 0.0)) if it["type"] == PART else 0.0


## O item existe para valer? (as peças vêm do CharacterKit)
static func is_made(it: Dictionary) -> bool:
	match it["type"]:
		CUE:
			return CueModels.SKINS.has(it["id"])
		TABLE:
			return TableSkins.SKINS.has(it["id"])
	return slot_of(it) != ""


## Os itens à mostra, de um tipo ou de todos (""). `playable`: confrontos já abertos no jogo.
static func on_display(type: String = "", playable: int = Story.playable()) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for it: Dictionary in ITEMS:
		if (type == "" or it["type"] == type) and is_made(it) and fight_of(it["owner"]) < playable:
			out.append(it)
	return out


## Em que confronto da história se enfrenta esta pessoa.
static func fight_of(person: String) -> int:
	for i: int in Story.total():
		if person in Story.fight(i)["rivals"]:
			return i
	return Story.total()


## Este lugar da roupa tem algo que já dá para ver ou usar? (o que só tem peça de ato fechado não)
static func has_choices(slot: String) -> bool:
	for id: String in CharacterKit.OUTFIT_SLOTS.get(slot, []):
		if id != "":
			var it: Dictionary = find(id)
			if it.is_empty() or fight_of(it["owner"]) < Story.playable():
				return true
	return false


## Já venceu o dono?
static func is_open(it: Dictionary, story_step: int) -> bool:
	return story_step > fight_of(it["owner"])


## Onde o item fica guardado na roupa do perfil: "cue", "table" ou o lugar da peça.
static func slot_of(it: Dictionary) -> String:
	if it["type"] != PART:
		return it["type"]
	for slot: String in CharacterKit.OUTFIT_SLOTS:
		if it["id"] in CharacterKit.OUTFIT_SLOTS[slot]:
			return slot
	return ""


## O taco de um adversário ("" = o comum).
static func cue_of(person: String) -> String:
	var id: String = "cue_" + person
	return id if CueModels.SKINS.has(id) else ""
