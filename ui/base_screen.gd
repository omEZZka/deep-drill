extends Control

signal open_craft(blueprint_id: String)
signal enter_mine

var _coins_label: Label
var _depth_label: Label
var _ore_rows: VBoxContainer
var _sell_button: Button
var _drill_title: Label
var _drill_stats: Label
var _drill_bar: ProgressBar
var _drill_dur: Label
var _drill_affix: Label
var _repair_button: Button
var _bag_title: Label
var _bag_bar: ProgressBar
var _bag_button: Button
var _bp_box: VBoxContainer
var _mine_button: Button

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build()
	EventBus.inventory_changed.connect(_refresh)
	EventBus.coins_changed.connect(func(_c: int) -> void: _refresh())
	EventBus.drill_changed.connect(_refresh)
	_refresh()

func _build() -> void:
	var bg := ColorRect.new()
	bg.color = UiStyle.BG
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var glow := ColorRect.new()
	glow.color = Color(0.37, 0.88, 0.75, 0.06)
	glow.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	glow.offset_bottom = 340.0
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(glow)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 26)
	margin.add_theme_constant_override("margin_right", 26)
	margin.add_theme_constant_override("margin_top", 24)
	margin.add_theme_constant_override("margin_bottom", 22)
	add_child(margin)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 14)
	margin.add_child(root)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 14)
	root.add_child(header)
	header.add_child(UiStyle.label("БАЗА", 44, UiStyle.TEAL))
	header.add_child(UiStyle.spacer())
	_depth_label = UiStyle.label("рекорд 0 м", 20, UiStyle.MUTED)
	_depth_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(_depth_label)
	_coins_label = UiStyle.label("◈ 0", 28, UiStyle.AMBER)
	header.add_child(_coins_label)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)
	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 14)
	scroll.add_child(content)

	var sell_card := UiStyle.panel()
	content.add_child(sell_card)
	var sell_box := VBoxContainer.new()
	sell_box.add_theme_constant_override("separation", 10)
	sell_card.add_child(sell_box)
	sell_box.add_child(UiStyle.label("РУДА В РЮКЗАКЕ", 22, UiStyle.AMBER))
	_ore_rows = VBoxContainer.new()
	_ore_rows.add_theme_constant_override("separation", 6)
	sell_box.add_child(_ore_rows)
	_sell_button = UiStyle.button("ПРОДАТЬ ВСЁ", UiStyle.PRIMARY, 26, 78.0)
	_sell_button.pressed.connect(_on_sell)
	sell_box.add_child(_sell_button)

	var drill_card := UiStyle.panel()
	content.add_child(drill_card)
	var drill_box := VBoxContainer.new()
	drill_box.add_theme_constant_override("separation", 8)
	drill_card.add_child(drill_box)
	_drill_title = UiStyle.label("БУР", 24, UiStyle.TEAL)
	drill_box.add_child(_drill_title)
	_drill_stats = UiStyle.label("", 21, UiStyle.TEXT)
	_drill_stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	drill_box.add_child(_drill_stats)
	var dur_row := HBoxContainer.new()
	dur_row.add_theme_constant_override("separation", 12)
	drill_box.add_child(dur_row)
	_drill_bar = UiStyle.bar(Color("4cd4a8"), 16.0)
	_drill_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_drill_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dur_row.add_child(_drill_bar)
	_drill_dur = UiStyle.label("", 20, UiStyle.TEXT)
	dur_row.add_child(_drill_dur)
	_drill_affix = UiStyle.label("", 19, UiStyle.MUTED)
	_drill_affix.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	drill_box.add_child(_drill_affix)
	_repair_button = UiStyle.button("РЕМОНТ", UiStyle.BTN, 24, 72.0)
	_repair_button.pressed.connect(_on_repair)
	drill_box.add_child(_repair_button)

	var bag_card := UiStyle.panel()
	content.add_child(bag_card)
	var bag_box := VBoxContainer.new()
	bag_box.add_theme_constant_override("separation", 8)
	bag_card.add_child(bag_box)
	_bag_title = UiStyle.label("РЮКЗАК", 24, UiStyle.TEAL)
	bag_box.add_child(_bag_title)
	_bag_bar = UiStyle.bar(Color("4cd4a8"), 16.0)
	bag_box.add_child(_bag_bar)
	_bag_button = UiStyle.button("УВЕЛИЧИТЬ РЮКЗАК", UiStyle.BTN, 24, 72.0)
	_bag_button.pressed.connect(_on_upgrade)
	bag_box.add_child(_bag_button)

	var bp_card := UiStyle.panel()
	content.add_child(bp_card)
	var bp_outer := VBoxContainer.new()
	bp_outer.add_theme_constant_override("separation", 12)
	bp_card.add_child(bp_outer)
	bp_outer.add_child(UiStyle.label("ЧЕРТЕЖИ И БУРЫ", 22, UiStyle.AMBER))
	_bp_box = VBoxContainer.new()
	_bp_box.add_theme_constant_override("separation", 12)
	bp_outer.add_child(_bp_box)

	_mine_button = UiStyle.button("В ШАХТУ", UiStyle.PRIMARY, 30, 96.0)
	_mine_button.pressed.connect(func() -> void: enter_mine.emit())
	root.add_child(_mine_button)

