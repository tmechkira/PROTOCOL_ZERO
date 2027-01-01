extends Node2D

@export var title := ""
@export var hint := ""

func _draw() -> void:
	var font := ThemeDB.fallback_font
	var width := maxf(font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x, font.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x) + 36
	var box := Rect2(-width / 2, -24, width, 40 if hint.is_empty() else 58)
	draw_rect(box, Color("101c30f5"))
	draw_rect(box, Color("61838c"), false, 1)
	draw_rect(Rect2(box.position, Vector2(4, box.size.y)), Color("68f5dc"))
	draw_string(font, Vector2(-width/2, 1), title, HORIZONTAL_ALIGNMENT_CENTER, width, 16, Color("82ffe0"))
	if not hint.is_empty():
		draw_string(font, Vector2(-width/2, 21), hint, HORIZONTAL_ALIGNMENT_CENTER, width, 13, Color("ebf2ff"))
