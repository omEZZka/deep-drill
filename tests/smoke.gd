extends Node

var _failed := false

func _ready() -> void:
	_check_data()
	if _failed:
		return
	_check_crafting()
	if _failed:
		return
	_check_state_and_economy()
	if _failed:
		return
	GameState.reset()
	var main: Node2D = preload("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	await get_tree().process_frame
	await _check_hud(main)
	if _failed:
		return
	await _check_toast(main)
	if _failed:
		return
	await _check_world(main)
	if _failed:
		return
	await _check_checkpoint(main)
	if _failed:
		return
	await _check_pickup_landing(main)
	if _failed:
		return
	await _check_chest(main)
	if _failed:
		return
	await _check_screens(main)
	if _failed:
		return
	_check_corrupt_save()
	if _failed:
		return
	print("SMOKE_OK")
	get_tree().quit(0)

func check(condition: bool, message: String) -> void:
	if not condition:
		_failed = true
		push_error("SMOKE FAIL: " + message)
		get_tree().quit(1)

func _wait_physics(frames: int) -> void:
	for i in range(frames):
		await get_tree().physics_frame

func _check_data() -> void:
	check(DataDB.biomes.size() == 4, "4 biomes")
	check(DataDB.ores.size() == 8, "8 ores")
	check(DataDB.blueprints.size() == 4, "4 blueprints")
	check(DataDB.affixes.size() == 8, "8 affixes")
	check(str(DataDB.biome_at_depth(500).get("id", "")) == "abyss", "abyss biome")

func _check_crafting() -> void:
	var shape: Array = [[0, 0], [1, 0], [2, 0], [0, 1]]
	var full := shape
	for i in range(4):
		full = ShapeMath.rotate(full)
	check(ShapeMath.canonical(full) == ShapeMath.canonical(shape), "four rotations restore shape")
	var mask: Array = DataDB.blueprint("runner").get("mask", [])
	var mask_set := GridValidator.mask_cells(mask)
	var stone_shape := ShapeMath.normalize(DataDB.ore("stone").get("shape", []))
	check(GridValidator.can_place(stone_shape, Vector2i(1, 0), mask_set, {}), "can place")
	var placed: Array = [{"ore_id": "stone", "offset": Vector2i(1, 0), "cells": stone_shape}]
	check(GridValidator.validate_placement(placed, mask), "validate placement")
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var result: Dictionary = DrillForger.forge("runner", placed, rng)
	var aff: Array = result.get("affixes", [])
	check(aff.size() >= 1 and aff.size() <= 3, "1-3 affixes")
	var stats: Dictionary = result.get("stats", {})
	check(float(stats.get("power", 0.0)) > 8.0, "power boosted")

func _check_state_and_economy() -> void:
	GameState.reset()
	check(GameState.mode == GameState.Mode.MINE, "default mode MINE")
	GameState.inventory["stone"] = 12
	GameState.inventory["copper"] = 6
	check(GameState.bag_used() == 18, "bag weight")
	var earned: int = EconomyService.sell_inventory()
	check(earned > 0, "sell earns")
	check(GameState.bag_used() == 0, "bag cleared")
	check(GameState.coins == earned, "coins added")
	GameState.add_coins(1000)
	check(EconomyService.buy_blueprint("miner"), "buy blueprint")
	check(EconomyService.upgrade_bag(), "upgrade bag")
	check(GameState.bag_capacity == 40, "capacity 40")
	GameState.mine_pos = Vector2(333.0, 444.0)
	var snapshot: Dictionary = GameState.to_dict()
	GameState.from_dict(snapshot)
	check(GameState.bag_capacity == 40, "save/load capacity")
	check(GameState.coins == int(snapshot["coins"]), "save/load coins")
	check(GameState.mine_pos.distance_to(Vector2(333.0, 444.0)) < 0.01, "save/load checkpoint position")

func _check_hud(main: Node2D) -> void:
	var hud: Control = main.get("hud")
	check(hud != null, "hud exists")
	if hud == null:
		return
	check(hud.visible, "hud visible in mine")
	var panel: Variant = hud.get("panel")
	check(panel is PanelContainer, "hud panel exists")
	var pc := panel as PanelContainer
	check(pc.size.y > 60.0 and pc.size.y < 500.0, "hud panel compact height (got %.1f)" % pc.size.y)
	var vw := get_viewport().get_visible_rect().size.x
	check(pc.size.x < vw - 20.0, "hud panel not full width (panel=%.1f viewport=%.1f)" % [pc.size.x, vw])
	var player: Player = main.get("player")
	check(player != null, "player exists")
	if player != null:
		player.set_input_dir(Vector2i.DOWN)
		check(player.facing == Vector2i(0, 1), "facing set")

func _check_toast(main: Node2D) -> void:
	var toast: Variant = main.get("toast")
	check(toast != null, "toast layer exists")
	if toast == null:
		return
	EventBus.toast.emit("Проверка тоста")
	await get_tree().process_frame
	var tp: Variant = toast.get("_panel")
	check(tp is PanelContainer, "toast panel exists")
	if tp is PanelContainer:
		check((tp as PanelContainer).visible, "toast visible after emit")
		check((tp as PanelContainer).size.y > 20.0 and (tp as PanelContainer).size.y < 400.0, "toast panel compact")

func _check_world(main: Node2D) -> void:
	var w: WorldManager = main.get("world")
	check(w != null, "world manager exists")
	if w == null:
		return
	var player: Player = main.get("player")
	w.update_around(Vector2(416.0, 160.0))
	check(w.tile_at(0, 0) == "", "surface air")
	check(w.tile_at(6, 2) != "", "ground tile")
	check(w.is_solid(Vector2(416.0, 160.0)), "solid below spawn")
	await _wait_physics(45)
	check(absf(player.global_position.y - 106.0) < 4.0, "player rests on surface (y=%.1f)" % player.global_position.y)
	var broken := false
	for i in range(40):
		if w.damage_at(Vector2(416.0, 160.0), 5.0):
			broken = true
			break
	check(broken, "tile breaks")
	await get_tree().process_frame
	check(get_tree().get_nodes_in_group("pickups").size() >= 1, "pickup dropped")
	check(GameState.mode == GameState.Mode.MINE, "mine mode default")
	EventBus.request_teleport.emit()
	check(GameState.mode == GameState.Mode.BASE, "teleport to base")
	var base: Control = main.get("base_screen")
	check(base != null and base.visible, "base screen visible")
	await get_tree().process_frame
	main.call("_enter_mine")
	await get_tree().process_frame
	check(GameState.mode == GameState.Mode.MINE, "back to mine")

func _check_checkpoint(main: Node2D) -> void:
	var w: WorldManager = main.get("world")
	var player: Player = main.get("player")
	EventBus.request_teleport.emit()
	check(GameState.mode == GameState.Mode.BASE, "at base before checkpoint")
	GameState.mine_pos = Vector2(416.0, 640.0)
	main.call("_enter_mine")
	await _wait_physics(8)
	check(GameState.mode == GameState.Mode.MINE, "checkpoint mine mode")
	check(absf(player.global_position.x - 416.0) < 2.5, "checkpoint x restored (x=%.1f)" % player.global_position.x)
	check(player.global_position.y >= 630.0 and player.global_position.y <= 695.0, "checkpoint y restored (y=%.1f)" % player.global_position.y)
	check(not w.is_solid(player.global_position), "checkpoint cell is not solid")
	check(GameState.depth >= 8, "depth reflects checkpoint (depth=%d)" % GameState.depth)

func _check_pickup_landing(main: Node2D) -> void:
	var w: WorldManager = main.get("world")
	var pickup := OrePickup.new()
	pickup.ore_id = "stone"
	pickup.amount = 1
	pickup.world = w
	pickup.position = Vector2(720.0, 20.0)
	main.add_child(pickup)
	await _wait_physics(70)
	check(is_instance_valid(pickup), "pickup alive after landing")
	if not is_instance_valid(pickup):
		return
	check(pickup.global_position.y > 90.0 and pickup.global_position.y < 135.0, "pickup landed on ground (y=%.1f)" % pickup.global_position.y)
	pickup.queue_free()

func _check_chest(main: Node2D) -> void:
	var coins_before := GameState.coins
	var chest := Chest.new()
	chest.position = Vector2(700.0, 100.0)
	main.add_child(chest)
	await get_tree().process_frame
	var pickups_before := get_tree().get_nodes_in_group("pickups").size()
	var opened := chest.hit(5.0)
	check(not opened, "chest survives small hit")
	opened = chest.hit(50.0)
	check(opened, "chest opens after big hit")
	check(GameState.coins > coins_before, "chest gives coins")
	check(get_tree().get_nodes_in_group("pickups").size() > pickups_before, "chest drops pickup")
	check(chest.hit(10.0) == false, "opened chest ignores hits")

func _check_screens(main: Node2D) -> void:
	var base: Variant = main.get("base_screen")
	var craft: Variant = main.get("craft_screen")
	check(base != null and craft != null, "screens exist")
	if base == null or craft == null:
		return
	EventBus.request_teleport.emit()
	await get_tree().process_frame
	check((base as Control).visible, "base visible")
	var craft_control := craft as Control
	craft_control.call("setup", "runner")
	(main.get("craft_screen") as Control).visible = true
	await get_tree().process_frame
	check((craft_control.get("grid_cells") as Dictionary).size() > 0, "craft grid built")
	craft_control.call("_select_ore", "stone")
	craft_control.call("_on_cell_pressed", Vector2i(1, 0))
	check((craft_control.get("placed") as Array).size() == 1, "craft placement works")
	craft_control.call("_clear")
	check((craft_control.get("placed") as Array).size() == 0, "craft clear works")
	craft_control.emit_signal("closed")
	await get_tree().process_frame
	check((base as Control).visible, "base visible after craft closed")
	(base as Control).emit_signal("enter_mine")
	await get_tree().process_frame
	check(GameState.mode == GameState.Mode.MINE, "enter mine from base")

func _check_corrupt_save() -> void:
	var f := FileAccess.open("user://save.json", FileAccess.WRITE)
	if f != null:
		f.store_string("{broken")
		f.close()
	SaveManager.load_game()
	check(GameState.coins == 0, "corrupt save resets state")
