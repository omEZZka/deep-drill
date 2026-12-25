extends Control

var depth_label: Label
var biome_label: Label
var bag_label: Label
var coins_label: Label
var drill_label: Label
var durability_label: Label
var bar_fill: ColorRect

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build()
	EventBus.depth_changed.connect(func(_d: int) -> void: _refresh())
	EventBus.inventory_changed.connect(_refresh)
	EventBus.coins_changed.connect(func(_c: int) -> void: _refresh())
	EventBus.drill_changed.connect(_refresh)
	_refresh()

func _build() -> void:
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_left", 26)
	margin.add_theme_constant_override("margin_right", 26)
	margin.add_theme_constant_override("margin_top", 26)
	add_child(margin)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _panel_style())
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(panel)
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(vbox)

	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(row)
	depth_label = _label(30, Color("72dfc2"))
	depth_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(depth_label)
	coins_label = _label(26, Color("f0c45b"))
	row.add_child(coins_label)

	biome_label = _label(20, Color("9fb2c9"))
	vbox.add_child(biome_label)
	bag_label = _label(20, Color("e0e7f0"))
	vbox.add_child(bag_label)
	drill_label = _label(18, Color("c8d7ea"))
	vbox.add_child(drill_label)

	var bar := ColorRect.new()
	bar.custom_minimum_size = Vector2(0.0, 14.0)
	bar.color = Color("1b2738")
	vbox.add_child(bar)
	bar_fill = ColorRect.new()
	bar.add_child(bar_fill)
	bar_fill.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	bar_fill.color = Color("4cd4a8")

	durability_label = _label(18, Color("9fb2c9"))
	vbox.add_child(durability_label)

	var teleport := Button.new()
	teleport.text = "ТЕЛЕПОРТ НА БАЗУ"
	teleport.custom_minimum_size = Vector2(0.0, 66.0)
	teleport.add_theme_font_size_override("font_size", 22)
	teleport.add_theme_color_override("font_color", Color("fff5e6"))
	teleport.add_theme_stylebox_override("normal", _button_style(Color("6b3f32")))
	teleport.pressed.connect(func() -> void: EventBus.request_teleport.emit())
	vbox.add_child(teleport)

func _label(size: int, color: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func _panel_style() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.04, 0.08, 0.14, 0.88)
	sb.set_corner_radius_all(16)
	sb.border_color = Color("2c4a6b")
	sb.set_border_width_all(2)
	sb.content_margin_left = 20
	sb.content_margin_right = 20
	sb.content_margin_top = 16
	sb.content_margin_bottom = 16
	return sb

func _button_style(color: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(12)
	return sb

func _refresh() -> void:
	if not is_node_ready():
		return
	var biome := DataDB.biome_at_depth(GameState.depth)
	depth_label.text = "ГЛУБИНА %d м" % GameState.depth
	coins_label.text = "%d ◈" % GameState.coins
	biome_label.text = "%s  •  прочность x%.1f" % [str(biome.get("name", "")), float(biome.get("hardness", 1.0))]
	bag_label.text = "Рюкзак %d / %d" % [GameState.bag_used(), GameState.bag_capacity]
	var ratio := 1.0 if GameState.drill_max_durability <= 0.0 else clampf(GameState.drill_durability / GameState.drill_max_durability, 0.0, 1.0)
	bar_fill.anchor_right = ratio
	bar_fill.color = Color("4cd4a8") if ratio > 0.25 else Color("e05b5b")
	durability_label.text = "Прочность: %d / %d" % [int(GameState.drill_durability), int(GameState.drill_max_durability)]
	var bp: Dictionary = DataDB.blueprint(GameState.equipped_blueprint)
	drill_label.text = "%s  •  сила %.0f  скорость %.1f  аффиксов %d" % [str(bp.get("name", GameState.equipped_blueprint)), float(GameState.drill_stats.get("power", 0.0)), float(GameState.drill_stats.get("speed", 0.0)), GameState.drill_affixes.size()]
