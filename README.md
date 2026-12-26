# Taco Torto: Sinuca Roguelike

Sinuca 3D roguelike com cartas que mudam as regras. PC, celular e Web jogando juntos.

**Versão atual:** veja o [CHANGELOG](CHANGELOG.md). O jogo fica em 0.x até a 1.0.

## Jogar agora

<table>
<tr>
<td align="center" width="50%">
<a href="https://ocrazyoff.github.io/baianinho/TacoTorto.apk"><img src="assets/app_icon/icon_192.png" width="120" alt="Ícone do Taco Torto"></a><br>
<b>No celular Android</b><br><br>
<a href="https://ocrazyoff.github.io/baianinho/TacoTorto.apk"><b>⬇️ BAIXAR O APP (APK)</b></a>
</td>
<td align="center" width="50%">
<a href="https://ocrazyoff.github.io/baianinho/"><img src="assets/ui/logo.png" width="190" alt="Taco Torto"></a><br>
<b>No PC</b><br><br>
<a href="https://ocrazyoff.github.io/baianinho/"><b>▶️ JOGAR NO NAVEGADOR</b></a>
</td>
</tr>
</table>

O app e o site jogam juntos na mesma sala. O link do app baixa sempre a versão mais nova.

### Como instalar no Android
1. Toque em **Baixar o app** pelo celular. Se o navegador avisar que o arquivo pode ser perigoso, toque em **Baixar mesmo assim**: ele diz isso para todo app de fora da Play Store.
2. Abra o arquivo baixado, `TacoTorto.apk`.
3. Na primeira vez o Android pede permissão: toque em **Configurações**, ligue **Permitir desta fonte** e volte.
4. Toque em **Instalar**. Se o Play Protect perguntar, escolha **Instalar assim mesmo**.

Para atualizar, toque em **Atualizar** quando o jogo avisar que saiu uma versão nova: ele baixa e reabre sozinho. O progresso continua salvo. Quem tem uma versão antes da 0.20.0 precisa baixar e instalar por cima uma última vez.

As versões antigas, e as de Windows e Linux, ficam em [Releases](https://github.com/oCrazyoff/baianinho/releases).

## Abrir o projeto na Godot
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
