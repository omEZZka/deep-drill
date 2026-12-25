class_name ParticlesBurst
extends CPUParticles2D

static func spawn(parent: Node, pos: Vector2, color: Color, count: int = 12) -> void:
	if parent == null:
		return
	var p := ParticlesBurst.new()
	p.one_shot = true
	p.emitting = false
	p.amount = count
	p.lifetime = 0.5
	p.direction = Vector2(0.0, -1.0)
	p.spread = 180.0
	p.gravity = Vector2(0.0, 620.0)
	p.initial_velocity_min = 90.0
	p.initial_velocity_max = 260.0
	p.damping_min = 40.0
	p.damping_max = 90.0
	p.scale_amount_min = 3.5
	p.scale_amount_max = 7.5
	p.color = color
	p.position = pos
	parent.add_child(p)
	p.emitting = true
	p.finished.connect(func() -> void: p.queue_free())
