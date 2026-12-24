class_name Story
extends RefCounted
## O modo história, só dados: 5 atos com 4 confrontos cada, quem é quem e o que falam.
## Para mudar a história, mude aqui: o mapa, os diálogos e as partidas leem tudo deste arquivo.
##
## Ato: {"name", "place", "map" (id do MapCatalog, provisório até o cenário existir), "color",
##       "scene", "mood", "cue": descrições para quem for fazer o cenário e o taco,
##       "outro": falas (com cenas) contadas uma vez, depois da festa do ato e do poder novo,
##       "fights": confrontos na ordem; o último é o do chefe}.
## Confronto: {"rivals": 1 ou 2 ids de PEOPLE (2 = partida em dupla), "partner" (só na dupla),
##       "difficulty", "balls": bolas de cada grupo, "power": poder que ele usa e que você ganha,
##       "cards": cartas que ele usa e que você libera (`rival_deck`, `cards_at`),
##       "before", "after" e "lose" (você perdeu; opcional): falas [quem, texto]}. Quem: id, YOU
##       ou "" (narração). Um terceiro item na fala é o id da cena (SCENES) que aparece a partir dela;
##       "" tira a cena.
## Ato aberto também tem "intro" (narração da chegada) e "spots": onde fica cada confronto no
##       desenho do mapa, de 0 a 1; o primeiro ponto é onde você chega. "zoom": tamanho das
##       pessoas e dos círculos naquele desenho (1 = o do Ato 1). "known": quem já conhece você no fim.
## Pessoa: {"name", "about", "look": personagem de CharacterPresets, "outfit" (opcional, roupa do CharacterKit), "voice": [voz de
##       GameAudio.VOICES, afinação em Hz, ritmo da fala (1 = normal)]}. Com `assets/story/<id>.png`, o diálogo mostra esse desenho no lugar do 3D.

const YOU := "you"
## Sem gente gravada: você não tem gênero definido e a narração não é ninguém.
const YOUR_VOICE: Array = ["marimba", 310.0, 1.0]
const NARRATOR_VOICE: Array = ["marimba", 240.0, 0.95]

## Quantos atos já dá para jogar. O seguinte aparece no mapa como "Em breve".
const OPEN_ACTS: int = 3

## Cenas desenhadas (cutscenes): `assets/story/scenes/<id>.png`, 16:9. "act" e "at": sem o desenho,
## aparece o mapa daquele ato (0 = o primeiro) de perto, nesse ponto. Opcionais: "from" e "to",
## a câmera no desenho [centro x, centro y, zoom], "time", quantos segundos
## ela leva, e "floor", onde o desenho acaba (0 a 1), se ele tem uma faixa lisa embaixo.
const SCENES: Dictionary = {
	"bar_door": {"act": 0, "at": Vector2(0.28, 0.72), "floor": 0.875, "from": Vector3(0.5, 0.55, 1.0), "to": Vector3(0.52, 0.62, 1.15)},
	"bar_stops": {"act": 0, "at": Vector2(0.72, 0.36), "floor": 0.875, "from": Vector3(0.5, 0.5, 1.0), "to": Vector3(0.49, 0.35, 1.2)},
	"ze_gift": {"act": 0, "at": Vector2(0.42, 0.45), "floor": 0.875, "from": Vector3(0.5, 0.5, 1.0), "to": Vector3(0.68, 1.0, 1.2)},
	"flight": {"act": 1, "at": Vector2(0.3, 0.75), "floor": 0.875, "from": Vector3(0.3, 0.4, 1.12), "to": Vector3(0.68, 0.4, 1.12), "time": 7.0},
	"empty_slot": {"act": 1, "at": Vector2(0.52, 0.22), "floor": 0.935, "from": Vector3(0.42, 0.3, 1.3), "to": Vector3(0.5, 1.0, 1.0)},
	"tony_offer": {"act": 1, "at": Vector2(0.38, 0.36), "floor": 0.875, "from": Vector3(0.45, 0.55, 1.0), "to": Vector3(0.6, 0.4, 1.12)},
	"partners": {"act": 1, "at": Vector2(0.55, 0.45), "floor": 0.875, "from": Vector3(0.6, 0.5, 1.0), "to": Vector3(0.62, 0.42, 1.12)},
	"final_faceoff": {"act": 1, "at": Vector2(0.68, 0.33), "floor": 0.875, "from": Vector3(0.3, 0.5, 1.12), "to": Vector3(0.7, 0.5, 1.12)},
	"trophy": {"act": 1, "at": Vector2(0.68, 0.25), "floor": 0.875, "from": Vector3(0.5, 0.3, 1.25), "to": Vector3(0.5, 0.5, 1.0)},
	"invite": {"act": 1, "at": Vector2(0.38, 0.36), "floor": 0.875, "from": Vector3(0.35, 0.5, 1.0), "to": Vector3(0.68, 0.7, 1.2)},
	"neon_gate": {"act": 2, "at": Vector2(0.16, 0.8), "floor": 0.875, "from": Vector3(0.5, 0.5, 1.0), "to": Vector3(0.53, 0.55, 1.3)},
	"crow_roof": {"act": 2, "at": Vector2(0.5, 0.5), "floor": 0.875, "from": Vector3(0.5, 0.3, 1.4), "to": Vector3(0.55, 0.5, 1.0)},
	"rain_shades": {"act": 2, "at": Vector2(0.6, 0.4), "floor": 0.875, "from": Vector3(0.35, 0.5, 1.12), "to": Vector3(0.6, 0.5, 1.15)},
	"two_cushions": {"act": 2, "at": Vector2(0.75, 0.3), "floor": 0.875, "from": Vector3(0.35, 0.65, 1.3), "to": Vector3(0.68, 0.5, 1.3)},
	"reverence": {"act": 2, "at": Vector2(0.75, 0.3), "floor": 0.875, "from": Vector3(0.4, 0.5, 1.0), "to": Vector3(0.52, 0.5, 1.18)},
	"tell_ze": {"act": 0, "at": Vector2(0.42, 0.45), "floor": 0.875, "from": Vector3(0.55, 0.4, 1.25), "to": Vector3(0.5, 0.5, 1.0)},
	"rift": {"act": 0, "at": Vector2(0.72, 0.36), "floor": 0.875, "from": Vector3(0.5, 0.5, 1.0), "to": Vector3(0.55, 0.45, 1.22)},
}

