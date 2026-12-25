class_name Chest
extends Node2D

var hp := 16.0
var _age := 0.0
var _shake := 0.0
var _opened := false

func _ready() -> void:
	add_to_group("chests")
	z_index = 2

func _process(delta: float) -> void:
	_age += delta
	if _shake > 0.0:
		_shake = maxf(0.0, _shake - delta * 6.0)
	queue_redraw()

func hit(damage: float) -> bool:
	if _opened:
		return false
	hp -= damage
	_shake = 1.0
	return hp <= 0.0 and _open()

func _open() -> bool:
	if _opened:
		return false
	_opened = true
	Sfx.play("chest")
	EventBus.screen_shake.emit(4.0)
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var rare: Array[String] = ["crystal", "silver", "gold", "obsidian"]
	var ore_id := rare[rng.randi_range(0, rare.size() - 1)]
	var count := rng.randi_range(2, 5)
	var parent_node: Node = get_parent()
	if parent_node != null:
		var pickup: OrePickup = OrePickup.new()
		pickup.ore_id = ore_id
		pickup.amount = count
		pickup.position = global_position + Vector2(0.0, -6.0)
		pickup.world = get_tree().get_first_node_in_group("world") as WorldManager
		parent_node.add_child(pickup)
	var coins := rng.randi_range(30, 110)
	GameState.add_coins(coins)
	EventBus.floating_text.emit(global_position + Vector2(0.0, -30.0), "+%d ◈" % coins, Color("f0c45b"))
	EventBus.chest_opened.emit(global_position)
	EventBus.toast.emit("Сундук: %s x%d и %d монет!" % [str(DataDB.ore(ore_id).get("name", ore_id)), count, coins])
	queue_free()
	return true

func _draw() -> void:
	var wood := Color("9a6238")
	var wood_dark := Color("6f4325")
	var gold := Color("f4c96b")
	var gold_dark := Color("b98a2f")
	var glow := 0.5 + 0.35 * sin(_age * 4.0)
	var offset_x := sin(_age * 80.0) * _shake * 2.0
	draw_set_transform(Vector2(offset_x, 0.0), 0.0, Vector2.ONE)
	draw_circle(Vector2(0.0, -2.0), 40.0, Color(1.0, 0.82, 0.35, 0.10 * glow))
	draw_rect(Rect2(-24.0, -6.0, 48.0, 28.0), wood)
	draw_rect(Rect2(-24.0, 16.0, 48.0, 6.0), wood_dark)
	draw_rect(Rect2(-24.0, -6.0, 48.0, 3.0), wood_dark)
	draw_rect(Rect2(-26.0, -22.0, 52.0, 16.0), wood.lightened(0.08))
	draw_rect(Rect2(-26.0, -9.0, 52.0, 3.0), wood_dark)
	draw_rect(Rect2(-26.0, -22.0, 4.0, 44.0), gold)
	draw_rect(Rect2(22.0, -22.0, 4.0, 44.0), gold)
	draw_rect(Rect2(-26.0, -10.0, 52.0, 4.0), gold_dark)
	draw_rect(Rect2(-6.0, -8.0, 12.0, 12.0), gold)
	draw_circle(Vector2(0.0, -2.0), 2.5, wood_dark)
	draw_circle(Vector2(-14.0 + sin(_age * 2.0) * 3.0, -18.0), 2.0, Color(1.0, 1.0, 1.0, 0.75 * glow))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
