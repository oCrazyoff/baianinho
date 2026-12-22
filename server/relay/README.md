# Servidor de salas

Liga os jogadores de uma sala pelo código e entrega as mensagens entre eles. Quem cria a
sala roda a partida no próprio aparelho (`net/match_server.gd`); este servidor não conhece
as regras da sinuca. Roda no plano gratuito da Cloudflare (Workers + Durable Objects):
se passar do limite do dia ele para até o dia seguinte, sem cobrar.

Para nunca chegar lá no meio de uma partida, o servidor soma o próprio gasto e, perto do
limite, para só de abrir salas novas. O jogo avisa a hora em que volta (00:00 UTC, 21h em
Brasília).

No ar em `wss://baianinho-salas.baianinho-salas.workers.dev`.

## Colocar no ar

Uma vez só, com uma conta gratuita da Cloudflare:

```
npm install
npx wrangler login    # abre o navegador para você entrar na sua conta
npx wrangler deploy   # mostra o endereço: https://baianinho-salas.<sua-conta>.workers.dev
```

Depois, ponha o endereço no `project.godot`, trocando `https://` por `wss://`:

```
[network]
room_server="wss://baianinho-salas.<sua-conta>.workers.dev"
```

O endereço não é segredo. A senha da Cloudflare fica só no seu PC, nunca no repositório.

## Testar no PC

```
npm test                                        # regras da sala
npx wrangler dev --port 8799                    # servidor local
node test/live.mjs ws://127.0.0.1:8799          # conversa de verdade com ele
```

Para abrir o jogo nesse servidor: `Godot --path . -- --server=ws://127.0.0.1:8799`.
`tests/online_check.gd` joga sozinho com dois ou mais jogos abertos.

## Trocar de servidor

O jogo só precisa de um WebSocket que fale as mensagens descritas em `src/room_core.js`.
Esse arquivo não depende da Cloudflare, então dá para levar a sala para um servidor próprio.
