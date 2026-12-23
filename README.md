# Taco Torto: Sinuca Roguelike

Sinuca 3D roguelike com cartas que mudam as regras. PC, celular e Web jogando juntos.

**Versão atual:** veja o [CHANGELOG](CHANGELOG.md). O jogo fica em 0.x até a 1.0.

## Como jogar o protótipo
1. Abra o projeto na **Godot 4.8** e aperte **F5**.
2. Escolha a dificuldade e o modo.
3. Arraste para os lados para mirar. **Puxe a barra Força** para baixo e solte para tacar.

## Rodar os testes
```
Godot --headless --path . --script res://tests/run_tests.gd
```

## Versões e builds
- Cada mudança entra no `CHANGELOG.md` em **[Não lançado]**.
- Para lançar uma versão: mova as notas para `## [0.X.Y] - data`, atualize `application/config/version` no `project.godot`, faça commit e crie a tag `v0.X.Y`.
- O GitHub Actions gera os builds (Web, Windows, Linux e Android), cria a Release e publica a versão Web.

Detalhes de arquitetura em [CLAUDE.md](CLAUDE.md).
