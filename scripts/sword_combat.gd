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

func consume_hit_stop(delta: float) -> bool:
	if hit_stop_remaining <= 0.0:
		return false
	hit_stop_remaining = maxf(0.0, hit_stop_remaining - delta)
	return true

func incompatible() -> bool:
	return is_instance_valid(player.ladder) or player.is_slamming or player.is_dashing or player.is_super_dashing or player.is_super_charging or player.is_low_profile or player.is_vaulting or player.is_ledge_hanging or player.is_ledge_climbing

func _physics_process(delta: float) -> void:
	var gun = player.get_node("GunCombat")
	if gun.equipped or gun.wheel.visible:
		cancel()
		return
	if hit_stop_remaining > 0.0:
		if Input.is_action_just_pressed("attack") and attacking and not air_swing and combo_index < 3 and player.is_on_floor():
			queued = true
		return
	if player.is_on_floor():
		air_used = false
	if incompatible():
		cancel()
		return
	if not attacking:
		combo_remaining = maxf(0.0, combo_remaining - delta)
	var pressed := Input.is_action_just_pressed("attack")
	if pressed and not player.is_on_floor() and Input.is_action_pressed("combat_down"):
		cancel()
		return
	if pressed:
		if attacking:
			queued = not air_swing and combo_index < 3 and player.is_on_floor()
		else:
			begin_swing()
	if not attacking:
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
		combo_remaining = combo_window if not air_swing and combo_index < 3 else 0.0
		if queued and player.is_on_floor():
			queued = false
			begin_swing()
	queue_redraw()

func begin_swing() -> void:
	air_swing = not player.is_on_floor()
	if air_swing and air_used:
		return
	if air_swing:
		air_used = true
		combo_index = 0
	else:
		combo_index = combo_index + 1 if combo_remaining > 0.0 and combo_index < 3 else 1
	direction = player.facing_direction
	hitbox.position.x = direction * 42.0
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
		var damage := air_damage if air_swing else combo_damage[combo_index - 1]
		target.take_damage(maxf(damage, 0.0))
		if target.has_method("receive_knockback"):
			target.receive_knockback(Vector2(direction * knockback.x, knockback.y))
		if target.has_method("start_hit_stop"):
			target.start_hit_stop(hit_stop_duration)
		hit_stop_remaining = hit_stop_duration

func cancel() -> void:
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
	if not attacking:
		return
	var progress := clampf((elapsed - windup) / swing_time, 0.0, 1.0)
	var angle := lerpf(-1.1, 1.1, progress)
	if combo_index == 2:
		angle = -angle
	draw_set_transform(Vector2(8 * direction, 0), 0, Vector2(direction, 1))
	var tip := Vector2.from_angle(angle) * 58.0
	var base := Vector2.from_angle(angle) * 12.0
	draw_line(base, tip, Color("cbdce5"), 4.0, true)
	draw_line(base - Vector2.from_angle(angle + PI / 2) * 6, base + Vector2.from_angle(angle + PI / 2) * 6, Color("596d80"), 3.0, true)
	if active:
		draw_arc(Vector2.ZERO, 56.0, angle - 0.65, angle, 16, slash_color, 6.0, true)
