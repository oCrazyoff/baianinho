# CLAUDE.md — Taco Torto (Sinuca Roguelike)

O nome e a logo (`assets/ui/logo.png`) foram escolhidos pelo dono em 23/12/2026. "Baianinho" era o nome provisório e continua só no repositório, no endereço do site, no servidor de salas e em `custom_user_dir_name` (a pasta do progresso salvo: não mudar).

Responda e comente sempre em **português**. Nomes de código (variáveis, funções, arquivos) em **inglês**.

## Visão geral

Jogo de **sinuca 3D multiplayer** com **cartas e habilidades** que mudam as regras e a física da partida.

- Modos: **x1**, **2v2** e **solo contra bots**. O foco é jogar online contra outras pessoas.
- O jogador cria uma **sala**, que gera um **código** e um **link de convite**, e chama os amigos.
- Plataformas: **PC (Windows/Linux)**, **Android**, **Web** e, no futuro, iOS. Todas jogam juntas na mesma sala.
- Público: o dono do projeto, os amigos dele e os viewers das lives.

## Stack

- **Godot 4.x** (versão estável mais recente) com **GDScript** tipado. Nada de C#.
- Renderizador **Compatibility** em todas as plataformas (mesmo visual no PC, celular e Web). Visual low-poly/cartoon e leve.
- Rede: **WebSocket** (`WebSocketMultiplayerPeer` ou mensagens JSON próprias). **Não usar ENet**, porque ele não funciona na exportação Web.
- Servidor: o **mesmo projeto Godot** exportado em modo **headless**, rodando em **Docker** num servidor próprio. Na Web publicada em HTTPS, a conexão precisa ser `wss://`, então o TLS fica num proxy reverso na frente do servidor.
- Versionamento: Git + GitHub, com **Git LFS** para os assets binários.

## Princípios de arquitetura (NÃO quebrar)

1. **A física é 2D e própria.** A mesa é um plano, então as bolas são círculos 2D simulados por código nosso, com timestep fixo (ex.: 120 Hz), atrito, colisão bola-bola, bola-tabela e caçapas. **Não usar a física 3D da Godot (RigidBody3D) na jogabilidade**, porque ela não é reproduzível entre máquinas. O 3D serve só para *desenhar* o estado 2D.
2. **A simulação é pura e separada da renderização.** O código em `simulation/` não depende de nós de cena, não usa `_process` e não usa aleatoriedade sem seed. Ele recebe um estado e uma jogada e devolve um novo estado e a lista de eventos (encaçapou, falta, colisão etc.).
3. **O servidor é autoritativo.** O cliente envia só a *intenção* da jogada (ângulo, força, efeito e carta usada). O servidor valida, simula, aplica as regras e envia o resultado. O cliente pode simular localmente para animar sem atraso, mas **ao final sempre corrige para o estado enviado pelo servidor**.
4. **O jogo é por turnos.** Não há sincronização contínua de posição. Isso mantém o tráfego baixo e tolera internet ruim de celular.
5. **As cartas são orientadas a dados.** Cada carta é um `Resource` (`.tres`) com id, nome, descrição, custo, raridade e efeito. Os efeitos são implementados como modificadores que se conectam a pontos da simulação e das regras (antes da tacada, ao colidir, ao encaçapar, no fim do turno). Para criar uma carta nova, basta adicionar um arquivo e, se for preciso, um novo tipo de efeito, **sem mexer no núcleo**.
6. **O input é abstraído.** A mira funciona igual com mouse e com touch (arrastar para mirar e puxar para dar força). Nenhuma lógica de jogo lê input direto.

## Estrutura de pastas

```
res://
  simulation/      # física 2D e regras, código puro sem nós de cena
    table.gd
    ball.gd
    physics_step.gd
    rules.gd
    match_state.gd
  cards/
    effects/       # um script por tipo de efeito
    data/          # um .tres por carta
  net/
    net_protocol.gd   # tipos de mensagem, (de)serialização do estado e leitura segura
    match_server.gd   # quem manda na partida: valida, simula e avisa todos (código puro)
    room_client.gd    # conexão WebSocket com a sala, volta sozinha se cair
    online_session.gd # junta os dois: é o que o main.gd usa
    net_config.gd     # endereço do servidor, código e link de convite
  server/relay/    # servidor de salas (Cloudflare Workers, JavaScript); veja o README de lá
  run/             # jornada roguelike: estado, adversários e amuletos (código puro)
  bots/
    bot_player.gd
  game/            # cenas 3D, câmera, mira, animação da partida
    maps/          # cenários e catálogo de mapas
  ui/              # menus, lobby, HUD, mão de cartas
  assets/          # modelos .glb, texturas e sons (via Git LFS)
  shop/            # catálogo da loja (só dados)
  boot/            # abertura do app Android: carrega a atualização baixada (só código próprio)
  profile/         # perfil local do jogador (nome, nível, moedas, personagem)
  docs/concept/    # arte de referência (direção visual do jogo)
  tests/           # testes da simulação e das regras
```

## Protocolo de rede (resumo)

Mensagens em JSON com um campo `type`. Os principais tipos são:

- `create_room`, `join_room {code}`, `room_state`, `leave_room`
- `start_match`, `match_state`
- `shot {angle, power, spin, card_id?}`, enviado só por quem está na vez
- `shot_result {final_state, events, next_turn}`
- `play_card {card_id, target?}`, `error {reason}`

Toda mensagem que chega do cliente é **validada no servidor**: se é a vez daquele jogador, se ele tem a carta, se os valores estão dentro dos limites.

## Cartas, Jornada e mapas