const PEOPLE: Dictionary = {
	"beto": {"name": "Beto \"Do Caixa\"", "about": "Garçom e caixa, avental manchado, sempre com a caneta atrás da orelha.", "look": 11, "outfit": {"shirt": "e23b3b", "legs": "2b2b33", "hair": "black", "top": "apron", "face": "pen_ear"}, "voice": ["clerk", 122.0, 1.0]},
	"cleide": {"name": "Dona Cleide", "about": "Freguesa antiga, óculos pendurado no cordão, copo de guaraná.", "look": 6, "outfit": {"shirt": "ff6fb0", "legs": "8a4fe0", "hair": "gray", "neck": "glasses_cord", "hand": "guarana"}, "voice": ["lady_old", 205.0, 1.0]},
	"juninho": {"name": "Juninho \"Fio Terra\"", "about": "Moleque do bairro, boné virado, fala rápido.", "look": 0, "outfit": {"head": "male-d", "skin_tone": "light", "shirt": "ffd23f", "legs": "3b6fe2", "hat": "cap_back"}, "voice": ["boy", 270.0, 1.25]},
	"ze": {"name": "Seu Zé", "about": "Dono do bar, camiseta regata, pano no ombro, respeito silencioso.", "look": 3, "outfit": {"shirt": "f2f2ee", "legs": "1f3a8a", "hair": "gray", "top": "tank", "neck": "towel", "body": "belly"}, "voice": ["elder", 108.0, 0.85]},
	"kyle": {"name": "Kyle Vance", "about": "Streamer de sinuca, headset no pescoço, pose de influencer.", "look": 7, "outfit": {"hair": "blond", "shirt": "2fb7c9", "legs": "2b2b33", "face": "sunglasses", "neck": "headset", "hand": "phone"}, "voice": ["youth", 168.0, 1.15]},
	"brenda": {"name": "Brenda Cole", "about": "Jogadora de circuito regional, postura séria, caderno de anotações.", "look": 8, "outfit": {"shirt": "1f3a8a", "legs": "2b2b33", "face": "glasses", "hand": "notebook"}, "voice": ["woman", 218.0, 1.0]},
	"tony": {"name": "Tony \"Chalk\" Russo", "about": "Veterano de salão, jaqueta de couro, tapa-olho e giz azul sempre na mão.", "look": 12, "outfit": {"hair": "black", "shirt": "8b5a2b", "legs": "2b2b33", "top": "jacket", "hand": "chalk"}, "voice": ["deep", 92.0, 0.95]},
	"rex": {"name": "Rex Sterling", "about": "Metade da dupla campeã nacional: uniforme idêntico, sorriso de comercial.", "look": 5, "outfit": {"shirt": "f2f2ee", "legs": "1f3a8a", "top": "jersey_r"}, "voice": ["man", 138.0, 1.05]},
	"mitch": {"name": "Mitch Sterling", "about": "A outra metade da dupla campeã nacional.", "look": 5, "outfit": {"shirt": "f2f2ee", "legs": "1f3a8a", "top": "jersey_m"}, "voice": ["man", 124.0, 1.0]},
	"kenji": {"name": "Kenji \"Fio Curto\"", "about": "Aprendiz apressado, faixa desalinhada, carrega uma lâmina fina.", "look": 3, "outfit": {"head": "male-d", "hair": "black", "shirt": "3b6fe2", "legs": "1f3a8a", "hat": "hachimaki", "top": "denim_jacket", "body": "thin_blade"}, "voice": ["youth", 195.0, 1.2]},
	"aoi": {"name": "Aoi do Corvo", "about": "Duelista silenciosa, capa escura, gira o cabo antes da tacada.", "look": 8, "outfit": {"hair": "black", "shirt": "2b2b33", "legs": "2b2b33", "top": "crow_cape"}, "voice": ["lady_calm", 228.0, 0.85]},
	"ryuji": {"name": "Ryuji \"Sem Bainha\"", "about": "Veterano excêntrico, usa óculos escuros na chuva.", "look": 3, "outfit": {"head": "male-e", "hair": "gray", "shirt": "8a4fe0", "legs": "2b2b33", "face": "round_shades", "top": "haori", "hand": "umbrella"}, "voice": ["elder", 142.0, 0.95]},
	"kurosawa": {"name": "Mestre Kurosawa da Mesa", "short": "Kurosawa", "about": "Mestre do clã, postura imóvel, espada longa no lugar do taco.", "look": 3, "outfit": {"hair": "white", "shirt": "2b2b33", "legs": "2b2b33", "hat": "topknot", "top": "kamishimo"}, "voice": ["deep", 78.0, 0.8]},
	"malakor": {"name": "Malakor, o Cobrador", "about": "Demônio de chifres curtos e terno rasgado, conta fichas de alma.", "look": 3, "voice": ["elder", 88.0, 1.0]},
	"vespera": {"name": "Vespera das Cinzas", "about": "Figura encapuzada com chamas nos ombros, fala calma.", "look": 10, "voice": ["lady_calm", 172.0, 0.85]},
	"goroth": {"name": "Goroth, o Bigorna", "about": "Colosso couraçado, ombros largos, ri grave.", "look": 11, "voice": ["deep", 60.0, 0.8]},
	"lucifer": {"name": "Lúcifer, o Banca-Mor", "about": "Elegante, chifres dourados, gira uma bola vermelha como moeda.", "look": 7, "voice": ["clerk", 84.0, 0.85]},
	"seraph": {"name": "Seraph-04, o Compasso", "about": "Entidade de anéis metálicos e asas geométricas, voz metálica.", "look": 8, "voice": ["robot", 175.0, 0.95]},
	"nyra": {"name": "Nyra do Prisma", "about": "Figura translúcida com fragmentos de vidro flutuando.", "look": 6, "voice": ["girl", 370.0, 0.95]},
	"arconte": {"name": "Arconte do Meridiano", "about": "Silhueta alta envolta em auroras, sem rosto definido.", "look": 12, "voice": ["clerk", 66.0, 0.8]},
	"vazio": {"name": "O Campeão do Vazio", "about": "Silhueta de buraco negro, com um disco de luz girando em volta do torso e caçapas como pontos de gravidade.", "look": 0, "voice": ["deep", 46.0, 0.7]},
}

