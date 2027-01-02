extends Node2D

@export var combo_damage: Vector3 = Vector3(15, 20, 30)
@export var air_damage: float = 18.0
@export_range(0.01, 0.5) var windup: float = 0.08
@export_range(0.01, 0.5) var swing_time: float = 0.12
@export_range(0.01, 0.8) var recovery: float = 0.16
@export_range(0.05, 1.0) var combo_window: float = 0.35
@export var knockback: Vector2 = Vector2(150, -90)
@export_range(0.0, 0.15) var hit_stop_duration: float = 0.045
@export var slash_color: Color = Color(0.8, 0.94, 1.0, 0.85)

@export_group("Charged Strike")
@export_range(0.2, 4.0, 0.05) var charge_time := 0.8
@export_range(1, 500) var charged_damage := 60.0
@export_range(1, 2.5, 0.05) var charged_reach := 1.5
@export_range(1, 4, 0.1) var charged_push := 1.8
@export var charged_color := Color("ffb739")

var charging := false
var charge_elapsed := 0.0
var charged := false
var queued_side := 0.0
var queued_charge := false
var attacking := false
var active := false
var combo_index := 0
var air_swing := false
var air_used := false
var queued := false
var elapsed := 0.0
var combo_remaining := 0.0
var hit_stop_remaining := 0.0
var direction := 1.0
var hit_targets: Dictionary = {}
@onready var player = get_parent()
@onready var hitbox: Area2D = $Hitbox
@onready var hit_shape: CollisionShape2D = $Hitbox/CollisionShape2D

@onready var normal_shape: RectangleShape2D = hit_shape.shape
var power_shape := RectangleShape2D.new()

func consume_hit_stop(delta: float) -> bool:
	if hit_stop_remaining <= 0.0:
		return false
	hit_stop_remaining = maxf(0.0, hit_stop_remaining - delta)
	return true

func incompatible() -> bool:
	return is_instance_valid(player.ladder) or player.is_slamming or player.is_dashing or player.is_super_dashing or player.is_super_charging or player.is_low_profile or player.is_vaulting or player.is_ledge_hanging or player.is_ledge_climbing

func mouse_side() -> float:
	var dx := get_global_mouse_position().x - global_position.x
	return signf(dx) if absf(dx) > 1 else player.facing_direction

func request_strike(power: bool, side: float) -> void:
	if not attacking:
		begin_swing(power, side)
	elif not charged and not air_swing and combo_index < 3 and player.is_on_floor():
		queued = true
		queued_side = side
		queued_charge = power

func handle_attack(delta: float) -> void:
	if Input.is_action_just_pressed("shoot") and (player.is_on_floor() or not air_used):
		charging = true
		charge_elapsed = 0.0
	if charging:
		if Input.is_action_just_released("shoot"):
			charging = false
			request_strike(charge_elapsed >= charge_time, mouse_side())
			charge_elapsed = 0.0
		elif Input.is_action_pressed("shoot"):
			charge_elapsed = minf(charge_time, charge_elapsed + delta)
			if is_equal_approx(charge_elapsed, charge_time):
				charge_elapsed = charge_time
		else:
			charging = false
			charge_elapsed = 0.0
		queue_redraw()
	elif Input.is_action_just_pressed("attack"):
		request_strike(false, player.facing_direction)

func _physics_process(delta: float) -> void:
	var gun = player.get_node("GunCombat")
	if gun.equipped or gun.wheel.visible:
		cancel()
		return
	if player.is_on_floor():
		air_used = false
	if incompatible():
		cancel()
		return
	if not attacking:
		combo_remaining = maxf(0.0, combo_remaining - delta)
	handle_attack(delta)
	if not attacking or hit_stop_remaining > 0.0:
		return
	var previous := elapsed
	elapsed += delta
	active = elapsed >= windup and previous < windup + swing_time
	hitbox.monitoring = active
	if active:
		scan_hits()
	if elapsed >= windup + swing_time + recovery:
		attacking = false
		active = false
		hitbox.monitoring = false
		combo_remaining = combo_window if not charged and not air_swing and combo_index < 3 else 0.0
		charged = false
		hit_shape.shape = normal_shape
		if queued and player.is_on_floor():
			begin_swing(queued_charge, queued_side)
		queued = false
	queue_redraw()

