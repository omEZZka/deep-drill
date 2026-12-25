extends Control

var player_x := 6
var player_y := 0
var cells: Dictionary = {}
var hud: Label
var depth_label: Label
var toast_label: Label
var mine_panel: Control
var base_overlay: Control
var base_info: Label

func _ready() -> void:
	player_y = GameState.depth
	_build_ui()
	EventBus.state_changed.connect(_refresh)
	EventBus.toast.connect(_show_toast)
	_refresh()

func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = Color("08111d")
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var margin := MarginContainer.new()
	add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 26)
	margin.add_theme_constant_override("margin_right", 26)
	margin.add_theme_constant_override("margin_top", 24)
	margin.add_theme_constant_override("margin_bottom", 18)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 10)
	margin.add_child(root)

	var header := HBoxContainer.new()
	root.add_child(header)
	var title := Label.new()
	title.text = "DEEP DRILL"
	title.add_theme_font_size_override("font_size", 36)
	title.add_theme_color_override("font_color", Color("72dfc2"))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	depth_label = Label.new()
	depth_label.add_theme_font_size_override("font_size", 22)
	depth_label.add_theme_color_override("font_color", Color("9fb2c9"))
	depth_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	header.add_child(depth_label)

	hud = Label.new()
	hud.add_theme_font_size_override("font_size", 21)
	hud.add_theme_color_override("font_color", Color("e0e7f0"))
	root.add_child(hud)

	mine_panel = Control.new()
	mine_panel.custom_minimum_size = Vector2(0, 320)
	mine_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mine_panel.clip_contents = true
	root.add_child(mine_panel)

	var grid := GridContainer.new()
	grid.columns = BalanceConfig.GRID_W
	grid.add_theme_constant_override("h_separation", 3)
	grid.add_theme_constant_override("v_separation", 3)
	mine_panel.add_child(grid)
	grid.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for y in range(BalanceConfig.GRID_H):
		for x in range(BalanceConfig.GRID_W):
			var cell := Button.new()
			cell.focus_mode = Control.FOCUS_NONE
			cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			cell.size_flags_vertical = Control.SIZE_EXPAND_FILL
			cell.pressed.connect(_mine_cell.bind(x, y))
			grid.add_child(cell)
			cells["%d:%d" % [x, y]] = cell

	var controls := HBoxContainer.new()
	controls.add_theme_constant_override("separation", 16)
	root.add_child(controls)

	var dpad := GridContainer.new()
	dpad.columns = 3
	dpad.add_theme_constant_override("h_separation", 6)
	dpad.add_theme_constant_override("v_separation", 6)
	controls.add_child(dpad)
	dpad.add_child(_spacer(88, 80))
	_add_dpad_button(dpad, "↑", Vector2i.UP)
	dpad.add_child(_spacer(88, 80))
	_add_dpad_button(dpad, "←", Vector2i.LEFT)
	_add_dpad_button(dpad, "↓", Vector2i.DOWN)
	_add_dpad_button(dpad, "→", Vector2i.RIGHT)

	var actions := VBoxContainer.new()
	actions.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	actions.add_theme_constant_override("separation", 6)
	controls.add_child(actions)
	var dig_button := _button("БУРИТЬ ВНИЗ", 86, Color("1d6a5a"), Color("278b76"))
	dig_button.add_theme_font_size_override("font_size", 26)
	dig_button.pressed.connect(_dig_down)
	actions.add_child(dig_button)
	var base_button := _button("НА БАЗУ", 74, Color("263c57"), Color("335273"))
	base_button.pressed.connect(_open_base)
	actions.add_child(base_button)

	toast_label = Label.new()
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_label.custom_minimum_size = Vector2(0, 30)
	toast_label.add_theme_font_size_override("font_size", 21)
	toast_label.add_theme_color_override("font_color", Color("f4c96b"))
	root.add_child(toast_label)

	_build_base_overlay()

func _build_base_overlay() -> void:
	base_overlay = Control.new()
	add_child(base_overlay)
	base_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.04, 0.07, 0.9)
	base_overlay.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var center := CenterContainer.new()
	base_overlay.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _panel_style())
	center.add_child(panel)

	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(840, 0)
	box.add_theme_constant_override("separation", 12)
	panel.add_child(box)

	var title := Label.new()
	title.text = "БАЗА  /  ВЕРСТАК"
	title.add_theme_font_size_override("font_size", 32)
	title.add_theme_color_override("font_color", Color("72dfc2"))
	box.add_child(title)

	base_info = Label.new()
	base_info.add_theme_font_size_override("font_size", 23)
	base_info.add_theme_color_override("font_color", Color("e0e7f0"))
	base_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(base_info)

	var sell := _button("Продать всю руду", 78, Color("263c57"), Color("335273"))
	sell.pressed.connect(_sell_all)
	box.add_child(sell)
	var craft_copper := _button("Собрать: Медный бур  (5 камня + 3 меди)", 78, Color("2c4a3c"), Color("3a6450"))
	craft_copper.pressed.connect(_craft.bind("Медный бур"))
	box.add_child(craft_copper)
	var craft_crystal := _button("Собрать: Кристальный бур  (6 меди + 4 кристалла)", 78, Color("2c4a3c"), Color("3a6450"))
	craft_crystal.add_theme_font_size_override("font_size", 20)
	craft_crystal.pressed.connect(_craft.bind("Кристальный бур"))
	box.add_child(craft_crystal)
	var back := _button("Вернуться в шахту", 72, Color("4a2c36"), Color("66394a"))
	back.pressed.connect(_close_base)
	box.add_child(back)

	base_overlay.visible = false

