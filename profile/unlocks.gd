class_name Unlocks
extends RefCounted
## Até a versão 1.0 tudo fica liberado, para testar: os mapas, sem nível nem moedas
## (pedido do dono, 22/12/2026). Na 1.0, é só trocar para `false`: níveis, preços e avisos
## de novidade voltam a valer. Os poderes e as cartas do deck não entram aqui: sempre se
## ganham na história.

static var all_open: bool = true
