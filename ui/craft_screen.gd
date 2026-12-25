extends Control

signal closed

const CELL := 108.0

var blueprint_id := "runner"
var _mask: Array = []
var mask_set: Dictionary = {}
var mask_size := Vector2i.ZERO
var placed: Array = []
var selected_ore := "stone"
var rotation_steps := 0
var grid_cells: Dictionary = {}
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
		remove_child(child)
		child.queue_free()
	grid_cells.clear()
	var bp: Dictionary = DataDB.blueprint(blueprint_id)
	_mask = bp.get("mask", [])
	mask_set = GridValidator.mask_cells(_mask)
	var cols := 0
	for line in _mask:
		cols = maxi(cols, str(line).length())
	mask_size = Vector2i(cols, _mask.size())

	var bg := ColorRect.new()
	bg.color = UiStyle.BG
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_top", 22)
	margin.add_theme_constant_override("margin_bottom", 22)
	add_child(margin)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 12)
	margin.add_child(root)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 14)
	root.add_child(header)
	var back := UiStyle.button("НАЗАД", UiStyle.BTN, 22, 68.0)
	back.custom_minimum_size = Vector2(150.0, 68.0)
	back.pressed.connect(func() -> void:
		Sfx.play("click")
		closed.emit()
	)
	header.add_child(back)
	var title := UiStyle.label("КОВКА", 36, UiStyle.TEAL)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	header.add_child(UiStyle.chip(str(bp.get("name", blueprint_id)), UiStyle.CARD_LIGHT, UiStyle.AMBER, 21))

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)
	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 12)
	scroll.add_child(content)

	var grid_wrap := CenterContainer.new()
	content.add_child(grid_wrap)
	var grid := GridContainer.new()
	grid.columns = mask_size.x
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	grid_wrap.add_child(grid)
	for y in range(mask_size.y):
		for x in range(mask_size.x):
			var pos := Vector2i(x, y)
			var cell := Button.new()
			cell.focus_mode = Control.FOCUS_NONE
			cell.custom_minimum_size = Vector2(CELL, CELL)
			grid.add_child(cell)
			grid_cells[pos] = cell
			if not mask_set.has(pos):
				cell.disabled = true
				cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
				cell.add_theme_stylebox_override("normal", _cell_style(Color(0.055, 0.1, 0.175, 1.0), 12, Color(0, 0, 0, 0), 0))
				cell.add_theme_stylebox_override("disabled", _cell_style(Color(0.055, 0.1, 0.175, 1.0), 12, Color(0, 0, 0, 0), 0))
			else:
				cell.pressed.connect(_on_cell_pressed.bind(pos))

	var palette_title := UiStyle.label("РУДА ДЛЯ КОВКИ", 21, UiStyle.AMBER)
	content.add_child(palette_title)
	var palette_box := GridContainer.new()
	palette_box.columns = 4
	palette_box.add_theme_constant_override("h_separation", 8)
	palette_box.add_theme_constant_override("v_separation", 8)
	content.add_child(palette_box)
	for id in DataDB.ore_ids():
		var ore_id := str(id)
		var ore_data: Dictionary = DataDB.ore(ore_id)
		var ore_color := Color.html(str(ore_data.get("color", "#888888")))
		var shape_len: int = (ore_data.get("shape", []) as Array).size()
		var b := UiStyle.button("%s · %d" % [str(ore_data.get("name", ore_id)), shape_len], ore_color.darkened(0.58), 20, 70.0)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0.0, 70.0)
		if ore_id == selected_ore:
			b.add_theme_stylebox_override("normal", UiStyle.style_box(ore_color.darkened(0.35), 14, Color("eaf6ff"), 3, 10.0, 6.0))
			b.add_theme_stylebox_override("hover", UiStyle.style_box(ore_color.darkened(0.28), 14, Color("ffffff"), 3, 10.0, 6.0))
		b.pressed.connect(_select_ore.bind(ore_id))
		palette_box.add_child(b)

	var preview_card := UiStyle.panel(UiStyle.CARD, 18, 16.0)
	content.add_child(preview_card)
	var preview_box := VBoxContainer.new()
	preview_box.add_theme_constant_override("separation", 6)
	preview_card.add_child(preview_box)
	var stats_label := UiStyle.label("", 22, UiStyle.TEXT)
	preview_box.add_child(stats_label)
	var affix_label := UiStyle.label("", 19, UiStyle.MUTED)
	affix_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	preview_box.add_child(affix_label)
	var cost_label := UiStyle.label("", 20, UiStyle.AMBER)
	cost_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	preview_box.add_child(cost_label)

	var info_label := UiStyle.label("", 19, UiStyle.MUTED)
	content.add_child(info_label)

	var action_row := HBoxContainer.new()
	action_row.add_theme_constant_override("separation", 12)
	root.add_child(action_row)
	var rotate_btn := UiStyle.button("ПОВЕРНУТЬ", UiStyle.BTN, 23, 84.0)
	rotate_btn.pressed.connect(_rotate)
	action_row.add_child(rotate_btn)
	var clear_btn := UiStyle.button("ОЧИСТИТЬ", UiStyle.WARN, 23, 84.0)
	clear_btn.pressed.connect(_clear)
	action_row.add_child(clear_btn)
	var forge_btn := UiStyle.button("КОВАТЬ", UiStyle.PRIMARY, 28, 84.0)
	forge_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	forge_btn.pressed.connect(_forge)
	action_row.add_child(forge_btn)

	_refresh_all(stats_label, affix_label, cost_label, info_label)

