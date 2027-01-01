extends StaticBody2D

const PANEL = preload("res://art/street/fill_variation_02.png")
const EDGE = preload("res://art/street/top_edge_variation_01.png")
const PIPE = preload("res://art/street/scrap_wreckage_01.png")
const MOTOR = preload("res://art/street/salvaged_components_01.png")
const DARK := Color("101726")
const STEEL := Color("273449")
const PAINT := Color("ffbe60")
const MINT := Color("72f9dc")
@export_enum("road","wall","shaft","shutter","barrier") var kind := "road"

func _draw() -> void:
	var size: Vector2 = $Shape.shape.size
	var w := size.x
	var h := size.y
	var rng := RandomNumberGenerator.new()
	rng.seed = int(position.x) + 217
	if kind == "road":
		if name == &"Arena":
			terminal(w)
		elif name in [&"Crane", &"Lift", &"ControlRoom", &"Overpass", &"HighRail"]:
			crane(w)
		elif name in [&"Tram", &"Freight", &"Concourse", &"EndRail", &"BusRoof", &"BrokenTrack"]:
			train(w)
		else:
			street(w, rng)
	draw_set_transform(Vector2.ZERO)
	draw_rect(Rect2(Vector2.ZERO, size), DARK)
	if kind == "barrier":
		draw_texture_rect(EDGE, Rect2(-1, -2, w+2, h+2), false, Color("f0c38b"))
		draw_rect(Rect2(0, 0, w, 3), PAINT)
		return
	if kind in ["shutter", "shaft", "wall"]:
		for x in range(0, int(w), 96):
			for y in range(0, int(h), 96):
				draw_texture_rect(PANEL, Rect2(x,y,minf(96,w-x),minf(96,h-y)),false,Color("493c56"))
		for x in [0.0, w-9]:
			draw_rect(Rect2(x,0,9,h), STEEL)
			for y in range(15, int(h)-8, 40):
				draw_rect(Rect2(x+2,y,5,12), MINT if kind == "shaft" else PAINT)
		if kind == "shutter":
			for y in range(20, int(h)-35, 18):
				draw_rect(Rect2(10,y,w-20,5),DARK)
			for x in range(0, int(w)-12, 24):
				draw_line(Vector2(x,h-3), Vector2(x+10,h-17), PAINT, 7)
		if kind != "shaft":
			return
	else:
		for x in range(0, int(w)-40, 96):
			draw_rect(Rect2(x,30,92,h-30), Color("161f30"))
			draw_line(Vector2(x,47), Vector2(x+85,130), DARK, 12)
			draw_rect(Rect2(x+6,35,78,4),STEEL)
			for i in 6:
				var a := Vector2(x + rng.randi_range(8,80), rng.randi_range(50,150))
				draw_line(a, a+Vector2(-4,12),Color("2e3545"),1)
		for x in [0.0,w-12]:
			draw_rect(Rect2(x,0,12,h),STEEL)
			for y in range(25, int(h), 50):
				draw_rect(Rect2(x+3,y,6,19), Color("be6348"))
	draw_rect(Rect2(0,0,w,24),Color("455266"))
	draw_rect(Rect2(0,0,w,4),Color("9db4be"))
	for x in range(0,int(w),76):
		draw_rect(Rect2(x,6,2,18), DARK)
		draw_rect(Rect2(x+6,12,4,4), STEEL)
	var ends := [0.0,w-62] if w > 124 else [0.0]
	for x in ends:
		draw_rect(Rect2(x,0,62,5),PAINT)
		for i in 4:
			draw_line(Vector2(x+4+i*14,21),Vector2(x+11+i*14,9),PAINT,5)

