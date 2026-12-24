---
name: visao-1-0
description: Visão final do jogo para a versão 1.0 (arte de referência aprovada pelo dono). Use antes de qualquer trabalho de visual, UI, personagens, mapas, mesas, tacos, modos de jogo, lobby, loja ou HUD, e ao planejar o roadmap até a 1.0.
---

# Visão da versão 1.0

A imagem `visao_1_0.png` (nesta pasta; cópia em `docs/concept/art_direction.png`) é a **visão geral que o jogo tem que alcançar na 1.0**. O dono do projeto adorou os personagens, o cenário e o design inteiro e quer seguir essa imagem o máximo possível.

Antes de começar, abra a imagem com a ferramenta de leitura e compare o que vai ser feito com ela.

## Como usar esta visão

- Até a 1.0 o foco das versões 0.x é protótipo, estabilidade e jogabilidade. A imagem é o **destino**, não um requisito de cada versão.
- Toda decisão de visual ou de UI deve **aproximar** o jogo da imagem e nunca afastar.
- Quando algo da imagem ainda não existe no jogo, deixe o espaço preparado (botão "em breve", dado no perfil etc.) em vez de inventar outro caminho.
- Gráficos têm que continuar leves (celular e Web). Estilo low-poly/cartoon que lembre a imagem é melhor que realismo.

## O que a imagem mostra (checklist da 1.0)

### Lobby / Sala
- Salão de sinuca aconchegante: paredes roxas, neon roxo/rosa, luminárias quentes, janelas, plantas, chão de madeira.
- Personagens chibi do grupo em pé no salão, com o seu personagem em destaque.
- Card do jogador: coroa, nome, nível (Nv.) e barra de XP.
- Moedas no canto superior direito, com botão "+".
- Menu lateral: **Jogar** (laranja, destaque), Personalizar, Loja, Configurações, Sair.
- Sem o banner "Desafie seus amigos!" da arte: o dono tirou, porque Jogar já leva ao Online.

### Gameplay
- Câmera por cima do ombro do personagem, que segura o taco atrás da branca.
- Placar no topo: retrato de cada jogador, pontos, "vs" e o tempo.
- Barra de força vertical na direita, com degradê amarelo → laranja → vermelho e a bola branca como puxador.
- Botões redondos: mira/câmera no canto superior direito; taco (cartas), mira e chat no canto inferior direito.
- A linha tracejada aparece só com a carta que dá a linha guia (o padrão é sem linha).

### Personagens
- Estilo chibi (cabeça grande), roupas streetwear: moletom com coroa, tênis, bonés, fones, óculos escuros, cabelos variados (cacheado, rosa longo etc.).
- Muitos rostos e expressões para escolher.
- Abas de personalização: **Rosto, Roupas, Acessórios, Cores**.

### Mesas e Itens
- Mesas com cores de pano diferentes (verde, azul, vermelho, preto, roxo) e uma mesa neon.
- Tacos com vários designs.
- Conjuntos de bolas.

### Modos de Jogo
- **Clássico** ("Bata todas as bolas!"), **2x2** ("Jogue em dupla com um amigo!"), **Tempo** ("Faça o maior número de pontos!"), **Desafio** ("Complete objetivos especiais!").

### Ambientes (mapas)
- Salão roxo neon, praia ao pôr do sol, salão rústico com lareira e salão futurista azul neon.

### Estilo da UI
- Painéis roxo-escuros arredondados, títulos em amarelo/laranja em "etiquetas", fonte grossa, botão principal laranja, ícones simples e redondos.

## Estado atual

A interface já segue o guia `docs/concept/design_guide.pdf` (cores, fontes, telas inicial, sala, partida, pausa e resultado). Do guia ainda faltam: online (busca de partida, sala privada com código, convite, chat), loja de itens, roupas e acessórios, modos Tempo e Desafio, tamanho da interface, alto contraste e gráficos no modo leve.

Veja o `CHANGELOG.md` para saber o que já foi feito. Depois da v0.7.0 entraram cartas, Jornada e os mapas Praia, Chalé e Salão Futurista. Na v0.2.0 já existem: salão roxo, mesa de madeira, 4 personagens chibi feitos com primitivas (placeholder, trocar por `.glb`), lobby, modos de jogo, personalização básica, placar com retratos, barra de força e câmera por cima do ombro.
