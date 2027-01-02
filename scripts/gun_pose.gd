extends Node2D

# Original head and chest from the same kit used by tools/bake_hero.gd.
const KIT := "res://art/hero/source/textures/packs/parts_pack_base/"
const HEAD := preload(KIT + "character/default/head.png")
const EYES := preload(KIT + "character/eye/body_eye_001.png")
const HAIR := preload(KIT + "character/hair/body_hair_001.png")
const CHEST := preload(KIT + "parts/chest/fa_chest_002_dark.png")
const INK := Color("100e19")
const CLOTH := Color("474050")
const SKIN := Color("dfae8c")

@onready var player = get_parent()
@onready var gun = player.get_node("GunCombat")
var leg_side := 1.0
var upper_side := 1.0
var head_pitch := 0.0
var stride := 0.0
var pace := 0.0

func _physics_process(delta: float) -> void:
	if not visible:
		return
	pace = clampf(absf(player.velocity.x) / player.run_speed, 0, 1)
	if player.is_on_floor():
		stride = fmod(stride + absf(player.velocity.x) * delta * TAU / 66.0, TAU)

func update_pose() -> void:
	if absf(gun.aim.x) > 0.001:
		upper_side = signf(gun.aim.x)
	var axis: float = player.move_axis()
	if is_zero_approx(axis):
		axis = player.velocity.x if absf(player.velocity.x) > 5 else upper_side
	leg_side = signf(axis)
	head_pitch = clampf(atan2(gun.aim.y, absf(gun.aim.x)) * 0.34, -0.44, 0.44)
	scale = Vector2(0.86, 0.59) if player.is_low_profile else Vector2.ONE
	position.y = 28 * (1.0 - scale.y)
	queue_redraw()

func part(texture: Texture2D, at: Vector2, tint := Color.WHITE) -> void:
	draw_texture(texture, at - texture.get_size() * 0.5, tint)

func leg(side: float) -> void:
	var air: bool = not player.is_on_floor()
	var swing := side * sin(stride) * pace if not air else side * 0.65
	var lift := maxf(0, side * cos(stride)) * pace * 6 if not air else (6.0 if side > 0 else 2.0)
	var hip := Vector2(side * 4, 12)
	var boot := Vector2(side * (6.0 - pace * 4.0) + swing * 11, 25 - lift)
	var knee := (hip + boot) * 0.5 + Vector2(1 + lift * 0.7, -lift * 0.45)
	var line := PackedVector2Array([hip, knee, boot])
	draw_polyline(line, INK, 9, true)
	draw_polyline(line, CLOTH if side > 0 else Color("303040"), 5, true)
	draw_line(boot - Vector2(3,0), boot + Vector2(6,0), INK, 6)
	draw_line(boot, boot + Vector2(5,0), Color("849aaa"), 2)

func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0, Vector2(leg_side,1))
	leg(-1)
	leg(1)
	var bob := -absf(sin(stride)) * pace * 1.8 if player.is_on_floor() else 0.0
	draw_set_transform(Vector2(0,6 + bob), head_pitch * upper_side * 0.32, Vector2(upper_side * 0.56,0.46))
	part(CHEST, Vector2.ZERO)
	draw_rect(Rect2(9,6,8,5), Color("63d7de"))
	draw_set_transform(Vector2(upper_side * (-1 + minf(0, head_pitch) * 17), -8 + bob), head_pitch * upper_side, Vector2(upper_side * 0.53,0.53))
	part(HEAD, Vector2.ZERO, SKIN)
	part(EYES, Vector2(13.5,5.5))
	part(HAIR, Vector2(2.5,-2.5), Color("222737"))
