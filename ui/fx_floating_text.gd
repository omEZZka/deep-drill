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
		label.add_theme_font_size_override("font_size", 28)
		label.add_theme_color_override("font_color_shadow", Color(0, 0, 0, 0.8))
		label.add_theme_constant_override("shadow_offset_x", 2)
		label.add_theme_constant_override("shadow_offset_y", 2)
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if not label.is_inside_tree():
			parent.add_child(label)
		_pool.append(label)
	elif label.get_parent() != parent:
		label.reparent(parent)
	label.set_meta("busy", true)
	label.text = text
	label.modulate = Color(color.r, color.g, color.b, 1.0)
	label.position = pos - Vector2(40.0, 10.0)
	label.visible = true
	var tween := label.create_tween()
	tween.tween_property(label, "position:y", label.position.y - 64.0, 0.85)
	tween.parallel().tween_property(label, "modulate:a", 0.0, 0.85)
	tween.finished.connect(func() -> void:
		label.visible = false
		label.set_meta("busy", false)
	)
