extends Node

var depth := 0
var coins := 0
var bag: Dictionary = {"stone": 0, "copper": 0, "crystal": 0, "gold": 0}
var drill_name := "Ручной бур"
var drill_power := 1
var drill_speed := 1.0
var mined_cells: Dictionary = {}
var crafted: Array[String] = []

func bag_used() -> int:
	var used := 0
	for ore_id in bag:
		used += int(bag[ore_id]) * int(BalanceConfig.ORES[ore_id].weight)
	return used

func add_ore(ore_id: String, amount: int = 1) -> bool:
	var weight := int(BalanceConfig.ORES[ore_id].weight)
	if bag_used() + weight * amount > BalanceConfig.MAX_BAG:
		EventBus.toast.emit("Рюкзак полон! Вернись на базу")
		return false
	bag[ore_id] = int(bag.get(ore_id, 0)) + amount
	EventBus.mined.emit(ore_id, amount)
	EventBus.state_changed.emit()
	return true

func sell_all() -> int:
	var earned := 0
	for ore_id in bag:
		earned += int(bag[ore_id]) * int(BalanceConfig.ORES[ore_id].price)
		bag[ore_id] = 0
	coins += earned
	EventBus.state_changed.emit()
	return earned

func craft(blueprint_name: String) -> bool:
	if not BalanceConfig.RECIPES.has(blueprint_name):
		return false
	if blueprint_name in crafted:
		EventBus.toast.emit("Этот бур уже собран")
		return false
	var recipe: Dictionary = BalanceConfig.RECIPES[blueprint_name]
	for ore_id in recipe:
		if int(bag.get(ore_id, 0)) < int(recipe[ore_id]):
			EventBus.toast.emit("Не хватает руды для крафта")
			return false
	for ore_id in recipe:
		bag[ore_id] = int(bag[ore_id]) - int(recipe[ore_id])
	crafted.append(blueprint_name)
	drill_name = blueprint_name
	drill_power = 2 if blueprint_name == "Медный бур" else 3
	drill_speed = 1.35 if blueprint_name == "Медный бур" else 1.8
	EventBus.state_changed.emit()
	SaveManager.save_game()
	return true
