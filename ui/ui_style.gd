class_name UiStyle
extends RefCounted

const BG := Color("0a1422")
const BG_DEEP := Color("060d18")
const CARD := Color("13233a")
const CARD_LIGHT := Color("1b3050")
const BORDER := Color("2a4466")
const TEXT := Color("e8eef6")
const MUTED := Color("93a7bd")
const TEAL := Color("5fe0c0")
const TEAL_DARK := Color("1f8a70")
const AMBER := Color("f4c96b")
const GOLD := Color("b98a2f")
const DANGER := Color("ef6f6f")
const BTN := Color("27476b")
const PRIMARY := Color("1f8a70")
const WARN := Color("7a4030")
const GOLD_BTN := Color("8a6a2a")

static func label(text: String, size: int, color: Color = TEXT) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

static func style_box(color: Color, radius: int = 16, border: Color = Color(0, 0, 0, 0), border_width: int = 0, pad_h: float = 0.0, pad_v: float = 0.0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(radius)
	if border_width > 0:
		sb.border_color = border
		sb.set_border_width_all(border_width)
	sb.content_margin_left = pad_h
	sb.content_margin_right = pad_h
	sb.content_margin_top = pad_v
	sb.content_margin_bottom = pad_v
	return sb

static func panel(color: Color = CARD, radius: int = 18, pad: float = 18.0, border: Color = BORDER) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", style_box(color, radius, border, 2, pad, pad))
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	return p

static func button(text: String, color: Color = BTN, font_size: int = 24, min_height: float = 72.0) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0.0, min_height)
	b.add_theme_font_size_override("font_size", font_size)
	b.add_theme_color_override("font_color", Color("f4f8ff"))
	b.add_theme_color_override("font_hover_color", Color("ffffff"))
	b.add_theme_color_override("font_pressed_color", Color("ffffff"))
	b.add_theme_color_override("font_disabled_color", Color(0.65, 0.72, 0.82, 0.7))
	b.add_theme_stylebox_override("normal", style_box(color, 14, color.darkened(0.3), 0, 14.0, 6.0))
	b.add_theme_stylebox_override("hover", style_box(color.lightened(0.12), 14, color.darkened(0.2), 0, 14.0, 6.0))
	b.add_theme_stylebox_override("pressed", style_box(color.darkened(0.12), 14, color.darkened(0.35), 0, 14.0, 6.0))
	b.add_theme_stylebox_override("disabled", style_box(color.darkened(0.45), 14, color.darkened(0.55), 0, 14.0, 6.0))
	return b

static func bar(fill_color: Color, height: float = 16.0) -> ProgressBar:
	var p := ProgressBar.new()
	p.show_percentage = false
	p.min_value = 0.0
	p.max_value = 1.0
	p.step = 0.001
	p.custom_minimum_size = Vector2(0.0, height)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("background", style_box(Color("182a42"), int(height / 2.0)))
	p.add_theme_stylebox_override("fill", style_box(fill_color, int(height / 2.0)))
	p.value = 1.0
	return p

static func chip(text: String, bg: Color = CARD_LIGHT, fg: Color = TEXT, size: int = 20) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", style_box(bg, 14, bg.lightened(0.25), 1, 12.0, 5.0))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(label(text, size, fg))
	return p

static func color_dot(color: Color, radius: float = 10.0) -> Panel:
	var p := Panel.new()
	p.custom_minimum_size = Vector2(radius * 2.0, radius * 2.0)
	p.add_theme_stylebox_override("panel", style_box(color, int(radius), color.darkened(0.35), 2))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return p

static func spacer() -> Control:
	var c := Control.new()
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c
