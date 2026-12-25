extends Control

var depth_label: Label
var biome_label: Label
var coins_label: Label
var bag_label: Label
var bag_bar: ProgressBar
var dur_label: Label
var dur_bar: ProgressBar
var drill_label: Label
var panel: PanelContainer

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
	margin.add_theme_constant_override("margin_left", 22)
	margin.add_theme_constant_override("margin_right", 22)
	margin.add_theme_constant_override("margin_top", 18)
	add_child(margin)
	var top := VBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(top)
	panel = PanelContainer.new()
	panel.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", UiStyle.style_box(Color(0.035, 0.07, 0.125, 0.9), 20, Color("2c4a6b"), 2, 20.0, 14.0))
	top.add_child(panel)
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(vbox)

	var row1 := HBoxContainer.new()
	row1.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(row1)
	depth_label = UiStyle.label("ГЛУБИНА 0 м", 32, UiStyle.TEAL)
	row1.add_child(depth_label)
	row1.add_child(UiStyle.spacer())
	coins_label = UiStyle.label("◈ 0", 28, UiStyle.AMBER)
	row1.add_child(coins_label)

	biome_label = UiStyle.label("Верхний слой", 20, UiStyle.MUTED)
	vbox.add_child(biome_label)

	var row2 := HBoxContainer.new()
	row2.add_theme_constant_override("separation", 12)
	row2.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(row2)
	row2.add_child(UiStyle.label("Рюкзак", 18, UiStyle.MUTED))
	bag_bar = UiStyle.bar(UiStyle.TEAL, 16.0)
	bag_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bag_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row2.add_child(bag_bar)
	bag_label = UiStyle.label("0 / 30", 18, UiStyle.TEXT)
	bag_label.custom_minimum_size = Vector2(84.0, 0.0)
	bag_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row2.add_child(bag_label)

	var row3 := HBoxContainer.new()
	row3.add_theme_constant_override("separation", 12)
	row3.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(row3)
	row3.add_child(UiStyle.label("Бур", 18, UiStyle.MUTED))
	dur_bar = UiStyle.bar(Color("4cd4a8"), 16.0)
	dur_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dur_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row3.add_child(dur_bar)
	dur_label = UiStyle.label("120", 18, UiStyle.TEXT)
	dur_label.custom_minimum_size = Vector2(84.0, 0.0)
	dur_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row3.add_child(dur_label)

	drill_label = UiStyle.label("", 18, UiStyle.MUTED)
	drill_label.clip_text = true
	vbox.add_child(drill_label)

func _refresh() -> void:
	if not is_node_ready():
		return
	var biome := DataDB.biome_at_depth(GameState.depth)
	depth_label.text = "ГЛУБИНА %d м" % GameState.depth
	coins_label.text = "◈ %d" % GameState.coins
	biome_label.text = "%s  ·  твёрдость x%.1f" % [str(biome.get("name", "")), float(biome.get("hardness", 1.0))]
	bag_label.text = "%d / %d" % [GameState.bag_used(), GameState.bag_capacity]
	bag_bar.value = clampf(float(GameState.bag_used()) / float(maxi(1, GameState.bag_capacity)), 0.0, 1.0)
	var ratio := 1.0
	if GameState.drill_max_durability > 0.0:
		ratio = clampf(GameState.drill_durability / GameState.drill_max_durability, 0.0, 1.0)
	dur_bar.value = ratio
	var dur_color := Color("4cd4a8") if ratio > 0.25 else UiStyle.DANGER
	dur_bar.add_theme_stylebox_override("fill", UiStyle.style_box(dur_color, 8))
	dur_label.text = "%d / %d" % [int(GameState.drill_durability), int(GameState.drill_max_durability)]
	var bp: Dictionary = DataDB.blueprint(GameState.equipped_blueprint)
	drill_label.text = "%s  ·  сила %.0f  ·  скорость %.1f  ·  аффиксы %d" % [
		str(bp.get("name", GameState.equipped_blueprint)),
		float(GameState.drill_stats.get("power", 0.0)),
		float(GameState.drill_stats.get("speed", 0.0)),
		GameState.drill_affixes.size()
	]
