class_name Chest
extends Node2D

var hp := 14.0

func _ready() -> void:
	add_to_group("chests")
	var img := Image.create(40, 32, false, Image.FORMAT_RGBA8)
	var wood := Color("8c5a34")
	var gold := Color("f0c45b")
	img.fill(wood.darkened(0.35))
	for y in range(2, 30):
		for x in range(2, 38):
			var c := wood if y < 14 else wood.darkened(0.1)
			if x < 4 or x > 35 or y < 4 or y > 27:
				c = gold
			if x > 17 and x < 23 and y > 12 and y < 20:
				c = gold.lightened(0.2)
			img.set_pixel(x, y, c)
	var sprite := Sprite2D.new()
	sprite.texture = ImageTexture.create_from_image(img)
	sprite.position = Vector2(-20, -24)
	add_child(sprite)

func hit(damage: float) -> bool:
	hp -= damage
	if hp > 0.0:
		return false
	_open()
	return true

func _open() -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var rare: Array[String] = ["crystal", "silver", "gold", "obsidian"]
	var ore_id := rare[rng.randi_range(0, rare.size() - 1)]
	var pickup: OrePickup = OrePickup.new()
	pickup.ore_id = ore_id
	pickup.amount = rng.randi_range(2, 5)
	pickup.position = global_position
	get_tree().current_scene.add_child(pickup)
	var coins := rng.randi_range(30, 110)
	GameState.add_coins(coins)
	EventBus.floating_text.emit(global_position, "+%d ◈" % coins, Color("f0c45b"))
	EventBus.chest_opened.emit(global_position)
	EventBus.toast.emit("Сундук: %s и %d монет!" % [str(DataDB.ore(ore_id).get("name", ore_id)), coins])
	queue_free()
