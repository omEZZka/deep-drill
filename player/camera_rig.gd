class_name CameraRig
extends Camera2D

const LOOK_AHEAD := Vector2(0.0, 110.0)
var target: Node2D = null
var shake_amount := 0.0
var _elapsed := 0.0

func _ready() -> void:
	EventBus.screen_shake.connect(func(amount: float) -> void:
		shake_amount = maxf(shake_amount, amount)
	)

func snap_to_target() -> void:
	if target == null:
		return
	global_position = target.global_position + LOOK_AHEAD

func _process(delta: float) -> void:
	_elapsed += delta
	if target != null:
		var desired := target.global_position + LOOK_AHEAD
		global_position = global_position.lerp(desired, clampf(delta * 9.0, 0.0, 1.0))
	if shake_amount > 0.05:
		offset = Vector2(sin(_elapsed * 67.0), cos(_elapsed * 53.0)) * shake_amount
		shake_amount *= 1.0 - clampf(delta * 9.0, 0.0, 1.0)
	else:
		shake_amount = 0.0
		offset = Vector2.ZERO
