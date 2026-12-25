class_name EconomyService
extends RefCounted

static func sell_inventory() -> int:
	var multiplier := float(GameState.drill_stats.get("value_mult", 1.0))
	var earned := 0
	for id in GameState.inventory:
		var count := int(GameState.inventory[id])
		if count <= 0:
			continue
		var ore_data: Dictionary = DataDB.ore(str(id))
		earned += int(round(float(ore_data.get("value", 0)) * float(count) * multiplier))
		GameState.inventory[id] = 0
	GameState.add_coins(earned)
	EventBus.inventory_changed.emit()
	EventBus.toast.emit("Продано на %d монет" % earned)
	SaveManager.save_game()
	return earned

static func buy_blueprint(blueprint_id: String) -> bool:
	if GameState.owned_blueprints.has(blueprint_id):
		return true
	var bp: Dictionary = DataDB.blueprint(blueprint_id)
	if bp.is_empty():
		return false
	var cost := int(bp.get("unlock_cost", 0))
	if not GameState.spend_coins(cost):
		return false
	GameState.owned_blueprints[blueprint_id] = true
	EventBus.toast.emit("Открыт чертёж: %s" % str(bp.get("name", blueprint_id)))
	SaveManager.save_game()
	return true

static func bag_upgrade_cost() -> int:
	var steps := maxi(0, (GameState.bag_capacity - 30) / 10)
	return 80 + steps * 60

static func upgrade_bag() -> bool:
	var cost := bag_upgrade_cost()
	if not GameState.spend_coins(cost):
		return false
	GameState.bag_capacity += 10
	EventBus.inventory_changed.emit()
	EventBus.toast.emit("Рюкзак увеличен до %d" % GameState.bag_capacity)
	SaveManager.save_game()
	return true

static func repair_cost() -> int:
	var missing := GameState.drill_max_durability - GameState.drill_durability
	if missing <= 0.0:
		return 0
	return maxi(5, int(round(missing * 0.5)))

static func repair_drill() -> bool:
	var cost := repair_cost()
	if cost <= 0:
		return true
	if not GameState.spend_coins(cost):
		return false
	GameState.repair_drill()
	EventBus.toast.emit("Бур отремонтирован")
	SaveManager.save_game()
	return true
