class_name Unlocks
extends RefCounted
## Até a versão 1.0 tudo fica liberado, para testar: os mapas, sem nível nem moedas
## (pedido do dono, 22/12/2026). Na 1.0, é só trocar para `false`: níveis, preços e avisos
## de novidade voltam a valer. Os poderes e as cartas do deck não entram aqui: sempre se
## ganham na história.

static var all_open: bool = true

## Online com todas as cartas e todos os poderes, para testar tudo com os amigos (pedido do dono,
## 24/12/2026). O online tem então um deck e um poder só dele, e os da história não mudam. Na 1.0,
## é só trocar para `false`: volta a valer o que cada um liberou na história.
static var online_open: bool = true
