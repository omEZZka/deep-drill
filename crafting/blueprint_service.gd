class_name BlueprintService
extends RefCounted

static func can_craft(blueprint_name: String) -> bool:
	if not BalanceConfig.RECIPES.has(blueprint_name) or blueprint_name in GameState.crafted:
		return false
	var recipe: Dictionary = BalanceConfig.RECIPES[blueprint_name]
	for ore_id in recipe:
		if int(GameState.bag.get(ore_id, 0)) < int(recipe[ore_id]):
			return false
	return true

static func craft(blueprint_name: String) -> bool:
	return GameState.craft(blueprint_name)