func begin_swing(power := false, side := 0.0) -> void:
	air_swing = not player.is_on_floor()
	if air_swing and air_used:
		return
	if air_swing:
		air_used = true
		combo_index = 0
	else:
		combo_index = combo_index + 1 if combo_remaining > 0.0 and combo_index < 3 else 1
	charged = power
	if charged:
		combo_index = 0
	direction = player.facing_direction if is_zero_approx(side) else side
	var reach := charged_reach if charged else 1.0
	power_shape.size = normal_shape.size * Vector2(reach, sqrt(reach))
	hit_shape.shape = power_shape if charged else normal_shape
	hitbox.position.x = direction * (12.0 + hit_shape.shape.size.x * 0.5)
	elapsed = 0.0
	queued = false
	active = false
	attacking = true
	hit_targets.clear()
	queue_redraw()

func scan_hits() -> void:
	if not active:
		return
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = hit_shape.shape
	query.transform = hit_shape.global_transform
	query.collision_mask = 2
	query.collide_with_areas = true
	query.exclude = [player.get_rid()]
	for result in get_world_2d().direct_space_state.intersect_shape(query, 64):
		var target = result.collider
		if not target.is_in_group("sword_vulnerable") or not target.has_method("take_damage") or hit_targets.has(target.get_instance_id()):
			continue
		# A wall blocks the sword even when the target overlaps the reach box.
		var sight := PhysicsRayQueryParameters2D.create(player.global_position, target.global_position, 1, [player.get_rid()])
		if not get_world_2d().direct_space_state.intersect_ray(sight).is_empty():
			continue
		hit_targets[target.get_instance_id()] = true
		var damage := charged_damage if charged else (air_damage if air_swing else combo_damage[combo_index - 1])
		target.take_damage(maxf(damage, 0.0))
		if target.has_method("receive_knockback"):
			target.receive_knockback(Vector2(direction * knockback.x, knockback.y) * (charged_push if charged else 1.0))
		if target.has_method("start_hit_stop"):
			target.start_hit_stop(hit_stop_duration)
		hit_stop_remaining = hit_stop_duration

func cancel() -> void:
	if charged:
		hit_shape.shape = normal_shape
	charging = false
	charged = false
	charge_elapsed = 0.0
	queued_charge = false
	attacking = false
	active = false
	queued = false
	combo_remaining = 0.0
	hitbox.monitoring = false
	queue_redraw()

func reset_combat() -> void:
	cancel()
	air_used = false
	hit_stop_remaining = 0.0
	combo_index = 0

func _draw() -> void:
	if charging:
		var ratio := charge_elapsed / charge_time
		var color := charged_color if ratio >= 1.0 else Color("66f6eb")
		draw_rect(Rect2(-27,-51,54,9),Color("101824"))
		draw_rect(Rect2(-25,-49,50*ratio,5),color)
		var tip := Vector2(29 * mouse_side(),-37)
		if not attacking:
			draw_line(Vector2(11 * mouse_side(),6),tip,color,4,true)
		if ratio >= 1.0:
			draw_circle(tip,11,Color(charged_color,0.25))
			for i in 4:
				draw_line(tip,tip+Vector2.from_angle(i*PI/2)*9,Color.WHITE,2,true)
	if not attacking:
		return
	var progress := clampf((elapsed - windup) / swing_time, 0.0, 1.0)
	var angle := lerpf(-1.1, 1.1, progress)
	if combo_index == 2:
		angle = -angle
	draw_set_transform(Vector2(8 * direction, 0), 0, Vector2(direction, 1))
	var reach := 58.0 + (charged_reach - 1.0) * 60.0 if charged else 58.0
	var tip := Vector2.from_angle(angle) * reach
	var base := Vector2.from_angle(angle) * 12.0
	if charged:
		draw_line(base, tip, charged_color, 10.0, true)
	draw_line(base, tip, Color("cbdce5"), 4.0, true)
	draw_line(base - Vector2.from_angle(angle + PI / 2) * 6, base + Vector2.from_angle(angle + PI / 2) * 6, Color("596d80"), 3.0, true)
	if active:
		if charged:
			draw_arc(Vector2.ZERO,reach,angle-1.3,angle,32,charged_color,12,true)
			draw_arc(Vector2.ZERO,reach-12,angle-1.0,angle,24,Color.WHITE,3,true)
		else:
			draw_arc(Vector2.ZERO, 56.0, angle - 0.65, angle, 16, slash_color, 6.0, true)
