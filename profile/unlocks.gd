class_name Unlocks
extends RefCounted
## Até a versão 1.0 tudo fica liberado, para testar: mapas e cartas, sem nível nem moedas
## (pedido do dono, 22/12/2026). Na 1.0, é só trocar para `false`: níveis, preços e avisos
## de novidade voltam a valer.

static var all_open: bool = true
