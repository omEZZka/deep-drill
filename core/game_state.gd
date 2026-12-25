extends Node

enum Mode { BASE, MINE }

const SPAWN_POINT := Vector2(416.0, 100.0)
const MILESTONES: Array = [[25, 30], [80, 70], [200, 150], [400, 400], [700, 900]]

var coins := 0
var inventory: Dictionary = {}
var depth := 0
var max_depth := 0
var mode: int = Mode.MINE
var bag_capacity := 30
var owned_blueprints: Dictionary = {"runner": true}
var equipped_blueprint := "runner"
var drill_durability := 120.0
var drill_max_durability := 120.0
var drill_stats: Dictionary = {}
var drill_affixes: Array[String] = []
var crafted_drills: Dictionary = {}
var mine_pos := SPAWN_POINT
var _milestones_done: Dictionary = {}

func _ready() -> void:
	reset()

func _default_stats() -> Dictionary:
	return {"power": 8.0, "speed": 1.2, "durability": 120.0, "magnet": 120.0, "value_mult": 1.0, "crit_chance": 0.0, "crit_mult": 1.5, "extra_drop": 0.0}

func reset() -> void:
	coins = 0
	inventory = {}
	for id in DataDB.ores.keys():
		inventory[str(id)] = 0
	depth = 0
	max_depth = 0
	mode = Mode.MINE
	bag_capacity = 30
	owned_blueprints = {"runner": true}
	equipped_blueprint = "runner"
	drill_stats = _default_stats()
	drill_max_durability = 120.0
	drill_durability = drill_max_durability
	drill_affixes = []
	crafted_drills = {}
	mine_pos = SPAWN_POINT
	_milestones_done = {}
	EventBus.inventory_changed.emit()
	EventBus.coins_changed.emit(coins)
	EventBus.drill_changed.emit()
	EventBus.depth_changed.emit(depth)
	EventBus.mode_changed.emit("MINE")

func bag_used() -> int:
	var used := 0
	for id in inventory:
		var ore_data: Dictionary = DataDB.ore(str(id))
		used += int(inventory[id]) * int(ore_data.get("weight", 1))
	return used

func can_add(ore_id: String, amount: int = 1) -> bool:
	var ore_data: Dictionary = DataDB.ore(ore_id)
	return bag_used() + int(ore_data.get("weight", 1)) * amount <= bag_capacity

func add_ore(ore_id: String, amount: int = 1) -> bool:
	if not can_add(ore_id, amount):
		EventBus.toast.emit("Рюкзак полон! Вернись на базу")
		return false
	inventory[ore_id] = int(inventory.get(ore_id, 0)) + amount
	EventBus.inventory_changed.emit()
	EventBus.ore_mined.emit(ore_id, amount)
	return true

func add_coins(amount: int) -> void:
	coins += amount
	EventBus.coins_changed.emit(coins)

func spend_coins(amount: int) -> bool:
	if coins < amount:
		EventBus.toast.emit("Недостаточно монет")
		Sfx.play("error")
		return false
	coins -= amount
	EventBus.coins_changed.emit(coins)
	return true

func set_mode(target_mode: int) -> void:
	mode = target_mode
	EventBus.mode_changed.emit("BASE" if mode == Mode.BASE else "MINE")
	SaveManager.save_game()

func set_depth(value: int) -> void:
	depth = maxi(0, value)
	if depth > max_depth:
		max_depth = depth
		_check_milestones()
	EventBus.depth_changed.emit(depth)

func _check_milestones() -> void:
	for item in MILESTONES:
		var milestone: Array = item
		var target := int(milestone[0])
		var reward := int(milestone[1])
		if max_depth >= target and not _milestones_done.has(target):
			_milestones_done[target] = true
			add_coins(reward)
			EventBus.toast.emit("Рекорд глубины %d м — награда %d ◈" % [target, reward])
			Sfx.play("coin")

func consume_durability(amount: float) -> void:
	if drill_durability <= 0.0:
		return
	drill_durability = maxf(0.0, drill_durability - amount)
	EventBus.drill_changed.emit()
	if drill_durability <= 0.0:
		EventBus.toast.emit("Бур сломался! Возврат на базу")
		Sfx.play("error")
		EventBus.request_teleport.emit()

func repair_drill() -> void:
	drill_durability = drill_max_durability
	EventBus.drill_changed.emit()

