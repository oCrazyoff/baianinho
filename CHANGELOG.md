# Changelog

Todas as mudanças do jogo ficam registradas aqui.
O projeto segue [versionamento semântico](https://semver.org/lang/pt-BR/) e fica em **0.x** até o dono do projeto decidir lançar a 1.0.

- **0.MINOR.0**: funcionalidade nova (uma fase do roadmap, um sistema novo).
- **0.x.PATCH**: correção ou ajuste pequeno.

## [0.28.2] - 2026-12-26

### Adicionado
- **Página de apresentação do jogo** em `/sobre/`: vídeo com música, todas as cartas, modos, botões para jogar e baixar o app, e as novidades de cada versão.

## [0.28.1] - 2026-12-26

### Aplicativo do celular
- **O app volta a receber as versões novas junto com o site.** Quem tem a 0.20.0 toca em **Atualizar** quando o aviso aparecer: ele baixa só o jogo e reabre sozinho, com o progresso igual.

## [0.28.0] - 2026-12-26

### Mudado
- **Bolas especiais só funcionam quando caem na caçapa.** Encostar nelas não faz mais nada, nem na Bola Torta nem na de gelo.
- **Bola Torta:** a mesa tomba para o lado da caçapa em que ela caiu e volta em 1 segundo.
- As bolas especiais perderam a borda brilhante em volta.
- O protocolo do online subiu para 20.
- **Acessórios dos personagens da história refeitos:** a faixa do Kenji agora dá a volta na cabeça, com o nó e as pontas soltas atrás, em vez de uma placa reta. As faixas da cintura (Kenji, Ryuji, Mestre Kurosawa, a dupla Sterling), as golas (jaqueta do Tony e do Kenji), o pano no ombro do Seu Zé, o avental do Beto e o cachecol seguem o formato do corpo, sem quinas sobrando.
- **Capa da Aoi do Corvo:** fica só nas costas, com uma camada de penas atrás dos ombros e uma gola fina em volta do pescoço. A frente mostra a roupa dela.

### Corrigido
- As duas Bolas Tortas na mesma tacada somavam a força, nada mais parava e a mesa inteira caía. Agora a segunda só troca o lado do tombo.
- **Relógio da partida online:** não volta mais do zero quando a conexão cai e volta. Quem reabre o jogo no meio da partida também vê o tempo certo.

## [0.27.0] - 2026-12-25

### Visual novo da interface
- **Toda a interface segue um só guia de design:** as mesmas cores, a mesma letra (Montserrat), os mesmos tamanhos de texto, botões, cartões, abas, avisos e janelas em todas as telas. Os gráficos do jogo não mudaram.
- **Cor com significado:** laranja é a ação principal, azul as outras ações, cinza é voltar ou cancelar. O que está escolhido tem fio laranja e o que está trancado fica cinza com cadeado.
- **Menu:** os botões da esquerda têm o ícone e o nome lado a lado.
- **Avisos** com ícone e cor: verde deu certo, vermelho não deu, azul é só informação.

### Reputação, títulos e conquistas
- **Reputação:** sobe a cada vitória na história, mais ainda contra os chefes. Quem já venceu adversários começa com a reputação deles, e vencer de novo também soma um pouco.
- **Títulos:** cada nível de reputação dá um, e cada conquista também. O título aparece embaixo do nome no menu e na sala online. Sem escolher nenhum, ele acompanha a reputação.
- **23 conquistas**, com o progresso de cada uma. As de um ato que você ainda não alcançou ficam em segredo.
- O perfil ganhou as abas **Conquistas** e **Títulos**, e um aviso aparece no alto da tela quando você ganha algo novo.
- O protocolo do online subiu para 19.

### Adicionado
- **Bola Torta**, no lugar da Bola Bomba: na primeira batida forte, a mesa tomba para o lado em que ela sair, e as outras bolas escorregam para lá até o fim da tacada. A branca não escorrega, e a 8 que faria alguém perder volta para a mesa.

### Removido
- **Mesa de Gelo e Mesa Torta** não são mais cartas. Agora são só efeitos das bolas especiais. São 31 cartas; quem tinha uma delas no deck precisa escolher outra se ficar com menos de 5.

### Mudado
- **Mapa da história aos poucos:** cada lugar só aparece quando você zera o anterior. Antes dava para arrastar e ver todos os próximos. O "Em breve" também só aparece no fim.

### Corrigido
- **Corte do Samurai:** a espada corta na direção da caçapa em que a bola vai cair. Antes o golpe e o risco de luz iam para outro lado.

## [0.26.0] - 2026-12-24

### Cartas e poderes refeitos
Continuam 33 cartas e 6 poderes, com os mesmos nomes e desenhos. Carta de ajuda agora só ajuda quem jogou, e carta de atrapalhar só atrapalha o inimigo.

**Poderes**
- **Mão de Mestre** vale 3 tacadas, e as caçapas ficam maiores só para as suas bolas.
- **Corte do Samurai** vale 2 tacadas: a bola que a branca toca sobe, e uma espada rebate ela para a caçapa.
- **Redemoinho** leva cada bola sua até a boca de uma caçapa, e ela para ali. Antes encaçapava quase todas de uma vez.
- **Fogo do Inferno:** as 5 primeiras batidas explodem, as suas bolas voam para a caçapa e as do inimigo, para longe.
- **Maldição:** nas próximas 2 vezes do inimigo, a bola que ele encaçapar volta para a mesa, e a vez dele acaba.
- **Assalto** leva todas as cartas, todo o giz e a barra de poder do inimigo.

**Lendárias**
- **Caçapa Gigante** tem dono: por 3 tacadas suas ela fica com a sua cor, e só as suas bolas entram nela, também na vez do inimigo. Outra Caçapa Gigante no mesmo lugar troca de dono.
- **Buraco Negro** virou ataque: por 2 vezes do inimigo, puxa as bolas dele para o meio da mesa.
- **Meteoro** encaçapa a bola escolhida e as 2 suas mais perto, estejam onde estiverem.
- **Volta dos Mortos:** as bolas saem do pano como zumbis.
- **Parar o Tempo** custa 4 de giz. **Troca de Destino** só pode ser usada por quem está perdendo.

**Épicas e raras**
- **Juiz Comprado** (agora épica, 2 de giz): por 2 vezes do inimigo, se ele errar, é falta e você coloca a branca onde quiser.
- **Bola Fantasma** (2 de giz) dura até você perder a vez.
- **Ímã:** escolha uma bola sua, e a branca faz a curva sozinha até ela.
- **Tacada Dupla:** encaçapou uma bola sua, outra sua cai junto.
- **Mesa Torta:** você escolhe o lado, e só as suas bolas escorregam. **Mesa de Gelo:** por 3 tacadas, só as suas deslizam.
- **Bola Explosiva** (2 de giz) arma uma bola do inimigo: por 2 vezes dele, se ele tocar nela, ela explode e ele perde a vez.
- **Taco Invertido:** a mira do inimigo anda ao contrário.
- **Carta na Manga** mostra o resto do seu baralho para você escolher uma. **Troca-Troca** (agora rara, 1 de giz) troca uma bola sua com uma do inimigo. **Caçapas Gulosas** só valem para as suas bolas. **Imposto do Giz** tira até 3.

**Comuns**
- **Turbo** enche 25% da sua barra de poder. **Escudo de Giz** também fica com o giz da carta que bloqueou. **Caçapa Fechada** dura até o inimigo perder a vez. **Mão Tremendo**, **Soluço** e **Bola Chiclete** ficaram um pouco mais fortes.

### Adicionado
- **Moldura de proteção:** com o Escudo de Giz ou o Espelho ligado, uma borda brilha em volta da tela inteira. Só você vê.

## [0.25.0] - 2026-12-24

### Adicionado
- **O aviso conta o resultado:** quando o Espelho devolve uma carta, a segunda linha diz o que aconteceu ("2 bolas de Caio voltaram para a mesa"). O mesmo vale para a Volta dos Mortos e o Imposto do Giz jogados normalmente.
- **Bola que volta acende no placar** por alguns segundos.
- "Não adianta usar agora" agora diz o motivo de cada carta e poder.

### Mudado
- **Só 2 bolas especiais por partida**, uma lisa e uma listrada do mesmo tipo. Antes a partida de 7 tinha 4.
- **O fundo da mesa fica livre na hora de mirar.** O aviso "Sua vez" aparece quando a vez começa e, com você na mira, sai de cima da mesa: o seu cartão no placar fica aceso e mostra o seu grupo (Lisas, Listradas ou Mesa aberta).
- **A barra da mira desceu** para perto das cartas e desce até a madeira quando a mão está vazia ou escondida. O selo "Protegido!" abre espaço para ela.
- **O seu poder não cobre mais a quina da mesa na vista de cima:** nela, ele vira só o escudo, com quanto falta para encher (ou USAR) embaixo.
- **Corte do Samurai vale na 8** quando só falta ela, para você e para os inimigos. A branca para no lugar ao cortar a 8.
- **Lendárias só depois de 2 rodadas completas**, para todos, inimigos também.
- **Mais sorte para quem está perdendo:** a cada bola de desvantagem, cresce a chance de vir a carta mais rara do baralho e a lendária.
- O Buraco Negro só pode ser usado depois que alguém fica com as lisas ou as listradas. Com a mesa aberta ele engolia umas 10 bolas de uma vez.

### Corrigido
- **Tracejado da mira sem curva**, na Mira Longa e na Mão de Mestre: ele vai reto de uma batida até a outra. Onde a bola bate, cai e para continua igual ao da tacada de verdade. Só entorta com carta que puxa as bolas, como a Mesa Torta e o Ímã.
- **Efeito das cartas do inimigo:** a carta que o bot usa no começo da vez dele (o Parar o Tempo do adversário, por exemplo) não mostrava nada na mesa, nem o relógio. Agora o efeito de toda carta jogada por outra pessoa aparece logo depois que o aviso dela sai da tela, e o bot espera o efeito acabar para tacar, na história, no 1v1, na dupla, no Campeonato e no online.
- **Relógio do Parar o Tempo legível:** debaixo da luz da mesa ele virava uma bola branca. Agora dá para ver o mostrador, os riscos e os ponteiros.
- **Cor dos olhos só nos olhos:** ela pintava também a ponta da franja, a ponta do bigode e o tapa-olho em algumas cabeças. Agora isso fica com a cor do cabelo ou com a cor de antes.
- **Tênis com solado branco:** ao escolher a cor do tênis, só a parte de cima muda e o solado fica branco, também nos sapatos que eram de uma cor só e nos pés descalços.
- **Redemoinho, Ímã, Caçapa Gigante, Buraco Negro, Meteoro e Corte do Samurai** só mexem nas bolas de quem jogou. Antes levavam também as especiais, que não são de ninguém. Com a mesa aberta, Redemoinho e Ímã ainda puxam todas, e o texto avisa.

## [0.24.0] - 2026-12-24

### Adicionado
- **Cores de olhos, boca e tênis** na aba Cores, junto da pele, do cabelo, da blusa e da calça. Valem nas 13 cabeças e nos 13 corpos e aparecem para todos na sala (quem está numa versão antiga vê as cores originais).

### Mudado
- **Personalizar:** a aba "Corpo" virou "Roupas" (Roupa 1, Roupa 2...) e a antiga "Roupas" virou "Cores", agora com a pele e o cabelo junto da blusa e da calça. Na aba Cores, o boneco grande tira o chapéu para mostrar o cabelo (e os óculos ou a barba quando você mexe nos olhos ou na boca), e todas as amostras têm o mesmo tamanho, também a "Orig.".
- **Coroa refeita:** aro de ouro do formato da cabeça, com filetes, oito pontas com bolinhas e pedras na frente, nos lados e atrás.
- **Faixa, boné e gorro acompanham a cabeça:** a faixa contorna a testa sem quinas, e o boné e o gorro têm a copa do formato da cabeça, justos, cobrindo o cabelo e o coque sem sobrar para fora.
- **Corrente de ouro de verdade:** elos que dão a volta no pescoço e descem em U, com o medalhão sempre à vista, por cima de jaqueta, avental ou barriga. Nas fotos da grade, a roupa aparece sem cabeça e a cabeça sem corpo. O personagem montado de cada um continua igual.

### Corrigido
- Na tela do deck, o texto do botão "Usar o mesmo deck nos dois modos" continua legível com ele ligado e o mouse em cima.
- **Tela do deck mais leve:** ela não derruba mais os fps. As cartas têm a mesma cara e o mesmo brilho, mas pesam bem menos para desenhar, e o bar atrás da janela fica parado enquanto ela está aberta. As cartas da mão e do menu também ficaram mais leves.
- Em Personalizar, os botões das abas ficam sempre no mesmo lugar: todas as páginas têm a mesma altura.
- Em Acessórios, a Barriga e a Lâmina nas costas apareciam como "Corpo 1" e, ao clicar, trocavam o corpo. Agora elas vestem a peça, e a seção se chama "No corpo".
- A cor da blusa pintava também os braços e as mãos quando a pele escolhida era do mesmo tom da camisa original (pele verde com a Roupa 1, por exemplo).
- A cor do cabelo não pegava em algumas cabeças: no policial (Cabeça 6) mudava o quepe, e na Cabeça 11 o alto do cabelo ficava laranja. Agora o cabelo inteiro muda, e os olhos não pegam mais a cor do cabelo.

## [0.23.0] - 2026-12-24

### Adicionado
- **Usar o mesmo deck nos dois modos:** um botão na tela do deck faz a História, o Solo e o Online usarem o mesmo deck e o mesmo poder. Ele começa igual ao da história e aceita só o que ela já liberou. Ao desligar, os dois decks de antes voltam como estavam.

### Mudado
- **Inimigos mais injustos:** na história e no Solo, eles tentam usar todas as cartas do deck em cada partida, começando pela lendária ou pela mais forte. As suas regras não mudam, nem as dos parceiros e dos bots das salas online.
- A sua defesa (Escudo de Giz ou Espelho) aparece só no selo em cima do giz, com o nome da carta e as rodadas que faltam. Antes ela se repetia no painel de efeitos, à esquerda. Na dupla, a defesa do parceiro continua no painel.
- **Personalizar com inventário:** acessórios, tacos, mesas, corpos e cabeças aparecem numa grade com a foto de cada um. Um clique veste e outro tira. O que ainda falta comprar aparece com cadeado e leva para a loja, e o que é de um ato fechado não aparece.
- **Personagem do Personalizar de frente e girando com o mouse ou o dedo:** ele fica onde você deixou e não gira mais sozinho. Dois cliques o deixam de frente de novo.
- Ícones coloridos no menu: a Loja é uma lojinha com toldo listrado, porta e vitrine, e o Personalizar é uma camisa no cabide.

### Corrigido
- O som de poder pronto toca uma vez só, com o aviso no meio da tela.
- As hastes dos óculos encostam no rosto e vão até a orelha, em todas as cabeças e nos personagens da história.

## [0.22.0] - 2026-12-24

### Adicionado
- **Caçapa Gigante com cara de lendária:** a caçapa vira uma boca de demônio, com garganta escura, gengiva vermelha pulsando e dentes que mastigam em volta de onde ela alcança, como no desenho da carta.
- **Lendárias com mais espetáculo, como nos desenhos:** o Meteoro vira uma pedra de lava em chamas que espera em cima da bola escolhida, com um alvo no pano, e despenca na batida. O Buraco Negro ganha um disco de luz girando e poeira roxa sendo puxada. Na Chuva de Brancas, cada branca a mais desce num feixe de luz azul. Na Volta dos Mortos, as bolas saem de dentro do pano com fumaça verde. Na Troca de Destino, cada bola gira num redemoinho roxo. No Parar o Tempo, um relógio de ouro aparece, os ponteiros correm para trás e ele congela. No Baralho Maluco, cartas explodem do meio da mesa.
- **Cartas comuns com cara do desenho:** no Turbo a branca pega fogo, na Bola Chiclete ela vira chiclete rosa, na Bola Fantasma vira um fantasminha bravo que olha para você, e no Ímã aparecem ímãs de ferradura soltando faíscas em cima das caçapas.
- **Bolas especiais com cara do que fazem:** a dourada é de ouro polido com uma estrela, a bomba é uma bombinha de ferro com pavio e faísca, e a de gelo tem gelo rachado com geada e brilhinhos. Elas não mostram mais cor nem número, porque não têm dono.
- **Deck de até 6 cartas:** a sexta é opcional. Com menos de 5, o jogo avisa e não deixa jogar; continua valendo no máximo 1 lendária.
- **Vender carta:** na sua vez, o botão "Vender" (tecla X) troca uma carta da mão pelo giz que ela custa. Carta de custo 0 não rende nada, e lendária vendida não volta na partida.
- **O Espelho e o Escudo contam o que fizeram:** antes de qualquer escolha, uma cena mostra quem tentou, com qual carta, e que você foi protegido. Quando o Espelho devolve um roubo, a janela explica que agora é você que rouba.

### Mudado
- **Defesas em segredo:** quem usa o Escudo de Giz ou o Espelho vê o selo "Protegido!" com as rodadas que faltam, e o adversário não vê nada até a defesa agir, nem a carta nem o giz gastos. Só uma defesa vale por vez. O Escudo dura 1 rodada, e o Espelho, 2.
- **Bolas especiais em pares e sem dono:** uma lisa e uma listrada do mesmo tipo, para os dois lados terem o mesmo tanto de bolas. Qualquer um pode acertar e encaçapar sem falta, vale mais uma tacada, e ninguém precisa delas para ir para a 8. São dois pares na partida completa e um nas curtas.
- **Poder em destaque na tela do deck:** um cartaz grande, com o desenho e a cor do poder, no topo do seu deck.
- **Lendárias mais fortes:** a Caçapa Gigante também suga as suas bolas. O Buraco Negro puxa de mais longe e só as suas. O Meteoro derruba a bola que você escolher e até 2 suas que estiverem perto. Na Chuva de Brancas saem 4 brancas a mais, cada uma atrás de uma bola sua. Parar o Tempo vale por 4 tacadas. O Baralho Maluco solta 5 efeitos: 3 ajudam você e 2 atrapalham o inimigo.
- **Outras cartas:** Bola Fantasma custa 1, e as suas bolas também atravessam as do inimigo. Troca-Troca custa 2. Juiz Comprado virou rara, custa 1 e vale por 2 tacadas. Caçapas Gulosas ficou mais forte. Bola Explosiva e Mesa Torta custam 1. Mão Leve custa 2. Fechou um Olho virou rara. Soluço, Bola Chiclete e Ímã ficaram mais fracos.
- O aviso do Baralho Maluco mostra as cartas no formato de carta.

### Corrigido
- No mapa da história, o título do ato aparece por cima da transição entre os mapas, e não embaixo dela.
- Os personagens não piscam mais quando ficam meio transparentes na frente da mesa: as peças deixaram de trocar de ordem com a câmera andando, e o quanto cada uma some muda aos poucos, sem pulos.

## [0.21.0] - 2026-12-24

### Adicionado
- **Jogue com os personagens da história:** a aba Personagens, em Personalizar, mostra os adversários dos atos abertos. Cada um fica trancado até você vencê-lo na história. Com um deles, só o taco e a mesa são seus; o resto vem pronto, como na história. Em "Montar" fica o seu personagem, com corpo, cabeça, blusa e calça numerados (Corpo 1, Cabeça 1...), sem nome de ninguém. Quem já tinha montado o seu continua igual. No online, os outros veem o personagem escolhido.
- **Perfil com estatísticas:** toque no seu nome, no menu, para ver vitórias, aproveitamento, tempo de jogo, carta e poder favoritos, bolas, faltas, vitórias por modo e a sua coleção. A contagem começa nesta versão; a coleção e a história já aparecem com o que você tinha.
- **Voz nas conversas da história:** cada personagem tem a sua, que acompanha o texto das falas.

### Mudado
- **Menu principal redesenhado:** os botões não ficam mais empilhados embaixo da logo. Meu deck, Personalizar e Loja viraram botões grandes com desenho, à esquerda; Jogar, bem maior, fica embaixo à direita; configurações e sair são ícones ao lado das moedas; e o personagem fica livre no meio. O botão do deck mostra três das suas cartas, com o formato e a cor da raridade. Sair agora pergunta antes.
- O botão "Desafie seus amigos" saiu do menu: o online já está em Jogar, Online.
- **Placar da partida redesenhado:** rosto com moldura, bolas maiores e a barra de poder grossa, com o desenho e a cor do poder de cada um e a porcentagem. Cheia, fica dourada e escreve "PRONTO!".
- **Em dupla, o placar mostra os quatro:** cada um com o próprio rosto, nome e poder. Quem está na vez fica aceso.
- Quem fica entre a câmera e a mesa (o seu boneco na vista de cima, adversários, parceiros, chapéus, taco carregado e a etiqueta do nome) vai ficando meio transparente aos poucos, só na parte que tapa a mesa, e volta aos poucos quando sai da frente. Na primeira pessoa o seu boneco some aos poucos em vez de sumir de uma vez.

### Mudado: deck no online e tela do deck
- **No online, todas as cartas e todos os poderes estão liberados até a 1.0**, para testar tudo com os amigos. O online tem um deck e um poder só dele, que não mexem nos da história. O deck continua com 5 cartas e no máximo 1 lendária. A história e o Solo continuam com as cartas liberadas na história.
- **Tela do deck mais clara:** o seu deck fica à esquerda, com as 5 cartas no mesmo formato da partida (moldura, cor, custo e brilho da raridade), e a coleção à direita, só com as cartas que não estão nele. As trancadas vêm separadas, no fim. Pelo menu, dá para arrumar os dois decks.
- **Cartas do parceiro iguais às suas:** na dupla, a mão do parceiro aparece como um leque de cartinhas. Passar o mouse ou tocar abre o leque, e a carta escolhida cresce e mostra o que faz. É só para olhar. O "Seu deck" do mapa da história ganhou o mesmo visual.

### Corrigido
- Chapéus, bonés e gorros agora assentam na cabeça e cobrem o cabelo: topete, coque e quepe ficam por dentro, em vez de o chapéu ficar voando em cima.
- As etiquetas "No deck" e "Nova" não aparecem mais na frente da janela de escolher o poder.
- **Peças de chefes só para quem vencer:** os Anéis de luz e a skin do Vazio (Campeão do Vazio) e os Chifres (Lúcifer) estavam livres em Personalizar. Agora só aparecem quando o ato deles abrir, e dá para comprar depois de vencer o dono. Quem usava volta para o visual comum.
- O Quimono de treino voltou para a loja, com os itens do Kenji. Quem já usava fica com ele.

## [0.20.0] - 2026-12-24

### Adicionado
- **O app do celular se atualiza sozinho pelo botão Atualizar.** Ele baixa só o jogo novo, bem menor que o app inteiro, mostra o andamento e reabre já atualizado, na mesma sala se você estava em uma. Se a versão nova não abrir, o app fecha e, ao abrir de novo, volta para a que funcionava. O progresso não muda.
- Quando a atualização mexe no app inteiro, o botão baixa e abre a instalação do Android: basta confirmar. Na primeira vez, o Android pede para permitir que o Taco Torto instale apps.
- Para ter isso, instale esta versão do jeito antigo uma última vez.

### Adicionado: monte o seu deck
- **Cada um joga com o próprio deck de 5 cartas**, no máximo 1 lendária. Toda partida com cartas sorteia 3 delas para a primeira mão. Vale na história, contra bots e no online.
- Todos começam com as mesmas 5: Mira Longa, Turbo, Mão Tremendo, Escudo de Giz e Giz Extra. **As outras 28 se liberam vencendo os adversários da história**, e quem já avançou recebe na hora.
- **Tela do deck** ("Meu deck" no menu, no mapa da história e nas salas): mostra o que cada carta faz e quem vencer para liberar as trancadas. Sem 5 cartas a partida não começa, e um aviso leva para o deck.
- **Aviso de cartas novas** no mapa, depois de cada vitória.
- Na sala online, dá para ver quem ainda está montando o deck; quem hospeda confere as cartas de cada um.

### Mudado
- **Efeitos ativos no canto da tela:** cada um mostra o desenho, em quem está, quem usou e quantas tacadas faltam. Vermelho atrapalha você, verde ajuda, roxo vale para a mesa toda e cinza está em outra pessoa. Os que mexem com você vêm primeiro.
- **Passe o mouse num efeito (ou toque nele, no celular)** e um balão explica o que ele faz, com um texto escrito para quem está com ele.
- **Sons novos, com gravações de verdade:** vitória, derrota, sua vez, falta, poderes, Bola Explosiva, Meteoro, gelo, Corte do Samurai e fala. Todos no mesmo volume, e a música abaixa nos momentos grandes.
- Cada adversário joga com as cartas que ele libera.
- A lendária só vem para quem a pôs no deck, e aparece em cerca de 1 a cada 3 partidas.
- A carta usada pode voltar depois da tacada. A roubada volta para o dono depois de usada.
- Sem carta para comprar, vem giz no lugar.
- Na história, a mão não passa mais de uma partida para a outra.
- Protocolo do online: 15.

### Corrigido
- **História sem spoiler:** o cartão do Tony e o da final não contam mais que ele vira a sua dupla antes da cena em que ele se oferece.
- **Furos de roteiro nas falas dos três atos:** entre outros, o cartão preto que leva a Neo-Tóquio agora aparece dentro da caixa, e fica claro como você reconhece o Seu Zé na foto do Mestre Kurosawa.
- **O próximo ato é surpresa:** o mapa mostra "???" no lugar do nome e do cenário até você ver o fecho do último ato aberto.
- **O taco comum agora é torto,** como nas cenas da história. É só no visual: a metade da frente continua reta e a mira não muda. O do Seu Zé segue mais torto.
- Na loja, a lâmina do Kenji diz que fica nas costas, e o taco do Seu Zé não se confunde mais com o seu taco torto.

## [0.19.0] - 2026-12-23

### Mudado
- **Balão do poder:** passar o mouse no botão do poder abre um balão pequeno, no estilo do balão das cartas, com o desenho, o nome e o que ele faz. Fica ao lado do botão e nunca em cima da branca. Antes era uma faixa enorme por cima do botão e da mesa.
- As outras dicas do mouse ganharam o mesmo estilo e não atravessam mais a tela.

### Adicionado: Ato 3 da história, Neo-Tóquio
- **O Ato 3 abriu.** Depois da Liga EUA, você segue o cartão preto até um templo escondido na cidade e enfrenta Kenji, Aoi, Ryuji e o Mestre Kurosawa, que vale o poder **Corte do Samurai**. O "Em breve" agora é o Ato 4.
- **Cenário novo, o Pátio do Templo:** tablado coberto com lanternas de papel, portal vermelho, espadas cravadas no chão molhado, o salão do mestre aceso ao fundo, prédios com neon e chuva fina que nunca cai na mesa. Por enquanto só na história.
- **Sete cenas desenhadas e falas novas** no ato. O fecho, de volta ao boteco, é contado depois do poder novo.
- **Mais cartas fortes no Ato 3:** quase um terço das cartas é épica, e a chance de lendária sobe de 3% para 5%.
- **Adversários do Ato 3 com cara própria:** Kenji "Fio Curto" (faixa de treino torta, quimono e lâmina na cintura), Aoi do Corvo (capa de penas), Ryuji "Sem Bainha" (casaco haori, óculos escuros e guarda-chuva transparente) e o Mestre Kurosawa (traje com ombreiras, coque de samurai e uma espada longa no lugar do taco).
- Peças e tacos novos na loja, liberados ao vencer cada um.
- Os quatro do Ato 3 ficaram mais parecidos com os desenhos das cenas: Kenji de cabelo espetado, faixa vermelha, jaqueta jeans e a lâmina nas costas; Aoi de cabelo comprido e gola de penas; Ryuji grisalho, de óculos redondos e casaco roxo comprido; Kurosawa de cabelo, bigode e cavanhaque brancos, coque e quimono preto com dourado.
- O guarda-chuva do Ryuji ganhou armação e varetas escuras, para não sumir na foto, e a loja mostra a capa de corvo da Aoi de costas.
- **Quatro mesas do Ato 3:** a do Dojô (tatame e bambu), a do Corvo (penas no pano escuro), a das Ondas (ondas japonesas) e a do Clã (jardim zen com o brasão). Cada partida do ato é na mesa do adversário.

### Corrigido
- **Site: a primeira partida em cada cenário abre sem a travada** de 1 a 4 segundos. Os efeitos visuais de todos os cenários agora são preparados junto com o carregamento.
- No mapa da história, o botão do poder mostra na hora o poder que você escolheu no fim do ato.
- No celular, a dica do botão do poder não fica mais aberta por cima da tela.
- No Campeonato, quem perde lê que os bots decidem a final, em vez de "você assiste".

## [0.18.0] - 2026-12-23

### Adicionado
- **Cutscenes na história.** Cenas desenhadas na tela toda, com câmera lenta, passagem suave de uma para a outra e legenda, ligam os confrontos dos Atos 1 e 2: a chegada ao boteco, a despedida do Seu Zé, a viagem, a vaga vazia da dupla, a oferta do Tony, a final e o convite para Neo-Tóquio. Enquanto um desenho não chega, aparece o mapa do ato de perto.
- **Falas novas** nos dois atos: a final da Liga EUA é em dupla, você não tem parceiro, e o Tony se oferece na semifinal se perder para você.
- **Campeonato no Solo:** você contra bots, com 4 ou 8 vagas, da chave até a final. Funciona sem internet, dá para pausar e o campeão ganha 100 moedas e 100 XP.
- **Site: botão "Clique para jogar"** depois do carregamento. O navegador só deixa tocar som depois de um clique; agora a música e os efeitos começam junto com ele.
- **Tamanho da partida no Solo:** 3, 5 ou 7 bolas de cada lado, como já era no online.

### Mudado
- **Efeito da bola no celular:** tocar no efeito abre a bola branca grande no meio da tela, com o que cada ponto faz escrito ao lado. Com o mouse continua direto na bola pequena.
- **Tela do Solo mais simples:** a história em destaque e, embaixo, só 1v1 com IA, 2v2 com IA e Campeonato. Saíram "Lado a lado" e os modos que ainda não existiam.
- **Mesa de Gelo** com cara de gelo de verdade: placa azul funda e fosca, rachaduras retas que se cruzam, riscos de patins, bolhas presas e geada branca perto das tabelas. Sem as ondas que pareciam água. As bolas, a mira e as setas da Mesa Torta continuam aparecendo por cima.
- **Na história, a partida é na mesa do adversário**, a mesma que ele libera na loja quando você vence. A final da Liga EUA é na Mesa dos Campeões. Nos outros modos continua valendo a sua mesa.
- **O seu poder agora é uma jogada máxima.** O botão ficou maior, com o desenho, o nome e um anel que enche. Quando ele fica pronto, uma faixa avisa, com som, e o botão acende com raios e uma seta até você usar. O aviso da sua vez também lembra.
- **Cena do poder:** quando alguém usa, uma faixa com as cores, o desenho e o nome do poder atravessa a tela de todos, também no online.
- **Poder ganho na história** com mais destaque no fim do ato, e um botão para já sair com ele escolhido.
- **Quase sempre dá para jogar uma carta.** Se nada na sua mão serve na hora, a vez começa com uma carta que dá para jogar. Encaçapar bola sua, sem falta, rende 1 de giz além da carta, e a carta do começo da vez também vira giz quando a mão está cheia. As lendárias custam o mesmo.
- **Na história, a mão é sua de uma partida para a outra.** Você começa com 3 cartas, ganha mais encaçapando, e o que sobra vai para o próximo adversário. Se sobrarem menos de 3, a mão é completada. O mapa mostra as cartas que vão com você. Perder ou sair devolve a mão do começo daquela partida. Os adversários também começam com 3, e os chefes com 4.
- **As cartas da história melhoram por ato:** no Boteco só saem comuns e raras, para você e para os adversários. As épicas e, com pouca chance, as lendárias aparecem a partir da Liga EUA. Nos outros modos continua tudo liberado.
- **Ninguém começa mais de mão cheia:** toda partida com cartas começa com 3, e a primeira bola certa já dá uma carta nova em vez de giz.
- **Cada raridade tem a sua cara:** a comum é um cartão simples, a rara tem borda dupla de metal azul e um reflexo, a épica tem joia, aura roxa e luzes correndo pela borda, e a lendária continua acima de todas. O balão da carta também diz a raridade.

## [0.17.0] - 2026-12-23

### Mudado
- **Cartas lendárias com formato próprio:** coroa com joia em cima, pontas dos lados e embaixo, borda que troca de cor, raios girando atrás e um reflexo que passa pela carta. Vale na mão, na escolha, na carta jogada e na coleção.
- **Mão cheia agora rende giz:** encaçapar bola sua com 5 cartas na mão dá 1 de giz por carta que não coube, com aviso na tela. Antes não vinha nada. Vale para todos, inclusive os bots.
- **Mesa Torta mais justa:** a mesa volta ao plano, na sua frente, assim que a primeira bola cai, e a carta acaba ali (ou depois de 2 tacadas). A branca quase não escorrega mais para as caçapas, e a 8 que cair na hora errada só volta para a mesa: ninguém perde por ela nem abre votação.

### Corrigido
- **Aviso de versão nova no navegador:** ele não aparecia, porque o jogo falhava ao ler a versão publicada no site.

## [0.16.0] - 2026-12-23

### Adicionado
- **Torneio online.** Quem cria a sala escolhe torneio de 4 ou de 8, com chave, final e campeão; bots completam as vagas. As partidas da mesma fase acontecem ao mesmo tempo, e quem termina assiste às outras mesas. Quem sai perde a partida, e quem cai pode voltar. Vencer o torneio dá um prêmio a mais.
- **Tamanho da partida no online:** 3, 5 ou 7 bolas para cada um, depois a 8. Vale para 1 x 1, 2 x 2 e torneio, e todos na sala veem o que foi escolhido.
- **Loja.** Vencer um adversário na história libera os itens dele, comprados com as moedas do jogo: 9 tacos (um de cada adversário), 8 mesas e as roupas e acessórios característicos. Tudo é só enfeite. Dá para ver o item girando em 3D antes de comprar, o jogo pergunta antes de gastar, e o que ainda não abriu mostra o cadeado e quem vencer.
- **Cada adversário joga com o próprio taco**, o mesmo que depois aparece na loja. O seu taco aparece para todo mundo no online.
- **Taco e mesa no Personalizar**, com o que você já comprou. A mesa comprada vale nas suas partidas; no online, vale a de quem criou a sala.
- **Modo história, Ato 2: Liga EUA.** Depois do Seu Zé, você viaja para a arena e enfrenta Kyle Vance, Brenda Cole e Tony "Chalk" Russo. O Tony vira seu parceiro na final em dupla contra os Irmãos Sterling, que vale o poder **Assalto**. O "Em breve" agora é o Ato 3.
- **Cenário novo, a Arena da Liga EUA:** arquibancada com torcida, telões, grades, câmeras de TV, bandeiras e a treliça de holofotes em cima da mesa. Por enquanto só na história.
- **Adversários do Ato 2 com cara própria:** Kyle Vance (fone no pescoço, óculos escuros e celular), Brenda Cole (óculos e caderno), Tony "Chalk" Russo (jaqueta de couro e giz) e os irmãos Rex e Mitch Sterling, de uniforme igual: o Rex tem R no peito, 1 nas costas e a braçadeira de capitão; o Mitch, M e 2.
- Peças novas, à venda na loja: celular, caderno, giz, fone no pescoço, jaqueta de couro e os dois uniformes.

### Corrigido
- **Som de vitória novo:** uma fanfarra curta com palmas. O antigo eram cliques secos que pareciam alguém digitando.
- A cor da camisa não pinta mais a pele das mãos e dos braços quando o tom da pele parece o da roupa, nem quando o personagem usa a cabeça de outro modelo.

### Mudado
- A **Jornada** saiu do menu. O torneio online entra no lugar dela.
- No online, os bots pensam aos poucos e não travam mais a tela de quem criou a sala.
- As peças que são a marca de um adversário (caneta na orelha, avental, óculos no cordão, copo de guaraná, boné virado, pano no ombro e regata) agora se compram na loja. Quem já estava usando uma delas fica com ela.
- **Os poderes agora se ganham na história.** Todo mundo começa com a Mão de Mestre; cada chefe vencido libera o poder dele (Seu Zé, o Redemoinho). Os bloqueados aparecem com cadeado e dizem quem vencer. No online também: cada um usa os que já ganhou. Quem já venceu o Seu Zé continua com o Redemoinho.
- **Mão de Mestre** mostra a tacada inteira: o caminho da branca com as tabelas, o das bolas em que ela bate e o das que caem, até tudo parar. São fitas contínuas, dourada para a branca e da cor de cada bola, com um anel onde cada uma para. A carta Mira Longa continua com o tracejado curto, até logo depois da primeira batida.
- **Imposto do Giz, Mão Leve e Volta dos Mortos** agora são jogadas na sua vez, e não na do adversário. Na vez dele ficam só as cartas que atrapalham a tacada dele. O Escudo de Giz e o Espelho continuam valendo contra elas.
- **Mesa Torta** ganhou setas grandes, com contorno escuro, e uma sombra no lado mais baixo. Dá para ver para onde a mesa desce em qualquer pano, também com a Mesa de Gelo.
- **Mesa de Gelo** mais azul e sem o clarão branco das luzes.
- O tamanho da partida, no mapa da história e na Jornada, vem por extenso: "Partida curta: 4 bolas para cada um, depois a bola 8".
- Quando um bot usa na vez dele uma carta contra você, aparece o aviso grande dizendo em quem pegou.

### Corrigido
- **Caçapas aumentadas não puxam mais a bola branca.** Com as Caçapas Gulosas, a Caçapa Gigante, a Mão de Mestre ou o Pé de Coelho, a branca parada perto da caçapa era engolida na hora da tacada. Agora ela só cai no tamanho normal; as coloridas continuam com a ajuda.
- As linhas da Mão de Mestre sumiam quando a branca estava nessa área.

## [0.15.0] - 2026-12-23

### Adicionado
- **Modo história, Ato 1: O Boteco.** Em Jogar, Solo. Você anda pelo mapa do bar e enfrenta Beto "Do Caixa", Dona Cleide, Juninho "Fio Terra" e o dono, Seu Zé, com conversa antes e depois de cada partida (e quando perde). Um confronto abre o próximo, o progresso fica salvo e dá para repetir quem você já venceu. É sempre no modo Caótico.
- Vencer o Seu Zé dá o poder **Redemoinho** e fecha o ato. Depois dele, o mapa mostra o Ato 2 como **"Em breve"**.
- **Cenário novo, o Boteco do Seu Zé:** barrado verde, portas de enrolar para a rua, balcão com salgados, geladeira, jukebox, ventiladores e cadeira de plástico. Por enquanto só na história.
- **Aviso de versão nova:** se sair uma atualização enquanto você está no menu ou na sala, aparece um aviso com o número da versão e o botão **Atualizar**. O progresso continua salvo e, se você estava numa sala, volta para ela sozinho (até quem criou). Durante a partida ele espera você voltar para o menu ou para a sala.
- **Moeda do jogo:** a moeda dourada com a bola 8 aparece no contador do lobby, no prêmio do fim da partida e nos preços dos cenários.
- **Adversários do Ato 1 da história:** Beto "Do Caixa" com avental manchado e caneta atrás da orelha, Dona Cleide de cabelo grisalho com os óculos no cordão e o copo de guaraná na mão, Juninho "Fio Terra" com o boné vermelho virado e camisa amarela, e Seu Zé careca, de barba grisalha, regata, pano no ombro e barriguinha. Eles aparecem iguais na mesa e no retrato da conversa.
- **Peças novas na personalização:** Roupa (regata e avental), caneta na orelha, óculos no cordão e copo de guaraná na mão (que some na hora da tacada).
- **App para Android:** o jogo em um .apk para instalar no celular, com ícone próprio, tela cheia deitada e o mesmo progresso a cada atualização. Joga online com quem está no site. O link para baixar é sempre o mesmo.
- **No site, pelo celular Android:** antes de carregar o jogo aparece o convite para baixar o app, com o código da sala se a pessoa veio por um convite. Dá para continuar no navegador.
- **Botão "voltar" do Android** fecha a janela aberta ou pausa a partida, e só sai do jogo no menu.

### Mudado
- **Ícone da guia do navegador:** agora são só as letras TT da marca, com fundo transparente, para dar para ler mesmo bem pequeno.
- Ao entrar numa sala com versão diferente, o jogo diz quem precisa atualizar.

## [0.14.0] - 2026-12-23

### Adicionado
- **Mais personalização:** aba nova **Corpo** com 10 cores de pele e 12 cores de cabelo (a barba e o bigode seguem a cor do cabelo). Acessórios por lugar, cada um com seu seletor: Cabeça (chapéu de palha, boné, gorro, cartola, chapéu de caubói, coroa, faixa, chifres), Rosto (óculos, óculos escuros, bigode, barba), Pescoço (gravata-borboleta, corrente, cachecol, pano no ombro), Corpo (barriga), Efeito e Skin. Tudo aparece para os amigos no online.

### Mudado
- **Personagens:** cabeça 26% menor, barriga mais natural (larga e baixa, sem virar uma bola) e o pano no ombro maior, dos dois lados, com listras azuis.
- **Pose de tacada:** o corpo fica mais de lado e o braço de apoio vai para a frente, com a mão na madeira perto da branca e o taco passando por ela. Os braços continuam sem entrar na mesa.

## [0.13.0] - 2026-12-23

### Adicionado
- **Tacada de ouro:** quando a bola 8 cai antes da hora, a mesa vota entre acabar a partida (a vitória fica com o outro lado) e tentar a tacada de ouro. Nela todos jogam a mesma jogada, só com a branca e a 8, no mesmo lugar e com a mesma mira inicial, e vence quem encaçapar. Se o outro lado vence, a partida é dele; se quem derrubou a 8 vence, o jogo volta de onde estava, com as bolas e as cartas no lugar. Empatou, todos votam de novo. No 2 contra 2 contam os acertos da dupla. Vale nos modos Normal e Caótico, também no online.
- **Aviso grande nas jogadas de carta e poder:** mostra os rostos, a carta e em quem caiu. Se a sua carta é bloqueada ou invertida, ela bate no Escudo ou no Espelho na sua frente, com "Bloqueou", "Inverteu" e "Pegou" em cima de cada rosto. Vermelho é ruim para você, verde é você se livrando. Todos na mesa veem, também no online.
- **Animação de roubo:** a mão da Mão Leve entra na tela, agarra a sua carta e leva embora. Quando é você quem rouba, ela traz a carta para você.
- **Outras animações de carta:** a carta de atrapalhar voa até o inimigo, os cubos de giz passam de um jogador para o outro no Imposto do Giz, o poder sai da barra e vai até a mesa ou o alvo, as cartas ganhas voam da caçapa até a mão, e o giz pula quando entra e pisca em vermelho quando sai.
- **Baralho Maluco** mostra as cartas que saíram e quem pegou cada uma.

### Mudado
- No Caótico a 8 que cai antes da hora não volta mais como falta: agora vai para a votação.
- **Mais tempo para atrapalhar:** quem tem carta contra o bot agora tem 6 segundos para usar antes da tacada dele (eram 2,8).
- **Taco com poder:** o taco só ganha efeito quando a Barra de Poder está cheia, e cada poder tem o seu. No Fogo do Inferno o taco pega fogo. A Mão de Mestre brilha dourada com estrelinhas, o Redemoinho gira água em espiral e o Corte do Samurai solta uma lâmina de luz com pétalas de cerejeira. A Maldição treme com fumaça roxa e verde, e o Assalto brilha roxo com pó de giz azul. Todos na mesa veem, também no online.

## [0.12.0] - 2026-12-23

### Adicionado
- **Taco com poder:** o taco de cada jogador brilha conforme a Barra de Poder enche. Azul no começo, roxo com faíscas quando está quase cheia e dourado pulsando, com chama na ponta, quando está cheia. Todos na mesa veem, também no online. Na sua própria tacada em primeira pessoa o brilho fica mais fraco, para não tapar a branca.
- **Qual é essa bola?** Passar o mouse em cima de uma bola mostra um balão com o nome, o grupo e se ela é sua ou do adversário. Nas especiais, mostra também o que ela faz. No celular, é só tocar na bola; tocar fora esconde.

### Corrigido
- **Barra de mira em cima da branca:** com a bola perto da tabela, ou com o taco inclinado, ela descia na tela até ficar atrás da barra. Agora a branca fica sempre na mesma altura da tela.

## [0.11.0] - 2026-12-23

### Adicionado
- **Nome e logo novos: Taco Torto, Sinuca Roguelike.** Aparecem no menu, no ícone, no título da janela e na tela de carregamento, que deixou de ser a padrão da Godot. O progresso salvo continua valendo.
- **Ilustrações dos 6 poderes** no lugar dos ícones provisórios.
- **Personalizar o personagem:** abas de Roupas e Acessórios. Dá para usar a cabeça de outro personagem, pintar a camisa e a calça (10 cores), pôr chapéu de palha, boné ou chifres, barriga ou pano no ombro, anéis de luz e a skin do Vazio. Os amigos veem a sua roupa no online.
- Base dos personagens montáveis: as peças se prendem nos ossos dos bonecos, então as animações e a tacada continuam iguais. É a mesma base dos adversários da história.

### Mudou
- **Só dois modos de jogo:** Normal, que é a sinuca sem cartas, e Caótico, com cartas, barra de poder e bolas especiais. As cartas em ritmo calmo saíram. A escolha aparece na partida rápida e na sala online; na Jornada e na história é sempre Caótico.

## [0.10.1] - 2026-12-23

### Adicionado
- **Barra de mira:** em cima das cartas, para girar o taco para os lados sem arrastar no meio da tela. Perto do centro o ajuste é bem fino, longe gira mais rápido, e segurar na ponta continua girando. As setas dão um toquinho. Arrastar na tela continua funcionando.

## [0.10.0] - 2026-12-23

### Adicionado
- **Ritmo Caótico**, que já vem marcado: todo mundo compra uma carta por vez, acertando ou não, e ganha mais giz. Na partida rápida e na sala online dá para escolher Sem cartas, Normal ou Caótico.
- **20 cartas novas**, 8 delas lendárias: Reciclagem, Turbo, Escudo de Giz, Bola Chiclete, Soluço, Imposto do Giz, Ímã, Mesa Torta, Segunda Chance, Espelho, Troca-Troca, Bola Fantasma, Baralho Maluco, Volta dos Mortos, Parar o Tempo, Troca de Destino, Buraco Negro, Meteoro, Chuva de Brancas e Caçapa Gigante. Lendária só vem por sorte, e a chance é pequena.
- **Barra de poder** (Caótico): enche mais rápido para quem erra muito ou tem mais bolas na mesa. São 6 poderes para escolher: Mão de Mestre, Redemoinho, Corte do Samurai, Maldição, Assalto e Fogo do Inferno. Por enquanto todos estão liberados, com ícones provisórios.
- **Bolas especiais** (Caótico): a dourada dá 2 cartas, a bomba explode e a de gelo congela a mesa.
- **Jogar** agora pergunta se é solo ou online.

### Mudou
- **A 8 antes da hora** (Caótico): volta para a mesa e conta como falta, em vez de acabar com a partida. No Normal e sem cartas, continua perdendo.
- **Online:** quem joga junto precisa estar na versão nova.

## [0.9.5] - 2026-12-23

### Corrigido
- **"Esperando quem criou a sala voltar" sem ninguém ter saído:** com 3 ou 4 pessoas na sala, quem demorava mirando ficava sem notícia de quem criou a sala e via o aviso à toa.
- **Branca travada depois da falta:** ao arrastar, ela vem junto do dedo ou do mouse sem pular, contorna as outras bolas, e na tela de quem assiste desliza em vez de andar aos saltos.

### Mudou
- **Hora de usar as cartas:** as que atrapalham só ficam ativas enquanto alguém do outro time joga, e as de ajudar só na sua vez. Os bots seguem a mesma regra e atrapalham no comecinho da vez do adversário. No "Lado a lado", com os dois no mesmo aparelho, as de atrapalhar continuam valendo na própria vez.
- **Mão Leve:** mostra as cartas do inimigo e você escolhe qual roubar. No 2 contra 2 o jogo sorteia o inimigo, só entre os que têm carta. No online, quem demora mais de 15 segundos leva uma qualquer.
- **Jogando com amigos** todos os cenários e cartas ficam liberados, sem olhar nível nem moedas.

## [0.9.4] - 2026-12-22

### Corrigido
- **Tacada que não aparecia no online:** quando o jogo de quem criou a sala parava uns segundos (alt tab, por exemplo), o outro via só a bola já parada. Agora a tacada sempre aparece inteira, mesmo para quem volta no meio dela; quem está atrasado vê as bolas rolarem mais rápido até alcançar os outros.
- **Alt tab no site:** com a sala aberta, o jogo continua rodando com a aba escondida e não trava mais os outros.
- **Força mudando sem querer:** a força muda só na barra Força, nunca ao arrastar na tela.

### Removido
- **Olhar para cima e para baixo na sua tacada:** arrastar, roda do mouse e setas não mexem mais na altura da câmera. Para olhar a mesa use o botão do olho.

### Adicionado
- **Carregando:** aparece por cima da partida enquanto a tela está desatualizada (internet caiu, jogo ficou parado, tacada sem resposta ou quem criou a sala sumiu), com botão de sair se demorar.

## [0.9.3] - 2026-12-22

### Adicionado
- **Aviso de quem é a vez:** quando muda quem joga, uma faixa atravessa o meio da tela com o rosto e "SUA VEZ!" ou "VEZ DE FULANO" (e se é sua dupla ou adversário). Dá para mirar com ela na tela.
- **Som de vez:** três notas subindo quando é a sua, duas notas mais graves quando é a de outra pessoa.

### Mudou
- As cartas que um bot joga no começo da vez aparecem depois da faixa, e ele espera um pouquinho mais para tacar.

## [0.9.2] - 2026-12-22

### Mudou
- **Tudo liberado até a 1.0:** todos os mapas e cartas ficam abertos para qualquer nível, sem gastar moedas, para testar.
- **Ícone de cartas** do placar: agora são duas cartas de baralho coloridas, em vez do desenho cinza.

## [0.9.1] - 2026-12-22

### Corrigido
- **Setinha do nome:** agora aponta sempre para a cabeça da pessoa certa. Se em cima da cabeça não couber (placar, borda da tela, painéis), a etiqueta vai para o lado ou para baixo e a seta vira junto.

## [0.9.0] - 2026-12-22

### Adicionado
- **Nome e personagem na sala online:** o botão "Trocar", ao lado do seu nome, muda os dois sem sair da sala. Quem ainda se chama "Jogador" já entra com essa tela aberta. No navegador do celular, "Digitar nome" abre o teclado.
- **Cartas do parceiro no 2 contra 2:** um quadro na esquerda mostra as cartas e o giz dele. Passe o mouse ou toque numa carta para ver o que ela faz.

- **Branca na mão depois da falta:** quem joga em seguida arrasta a branca (ou toca na mesa) para qualquer lugar livre, com a mesa vista de cima, e aperta "Pronto". Até tacar, o botão de câmera deixa mudar de novo. Vale contra bots, em dupla, na Jornada e no online, e os bots também usam.
- **Escolher o inimigo:** no 2 contra 2, as cartas que atrapalham (e a Mão Leve) perguntam em qual dos dois adversários vão cair.
- **Três músicas novas** de fundo, tocadas em sequência, no lugar do jazz antigo. No site elas chegam depois que o jogo abre.

### Mudou
- **Mais fácil ver quem está jogando:** cada personagem tem o nome em cima da cabeça, e o de quem está na vez fica laranja, maior e com uma seta. No 2 contra 2, o placar mostra os quatro nomes, acende o de quem joga e troca o rosto para o dele, e a pastilha da vez diz se é a sua dupla ou o adversário.

### Corrigido
- **Primeira visita ao site:** o jogo abre em menos da metade do tempo, com barra de progresso, em vez de deixar a página travada. A falta de som que isso causava também foi resolvida. Vale para Chrome, Edge e outros navegadores com a mesma base.

## [0.8.0] - 2026-12-22

### Adicionado
- **Online com amigos:** crie uma sala, mande o código ou o link de convite e jogue 1 contra 1 ou 2 contra 2, com cartas. PC e navegador jogam na mesma sala, e bots completam as vagas livres. No 2 contra 2, quem criou a sala monta as duplas.
- **Aviso de limite:** o servidor é grátis e tem um limite por dia. Se ele bater, o jogo mostra a hora em que o online volta, no horário do aparelho.
- Todo mundo vê a mira, a força e as cartas dos outros na hora. Se a internet cair, o jogo volta sozinho para a partida; enquanto isso (ou se alguém demorar demais na vez), um bot taca no lugar.
- Teclado próprio para o código da sala, que funciona no celular também na versão Web.
- **Ângulo do taco e pulo:** uma barra azul ao lado da força inclina o taco. Inclinado e com força, a branca pula por cima de outras bolas, e o traçado da Mira Longa mostra o arco do pulo.
- **Vista de cima na sua vez:** o botão de câmera mostra a mesa toda e o traçado. Mirar e tacar continuam em primeira pessoa.
- Na mira dá para olhar um pouco para cima e para baixo (arrastar para cima, roda do mouse ou setas).
- **Cartas (13):** a cada vez você ganha giz e gasta em cartas que ajudam (Mira Longa, Tacada Dupla, Bola Explosiva, Caçapas Gulosas, Juiz Comprado, Giz Extra, Carta na Manga), atrapalham o inimigo (Taco Invertido, Fechou um Olho, Mão Tremendo, Caçapa Fechada, Mão Leve) ou mudam a mesa toda (Mesa de Gelo). Encaçapar bola sua dá carta nova. Os bots também jogam cartas.
- **Jornada (modo roguelike):** 9 partidas curtas em 3 atos, com 3 vidas. Antes de cada partida você escolhe o adversário e pode gastar fichas no balcão; quem ganha escolhe 1 de 3 cartas, e cada chefe derrotado dá um amuleto. São 15 adversários, vários com uma mania própria. O progresso fica salvo.
- **Mapas novos:** Praia, Chalé e Salão Futurista, liberados por nível ou comprados com moedas.
- **Níveis liberam cartas**, com uma tela de coleção no lobby.
- **Lado a lado:** 2 jogadores no mesmo aparelho.
- Sons de carta, fichas e explosão (Kenney, CC0).
- A carta que você ganha aparece grande na tela, a regra fica escrita em cima da mão e o fim da partida diz quando vem a próxima. O lobby mostra a versão do jogo.
- **Ilustrações das 13 cartas e dos 6 amuletos**, enviadas pelo dono do projeto.
- **Sala de Jogo** antes da partida rápida: quem vai jogar, foto do lugar, dificuldade e cartas.
- **Menu de pausa** (Continuar, Configurações, Sair da partida), também com Esc. O jogo para de verdade enquanto ele está aberto.
- **Revanche** no fim da partida rápida, com o placar final.
- Configurações: volume dos botões, sensibilidade da mira e "Restaurar padrão".

- **Caçapa Fechada com escolha:** ao jogar a carta, a câmera sobe e você escolhe qual das 6 caçapas fechar (clique, toque ou teclas 1 a 6). Dá para cancelar sem gastar a carta.
- **Cartas contra o inimigo a qualquer hora:** as que atrapalham podem ser jogadas também na vez dele, com o giz que você guardou. Antes da tacada do bot aparece "Dá tempo de atrapalhar!" com o tempo que falta, e ele repensa a jogada se você usar. Com as bolas rolando, a carta vale para a próxima tacada dele.

### Mudou
- Com a branca colada na tabela, a câmera sobe acima do taco e o cabo não tapa mais a tela.
- Os braços dos personagens não entram mais na mesa em nenhuma animação (andar, esperar, comemorar, tacar), e depois da tacada o personagem dá um passo para trás.
- **Mão de cartas nova:** ao passar o mouse, a carta sobe, as outras abrem espaço e a explicação aparece num balão em cima dela; tirou o mouse, some. Um clique joga. No toque, o primeiro toque mostra e o segundo joga; tocar fora fecha. No teclado, 1 a 5 e C para esconder.
- **Tela da partida refeita:** as bolas que faltam para cada lado aparecem no placar, com cartas e giz; vez, mensagens, ajuda, força e efeito ganharam molduras próprias. A ajuda dos controles some depois de alguns segundos.
- **Giz com cara de giz:** cubos azuis numa bandeja, que piscam para mostrar quanto a carta vai gastar. O custo de cada carta também é um cubo.
- O nome das cartas ocupa sempre 2 linhas, e o desenho tem o mesmo tamanho em todas.
- O botão de esconder as cartas virou uma seta com texto, ao lado da mão.
- **Interface nova, seguindo o guia de design:** cores, fontes Montserrat e Inter, botões que crescem com o mouse em cima, tela inicial, placar numa barra só, janelas, cartas, Jornada e balcão.
- Comprar um mapa pergunta antes de gastar as moedas.
- Sair de uma partida rápida pede confirmação.
- A física calcula duas vezes mais rápido, com o mesmo resultado: bots pensam mais rápido e o jogo pesa menos no celular.
- **Mesa nova:** as caçapas agora são buracos de verdade recortados no pano e na madeira, com parede de borracha escura, boca de couro e as tabelas abrindo em funil. A bola cai, quica no fundo e some. A tampa da Caçapa Fechada ficou fina, no nível da madeira.
- **Sons novos** gravados de sinuca de verdade (Freesound, CC0): tacada, 6 batidas de bola diferentes, tabela e caçapa.
- Ícones da interface no padrão Material (cheios e arredondados), com um olho no lugar da câmera de cinema.
- A câmera só vai para a primeira pessoa quando o seu personagem chega no lugar da tacada; até lá ela acompanha a chegada.
- Ninguém fica parado perto de quem vai tacar, e quem estiver na frente da sua visão some enquanto você mira.
- Quem assiste fica mais afastado da mesa, sem ocupar o canto da tela na sua mira. Na Jornada, nenhum adversário aparece com o mesmo personagem que você.
- Pose de tacada mais aberta: os braços não entram mais na mesa e as mãos ficam sempre acima da madeira.
- No fim da tacada o personagem levanta e pega o próprio taco antes do taco da mesa sumir.
- As partidas rápidas podem ser jogadas com ou sem cartas.
- Sair no meio de uma partida da Jornada custa 1 vida (o jogo avisa antes).

## [0.7.1] - 2026-12-22

### Mudou
- Câmera da tacada em primeira pessoa, centralizada no taco. O seu personagem some enquanto você mira, para a cabeça não tapar a bola.
- Ícones da interface trocados por ícones prontos (game-icons.net e Kenney): coroa, moedas, pausa, cartas, câmera, chat e modos de jogo.

## [0.7.0] - 2026-12-19

### Mudou
- Personagens prontos da Kenney (Mini Characters, CC0) no lugar dos bonecos feitos no código, com rosto, roupa e animações de verdade. A personalização escolhe entre 13 personagens.
- Pose de tacada: corpo de lado, mão da frente apoiando o taco e a de trás no cabo. Câmera da tacada por cima do ombro.
- Cada personagem carrega o próprio taco; o taco não teleporta mais no fim da jogada.
- Sons de tacada, batida entre bolas, caçapa e vitória trocados por gravações reais (Pixabay). A música continua.

### Corrigido
- Sombra da bolinha de efeito.

## [0.6.0] - 2026-12-19

Visual e som novos: personagens animados de verdade, salão aconchegante e sons gravados. Tudo com assets 100% gratuitos (CC0).

### Adicionado
- **Personagens animados com esqueleto** (Universal Animation Library, Quaternius, CC0): andam em volta da mesa até o lugar da tacada, ficam parados de jeitos diferentes, comemoram, reclamam da falta e dançam na vitória.
- **Pose de tacada nova:** o personagem fica fora da mesa, inclina o tronco e segura o taco com as duas mãos, do lado direito do corpo. Com a bola longe da borda, o taco ganha um prolongador.
- **Salão novo:** sofás, poltrona, estantes, quadros, luminárias e cactos (KayKit Furniture Bits, CC0), janelas com pôr do sol, letreiros neon "SINUCA" e "BAR", balcão com banquetas e garrafas e tapete roxo.
- **Bolas numeradas** de 1 a 15, com verniz brilhante e sombra no pano.
- **Efeitos:** rastro nas bolas rápidas, faíscas na batida, confete quando a bola cai e pó de giz na tacada.
- **Sons gravados** de tacada, batida entre bolas, tabela e caçapa, com várias versões de cada um. Jazz de fundo e burburinho do salão durante a partida.

### Mudado
- Mesa caprichada: feltro com textura, madeira envernizada com borda arredondada, diamantes de madrepérola, pés torneados e caçapas de couro. As medidas continuam as mesmas.
- Taco detalhado, com ponta de giz, haste clara, junta de latão e cabo com couro.
- Luz quente com sombra sobre a mesa e neon roxo e rosa no salão. A imagem ganhou tonemap, brilho, névoa leve e vinheta.
- O taco não sai mais da boca do personagem e não atravessa a mesa.

## [0.5.0] - 2026-12-19

Sinuca mais gostosa de jogar: física nova, efeito na branca e tacada animada.

### Adicionado
- **Efeito na branca:** seletor "Efeito" embaixo à esquerda na sua vez. Bater em cima faz a branca seguir, embaixo faz ela voltar, nos lados muda a saída da tabela. Clique duplo ou botão direito volta para o meio. A ponta do taco mostra onde vai bater.
- **Tacada animada:** o taco vai para frente acelerando, bate na branca e acompanha um pouco antes de sumir.
- Bola caindo na caçapa: ela escorrega para o buraco e afunda, em vez de sumir.
- Tremidinha na câmera nas tacadas fortes, nas batidas fortes e quando a bola cai.
- 6 testes novos da física (deslizar e rolar, stop, puxe, siga, efeito lateral e curva de força).

### Mudado
- **Física:** a bola agora desliza logo depois da tacada e só depois começa a rolar, como na sinuca de verdade. Rolando, ela perde pouca velocidade, então corre mais solta pela mesa. Na batida, a branca pode parar, voltar ou seguir dependendo do efeito.
- As bolas giram de verdade na tela: dá para ver a branca deslizando sem girar, girando para trás e o efeito lateral.
- **Força:** curva nova, com mais controle nas tacadas fracas e a força máxima mais forte.
- **Mesa mais baixa**, na altura da barriga dos personagens; eles não ficam mais com a cara na borda.
- Mirar ficou mais firme: a câmera acompanha o taco sem atraso.
- Bots jogam mais rápido e calculam a força com a física nova.

## [0.4.0] - 2026-12-19

Câmera nova, sons e música.

### Adicionado
- Efeitos sonoros gerados no próprio jogo: tacada, bolas batendo (volume pela força da batida), tabela, bola caindo na caçapa, falta, vitória, aviso da sua vez e clique nos botões.
- Música de fundo lo-fi em loop, também gerada no jogo.
- Tela de Configurações com volume da música e dos efeitos (fica salvo).
- Câmera livre para assistir a vez dos outros: arrastar para andar em volta da mesa e roda do mouse (ou pinça) para aproximar.
- Mãos do jogador e taco novo (ponteira azul, madeira clara e cabo escuro).

### Mudado
- **Sua vez:** a câmera fica atrás do taco, centralizada na branca, mostrando só a mão de apoio e o taco. Não tem mais troca de câmera na sua vez.
- **Mira:** arrastar para os lados gira o taco; arrastar para baixo puxa o taco e soltar dá a tacada. A barra da direita continua funcionando.
- **Vez dos outros e bolas rolando:** dá para escolher entre ver de cima ou andar em volta da mesa (botão de câmera ou tecla V).
- Personagens mais fofos: pernas mais curtas e corpo mais cheio.
- Quem está jogando fica mais longe da borda e inclina menos, sem entrar na mesa.

## [0.3.0] - 2026-12-19

Personagens melhores, ainda feitos no código (sem modelos 3D externos).

### Mudado
- Sombreado de desenho animado (toon) e contorno preto em todos os personagens.
- Rosto novo: olhos grandes de anime com íris e dois brilhos, pálpebra, sobrancelhas grossas com expressão, nariz, boca e bochecha rosada.
- Cabelo cacheado com cachos maiores em tons diferentes, franja caindo na testa. Cabelo longo e curto com mais volume.
- Moletom com gola de capuz, capuz nas costas, cordões, bolso canguru, barra e punhos. Calça com punho no tornozelo.
- Tênis com sola branca grossa e parte de cima colorida.
- Boné do DJ branco com aba preta e arco do fone por cima da cabeça.
- Personagens do lobby reposicionados para todos aparecerem.

### Corrigido
- Botão "Jogar" mostrava um quadrado no lugar da seta na versão Web (a fonte da Web não tem esse símbolo).

## [0.2.1] - 2026-12-19

### Corrigido
- Build da Web falhava no GitHub Actions por exigir compressão de textura ETC2/ASTC. Agora as Releases saem com Web, Windows e Linux.

## [0.2.0] - 2026-12-19

Visual novo seguindo a arte de referência (`docs/concept/art_direction.png`).

### Adicionado
- Salão de sinuca 3D: chão de tábuas, paredes roxas com lambri, faixas de neon, janelas, luminária em cima da mesa, sofás, balcão, plantas e suporte de tacos.
- Mesa nova: madeira com friso, marcadores (diamantes), pés até o chão e caçapas com borda de couro.
- 4 personagens chibi feitos com formas simples (Cacheado, Rubi, DJ e Sombra). São provisórios até termos modelos 3D.
- Lobby no estilo da arte: card do jogador com nível e XP, moedas, menu lateral (Jogar, Personalizar, Loja, Configurações, Sair) e o banner "Desafie seus amigos!".
- Tela "Modos de Jogo" com cards: Clássico (1v1 contra bot), 2x2, Tempo e Desafio (esses dois em breve), dificuldade dos bots e 2 jogadores no mesmo aparelho.
- Tela "Personagens": escolher o personagem, a cor da roupa e o nome. Fica salvo no aparelho.
- HUD da partida: placar com retrato 3D de cada lado, pontos, "vs", tempo de jogo, botão de pausa e botões redondos (cartas, câmera e chat; cartas e chat em breve).
- Câmera por cima do ombro do personagem, que aparece mirando atrás da branca. A tecla V ou o botão de mira troca para a visão de cima.
- Barra de força vertical na direita: arraste para baixo e solte para tacar (funciona no toque).
- Moedas e XP no fim da partida, com subida de nível.

### Mudado
- Na visão do ombro, arrastar para os lados gira o taco. Na visão de cima continua o jeito antigo (apontar e arrastar para trás).

## [0.1.0] - 2026-12-19

Primeiro protótipo jogável (Fase 1 + Fase 2 + começo da Fase 4).

### Adicionado
- Mesa 3D simples (low-poly) com 6 caçapas, tabelas e taco.
- Física 2D própria e determinística a 120 Hz (4 subpassos): atrito, colisão bola-bola, tabelas, pontas das caçapas e caçapas. Não usa a física 3D da Godot.
- Mira **sem linha guia**: o mouse/dedo gira o taco em volta da branca; clicar e **arrastar para trás** define a força; soltar dá a tacada. Botão direito/Esc cancela. Setas ajustam a mira fino (Shift = mais fino).
- Regras da bola 8 simplificadas: saída, mesa aberta, grupos (lisas/listradas), faltas (branca encaçapada, não acertar nada, acertar a bola errada primeiro), vitória e derrota com a 8.
- Bot com 3 dificuldades (Fácil, Médio, Difícil): escolhe bola e caçapa, testa tacadas na própria simulação e erra de acordo com a dificuldade.
- Modos: 1v1 contra bot, 2v2 (você + bot aliado contra 2 bots, ordem A1 → B1 → A2 → B2) e 2 jogadores no mesmo aparelho.
- HUD: vez de quem, grupos e bolas restantes, barra de força, mensagens de falta.
- 13 testes automáticos da simulação, regras e bot (`tests/run_tests.gd`).
- Presets de exportação (Web, Windows, Linux) e GitHub Actions que roda os testes e, em cada tag `v*`, gera os builds, cria a Release e publica a versão Web.

### Simplificações conhecidas
- Na falta, a vez passa; se a branca caiu, ela volta para o head spot (ainda não tem "bola na mão" livre).
- Não precisa cantar a caçapa.
- Sem efeito (spin) na bola por enquanto.
