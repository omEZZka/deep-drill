class_name Toast
extends CanvasLayer

var _queue: Array[String] = []
var _label: Label
var _panel: PanelContainer
var _showing := false

func _ready() -> void:
	layer = 8
	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", UiStyle.style_box(Color(0.04, 0.08, 0.14, 0.94), 20, Color("3a5a80"), 2, 26.0, 12.0))
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.anchor_left = 0.06
	_panel.anchor_right = 0.94
	_panel.anchor_top = 0.0
	_panel.anchor_bottom = 0.0
	_panel.offset_top = 232.0
	_panel.offset_bottom = 232.0
	_panel.grow_vertical = Control.GROW_DIRECTION_END
	add_child(_panel)
	_label = UiStyle.label("", 24, UiStyle.TEXT)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_panel.add_child(_label)
	_panel.visible = false
	EventBus.toast.connect(show_toast)

func show_toast(message: String) -> void:
	if message == "":
		return
	if _showing:
		_queue.append(message)
		if _queue.size() > 3:
			_queue.pop_front()
		return
	_show_now(message)

func _show_now(message: String) -> void:
	_showing = true
	_label.text = message
	_panel.visible = true
	_panel.modulate = Color(1.0, 1.0, 1.0, 0.0)
	var tween := create_tween()
	tween.tween_property(_panel, "modulate:a", 1.0, 0.12)
	tween.tween_interval(2.1)
	tween.tween_property(_panel, "modulate:a", 0.0, 0.25)
	tween.tween_callback(_on_hidden)

func _on_hidden() -> void:
	_panel.visible = false
	_showing = false
	if not _queue.is_empty():
		var next: String = _queue.pop_front()
		_show_now(next)