- **Carta nova:** crie um `.tres` em `cards/data/` (id, título, descrição, custo, raridade, `unlock_level`, efeito); a `CardLibrary` lê a pasta sozinha. Ponha o id em `"cards"` de um confronto da história. Se nenhum script de `cards/effects/` servir, crie outro herdando de `CardEffect` e sobrescreva só os ganchos necessários. Desenhe o ícone em `ui/card_icon.gd`. A cara de cada raridade (contorno, borda, brilho) vem de `ui/card_frame.gd` e `ui/legendary_frame.gd`.
- **Partida com cartas:** `CardSystem` (puro, sem nós) cuida de mão, giz, modificadores ativos e das cartas do bot. Tudo mora em `MatchState.card_slots` e `modifiers`. Sem `CardSystem.setup`, a partida é a sinuca normal. O efeito na física passa por `ShotParams`.
- **Quando dá para jogar:** cartas de ajuda, só na sua vez e antes da tacada. As que atrapalham **a tacada** do inimigo (`CardEffect.can_react`), só enquanto alguém do outro time joga (pedido do dono); com `state.shot_running` ligado, pegam a próxima tacada dele. `state.one_screen` (lado a lado) é a exceção. Os bots usam as de ajuda em `CardSystem.bot_play` e as de atrapalhar em `bots_react`, no começo da vez do inimigo. Efeito que precisa de uma caçapa devolve `needs_pocket()` e recebe a escolha em `CardSystem.play(..., pocket)`; a tela é `ui/pocket_picker.gd`.
- **Tirar algo do inimigo** (Imposto do Giz, Mão Leve, Volta dos Mortos) é jogada da própria vez, porque beneficia quem joga (pedido do dono): herde de `TakeEffect`. O Escudo e o Espelho ainda seguram.
- **Caçapa aumentada** (Caçapas Gulosas, Mão de Mestre) só vale para as bolas de quem joga (`ShotParams.own_ids`, `own_capture`); a branca cai no tamanho normal (pedido do dono). A **Caçapa Gigante** tem dono por 3 tacadas dele: fica pintada com a cor dele (`TableView.OWNER_COLORS`), vale na tacada de todos (`always_on`) e só deixa entrar as bolas dele (`pocket_only`); outra na mesma caçapa troca de dono. As outras caçapas seguem normais.
- **Linhas da mira** (`ShotPreview`, `aim_flags` "guide"): 1 = amuleto, 2 = Mira Longa (tracejado até logo depois da batida), 3 = Mão de Mestre (fitas contínuas até tudo parar). As três usam a física de verdade. Confira com `tests/guide_check.gd`.
- **Mesa Torta e Mesa de Gelo não são mais cartas** (pedido do dono, 25/12/2026: "são realmente meio estranhas"): só as bolas especiais mexem na mesa. A Bola Torta (`SpecialBalls._tip`) tomba a mesa para o lado da caçapa em que ela caiu, por 1 segundo (`TILT_TICKS` e a volta do desenho), e todas as bolas escorregam, menos a branca; uma segunda na mesma tacada troca o lado, e a inclinação nunca soma (somada, passava do atrito e derrubava a mesa inteira); a 8 que faria alguém perder volta. As especiais só agem quando caem na caçapa, nunca na batida (pedido do dono, 25/12/2026). A Bola de Gelo congela por 2 tacadas com o efeito `ice_table`, que mora em `cards/table/`: efeito da mesa, sem dono, que ninguém joga nem ganha. No desenho, `TableView.tip` inclina a mesa inteira.
- **Desenhos no pano** (setas da Bola Torta, gelo, buraco): têm de se ler juntos, em todo cenário. Confira com `tests/table_fx_check.gd --map=`.
- **Mão Leve:** `random_enemy()` sorteia o inimigo; a escolha fica aberta em `card_slots[i]["stealing"]` até `CardSystem.steal`. No online só quem jogou recebe a mão daquele inimigo (`NetProtocol.pack_state`), responde com "steal", e o servidor escolhe depois de `STEAL_TIME`. A tela é `ui/steal_picker.gd`; confira com `tests/hand_check.gd`.
- **Em qual inimigo:** cartas com `CardEffect.needs_enemy()` recebem a escolha em `CardSystem.play(..., pocket, enemy)` (-1 = o próximo a jogar que servir). No 2v2 a tela é `ui/enemy_picker.gd`.
- **Nomes na partida** (`ui/name_tags.gd`): a seta aponta para `ChibiCharacter.head_center()`. Mexeu em câmera, pose ou HUD: confira com `tests/tag_check.gd`.
- **Faixa da vez** (`ui/turn_banner.gd`): abre em `main.gd` `_announce_turn`, só quando muda quem joga. Anúncio de cartas espera a faixa sair (`Hud._cards_waiting`). Confira com `tests/turn_check.gd`.
- **Mão na tela** (`ui/hand_view.gd`): o mouse em cima mostra o balão e um clique joga; no toque são dois. A área de clique usa o lugar de repouso das cartas, para elas não fugirem do mouse.
- **Aviso de jogada** (`ui/play_notice.gd`) e **animações** (`ui/card_flights.gd`): os dois leem `MatchState.last_play` (`by`, `to`, `on`, `how` = blocked/reflected/stolen, `hit`, `taken`, `extra`, `extra_on`, `count`), que no online vai em "card". `count` é o resultado (bolas que voltaram, giz tomado; -1 = não se aplica), contado por `PlayNotice.LANDED`: a carta devolvida pelo Espelho também diz no que deu. Efeito novo que tira carta preenche `taken`; o que pode não pegar em ninguém responde em `CardEffect.hits_enemy()`. Os textos saem de `PlayNotice.describe`, sempre do ponto de vista de quem olha. Nada aqui segura a partida nem o clique. Confira com `tests/play_check.gd` (e `--2v2`).
- **Efeitos ativos** (`ui/effects_panel.gd`): o que cada um conta sai de `ui/effect_info.gd`, com um texto para quem está com o efeito e outro para quem olha. Carta nova que deixa efeito: escreva os dois lá; sem isso aparece a descrição da carta, que fala com quem joga. O modificador guarda quem usou em `by`, só para a tela. Confira com `tests/effects_check.gd`.
- **Placar** (`ui/side_card.gd`, um por lado): sozinho ou em dupla; a barra de poder de cada um é `ui/power_strip.gd`. Só redesenha quando muda (peso na Web). Confira com `tests/board_check.gd`.
- **Embaralhar e sortear** usa `state.card_rng` (com seed), nunca `randf()`, para o servidor poder repetir.
- **Modos de jogo** (pedido do dono): só dois, **Normal** (sinuca pura, sem cartas) e **Caótico** (`CardPace.CHAOS`: carta em toda vez, barra de poder, bolas especiais). Quem decide é `cards_on` no perfil e no `MatchServer`: com cartas é sempre Caótico. A escolha aparece na partida rápida e na sala online; na Jornada e na história não há escolha, é sempre Caótico. Não criar ritmos do meio.
- **Tacada de ouro** (`simulation/golden_shot.gd`, pedido do dono, nos dois modos): a 8 que cai antes da hora abre uma votação entre acabar (vence o outro lado) e uma disputa em que todos jogam a mesma jogada, só com a branca e a 8, sem cartas. Se o outro lado ganha a disputa, a partida é dele; se ganha quem derrubou a 8, o jogo volta de onde estava (`golden.saved`: bolas, cartas, giz e poder; a 8 volta para a mesa e a vez é do outro lado). Empate na disputa, vota de novo; empate nos votos ou voto que não veio, tacada de ouro. O estado mora em `MatchState.golden`; no online quem conta é o `MatchServer` (`Step.VOTE`), no aparelho o `_run_local_vote`. Tela: `ui/golden_vote.gd`; confira com `tests/golden_check.gd`.
- **Deck** (`cards/deck.gd`, pedido do dono): cada um joga com 5 ou 6 cartas diferentes que escolheu (`MIN_SIZE`, `MAX_SIZE`; bots com 5), no máximo 1 lendária, só com o que liberou na história, também no online. Todos começam com `Deck.BASE`. Quem libera o quê está em `"cards"` de cada confronto (`Story.cards_at`, `card_owner`); carta nova precisa entrar em algum confronto, e um teste confere. O deck nunca é completado sozinho: com menos de 5 a pessoa não joga com cartas (`Hud.deck_ready`, `MatchServer.open_decks`); no modo Normal não precisa. Adversários usam as cartas que liberam (`Story.rival_deck`) e bots de partida rápida, um deck sorteado do que a pessoa já tem. Quem hospeda a sala limpa o deck que chega (`_set_deck`), pelo "story" do "hello". **No online, até a 1.0, tudo está liberado** (pedido do dono): `Unlocks.online_open`. Enquanto a chave está ligada, o online tem deck e poder próprios (`PlayerProfile.deck_in`, `power_in`, sempre com `online`), e o "story" do "hello" diz que a história acabou, para quem hospeda em versão antiga aceitar. O Solo, com o Campeonato, segue a história. **"Usar o mesmo deck nos dois modos"** (pedido do dono): `PlayerProfile.one_deck` troca os dois por um terceiro (`shared_deck`, `shared_power`), só com o que a história liberou; os outros ficam guardados. Por isso, leia sempre por `deck_in`/`power_in`, nunca `profile.deck` ou `profile.power`. Tela: `ui/deck_screen.gd` (à esquerda o deck, à direita só as que não estão nele, sempre com o `CardView` inteiro, nunca só o desenho; nada de `z_index` nas etiquetas, que passariam na frente das janelas de cima); o aviso das cartas novas é `StoryMap._show_news`.
- **Os inimigos usam o deck todo** (pedido do dono: "um pouco mais injusto"): `cards/rival_plan.gd`, ligado pelo perk "plan" só para inimigos na história e no Solo. A carta que falta aparece na mão com o giz dela, a mais forte primeiro. Quem joga, o parceiro e os bots de sala online não têm.
- **Peso das telas com muitas cartas:** cada `draw_polygon`, `draw_circle` ou linha vira uma chamada à placa de vídeo em todo quadro, mesmo parada, e isso derruba os fps no navegador. Nas cartas e no poder, use `ui/poly_brush.gd`, que junta tudo numa malha. Janela que cobre a tela põe `ui/still_backdrop.gd` atrás, que tira uma foto e desliga o 3D (desligue sempre por `StillBackdrop.hold_3d`, nunca direto em `disable_3d`).
- **O deck gira** em `CardSystem`: 3 cartas na primeira mão; a usada descansa até o fim da tacada (`resting`) e volta a poder sair; a roubada volta para o dono depois de usada (`put_away`, `borrowed`).
- **Lendárias:** só para quem pôs uma no deck, e ainda muito raras de cair na mão (pedido do dono): ficam em `legends`, fora do baralho, com a chance de `pace.legendary` em cada carta comprada. Só saem depois de `pace.legendary_after` rodadas completas (`CardSystem.legends_out`), também para os inimigos do `RivalPlan`. Usada, não volta na partida. **Quem está perdendo tem mais sorte** (pedido do dono): por bola de desvantagem (`CardSystem.behind`) sobem a chance da lendária, a de vir a mais rara do baralho e a velocidade da barra. Arte de carta e de poder: sempre pedir ao dono, que desenha todas. O contorno e o brilho delas são `ui/legendary_frame.gd` (só polígonos, sem shader), usado por `CardView` e pela mão do parceiro.
- **Sorteio nas regras:** sempre por `state.card_rng`, nunca `randf()`, para o online dar o mesmo resultado.
- **O poder é a "ultimate" de cada um** (pedido do dono): `ui/power_meter.gd` (botão), `ui/power_emblem.gd` (o escudo com o anel) e `ui/power_scene.gd` (as faixas de "pronto" e de "usou", no lugar do `PlayNotice`). As cores saem de `CuePowerFx.LOOKS`.
- **Giz e cartas** (pedido do dono: quase sempre dar para jogar uma; lendária continua cara): `CardSystem.begin_turn` dá uma carta jogável a quem não tem nenhuma, e `pace.chalk_per_hit` paga quem emenda tacadas. Toda partida começa com 3 cartas, nunca de mão cheia, e a primeira vez de cada um não compra carta. **As raridades abrem por ato**: o Ato 1 só libera comuns e raras. O fecho de um ato (`outro`) é contado uma vez, depois da festa e do poder novo.
- **Barra de poder:** enche mais rápido para quem erra, sofre ataque ou está atrás. Os poderes são do mesmo tipo das cartas; veja `CardLibrary.power_ids()`. Todos começam com o primeiro e ganham os outros na história (pedido do dono: vale já, também com amigos no online, ao contrário dos mapas; a regra é `Story.powers_at`, e o `MatchServer` confere pelo "story" do "hello"; bot de partida rápida só usa os que alguém ali já tem). Telas: `ui/power_meter.gd` e `ui/power_picker.gd`. No 3D, `game/cue_power_fx.gd` dá ao taco de cada um o efeito do poder dele só com a barra cheia (`LOOKS`, um shader com 5 desenhos; no taco carregado e no da mesa), ligado em `main.gd` `_update_cue_power`; confira com `tests/power_cue_check.gd`.
- **Escolher na mesa** (caçapa, bolas): herde de `ui/table_picker.gd`.
- **Defesas** (`GuardEffect`, pedido do dono): Escudo e Espelho, só uma por vez, com prazo em rodadas, e em segredo. O outro time não pode saber de nada até a defesa agir: tudo o que vai para a tela ou para a rede passa por `CardSystem.is_secret`, `seen_plays`, `seen_hand` e `seen_chalk`. Aviso, som ou contagem nova de carta precisa passar por ali também. A sua defesa aparece só no selo em cima do giz (`HandView.set_guard`), nunca também no painel de efeitos; no painel fica só a do parceiro. Além do selo, a tela inteira de quem está protegido ganha uma moldura (`ui/guard_border.gd`, pedido do dono), azul no Escudo e lilás no Espelho; o inimigo nunca vê. O Escudo fica com o giz que a carta bloqueada custou.
- **Vender carta** (`CardSystem.sell`, pedido do dono): na própria vez, rende o giz que ela custa. A vendida descansa como a usada, para não render giz sem fim.
- **Bolas especiais** (`SpecialBalls`, pedido do dono): no máximo 2 por partida, um par do mesmo tipo, uma lisa e uma listrada, e sem dono, mesmo depois de usado o poder (`MatchState.ownerless`). Para saber de quem é uma bola na partida, use `state.owner_group(id)`, `own_count()` e `own_targets()`, e não `group_of`, que só diz se ela é lisa ou listrada.
- **Reforma das cartas** (pedido do dono, 24/12/2026): cada carta e cada poder tem que responder o que faz (uma frase), por que usar (vantagem concreta) e por que tem essa raridade. **Ajuda nunca prejudica quem usa, atrapalhar nunca ajuda o inimigo, nenhuma é versão de outra, e um poder vale mais que uma carta.** São 31 cartas e 6 poderes: não aumentar sem ele pedir. No texto, "encaçapa", e não "derruba", e diga de quem é a bola.
- **Quanto dura:** `CardEffect.shots` conta tacadas; `turns` (com `shots = -1`) conta vezes inteiras de quem está com o efeito e fica em `mod["data"]["turns"]`. Jogado com as bolas dele rolando, a vez que está acabando não conta (`"late"`).
- **Escolhas ao jogar:** `needs_pocket` (`PocketPicker`), `needs_balls` com `ball_ok` e `pair_ok` (`BallPicker`). A Carta na Manga usa o caminho da Mão Leve (`stealing` = a própria pessoa, `CardSystem.steal_options`); o resto do baralho só vai pela rede para o dono dele, em ordem de nome.
- **Corte do Samurai** (pedido do dono): na física a bola já caiu; na tela ela sobe, a espada desce cortando na direção da caçapa em que ela vai cair (pedido do dono; nada de golpe de lado) e ela voa (`TableView.slice`, evento "slash"), com a mesa em câmera lenta até ela entrar. **Volta dos Mortos** e a bola devolvida pela **Maldição** saem do pano como zumbis (`TableView.rise`). Confira com `tests/reform_check.gd`.
- **Força das cartas** (pedido do dono: comum fraca, lendária forte): cada lendária deve valer bem mais que qualquer comum. As que puxam ou derrubam bolas só mexem com as de quem jogou: valendo para os dois lados, elas não ajudavam ninguém. Use `state.own_targets()`, sem a 8 e sem as que não têm dono (com a mesa aberta, valem todas), e nunca `legal_targets()`. O Corte do Samurai vale na 8 quando só falta ela (pedido do dono). `can_play` falso pede um `why_not` que explique o motivo. Carta nova: compare jogando a mesma mesa com e sem ela, com bots.
- **Balão da bola** (`ui/ball_balloon.gd`): mouse em cima, ou toque rápido no celular, mostra qual é a bola. Os textos saem de `BallBalloon.info`, e os das especiais de `SpecialBalls`. Bola especial nova: preencha `KINDS`, `TITLES`, `ABOUT`, `TableView.SPECIAL_COLORS` e `SPECIAL_KINDS` (o desenho dela no `game/ball.gdshader`, que também desenha o pavio da Bola Explosiva, para a partida não compilar shader novo). Confira de perto com `tests/special_balls_check.gd`. Especial que já usou o poder continua sem dono e com a mesma cara (`set_specials(specials, ownerless)`). Não há anel no pano em volta das especiais (pedido do dono). Efeito de carta na mesa: confira com `tests/card_fx_check.gd` (a Caçapa Gigante é a boca de `TableView._make_mouth`, o Meteoro é `show_meteor` e `drop_meteor`, o Buraco Negro ganha `_show_hole_fx`, a Chuva de Brancas o `_beam`; as cartas sem física na mesa, como Volta dos Mortos, Troca de Destino, Parar o Tempo e Baralho Maluco, passam por `main.gd` `_card_table_fx`). Carta de outra pessoa (inclusive as do bot no começo da vez, `_hold_plays`) segura o efeito e as mudanças na mesa até o aviso sair (`_hold_fx`, `_release_held_fx`, `Hud.is_telling`); o bot local espera `_fx_pending` e o do `MatchServer` ganha `BOT_SHOW` por carta. Confira com `tests/enemy_fx_check.gd` (`--2v2`, `--online`). Material novo de efeito entra no `ShaderWarmup`. Na branca e nas caçapas (Turbo, Bola Chiclete, Bola Fantasma, Ímã): `TableView.set_cue_fx`, com a lista de `main.gd` `_cue_card_fx`. Confira com `tests/ball_check.gd`.
- **História** (`story/story.gd`): só dados, com os 5 atos, os confrontos e as falas do dono, sem mudar o texto dele (as de derrota, "lose", e a chegada, "intro", são nossas). `Story.OPEN_ACTS` diz quantos atos dá para jogar; cada ato só entra no mapa quando a pessoa zera o anterior, sem nem dar para arrastar até ele (`StoryMap._acts`, pedido do dono), e o "Em breve" só depois do último. Para abrir um ato: desenho 16:9 em `assets/story/act_<n>.png` (importar com perda e mipmaps), `spots` (chegada + um lugar por confronto), `zoom` (tamanho dos bonecos naquele desenho), `known`, `intro`, as falas `lose` e um cenário em `MapCatalog.STORY_MAPS` (esses não aparecem na Sala de Jogo). Mapa em `ui/story_map.gd`, conversa em `ui/dialogue_box.gd`, progresso em `PlayerProfile.story_step`, sempre na ordem, mesmo com `Unlocks.all_open`. A aparência de cada um sai de `Story.look_of`; `assets/story/<id>.png` troca o boneco da conversa por um desenho. Confira com `tests/story_check.gd`, que joga tudo do começo ao "Em breve".
- **Campanhas** (`run/campaign.gd`): só dados, com os capítulos da Jornada (nome, mapa, bolas de cada partida; a última é a do chefe). A história não usa isso: fica em `story/story.gd`.
- **Jornada (fora do menu desde o torneio, a pedido do dono; o código, os amuletos e as artes ficam guardados):** `run/run_state.gd` é o estado (vidas, fichas, loja, prêmios; os atos vêm de `Campaign`), salvo em `user://run.json`. Adversários em `run/opponents.gd` e amuletos em `run/amulets.gd`. A tela é `ui/run_screen.gd`.
- **Desbloqueios:** `Unlocks.all_open` (`profile/unlocks.gd`) deixa os mapas liberados para todos até a 1.0, a pedido do dono. Na 1.0, trocar para `false`. Tudo que travar por nível ou moeda precisa olhar essa chave. As cartas do deck e os poderes não olham essa chave: saem da história.
- **Loja** (`shop/shop_catalog.gd`, pedido do dono): só cosméticos, nada que dê vantagem. Cada item tem um dono (id de `Story.PEOPLE`) e abre quando o confronto dele é vencido, mesmo com `Unlocks.all_open`; os de um ato fechado não aparecem. Tacos em `game/cue_models.gd` (dados + `cue_skin.gdshader`; a mesa, o personagem e a loja usam o mesmo modelo), mesas em `game/table_skins.gd` (`TableView.dress`, desenhos no `felt.gdshader`, sempre discretos), peças no `CharacterKit` com o mesmo id. Peça fora do catálogo é livre, então peça nova de adversário entra nele junto com o kit, mesmo de ato fechado (`ShopTests.free_parts` cobra). O que está em uso mora em `outfit` ("cue" e "table" também), então viaja pelo online; o comprado em `PlayerProfile.owned_items`. Mesa: sozinho vale a sua; na história, a do adversário (`Story.table_of`, pedido do dono; a final em dupla usa a de quem tiver); no online, a de quem criou a sala. Telas: `ui/shop_screen.gd`, `shop_preview.gd`, `shop_thumbs.gd`. Ao abrir um ato, ponha taco, mesa e peças de cada adversário no catálogo. Confira com `tests/shop_check.gd` e `tests/table_fx_check.gd --mesa=`.
- **Perfil e estatísticas** (pedido do dono): o card do nome no menu abre `ui/profile_screen.gd`. A conta fica em `profile/player_stats.gd` (puro, salvo no perfil, seção "stats"), avisada pelo `main.gd` no trecho "estatísticas do perfil"; só vale partida em que a pessoa joga, sair no meio conta como derrota e nada vai para a rede. Modo novo: ponha em `_stats_mode`. Confira com `tests/profile_check.gd`.
- **Reputação, conquistas e títulos** (pedido do dono): a reputação (`profile/reputation.gd`) sobe vencendo na história, sai de `story_step` e de "story_replays", e cada nível dá um título; cada conquista (`profile/achievements.gd`) dá outro. `profile/titles.gd` junta os dois: sem escolha, vale o título da reputação, que sobe sozinho. Nada disso dá vantagem nem moedas. Nome ou texto que cite um ato ainda não alcançado fica em segredo (`Achievements.is_secret`), e os da reputação não citam lugar. `main.gd` `_check_awards` entrega ao abrir o jogo, no fim da partida e ao desistir; o aviso é `ui/award_notice.gd`. No online vai só o id do título, no "hello", e aparece na sala. Ao abrir um ato, ponha a conquista dele e níveis novos no fim da lista. Nunca mude um id que já foi ao ar. Confira com `tests/profile_check.gd` (`--so=historia`).
- **Moedas:** a arte oficial é `assets/ui/icons/coin.png` (`GameIcon` "coins", sempre com `Color.WHITE`). Texto que fala em ganhar ou gastar moedas usa `ui/coin_text.gd`, que desenha a moeda antes de cada "N moedas". As fichas da Jornada são outra coisa e não usam essa arte.
- **Mapas:** `game/maps/map_catalog.gd` lista nome, nível, preço, pano, luz e névoa. Cada cenário herda de `RoomView` e sobrescreve `_build`.
- **Telas:** `ui/ui_kit.gd` tem os botões, painéis e textos comuns. `tests/screenshot.gd` abre o jogo e salva um print de cada tela em `user://`, sem mexer no progresso salvo.

