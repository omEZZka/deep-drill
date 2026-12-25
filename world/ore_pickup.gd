class_name OrePickup
extends Node2D

var ore_id := "stone"
var amount := 1
var velocity := Vector2.ZERO
var _age := 0.0
var _warned := false

func _ready() -> void:
	add_to_group("pickups")
	var ore_data: Dictionary = DataDB.ore(ore_id)
	var color := Color.html(str(ore_data.get("color", "#ffffff")))
	var img := Image.create(20, 20, false, Image.FORMAT_RGBA8)
	img.fill(color.darkened(0.3))
	for y in range(2, 18):
		for x in range(2, 18):
			var c := color
			if x < 5 or y < 5:
				c = color.lightened(0.25)
			img.set_pixel(x, y, c)
	var sprite := Sprite2D.new()
	sprite.texture = ImageTexture.create_from_image(img)
	add_child(sprite)
	velocity = Vector2(randf_range(-70.0, 70.0), randf_range(-160.0, -60.0))

func _process(delta: float) -> void:
	_age += delta
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player == null:
		return
	var to_player: Vector2 = player.global_position - global_position
	var dist: float = to_player.length()
	var magnet := float(GameState.drill_stats.get("magnet", 120.0))
	if dist < magnet and dist > 1.0:
		velocity = velocity.lerp(to_player.normalized() * 620.0, clampf(delta * 9.0, 0.0, 1.0))
	else:
		velocity.y += 420.0 * delta
		velocity.x *= 1.0 - clampf(delta * 2.0, 0.0, 1.0)
	global_position += velocity * delta
	if dist < 34.0:
		if GameState.can_add(ore_id, amount):
			GameState.add_ore(ore_id, amount)
			var ore_data: Dictionary = DataDB.ore(ore_id)
			EventBus.floating_text.emit(global_position, "+%d %s" % [amount, str(ore_data.get("name", ore_id))], Color.html(str(ore_data.get("color", "#ffffff"))))
			EventBus.pickup_collected.emit(ore_id, amount)
			queue_free()
		elif not _warned:
			_warned = true
			EventBus.toast.emit("Рюкзак полон — телепортируйся на базу")
	if _age > 40.0:
		queue_free()
