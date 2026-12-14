## Autoload "Game": controles, estoque da vila e tabelas de dados (ofícios, receitas, melhorias).
extends Node

signal stock_changed

const START_STOCK := {"madeira": 8, "pedra": 0, "sal": 0, "brasa": 0}

## Força mínima de coleta para cada material (sal-cristal pede ferramenta de pedra).
const MIN_GATHER := {"madeira": 1, "pedra": 1, "sal": 3}

## Construções colocadas no mundo.
const COSTS := {
	"muro": {"madeira": 4},
	"torre": {"pedra": 6, "brasa": 2},
	"armadilha": {"madeira": 3, "pedra": 2},
}

## Ofícios (classes). "vida" multiplica a vida máxima; "recarga" é o tempo da habilidade Q.
const OFICIOS := {
	"fundidor": {
		"nome": "Fundidor",
		"papel": "Linha de frente",
		"desc": "Mais 25% de vida. Q: onda de choque que fere e atordoa Enfumados por perto.",
		"vida": 1.25,
		"recarga": 8.0,
		"cor": Color(0.75, 0.35, 0.2),
	},
	"armadilheiro": {
		"nome": "Armadilheiro",
		"papel": "Defesa da vila",
		"desc": "Torres pela metade do custo e armadilhas de espinhos (G). Q: armadilha grátis na sua frente.",
		"vida": 1.0,
		"recarga": 12.0,
		"cor": Color(0.3, 0.55, 0.3),
	},
}

## Armas feitas na forja. "coleta" é quanto material cada golpe tira de árvores e rochas.
const WEAPONS := {
	"machado_madeira": {"nome": "Machado de Madeira", "dano": 20.0, "alcance": 2.4, "recarga": 0.4, "coleta": 2, "custo": {}, "cor": Color(0.6, 0.45, 0.3), "tamanho": 1.0},
	"machado_pedra": {"nome": "Machado de Pedra", "dano": 32.0, "alcance": 2.4, "recarga": 0.4, "coleta": 3, "custo": {"madeira": 8, "pedra": 6}, "cor": Color(0.62, 0.63, 0.67), "tamanho": 1.15},
	"martelo_pedra": {"nome": "Martelo-Brasa", "dano": 48.0, "alcance": 2.9, "recarga": 0.6, "coleta": 3, "custo": {"madeira": 6, "pedra": 10, "brasa": 3}, "cor": Color(1.0, 0.5, 0.18), "tamanho": 1.5},
	"lanca_sal": {"nome": "Lança de Sal-Cristal", "dano": 42.0, "alcance": 3.6, "recarga": 0.35, "coleta": 4, "custo": {"madeira": 8, "sal": 8, "brasa": 4}, "cor": Color(0.95, 0.8, 0.88), "tamanho": 1.4},
}

## Armaduras. "vida" é a vida máxima base; "defesa" reduz o dano recebido.
const ARMORS := {
	"nenhuma": {"nome": "Roupa de viagem", "vida": 100.0, "defesa": 0.0, "custo": {}},
	"gibao_casca": {"nome": "Gibão de Casca", "vida": 140.0, "defesa": 0.0, "custo": {"madeira": 10}},
	"couraca_pedra": {"nome": "Couraça de Pedra", "vida": 190.0, "defesa": 0.2, "custo": {"madeira": 6, "pedra": 14, "brasa": 4}},
	"manto_sal": {"nome": "Manto de Sal", "vida": 230.0, "defesa": 0.3, "custo": {"pedra": 6, "sal": 12, "brasa": 6}},
}

## Níveis do Sino-Brasa. O índice 0 é o nível 1 (inicial).
const BELL_LEVELS := [
	{"vida": 600.0, "custo": {}, "desc": ""},
	{"vida": 900.0, "custo": {"pedra": 10, "brasa": 8}, "desc": "Vida 900 e o sino se recupera por completo."},
	{"vida": 1300.0, "custo": {"pedra": 15, "sal": 8, "brasa": 15}, "desc": "Vida 1300 e um pulso de brasa fere Enfumados perto do sino."},
]

const ACTIONS := {
	"move_up": [KEY_W, KEY_UP],
	"move_down": [KEY_S, KEY_DOWN],
	"move_left": [KEY_A, KEY_LEFT],
	"move_right": [KEY_D, KEY_RIGHT],
	"attack": [KEY_SPACE, KEY_J],
	"interact": [KEY_E],
	"skill": [KEY_Q],
	"build_wall": [KEY_B],
	"build_tower": [KEY_T],
	"build_trap": [KEY_G],
	"restart": [KEY_R],
}

var stock: Dictionary = START_STOCK.duplicate()


func _ready() -> void:
	for action in ACTIONS:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for key in ACTIONS[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = key
			InputMap.action_add_event(action, ev)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	InputMap.action_add_event("attack", click)


func reset() -> void:
	stock = START_STOCK.duplicate()
	stock_changed.emit()


func add(kind: String, amount: int) -> void:
	stock[kind] = int(stock.get(kind, 0)) + amount
	stock_changed.emit()


func can_pay(cost: Dictionary) -> bool:
	for k in cost:
		if int(stock.get(k, 0)) < int(cost[k]):
			return false
	return true


func pay_cost(cost: Dictionary) -> bool:
	if not can_pay(cost):
		return false
	for k in cost:
		stock[k] = int(stock[k]) - int(cost[k])
	stock_changed.emit()
	return true


func cost_str(cost: Dictionary) -> String:
	if cost.is_empty():
		return "grátis"
	var parts: PackedStringArray = []
	for k in cost:
		parts.append("%d %s" % [cost[k], k])
	return ", ".join(parts)


func cost_text(item: String) -> String:
	return cost_str(COSTS[item])