- **Juntou câmera e cartas:** com `_picking >= 0` (escolha de caçapa) a vista de cima manda; `_aim_top` é a vista de cima na sua vez, onde dá para jogar cartas, mas não mirar.

## Online (como está hoje)

- **Quem cria a sala roda o `MatchServer`** no próprio aparelho; o servidor de salas só entrega as mensagens e carimba quem mandou. É grátis e serve para jogar com amigos, mas não impede trapaça de quem criou a sala. O `MatchServer` é puro: dá para rodar num servidor Godot headless depois, sem mexer nas regras.
- O dono da sala também é um cliente: no `main.gd` tudo passa por `_online.send` e pelas mensagens "start", "turn", "aim", "card", "shot" e "result", iguais para todos. Use `_is_local(i)` para saber se quem joga está neste aparelho.
- A mão dos inimigos nunca é enviada (vai só a quantidade); no 2v2 a do parceiro vai, e aparece em `ui/partner_hand.gd` (o mesmo `CardView` e o mesmo balão da sua mão, só para olhar). Mudou mensagem, regra ou física: suba `NetProtocol.VERSION`.
- O endereço fica em `project.godot` → `network/room_server` (vazio = online desligado). O servidor publicado é `wss://baianinho-salas.baianinho-salas.workers.dev`; mudou `server/relay`, rode `npx wrangler deploy` lá dentro.
- **Limite grátis:** 100 mil pedidos por dia, zera às 00:00 UTC (21h de Brasília); cada 20 mensagens recebidas contam 1, enviar é grátis. O `RoomClient` junta num envio só o que sai no mesmo quadro (`{"m": [...]}`), a mira vai 4 vezes por segundo e só se mudou, e a reconexão espera cada vez mais. O `Meter` soma o gasto e, em 85 mil, só recusa salas novas (`daily_limit` com `back_at`); o jogo mostra a hora da volta. Não mande nada por quadro.
- Para ver o aviso: `npx wrangler dev --port 8798 --var DAILY_BUDGET:0` e `tests/online_check.gd` com `--limit`.
- Testes: `tests/net_tests.gd` (sem rede, dentro do run_tests) e `tests/online_check.gd` (jogos de verdade pelo servidor local). Para rodar os testes em partes: `-- --only=online` ou `-- --skip=online`.
- Nome e personagem mudam na sala pela mensagem "profile" (só no lobby). Na Web com toque o teclado não abre no `LineEdit`: o nome vem de um `prompt` do navegador.
- **Tela atrasada:** `MatchServer` guarda a mesa de antes da tacada e, para quem volta com as bolas rolando, manda "start" com `rolling` e a "shot" de novo. Uma tacada nunca é cortada (`_on_online_start`, `_shown_shot`); com o resultado esperando, a física anda 3x (`CATCH_UP_SPEED`). `OnlineSession.problem()` e `_sync_text()` dizem o que o `ui/sync_overlay.gd` mostra. Confira com `tests/online_check.gd` e `--freeze=7`: "VISTAS" tem de dar todas.
- **Sinal de vida:** quem criou a sala manda "beat" para cada pessoa que ficou `BEAT_EVERY` sem receber nada (conta por pessoa: quem mira não recebe a própria mira). Confira com 3 jogos no `tests/online_check.gd` e `--slow=16`.
- **Versão nova:** `net/update_check.gd` lê o `version.json` do site (`{version, protocol, apk, files}`, criado por `tools/web_warmup/build.mjs`; nunca pelo servidor de salas) enquanto a pessoa está no menu ou na sala, e `ui/update_notice.gd` mostra o aviso. Na Web, `update.js` baixa tudo de novo antes de recarregar e guarda o `OnlineSession.ticket()`: o servidor de salas devolve o lugar por 90 s, até de quem criou, que refaz a sala e manda `who`. No Android o botão abre o endereço `apk`; no PC, a página de downloads.
- **Clique para jogar:** `tools/web_warmup/play.js` segura o som até o clique (o navegador só deixa tocar depois dele); o jogo já abre pronto por trás do botão.
- **Aba escondida:** `tools/web_warmup/keepalive.js` faz o jogo andar por um Worker enquanto a sala está aberta. No celular o sistema congela tudo; na volta o jogo pede a partida de novo.
- O jogo online não pausa: o menu de pausa abre, mas a partida segue.

