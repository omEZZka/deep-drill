class_name AffixRunner
extends RefCounted

static func magnet_radius() -> float:
	return float(GameState.drill_stats.get("magnet", 120.0))

static func crit_chance() -> float:
	return float(GameState.drill_stats.get("crit_chance", 0.0))

static func crit_multiplier() -> float:
	return float(GameState.drill_stats.get("crit_mult", 1.5))

static func extra_drop_chance() -> float:
	return float(GameState.drill_stats.get("extra_drop", 0.0))

static func roll_crit(rng: RandomNumberGenerator) -> bool:
	return rng.randf() < crit_chance()

static func on_block_broken(pos: Vector2, ore_id: String, rng: RandomNumberGenerator) -> void:
	if rng.randf() >= extra_drop_chance():
		return
	var root_node := get_tree_root()
	if root_node == null:
		return
	var pickup: OrePickup = OrePickup.new()
	pickup.ore_id = ore_id
	pickup.amount = 1
	pickup.position = pos + Vector2(10.0, -10.0)
	root_node.add_child(pickup)
	EventBus.floating_text.emit(pos + Vector2(0.0, -30.0), "+drop", Color("7ef0b0"))

static func get_tree_root() -> Node:
	var trees := Engine.get_main_loop()
	if trees is SceneTree:
		return (trees as SceneTree).current_scene
	return null
