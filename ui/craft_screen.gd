extends Control

signal closed

var blueprint_id := "runner"
var _mask: Array = []
var mask_set: Dictionary = {}
var mask_size := Vector2i.ZERO
var placed: Array = []
var selected_ore := "stone"
var rotation_steps := 0
var grid_cells: Dictionary = {}
var palette_box: GridContainer
var stats_label: Label
var cost_label: Label
var rotation_label: Label
var _preview_rng := RandomNumberGenerator.new()

func _ready() -> void:
	_preview_rng.seed = 4242
	_rebuild()

func setup(bp_id: String) -> void:
	blueprint_id = bp_id
	placed.clear()
	selected_ore = "stone"
	rotation_steps = 0
	if is_node_ready():
		_rebuild()

func _rebuild() -> void:
	for child in get_children():
		child.queue_free()
	var bp: Dictionary = DataDB.blueprint(blueprint_id)
	_mask = bp.get("mask", [])
	mask_set = GridValidator.mask_cells(_mask)
	var cols := 0
	for line in _mask:
		cols = maxi(cols, str(line).length())
	mask_size = Vector2i(cols, _mask.size())
	grid_cells.clear()

	var bg := ColorRect.new()
	bg.color = Color("091321")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 28)
	margin.add_theme_constant_override("margin_right", 28)
	margin.add_theme_constant_override("margin_top", 30)
	margin.add_theme_constant_override("margin_bottom", 26)
	add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	margin.add_child(vbox)

	var header := HBoxContainer.new()
	vbox.add_child(header)
	var title := Label.new()
	title.text = "КОВКА: " + str(bp.get("name", blueprint_id))
	title.add_theme_font_size_override("font_size", 32)
	title.add_theme_color_override("font_color", Color("72dfc2"))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	var back := _button("НАЗАД", Color("4a2c36"), func() -> void: closed.emit())
	back.custom_minimum_size = Vector2(180.0, 64.0)
	header.add_child(back)

	rotation_label = Label.new()
	rotation_label.add_theme_font_size_override("font_size", 20)
	rotation_label.add_theme_color_override("font_color", Color("9fb2c9"))
	vbox.add_child(rotation_label)

	var grid := GridContainer.new()
	grid.columns = mask_size.x
	grid.add_theme_constant_override("h_separation", 4)
	grid.add_theme_constant_override("v_separation", 4)
	vbox.add_child(grid)
	for y in range(mask_size.y):
		for x in range(mask_size.x):
			var cell := Button.new()
			cell.focus_mode = Control.FOCUS_NONE
			cell.custom_minimum_size = Vector2(0.0, 78.0)
			cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			cell.disabled = not mask_set.has(Vector2i(x, y))
			cell.pressed.connect(_on_cell_pressed.bind(Vector2i(x, y)))
			grid.add_child(cell)
			grid_cells[Vector2i(x, y)] = cell

	var palette_title := Label.new()
	palette_title.text = "ПАЛИТРА РУДЫ"
	palette_title.add_theme_font_size_override("font_size", 22)
	palette_title.add_theme_color_override("font_color", Color("f0c45b"))
	vbox.add_child(palette_title)

	palette_box = GridContainer.new()
	palette_box.columns = 4
	palette_box.add_theme_constant_override("h_separation", 8)
	palette_box.add_theme_constant_override("v_separation", 8)
	vbox.add_child(palette_box)
	for id in DataDB.ore_ids():
		var ore_id := str(id)
		var ore_data: Dictionary = DataDB.ore(ore_id)
		var name := str(ore_data.get("name", ore_id))
		var shape_size: int = (ore_data.get("shape", []) as Array).size()
		var b := _button("%s (%d)" % [name, shape_size], Color.html(str(ore_data.get("color", "#888888"))).darkened(0.45), _select_ore.bind(ore_id))
		b.add_theme_font_size_override("font_size", 19)
		b.custom_minimum_size = Vector2(0.0, 66.0)
		palette_box.add_child(b)

	stats_label = Label.new()
	stats_label.add_theme_font_size_override("font_size", 21)
	stats_label.add_theme_color_override("font_color", Color("e0e7f0"))
	stats_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(stats_label)
	cost_label = Label.new()
	cost_label.add_theme_font_size_override("font_size", 19)
	cost_label.add_theme_color_override("font_color", Color("f4c96b"))
	cost_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(cost_label)

	var action_row := HBoxContainer.new()
	action_row.add_theme_constant_override("separation", 12)
	vbox.add_child(action_row)
	action_row.add_child(_button("ПОВЕРНУТЬ", Color("263c57"), _rotate))
	action_row.add_child(_button("ОЧИСТИТЬ", Color("4a2c36"), _clear))
	var forge := _button("КОВАТЬ", Color("1d6a5a"), _forge)
	forge.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	action_row.add_child(forge)

	_refresh_all()

func _button(text: String, color: Color, callback: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(150.0, 70.0)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 22)
	b.add_theme_color_override("font_color", Color("f4f8ff"))
	b.add_theme_stylebox_override("normal", _style(color))
	b.add_theme_stylebox_override("hover", _style(color.lightened(0.12)))
	b.pressed.connect(callback)
	return b

