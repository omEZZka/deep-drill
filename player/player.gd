class_name Player
extends CharacterBody2D

const SPEED := 250.0
const GRAVITY := 1500.0
const MAX_FALL := 920.0
const HALF_SIZE := Vector2(18.0, 22.0)

var world: WorldManager = null
var input_dir := Vector2i.ZERO
var drilling := false
var facing := Vector2i(0, 1)
var grounded := false
var _rng := RandomNumberGenerator.new()
var _walk_time := 0.0
var _moving := false
var _dig_fx_timer := 0.0
var _dig_snd_timer := 0.0
var _drilled_cell := Vector2i(999999, 999999)
var _hit_crit := false
var _last_cell := Vector2i(999999, 999999)

func _ready() -> void:
	add_to_group("player")
	z_index = 3
	_rng.randomize()
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = HALF_SIZE * 2.0
	shape.shape = rect
	add_child(shape)
	position = GameState.mine_pos
	EventBus.block_broken.connect(_on_block_broken)
	queue_redraw()

func _physics_process(delta: float) -> void:
	if world == null or GameState.mode != GameState.Mode.MINE:
		velocity = Vector2.ZERO
		_moving = false
		return
	var speed_mult := clampf(float(GameState.drill_stats.get("speed", 1.2)), 0.6, 2.6)
	velocity.x = float(input_dir.x) * SPEED * speed_mult
	velocity.y = minf(velocity.y + GRAVITY * delta, MAX_FALL)
	_moving = false
	if velocity.x != 0.0:
		var next_x := Vector2(position.x + velocity.x * delta, position.y)
		if _can_occupy(next_x):
			position.x = next_x.x
			_moving = true
		else:
			velocity.x = 0.0
	grounded = false
	var next_y := Vector2(position.x, position.y + velocity.y * delta)
	if _can_occupy(next_y):
		position.y = next_y.y
	else:
		if velocity.y > 0.0:
			var boundary := floorf((next_y.y + HALF_SIZE.y - 0.5) / float(WorldManager.TILE)) * float(WorldManager.TILE)
			position.y = boundary - HALF_SIZE.y
			grounded = true
		velocity.y = 0.0
		if absf(velocity.x) == 0.0 and input_dir.x == 0:
			grounded = _is_grounded_below()
	if _moving and grounded:
		_walk_time += delta
	world.update_around(global_position)
	var body_row := int(floor(global_position.y / float(WorldManager.TILE)))
	var current_depth := maxi(0, body_row - 1)
	if current_depth != GameState.depth:
		GameState.set_depth(current_depth)
	if grounded:
		var cell := Vector2i(int(floor(global_position.x / float(WorldManager.TILE))), body_row)
		if cell != _last_cell:
			_last_cell = cell
			GameState.mine_pos = global_position
	if drilling and GameState.drill_durability > 0.0:
		_drill(delta)
	_dig_fx_timer = maxf(0.0, _dig_fx_timer - delta)
	_dig_snd_timer = maxf(0.0, _dig_snd_timer - delta)
	queue_redraw()

func _is_grounded_below() -> bool:
	return world.is_solid(position + Vector2(0.0, HALF_SIZE.y + 2.0))

func _can_occupy(pos: Vector2) -> bool:
	var hx := HALF_SIZE.x - 1.0
	var hy := HALF_SIZE.y - 1.0
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			if world.is_solid(pos + Vector2(hx * sx, hy * sy)):
				return false
	return true

