---
name: atualizar-site
description: Deixa a página de apresentação (/sobre/) em dia com o jogo. Use em todo lançamento de versão, antes da tag, e quando mudar carta, poder, modo, mapa, bola especial, loja, personagem ou visual que aparece na página.
---

# Manter a página de apresentação em dia

Pedido do dono (26/12/2026): sempre que o jogo tiver atualização, o site também é atualizado. Ele tem que estar 100% em dia.

A página só vai ao ar com a tag, então isto é feito **na branch do lançamento, antes da tag**. Um lançamento sem esta revisão para no GitHub Actions.

## Sai sozinho (não mexa à mão)

Versão e data, novidades de cada versão, nomes e textos das cartas e dos poderes, quantas são, tamanho do deck e lista de lugares. Vêm do `project.godot`, do `CHANGELOG.md`, de `cards/` e de `game/maps/map_catalog.gd` quando `site/build.mjs` roda.

## Passo a passo

1. Suba a versão no `project.godot`, feche a seção dela no `CHANGELOG.md` e ponha um nome curto, sem spoiler, em `site/titulos.json`.
2. Rode `node site/conferir.mjs`. Ele lista o que pode ter ficado velho.
3. Leia as novidades da versão e `site/page/index.html`. Mude o texto que deixou de ser verdade (modos, torneio, poderes, bolas especiais, loja, Android). Novidade que muda o jogo ganha lugar na página; ajuste pequeno fica só nas novidades.
4. Refaça só as imagens do que mudou na tela. Arquivo alterado sem diferença visível não pede foto nova. Os comandos estão no começo de cada arquivo:
   - Carta ou poder: `site/capture/cards.gd`.
   - Lugar novo ou mudado: `site/capture/scenes.gd`, cena `mapas`; salve como `site/page/media/mapa_<id>.webp`, 1280x720.
   - Personalizar: cena `telas`.
   - Vídeo e clipes: grave de novo todas as cenas que `site/capture/trailer.py` usa e rode o `trailer.py`, que também acerta os botões de cada parte. Mecânica nova que chame atenção: crie a cena e ponha no vídeo.
5. Ato novo da história: ponha os nomes de gente e lugar em `SPOILER`, no `site/build.mjs`.
6. Monte com `node site/build.mjs <pasta temporária>`, abra no navegador na largura de computador e de celular (390 px) e olhe tudo.
7. Só depois de olhar: `node site/conferir.mjs --revisado`. Comite o `site/revisao.json` junto.
8. Com a versão no ar, abra `https://ocrazyoff.github.io/baianinho/sobre/` e confira a versão, o vídeo e os botões.
9. Apague a pasta temporária e as gravações.

Não rode `--revisado` só para o GitHub passar. Se faltar tempo para refazer uma imagem, diga ao dono o que ficou velho.

## Regras da página

- Sem spoiler depois do Ato 1, em texto, foto ou vídeo.
- O app é só para Android; no computador se joga no navegador.
- Cores, letra e botões seguem o guia da interface (`docs/concept/ui_guide.png`).
- As músicas de `assets/audio/music/songs/` podem ser usadas no vídeo: o dono fez todas e disse que são livres.
