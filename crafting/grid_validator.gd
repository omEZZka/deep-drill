class_name GridValidator
extends RefCounted

static func mask_cells(mask: Array) -> Dictionary:
	var result: Dictionary = {}
	for row in range(mask.size()):
		var line := str(mask[row])
		for col in range(line.length()):
			if line[col] == "1":
				result[Vector2i(col, row)] = true
	return result

static func can_place(shape: Array, offset: Vector2i, mask_set: Dictionary, occupied: Dictionary) -> bool:
	for c in shape:
		var cell: Vector2i = ShapeMath._to_vec(c) + offset
		if not mask_set.has(cell) or occupied.has(cell):
			return false
	return true

static func validate_placement(placed: Array, mask: Array) -> bool:
	if placed.is_empty():
		return false
	var mask_set := mask_cells(mask)
	var occupied: Dictionary = {}
	for item in placed:
		var entry: Dictionary = item
		var shape: Array = entry.get("cells", [])
		var offset: Vector2i = entry.get("offset", Vector2i.ZERO)
		for c in shape:
			var cell: Vector2i = ShapeMath._to_vec(c) + offset
			if not mask_set.has(cell) or occupied.has(cell):
				return false
			occupied[cell] = true
	return true

static func occupied_map(placed: Array) -> Dictionary:
	var occupied: Dictionary = {}
	for item in placed:
		var entry: Dictionary = item
		var shape: Array = entry.get("cells", [])
		var offset: Vector2i = entry.get("offset", Vector2i.ZERO)
		for c in shape:
			occupied[ShapeMath._to_vec(c) + offset] = str(entry.get("ore_id", ""))
	return occupied