const ACTS: Array[Dictionary] = [
	{
		"name": "O Boteco", "place": "Brasil", "map": "boteco", "color": Color("d98a1f"),
		"scene": "Bar de esquina úmido, ventilador rangendo, luz amarela estourada, copo americano suado na borda da mesa, pano verde gasto com marca de queimado.",
		"mood": "Pé no chão, zoeira leve, início de quem ninguém conhece.", "known": "O Boteco inteiro",
		"cue": "Taco torto de madeira com sola gasta; giz azul barato que esfarela na mão.",
		"spots": [Vector2(0.155, 0.9), Vector2(0.273, 0.82), Vector2(0.449, 0.648), Vector2(0.587, 0.512), Vector2(0.745, 0.36)],
		"intro": [
			["", "Quase meia-noite. O último bar aberto da rua.", "bar_door"],
			["", "No bolso, uns trocados. No ombro, um taco torto que ninguém quis comprar."],
			["", "Aqui ninguém conhece você. Ainda."],
		],
		"fights": [
			{"rivals": ["beto"], "difficulty": 0, "balls": 3, "cards": ["recycle", "hiccup", "chalk_tax"],
				"before": [["beto", "Fecha o caixa em dez minutos, hein. Quer tirar uma antes de eu trancar?"], [YOU, "Bora."]],
				"after": [["beto", "Tá bom, você tem mão. Quem manda aqui é o Seu Zé, mas antes dele tem a Dona Cleide."]],
				"lose": [["beto", "Acontece. O caixa ainda não fechou, tenta de novo."]]},
			{"rivals": ["cleide"], "difficulty": 0, "balls": 3, "cards": ["one_eye", "blocked_pocket", "second_chance"],
				"before": [["cleide", "Então foi você que ganhou do Beto? Não liga pra cara feia, eu só acerto de tabela."], [YOU, "Pode vir."]],
				"after": [["cleide", "Eita. Esse giz aí tá fazendo hora extra. Juninho, vem ver isso!"]],
				"lose": [["cleide", "Viu só? Foi de tabela."]]},
			{"rivals": ["juninho"], "difficulty": 0, "balls": 4, "cards": ["sticky_ball", "magnet", "explosive_ball"],
				"before": [["juninho", "A Dona Cleide perdeu?! Aposto meu lanche que de mim você não passa."], [YOU, "Fechado."]],
				"after": [["juninho", "Tá maluco, vou ter que pedir fiado. Ô, Seu Zé! Agora é com o senhor!"]],
				"lose": [["juninho", "Valeu pelo lanche!"]]},
			{"rivals": ["ze"], "difficulty": 1, "balls": 5, "power": "whirlpool", "cards": ["card_up_sleeve", "inverted_cue", "double_shot"],
				"before": [
					["", "O ventilador range. Ninguém mais conversa.", "bar_stops"],
					["ze", "Todo mundo fala de você hoje. Vamos ver se é sorte ou régua."],
					[YOU, "Vamos."],
				],
				"after": [
					["ze", "Trinta anos atrás me chamaram pra jogar nos Estados Unidos. Eu fiquei.", "ze_gift"],
					["ze", "Toma. Passaporte e passagem, no seu nome. Dessa vez alguém vai."],
					[YOU, "E se eu perder lá?"],
					["ze", "Aí você volta e me conta. Aqui já deu."],
				],
				"lose": [["ze", "Respira e volta. A mesa não foge."]]},
		],
	},
	{
		"name": "Liga EUA", "place": "Estados Unidos", "map": "arena", "color": Color("2f6fd6"),
		"scene": "Ginásios e arenas de TV com carpete azul e vinho, placar digital piscando, cheiro de carpete novo e câmera em cima da mesa.",
		"mood": "Competitivo, televisivo: você vira a novidade da transmissão.", "known": "A Liga EUA inteira",
		"cue": "Taco de fibra com empunhadura emborrachada; giz de competição seco.",
		"zoom": 0.7,
		"spots": [Vector2(0.245, 0.792), Vector2(0.361, 0.683), Vector2(0.475, 0.579), Vector2(0.578, 0.483), Vector2(0.686, 0.372)],
		"intro": [
			["", "Doze horas de voo. Um taco torto na bagagem de mão.", "flight"],
			["", "Arena lotada, placar piscando, câmera em cima da mesa.", ""],
			["", "Longe de casa, você é a novidade da transmissão."],
		],
		"fights": [
			{"rivals": ["kyle"], "difficulty": 1, "balls": 4, "cards": ["greedy_pockets", "mirror"],
				"before": [["kyle", "Brasil? Legal. Só tenta não travar a câmera."], [YOU, "Tanto faz."]],
				"after": [["kyle", "Ok, cliparam isso. Amanhã todo mundo sabe quem você é."]],
				"lose": [["kyle", "Esse corte vai bombar. Quer revanche ao vivo?"]]},
			{"rivals": ["brenda"], "difficulty": 1, "balls": 4, "cards": ["ice_table", "ball_swap"],
				"before": [
					["brenda", "Vi o corte do Kyle. Você lê bem a mesa, mas aguenta relógio?"],
					[YOU, "A gente vê."],
				],
				"after": [
					["brenda", "Nada mal pra quem chegou ontem. Agora me diz: quem é a sua dupla?", "empty_slot"],
					[YOU, "Que dupla?"],
					["brenda", "A final é dois contra dois. Sem parceiro, você perde sem jogar."],
					[YOU, "Joga comigo?"],
					["brenda", "Meu ônibus sai hoje. Acha alguém, e rápido."],
				],
				"lose": [["brenda", "Anotei onde você errou. Volta quando corrigir."]]},
			{"rivals": ["tony"], "difficulty": 1, "balls": 5, "cards": ["tilted_table", "light_fingers"],
				"before": [
					["", "Semifinal em cinco minutos. E você continua sem dupla.", "tony_offer"],
					["tony", "Essa cara aí não é medo de mim. É a final, né?"],
					[YOU, "É em dupla. E eu não conheço ninguém aqui."],
					["tony", "Então escuta. Se você ganhar de mim, o que eu acho bem difícil, eu viro sua dupla."],
					[YOU, "Por que você faria isso?"],
					["tony", "Os Sterling já me tiraram um título. Quero ver a cara deles."],
					[YOU, "Combinado."],
				],
				"after": [
					["tony", "É... não foi tão difícil assim.", "partners"],
					["tony", "Promessa é promessa. Você carrega o ângulo, eu seguro a pressão. Bora pro título."],
				],
				"lose": [["tony", "Ainda não. Passa giz e tenta de novo."]]},
			{"rivals": ["rex", "mitch"], "partner": "tony", "difficulty": 1, "balls": 7, "power": "heist", "cards": ["bribed_referee", "giant_pocket", "cue_rain"],
				"before": [
					["", "As luzes se apagam. Sobra só uma mesa.", "final_faceoff"],
					["rex", "Ué, arrumou parceiro? A gente já ia comemorar sem jogar."],
					["mitch", "E logo o Tony. Desse a gente já ganhou."],
					["tony", "Guarda o sorriso pra foto do segundo lugar."],
					[YOU, "Vamos nessa."],
				],
				"after": [
					["rex", "Vocês levaram o troféu... e o radar do mundo inteiro.", "trophy"],
					["tony", "Esperei anos por isso. Valeu pela parceria."],
					["", "No vestiário, alguém deixou uma caixa para você. Dentro, uma espada e um cartão preto.", "invite"],
					["tony", "Uma espada com ponta de taco? Isso aí já não é comigo. Essa é sua."],
				],
				"lose": [["mitch", "Sorria pra câmera. O título continua em família."], ["tony", "Cabeça erguida. A gente volta."]]},
		],
	},
	{
		"name": "Neo-Tóquio", "place": "Os Espadachins", "map": "temple", "color": Color("c2307f"),
		"scene": "Pátio de templo sob chuva fina e letreiros neon refletindo no pano escuro; mesas baixas cercadas por lâminas cravadas no chão.",
		"mood": "Absurdo estilizado, quase paródia séria de anime: todo mundo age como se sinuca de espada fosse normal.", "known": "Neo-Tóquio inteira",
		"cue": "Katana-taco de aço escovado com guarda simples; giz branco de alta densidade.",
		"zoom": 0.75,
		"spots": [Vector2(0.251, 0.857), Vector2(0.423, 0.701), Vector2(0.576, 0.562), Vector2(0.734, 0.356), Vector2(0.602, 0.238)],
		"intro": [
			["", "O cartão preto só tinha um desenho. O taxista não perguntou nada.", "neon_gate"],
			["", "Chuva fina, neon, e um portão que não aparece no mapa."],
			["", "Aqui, sinuca se joga com espada. E ninguém acha isso estranho."],
		],
		# O final: de volta ao boteco e a fenda. Para trocar o final, troque só isto
		"outro": [
			["", "Um avião, dois ônibus e a mesma esquina de sempre.", "tell_ze"],
			["ze", "E aí? Perdeu?"],
			[YOU, "Ganhei. E tem um mestre que te esperou trinta anos."],
			["ze", "O Kurosawa? Ele... guardou o meu lugar?"],
			[YOU, "Mandou a espada. Disse que a almofada ainda é sua."],
			["ze", "Beto, larga esse caixa. Juninho, pega os tacos. Hoje ninguém vai embora cedo."],
			["", "De madrugada, a última luz se apagou. Uma bola continuou rolando.", "rift"],
			["", "Sozinha. Na direção de uma fenda que não estava ali."],
		],
		"fights": [
			{"rivals": ["kenji"], "difficulty": 1, "balls": 4, "cards": ["ghost_ball", "crazy_deck"],
				"before": [
					["kenji", "Vimos seu campeonato na TV. O mestre mandou a caixa. Eu era contra."],
					[YOU, "Por quê?"],
					["kenji", "Porque ninguém de fora passa do primeiro corte. E o primeiro corte é meu."],
				],
				"after": [
					["kenji", "A lâmina não mentiu... Sobe. A Aoi já está te olhando faz tempo."],
				],
				"lose": [["kenji", "Cortou torto. Arruma o pulso e volta."]]},
			{"rivals": ["aoi"], "difficulty": 1, "balls": 5, "cards": ["living_dead", "black_hole"],
				"before": [
					["", "No telhado, uma dúzia de corvos. Nenhum faz barulho.", "crow_roof"],
					["aoi", "Poucos atravessam o mar só pra errar aqui."],
					[YOU, "Vamos ver."],
				],
				"after": [
					["aoi", "Silêncio limpo. O mestre espera alguém do Brasil há trinta anos."],
					[YOU, "Espera quem?"],
					["aoi", "Pergunte a ele."],
				],
				"lose": [["aoi", "Barulho demais. De novo."]]},
			{"rivals": ["ryuji"], "difficulty": 1, "balls": 5, "cards": ["meteor"],
				"before": [
					["ryuji", "O torneio inteiro gritou seu nome. Mostre se aguenta o peso.", "rain_shades"],
					[YOU, "Óculos escuros? De noite? Na chuva?"],
					["ryuji", "O neon me dá dor de cabeça. Joga."],
				],
				"after": [
					["ryuji", "Não sobrou nem o reflexo. Pode entrar. E tira o sapato."],
				],
				"lose": [["ryuji", "Nem precisei tirar os óculos."]]},
			{"rivals": ["kurosawa"], "difficulty": 1, "balls": 7, "power": "samurai_cut", "cards": ["stop_time", "swap_fate"],
				"before": [
					["", "Uma mesa e duas almofadas. Uma tem só poeira e uma foto antiga.", "two_cushions"],
					["kurosawa", "Trinta anos atrás, esperei um brasileiro numa final. Ele nunca apareceu."],
					[YOU, "Esse da foto... é o Seu Zé."],
					["kurosawa", "Então, enfim, ele mandou alguém. Sente. Vamos jogar aquela partida."],
				],
				"after": [
					["kurosawa", "Trinta anos de espera, e perco para um taco torto. Valeu cada dia.", "reverence"],
					["kurosawa", "Leve minha espada para ele. Diga que a almofada ainda é dele."],
					["kurosawa", "E cuidado com o chão. Quando o aço se cala, alguém lá embaixo escuta."],
				],
				"lose": [["kurosawa", "Você joga com pressa. Eu tenho trinta anos de paciência."]]},
		],
	},
	{
		"name": "O Submundo", "place": "Inferno", "map": "cabin", "color": Color("b3261e"),
		"scene": "Salão de obsidiana sob céu vermelho-ferrugem, brasa caindo perto das caçapas, correntes penduradas no teto como luminárias.",
		"mood": "Pesado, teatral e exagerado: demônios tratando mesa de sinuca como tribunal de apostas.",
		"cue": "Taco de osso negro com detalhes em brasa; giz cinza que solta faísca leve.",
		"fights": [
			{"rivals": ["malakor"], "difficulty": 1, "balls": 5,
				"before": [["malakor", "Desceu pela fenda errada, turista. Paga na mesa."], [YOU, "Não tenho troco."]],
				"after": [["malakor", "Cadê o contrato disso?!"]]},
			{"rivals": ["vespera"], "difficulty": 2, "balls": 5,
				"before": [["vespera", "Até os mortais trazem giz? Que graça."], [YOU, "Serve."]],
				"after": [["vespera", "Apagou a vela."]]},
			{"rivals": ["goroth"], "difficulty": 2, "balls": 7,
				"before": [["goroth", "Nenhum campeão passa por mim inteiro."], [YOU, "Vamos."]],
				"after": [["goroth", "Rachou a armadura."]]},
			{"rivals": ["lucifer"], "difficulty": 2, "balls": 7, "power": "hellfire",
				"before": [["lucifer", "Trouxe o bar do Brasil até aqui? Vamos fechar a conta."], [YOU, "Encerra."]],
				"after": [["lucifer", "O teto cedeu... e não há mais chão."]]},
		],
	},
	{
		"name": "Além da Mesa", "place": "Cósmico", "map": "future", "color": Color("6d3fd1"),
		"scene": "Vazio geométrico com nebulosas roxas e douradas, mesas suspensas por anéis de luz, estrelas passando atrás das caçapas.",
		"mood": "Épico e silencioso: o fim da estrada depois de zerar o mundo e o submundo.",
		"cue": "Haste de luz e obsidiana que muda de brilho conforme o deck; giz estelar que não deixa pó.",
		"fights": [
			{"rivals": ["seraph"], "difficulty": 2, "balls": 5,
				"before": [["seraph", "A órbita não esperava um visitante com giz."], [YOU, "Só uma partida."]],
				"after": [["seraph", "Medição concluída."]]},
			{"rivals": ["nyra"], "difficulty": 2, "balls": 7,
				"before": [["nyra", "Cada tabela que você cruzou deixou um eco."], [YOU, "Vamos."]],
				"after": [["nyra", "Eco encerrado."]]},
			{"rivals": ["arconte"], "difficulty": 2, "balls": 7,
				"before": [["arconte", "Apenas um degrau separa o mito do horizonte."], [YOU, "Último."]],
				"after": [["arconte", "Caminho livre."]]},
			{"rivals": ["vazio"], "difficulty": 2, "balls": 7, "power": "curse",
				"before": [["vazio", "..."], [YOU, "Bora."]],
				"after": [["", "O disco se apaga em silêncio. A mesa fica imóvel no vazio."]]},
		],
	},
]


