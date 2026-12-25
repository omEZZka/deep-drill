class_name DrillController
extends RefCounted

static func dig(x: int, y: int) -> bool:
	if x < 0 or x >= BalanceConfig.GRID_W or y < 0:
		return false
	var key := "%d:%d" % [x, y]
	if GameState.mined_cells.has(key):
		return false
	var ore_id := MineGenerator.ore_at(x, y)
	if not GameState.add_ore(ore_id):
		return false
	GameState.mined_cells[key] = true
	return true
