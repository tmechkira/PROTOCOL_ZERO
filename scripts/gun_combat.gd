extends Node2D

const BULLET = preload("res://scripts/pistol_bullet.gd")
const RIFLE_TEXTURE = preload("res://art/hero/source/textures/packs/parts_pack_base/parts/hand_right/gun/fa_wp_main_gun_003.png")
const RIFLE_OFFSET := Vector2(0, 8)
const PISTOL_OFFSET := Vector2(0, 6)
const RIFLE_MUZZLE := 46.0
enum Weapon { SWORD, PISTOL, RIFLE }

@export_group("Accuracy")
@export_range(40, 250) var walk_speed := 136.0
@export_range(0, 15, 0.05, "degrees") var standing_spread := 0.45
@export_range(0, 15, 0.05, "degrees") var walking_spread := 1.2
@export_range(0, 15, 0.05, "degrees") var running_spread := 3.0
@export_range(0, 20, 0.05, "degrees") var airborne_spread := 5.5
@export_range(0, 10, 0.05, "degrees") var crouching_spread := 0.14
@export_range(0, 1, 0.05) var focus_multiplier := 0.5
@export_range(0, 1, 0.05) var crouch_recoil_multiplier := 0.55

@export_group("Pistol")
@export_range(0.0, 1000.0) var damage: float = 12.0
@export_range(1, 100) var magazine_size: int = 12
@export_range(0.05, 10.0) var reload_time: float = 1.1
## Shots per second while holding the fire button.
@export_range(0.1, 30.0) var fire_rate: float = 4.0
@export_range(100.0, 5000.0) var bullet_speed: float = 1000.0
@export_range(0.1, 5.0) var bullet_lifetime: float = 1.5
@export_range(0.0, 10.0) var recoil_distance: float = 3.0
@export var effect_color: Color = Color("ffe4a1")

@export_group("Rifle", "rifle_")
@export_range(0.0, 1000.0) var rifle_damage := 7.0
@export_range(1, 100) var rifle_magazine_size := 30
@export_range(0.05, 10.0) var rifle_reload_time := 1.8
@export_range(0.1, 30.0) var rifle_fire_rate := 10.0
@export_range(100.0, 5000.0) var rifle_bullet_speed := 1400.0
@export_range(0.1, 5.0) var rifle_bullet_lifetime := 1.5
@export_range(0.0, 16.0) var rifle_recoil_distance := 6.0
@export var rifle_effect_color := Color("ffb454")
@export_range(0.0, 10.0, 0.1, "degrees") var rifle_spread_per_shot := 0.65
@export_range(0.0, 30.0, 0.1, "degrees") var rifle_max_spread := 6.0
## Degrees recovered per second after releasing fire.
@export_range(0.1, 90.0) var rifle_spread_recovery := 15.0

class GunState:
	var ammo: int
	var cooldown := 0.0
	var reload_remaining := 0.0

	func _init(capacity: int) -> void:
		ammo = capacity

	func tick(delta: float) -> void:
		cooldown = maxf(0.0, cooldown - delta)
		if is_zero_approx(cooldown):
			cooldown = 0.0

var weapon := Weapon.SWORD
var equipped: bool:
	get: return weapon == Weapon.PISTOL or weapon == Weapon.RIFLE
var is_rifle: bool:
	get: return weapon == Weapon.RIFLE
var capacity: int:
	get: return rifle_magazine_size if is_rifle else magazine_size
@onready var pistol := GunState.new(magazine_size)
@onready var rifle := GunState.new(rifle_magazine_size)
var state: GunState:
	get: return rifle if is_rifle else pistol
var spread := 0.0
var flash_remaining := 0.0
var aim := Vector2.RIGHT
var shots_fired := 0
var wait_for_release := false
@onready var player = get_parent()
@onready var wheel = get_parent().get_node("HumanHUD/Root/WeaponWheel")
@onready var ammo_label: Label = get_parent().get_node("HumanHUD/Root/Panel/Content/Ammo")

func _ready() -> void:
	wheel.weapon_selected.connect(equip_weapon)
	update_counter()