func street(w: float, rng: RandomNumberGenerator) -> void:
	var signs := ["NOVA", "TRANSIT", "HOTEL", "GARAGE", "METRO", "CLINIC"]
	for x in range(40, int(w)-330, 632):
		var height := rng.randi_range(188, 336)
		var tint := Color("29283d").lerp(Color("3a364b"),rng.randf())
		draw_rect(Rect2(x,-height,275,height),tint)
		for i in 11:
			var rise := rng.randi_range(0,50)
			draw_rect(Rect2(x+i*25,-height-rise,25,rise+2),tint)
			if i%3 == 0:
				draw_line(Vector2(x+i*25,-height),Vector2(x+i*25+15,-height-rise-28), tint, 3)
		for y in range(-height+15,-106,55):
			for k in 6:
				var a := Vector2(x + 13 + k*43,y)
				draw_rect(Rect2(a,Vector2(31,40)),Color("1b2034"))
				draw_rect(Rect2(a+Vector2(1,1),Vector2(29,15)), Color("d67b5f") if rng.randf()<0.12 else Color("3d3d54"))
				if rng.randf()<0.25:
					draw_line(a+Vector2(1,34), a+Vector2(29,9),Color("4a4051"),6)
			draw_rect(Rect2(x-4,y+43,283,4),Color("181e31"))
		draw_rect(Rect2(x,-91,275,91),Color("1b2337"))
		for y in range(-82,-8,9):
			draw_line(Vector2(x+18,y),Vector2(x+148,y),Color("31354a"),4)
		for k in 4:
			draw_rect(Rect2(x+170+k*24,-84,19,84), Color("473446"))
		draw_rect(Rect2(x-6,-104,286,13),Color("494356"))
		draw_rect(Rect2(x+20,-90,121,29),DARK)
		draw_string(ThemeDB.fallback_font,Vector2(x+20,-69),signs[rng.randi_range(0,5)],HORIZONTAL_ALIGNMENT_CENTER,121,16,Color("e88370"))
		var post := Vector2(x+309,-237)
		draw_line(Vector2(x+326,0),post,Color("1c2031"),8)
		draw_line(post,post+Vector2(33,-27),DARK,6)
		draw_rect(Rect2(post+Vector2(31,-29),Vector2(57,9)),DARK)
		draw_rect(Rect2(post+Vector2(34,-21),Vector2(49,4)),Color("ffdc92"))
		draw_colored_polygon(PackedVector2Array([post+Vector2(35,-17),post+Vector2(82,-17),post+Vector2(155,230),post+Vector2(-54,230)]),Color("ffc97b14"))
		var span := minf(w - x - 330, 632.0)
		if span < 632 and span > 120:
			draw_line(post + Vector2(span,0),post + Vector2(span-20,240),DARK,6)
		for cable in (2 if span > 120 else 0):
			var points := PackedVector2Array()
			for i in 41:
				var t := i/40.0
				points.append(post+Vector2(t*span,(75+cable*19)*sin(t*PI)*span/632))
			draw_polyline(points,Color("232437"),2,true)
		if x + 536 < w:
			wreck(Vector2(x+468,0),rng)
	for i in int(w/24):
		var base := rng.randf_range(15,w-15)
		draw_colored_polygon(PackedVector2Array([Vector2(base-18,0),Vector2(base,rng.randf_range(-18,-4)),Vector2(base+22,0)]),Color("202638"))

func wreck(at: Vector2, rng: RandomNumberGenerator) -> void:
	draw_set_transform(at,-0.065)
	var body := Color("713c42") if rng.randf() > 0.5 else Color("354057")
	draw_colored_polygon(PackedVector2Array([Vector2(-74,-13),Vector2(-70,-40),Vector2(-54,-42),Vector2(-29,-67),Vector2(22,-64),Vector2(46,-41),Vector2(84,-32),Vector2(78,-8)]),body)
	draw_colored_polygon(PackedVector2Array([Vector2(-44,-41),Vector2(-26,-61),Vector2(18,-58),Vector2(36,-40)]),DARK)
	draw_line(Vector2(-7,-62),Vector2(-4,-37),body,6)
	draw_rect(Rect2(-70,-35,143,4),Color("998179"))
	draw_rect(Rect2(66,-31,13,6),PAINT)
	for wheel in [-43,47]:
		draw_circle(Vector2(wheel,-13),15,DARK)
		draw_circle(Vector2(wheel,-13),8,Color("555166"))
	draw_texture_rect(MOTOR,Rect2(38,-53,44,42),false,Color("9b8290"))
	draw_texture_rect(PIPE,Rect2(-100,-29,36,36),false,Color("837587"))
	draw_set_transform(Vector2.ZERO)

