class_name TileTextureGen
extends RefCounted

const TILE := 64
static var _cache: Dictionary = {}
static var _textures: Dictionary = {}

static func tile_image(ore_id: String, biome_id: String, variant: int) -> Image:
	var key := "%s|%s|%d" % [ore_id, biome_id, variant]
	if _cache.has(key):
		return _cache[key]
	var ore_data: Dictionary = DataDB.ore(ore_id)
	var biome_data := _biome_by_id(biome_id)
	var base := Color.html(str(biome_data.get("color", "#555555")))
	var accent := Color.html(str(ore_data.get("color", "#888888")))
	var img := Image.create(TILE, TILE, false, Image.FORMAT_RGBA8)
	var noise := FastNoiseLite.new()
	noise.seed = variant * 977 + ore_id.length() * 31 + biome_id.length() * 7
	noise.frequency = 0.08
	var vein := FastNoiseLite.new()
	vein.seed = noise.seed + 17
	vein.frequency = 0.14
	for y in range(TILE):
		for x in range(TILE):
			var n := noise.get_noise_2d(float(x), float(y))
			var v := vein.get_noise_2d(float(x + variant * 5), float(y))
			var c := base.darkened(0.14 * abs(n))
			if v > 0.18:
				c = c.lerp(accent, clampf((v - 0.18) * 2.2, 0.0, 0.9))
			if x == 0 or y == 0:
				c = c.lightened(0.18)
			elif x == TILE - 1 or y == TILE - 1:
				c = c.darkened(0.30)
			elif x == 1 or y == 1:
				c = c.lightened(0.08)
			img.set_pixel(x, y, c)
	var rng := RandomNumberGenerator.new()
	rng.seed = variant * 131 + ore_id.hash()
	for i in range(3):
		var cx := rng.randi_range(6, TILE - 7)
		var cy := rng.randi_range(6, TILE - 7)
		var steps := rng.randi_range(4, 8)
		for s in range(steps):
			var px := clampi(cx + s, 1, TILE - 2)
			var py := clampi(cy + int(s * 0.4), 1, TILE - 2)
			img.set_pixel(px, py, base.darkened(0.50))
			img.set_pixel(px, py + 1, base.lightened(0.06))
	_cache[key] = img
	return img

static func texture(ore_id: String, biome_id: String, variant: int) -> ImageTexture:
	var key := "%s|%s|%d" % [ore_id, biome_id, variant]
	if _textures.has(key):
		return _textures[key]
	var tex := ImageTexture.create_from_image(tile_image(ore_id, biome_id, variant))
	_textures[key] = tex
	return tex

static func draw_cracks(img: Image, ox: int, oy: int, level: int, base: Color) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = ox * 73 + oy * 19 + level
	for i in range(level * 10):
		var px := clampi(rng.randi_range(4, TILE - 5), 0, TILE - 1)
		var py := clampi(rng.randi_range(4, TILE - 5), 0, TILE - 1)
		img.set_pixel(ox + px, oy + py, base.darkened(0.6))
		if px + 1 < TILE:
			img.set_pixel(ox + px + 1, oy + py, base.lightened(0.1))

static func _biome_by_id(biome_id: String) -> Dictionary:
	for b in DataDB.biomes:
		var entry: Dictionary = b
		if str(entry.get("id", "")) == biome_id:
			return entry
	return {}