func _cell_style(bg: Color, radius: int, border: Color, border_w: int) -> StyleBoxFlat:
	return UiStyle.style_box(bg, radius, border, border_w)

func _refresh_all(stats_label: Label, affix_label: Label, cost_label: Label, info_label: Label) -> void:
	if placed.size() > 40:
		placed = placed.slice(0, 40)
	var occupied := GridValidator.occupied_map(placed)
	for pos in grid_cells:
		var cell: Button = grid_cells[pos]
		if not mask_set.has(pos):
			continue
		if occupied.has(pos):
			var ore_id := str(occupied[pos])
			var ore_color := Color.html(str(DataDB.ore(ore_id).get("color", "#888888")))
			cell.add_theme_stylebox_override("normal", _cell_style(ore_color.darkened(0.12), 14, ore_color.lightened(0.35), 3))
			cell.add_theme_stylebox_override("hover", _cell_style(ore_color.darkened(0.02), 14, Color(1, 1, 1, 0.85), 3))
			cell.add_theme_stylebox_override("pressed", _cell_style(ore_color.darkened(0.28), 14, Color(1, 1, 1, 0.5), 3))
		else:
			cell.add_theme_stylebox_override("normal", _cell_style(Color("1c3150"), 14, Color("35588a"), 2))
			cell.add_theme_stylebox_override("hover", _cell_style(Color("26436b"), 14, Color("5b8cc4"), 2))
			cell.add_theme_stylebox_override("pressed", _cell_style(Color("152640"), 14, Color("5b8cc4"), 2))
	var ore_data: Dictionary = DataDB.ore(selected_ore)
	var preview := DrillForger.forge(blueprint_id, placed, _preview_rng)
	var stats: Dictionary = preview.get("stats", {})
	var total_cells := _total_cells()
	stats_label.text = "Сила %.1f  ·  скорость %.2f  ·  прочность %d\nМагнит %d  ·  цена руды +%d%%" % [
		float(stats.get("power", 0.0)),
		float(stats.get("speed", 0.0)),
		int(stats.get("durability", 0)),
		int(stats.get("magnet", 120.0)),
		int(round((float(stats.get("value_mult", 1.0)) - 1.0) * 100.0))
	]
	var affix_count := clampi(1 + total_cells / 8, 1, 3)
	affix_label.text = "Аффиксы при ковке: %d из 8 случайных (пассивные, при добыче и крите)" % affix_count
	var cost := DrillForger.material_cost(placed)
	var parts: Array[String] = []
	var enough := true
	for id in cost:
		var ore_id := str(id)
		var have := int(GameState.inventory.get(ore_id, 0))
		var need := int(cost[ore_id])
		if have < need:
			enough = false
		parts.append("%s %d/%d" % [str(DataDB.ore(ore_id).get("name", ore_id)), mini(have, need), need])
	if parts.is_empty():
		cost_label.text = "Затраты: размести фигуры на сетке"
		cost_label.add_theme_color_override("font_color", UiStyle.MUTED)
	elif enough:
		cost_label.text = "Затраты: " + " · ".join(parts) + "  — хватает"
		cost_label.add_theme_color_override("font_color", UiStyle.TEAL)
	else:
		cost_label.text = "Затраты: " + " · ".join(parts) + "  — не хватает руды"
		cost_label.add_theme_color_override("font_color", UiStyle.DANGER)
	info_label.text = "Выбрано: %s  ·  поворот %d°  ·  тап по клетке: поставить / убрать" % [
		str(ore_data.get("name", selected_ore)), rotation_steps * 90
	]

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
		Sfx.play("click")
		_rebuild()
		return
	var shape := _current_shape()
	var occupied := GridValidator.occupied_map(placed)
	if GridValidator.can_place(shape, pos, mask_set, occupied):
		placed.append({"ore_id": selected_ore, "offset": pos, "cells": shape})
		Sfx.play("click")
	else:
		EventBus.toast.emit("Фигура выходит за маску или пересекается с другой")
		Sfx.play("error")
	_rebuild()

