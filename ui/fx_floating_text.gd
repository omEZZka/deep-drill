class_name FxFloatingText
extends Label

static var _pool: Array[Label] = []

static func spawn(parent: Node, pos: Vector2, text: String, color: Color) -> void:
	if parent == null:
		return
	var label: Label = null
	for candidate in _pool:
		if is_instance_valid(candidate) and not bool(candidate.get_meta("busy", false)):
			label = candidate
			break
	if label == null:
		label = FxFloatingText.new()
		label.add_theme_font_size_override("font_size", 30)
		label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
		label.add_theme_constant_override("outline_size", 6)
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_pool.append(label)
	if label.get_parent() == null:
		parent.add_child(label)
	elif label.get_parent() != parent:
		label.reparent(parent)
	label.set_meta("busy", true)
	label.text = text
	label.modulate = Color(color.r, color.g, color.b, 1.0)
	label.position = pos - Vector2(40.0, 18.0)
	label.visible = true
	var tween := label.create_tween()
	tween.tween_property(label, "position:y", label.position.y - 72.0, 0.85).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.parallel().tween_property(label, "modulate:a", 0.0, 0.85)
	tween.finished.connect(func() -> void:
		label.visible = false
		label.set_meta("busy", false)
	)