## App Android

- O PC joga no navegador e o celular pelo app (pedido do dono). O `.apk` sai no job `android` do `builds.yml`, sem Gradle, junto com cada tag. Link fixo: `NetConfig.APP_DOWNLOAD`; o `version.json` do site diz a versão no ar (`tools/app_version.sh`).
- **Nunca mude** o `package/unique_name` (`com.ocrazyoff.tacotorto`) nem a chave de assinatura: o app deixaria de atualizar por cima e o progresso se perderia. A chave é criada por `tools/android_key.ps1` e mora no PC do dono e nos segredos do GitHub, nunca no repositório.
- **O app sai com toda versão** (pedido do dono, 26/12/2026: ele se atualiza pelo botão, sem reinstalar). Antes de lançar, `tools/app_pack.sh base` tem de dar o mesmo código da versão instalada, senão o botão baixa o app inteiro; o teste curto é a parte `chegar`, com `-f anterior=` na versão que está nos celulares.
- **Botão Atualizar:** o app baixa só o jogo (`TacoTorto-X.Y.Z.pck`, uns 22 MB), confere e reabre. `boot/boot.tscn` é a primeira cena no Android (`run/main_scene.android`): `boot/app_pack.gd` confere a assinatura e carrega o pacote por cima do jogo do `.apk`. Se ele não chegar ao menu, volta sozinho para o último que funcionou.
- O pacote é assinado no `builds.yml` com a mesma chave do `.apk` (`tools/app_pack.sh`) e vai no `version.json` ("pack"). Ele só serve para o `.apk` com o mesmo `BASE`, um código tirado da versão da Godot, do `project.godot` (menos a versão), das opções do Android, do ícone e da pasta `boot/`. Mudou algum deles: o botão baixa o `.apk` inteiro e abre a instalação do Android. Por isso, só mexa nesses arquivos quando precisar.
- Nada em `boot/` pode usar classes do jogo: elas ficariam presas na versão do `.apk`. Uma configuração nova no `project.godot` também só chega com `.apk` novo.
- Testar sem publicar: `gh workflow run builds.yml --ref <branch> -f emulador=true` abre o app num Android simulado e entra numa sala de verdade (`tools/android_test.sh`); os prints ficam no artefato `android-teste`.
- Ícone: `assets/app_icon/`, refeito por `tools/app_icon.gd` a partir do desenho do dono.
- `NetConfig.is_app()` separa o que é só do app. `Hud._fit_phone` afasta os controles do furo da câmera.

