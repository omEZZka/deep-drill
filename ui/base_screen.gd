extends Control

signal open_craft(blueprint_id: String)
signal enter_mine

var summary: Label
var ore_list: Label
var drills_box: VBoxContainer
var scroll: ScrollContainer

func _ready() -> void:
	_build()
	EventBus.inventory_changed.connect(_refresh)
	EventBus.coins_changed.connect(func(_c: int) -> void: _refresh())
	EventBus.drill_changed.connect(_refresh)
	_refresh()

func _build() -> void:
	var bg := ColorRect.new()
	bg.color = Color("0a1422")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 30)
	margin.add_theme_constant_override("margin_right", 30)
	margin.add_theme_constant_override("margin_top", 34)
	margin.add_theme_constant_override("margin_bottom", 30)
	add_child(margin)

	scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	margin.add_child(scroll)
	var vbox := VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_theme_constant_override("separation", 14)
	scroll.add_child(vbox)

	var title := Label.new()
	title.text = "БАЗА  /  МАСТЕРСКАЯ"
	title.add_theme_font_size_override("font_size", 38)
	title.add_theme_color_override("font_color", Color("72dfc2"))
	vbox.add_child(title)

	summary = _label(24, Color("e0e7f0"))
	vbox.add_child(summary)
	ore_list = _label(21, Color("aeb8c4"))
	ore_list.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(ore_list)

	vbox.add_child(_button("ПРОДАТЬ ВСЮ РУДУ", Color("235d4c"), _on_sell))
	vbox.add_child(_button("РЕМОНТ БУРА", Color("263c57"), _on_repair))
	vbox.add_child(_button("УВЕЛИЧИТЬ РЮКЗАК", Color("263c57"), _on_upgrade))

	var section := Label.new()
	section.text = "ЧЕРТЕЖИ И БУРЫ"
	section.add_theme_font_size_override("font_size", 26)
	section.add_theme_color_override("font_color", Color("f0c45b"))
	vbox.add_child(section)

	drills_box = VBoxContainer.new()
	drills_box.add_theme_constant_override("separation", 10)
	vbox.add_child(drills_box)

	vbox.add_child(_button("В ШАХТУ", Color("1d6a5a"), func() -> void: enter_mine.emit()))

func _label(size: int, color: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l

func _button(text: String, color: Color, callback: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0.0, 76.0)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 23)
	b.add_theme_color_override("font_color", Color("f4f8ff"))
	b.add_theme_stylebox_override("normal", _style(color))
	b.add_theme_stylebox_override("hover", _style(color.lightened(0.12)))
	b.pressed.connect(callback)
	return b

func _style(color: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(14)
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	return sb

func _refresh() -> void:
	if not is_node_ready():
		return
	summary.text = "Монеты: %d     Глубина: %d / %d м     Рюкзак: %d / %d" % [GameState.coins, GameState.depth, GameState.max_depth, GameState.bag_used(), GameState.bag_capacity]
	var lines: Array[String] = []
	for id in DataDB.ore_ids():
		var ore_id := str(id)
		var ore_data: Dictionary = DataDB.ore(ore_id)
		lines.append("%s: %d" % [str(ore_data.get("name", ore_id)), int(GameState.inventory.get(ore_id, 0))])
	ore_list.text = " · ".join(lines)
	var repair := EconomyService.repair_cost()
	var upgrade := EconomyService.bag_upgrade_cost()
	for child in drills_box.get_children():
		child.queue_free()
	for id in DataDB.blueprint_ids():
		var bp_id := str(id)
		var bp: Dictionary = DataDB.blueprint(bp_id)
		var name := str(bp.get("name", bp_id))
		if GameState.owned_blueprints.has(bp_id):
			var verb := " ВЫБРАТЬ" if GameState.crafted_drills.has(bp_id) else " КОВАТЬ"
			var color := Color("3b614f") if GameState.equipped_blueprint == bp_id else Color("243b55")
			drills_box.add_child(_button(verb + ": " + name, color, _select_drill.bind(bp_id)))
		else:
			var cost := int(bp.get("unlock_cost", 0))
			drills_box.add_child(_button("КУПИТЬ: %s (%d ◈)" % [name, cost], Color("4a3d2b"), _buy_blueprint.bind(bp_id)))
	for child in vbox_container().get_children():
		if child is Button:
			var btn := child as Button
			if btn.text.begins_with("РЕМОНТ"):
				btn.text = "РЕМОНТ БУРА (%d ◈)" % repair
			elif btn.text.begins_with("УВЕЛИЧИТЬ"):
				btn.text = "УВЕЛИЧИТЬ РЮКЗАК (%d ◈)" % upgrade

func vbox_container() -> VBoxContainer:
	return drills_box.get_parent() as VBoxContainer

func _on_sell() -> void:
	EconomyService.sell_inventory()
	_refresh()

func _on_repair() -> void:
	EconomyService.repair_drill()
	_refresh()

func _on_upgrade() -> void:
	EconomyService.upgrade_bag()
	_refresh()

func _buy_blueprint(bp_id: String) -> void:
	if EconomyService.buy_blueprint(bp_id):
		_refresh()

func _select_drill(bp_id: String) -> void:
	if GameState.crafted_drills.has(bp_id):
		var crafted: Dictionary = GameState.crafted_drills[bp_id]
		var stats: Variant = crafted.get("stats", {})
		if typeof(stats) == TYPE_DICTIONARY:
			GameState.drill_stats = stats
		var aff: Variant = crafted.get("affixes", [])
		if typeof(aff) == TYPE_ARRAY:
			GameState.drill_affixes.assign(aff)
		GameState.equipped_blueprint = bp_id
		GameState.drill_max_durability = float(GameState.drill_stats.get("durability", 120.0))
		GameState.drill_durability = GameState.drill_max_durability
		EventBus.drill_changed.emit()
		SaveManager.save_game()
		_refresh()
	else:
		open_craft.emit(bp_id)
