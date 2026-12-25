extends CanvasLayer

signal direction_changed(direction: Vector2i)
signal drill_pressed
signal drill_released
signal teleport_pressed

const HIT_SIZE := 132

var _active: Dictionary = {}
var root: Control

func _ready() -> void:
	_build()

func _build() -> void:
	root = Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_left", 28)
	margin.add_theme_constant_override("margin_right", 28)
	margin.add_theme_constant_override("margin_bottom", 42)
	root.add_child(margin)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(row)

	var dpad := GridContainer.new()
	dpad.columns = 3
	dpad.add_theme_constant_override("h_separation", 8)
	dpad.add_theme_constant_override("v_separation", 8)
	dpad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(dpad)
	dpad.add_child(_blank())
	_add_direction(dpad, "↑", Vector2i.UP, Color("243b55"))
	dpad.add_child(_blank())
	_add_direction(dpad, "←", Vector2i.LEFT, Color("243b55"))
	_add_direction(dpad, "↓", Vector2i.DOWN, Color("243b55"))
	_add_direction(dpad, "→", Vector2i.RIGHT, Color("243b55"))

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(40.0, 0.0)
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(spacer)

	var actions := VBoxContainer.new()
	actions.add_theme_constant_override("separation", 12)
	actions.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(actions)
	var drill := _action_button("БУР", Color("1d6a5a"), Color("278b76"))
	drill.button_down.connect(func() -> void: drill_pressed.emit())
	drill.button_up.connect(func() -> void: drill_released.emit())
	actions.add_child(drill)
	var teleport := _action_button("БАЗА", Color("5c3a2e"), Color("7a4c3b"))
	teleport.pressed.connect(func() -> void: teleport_pressed.emit())
	actions.add_child(teleport)

func _blank() -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(HIT_SIZE, HIT_SIZE)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c

func _action_button(text: String, normal: Color, hover: Color) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(HIT_SIZE, HIT_SIZE)
	b.add_theme_font_size_override("font_size", 26)
	b.add_theme_color_override("font_color", Color("f4f8ff"))
	b.add_theme_stylebox_override("normal", _style(normal))
	b.add_theme_stylebox_override("hover", _style(hover))
	b.add_theme_stylebox_override("pressed", _style(hover.lightened(0.1)))
	return b

func _add_direction(parent: Control, text: String, direction: Vector2i, color: Color) -> void:
	var b := _action_button(text, color, color.lightened(0.12))
	b.add_theme_font_size_override("font_size", 36)
	b.button_down.connect(func() -> void: _set_dir(direction, true))
	b.button_up.connect(func() -> void: _set_dir(direction, false))
	parent.add_child(b)

func _set_dir(direction: Vector2i, down: bool) -> void:
	if down:
		_active[direction] = true
	else:
		_active.erase(direction)
	var combined := Vector2i.ZERO
	for dir in _active:
		combined += dir
	direction_changed.emit(combined)

func _style(color: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(20)
	sb.border_width_bottom = 5
	sb.border_color = color.darkened(0.35)
	return sb

func clear_input() -> void:
	_active.clear()
	direction_changed.emit(Vector2i.ZERO)

func set_controls_visible(value: bool) -> void:
	root.visible = value
