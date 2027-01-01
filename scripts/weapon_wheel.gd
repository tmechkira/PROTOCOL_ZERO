extends Control

const ART := "res://art/hero/source/textures/packs/parts_pack_base/thumbnail/"
const ICONS := {
	"SWORD": preload(ART + "sword/fa_wp_main_sword_001_blue.png"),
	"PISTOL": preload(ART + "gun/fa_wp_main_gun_002.png"),
	"RIFLE": preload(ART + "gun/fa_wp_main_gun_003.png"),
}
const GOLD := Color("ffd688")
const CYAN := Color("62e4ff")
const INK := Color("0a111e")
@export_range(130, 220) var radius := 178.0
@export_range(12, 65) var dead_zone := 48.0

var names: Array = []
var current := 0
var hovered := -1

func open(equipped: int, weapons: Array) -> void:
	names = weapons
	current = equipped
	show()
	preview(get_local_mouse_position())
	queue_redraw()

func close() -> int:
	hide()
	return current if hovered < 0 else hovered

func _input(event: InputEvent) -> void:
	if visible and event is InputEventMouseMotion:
		preview(make_canvas_position_local(event.position))

func preview(point: Vector2) -> void:
	var offset := point - size * 0.5
	var index := -1
	if offset.length() >= dead_zone:
		index = posmod(roundi((offset.angle() + PI / 2) * names.size() / TAU), names.size())
	if index != hovered:
		hovered = index
		queue_redraw()

func caption(at: Vector2, title: String, pixels: int, color: Color) -> void:
	draw_string(get_theme_default_font(), at + Vector2(-120, pixels * 0.35), title, HORIZONTAL_ALIGNMENT_CENTER, 240, pixels, color)

func _draw() -> void:
	if names.is_empty():
		return
	var center := size * 0.5
	var step := TAU / names.size()
	var inner := radius * 0.39
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.01, 0.025, 0.055, 0.67))
	draw_circle(center, radius + 9, INK, true, -1, true)
	draw_circle(center, radius + 9, Color("34465c"), false, 1.5, true)
	for i in names.size():
		var angle := i * step - PI / 2
		var start := angle - step * 0.5 + 0.025
		var end := angle + step * 0.5 - 0.025
		var selected := i == hovered
		var mid := (radius + inner) * 0.5
		var tint := Color("164b63") if selected else Color("1c293d")
		draw_arc(center, mid, start, end, 72, tint, radius - inner, true)
		draw_arc(center, radius, start, end, 72, CYAN if selected else Color("485b72"), 4 if selected else 1, true)
		if i == current:
			draw_arc(center, inner + 2, start, end, 64, GOLD, 4, true)
		var at := center + Vector2.from_angle(angle) * mid
		var icon_size := Vector2.ONE * (radius * 0.34)
		draw_texture_rect(ICONS[names[i]], Rect2(at - icon_size * 0.5 - Vector2(0, 13), icon_size), false)
		caption(at + Vector2(0, 26), names[i].replace("_", " "), 14, CYAN if selected else Color.WHITE)
		if i == current:
			caption(at + Vector2(0, 42), "EQUIPPED", 10, GOLD)
	caption(center - Vector2(0, 12), "RELEASE TAB", 11, Color("a1b6cc"))
	caption(center + Vector2(0, 10), "KEEP" if hovered < 0 else names[hovered].replace("_", " "), 16, CYAN)
	caption(center + Vector2(0, radius + 38), "Move to center to keep weapon", 13, Color("c3d4e8"))
