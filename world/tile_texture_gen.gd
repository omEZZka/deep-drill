class_name TileTextureGen
extends RefCounted

const TILE := 64
const VARIANTS := 3
static var _images: Dictionary = {}
static var _textures: Dictionary = {}
static var _crack_textures: Dictionary = {}

static func tile_image(ore_id: String, biome_id: String, variant: int) -> Image:
	var v := posmod(variant, VARIANTS)
	var key := "%s|%s|%d" % [ore_id, biome_id, v]
	if _images.has(key):
		return _images[key]
	var img := _render(ore_id, biome_id, v)
	_images[key] = img
	return img

static func tile_texture(ore_id: String, biome_id: String, variant: int) -> ImageTexture:
	var v := posmod(variant, VARIANTS)
	var key := "%s|%s|%d" % [ore_id, biome_id, v]
	if _textures.has(key):
		return _textures[key]
	var tex := ImageTexture.create_from_image(tile_image(ore_id, biome_id, v))
	_textures[key] = tex
	return tex

static func crack_texture(level: int) -> ImageTexture:
	var lvl := clampi(level, 1, 3)
	if _crack_textures.has(lvl):
		return _crack_textures[lvl]
	var img := Image.create(TILE, TILE, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 1000 + lvl * 77
	var lines := 2 + lvl * 2
	for i in range(lines):
		var angle := rng.randf() * TAU
		var px := 32.0 + rng.randf_range(-8.0, 8.0)
		var py := 32.0 + rng.randf_range(-8.0, 8.0)
		var steps := 10 + lvl * 5
		for s in range(steps):
			angle += rng.randf_range(-0.5, 0.5)
			px += cos(angle) * 1.7
			py += sin(angle) * 1.7
			var ix := clampi(int(round(px)), 2, TILE - 3)
			var iy := clampi(int(round(py)), 2, TILE - 3)
			img.set_pixel(ix, iy, Color(0.02, 0.03, 0.05, 0.78))
			img.set_pixel(ix + 1, iy, Color(0.0, 0.0, 0.0, 0.35))
			img.set_pixel(ix, iy + 1, Color(1.0, 1.0, 1.0, 0.12))
	var tex := ImageTexture.create_from_image(img)
	_crack_textures[lvl] = tex
	return tex

static func _render(ore_id: String, biome_id: String, variant: int) -> Image:
	var ore_data: Dictionary = DataDB.ore(ore_id)
	var biome := _biome_by_id(biome_id)
	var base := Color.html(str(biome.get("color", "#6a5a48")))
	var ore_color := Color.html(str(ore_data.get("color", "#8f99a8")))
	var rng := RandomNumberGenerator.new()
	rng.seed = absi(hash(ore_id) * 31 + hash(biome_id) * 17 + variant * 7919)
	var img := Image.create(TILE, TILE, false, Image.FORMAT_RGBA8)
	var shades: Array[Color] = [base.darkened(0.12), base.darkened(0.05), base, base.lightened(0.06), base.lightened(0.11)]
	var grout := base.darkened(0.42)
	var noise_seed := rng.seed
	for y in range(TILE):
		for x in range(TILE):
			var h := absi((x * 92837111) ^ (y * 689287499) ^ noise_seed) % 97
			var shade_idx := 2
			if h < 18:
				shade_idx = 1
			elif h < 30:
				shade_idx = 0
			elif h < 52:
				shade_idx = 3
			elif h < 60:
				shade_idx = 4
			var c: Color = shades[shade_idx]
			if x == 0 or y == 0 or x == TILE - 1 or y == TILE - 1:
				c = grout
			elif x == 1 or y == 1:
				c = c.lightened(0.10)
			elif x == TILE - 2 or y == TILE - 2:
				c = c.darkened(0.18)
			img.set_pixel(x, y, c)
	if ore_id == "stone":
		_draw_specks(img, ore_color, rng, 7)
	else:
		var rarity := int(ore_data.get("rarity", 1))
		var gems := 4 if rarity <= 2 else 5
		for i in range(gems):
			var gx := rng.randi_range(13, TILE - 14)
			var gy := rng.randi_range(13, TILE - 14)
			var r := rng.randi_range(4, 7)
			_draw_gem(img, gx, gy, r, ore_color)
		_draw_specks(img, ore_color, rng, 2)
	return img

static func _draw_gem(img: Image, cx: int, cy: int, r: int, color: Color) -> void:
	var light := color.lightened(0.38)
	var dark := color.darkened(0.42)
	var mid_dark := color.darkened(0.14)
	var limit := r * 0.35
	for dy in range(-r, r + 1):
		var half := r - absi(dy)
		for dx in range(-half, half + 1):
			var px := cx + dx
			var py := cy + dy
			if px < 2 or py < 2 or px >= TILE - 2 or py >= TILE - 2:
				continue
			var c := color
			if absi(dx) == half or absi(dy) == r:
				c = dark
			elif float(dx) + float(dy) < -limit:
				c = light
			elif float(dx) + float(dy) > limit:
				c = mid_dark
			img.set_pixel(px, py, c)
	var glint := light.lightened(0.45)
	var off_x := int(float(r) / 3.0)
	var off_y := int(float(r) / 2.0)
	for gy in range(-2, 1):
		for gx in range(-2, 1):
			var px := cx - off_x + gx
			var py := cy - off_y + gy
			if px >= 2 and py >= 2 and px < TILE - 2 and py < TILE - 2:
				img.set_pixel(px, py, glint)

static func _draw_specks(img: Image, color: Color, rng: RandomNumberGenerator, count: int) -> void:
	for i in range(count):
		var cx := rng.randi_range(8, TILE - 10)
		var cy := rng.randi_range(8, TILE - 10)
		var c := color.lightened(0.12) if i % 2 == 0 else color.darkened(0.25)
		var w := rng.randi_range(1, 2)
		for dy in range(2):
			for dx in range(w + 1):
				var px := cx + dx
				var py := cy + dy
				if px >= 2 and py >= 2 and px < TILE - 2 and py < TILE - 2:
					img.set_pixel(px, py, c)

static func _biome_by_id(biome_id: String) -> Dictionary:
	for b in DataDB.biomes:
		var entry: Dictionary = b
		if str(entry.get("id", "")) == biome_id:
			return entry
	return {}
