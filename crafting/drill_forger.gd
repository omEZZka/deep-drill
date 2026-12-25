class_name DrillForger
extends RefCounted

static func material_cost(placed: Array) -> Dictionary:
	var cost: Dictionary = {}
	for item in placed:
		var entry: Dictionary = item
		var ore_id := str(entry.get("ore_id", ""))
		var cells: Array = entry.get("cells", [])
		cost[ore_id] = int(cost.get(ore_id, 0)) + cells.size()
	return cost

static func forge(blueprint_id: String, placed: Array, rng: RandomNumberGenerator = null) -> Dictionary:
	var bp: Dictionary = DataDB.blueprint(blueprint_id)
	if bp.is_empty():
		return {}
	var generator := rng if rng != null else RandomNumberGenerator.new()
	if rng == null:
		generator.randomize()
	var power := float(bp.get("power", 8.0))
	var speed := float(bp.get("speed", 1.2))
	var durability := float(bp.get("durability", 120.0))
	var value_mult := 1.0
	var total_cells := 0
	var rarity_sum := 0
	for item in placed:
		var entry: Dictionary = item
		var ore_id := str(entry.get("ore_id", ""))
		var ore_data: Dictionary = DataDB.ore(ore_id)
		var cell_count: int = (entry.get("cells", []) as Array).size()
		total_cells += cell_count
		var rarity := int(ore_data.get("rarity", 1))
		rarity_sum += rarity * cell_count
		power += cell_count * (float(ore_data.get("hardness", 1.0)) * 0.9 + float(rarity) * 0.8)
		speed += cell_count * 0.03 - float(ore_data.get("weight", 1)) * 0.02
		durability += cell_count * (8.0 + float(ore_data.get("weight", 1)) * 6.0)
		value_mult += cell_count * rarity * 0.01
	var stats: Dictionary = {
		"power": maxf(1.0, power),
		"speed": clampf(speed, 0.5, 4.0),
		"durability": maxf(40.0, durability),
		"magnet": 120.0,
		"value_mult": value_mult,
		"crit_chance": 0.0,
		"crit_mult": 1.5,
		"extra_drop": 0.0
	}
	var affix_count := clampi(1 + total_cells / 8, 1, 3)
	var affix_ids: Array[String] = []
	var affix_descs: Array[String] = []
	var pool: Array = DataDB.affixes.duplicate(true)
	for i in range(affix_count):
		if pool.is_empty():
			break
		var chosen: Dictionary = _weighted_pick(pool, generator)
		var affix_id := str(chosen.get("id", ""))
		affix_ids.append(affix_id)
		affix_descs.append(str(chosen.get("name", "")) + " — " + str(chosen.get("desc", "")))
		_apply_affix(stats, chosen)
		pool.erase(chosen)
		pool = _without_id(pool, affix_id)
	return {"stats": stats, "affixes": affix_ids, "affix_descs": affix_descs, "rarity_sum": rarity_sum}

static func _weighted_pick(pool: Array, rng: RandomNumberGenerator) -> Dictionary:
	var total := 0.0
	for item in pool:
		var entry: Dictionary = item
		total += maxf(0.01, float(entry.get("weight", 1.0)))
	var roll := rng.randf_range(0.0, total)
	for item in pool:
		var entry: Dictionary = item
		roll -= maxf(0.01, float(entry.get("weight", 1.0)))
		if roll <= 0.0:
			return entry
	return pool[pool.size() - 1]

static func _without_id(pool: Array, affix_id: String) -> Array:
	var result: Array = []
	for item in pool:
		var entry: Dictionary = item
		if str(entry.get("id", "")) != affix_id:
			result.append(entry)
	return result

static func _apply_affix(stats: Dictionary, affix: Dictionary) -> void:
	var stat_name := str(affix.get("stat", ""))
	var value := float(affix.get("value", 0.0))
	if str(affix.get("trigger", "")) == "passive":
		if stat_name == "magnet":
			stats["magnet"] = float(stats.get("magnet", 120.0)) + value
		elif stat_name == "value":
			stats["value_mult"] = float(stats.get("value_mult", 1.0)) + value
		elif stats.has(stat_name):
			stats[stat_name] = float(stats.get(stat_name, 1.0)) * (1.0 + value)
	else:
		stats[stat_name] = value if stat_name != "crit_mult" else maxf(float(stats.get("crit_mult", 1.5)), value)
