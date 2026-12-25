extends Node

const SAVE_PATH := "user://save.json"
const AUTOSAVE_INTERVAL := 15.0
var _timer := 0.0

func _ready() -> void:
	call_deferred("load_game")

func _process(delta: float) -> void:
	_timer += delta
	if _timer >= AUTOSAVE_INTERVAL:
		_timer = 0.0
		save_game()

func save_game() -> void:
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		push_warning("SaveManager: cannot write save file")
		return
	file.store_string(JSON.stringify(GameState.to_dict()))
	file.close()

func load_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if typeof(parsed) != TYPE_DICTIONARY:
		_backup_corrupt()
		GameState.reset()
		EventBus.toast.emit("Сохранение повреждено — начат новый забег")
		return
	GameState.from_dict(parsed)

func _backup_corrupt() -> void:
	var backup := "user://save_corrupt_%d.json" % int(Time.get_unix_time_from_system())
	var src := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if src != null:
		var content := src.get_as_text()
		src.close()
		var dst := FileAccess.open(backup, FileAccess.WRITE)
		if dst != null:
			dst.store_string(content)
			dst.close()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
