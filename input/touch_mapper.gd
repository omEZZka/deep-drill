class_name TouchMapper
extends RefCounted

static func direction_for(action: String) -> Vector2i:
	match action:
		"up":
			return Vector2i.UP
		"down":
			return Vector2i.DOWN
		"left":
			return Vector2i.LEFT
		"right":
			return Vector2i.RIGHT
		_:
			return Vector2i.ZERO
