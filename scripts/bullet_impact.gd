extends Node2D

var tint := Color("ffe4a1")
var surface_normal := Vector2.ZERO
var elapsed := 0.0

func _process(delta: float) -> void:
	elapsed += delta
	if elapsed >= 0.22:
		queue_free()
	else:
		queue_redraw()

func _draw() -> void:
	var color := tint
	color.a *= 1.0 - elapsed / 0.22
	for i in range(8):
		var ray := Vector2.from_angle(TAU * i / 8.0)
		if not surface_normal.is_zero_approx():
			ray = surface_normal.rotated(lerpf(-1.35, 1.35, i / 7.0))
		var point := ray * (3.0 + elapsed * (45.0 + i * 4.0))
		draw_line(point, point + ray * 3.0, color, 1.5, true)
