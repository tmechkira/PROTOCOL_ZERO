@tool
extends Node2D

## Place the origin at the upper corner of the platform.
@export_range(64, 1000) var height := 170.0:
	set(value):
		height = value
		queue_redraw()
@export_enum("Left:-1", "Right:1") var platform_side := 1:
	set(value):
		platform_side = value
		queue_redraw()
@export_range(8, 48) var grab_reach := 30.0

const OFFSET := 24.0

func _ready() -> void:
	add_to_group("street_ladder")

func rail_x() -> float:
	return global_position.x - platform_side * OFFSET

func entry(player, descending: bool) -> bool:
	var feet: Vector2 = player.global_position + Vector2.DOWN * player.standing_shape.size.y * 0.5
	var from_top := (feet.x - global_position.x) * platform_side
	if descending:
		return player.is_on_floor() and absf(feet.y - global_position.y) < 2 and from_top >= 0 and from_top <= grab_reach + OFFSET
	return absf(feet.x - rail_x()) <= grab_reach and feet.y > global_position.y + 1 and feet.y <= global_position.y + height + 1

func _draw() -> void:
	draw_set_transform(Vector2(-platform_side * OFFSET, 0))
	var steel := Color("648198")
	var dark := Color("152138")
	var paint := Color("ffb84b")
	for y in range(0,int(height),18):
		draw_rect(Rect2(-17,y,34,7), dark)
		draw_rect(Rect2(-16,y,32,4), steel)
		draw_rect(Rect2(-15,y,30,2), Color("d6e9df"))
	for x in [-16,16]:
		draw_rect(Rect2(x-5,-23,10,height+23),dark)
		draw_rect(Rect2(x-3,-21,6,height+19),paint)
		draw_rect(Rect2(x-3,-21,2,height+19),Color("ffed9e"))
		for y in range(7,int(height),54):
			draw_rect(Rect2(x-4,y,8,9),steel)
			draw_circle(Vector2(x,y+4),2,dark)
		draw_rect(Rect2(x-4,-23,8,6),Color("60f9db"))
