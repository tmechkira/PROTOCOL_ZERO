extends Control

const DARK := Color("0a1120")
const ICE := Color("9df6ef")
const ORANGE := Color("ffae48")
const RED := Color("ff594a")
@onready var boss = get_parent().get_parent()

func _unhandled_input(event: InputEvent) -> void:
	if visible and boss.complete and event.is_action_pressed("ui_cancel"):
		hide()
		get_tree().paused = false
		get_viewport().set_input_as_handled()

func caption(y: float, text: String, pixels: int, tint: Color) -> void:
	draw_string(ThemeDB.fallback_font, Vector2(-400,y), text, HORIZONTAL_ALIGNMENT_CENTER, 800, pixels, tint)

func _draw() -> void:
	if boss.complete:
		draw_rect(Rect2(Vector2.ZERO,size),Color("040912bc"))
		draw_set_transform(size / 2)
		draw_rect(Rect2(-295,-126,590,252),DARK)
		draw_rect(Rect2(-295,-126,590,252),ICE,false,2)
		caption(-82,"01     /     ASH STREET      •      TERMINUS",16,ICE)
		caption(-14,"AREA COMPLETE",44,Color.WHITE)
		caption(41,"+%d METAL       +%d ELECTRONICS" % [boss.reward_metal,boss.reward_electronics],20,ORANGE)
		caption(96,"ESC    /    CLOSE",14,Color("b4c1db"))
		return
	draw_set_transform(Vector2(size.x/2,20))
	var ratio: float = boss.health.current_health / boss.health.max_health
	var tint := RED if boss.phase_two else ORANGE
	draw_rect(Rect2(-235,0,470,59),DARK)
	var phase := "II" if boss.phase_two else "I"
	caption(23,"WARDEN   /   01        •        PHASE " + phase,16,Color.WHITE)
	draw_rect(Rect2(-220,34,440,12), Color("372338"))
	draw_rect(Rect2(-220,34,440*ratio,12), tint)
	for i in range(1,10):
		draw_rect(Rect2(-220+i*44,34,2,12), DARK)
	if boss.state == boss.State.WARNING:
		draw_rect(Rect2(-146,65,292,35), DARK)
		caption(89,"!    " + boss.NAMES[boss.attack] + "    !",17, ORANGE)
		draw_rect(Rect2(-146,100,292*boss.elapsed/boss.duration,3),RED)
