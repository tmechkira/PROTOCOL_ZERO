extends Node2D

func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_2d()
	if camera:
		var progress := smoothstep(6500, 37000, camera.get_screen_center_position().x)
		modulate = Color.WHITE.lerp(Color("6778bc"), progress)
		position.y = progress * 60

# Dusk through the dust above the elevated road.
func _draw() -> void:
	var top := Color("362e57")
	var haze := Color("f67d63")
	draw_rect(Rect2(0, -64, 1152, 64), top)
	for i in 162:
		var t := i / 100.0
		var tint := top.lerp(haze, minf(1, t)).lerp(Color("ffd58d"), smoothstep(0.55, 1.3, t))
		draw_rect(Rect2(0, i * 4, 1152, 4), tint)
	var sun := Vector2(780, 222)
	for i in 24:
		draw_circle(sun, 150 - i * 3, Color(1, 0.61, 0.28, 0.022))
	draw_circle(sun, 68, Color("ffe2ac"), true, -1, true)
	var rng := RandomNumberGenerator.new()
	rng.seed = 430
	for i in 35:
		var x := rng.randf_range(-160, 1140)
		var y := rng.randf_range(72, 300)
		draw_colored_polygon(PackedVector2Array([Vector2(x,y), Vector2(x+125,y-6), Vector2(x+220,y-4), Vector2(x+300,y), Vector2(x+80,y+2)]), Color(0.46,0.24,0.39,rng.randf_range(0.04,0.18)))
	for i in 38:
		draw_circle(Vector2(rng.randf_range(0,1152),rng.randf_range(0,125)),rng.randf_range(0.45,1.15),Color("efc9a375"))
