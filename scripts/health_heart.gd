extends Control

var fill_amount: float = 1.0
var fill_color: Color
var outline_color: Color
var blink: bool = false
var blink_period: float = 0.7
var shake_remaining: float = 0.0
var shake_strength: float = 2.0
var shake_duration: float = 0.25
var elapsed: float = 0.0
var outline := PackedVector2Array()
var half_polygon := PackedVector2Array()

func _ready() -> void:
	custom_minimum_size = Vector2(36, 32)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in range(64):
		var angle := TAU * i / 64.0
		var x := 16.0 * pow(sin(angle), 3)
		var y := 13.0 * cos(angle) - 5.0 * cos(2 * angle) - 2.0 * cos(3 * angle) - cos(4 * angle)
		outline.append(Vector2(18 + x * 0.9, 15 - y * 0.85))
	var left := PackedVector2Array([Vector2(0, 0), Vector2(18, 0), Vector2(18, 34), Vector2(0, 34)])
	var pieces := Geometry2D.intersect_polygons(outline, left)
	if not pieces.is_empty():
		half_polygon = pieces[0]

func _process(delta: float) -> void:
	elapsed += delta
	var was_shaking := shake_remaining > 0.0
	shake_remaining = maxf(0.0, shake_remaining - delta)
	if blink or was_shaking:
		queue_redraw()

func _draw() -> void:
	var shift := Vector2.ZERO
	if shake_remaining > 0.0:
		var strength := shake_strength * shake_remaining / maxf(shake_duration, 0.01)
		shift = Vector2(sin(elapsed * 90), cos(elapsed * 75)) * strength
	draw_set_transform(shift)
	var tint := fill_color
	if blink:
		tint.a *= 0.25 + 0.75 * (0.5 + 0.5 * sin(TAU * elapsed / maxf(blink_period, 0.1)))
	if fill_amount >= 1.0:
		draw_colored_polygon(outline, tint)
	elif fill_amount > 0.0 and not half_polygon.is_empty():
		draw_colored_polygon(half_polygon, tint)
	if not outline.is_empty():
		var closed := outline.duplicate()
		closed.append(outline[0])
		draw_polyline(closed, outline_color, 1.8, true)
