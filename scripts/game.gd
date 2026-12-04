## Autoload "Game": controles e estoque da vila.
extends Node

signal stock_changed

const START_STOCK := {"madeira": 8, "pedra": 0, "brasa": 0}

const COSTS := {
	"muro": {"madeira": 4},
	"torre": {"pedra": 6, "brasa": 2},
}

const ACTIONS := {
	"move_up": [KEY_W, KEY_UP],
	"move_down": [KEY_S, KEY_DOWN],
	"move_left": [KEY_A, KEY_LEFT],
	"move_right": [KEY_D, KEY_RIGHT],
	"attack": [KEY_SPACE, KEY_J],
	"build_wall": [KEY_B, KEY_1],
	"build_tower": [KEY_T, KEY_2],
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


func can_afford(item: String) -> bool:
	var cost: Dictionary = COSTS[item]
	for k in cost:
		if int(stock.get(k, 0)) < int(cost[k]):
			return false
	return true


func pay(item: String) -> bool:
	if not can_afford(item):
		return false
	var cost: Dictionary = COSTS[item]
	for k in cost:
		stock[k] = int(stock[k]) - int(cost[k])
	stock_changed.emit()
	return true


func cost_text(item: String) -> String:
	var parts: PackedStringArray = []
	var cost: Dictionary = COSTS[item]
	for k in cost:
		parts.append("%d %s" % [cost[k], k])
	return ", ".join(parts)
