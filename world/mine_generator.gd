class_name MineGenerator
extends RefCounted

static func ore_at(x: int, y: int) -> String:
	var hash_value: int = absi((x * 73856093) ^ (y * 19349663) ^ 9127)
	if y < 3:
		return "stone"
	var roll: int = hash_value % 100
	if y > 15 and roll < 9:
		return "gold"
	if y > 8 and roll < 22:
		return "crystal"
	if y > 3 and roll < 38:
		return "copper"
	return "stone"
