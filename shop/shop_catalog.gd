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
	{"id": "cue_ze", "type": CUE, "owner": "ze", "price": 280, "name": "O Taco Torto", "about": "Torto de tanto ganhar. A ponta continua certinha."},
	{"id": "towel", "type": PART, "owner": "ze", "price": 120, "name": "Pano no ombro", "about": "Seca o copo, a mesa e a lágrima do rival."},
	{"id": "tank", "type": PART, "owner": "ze", "price": 120, "name": "Regata", "about": "O uniforme oficial de quem é dono do bar."},
	{"id": "table_ze", "type": TABLE, "owner": "ze", "price": 400, "name": "Mesa do Seu Zé", "about": "Pano gasto, marca de queimado e muita história."},
	# Ato 2: Liga EUA
	{"id": "cue_kyle", "type": CUE, "owner": "kyle", "price": 320, "name": "Taco Streamer", "about": "Luzes que mudam de cor. Cliparam isso."},
	{"id": "headset", "type": PART, "owner": "kyle", "price": 180, "name": "Headset", "about": "Para ouvir a torcida do chat."},
	{"id": "phone", "type": PART, "owner": "kyle", "price": 150, "name": "Celular ao vivo", "about": "Sempre transmitindo, até quando perde."},
	{"id": "table_kyle", "type": TABLE, "owner": "kyle", "price": 480, "name": "Mesa Streamer", "about": "Pano escuro em grade e friso com luz que muda de cor."},
	{"id": "cue_brenda", "type": CUE, "owner": "brenda", "price": 340, "name": "Taco de Precisão", "about": "Fibra escura com marcas de medida, como o caderno dela."},
	{"id": "notebook", "type": PART, "owner": "brenda", "price": 180, "name": "Caderno de anotações", "about": "Todas as suas jogadas já estão aqui."},
	{"id": "table_brenda", "type": TABLE, "owner": "brenda", "price": 500, "name": "Mesa de Torneio", "about": "Azul oficial, com as linhas marcadas."},
	{"id": "cue_tony", "type": CUE, "owner": "tony", "price": 380, "name": "Taco Chalk", "about": "Couro, tachas e giz azul até o talo."},
	{"id": "jacket", "type": PART, "owner": "tony", "price": 220, "name": "Jaqueta de couro", "about": "Trinta anos de salão em cada dobra."},
	{"id": "chalk", "type": PART, "owner": "tony", "price": 150, "name": "Giz na mão", "about": "Mais um pouquinho nunca é demais."},
	{"id": "table_tony", "type": TABLE, "owner": "tony", "price": 540, "name": "Mesa do Salão", "about": "Pano petróleo acolchoado, madeira escura e latão."},
	{"id": "cue_rex", "type": CUE, "owner": "rex", "price": 450, "name": "Taco Campeão Azul", "about": "Estrelas douradas. Metade da dupla campeã."},
	{"id": "cue_mitch", "type": CUE, "owner": "mitch", "price": 450, "name": "Taco Campeão Branco", "about": "A outra metade da dupla campeã."},
	{"id": "jersey_r", "type": PART, "owner": "rex", "price": 240, "name": "Uniforme com R", "about": "O do Rex. Sorriso de comercial não incluso."},
	{"id": "jersey_m", "type": PART, "owner": "mitch", "price": 240, "name": "Uniforme com M", "about": "O do Mitch. Com um amigo de R, vira dupla."},
	{"id": "table_rex", "type": TABLE, "owner": "rex", "price": 650, "name": "Mesa dos Campeões", "about": "Azul-marinho, estrela no centro e friso de ouro."},
]


static func find(id: String) -> Dictionary:
	for it: Dictionary in ITEMS:
		if it["id"] == id:
			return it
	return {}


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
