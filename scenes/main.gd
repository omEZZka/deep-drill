extends Node2D

var world: WorldManager
var player: Player
var camera: CameraRig
var backdrop: Backdrop
var fx_layer: Node2D
var depth_tint: CanvasModulate
var touch: CanvasLayer
var hud: Control
var base_screen: Control
var craft_screen: Control
var toast: CanvasLayer
var _updating_mode := false
var _hint_done := false

func _ready() -> void:
	backdrop = Backdrop.new()
	add_child(backdrop)

	world = WorldManager.new()
	add_child(world)

	player = Player.new()
	player.world = world
	add_child(player)

	fx_layer = Node2D.new()
	fx_layer.z_index = 8
	add_child(fx_layer)

	camera = CameraRig.new()
	camera.target = player
	camera.zoom = Vector2(1.08, 1.08)
	add_child(camera)
	camera.make_current()

	depth_tint = CanvasModulate.new()
	depth_tint.color = Color(1.0, 1.0, 1.0)
	add_child(depth_tint)

	_build_vignette()

	var hud_layer := CanvasLayer.new()
	hud_layer.layer = 2
	add_child(hud_layer)
	hud = load("res://ui/hud.tscn").instantiate()
	hud_layer.add_child(hud)

	touch = load("res://input/touch_controls.gd").new()
	add_child(touch)

	var ui_layer := CanvasLayer.new()
	ui_layer.layer = 5
	add_child(ui_layer)
	base_screen = load("res://ui/base_screen.tscn").instantiate()
	ui_layer.add_child(base_screen)
	craft_screen = load("res://ui/craft_screen.tscn").instantiate()
	ui_layer.add_child(craft_screen)
	base_screen.visible = false
	craft_screen.visible = false

	toast = load("res://ui/toast.gd").new()
	add_child(toast)

	EventBus.request_teleport.connect(_enter_base)
	EventBus.save_requested.connect(SaveManager.save_game)
	EventBus.floating_text.connect(func(pos: Vector2, text: String, color: Color) -> void:
		FxFloatingText.spawn(fx_layer, pos, text, color)
	)
	EventBus.depth_changed.connect(func(_d: int) -> void: _update_depth_tint())
	EventBus.mode_changed.connect(_on_mode_changed)

	touch.direction_changed.connect(func(dir: Vector2i) -> void: player.set_input_dir(dir))
	touch.drill_pressed.connect(func() -> void:
		player.set_drilling(true)
		player.tap_drill()
	)
	touch.drill_released.connect(func() -> void: player.set_drilling(false))
	touch.teleport_pressed.connect(func() -> void: EventBus.request_teleport.emit())
	base_screen.open_craft.connect(_open_craft)
	base_screen.enter_mine.connect(_enter_mine)
	craft_screen.closed.connect(_enter_base)

	_update_depth_tint()
	if GameState.mode == GameState.Mode.BASE:
		_enter_base()
	else:
		_enter_mine()

func _build_vignette() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 1
	add_child(layer)
	var rect := ColorRect.new()
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = load("res://ui/vignette.gdshader")
	mat.set_shader_parameter("strength", 0.55)
	rect.material = mat
	layer.add_child(rect)

func _update_depth_tint() -> void:
	if depth_tint == null:
		return
	var t := clampf(float(GameState.depth) / 180.0, 0.0, 1.0)
	depth_tint.color = Color(1.0, 1.0, 1.0).lerp(Color(0.58, 0.64, 0.84), t)

func _on_mode_changed(mode: String) -> void:
	if _updating_mode:
		return
	if mode == "BASE":
		_enter_base()
	else:
		_enter_mine()

func _enter_base() -> void:
	if _updating_mode:
		return
	_updating_mode = true
	player.teleport_to_base()
	touch.clear_input()
	touch.set_controls_visible(false)
	hud.visible = false
	craft_screen.visible = false
	base_screen.visible = true
	GameState.set_mode(GameState.Mode.BASE)
	_updating_mode = false

func _enter_mine() -> void:
	if _updating_mode:
		return
	_updating_mode = true
	base_screen.visible = false
	craft_screen.visible = false
	hud.visible = true
	touch.clear_input()
	touch.set_controls_visible(true)
	player.restore_checkpoint()
	camera.snap_to_target()
	world.update_around(player.global_position)
	_update_depth_tint()
	GameState.set_mode(GameState.Mode.MINE)
	_updating_mode = false
	if not _hint_done:
		_hint_done = true
		if GameState.depth <= 1 and GameState.max_depth < 10:
			EventBus.toast.emit("Зажми БУР и копай вниз. Набери руды и вернись на БАЗУ")

func _open_craft(bp_id: String) -> void:
	base_screen.visible = false
	craft_screen.setup(bp_id)
	craft_screen.visible = true