func _drill(delta: float) -> void:
	var dir := Vector2(facing)
	var contact := global_position + dir * 44.0
	var target_point := global_position + dir * 60.0
	var target_col := int(floor(target_point.x / float(WorldManager.TILE)))
	var target_row := int(floor(target_point.y / float(WorldManager.TILE)))
	var power := float(GameState.drill_stats.get("power", 8.0))
	var chests := get_tree().get_nodes_in_group("chests")
	for node in chests:
		var chest := node as Chest
		if chest == null:
			continue
		if chest.global_position.distance_to(contact) < 48.0 or chest.global_position.distance_to(target_point) < 40.0:
			if _drilled_cell != Vector2i(900000 + chest.get_instance_id(), 0):
				_drilled_cell = Vector2i(900000 + chest.get_instance_id(), 0)
				_hit_crit = AffixRunner.roll_crit(_rng)
			var chest_damage := power * delta * 2.2
			if _hit_crit:
				chest_damage *= AffixRunner.crit_multiplier()
			var opened := chest.hit(chest_damage)
			GameState.consume_durability(0.6 * delta)
			_drill_feedback(contact, Color("f4c96b"), delta)
			if opened:
				GameState.consume_durability(1.0)
				_drilled_cell = Vector2i(999999, 999999)
			return
	var cell := Vector2i(target_col, target_row)
	var ore_id := world.tile_at(target_col, target_row)
	if ore_id == "":
		_drilled_cell = Vector2i(999999, 999999)
		return
	if cell != _drilled_cell:
		_drilled_cell = cell
		_hit_crit = AffixRunner.roll_crit(_rng)
	var damage := power * delta * 1.7
	if _hit_crit:
		damage *= AffixRunner.crit_multiplier()
	var tile_pos := world.tile_center(target_col, target_row)
	var color := Color.html(str(DataDB.ore(ore_id).get("color", "#cccccc")))
	var broken := world.damage_at(target_point, damage)
	_drill_feedback(tile_pos, color, delta)
	if broken:
		GameState.consume_durability(0.8)
		if _hit_crit:
			EventBus.floating_text.emit(target_point, "КРИТ!", Color("f4c96b"))
		AffixRunner.on_block_broken(target_point, ore_id, _rng)
		EventBus.screen_shake.emit(7.0 if _hit_crit else 3.0)
		Sfx.play("break", _rng.randf_range(0.9, 1.12))
		_drilled_cell = Vector2i(999999, 999999)
		_dig_fx_timer = 0.0
	else:
		GameState.consume_durability(0.45 * delta)

func _drill_feedback(at: Vector2, color: Color, delta: float) -> void:
	if _dig_fx_timer <= 0.0:
		_dig_fx_timer = 0.14
		ParticlesBurst.spawn(get_tree().current_scene, at, color, 3)
	if _dig_snd_timer <= 0.0:
		_dig_snd_timer = 0.17
		Sfx.play("dig", _rng.randf_range(0.85, 1.25))

func tap_drill() -> void:
	if GameState.mode == GameState.Mode.MINE and GameState.drill_durability > 0.0:
		_drill(0.18)

func set_input_dir(direction: Vector2i) -> void:
	input_dir = Vector2i(signi(direction.x), signi(direction.y))
	if input_dir.x != 0:
		facing = Vector2i(input_dir.x, 0)
	elif input_dir.y != 0:
		facing = Vector2i(0, input_dir.y)

func set_drilling(active: bool) -> void:
	drilling = active
	if not active:
		_drilled_cell = Vector2i(999999, 999999)

func teleport_to_base() -> void:
	if world != null and GameState.mode == GameState.Mode.MINE:
		GameState.mine_pos = global_position
	velocity = Vector2.ZERO
	input_dir = Vector2i.ZERO
	drilling = false
	_drilled_cell = Vector2i(999999, 999999)

func restore_checkpoint() -> void:
	velocity = Vector2.ZERO
	input_dir = Vector2i.ZERO
	drilling = false
	facing = Vector2i(0, 1)
	_drilled_cell = Vector2i(999999, 999999)
	_last_cell = Vector2i(999999, 999999)
	position = GameState.mine_pos
	if world != null:
		world.update_around(position)
		var col := int(floor(position.x / float(WorldManager.TILE)))
		var row_idx := int(floor(position.y / float(WorldManager.TILE)))
		if world.is_solid(position):
			world.clear_cell(col, row_idx)
			world.clear_cell(col, row_idx - 1)
		elif world.is_solid(position + Vector2(0.0, -float(WorldManager.TILE))):
			world.clear_cell(col, row_idx - 1)
	queue_redraw()

