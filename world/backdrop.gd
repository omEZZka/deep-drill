class_name Backdrop
extends Node2D

const HORIZON := 128.0
var _time := 0.0
var _last_redraw := -1.0

func _ready() -> void:
	z_index = -10

func _process(delta: float) -> void:
	_time += delta
	if _time - _last_redraw >= 0.2:
		_last_redraw = _time
		queue_redraw()

func _draw() -> void:
	var top := Color("070d1f")
	var mid := Color("18264a")
	var low := Color("3a4a79")
	var bands := 36
	for i in range(bands):
		var t := float(i) / float(bands)
		var y0 := lerpf(-1800.0, HORIZON, t)
		var y1 := lerpf(-1800.0, HORIZON, t + 1.0 / float(bands)) + 1.0
		var c := top.lerp(mid, smoothstep(0.0, 0.65, t)).lerp(low, smoothstep(0.6, 1.0, t))
		draw_rect(Rect2(-2600.0, y0, 5200.0, y1 - y0), c)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	for i in range(110):
		var sx := rng.randf_range(-2000.0, 2000.0)
		var sy := rng.randf_range(-1750.0, 70.0)
		var phase := rng.randf() * TAU
		var a := 0.30 + 0.30 * sin(_time * 1.4 + phase)
		var r := rng.randf_range(1.5, 3.2)
		draw_circle(Vector2(sx, sy), r, Color(0.85, 0.92, 1.0, maxf(0.08, a)))
	draw_circle(Vector2(760.0, -620.0), 150.0, Color(0.75, 0.82, 1.0, 0.05))
	draw_circle(Vector2(760.0, -620.0), 92.0, Color(0.75, 0.82, 1.0, 0.09))
	draw_circle(Vector2(760.0, -620.0), 62.0, Color("f3e6bd"))
	draw_circle(Vector2(738.0, -638.0), 10.0, Color("e2d2a2"))
	draw_circle(Vector2(782.0, -604.0), 14.0, Color("e2d2a2"))
	draw_circle(Vector2(744.0, -594.0), 6.0, Color("e2d2a2"))
	_hills(0.0, Color("1b2747"), 35.0, 0.8)
	_hills(2.2, Color("141d39"), 52.0, 1.35)
	draw_rect(Rect2(-2600.0, HORIZON - 5.0, 5200.0, 5.0), Color("3b4a70"))

func _hills(phase: float, color: Color, height: float, freq: float) -> void:
	var points := PackedVector2Array()
	points.append(Vector2(-2600.0, HORIZON + 4.0))
	var x := -2600.0
	while x <= 2600.0:
		var y := HORIZON - height + sin(x * 0.004 * freq + phase) * height * 0.55 + sin(x * 0.011 * freq + phase * 1.7) * height * 0.25
		points.append(Vector2(x, y))
		x += 40.0
	points.append(Vector2(2600.0, HORIZON + 4.0))
	draw_colored_polygon(points, color)
