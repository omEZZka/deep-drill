extends Node

const SAVE_PATH := "user://save.json"

func _ready() -> void:
	load_game()

func save_game() -> void:
	var payload := {
		"depth": GameState.depth, "coins": GameState.coins, "bag": GameState.bag,
		"drill_name": GameState.drill_name, "drill_power": GameState.drill_power,
		"drill_speed": GameState.drill_speed, "mined_cells": GameState.mined_cells,
		"crafted": GameState.crafted
	}
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(payload))

func load_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if not file:
		return
	var data: Variant = JSON.parse_string(file.get_as_text())
	if typeof(data) != TYPE_DICTIONARY:
		return
	GameState.depth = int(data.get("depth", 0))
	GameState.coins = int(data.get("coins", 0))
	GameState.bag = data.get("bag", GameState.bag)
	GameState.drill_name = str(data.get("drill_name", "Ручной бур"))
	GameState.drill_power = int(data.get("drill_power", 1))
	GameState.drill_speed = float(data.get("drill_speed", 1.0))
	GameState.mined_cells = data.get("mined_cells", {})
	GameState.crafted.assign(data.get("crafted", []))
