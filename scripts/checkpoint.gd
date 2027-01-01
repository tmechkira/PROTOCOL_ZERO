extends Area2D

var active := false

func set_active(value: bool) -> void:
	active = value
	queue_redraw()

func _draw() -> void:
	var tint := Color("66ffc1") if active else Color("68caff")
	draw_line(Vector2(0, 26), Vector2(0, -68), Color("65778b"), 4)
	draw_rect(Rect2(-16, 22, 32, 6), tint)
	var beacon := Vector2(0, -70)
	draw_circle(beacon, 20, Color(tint, 0.12))
	draw_circle(beacon, 13, Color("112539"))
	draw_circle(beacon, 13, tint, false, 2, true)
	if active:
		draw_polyline(PackedVector2Array([beacon + Vector2(-7, 0), beacon + Vector2(-2, 5), beacon + Vector2(7, -5)]), tint, 3, true)
	else:
		draw_circle(beacon, 5, tint)
	draw_string(ThemeDB.fallback_font, Vector2(-70, -100), "SAVED" if active else "CHECKPOINT", HORIZONTAL_ALIGNMENT_CENTER, 140, 13, tint)
