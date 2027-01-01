extends Node2D

@export var near := false
const PERIOD := 2304

func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_2d()
	if camera:
		var center := camera.get_screen_center_position()
		position.x = -fposmod(center.x * (0.32 if near else 0.12), PERIOD)
		position.y = (350 - center.y) * (0.22 if near else 0.09)
		modulate = Color.WHITE.lerp(Color("7e8ae0"), smoothstep(6500, 37000, center.x))

func _draw() -> void:
	var rng := RandomNumberGenerator.new()
	for copy in 2:
		rng.seed = 741 if near else 211
		var x := 0
		while x < PERIOD:
			var w := mini(PERIOD - x, rng.randi_range(78, 155) if near else rng.randi_range(36, 94))
			var h := rng.randi_range(300, 458) if near else rng.randi_range(204, 364)
			if x > 690 and x < 935:
				h = maxi(h, 324)
			draw_set_transform(Vector2(x + copy * PERIOD, h))
			var tint := Color("342e46").lerp(Color("554055"), rng.randf()) if near else Color("80485c").lerp(Color("ac5861"), rng.randf())
			draw_rect(Rect2(0, 16, w, 520), tint)
			for j in range(0, w, 12):
				var top := rng.randi_range(-15, 16)
				draw_rect(Rect2(j, top, mini(12, w-j), 40), tint)
				if top > 5:
					draw_line(Vector2(j, top), Vector2(j+5, -12), tint, 1.5)
			draw_rect(Rect2(w * 0.76, 16, w * 0.24, 520), Color("140f272f"))
			if rng.randf() > 0.6:
				var mast := w * 0.65
				draw_line(Vector2(mast, 20), Vector2(mast, -60), tint, 3)
				draw_line(Vector2(mast-18,-45), Vector2(mast+12,-45), tint, 2)
				draw_circle(Vector2(mast,-60), 2, Color("ff9376"))
			for row in range(28, 355, 22 if near else 15):
				for col in range(8, w - 9, 18 if near else 13):
					if rng.randf() < 0.44:
						continue
					var pane := Color("ffb369b0") if rng.randf() < 0.085 else Color("160f302d")
					draw_rect(Rect2(col,row,9 if near else 6,9 if near else 5),pane)
			if near and rng.randf() < 0.3:
				for i in 14:
					draw_circle(Vector2(w/2.0+i*5+10*sin(i), -i*10), 9+i*1.7, Color("36293e25"))
			x += w
		if near:
			draw_set_transform(Vector2(copy * PERIOD, 0))
			for i in 6:
				var pier := i * 384
				draw_rect(Rect2(pier,491,24,250), Color("23263c"))
				draw_line(Vector2(pier,560),Vector2(pier+64,490),Color("23263c"),12)
			draw_rect(Rect2(0, 482, PERIOD, 17),Color("23263c"))
			draw_rect(Rect2(0, 620, PERIOD, 110),Color("151d31"))