## Salas e convites

- **Tela do menu** (`ui/main_menu.gd`, pedido do dono: nada de empilhar tudo embaixo da logo): perfil e moedas nos cantos de cima, com configurações e sair em ícones; Meu deck, Personalizar e Loja à esquerda; logo e Jogar à direita; o meio é do personagem. Os lugares dos bonecos ficam em `main.gd` `_build_lobby_characters`. Confira com `tests/menu_check.gd`.
- **Menu** (pedido do dono): só **Solo** e **Online**. No Solo, a história em destaque e embaixo só três opções, 1v1 com IA, 2v2 com IA e Campeonato (`Hud.SOLO_MODES`, montadas em `Hud.open_room`). `local_2p` continua no código só para os testes.
- **Campeonato do Solo:** é o mesmo torneio, com `OnlineSession.open_solo`: o `MatchServer` roda no aparelho e nada vai para a rede (`solo` = sem relógio na vez, pausa de verdade, cartas do nível da pessoa). Confira com `tests/solo_check.gd`.
- **Torneio** (`net/cup.gd` é a chave, só dados; `net/cup_server.gd` roda as mesas): mata-mata de 4 ou 8 numa sala só. A sala fica em `Step.CUP` e cada confronto é um `MatchServer` filho (`in_cup`). As mesas da fase correm ao mesmo tempo; quem não joga está em `seats` mas não em `slots`, recebe `you = -1` e só assiste (`_is_spectator()` no `main.gd`). Bot contra bot é sorteado na hora. A tela é `ui/cup_view.gd`.
- **Tamanho da partida:** `MatchServer.balls` (3, 5 ou 7), vai no "room" e no "start" e vira `MatchState.per_group`.
- O bot do `MatchServer` escolhe a tacada aos poucos (`BotPlayer.Plan`), porque a partida roda no aparelho de quem criou a sala.
- O servidor de salas aceita 8 (`MAX_SEATS`); quem limita a 4 na partida comum é o `MatchServer`.
- Teste com vários jogos: `tests/online_check.gd` com `--cup=4`, `--leave=N`, `--drop=N`.

