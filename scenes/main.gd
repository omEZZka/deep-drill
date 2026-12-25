extends Node2D

var world: WorldManager
var player: Player
var camera: CameraRig
var fx_layer: Node2D
var touch: CanvasLayer
var hud: Control
var base_screen: Control
var craft_screen: Control
var ui_layer: CanvasLayer

func _ready() -> void:
	world = WorldManager.new()
	add_child(world)
	player = Player.new()
	player.world = world
	add_child(player)
	camera = CameraRig.new()
	camera.target = player
	add_child(camera)
	camera.make_current()
	fx_layer = Node2D.new()
	add_child(fx_layer)

	touch = load("res://input/touch_controls.gd").new()
	add_child(touch)
	ui_layer = CanvasLayer.new()
	add_child(ui_layer)
	hud = load("res://ui/hud.tscn").instantiate()
	ui_layer.add_child(hud)
	base_screen = load("res://ui/base_screen.tscn").instantiate()
	ui_layer.add_child(base_screen)
	craft_screen = load("res://ui/craft_screen.tscn").instantiate()
	ui_layer.add_child(craft_screen)

	EventBus.request_teleport.connect(_enter_base)
	EventBus.save_requested.connect(SaveManager.save_game)
	EventBus.floating_text.connect(func(pos: Vector2, text: String, color: Color) -> void:
		FxFloatingText.spawn(fx_layer, pos, text, color)
	)
	touch.direction_changed.connect(func(dir: Vector2i) -> void: player.set_input_dir(dir))
	touch.drill_pressed.connect(func() -> void:
		player.set_drilling(true)
		player.tap_drill()
	)
	touch.drill_released.connect(func() -> void: player.set_drilling(false))
	touch.teleport_pressed.connect(func() -> void: EventBus.request_teleport.emit())
	base_screen.open_craft.connect(_open_craft)
	base_screen.enter_mine.connect(_enter_mine)
	craft_screen.closed.connect(_show_base)

	world.update_around(player.global_position)
	if GameState.mode == GameState.Mode.MINE:
		_enter_mine()
	else:
		_enter_base()

func _enter_base() -> void:
	player.teleport_to_base()
	touch.clear_input()
	touch.set_controls_visible(false)
	GameState.set_mode(GameState.Mode.BASE)
	hud.visible = false
	craft_screen.visible = false
	base_screen.visible = true

func _enter_mine() -> void:
	GameState.set_mode(GameState.Mode.MINE)
	base_screen.visible = false
	craft_screen.visible = false
	hud.visible = true
	touch.set_controls_visible(true)
	world.update_around(player.global_position)

func _show_base() -> void:
	craft_screen.visible = false
	base_screen.visible = true

func _open_craft(bp_id: String) -> void:
	base_screen.visible = false
	craft_screen.setup(bp_id)
	craft_screen.visible = true