func _style(color: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(12)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	return sb

func _current_shape() -> Array:
	var ore_data: Dictionary = DataDB.ore(selected_ore)
	var shape := ShapeMath.normalize(ore_data.get("shape", [[0, 0]]))
	for i in range(rotation_steps % 4):
		shape = ShapeMath.rotate(shape)
	return shape

func _placement_at(pos: Vector2i) -> int:
	for i in range(placed.size()):
		var entry: Dictionary = placed[i]
		var offset: Vector2i = entry.get("offset", Vector2i.ZERO)
		var cells: Array = entry.get("cells", [])
		for c in cells:
			if ShapeMath._to_vec(c) + offset == pos:
				return i
	return -1

func _on_cell_pressed(pos: Vector2i) -> void:
	var existing := _placement_at(pos)
	if existing >= 0:
		placed.remove_at(existing)
		_refresh_all()
		return
	var shape := _current_shape()
	var occupied := GridValidator.occupied_map(placed)
	if GridValidator.can_place(shape, pos, mask_set, occupied):
		placed.append({"ore_id": selected_ore, "offset": pos, "cells": shape})
		_refresh_all()
	else:
		EventBus.toast.emit("Фигура выходит за маску или пересекается")

func _select_ore(ore_id: String) -> void:
	selected_ore = ore_id
	rotation_steps = 0
	_refresh_all()

func _rotate() -> void:
	rotation_steps = (rotation_steps + 1) % 4
	_refresh_all()

func _clear() -> void:
	placed.clear()
	_refresh_all()

func _refresh_all() -> void:
	var occupied := GridValidator.occupied_map(placed)
	for pos in grid_cells:
		var cell: Button = grid_cells[pos]
		if not mask_set.has(pos):
			cell.add_theme_stylebox_override("normal", _style(Color("0c1624")))
			cell.text = ""
			continue
		if occupied.has(pos):
			var ore_data: Dictionary = DataDB.ore(str(occupied[pos]))
			var color := Color.html(str(ore_data.get("color", "#888888")))
			cell.add_theme_stylebox_override("normal", _style(color))
			cell.text = ""
		else:
			cell.add_theme_stylebox_override("normal", _style(Color("20334b")))
			cell.text = ""
	var ore_data: Dictionary = DataDB.ore(selected_ore)
	rotation_label.text = "Выбрано: %s  •  поворот %d * 90°  •  тап по клетке = поставить / убрать" % [str(ore_data.get("name", selected_ore)), rotation_steps]
	var preview := DrillForger.forge(blueprint_id, placed, _preview_rng)
	var stats: Dictionary = preview.get("stats", {})
	stats_label.text = "Сила %.1f  •  Скорость %.2f  •  Прочность %d  •  Магнит %d\nАффиксы: %d (ролл при ковке)" % [float(stats.get("power", 0.0)), float(stats.get("speed", 0.0)), int(stats.get("durability", 0)), int(stats.get("magnet", 0)), clampi(1 + _total_cells() / 8, 1, 3)]
	var cost := DrillForger.material_cost(placed)
	var parts: Array[String] = []
	var enough := true
	for id in cost:
		var ore_id := str(id)
		var have := int(GameState.inventory.get(ore_id, 0))
		var need := int(cost[ore_id])
		if have < need:
			enough = false
		parts.append("%s %d/%d" % [str(DataDB.ore(ore_id).get("name", ore_id)), have, need])
	cost_label.text = "Затраты: " + (" · ".join(parts) if not parts.is_empty() else "нет") + ("" if enough else "   [НЕ ХВАТАЕТ]")

func _total_cells() -> int:
	var total := 0
	for item in placed:
		var entry: Dictionary = item
		total += (entry.get("cells", []) as Array).size()
	return total

func _forge() -> void:
	if not GridValidator.validate_placement(placed, _mask):
		EventBus.toast.emit("Размести хотя бы одну фигуру внутри маски")
		return
	var cost := DrillForger.material_cost(placed)
	for id in cost:
		var ore_id := str(id)
		if int(GameState.inventory.get(ore_id, 0)) < int(cost[ore_id]):
			EventBus.toast.emit("Не хватает руды для ковки")
			return
	for id in cost:
		var ore_id := str(id)
		GameState.inventory[ore_id] = int(GameState.inventory[ore_id]) - int(cost[ore_id])
	EventBus.inventory_changed.emit()
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var result := DrillForger.forge(blueprint_id, placed, rng)
	var stats: Variant = result.get("stats", {})
	var affixes: Array[String] = result.get("affixes", [])
	if typeof(stats) == TYPE_DICTIONARY:
		GameState.install_drill(stats, affixes, blueprint_id)
	var descs: Array[String] = result.get("affix_descs", [])
	EventBus.toast.emit("Бур выкован! Аффиксы: " + ", ".join(descs))
	EventBus.save_requested.emit()
	closed.emit()
