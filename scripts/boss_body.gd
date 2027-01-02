extends Area2D

const INK := Color("111526")
const IRON := Color("384760")
const STEEL := Color("758ca1")
const WHITE := Color("d4e3df")
const BRASS := Color("ffae39")
@onready var boss = get_parent()

func take_damage(amount: float) -> void:
	boss.take_damage(amount)

func armor(x: int, y: int, w: int, h: int, color: Color) -> void:
	draw_rect(Rect2(x-3,y-3,w+6,h+6), INK)
	draw_rect(Rect2(x,y,w,h), color)
	draw_rect(Rect2(x,y,w,3), color.lightened(0.38))
	draw_rect(Rect2(x,y+h-5,w,5), color.darkened(0.35))

func _draw() -> void:
	var burning: bool = boss.phase_two or boss.state == boss.State.WARNING
	var glow := Color("ff512d") if burning else Color("40ffdd")
	if boss.state == boss.State.WAITING:
		glow = Color("667d98")
	var moving: bool = boss.state == boss.State.CHARGE
	var jumping: bool = boss.state == boss.State.SLAM
	var bob := 2 * sin(boss.elapsed * 5.0)
	if boss.state == boss.State.WARNING:
		bob = 9 * boss.elapsed / boss.duration
	var shell := Color("f06531") if boss.phase_two else BRASS
	if boss.flash > 0:
		shell = Color.WHITE
	draw_set_transform(Vector2.ZERO, 0, Vector2(boss.facing,1))
	for side in [-1,1]:
		var x: int = side * 38
		var lift := -12 if jumping else 0
		armor(x-10, 6, 20, 43, STEEL)
		armor(x-21, 23+lift, 42, 26, IRON)
		armor(x-27, 46+lift, 56, 16, STEEL)
		draw_rect(Rect2(x-20, 30+lift, 40, 5), glow)
		if moving:
			for i in 3:
				draw_line(Vector2(x-22,43+i*7), Vector2(x-70-15*i,45+i*7), glow, 4)
	draw_set_transform(Vector2(0,bob), 0, Vector2(boss.facing,1))
	armor(-44,-42,88,68,IRON)
	armor(-32,-65,67,35,STEEL)
	armor(-23,-56,59,18,INK)
	draw_rect(Rect2(-16,-51,50,6),glow)
	draw_rect(Rect2(16,-53,8,10),Color.WHITE)
	for side in [-1,1]:
		var x: int = side*51
		armor(x-15,-24,32,49,STEEL)
		armor(x-22,-48,44,30,shell)
		armor(x-18,0,40,30,IRON)
		for i in 3:
			draw_rect(Rect2(x-12+i*10,-39,6,11), INK)
		draw_rect(Rect2(x-12,7,26,4), glow)
	for i in 4:
		draw_line(Vector2(-34+i*16,18),Vector2(-29+i*16,11),shell,5)
	draw_circle(Vector2(2,-7),28,INK)
	draw_circle(Vector2(2,-7),23,STEEL)
	draw_circle(Vector2(2,-7),19,INK)
	draw_arc(Vector2(2,-7),14,boss.elapsed*3,boss.elapsed*3+4.6,30,glow,4)
	draw_circle(Vector2(2,-7),8,glow)
	draw_circle(Vector2(2,-7),4,WHITE)
	for i in 4:
		draw_circle(Vector2(2,-7),16+i*4,Color(glow,0.07))