static func total() -> int:
	var n: int = 0
	for a: Dictionary in ACTS:
		n += (a["fights"] as Array).size()
	return n


## Quantos confrontos já dá para jogar.
static func playable() -> int:
	return first_of(OPEN_ACTS)


## Quantos atos abertos já acabou quem venceu `step` confrontos.
static func acts_won(step: int) -> int:
	var n: int = 0
	while n < OPEN_ACTS and step >= first_of(n + 1):
		n += 1
	return n


## O primeiro confronto do ato `act` (contando do começo).
static func first_of(act: int) -> int:
	var n: int = 0
	for i: int in mini(act, ACTS.size()):
		n += (ACTS[i]["fights"] as Array).size()
	return n


## Em que ato cai o confronto `index` (contando do começo) e qual é ele lá dentro.
static func locate(index: int) -> Dictionary:
	var left: int = clampi(index, 0, total() - 1)
	for i: int in ACTS.size():
		var n: int = (ACTS[i]["fights"] as Array).size()
		if left < n:
			return {"act": i, "fight": left, "boss": left == n - 1}
		left -= n
	return {}


static func act_of(index: int) -> Dictionary:
	return ACTS[locate(index)["act"]]


static func fight(index: int) -> Dictionary:
	return act_of(index)["fights"][locate(index)["fight"]]


