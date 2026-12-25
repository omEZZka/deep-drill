class_name WorldManager
extends Node2D

const CHUNK_SIZE := 16
const TILE := TileTextureGen.TILE
const CHUNK_PX := CHUNK_SIZE * TILE
var chunks: Dictionary = {}
var _loaded_center := Vector2i(999999, 999999)

func _ready() -> void:
	add_to_group("world")

func update_around(pos: Vector2) -> void:
	var center := Vector2i(int(floor(pos.x / float(CHUNK_PX))), int(floor(pos.y / float(CHUNK_PX))))
	if center == _loaded_center:
		return
	_loaded_center = center
	for cx in range(center.x - 1, center.x + 2):
		for cy in range(center.y - 1, center.y + 2):
			var key := Vector2i(cx, cy)
			if not chunks.has(key):
				_create_chunk(key)
	var to_remove: Array = []
	for key in chunks:
		var c: Vector2i = key
		if absi(c.x - center.x) > 1 or absi(c.y - center.y) > 1:
			to_remove.append(key)
	for key in to_remove:
		var data: Dictionary = chunks[key]
		var node: Node2D = data["node"]
		node.queue_free()
		chunks.erase(key)

func _create_chunk(key: Vector2i) -> void:
	var tiles: Array = []
	var variants: Array = []
	var biomes: Array = []
	for ly in range(CHUNK_SIZE):
		var row_idx := key.y * CHUNK_SIZE + ly
		biomes.append(str(DataDB.biome_at_depth(depth_from_row(row_idx)).get("id", "topsoil")))
		var row: Array = []
		var vrow: Array = []
		for lx in range(CHUNK_SIZE):
			var col := key.x * CHUNK_SIZE + lx
			row.append(_tile_kind(col, row_idx))
			vrow.append(posmod(col * 31 + row_idx * 17, TileTextureGen.VARIANTS))
		tiles.append(row)
		variants.append(vrow)
	var node := Node2D.new()
	node.position = Vector2(float(key.x * CHUNK_PX), float(key.y * CHUNK_PX))
	add_child(node)
	var sprites: Dictionary = {}
	for ly in range(CHUNK_SIZE):
		for lx in range(CHUNK_SIZE):
			var ore_id := str(tiles[ly][lx])
			if ore_id == "":
				continue
			var cell := Vector2i(lx, ly)
			var sprite := Sprite2D.new()
			sprite.centered = false
			sprite.position = Vector2(float(lx * TILE), float(ly * TILE))
			sprite.texture = TileTextureGen.tile_texture(ore_id, str(biomes[ly]), int(variants[ly][lx]))
			node.add_child(sprite)
			sprites[cell] = sprite
	chunks[key] = {"node": node, "tiles": tiles, "variants": variants, "biomes": biomes, "hp": {}, "sprites": sprites, "crack_sprites": {}}

func _tile_kind(col: int, row_idx: int) -> String:
	if row_idx < 2:
		return ""
	var biome := DataDB.biome_at_depth(depth_from_row(row_idx))
	var weights: Dictionary = biome.get("ore_weights", {"stone": 100})
	var h := absi((col * 73856093) ^ (row_idx * 19349663) ^ 9127) % 100
	var acc := 0
	for id in weights:
		acc += int(weights[id])
		if h < acc:
			return str(id)
	return "stone"

static func depth_from_row(row_idx: int) -> int:
	return maxi(0, row_idx - 2)

static func row_from_depth(depth: int) -> int:
	return depth + 2

func tile_at(col: int, row_idx: int) -> String:
	var key := Vector2i(int(floor(float(col) / float(CHUNK_SIZE))), int(floor(float(row_idx) / float(CHUNK_SIZE))))
	if not chunks.has(key):
		return "stone" if row_idx >= 2 else ""
	var data: Dictionary = chunks[key]
	var lx := col - key.x * CHUNK_SIZE
	var ly := row_idx - key.y * CHUNK_SIZE
	return str(data["tiles"][ly][lx])

func is_solid(world_pos: Vector2) -> bool:
	var col := int(floor(world_pos.x / float(TILE)))
	var row_idx := int(floor(world_pos.y / float(TILE)))
	return tile_at(col, row_idx) != ""

func tile_center(col: int, row_idx: int) -> Vector2:
	return Vector2(float(col) * float(TILE) + float(TILE) * 0.5, float(row_idx) * float(TILE) + float(TILE) * 0.5)

