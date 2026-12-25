extends CanvasLayer

signal direction_changed(direction: Vector2i)
signal drill_pressed
signal drill_released
signal teleport_pressed

const HIT_SIZE := 132.0
const DRILL_SIZE := 156.0
const BASE_HEIGHT := 104.0
const BTN_GAP := 8.0

var _active: Dictionary = {}
var root: Control
var _drill_button: Button
var _base_button: Button

func _ready() -> void:
	layer = 3
	_build()

func _build() -> void:
	root = Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	row.offset_left = 24.0
	row.offset_right = -24.0
	row.offset_bottom = -34.0
	row.offset_top = -34.0 - (HIT_SIZE * 3.0 + BTN_GAP * 2.0 + 12.0)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(row)

	var dpad := GridContainer.new()
	dpad.columns = 3
	dpad.add_theme_constant_override("h_separation", int(BTN_GAP))
	dpad.add_theme_constant_override("v_separation", int(BTN_GAP))
	dpad.size_flags_vertical = Control.SIZE_SHRINK_END
	dpad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(dpad)
	dpad.add_child(_blank())
	_add_direction(dpad, "↑", Vector2i.UP)
	dpad.add_child(_blank())
	_add_direction(dpad, "←", Vector2i.LEFT)
	_add_direction(dpad, "↓", Vector2i.DOWN)
	_add_direction(dpad, "→", Vector2i.RIGHT)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(spacer)

	var actions := VBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_END
	actions.size_flags_vertical = Control.SIZE_SHRINK_END
	actions.add_theme_constant_override("separation", 14)
	actions.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(actions)

	_drill_button = _make_button("БУР", 36, Color(0.09, 0.5, 0.43, 0.94), Color("7ff0e0"), 34, Vector2(DRILL_SIZE, DRILL_SIZE))
	_drill_button.button_down.connect(func() -> void: drill_pressed.emit())
	_drill_button.button_up.connect(func() -> void: drill_released.emit())
	actions.add_child(_drill_button)

	_base_button = _make_button("БАЗА", 26, Color(0.42, 0.28, 0.16, 0.92), Color("e0a53a"), 26, Vector2(DRILL_SIZE, BASE_HEIGHT))
	_base_button.pressed.connect(func() -> void: teleport_pressed.emit())
	actions.add_child(_base_button)

func _blank() -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(HIT_SIZE, HIT_SIZE)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c

func _make_button(text: String, font_size: int, base: Color, border: Color, radius: int, min_size: Vector2) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = min_size
	b.add_theme_font_size_override("font_size", font_size)
	b.add_theme_color_override("font_color", Color("f6fbff"))
	b.add_theme_color_override("font_pressed_color", Color("ffffff"))
	b.add_theme_color_override("font_hover_color", Color("ffffff"))
	b.add_theme_stylebox_override("normal", UiStyle.style_box(base, radius, border, 3, 6.0, 6.0))
	b.add_theme_stylebox_override("hover", UiStyle.style_box(base.lightened(0.08), radius, border.lightened(0.15), 3, 6.0, 6.0))
	b.add_theme_stylebox_override("pressed", UiStyle.style_box(base.lightened(0.22), radius, Color("ffffff"), 4, 6.0, 6.0))
	return b

func _add_direction(parent: Control, text: String, direction: Vector2i) -> void:
	var b := _make_button(text, 44, Color(0.10, 0.19, 0.32, 0.82), Color("4d7fb3"), 26, Vector2(HIT_SIZE, HIT_SIZE))
	b.button_down.connect(func() -> void: _set_dir(direction, true))
	b.button_up.connect(func() -> void: _set_dir(direction, false))
	parent.add_child(b)

func _set_dir(direction: Vector2i, down: bool) -> void:
	if down:
		_active[direction] = true
	else:
		_active.erase(direction)
	_emit_direction()

func _emit_direction() -> void:
	var combined := Vector2i.ZERO
	for dir in _active:
		combined += dir
	direction_changed.emit(Vector2i(signi(combined.x), signi(combined.y)))

func clear_input() -> void:
	_active.clear()
	direction_changed.emit(Vector2i.ZERO)
	if _drill_button != null:
		_drill_button.button_pressed = false

func set_controls_visible(value: bool) -> void:
	root.visible = value