static func power_of(index: int) -> String:
	return fight(index).get("power", CardLibrary.FIRST_POWER)


## A mesa em que se joga: a do adversário, a mesma que ele libera na loja.
static func table_of(index: int) -> String:
	for id: String in fight(index)["rivals"]:
		if TableSkins.SKINS.has("table_" + id):
			return "table_" + id
	return ""


## Os poderes de quem já venceu `step` confrontos: o primeiro, de todos, e os dos chefes vencidos.
static func powers_at(step: int) -> Array[String]:
	var out: Array[String] = [CardLibrary.FIRST_POWER]
	for i: int in mini(step, total()):
		if fight(i).has("power"):
			out.append(fight(i)["power"])
	return out


## Quem vencer para ganhar o poder `id` (-1 = ninguém: é o primeiro).
static func owner_of(id: String) -> int:
	for i: int in total():
		if fight(i).get("power", "") == id:
			return i
	return -1


## As cartas de quem já venceu `step` confrontos: as base, de todos, e as dos adversários vencidos.
static func cards_at(step: int) -> Array[String]:
	var out: Array[String] = Deck.BASE.duplicate()
	for i: int in clampi(step, 0, total()):
		out.append_array(cards_of(i))
	return out


## As cartas que o confronto `index` libera.
static func cards_of(index: int) -> Array[String]:
	var out: Array[String] = []
	out.assign(fight(index).get("cards", []))
	return out