- Código de sala com 4 a 5 caracteres, sem os ambíguos (0/O, 1/I).
- Link de convite no formato `https://<domínio>/?sala=CODIGO`. Na Web, abrir o link entra direto na sala. Nos apps, a pessoa digita o código.
- Ordem de turnos no 2v2: A1 → B1 → A2 → B2.
- Um bot pode ocupar uma vaga vazia.

## Bots

O bot escolhe a melhor combinação de bola e caçapa, calcula o ângulo e a força e aplica um **erro proporcional à dificuldade** (fácil, médio, difícil). Ele usa a mesma simulação para testar algumas tacadas candidatas antes de jogar.

## Convenções de código

- GDScript com tipagem estática (`var x: int`, `func f() -> void`).
- Arquivos e pastas em `snake_case`, classes em `PascalCase` (`class_name`).
- Sinais para comunicação entre sistemas. Nada de `get_node` com caminhos longos entre partes distantes.
- Constantes de gameplay (atrito, raio da bola, tamanho da mesa) num único lugar: `simulation/constants.gd`.
- Toda mudança na simulação ou nas regras vem com teste em `tests/`.

## Git

- Uma branch por funcionalidade (`feat/fisica-2d`, `feat/salas`, `fix/falta-bola-branca`).
- Commits pequenos e descritivos, em português. Faça um commit sempre que algo funcionar.
- Nunca commitar `.godot/`, builds, exports ou segredos.
- Assets binários (`.glb`, `.png`, `.wav`, `.ogg`) passam pelo Git LFS.

## Roadmap

- [x] **Fase 1 — Tacada local** (v0.1.0): mesa 3D simples, física 2D, mira por mouse/touch, bolas encaçapando.
- [x] **Fase 2 — Regras** (v0.1.0, simplificadas): turnos, faltas, bola branca, vitória (sinuca de bola 8 como base).
- [ ] **Fase 3 — Online x1:** salas com código e partida com cartas prontas; falta colocar o servidor de salas no ar e testar entre redes diferentes.
- [x] **Fase 4 — Bots:** modo solo e bot ocupando vaga na sala.
- [x] **Fase 5 — Cartas** (feita antes do online, a pedido do dono): 13 cartas, mão na HUD e modo Jornada.
- [ ] **Fase 6 — 2v2, visual e progressão.**
- [ ] **Fase 7 — Builds automáticos:** GitHub Actions exportando Windows, Linux, Android e Web.

**Não começar uma fase antes da anterior estar funcionando e testada.**

## Ideias de cartas iniciais

- **Mira longa:** mostra a trajetória completa da tacada.
- **Bola explosiva:** ao colidir, empurra as bolas próximas.
- **Caçapa bloqueada:** fecha uma caçapa do adversário por um turno.
- **Mesa de gelo:** o atrito cai drasticamente por uma rodada.
- **Tacada dupla:** o jogador joga de novo após esta tacada.

## Como trabalhar neste projeto

- Antes de uma mudança grande, explique o plano em poucas linhas.
- Prefira passos pequenos que dê para testar rodando o jogo.
- Quando adicionar algo que precisa de configuração no editor da Godot (ex.: preset de exportação, Input Map), diga exatamente o que fazer.
- Mantenha este arquivo atualizado quando a arquitetura ou o roadmap mudarem.

## Jogabilidade definida pelo dono do projeto