func _spacer(w: int, h: int) -> Control:
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(w, h)
	return spacer

func _add_dpad_button(parent: Control, text: String, direction: Vector2i) -> void:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(88, 80)
	b.add_theme_font_size_override("font_size", 34)
	b.add_theme_color_override("font_color", Color("f1f5fa"))
	b.add_theme_stylebox_override("normal", _style(Color("20344d"), 14))
	b.add_theme_stylebox_override("hover", _style(Color("2a4a6b"), 14))
	b.add_theme_stylebox_override("pressed", _style(Color("2d6a5d"), 14))
	b.pressed.connect(_move.bind(direction))
	parent.add_child(b)

func _button(text: String, height: int, normal: Color, hover: Color) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, height)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 23)
	b.add_theme_color_override("font_color", Color("f3f7fc"))
	b.add_theme_stylebox_override("normal", _style(normal, 14))
	b.add_theme_stylebox_override("hover", _style(hover, 14))
	b.add_theme_stylebox_override("pressed", _style(hover.lightened(0.12), 14))
	return b

func _style(color: Color, radius: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(radius)
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 6
	style.content_margin_bottom = 6
	return style

func _panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color("12233a")
	style.set_corner_radius_all(22)
	style.border_color = Color("2c4a6b")
	style.set_border_width_all(2)
	style.content_margin_left = 30
	style.content_margin_right = 30
	style.content_margin_top = 26
	style.content_margin_bottom = 26
	return style

func _cell_style(color: Color, highlight: bool) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(7)
	if highlight:
		sb.set_border_width_all(4)
		sb.border_color = Color("f5f8ff")
	return sb

func _refresh() -> void:
	if not is_node_ready():
		return
	depth_label.text = "глубина %d м" % player_y
	hud.text = "Монеты: %d      Рюкзак: %d / %d\n%s · мощность %d" % [GameState.coins, GameState.bag_used(), BalanceConfig.MAX_BAG, GameState.drill_name, GameState.drill_power]
	for key in cells:
		var parts: PackedStringArray = key.split(":")
		var x := int(parts[0])
		var row := int(parts[1])
		var cell: Button = cells[key]
		var abs_y := player_y + row
		var mined: bool = GameState.mined_cells.has("%d:%d" % [x, abs_y])
		var color := Color("0e1a29")
		if not mined:
			color = BalanceConfig.ORES[MineGenerator.ore_at(x, abs_y)].color
		var sb := _cell_style(color, x == player_x and row == 0)
		cell.add_theme_stylebox_override("normal", sb)
		cell.add_theme_stylebox_override("hover", sb)
		cell.add_theme_stylebox_override("pressed", sb)
		cell.add_theme_stylebox_override("disabled", sb)
		cell.disabled = mined
	if base_overlay != null and base_overlay.visible:
		_update_base_info()

func _mine_cell(x: int, row: int) -> void:
	if base_overlay.visible:
		return
	var abs_y := player_y + row
	if DrillController.dig(x, abs_y):
		_show_toast("Добыто: %s" % BalanceConfig.ORES[MineGenerator.ore_at(x, abs_y)].name)
		SaveManager.save_game()
		_refresh()

func _move(direction: Vector2i) -> void:
	if base_overlay.visible:
		return
	if direction.x != 0:
		player_x = clampi(player_x + direction.x, 0, BalanceConfig.GRID_W - 1)
	elif direction.y > 0:
		_dig_down()
		return
	elif direction.y < 0:
		player_y = maxi(0, player_y - 1)
		GameState.depth = player_y
		SaveManager.save_game()
	_refresh()

func _dig_down() -> void:
	if base_overlay.visible:
		return
	var abs_y := player_y
	if DrillController.dig(player_x, abs_y):
		_show_toast("Добыто: %s" % BalanceConfig.ORES[MineGenerator.ore_at(player_x, abs_y)].name)
		player_y += 1
		GameState.depth = player_y
		SaveManager.save_game()
	_refresh()

func _open_base() -> void:
	player_y = 0
	GameState.depth = 0
	SaveManager.save_game()
	base_overlay.visible = true
	_update_base_info()
	_refresh()

func _close_base() -> void:
	base_overlay.visible = false
	_refresh()

func _update_base_info() -> void:
	var lines: Array[String] = []
	lines.append("Монеты: %d" % GameState.coins)
	for ore_id in BalanceConfig.ORES:
		lines.append("%s: %d шт.  (цена %d)" % [BalanceConfig.ORES[ore_id].name, int(GameState.bag.get(ore_id, 0)), int(BalanceConfig.ORES[ore_id].price)])
	lines.append("")
	lines.append("Текущий бур: %s (мощность %d)" % [GameState.drill_name, GameState.drill_power])
	lines.append("Рюкзак: %d / %d" % [GameState.bag_used(), BalanceConfig.MAX_BAG])
	base_info.text = "\n".join(lines)

func _sell_all() -> void:
	var earned := TradeService.sell_inventory()
	if earned > 0:
		_show_toast("Продано руды на %d монет" % earned)
	else:
		_show_toast("Рюкзак пуст")
	_refresh()

func _craft(blueprint_name: String) -> void:
	if BlueprintService.craft(blueprint_name):
		_show_toast("Собран: %s" % blueprint_name)
	_refresh()

func _show_toast(message: String) -> void:
	if is_instance_valid(toast_label):
		toast_label.text = message
