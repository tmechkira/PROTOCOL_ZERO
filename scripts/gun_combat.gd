extends Node2D

const BULLET = preload("res://scripts/pistol_bullet.gd")
@export_range(0.0, 1000.0) var damage: float = 12.0
@export_range(1, 100) var magazine_size: int = 12
@export_range(0.05, 10.0) var reload_time: float = 1.1
## Shots per second while holding the fire button.
@export_range(0.1, 30.0) var fire_rate: float = 4.0
@export_range(100.0, 5000.0) var bullet_speed: float = 1000.0
@export_range(0.1, 5.0) var bullet_lifetime: float = 1.5
@export_range(0.0, 10.0) var recoil_distance: float = 3.0
@export var effect_color: Color = Color("ffe4a1")

var equipped := false
var ammo := 0
var reload_remaining := 0.0
var cooldown := 0.0
var flash_remaining := 0.0
var aim := Vector2.RIGHT
var shots_fired := 0
@onready var player = get_parent()
@onready var ammo_label: Label = get_parent().get_node("HumanHUD/Root/Panel/Content/Ammo")

func _ready() -> void:
	ammo = magazine_size
	update_counter()

func update_weapon_selection() -> void:
	if Input.is_action_just_pressed("switch_weapon"):
		equipped = not equipped
		player.get_node("SwordCombat").cancel()
		reload_remaining = 0.0
		flash_remaining = 0.0
		update_counter()
		queue_redraw()

func can_fire() -> bool:
	return equipped and not player.is_super_dashing and not player.is_slamming and not player.is_ledge_hanging and not player.is_ledge_climbing and not player.is_vaulting

func get_aim_direction() -> Vector2:
	return quantize_aim(get_global_mouse_position() - global_position)

func quantize_aim(offset: Vector2) -> Vector2:
	if offset.length_squared() < 16.0:
		return Vector2(player.facing_direction, 0.0)
	return Vector2.from_angle(roundf(offset.angle() / (PI / 4.0)) * (PI / 4.0))

func _physics_process(delta: float) -> void:
	cooldown = maxf(0.0, cooldown - delta)
	# Avoid an extra physics tick when 0.25 s leaves a tiny rounding remainder.
	if is_zero_approx(cooldown):
		cooldown = 0.0
	flash_remaining = maxf(0.0, flash_remaining - delta)
	if reload_remaining > 0.0:
		reload_remaining = maxf(0.0, reload_remaining - delta)
		if reload_remaining == 0.0:
			ammo = magazine_size
	if equipped:
		aim = get_aim_direction()
		if Input.is_action_just_pressed("reload"):
			start_reload()
		if Input.is_action_pressed("shoot"):
			try_shoot()
	update_counter()
	queue_redraw()

func start_reload() -> void:
	if equipped and ammo < magazine_size and reload_remaining <= 0.0:
		reload_remaining = reload_time

func try_shoot() -> bool:
	if not can_fire() or ammo <= 0 or reload_remaining > 0.0 or cooldown > 0.0:
		return false
	ammo -= 1
	shots_fired += 1
	cooldown = 1.0 / maxf(fire_rate, 0.1)
	flash_remaining = 0.06
	var bullet = BULLET.new()
	bullet.direction = aim
	bullet.speed = bullet_speed
	bullet.damage = damage
	bullet.remaining = bullet_lifetime
	bullet.tint = effect_color
	bullet.shooter_rid = player.get_rid()
	player.get_parent().add_child(bullet)
	bullet.global_position = player.global_position
	# Trace from the body to the muzzle too, so a nearby wall cannot be bypassed.
	bullet.travel(28.0)
	update_counter()
	return true

func reset_gun() -> void:
	reload_remaining = 0.0
	cooldown = 0.0
	flash_remaining = 0.0
	update_counter()

func update_counter() -> void:
	if not equipped:
		ammo_label.text = "SWORD  |  Q: pistol"
	elif reload_remaining > 0.0:
		ammo_label.text = "PISTOL  %d / %d  |  RELOADING %.1fs" % [ammo, magazine_size, reload_remaining]
	else:
		ammo_label.text = "PISTOL  %d / %d  |  T: reload" % [ammo, magazine_size]

func _draw() -> void:
	if not equipped:
		return
	var recoil := recoil_distance * flash_remaining / 0.06
	draw_set_transform(aim * (10.0 - recoil), aim.angle())
	draw_rect(Rect2(0, -4, 18, 8), Color("8fa8b9"))
	draw_rect(Rect2(2, 3, 6, 8), Color("405463"))
	if flash_remaining > 0.0 and can_fire():
		draw_colored_polygon(PackedVector2Array([Vector2(18, 0), Vector2(24, -6), Vector2(32, 0), Vector2(24, 6)]), effect_color)
