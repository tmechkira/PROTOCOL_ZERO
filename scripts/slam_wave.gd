extends Node2D

var radius: float = 55.0
var lifetime: float = 0.35
var color: Color = Color(0.2, 0.75, 1.0, 0.85)
var elapsed: float = 0.0


func _process(delta: float) -> void:
	elapsed += delta
	if elapsed >= lifetime:
		queue_free()
	else:
		queue_redraw()


func _draw() -> void:
	var progress := clampf(elapsed / maxf(lifetime, 0.01), 0.0, 1.0)
	var current_radius := radius * lerpf(0.15, 1.0, progress)
	var tint := color
	tint.a *= 1.0 - progress
	draw_arc(Vector2.ZERO, current_radius, PI, TAU, 48, tint, 3.0, true)
	draw_line(Vector2(-current_radius, 0), Vector2(current_radius, 0), tint, 3.0, true)
