extends Node

var biomes: Array = []
var ores: Dictionary = {}
var blueprints: Dictionary = {}
var affixes: Array = []

func _ready() -> void:
	_load_all()
	_validate()

func _load_json(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		push_error("DataDB: missing " + path)
		return null
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if parsed == null:
		push_error("DataDB: invalid JSON in " + path)
	return parsed

func _load_all() -> void:
	var b: Variant = _load_json("res://data/biomes.json")
	if typeof(b) == TYPE_ARRAY:
		biomes = b
	var o: Variant = _load_json("res://data/ores.json")
	if typeof(o) == TYPE_DICTIONARY:
		ores = o
	var bp: Variant = _load_json("res://data/blueprints.json")
	if typeof(bp) == TYPE_DICTIONARY:
		blueprints = bp
	var af: Variant = _load_json("res://data/affixes.json")
	if typeof(af) == TYPE_ARRAY:
		affixes = af

func _validate() -> void:
	if biomes.is_empty() or ores.is_empty() or blueprints.is_empty() or affixes.is_empty():
		push_error("DataDB: empty data table")
	for id in ores:
		var entry: Dictionary = ores[id]
		if not entry.has("shape") or not entry.has("value") or not entry.has("color"):
			push_error("DataDB: invalid ore " + str(id))
	for id in blueprints:
		var entry: Dictionary = blueprints[id]
		if not entry.has("mask") or not entry.has("power"):
			push_error("DataDB: invalid blueprint " + str(id))

func biome_at_depth(p_depth: int) -> Dictionary:
	for b in biomes:
		var entry: Dictionary = b
		if p_depth >= int(entry.get("from_depth", 0)) and p_depth < int(entry.get("to_depth", 99999)):
			return entry
	if not biomes.is_empty():
		return biomes[biomes.size() - 1]
	return {}

func ore_ids() -> Array:
	return ores.keys()

func blueprint_ids() -> Array:
	return blueprints.keys()

func ore(p_id: String) -> Dictionary:
	return ores.get(p_id, {})

func blueprint(p_id: String) -> Dictionary:
	return blueprints.get(p_id, {})

func affix_by_id(p_id: String) -> Dictionary:
	for a in affixes:
		var entry: Dictionary = a
		if str(entry.get("id", "")) == p_id:
			return entry
	return {}