func install_drill(stats: Dictionary, affix_ids: Array[String], blueprint_id: String) -> void:
	equipped_blueprint = blueprint_id
	drill_stats = stats
	drill_affixes = affix_ids.duplicate()
	drill_max_durability = float(stats.get("durability", 100.0))
	drill_durability = drill_max_durability
	var saved_affixes: Array = []
	for id in affix_ids:
		saved_affixes.append(str(id))
	crafted_drills[blueprint_id] = {"stats": stats.duplicate(true), "affixes": saved_affixes}
	EventBus.drill_changed.emit()
	SaveManager.save_game()

func equip_crafted(blueprint_id: String) -> bool:
	if not crafted_drills.has(blueprint_id):
		return false
	var crafted: Dictionary = crafted_drills[blueprint_id]
	var stats: Variant = crafted.get("stats", {})
	if typeof(stats) != TYPE_DICTIONARY:
		return false
	var aff: Variant = crafted.get("affixes", [])
	var affix_ids: Array[String] = []
	if typeof(aff) == TYPE_ARRAY:
		for item in aff:
			affix_ids.append(str(item))
	equipped_blueprint = blueprint_id
	drill_stats = (stats as Dictionary).duplicate(true)
	drill_affixes = affix_ids
	drill_max_durability = float(drill_stats.get("durability", 120.0))
	drill_durability = drill_max_durability
	EventBus.drill_changed.emit()
	SaveManager.save_game()
	return true

func to_dict() -> Dictionary:
	return {
		"version": 2,
		"coins": coins,
		"inventory": inventory,
		"depth": depth,
		"max_depth": max_depth,
		"mode": mode,
		"bag_capacity": bag_capacity,
		"owned_blueprints": owned_blueprints,
		"equipped_blueprint": equipped_blueprint,
		"drill_max_durability": drill_max_durability,
		"drill_durability": drill_durability,
		"drill_stats": drill_stats,
		"drill_affixes": drill_affixes,
		"crafted_drills": crafted_drills,
		"mine_pos": [mine_pos.x, mine_pos.y]
	}

func from_dict(data: Dictionary) -> void:
	reset()
	coins = int(data.get("coins", 0))
	var inv: Variant = data.get("inventory", {})
	if typeof(inv) == TYPE_DICTIONARY:
		for id in inventory:
			inventory[id] = int((inv as Dictionary).get(id, 0))
	depth = int(data.get("depth", 0))
	max_depth = int(data.get("max_depth", depth))
	mode = int(data.get("mode", Mode.MINE))
	bag_capacity = maxi(10, int(data.get("bag_capacity", 30)))
	var owned: Variant = data.get("owned_blueprints", {"runner": true})
	if typeof(owned) == TYPE_DICTIONARY:
		owned_blueprints = (owned as Dictionary).duplicate(true)
	owned_blueprints["runner"] = true
	equipped_blueprint = str(data.get("equipped_blueprint", "runner"))
	var stats: Variant = data.get("drill_stats", {})
	if typeof(stats) == TYPE_DICTIONARY and not (stats as Dictionary).is_empty():
		drill_stats = (stats as Dictionary).duplicate(true)
	var missing_keys: Array = []
	for key in _default_stats():
		if not drill_stats.has(key):
			missing_keys.append(key)
	for key in missing_keys:
		drill_stats[key] = _default_stats()[key]
	drill_max_durability = float(data.get("drill_max_durability", drill_stats.get("durability", 120.0)))
	drill_durability = clampf(float(data.get("drill_durability", drill_max_durability)), 0.0, drill_max_durability)
	var aff: Variant = data.get("drill_affixes", [])
	if typeof(aff) == TYPE_ARRAY:
		drill_affixes.assign(aff)
	var crafted: Variant = data.get("crafted_drills", {})
	if typeof(crafted) == TYPE_DICTIONARY:
		crafted_drills = crafted
	var pos: Variant = data.get("mine_pos", [])
	if typeof(pos) == TYPE_ARRAY and (pos as Array).size() == 2:
		mine_pos = Vector2(float((pos as Array)[0]), float((pos as Array)[1]))
	_milestones_done = {}
	for item in MILESTONES:
		var milestone: Array = item
		if max_depth >= int(milestone[0]):
			_milestones_done[int(milestone[0])] = true
	EventBus.inventory_changed.emit()
	EventBus.coins_changed.emit(coins)
	EventBus.drill_changed.emit()
	EventBus.depth_changed.emit(depth)
	EventBus.mode_changed.emit("BASE" if mode == Mode.BASE else "MINE")