func damage_at(world_pos: Vector2, damage: float) -> bool:
	var col := int(floor(world_pos.x / float(TILE)))
	var row_idx := int(floor(world_pos.y / float(TILE)))
	var key := Vector2i(int(floor(float(col) / float(CHUNK_SIZE))), int(floor(float(row_idx) / float(CHUNK_SIZE))))
	if not chunks.has(key):
		return false
	var ore_id := tile_at(col, row_idx)
	if ore_id == "":
		return false
	var data: Dictionary = chunks[key]
	var lx := col - key.x * CHUNK_SIZE
	var ly := row_idx - key.y * CHUNK_SIZE
	var cell_key := Vector2i(lx, ly)
	var hp: Dictionary = data["hp"]
	var biome := DataDB.biome_at_depth(depth_from_row(row_idx))
	var ore_data := DataDB.ore(ore_id)
	var max_hp := float(ore_data.get("hardness", 1.0)) * float(biome.get("hardness", 1.0)) * 10.0
	var current := float(hp.get(cell_key, max_hp)) - damage
	if current > 0.0:
		hp[cell_key] = current
		var level := clampi(int((1.0 - current / max_hp) * 4.0), 1, 3)
		_set_cracks(data, cell_key, level)
		return false
	hp.erase(cell_key)
	_remove_crack_sprite(data, cell_key)
	data["tiles"][ly][lx] = ""
	var sprites: Dictionary = data["sprites"]
	if sprites.has(cell_key):
		var sprite: Sprite2D = sprites[cell_key]
		sprite.queue_free()
		sprites.erase(cell_key)
	_spawn_drop(tile_center(col, row_idx), ore_id)
	EventBus.block_broken.emit(Vector2i(col, row_idx), ore_id, damage >= max_hp * 0.6)
	return true

func clear_cell(col: int, row_idx: int) -> void:
	var key := Vector2i(int(floor(float(col) / float(CHUNK_SIZE))), int(floor(float(row_idx) / float(CHUNK_SIZE))))
	if not chunks.has(key):
		return
	var data: Dictionary = chunks[key]
	var lx := col - key.x * CHUNK_SIZE
	var ly := row_idx - key.y * CHUNK_SIZE
	if str(data["tiles"][ly][lx]) == "":
		return
	data["tiles"][ly][lx] = ""
	var cell_key := Vector2i(lx, ly)
	var hp: Dictionary = data["hp"]
	hp.erase(cell_key)
	_remove_crack_sprite(data, cell_key)
	var sprites: Dictionary = data["sprites"]
	if sprites.has(cell_key):
		var sprite: Sprite2D = sprites[cell_key]
		sprite.queue_free()
		sprites.erase(cell_key)

func _set_cracks(data: Dictionary, cell_key: Vector2i, level: int) -> void:
	var crack_sprites: Dictionary = data["crack_sprites"]
	var sprite: Sprite2D = null
	if crack_sprites.has(cell_key):
		sprite = crack_sprites[cell_key]
	else:
		sprite = Sprite2D.new()
		sprite.centered = false
		sprite.position = Vector2(float(cell_key.x * TILE), float(cell_key.y * TILE))
		var node: Node2D = data["node"]
		node.add_child(sprite)
		crack_sprites[cell_key] = sprite
	sprite.texture = TileTextureGen.crack_texture(level)

func _remove_crack_sprite(data: Dictionary, cell_key: Vector2i) -> void:
	var crack_sprites: Dictionary = data["crack_sprites"]
	if crack_sprites.has(cell_key):
		var sprite: Sprite2D = crack_sprites[cell_key]
		if is_instance_valid(sprite):
			sprite.queue_free()
		crack_sprites.erase(cell_key)

func _spawn_drop(pos: Vector2, ore_id: String) -> void:
	var root_node: Node = get_tree().current_scene
	if root_node == null:
		root_node = get_parent()
	if root_node == null:
		return
	var pickup: OrePickup = OrePickup.new()
	pickup.ore_id = ore_id
	pickup.amount = 1
	pickup.position = pos
	pickup.world = self
	root_node.add_child(pickup)
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	if rng.randf() < 0.035:
		var chest: Chest = Chest.new()
		chest.position = pos
		root_node.add_child(chest)