## Quem vencer para liberar a carta `id` (-1 = ninguém: é base).
static func card_owner(id: String) -> int:
	for i: int in total():
		if id in cards_of(i):
			return i
	return -1


## O deck do adversário `who` (0 ou 1, na dupla): as cartas que ele libera, completadas com as dos
## anteriores, da mais nova para a mais velha. Na dupla, cada um vem com uma lendária diferente.
static func rival_deck(index: int, who: int = 0) -> Array[String]:
	var out: Array[String] = []
	for i: int in range(index, -1, -1):
		var ids: Array[String] = cards_of(i)
		if who == 1:
			ids.reverse()
		for id: String in ids:
			if Deck.fits(out, id, Deck.MIN_SIZE):
				out.append(id)
	for id: String in Deck.BASE:
		if Deck.fits(out, id, Deck.MIN_SIZE):
			out.append(id)
	return out


## O deck de quem joga na posição `seat` do confronto (0 = você): o parceiro usa o que usou contra você.
static func deck_for(index: int, seat: int) -> Array[String]:
	if seat != 2:
		return rival_deck(index, seat / 2)
	for i: int in range(index - 1, -1, -1):
		if fight(index)["partner"] in fight(i)["rivals"]:
			return rival_deck(i)
	return Deck.BASE.duplicate()


