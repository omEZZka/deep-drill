class_name MaskPreview
extends Control

var mask: Array = []
var cell := 18.0
var gap := 4.0
var fill_color := Color("35598a")

func setup(p_mask: Array, p_cell: float = 18.0) -> void:
	mask = p_mask
	cell = p_cell
	gap = maxf(3.0, cell * 0.22)
	var cols := 0
	for line in mask:
		cols = maxi(cols, str(line).length())
	custom_minimum_size = Vector2(float(cols) * (cell + gap) - gap, float(mask.size()) * (cell + gap) - gap)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	queue_redraw()

func _draw() -> void:
	for y in range(mask.size()):
		var line := str(mask[y])
		for x in range(line.length()):
			var pos := Vector2(float(x) * (cell + gap), float(y) * (cell + gap))
			if line[x] == "1":
				draw_rect(Rect2(pos, Vector2(cell, cell)), fill_color)
				draw_rect(Rect2(pos + Vector2(2.0, 2.0), Vector2(cell - 4.0, 3.0)), fill_color.lightened(0.25))
			else:
				draw_rect(Rect2(pos + Vector2(1.0, 1.0), Vector2(cell - 2.0, cell - 2.0)), Color(1.0, 1.0, 1.0, 0.035))
