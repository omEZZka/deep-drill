class_name Player
extends CharacterBody2D

const SPEED := 270.0
const HALF_SIZE := Vector2(20.0, 24.0)
var world: WorldManager = null
var input_dir := Vector2i.ZERO
var drilling := false
var facing := Vector2.DOWN
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	add_to_group("player")
	_rng.randomize()
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = HALF_SIZE * 2.0
	shape.shape = rect
	add_child(shape)
	_build_sprite()
	position = Vector2(6.0 * float(WorldManager.TILE) + 32.0, 1.0 * float(WorldManager.TILE) + 32.0)
	EventBus.block_broken.connect(_on_block_broken)

func _build_sprite() -> void:
	var img := Image.create(40, 48, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var body := Color("e0b35b")
	var metal := Color("aeb8c4")
	for y in range(6, 30):
		for x in range(6, 34):
			var c := body if y < 24 else metal
			if x < 8 or x > 31 or y < 8:
				c = c.darkened(0.25)
			img.set_pixel(x, y, c)
	for y in range(30, 47):
		var half := maxi(1, 12 - (y - 30))
		for x in range(20 - half, 20 + half):
			img.set_pixel(x, y, metal.lightened(0.2 if x % 3 == 0 else 0.0))
	var sprite := Sprite2D.new()
	sprite.texture = ImageTexture.create_from_image(img)
	add_child(sprite)

func _physics_process(delta: float) -> void:
	if world == null or GameState.mode != GameState.Mode.MINE:
		velocity = Vector2.ZERO
		return
	var dir := Vector2(float(input_dir.x), float(input_dir.y))
	var speed_mult := clampf(float(GameState.drill_stats.get("speed", 1.2)), 0.6, 2.2)
	velocity = dir * SPEED * speed_mult
	if dir.length_squared() > 0.0:
		facing = dir.normalized()
	var next_x := Vector2(position.x + velocity.x * delta, position.y)
	if _can_occupy(next_x):
		position = next_x
	var next_y := Vector2(position.x, position.y + velocity.y * delta)
	if _can_occupy(next_y):
		position = next_y
	else:
		velocity.y = 0.0
	move_and_slide()
	world.update_around(global_position)
	var row_idx := int(floor(global_position.y / float(WorldManager.TILE)))
	var current_depth := WorldManager.depth_from_row(row_idx)
	if current_depth != GameState.depth:
		GameState.set_depth(current_depth)
	if drilling and GameState.drill_durability > 0.0:
		_drill(delta)

func _can_occupy(pos: Vector2) -> bool:
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			if world.is_solid(pos + Vector2(HALF_SIZE.x * sx, HALF_SIZE.y * sy)):
				return false
	return true

func _drill(delta: float) -> void:
	var target_pos := global_position + facing * float(WorldManager.TILE) * 0.9
	var col := int(floor(target_pos.x / float(WorldManager.TILE)))
	var row_idx := int(floor(target_pos.y / float(WorldManager.TILE)))
	var ore_id := world.tile_at(col, row_idx)
	if ore_id == "":
		return
	var crit := AffixRunner.roll_crit(_rng)
	var damage := float(GameState.drill_stats.get("power", 8.0)) * delta * 1.6
	if crit:
		damage *= AffixRunner.crit_multiplier()
	var broken := world.damage_at(target_pos, damage)
	if broken:
		GameState.consume_durability(1.2)
		if crit:
			EventBus.floating_text.emit(target_pos, "КРИТ!", Color("f4c96b"))
		AffixRunner.on_block_broken(target_pos, ore_id, _rng)
		EventBus.screen_shake.emit(6.0 if crit else 3.0)
	else:
		GameState.consume_durability(0.6 * delta)

func tap_drill() -> void:
	if GameState.mode == GameState.Mode.MINE and GameState.drill_durability > 0.0:
		_drill(0.18)

func set_input_dir(direction: Vector2i) -> void:
	input_dir = direction

func set_drilling(active: bool) -> void:
	drilling = active

func teleport_to_base() -> void:
	position = Vector2(6.0 * float(WorldManager.TILE) + 32.0, 1.0 * float(WorldManager.TILE) + 32.0)
	velocity = Vector2.ZERO
	input_dir = Vector2i.ZERO
	drilling = false
	facing = Vector2.DOWN
	GameState.set_depth(0)
	if world != null:
		world.update_around(global_position)

func _on_block_broken(cell: Vector2i, ore_id: String, crit: bool) -> void:
	if world == null:
		return
	var ore_data: Dictionary = DataDB.ore(ore_id)
	var color := Color.html(str(ore_data.get("color", "#ffffff")))
	ParticlesBurst.spawn(get_tree().current_scene, world.tile_center(cell.x, cell.y), color)
	if crit:
		EventBus.floating_text.emit(world.tile_center(cell.x, cell.y), "КРИТ!", Color("f4c96b"))
