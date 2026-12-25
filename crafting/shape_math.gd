class_name ShapeMath
extends RefCounted

static func normalize(cells: Array) -> Array:
	if cells.is_empty():
		return []
	var min_x := 2147483647
	var min_y := 2147483647
	for c in cells:
		var v: Vector2i = _to_vec(c)
		min_x = mini(min_x, v.x)
		min_y = mini(min_y, v.y)
	var result: Array = []
	for c in cells:
		var v: Vector2i = _to_vec(c)
		result.append(Vector2i(v.x - min_x, v.y - min_y))
	result.sort_custom(func(a: Variant, b: Variant) -> bool:
		var va: Vector2i = a
		var vb: Vector2i = b
		if va.y != vb.y:
			return va.y < vb.y
		return va.x < vb.x
	)
	return result

static func rotate(cells: Array) -> Array:
	var rotated: Array = []
	for c in cells:
		var v: Vector2i = _to_vec(c)
		rotated.append(Vector2i(-v.y, v.x))
	return normalize(rotated)

static func bounds(cells: Array) -> Vector2i:
	var w := 0
	var h := 0
	for c in cells:
		var v: Vector2i = _to_vec(c)
		w = maxi(w, v.x + 1)
		h = maxi(h, v.y + 1)
	return Vector2i(w, h)

static func canonical(cells: Array) -> String:
	var result := ""
	for c in normalize(cells):
		var v: Vector2i = c
		result += "%d,%d;" % [v.x, v.y]
	return result

static func _to_vec(value: Variant) -> Vector2i:
	if typeof(value) == TYPE_VECTOR2I:
		return value
	var arr: Array = value
	return Vector2i(int(arr[0]), int(arr[1]))