func _refresh() -> void:
	if not is_node_ready():
		return
	_coins_label.text = "◈ %d" % GameState.coins
	_depth_label.text = "рекорд %d м" % GameState.max_depth
	_refresh_sell()
	_refresh_drill()
	_refresh_bag()
	_refresh_blueprints()
	if GameState.depth > 0:
		_mine_button.text = "В ШАХТУ  ·  глубина %d м" % GameState.depth
	else:
		_mine_button.text = "В ШАХТУ"

func _refresh_sell() -> void:
	_clear(_ore_rows)
	var multiplier := float(GameState.drill_stats.get("value_mult", 1.0))
	var total := 0
	for id in DataDB.ore_ids():
		var ore_id := str(id)
		var count := int(GameState.inventory.get(ore_id, 0))
		if count <= 0:
			continue
		var ore_data: Dictionary = DataDB.ore(ore_id)
		var value := int(round(float(ore_data.get("value", 0)) * float(count) * multiplier))
		total += value
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		_ore_rows.add_child(row)
		row.add_child(UiStyle.color_dot(Color.html(str(ore_data.get("color", "#888888"))), 9.0))
		var name_label := UiStyle.label("%s  ×%d" % [str(ore_data.get("name", ore_id)), count], 21, UiStyle.TEXT)
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(name_label)
		row.add_child(UiStyle.label("+%d ◈" % value, 21, UiStyle.AMBER))
	if total == 0:
		_ore_rows.add_child(UiStyle.label("Пусто. Спустись в шахту и накопай руды.", 20, UiStyle.MUTED))
	_sell_button.disabled = total == 0
	if total > 0:
		_sell_button.text = "ПРОДАТЬ ВСЁ  +%d ◈" % total
	else:
		_sell_button.text = "НЕЧЕГО ПРОДАВАТЬ"

func _refresh_drill() -> void:
	var bp: Dictionary = DataDB.blueprint(GameState.equipped_blueprint)
	var stats: Dictionary = GameState.drill_stats
	_drill_title.text = "БУР: " + str(bp.get("name", GameState.equipped_blueprint))
	_drill_stats.text = "Сила %.1f  ·  скорость %.2f  ·  магнит %d  ·  цена руды +%d%%" % [
		float(stats.get("power", 8.0)),
		float(stats.get("speed", 1.2)),
		int(stats.get("magnet", 120.0)),
		int(round((float(stats.get("value_mult", 1.0)) - 1.0) * 100.0))
	]
	var ratio := 1.0
	if GameState.drill_max_durability > 0.0:
		ratio = clampf(GameState.drill_durability / GameState.drill_max_durability, 0.0, 1.0)
	_drill_bar.value = ratio
	var color := Color("4cd4a8") if ratio > 0.25 else UiStyle.DANGER
	_drill_bar.add_theme_stylebox_override("fill", UiStyle.style_box(color, 8))
	_drill_dur.text = "%d / %d" % [int(GameState.drill_durability), int(GameState.drill_max_durability)]
	if GameState.drill_affixes.is_empty():
		_drill_affix.text = "Аффиксов нет — выкуй бур в мастерской"
	else:
		var parts: Array[String] = []
		for id in GameState.drill_affixes:
			var affix: Dictionary = DataDB.affix_by_id(id)
			parts.append("%s (%s)" % [str(affix.get("name", id)), str(affix.get("desc", ""))])
		_drill_affix.text = "Аффиксы: " + " · ".join(parts)
	var cost := EconomyService.repair_cost()
	if cost <= 0:
		_repair_button.text = "БУР В ПОРЯДКЕ"
		_repair_button.disabled = true
	else:
		_repair_button.text = "РЕМОНТ БУРА  ·  %d ◈" % cost
		_repair_button.disabled = false