func update_weapon_selection() -> void:
	if Input.is_action_pressed("weapon_wheel"):
		if not wheel.visible:
			wheel.open(weapon, Weapon.keys())
			flash_remaining = 0.0
			player.cancel_super_charge()
	elif wheel.visible:
		wheel.hide()
	elif Input.is_action_just_pressed("switch_weapon"):
		equip_weapon((weapon + 1) % Weapon.size())

func equip_weapon(next: Weapon) -> void:
	if next == weapon:
		return
	if not equipped and Input.is_action_pressed("shoot"):
		wait_for_release = true
	state.reload_remaining = 0.0
	weapon = next
	spread = 0.0
	player.get_node("SwordCombat").cancel()
	flash_remaining = 0.0
	update_counter()
	queue_redraw()

func can_fire() -> bool:
	return equipped and not player.ladder and not player.is_dead and not wheel.visible and not player.is_super_dashing and not player.is_slamming and not player.is_ledge_hanging and not player.is_ledge_climbing and not player.is_vaulting

func is_focusing() -> bool:
	return Input.is_action_pressed("precision_aim") and can_fire() and not player.is_dashing and not player.is_sliding

func shot_spread() -> float:
	var base := standing_spread
	if not player.is_on_floor():
		base = airborne_spread
	elif player.is_sliding or player.is_dashing:
		base = running_spread
	elif player.is_low_profile:
		base = crouching_spread
	elif absf(player.velocity.x) > walk_speed + 0.1:
		base = running_spread
	elif absf(player.velocity.x) > 5:
		base = walking_spread
	var bloom := spread if is_rifle else 0.0
	if player.is_low_profile and not player.is_sliding:
		bloom *= crouch_recoil_multiplier
	return (base + bloom) * (focus_multiplier if is_focusing() else 1.0)

func pivot() -> Vector2:
	var offset := RIFLE_OFFSET if is_rifle else PISTOL_OFFSET
	return offset * 0.5 if player.is_low_profile else offset

func direction_to_point(point: Vector2) -> Vector2:
	return aim_direction(to_local(point) - pivot())

func aim_direction(offset: Vector2) -> Vector2:
	if offset.is_zero_approx():
		return Vector2(player.facing_direction, 0.0)
	return offset.normalized()

func _physics_process(delta: float) -> void:
	position.y = player.body_shape.position.y if player.is_low_profile else 0.0
	pistol.tick(delta)
	rifle.tick(delta)
	flash_remaining = maxf(0.0, flash_remaining - delta)
	if state.reload_remaining > 0.0:
		state.reload_remaining -= delta
		if state.reload_remaining <= 0.0 or is_zero_approx(state.reload_remaining):
			state.reload_remaining = 0.0
			state.ammo = capacity
	if not Input.is_action_pressed("shoot") or not can_fire() or state.reload_remaining > 0.0 or state.ammo == 0:
		spread = move_toward(spread, 0.0, rifle_spread_recovery * delta)
	if not Input.is_action_pressed("shoot"):
		wait_for_release = false
	if equipped and not wheel.visible:
		aim = direction_to_point(get_global_mouse_position())
		if Input.is_action_just_pressed("reload"):
			start_reload()
		if not wait_for_release and Input.is_action_pressed("shoot"):
			try_shoot()
	update_counter()
	queue_redraw()

func start_reload() -> void:
	if equipped and state.ammo < capacity and state.reload_remaining <= 0.0:
		state.reload_remaining = rifle_reload_time if is_rifle else reload_time

func try_shoot() -> bool:
	if not can_fire() or state.ammo <= 0 or state.reload_remaining > 0.0 or state.cooldown > 0.0:
		return false
	state.ammo -= 1
	shots_fired += 1
	state.cooldown = 1.0 / (rifle_fire_rate if is_rifle else fire_rate)
	flash_remaining = 0.06
	var bullet = BULLET.new()
	var cone := shot_spread()
	var flight := aim.rotated(deg_to_rad(randf_range(-cone, cone)))
	if is_rifle:
		spread = minf(rifle_max_spread, spread + rifle_spread_per_shot)
	bullet.speed = rifle_bullet_speed if is_rifle else bullet_speed
	bullet.damage = rifle_damage if is_rifle else damage
	bullet.remaining = rifle_bullet_lifetime if is_rifle else bullet_lifetime
	bullet.tint = rifle_effect_color if is_rifle else effect_color
	bullet.shooter_rid = player.get_rid()
	player.get_parent().add_child(bullet)
	bullet.global_position = global_position
	# Trace from the body to the muzzle too, so a nearby wall cannot be bypassed.
	var to_muzzle := pivot() + aim * (RIFLE_MUZZLE if is_rifle else 32.0)
	bullet.direction = to_muzzle.normalized()
	bullet.travel(to_muzzle.length())
	bullet.direction = flight
	update_counter()
	return true