func _on_block_broken(cell: Vector2i, ore_id: String, crit: bool) -> void:
	if world == null:
		return
	var ore_data: Dictionary = DataDB.ore(ore_id)
	var color := Color.html(str(ore_data.get("color", "#ffffff")))
	ParticlesBurst.spawn(get_tree().current_scene, world.tile_center(cell.x, cell.y), color, 14)
	if crit:
		EventBus.floating_text.emit(world.tile_center(cell.x, cell.y) + Vector2(0.0, -10.0), "КРИТ!", Color("f4c96b"))

func _draw() -> void:
	var bob := 0.0
	if _moving and grounded:
		bob = sin(_walk_time * 14.0) * 2.0
	var suit := Color("f2a13b")
	var suit_dark := Color("b96e1c")
	var suit_light := Color("ffd27a")
	var metal := Color("b9c6d6")
	var metal_dark := Color("6f7f93")
	var metal_light := Color("eef4fb")
	var visor := Color("0f2740")
	var eye := Color("7ff0e0")
	draw_rect(Rect2(-13.0, 12.0 + bob, 10.0, 10.0), suit_dark)
	draw_rect(Rect2(3.0, 12.0 - bob, 10.0, 10.0), suit_dark)
	draw_rect(Rect2(-21.0, -10.0 + bob, 6.0, 17.0), metal_dark)
	draw_rect(Rect2(-21.0, -10.0 + bob, 6.0, 4.0), metal)
	draw_rect(Rect2(-17.0, -16.0 + bob, 34.0, 30.0), suit)
	draw_rect(Rect2(-17.0, -16.0 + bob, 34.0, 6.0), suit_light)
	draw_rect(Rect2(-17.0, 8.0 + bob, 34.0, 4.0), suit_dark)
	draw_rect(Rect2(-3.0, -4.0 + bob, 6.0, 6.0), Color("20374f"))
	var helm_c := Vector2(0.0, -15.0 + bob)
	var pts := PackedVector2Array()
	for i in range(13):
		var a := PI + PI * float(i) / 12.0
		pts.append(helm_c + Vector2(cos(a), sin(a)) * 17.0)
	draw_colored_polygon(pts, Color("ffd166"))
	draw_rect(Rect2(-17.0, -16.0 + bob, 34.0, 4.0), Color("e0a53a"))
	draw_circle(Vector2(0.0, -34.0 + bob), 9.0, Color(1.0, 0.95, 0.7, 0.22))
	draw_circle(Vector2(0.0, -34.0 + bob), 5.5, Color("fff6c9"))
	draw_rect(Rect2(-12.0, -13.0 + bob, 24.0, 9.0), visor)
	var look := Vector2(float(facing.x) * 2.5, 0.0)
	draw_rect(Rect2(-8.0 + look.x, -11.0 + bob, 5.0, 5.0), eye)
	draw_rect(Rect2(3.0 + look.x, -11.0 + bob, 5.0, 5.0), eye)
	var angle := Vector2(facing).angle()
	draw_set_transform(Vector2(0.0, 2.0), angle, Vector2.ONE)
	draw_rect(Rect2(14.0, -8.0, 12.0, 16.0), metal_dark)
	draw_rect(Rect2(14.0, -8.0, 12.0, 4.0), metal_light)
	draw_colored_polygon(PackedVector2Array([Vector2(26.0, -10.0), Vector2(48.0, 0.0), Vector2(26.0, 10.0)]), metal)
	draw_line(Vector2(29.0, -5.0), Vector2(40.0, -1.0), metal_light, 2.0)
	draw_line(Vector2(29.0, 5.0), Vector2(40.0, 1.0), metal_dark, 2.0)
	if drilling:
		draw_circle(Vector2(48.0, 0.0), 4.5, Color(1.0, 0.92, 0.6, 0.75))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