func crane(w: float) -> void:
	draw_set_transform(Vector2(w * 0.36, 0))
	var paint := Color("915040")
	for x in [0,48]:
		draw_line(Vector2(x,0),Vector2(x,-367),DARK,9)
		draw_line(Vector2(x,0),Vector2(x,-367),paint,5)
	for y in range(-360,0,48):
		draw_line(Vector2(0,y), Vector2(48,y+48),paint,5)
		draw_line(Vector2(48,y), Vector2(0,y+48),paint,4)
	draw_line(Vector2(-146,-305),Vector2(330,-305),DARK,20)
	draw_line(Vector2(-146,-311),Vector2(330,-311),paint,6)
	draw_line(Vector2(-136,-313),Vector2(24,-400),DARK,4)
	draw_line(Vector2(24,-400),Vector2(322,-314),DARK,4)
	draw_line(Vector2(24,-400),Vector2(24,-300),DARK,8)
	draw_circle(Vector2(24,-400),5,Color("ff684f"))
	draw_rect(Rect2(-140,-303,61,48),STEEL)
	draw_rect(Rect2(43,-296,63,57),paint)
	draw_rect(Rect2(50,-290,52,35),DARK)
	for x in [212,230]:
		draw_line(Vector2(x,-305),Vector2(x,-156),DARK,3)
	draw_rect(Rect2(203,-156,37,25),paint)
	draw_arc(Vector2(221,-121),11,0,PI*1.5,14,DARK,5,true)
	draw_set_transform(Vector2.ZERO)
	for x in range(0,int(w)-74,72):
		draw_rect(Rect2(x,-49,5,49),STEEL)
		draw_rect(Rect2(x,-50,73,4),STEEL)
		draw_rect(Rect2(x,-27,73,3),STEEL)

func train(w: float) -> void:
	for i in int(w / 380):
		draw_set_transform(Vector2(36+i*370,1),-0.018 if i == 0 else 0.018)
		for x in [38, 76, 291, 329]:
			draw_circle(Vector2(x,-5),11,DARK)
		draw_rect(Rect2(0,-120,358,117),Color("36364f"))
		draw_rect(Rect2(0,-120,358,9),Color("737389"))
		draw_rect(Rect2(0,-53,358,13),Color("a95b48"))
		for k in 8:
			var x := 13 + k * 42
			if k == 2 or k == 6:
				draw_rect(Rect2(x,-105,36,100),DARK)
				draw_rect(Rect2(x+15,-105,3,99),STEEL)
			else:
				draw_rect(Rect2(x,-100,34,38),DARK)
				draw_line(Vector2(x+1,-96),Vector2(x+33,-96),Color("f89e70"),2)
				if k%2:
					draw_line(Vector2(x+31,-97),Vector2(x+15,-82),Color("676378"),2)
					draw_line(Vector2(x+15,-82),Vector2(x+20,-62),Color("676378"),2)
		draw_string(ThemeDB.fallback_font, Vector2(13,-17), "PZ   /   0" + str(i+1), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("beb1af"))
	draw_set_transform(Vector2.ZERO)

func terminal(w: float) -> void:
	for x in [100.0,w-100]:
		draw_rect(Rect2(x-40,-450,80,450),STEEL)
		for y in range(-427,-20,44):
			draw_rect(Rect2(x-23,y,46,9), Color("db6859"))
	draw_rect(Rect2(60,-442,w-120,26), DARK)
	draw_rect(Rect2(60,-416,w-120,5),PAINT)