## Quantas cartas a mais os outros têm na primeira mão: uma, se for o chefe.
static func rival_extra(index: int) -> int:
	return 1 if locate(index)["boss"] else 0


static func look_of(id: String, player_character: int) -> Dictionary:
	var p: Dictionary = PEOPLE[id]
	# Cada um joga com o próprio taco, o mesmo que depois aparece na loja
	var outfit: Dictionary = (p.get("outfit", {}) as Dictionary).duplicate()
	outfit["cue"] = ShopCatalog.cue_of(id)
	# Quem já tem roupa própria é sempre igual (para ser reconhecido na hora)
	if p.has("outfit"):
		return CharacterKit.look_for(int(p["look"]), outfit)
	var l: Dictionary = CharacterPresets.rival_look(int(p["look"]), player_character)
	l["outfit"] = CharacterKit.sanitize(outfit)
	return l


## Nome(s) de quem se enfrenta.
static func title_of(index: int) -> String:
	var names: PackedStringArray = []
	for id: String in fight(index)["rivals"]:
		names.append(PEOPLE[id]["name"])
	return " e ".join(names)


## O nome sem o apelido nem o título, para caber no placar ("short" quando o corte não basta).
static func short_name(id: String) -> String:
	return String(PEOPLE[id].get("short", PEOPLE[id]["name"])).get_slice(" \"", 0).get_slice(",", 0)


## Jogadores da partida na ordem de jogar, com o visual de cada um em `looks`.
static func players(index: int, profile: PlayerProfile, looks: Array[Dictionary]) -> Array[Dictionary]:
	var f: Dictionary = fight(index)
	var rivals: Array = f["rivals"]
	var ids: Array = [YOU, rivals[0]]
	if rivals.size() > 1:
		ids.append_array([f["partner"], rivals[1]])
	var out: Array[Dictionary] = []
	looks.clear()
	for i: int in ids.size():
		var me: bool = ids[i] == YOU
		out.append({"name": profile.name if me else short_name(ids[i]) if rivals.size() == 1 else short_name(ids[i]).get_slice(" ", 0), "side": i % 2, "is_bot": not me, "difficulty": 0 if me else int(f["difficulty"])})
		looks.append(profile.look() if me else look_of(ids[i], profile.character))
	return out


## A voz de quem fala nos diálogos, no formato de PEOPLE ("" = narração).
static func voice_of(id: String) -> Array:
	if id == "":
		return NARRATOR_VOICE
	return YOUR_VOICE if id == YOU else PEOPLE[id]["voice"]