- **Física da bola:** a bola desliza depois da tacada e depois rola; a batida bola-bola troca só a velocidade e o giro fica com cada bola (stop, puxe e siga). Efeito da tacada (`spin`) vai de -1 a 1 em x (lado) e y (altura).
- **Pulo:** a branca tem altura (`SimBall.z`, `vz`). `PhysicsStep.strike(..., elevation)` com o taco inclinado e força faz a branca pular; no ar ela não bate em bola parada no pano nem cai na caçapa (`C.MAX_ELEVATION`, `C.JUMP_FACTOR`). A intenção da tacada leva `elevation`.
- **Falta = branca na mão:** `MatchState.cue_free` fica ligado para quem joga em seguida; `place_cue` só aceita lugar livre (`SimTable.can_place`). Na tela, `ui/cue_placer.gd` e `_placing` no `main.gd`; no online, mensagem "place" e o lugar da branca vai junto na "shot".
- **Efeito no celular** (pedido do dono): tocar no efeito pequeno abre a bola grande no meio da tela (`ui/spin_window.gd`); com o mouse é direto na pequena. Confira com `tests/spin_check.gd`.
- **Sem linha guia por padrão.** Mira com o taco em volta da branca; a força sai só da barra Força (puxar e soltar dá a tacada), nunca de arrastar na tela, que só mira para os lados. A barra de mira (`ui/aim_slider.gd`, pedido do dono) faz o mesmo giro com ajuste fino; confira com `tests/hand_check.gd`. Na tacada a câmera não sobe nem desce: para olhar a mesa existe o botão do olho. A linha guia só aparece com carta.
- Cartas podem **ajudar** (você e aliados) ou **atrapalhar** (inimigos). Exemplos pedidos: ver o tracejado da bola, **taco invertido** no inimigo (a mira anda ao contrário), **"fechou um olho"** (inimigo perde metade da tela).
- Roguelike: ganha cartas jogando, sobe de **nível**, **personaliza o personagem**, desbloqueia **mapas**.
- Bots completam vagas: 1v1 sem ninguém → bot; 2v2 com 3 pessoas → um bot entra.
- Acessível: botões grandes, alto contraste, funciona com mouse, touch e teclado.

## Página de apresentação

- Fica em `site/` (com `.gdignore`, fora do jogo) e vai para `/sobre/` no site a cada tag: `node site/build.mjs <pasta>`. O jogo continua na raiz, onde o app busca o `version.json` e o `.apk`.
- A versão sai do `project.godot`, as novidades deste `CHANGELOG.md` e os textos das cartas de `cards/`. Ao lançar, ponha em `site/titulos.json` um nome curto para a versão, sem spoiler (sem ele, valem os primeiros destaques).
- Item do CHANGELOG que cita gente ou lugar depois do Ato 1 fica fechado como spoiler (`SPOILER` no `build.mjs`): ao abrir um ato, ponha os nomes novos lá.
- **Em todo lançamento, siga a skill `atualizar-site`** (pedido do dono: a página tem que estar sempre 100% em dia). `node site/conferir.mjs` diz o que ficou velho, e o GitHub Actions para a versão se ninguém reviu.
- Carta nova ou desenho novo: refaça as fotos com `site/capture/cards.gd`. As cenas do vídeo saem de `site/capture/scenes.gd` e a montagem de `site/capture/trailer.py`. O vídeo usa uma das músicas do dono (livres), baixa, junto com os efeitos.

## Versões

- Semver, sempre **0.x** até o dono mandar lançar a 1.0. Toda mudança entra no `CHANGELOG.md`.
- Versão do jogo em `project.godot` → `application/config/version`. Tag `v0.X.Y` dispara os builds e a Release no GitHub Actions.
- Testes: `Godot --headless --path . --script res://tests/run_tests.gd`.

## Direção de arte

- Referência oficial: `docs/concept/art_direction.png` (o dono do projeto adorou e quer seguir ao máximo). É a **visão da versão 1.0**: veja a skill `.claude/skills/visao-1-0` antes de mexer em visual, UI ou roadmap.
- Personagens chibi (cabeça grande), salão aconchegante com luz roxa/rosa de neon e luminária quente, mesa de madeira com pano verde.
- **Guia de design da UI:** `docs/concept/ui_guide.png` (do dono do projeto, 25/12/2026; substitui o `design_guide.pdf`). Tudo mora em `ui/ui_kit.gd`: não escreva cor, tamanho de letra nem moldura solta nas telas.
  - Letra: só Montserrat, nos tamanhos `DISPLAY` 48, `H1` 36, `H2` 24, `H3` 20, `BODY` 16, `SMALL` 14 e `CAPTION` 12.
  - Botões: laranja (`UiKit.primary`) = a ação principal, uma por tela; azul = outras ações; cinza = voltar, cancelar, sair.
  - Abas com `UiKit.tab`, opções com `UiKit.choice`, quadros com foto com `UiKit.tile` (escolhido = fio laranja, trancado = cinza com cadeado), título de janela com `UiKit.header`, avisos com `hud.toast(texto, "good" | "bad" | "info")`.
  - Vale só para a interface, não para os gráficos do jogo. Onde o guia contraria um pedido direto do dono, vale o pedido: layout A do menu, carta sempre em formato de carta, sem linha guia por padrão. Diamantes, ranking e amigos aparecem no desenho, mas não existem no jogo.
  - Mexeu na interface, rode `tests/ui_check.gd` (em 1280x720 e 1600x720): fotografa todas as telas em `user://ui_*.png` e acusa o que saiu da tela.