func _refresh_bag() -> void:
	_bag_title.text = "РЮКЗАК: %d / %d" % [GameState.bag_used(), GameState.bag_capacity]
	_bag_bar.value = clampf(float(GameState.bag_used()) / float(maxi(1, GameState.bag_capacity)), 0.0, 1.0)
	_bag_button.text = "УВЕЛИЧИТЬ РЮКЗАК +10  ·  %d ◈" % EconomyService.bag_upgrade_cost()

func _refresh_blueprints() -> void:
	_clear(_bp_box)
	for id in DataDB.blueprint_ids():
		var bp_id := str(id)
		var bp: Dictionary = DataDB.blueprint(bp_id)
		_bp_box.add_child(_make_blueprint_row(bp_id, bp))

func _make_blueprint_row(bp_id: String, bp: Dictionary) -> PanelContainer:
	var owned := GameState.owned_blueprints.has(bp_id)
	var crafted := GameState.crafted_drills.has(bp_id)
	var equipped := GameState.equipped_blueprint == bp_id
	var panel := UiStyle.panel(UiStyle.CARD_LIGHT, 16, 14.0, UiStyle.TEAL.darkened(0.45) if equipped else UiStyle.BORDER)
	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 14)
	panel.add_child(hbox)
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 5)
	hbox.add_child(left)
	left.add_child(UiStyle.label(str(bp.get("name", bp_id)), 24, UiStyle.TEXT))
	left.add_child(UiStyle.label("Сила %.0f  ·  скорость %.1f  ·  прочность %d" % [
		float(bp.get("power", 0.0)), float(bp.get("speed", 0.0)), int(bp.get("durability", 0))
	], 18, UiStyle.MUTED))
	var preview := MaskPreview.new()
	preview.setup(bp.get("mask", []), 12.0)
	left.add_child(preview)
	var btn: Button
	if equipped:
		btn = UiStyle.button("ЭКИПИРОВАН", UiStyle.TEAL_DARK, 20, 64.0)
		btn.disabled = true
	elif crafted:
		btn = UiStyle.button("ВЫБРАТЬ", UiStyle.PRIMARY, 20, 64.0)
		btn.pressed.connect(_select_drill.bind(bp_id))
	elif owned:
		btn = UiStyle.button("КОВАТЬ", UiStyle.GOLD_BTN, 20, 64.0)
		btn.pressed.connect(func() -> void: open_craft.emit(bp_id))
	else:
		btn = UiStyle.button("КУПИТЬ\n%d ◈" % int(bp.get("unlock_cost", 0)), Color("4a3d2b"), 19, 64.0)
		btn.pressed.connect(_buy_blueprint.bind(bp_id))
	btn.custom_minimum_size = Vector2(180.0, 64.0)
	btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hbox.add_child(btn)
	return panel

func _clear(node: Node) -> void:
	for child in node.get_children():
		node.remove_child(child)
		child.queue_free()

func _on_sell() -> void:
	var earned := EconomyService.sell_inventory()
	if earned > 0:
		Sfx.play("coin")
	_refresh()

func _on_repair() -> void:
	if EconomyService.repair_drill():
		Sfx.play("click")
	_refresh()

func _on_upgrade() -> void:
	if EconomyService.upgrade_bag():
		Sfx.play("coin")
	_refresh()

func _buy_blueprint(bp_id: String) -> void:
	if EconomyService.buy_blueprint(bp_id):
		Sfx.play("coin")
		_refresh()

func _select_drill(bp_id: String) -> void:
	if GameState.equip_crafted(bp_id):
		Sfx.play("click")
		_refresh()
