class_name TableSkins
extends RefCounted
## Desenhos de mesa vendidos na loja, só dados. Quem aplica é o `TableView.dress`. Só muda a
## cor e o desenho: tamanho, caçapas e física são os mesmos.
##
## felt: cor do pano (escura, para as bolas aparecerem); pattern: desenho do felt.gdshader
## (veja lá), com a segunda cor em `ink` e a força em `amount`, sempre discreta; wood: os dois
## tons da madeira; dark: os da saia; trim: friso; rainbow: friso com luz que muda de cor.

const SKINS: Dictionary = {
	"table_beto": {"felt": Color(0.13, 0.014, 0.024), "pattern": 1, "ink": Color(0.5, 0.3, 0.26), "amount": 0.24,
		"wood": [Color(0.72, 0.45, 0.22), Color(0.52, 0.29, 0.12)], "dark": [Color(0.42, 0.06, 0.07), Color(0.28, 0.03, 0.04)], "trim": Color(0.95, 0.9, 0.78)},
	"table_cleide": {"felt": Color(0.1, 0.03, 0.17), "pattern": 2, "ink": Color(0.95, 0.5, 0.78), "amount": 0.3,
		"wood": [Color(0.78, 0.4, 0.42), Color(0.58, 0.24, 0.28)], "dark": [Color(0.4, 0.16, 0.3), Color(0.27, 0.09, 0.2)], "trim": Color(1.0, 0.8, 0.45)},
	"table_juninho": {"felt": Color(0.07, 0.09, 0.13), "pattern": 3, "ink": Color(1.0, 0.8, 0.15), "amount": 0.2,
		"wood": [Color(0.72, 0.46, 0.07), Color(0.55, 0.31, 0.03)], "dark": [Color(0.1, 0.1, 0.12), Color(0.04, 0.04, 0.05)], "trim": Color(0.95, 0.68, 0.1)},
	"table_ze": {"felt": Color(0.11, 0.34, 0.15), "pattern": 4, "ink": Color(0.4, 0.45, 0.24), "amount": 0.6,
		"wood": [Color(0.55, 0.36, 0.2), Color(0.33, 0.2, 0.1)], "dark": [Color(0.3, 0.19, 0.1), Color(0.18, 0.11, 0.06)], "trim": Color(0.6, 0.48, 0.28)},
	"table_kyle": {"felt": Color(0.07, 0.045, 0.14), "pattern": 5, "ink": Color(0.45, 0.35, 1.0), "amount": 0.22,
		"wood": [Color(0.13, 0.12, 0.17), Color(0.07, 0.06, 0.1)], "dark": [Color(0.08, 0.07, 0.11), Color(0.04, 0.035, 0.06)], "trim": Color(0.6, 0.4, 1.0), "rainbow": true},
	"table_brenda": {"felt": Color(0.03, 0.25, 0.52), "pattern": 6, "ink": Color(0.85, 0.93, 1.0), "amount": 0.5,
		"wood": [Color(0.2, 0.2, 0.23), Color(0.12, 0.12, 0.14)], "dark": [Color(0.1, 0.1, 0.12), Color(0.06, 0.06, 0.07)], "trim": Color(0.85, 0.88, 0.95)},
	"table_tony": {"felt": Color(0.02, 0.22, 0.24), "pattern": 7, "ink": Color(0.0, 0.06, 0.07), "amount": 0.55,
		"wood": [Color(0.32, 0.12, 0.07), Color(0.19, 0.06, 0.035)], "dark": [Color(0.11, 0.07, 0.06), Color(0.06, 0.04, 0.035)], "trim": Color(0.9, 0.65, 0.25)},
	"table_rex": {"felt": Color(0.035, 0.08, 0.3), "pattern": 8, "ink": Color(1.0, 0.78, 0.25), "amount": 0.5,
		"wood": [Color(0.75, 0.75, 0.78), Color(0.63, 0.64, 0.7)], "dark": [Color(0.05, 0.09, 0.3), Color(0.03, 0.05, 0.2)], "trim": Color(1.0, 0.76, 0.25)},
	"table_kenji": {"felt": Color(0.17, 0.19, 0.06), "pattern": 9, "ink": Color(0.03, 0.05, 0.03), "amount": 0.7,
		"wood": [Color(0.78, 0.64, 0.36), Color(0.6, 0.45, 0.22)], "dark": [Color(0.42, 0.05, 0.06), Color(0.27, 0.03, 0.04)], "trim": Color(0.9, 0.2, 0.2)},
	"table_aoi": {"felt": Color(0.085, 0.1, 0.15), "pattern": 10, "ink": Color(0.5, 0.4, 0.85), "amount": 0.4,
		"wood": [Color(0.36, 0.33, 0.46), Color(0.25, 0.22, 0.34)], "dark": [Color(0.1, 0.085, 0.14), Color(0.05, 0.045, 0.08)], "trim": Color(0.78, 0.76, 0.9)},
	"table_ryuji": {"felt": Color(0.085, 0.045, 0.23), "pattern": 11, "ink": Color(0.85, 0.8, 1.0), "amount": 0.3,
		"wood": [Color(0.42, 0.24, 0.72), Color(0.29, 0.15, 0.54)], "dark": [Color(0.09, 0.08, 0.12), Color(0.05, 0.045, 0.07)], "trim": Color(1.0, 0.78, 0.3)},
	"table_kurosawa": {"felt": Color(0.13, 0.135, 0.15), "pattern": 12, "ink": Color(0.95, 0.88, 0.7), "amount": 0.42,
		"wood": [Color(0.38, 0.05, 0.05), Color(0.22, 0.025, 0.03)], "dark": [Color(0.06, 0.06, 0.07), Color(0.03, 0.03, 0.035)], "trim": Color(0.95, 0.74, 0.3)},
}
