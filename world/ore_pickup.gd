class_name OrePickup
extends Node2D

var ore_id := "stone"
var amount := 1
var world: WorldManager = null
var velocity := Vector2.ZERO
var _age := 0.0
var _warned := false
var _color := Color.WHITE
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	add_to_group("pickups")
	var ore_data: Dictionary = DataDB.ore(ore_id)
	_color = Color.html(str(ore_data.get("color", "#ffffff")))
	_rng.randomize()
	velocity = Vector2(_rng.randf_range(-90.0, 90.0), _rng.randf_range(-190.0, -90.0))

func _process(delta: float) -> void:
	_age += delta
	scale = Vector2.ONE * (1.0 + 0.08 * sin(_age * 6.0))
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player == null:
		return
	var to_player: Vector2 = player.global_position - global_position
	var dist: float = to_player.length()
	var magnet := float(GameState.drill_stats.get("magnet", 120.0))
	var active := GameState.mode == GameState.Mode.MINE
	if active and dist < magnet and dist > 1.0:
		velocity = velocity.lerp(to_player.normalized() * 640.0, clampf(delta * 8.0, 0.0, 1.0))
	else:
		velocity.y += 520.0 * delta
		velocity.x *= 1.0 - clampf(delta * 3.0, 0.0, 1.0)
	var next_pos := global_position + velocity * delta
	if world != null:
		if velocity.y > 0.0 and world.is_solid(Vector2(next_pos.x, next_pos.y + 11.0)):
			velocity.y = 0.0
			velocity.x *= 0.7
			next_pos.y = global_position.y
		if velocity.x != 0.0 and world.is_solid(Vector2(next_pos.x + signf(velocity.x) * 10.0, next_pos.y)):
			next_pos.x = global_position.x
			velocity.x = 0.0
	global_position = next_pos
	if active and dist < 34.0:
		if GameState.can_add(ore_id, amount):
			GameState.add_ore(ore_id, amount)
			EventBus.floating_text.emit(global_position, "+%d %s" % [amount, str(DataDB.ore(ore_id).get("name", ore_id))], _color)
			EventBus.pickup_collected.emit(ore_id, amount)
			Sfx.play("pickup", _rng.randf_range(0.95, 1.15))
			queue_free()
		elif not _warned:
			_warned = true
			EventBus.toast.emit("Рюкзак полон — возвращайся на базу")
			Sfx.play("error")
	if _age > 60.0:
		queue_free()

func _draw() -> void:
	var light := _color.lightened(0.38)
	var dark := _color.darkened(0.42)
	var outline := PackedVector2Array([
		Vector2(0.0, -13.0), Vector2(10.0, -2.0), Vector2(0.0, 13.0), Vector2(-10.0, -2.0), Vector2(0.0, -13.0)
	])
	draw_colored_polygon(PackedVector2Array([Vector2(0.0, -13.0), Vector2(10.0, -2.0), Vector2(0.0, 13.0), Vector2(-10.0, -2.0)]), _color)
	draw_colored_polygon(PackedVector2Array([Vector2(0.0, -13.0), Vector2(0.0, 13.0), Vector2(-10.0, -2.0)]), light)
	draw_colored_polygon(PackedVector2Array([Vector2(0.0, 13.0), Vector2(10.0, -2.0), Vector2(0.0, -2.0)]), dark)
	draw_polyline(outline, dark.darkened(0.3), 1.6)
	draw_circle(Vector2(-3.0, -3.0), 2.2, Color(1.0, 1.0, 1.0, 0.9))