func reset_loadout() -> void:
	wheel.hide()
	weapon = Weapon.SWORD
	pistol.ammo = magazine_size
	rifle.ammo = rifle_magazine_size
	aim = Vector2.RIGHT
	update_counter()
	queue_redraw()

func reset_gun() -> void:
	for gun in [pistol, rifle]:
		gun.reload_remaining = 0.0
		gun.cooldown = 0.0
	spread = 0.0
	flash_remaining = 0.0
	update_counter()

func update_counter() -> void:
	if not equipped:
		ammo_label.text = "SWORD  |  LMB: hit / hold to charge"
		return
	var title := "RIFLE" if is_rifle else "PISTOL"
	var hint := "R: reload" if not is_focusing() else "FOCUS"
	if state.reload_remaining > 0.0:
		hint = "RELOADING %.1fs" % state.reload_remaining
	ammo_label.text = "%s  %d / %d  |  %s" % [title, state.ammo, capacity, hint]

func _draw() -> void:
	if not can_fire():
		return
	# Keep the wall-jump silhouette clear until the player actively uses the gun.
	if player.wall_facing_side() != 0:
		if not is_focusing() and not Input.is_action_pressed("shoot") and flash_remaining <= 0:
			return
	var recoil := (rifle_recoil_distance if is_rifle else recoil_distance) * flash_remaining / 0.06
	if player.is_low_profile and not player.is_sliding:
		recoil *= crouch_recoil_multiplier
	var offset := pivot()
	var mirror := Vector2(1, -1 if aim.x < -0.001 else 1)
	var muzzle := RIFLE_MUZZLE if is_rifle else 32.0
	var grip := 14.0 - recoil
	draw_set_transform(offset, aim.angle(), mirror)
	var ink := Color("100e19")
	# The elbow bends as recoil pulls the grip toward the shoulder.
	var elbow := Vector2(grip * 0.4, 6 + recoil * 0.4)
	var arm := PackedVector2Array([Vector2(-3,1), elbow, Vector2(grip,4)])
	draw_polyline(arm, ink, 10, true)
	draw_polyline(arm, Color("586080"), 6, true)
	if is_rifle:
		draw_texture_rect_region(RIFLE_TEXTURE, Rect2(-recoil,-6,46,18), Rect2(9,7,93,35))
		draw_circle(Vector2(26-recoil,6), 4.5, ink)
		draw_circle(Vector2(26-recoil,6), 3, Color("dfae8c"))
	else:
		draw_rect(Rect2(grip-2,-5,21,10), ink)
		draw_rect(Rect2(grip,-4,18,7), Color("8fa8b9"))
		draw_rect(Rect2(grip+1,3,6,8), Color("405463"))
		draw_rect(Rect2(grip+3,-4,10,2), Color("c6dce6"))
		draw_rect(Rect2(grip+12,-6,3,2), Color("76fbe7"))
	draw_circle(Vector2(grip,5),5,ink)
	draw_circle(Vector2(grip,5),3.5,Color("dfae8c"))
	if flash_remaining > 0.0:
		draw_set_transform(offset + aim * (muzzle-recoil), aim.angle())
		draw_colored_polygon(PackedVector2Array([Vector2.ZERO, Vector2(6,-6), Vector2(14,0), Vector2(6,6)]), rifle_effect_color if is_rifle else effect_color)
	var cursor := to_local(get_global_mouse_position())
	draw_set_transform(cursor)
	var radius := clampf(6.0 + tan(deg_to_rad(shot_spread())) * cursor.distance_to(offset), 6, 64)
	var tint := Color("65ffe5") if is_focusing() else Color("ffffffcb")
	for side in [Vector2.LEFT, Vector2.UP, Vector2.RIGHT, Vector2.DOWN]:
		draw_line(side * radius, side * (radius+6), ink, 4)
		draw_line(side * radius, side * (radius+6), tint, 2)
