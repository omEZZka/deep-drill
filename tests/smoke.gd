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
	var main: Node2D = preload("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	await get_tree().process_frame
	await _check_world(main)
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
	var snapshot: Dictionary = GameState.to_dict()
	GameState.from_dict(snapshot)
	check(GameState.bag_capacity == 40, "save/load capacity")
	check(GameState.coins == int(snapshot["coins"]), "save/load coins")

func _check_world(main: Node2D) -> void:
	var w: WorldManager = main.get("world")
	check(w != null, "world manager exists")
	if w == null:
		return
	w.update_around(Vector2(416.0, 160.0))
	check(w.tile_at(0, 0) == "", "surface air")
	check(w.tile_at(6, 2) != "", "ground tile")
	check(w.is_solid(Vector2(416.0, 160.0)), "solid below spawn")
	var broken := false
	for i in range(40):
		if w.damage_at(Vector2(416.0, 160.0), 5.0):
			broken = true
			break
	check(broken, "tile breaks")
	await get_tree().process_frame
	check(get_tree().get_nodes_in_group("pickups").size() >= 1, "pickup dropped")
	GameState.set_mode(GameState.Mode.MINE)
	await get_tree().process_frame
	check(GameState.mode == GameState.Mode.MINE, "mine mode")
	EventBus.request_teleport.emit()
	check(GameState.mode == GameState.Mode.BASE, "teleport to base")

func _check_corrupt_save() -> void:
	var f := FileAccess.open("user://save.json", FileAccess.WRITE)
	if f != null:
		f.store_string("{broken")
		f.close()
	SaveManager.load_game()
	check(GameState.coins == 0, "corrupt save resets state")
