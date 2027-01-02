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
@export_range(1, 12) var cell_capacity := 3
@onready var cells: int = cell_capacity

@export_range(0.2, 4.0, 0.05) var charge_time := 0.8
@export_range(1, 500) var charged_damage := 60.0
@export_range(1, 2.5, 0.05) var charged_reach := 1.5
@export_range(1, 4, 0.1) var charged_push := 1.8
@export var charged_color := Color("ffb739")

var charging := false
var charge_elapsed := 0.0
var charged := false
var queued_axis := Vector2.ZERO
var release_offset := Vector2.INF
var strike_axis := Vector2.RIGHT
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

func collect_cells(amount: int) -> int:
	var added := clampi(amount, 0, cell_capacity - cells)
	cells += added
	return added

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

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.is_action_released("shoot"):
		# Sample the release in player space, including the camera transform.
		release_offset = get_global_transform_with_canvas().affine_inverse() * event.position

func attack_axis(offset: Vector2) -> Vector2:
	if absf(offset.y) > absf(offset.x):
		if offset.y < 0:
			return Vector2.UP
		if not player.is_on_floor():
			return Vector2.DOWN
	var side: float = signf(offset.x) if absf(offset.x) > 1 else player.facing_direction
	return Vector2(side, 0)

func request_strike(power: bool, axis: Vector2) -> void:
	if not attacking:
		begin_swing(power, axis)
	elif not charged and not air_swing and combo_index < 3 and player.is_on_floor():
		queued = true
		queued_axis = axis
		queued_charge = power

func handle_attack(delta: float) -> void:
	if Input.is_action_just_pressed("shoot") and (player.is_on_floor() or not air_used):
		charging = true
		charge_elapsed = 0.0
	if charging:
		if Input.is_action_just_released("shoot"):
			charging = false
			var offset := release_offset if release_offset.is_finite() else get_local_mouse_position()
			request_strike(charge_elapsed >= charge_time, attack_axis(offset))
			release_offset = Vector2.INF
			charge_elapsed = 0.0
		elif Input.is_action_pressed("shoot"):
			if cells == 0:
				return
			charge_elapsed = minf(charge_time, charge_elapsed + delta)
			if is_equal_approx(charge_elapsed, charge_time):
				charge_elapsed = charge_time
		else:
			charging = false
			charge_elapsed = 0.0
		queue_redraw()
	elif Input.is_action_just_pressed("attack"):
		request_strike(false, Vector2(player.facing_direction, 0))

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
			begin_swing(queued_charge, queued_axis)
		queued = false
	queue_redraw()

func begin_swing(power := false, axis := Vector2.ZERO) -> void:
	air_swing = not player.is_on_floor()
	if air_swing and air_used:
		return
	if air_swing:
		air_used = true
		combo_index = 0
	else:
		combo_index = combo_index + 1 if combo_remaining > 0.0 and combo_index < 3 else 1
	charged = power and cells > 0
	if charged:
		cells -= 1
		combo_index = 0
	strike_axis = axis
	if axis == Vector2.ZERO or (axis == Vector2.DOWN and not air_swing):
		strike_axis = Vector2(player.facing_direction, 0)
	direction = player.facing_direction if strike_axis.x == 0 else strike_axis.x
	var reach := charged_reach if charged else 1.0
	power_shape.size = normal_shape.size * Vector2(reach, sqrt(reach))
	hit_shape.shape = power_shape if charged else normal_shape
	hitbox.rotation = strike_axis.angle()
	hitbox.position = strike_axis * (12.0 + hit_shape.shape.size.x * 0.5)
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
			var impulse := strike_axis * knockback.x
			if strike_axis.y == 0:
				impulse.y = knockback.y
			target.receive_knockback(impulse * (charged_push if charged else 1.0))
		if target.has_method("start_hit_stop"):
			target.start_hit_stop(hit_stop_duration)
		hit_stop_remaining = hit_stop_duration

func cancel() -> void:
	release_offset = Vector2.INF
	queued_axis = Vector2.ZERO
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
	if charging and cells > 0:
		var ratio := charge_elapsed / charge_time
		var color := charged_color if ratio >= 1.0 else Color("66f6eb")
		var axis := attack_axis(get_local_mouse_position())
		var tip := axis * 38 if axis.y != 0 else Vector2(29 * axis.x,-37)
		if not attacking:
			draw_line(axis * 11,tip,color,4,true)
		if ratio >= 1.0:
			draw_circle(tip,11,Color(charged_color,0.25))
			for i in 4:
				draw_line(tip,tip+Vector2.from_angle(i*PI/2)*9,Color.WHITE,2,true)
	if not attacking:
		return
	var progress := clampf((elapsed - windup) / swing_time, 0.0, 1.0)
	var vertical := strike_axis.y != 0
	var sweep := -1.0 if combo_index == 2 else 1.0
	var reach: float = hit_shape.shape.size.x + 4.0
	var half_width: float = hit_shape.shape.size.y * 0.5
	var arc := atan2(half_width, reach * 0.8)
	var angle := lerpf(-arc, arc, progress) * sweep
	if not active:
		angle = (-1.1 if elapsed < windup else 1.1) * sweep
	# The hit rectangle, blade and crescent share a local forward axis.
	var mirror := direction if not vertical else -strike_axis.y * direction
	draw_set_transform(strike_axis * 8, strike_axis.angle(), Vector2(1, mirror))
	var tip := Vector2.from_angle(angle) * reach
	var base := Vector2.from_angle(angle) * 12
	var tint := charged_color if charged else slash_color
	if active:
		var span := arc * sweep
		var trail := PackedVector2Array()
		for i in 17:
			var t := i / 16.0
			var a := lerpf(-span, angle, t)
			trail.append(Vector2.from_angle(a) * (reach - 12 * (1 - t)))
		draw_polyline(trail, tint, 9 if charged else 5, true)
		draw_arc(Vector2.ZERO, reach - 8, -arc, arc, 24, Color(tint,0.72), 4, true)
		draw_arc(Vector2.ZERO, reach - 14, -arc * 0.8, arc * 0.8, 24, Color(tint,0.45), 2, true)
		if vertical:
			# Vertical cuts leave parallel streaks pointing up or down.
			for side in [-1,1]:
				var y: float = half_width * 0.64 * side
				draw_line(Vector2(18,y), Vector2(reach-6,y), tint, 2, true)
	if charged:
		draw_line(base, tip, charged_color, 10.0, true)
	draw_line(base, tip, Color("cbdce5"), 4.0, true)
	var guard := Vector2.from_angle(angle).orthogonal() * 6
	draw_line(base - guard, base + guard, Color("596d80"), 3.0, true)