- Ilustrações: `assets/cards/<id>.png` e `assets/amulets/<id>.png` (fundo transparente), desenhadas por `CardView.art_view`; sem arquivo, vale o ícone de `ui/card_icon.gd`. Fotos dos mapas em `assets/ui/maps/`, refeitas com `tests/map_thumbs.gd` quando a mesa ou um mapa mudar.
- Pausa: `Hud.set_paused` emite `pause_changed` e o `main.gd` pausa a árvore. Código da partida que espera quadros usa `_next_frame()`, e timers usam `create_timer(t, false)`.
- Ícones: Material Symbols (Apache 2.0, cheios e arredondados) em `assets/ui/icons/`, desenhados por `ui/game_icon.gd`; créditos em `assets/ui/icons/CREDITS.md`.
- Personagens (`game/chibi_character.gd`): modelos prontos da Kenney "Mini Characters" (CC0, `assets/characters/mini/`), com o esqueleto e as animações do próprio `.glb`, escala 1,65 e contorno escuro. Na aba Personagens a pessoa escolhe um personagem da história (`PlayerProfile.hero`, liberado ao vencê-lo; só o taco e a mesa, `HERO_KEEPS`, são dela) ou "Montar", o montado de sempre (`character` + `outfit`, com Roupa e Cabeça numeradas, pedido do dono). O que vai para a partida e para o online sai de `worn_character()` e `worn_outfit()`, sem mudar o protocolo. Os 13 modelos de `game/character_presets.gd` continuam por trás, para o corpo montado e os bots. Chapéus que cobrem a cabeça (`CharacterKit.COVERING_HATS`) encostam em `SKULL_TOP` e achatam o cabelo acima dele (`_squash_hair`); confira com `tests/hat_check.gd`. Roupa e peças: `game/character_kit.gd` (os 13 têm o mesmo esqueleto de 7 ossos, e cada parte é rígida; peças vão presas num osso por `BoneAttachment3D`, a cor da roupa por `game/shaders/kit_recolor.gdshader`, skins por material). O perfil guarda `outfit` (sempre passe por `CharacterKit.sanitize`), que vai na "hello" e na "profile"; `CharacterKit.look_for` monta a aparência. Pele e cabelo trocam a cor mudando a célula do atlas `colormap.png` (`SKIN_TONES`, `HAIR_TONES`; `_analyze` acha a pele no rosto e o cabelo em cima da cabeça). Cabelo de dois tons vai junto (`_other_hair_tones`), e `HAIR_FIX` corrige as cabeças em que o de cima não é cabelo (o quepe do policial). Olhos, boca e tênis (`EYE_COLORS`, `MOUTH_COLORS`, `COLORS`) são regiões marcadas em `COLOR.a` (`REGION_*`), pintadas pelo `kit_recolor.gdshader`. O olho é o pedaço solto do rosto entre `EYES_BOTTOM` e `EYES_TOP` (`_feature_spans`); o tênis sai da altura do pé (`_shoe_cells`, `_foot_part`) e o solado (`REGION_SOLE`) fica branco; confira de perto com `tests/colors_check.gd --close=head` ou `--close=feet`; confira nas 13 com `tests/colors_check.gd`. Na aba Cores o boneco grande tira o chapéu (`Hud.preview_without`). As grades de Roupas usam as chaves "@body" e "@head" (nunca "body", que é o lugar da Barriga), e o clique passa por `Hud.tile_change`, testado em `ShopTests.inventory_taps`. Boné, gorro, faixa e coroa seguem o formato da cabeça (`_head_fit`, `_rounded_box`, `_round_ring`), e a faixa do Kenji cada lado do cabelo (`_head_sides`); faixas de cintura e cachecol, o tronco de cada corpo (`_torso_band`); capa, o manto `_drape`; pano dobrado, `_fold`. Nada de `BoxMesh` largo em volta do corpo ou da cabeça (pedido do dono); confira com `tests/hat_check.gd` (`--side`, `--top`, `--only=`, `--extra=`). Acessórios por lugar em `OUTFIT_SLOTS` (hat, face, neck, body, aura, skin). A cabeça é encolhida por `ChibiCharacter.HEAD_SCALE` (modificador `HeadSize`), e o que vai preso nela encolhe junto. Close de todos: `tests/kit_closeup.gd` (`-- --side` para de lado). Adversários da história com roupa própria: `"outfit"` em `Story.PEOPLE` (o `look_of` usa sempre o mesmo visual); confira com `tests/story_cast.gd` (corpo inteiro) e `tests/story_dialogue_check.gd` (conversa e mesa). Peça com `set_meta("upright")` fica sempre em pé e peça no lugar "hand" some na tacada. Vitrine: `tests/kit_preview.gd`; tela: `tests/outfit_check.gd`. O Personalizar é um inventário (`Hud._fill_inventory`, refeito ao abrir cada aba): as fotos saem do `ShopThumbs`, também para corpo e cabeça (`ShopStage.LOOK`), e só aparece o que é livre ou já vendido na loja (`_inventory_ids`). O boneco grande gira arrastando (`Portrait.drag_to_turn`). Óculos: as hastes ficam em `CharacterKit.TEMPLE_X`, na lateral do rosto; confira nas 13 cabeças com `tests/glasses_check.gd`. Créditos em `assets/characters/CREDITS.md`.
- Cenário (`game/room_view.gd`): móveis da KayKit Furniture Bits (CC0, escala 0,5 para os chibis), chão, parede, janela, feltro e madeira por shaders próprios em `game/shaders/`, spot quente com sombra sobre a mesa e neon roxo/rosa. Mesa e taco em `game/table_view.gd` (caçapas são buracos recortados no pano e na madeira com `Geometry2D`, tabelas em funil; bolas numeradas por uma textura gerada em `SubViewport`); efeitos de partida em `game/table_fx.gd` (só `CPUParticles3D`, roda na Web). Pós-processamento em `main.gd`: tonemap filmic, glow, névoa e vinheta. Créditos em `assets/environment/CREDITS.md`.
- Áudio (`game/game_audio.gd`): só gravações de verdade em `.ogg` (Freesound CC0, Pool And Billiards SFX e Kenney), nada de som gerado por script (o dono achou os antigos estranhos). As misturas, os cortes e o volume saem de `tools/make_sfx.mjs`: som novo entra lá, nivelado com os outros. A música abaixa sozinha nos sons de `GameAudio.DUCKS`. Nos diálogos cada personagem tem a sua voz (pedido do dono): `"voice"` em `Story.PEOPLE` escolhe a gravação (`GameAudio.VOICES`, de `tools/make_voices.mjs`), o tom e o ritmo, e cada vogal do texto toca a mesma vogal; você e a narração usam a marimba. Confira com `tests/voice_check.gd`. São tocados com variações sorteadas sem repetir e volume/timbre pela força da batida. Músicas do dono em `assets/audio/music/songs/` (lista `GameAudio.SONGS`), em sequência; na partida, mais baixas e com o burburinho do salão. No site elas ficam fora do `.pck` e são baixadas depois que o jogo abre. Para trocar um som, substitua o arquivo em `assets/audio/` e registre em `assets/audio/CREDITS.md`.
- Efeito com shader novo que não aparece no lobby entra em `game/shader_warmup.gd`, para o site já deixá-lo pronto no carregamento. A barra de mira nunca pode tapar a branca: confira com `tests/slider_check.gd` depois de mexer na câmera da tacada.
- Pose de tacada: o personagem fica fora da mesa, de lado (girado para a direita), com o taco passando à direita do ombro direito; o tronco inclina (`SHOT_TWIST`, bem de lado, para a mão de apoio alcançar a linha do taco na frente) e cada braço (um osso só) aponta para o ponto do taco que a mão alcança: a mão da frente apoia e a de trás segura o cabo. Fora da vez, cada um carrega o próprio taco em pé; o taco da mesa só aparece quando quem vai jogar chega no lugar. Bola longe da borda: o taco ganha um prolongador. A câmera da sua tacada é em primeira pessoa, centralizada no taco, e o seu personagem some enquanto você mira. Quem tapa a mesa fica meio transparente aos poucos (`ChibiCharacter.update_fade`, chamado por `main.gd` `_hide_blocking_characters`): a Compatibility não tem `GeometryInstance3D.transparency` nem alpha hash, então cada peça troca por cópias misturadas, com um passe que grava antes a profundidade do boneco inteiro (`_with_depth`, `GHOST_PRIORITY`; sem ele as peças trocavam de ordem e o boneco piscava), e os shaders dos bonecos marcam a linha `// GHOST` para `ChibiCharacter.ghost_shader`. Shader novo de boneco precisa dessa linha e do `uniform float ghost`. Confira com `tests/fade_check.gd`. Na sua vez o botão de câmera alterna para a vista de cima (só olhar). Os braços passam por `ChibiCharacter.TableAvoid`, que os mantém fora da mesa em qualquer animação; confira com `tests/arm_check.gd` e a câmera com `tests/camera_check.gd`.
- **Abertura do site:** a Godot compila os shaders um por um e travava a primeira visita por uns 40 s. `tools/web_warmup/build.mjs` roda na build, anota os shaders usados no lobby e em cada cenário (o jogo passeia por eles com `game/map_tour.gd`, ligado só nessa montagem) e o `warmup.js` compila todos juntos antes de o jogo abrir. Se a Godot mudar o `index.html` ou o `index.js`, a build falha ali com o motivo.
- Só assets 100% gratuitos (CC0 ou uso comercial livre), sempre com crédito e licença registrados.
