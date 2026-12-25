extends Node

func _ready() -> void:
	var view: Control = preload("res://main.tscn").instantiate()
	add_child(view)
	await get_tree().process_frame
	await get_tree().process_frame

	GameState.depth = 0
	GameState.coins = 0
	GameState.bag = {"stone": 0, "copper": 0, "crystal": 0, "gold": 0}
	GameState.mined_cells = {}
	GameState.crafted.clear()
	GameState.drill_name = "Ручной бур"
	GameState.drill_power = 1
	view.player_y = 0
	view._refresh()

	view._dig_down()
	assert(GameState.mined_cells.size() == 1, "dig should mine one block")
	assert(view.player_y == 1, "player should descend after dig")
	assert(GameState.bag_used() == 1, "stone should be in bag")

	view._mine_cell(0, 5)
	assert(GameState.mined_cells.size() == 2, "cell tap should mine a block")

	view._move(Vector2i.RIGHT)
	assert(view.player_x == 7, "right move")
	view._move(Vector2i.LEFT)
	assert(view.player_x == 6, "left move")
	view._move(Vector2i.UP)
	assert(view.player_y == 0, "up move")

	view._open_base()
	assert(view.base_overlay.visible, "base overlay opens")
	assert(not view.base_overlay.visible == false, "sanity")
	var coins_before := GameState.coins
	view._sell_all()
	assert(GameState.coins > coins_before, "selling gives coins")
	assert(GameState.bag_used() == 0, "bag empty after sell")

	GameState.add_ore("stone", 5)
	GameState.add_ore("copper", 3)
	view._craft("Медный бур")
	assert("Медный бур" in GameState.crafted, "copper drill crafted")
	assert(GameState.drill_name == "Медный бур", "drill changed")
	assert(GameState.bag_used() == 0, "materials consumed")

	view._close_base()
	assert(not view.base_overlay.visible, "base overlay closes")

	assert(FileAccess.file_exists("user://save.json"), "save file exists")
	var saved: Variant = JSON.parse_string(FileAccess.get_file_as_string("user://save.json"))
	assert(typeof(saved) == TYPE_DICTIONARY, "save is valid json")
	assert(saved["drill_name"] == "Медный бур", "drill saved")
	print("SMOKE_OK")
	get_tree().quit()