func _select_ore(ore_id: String) -> void:
	selected_ore = ore_id
	rotation_steps = 0
	Sfx.play("click")
	_rebuild()

func _rotate() -> void:
	rotation_steps = (rotation_steps + 1) % 4
	Sfx.play("click")
	_rebuild()

func _clear() -> void:
	placed.clear()
	Sfx.play("click")
	_rebuild()

func _total_cells() -> int:
	var total := 0
	for item in placed:
		var entry: Dictionary = item
		total += (entry.get("cells", []) as Array).size()
	return total

func _forge() -> void:
	if not GridValidator.validate_placement(placed, _mask):
		EventBus.toast.emit("Размести хотя бы одну фигуру внутри маски")
		Sfx.play("error")
		return
	var cost := DrillForger.material_cost(placed)
	for id in cost:
		var ore_id := str(id)
		if int(GameState.inventory.get(ore_id, 0)) < int(cost[ore_id]):
			EventBus.toast.emit("Не хватает руды для ковки")
			Sfx.play("error")
			return
	for id in cost:
		var ore_id := str(id)
		GameState.inventory[ore_id] = int(GameState.inventory[ore_id]) - int(cost[ore_id])
	EventBus.inventory_changed.emit()
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var result := DrillForger.forge(blueprint_id, placed, rng)
	var stats: Variant = result.get("stats", {})
	var affixes: Array[String] = []
	var raw_affixes: Variant = result.get("affixes", [])
	if typeof(raw_affixes) == TYPE_ARRAY:
		for item in raw_affixes:
			affixes.append(str(item))
	if typeof(stats) == TYPE_DICTIONARY:
		GameState.install_drill(stats, affixes, blueprint_id)
	Sfx.play("forge")
	EventBus.screen_shake.emit(4.0)
	var descs: Array[String] = []
	var raw_descs: Variant = result.get("affix_descs", [])
	if typeof(raw_descs) == TYPE_ARRAY:
		for item in raw_descs:
			descs.append(str(item))
	EventBus.toast.emit("Бур выкован! " + ", ".join(descs))
	EventBus.save_requested.emit()
	closed.emit()
