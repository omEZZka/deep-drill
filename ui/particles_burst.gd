class_name ParticlesBurst
extends CPUParticles2D

static func spawn(parent: Node, pos: Vector2, color: Color) -> void:
	if parent == null:
		return
	var p := ParticlesBurst.new()
	p.one_shot = true
	p.amount = 10
	p.direction = Vector2(0.0, -1.0)
	p.spread = 180.0
	p.gravity = Vector2(0.0, 340.0)
	p.initial_velocity_min = 60.0
	p.initial_velocity_max = 180.0
	p.lifetime = 0.45
	p.color = color
	p.position = pos
	parent.add_child(p)
	p.emitting = true
	p.finished.connect(func() -> void: p.queue_free())
