extends CharacterBody2D

const DUST_SCENE = preload("res://scenes/dust.tscn")

@export_group("Horizontal Movement")
@export var run_speed: float = 280.0
## Speed gained per second while accelerating on the ground.
@export_range(1.0, 10000.0) var ground_acceleration: float = 2200.0
## Ground braking when releasing, reversing, or shedding extra dash speed.
@export_range(1.0, 10000.0) var ground_deceleration: float = 2600.0
## Speed gained per second while steering in the air.
@export_range(1.0, 10000.0) var air_acceleration: float = 1400.0
## Air braking when releasing, reversing, or shedding extra dash speed.
@export_range(1.0, 10000.0) var air_deceleration: float = 900.0

@export_group("Jump")
@export_range(1.0, 5000.0) var gravity: float = 1200.0
@export_range(1.0, 400.0) var jump_height: float = 120.0
@export_range(1.0, 400.0) var double_jump_height: float = 100.0
@export_range(0.0, 0.5) var coyote_time: float = 0.1
@export_range(0.0, 0.5) var jump_buffer_time: float = 0.1
@export_range(0.05, 1.0) var jump_cut_multiplier: float = 0.45
@export_range(1.01, 5.0) var fall_gravity_multiplier: float = 1.8
## Gravity scale near a held jump's apex. 1.0 disables the assistance.
@export_range(0.1, 1.0) var apex_gravity_multiplier: float = 0.65
## Vertical speed range around the apex where lighter gravity applies.
@export_range(0.0, 300.0) var apex_velocity_threshold: float = 80.0
@export_range(1.0, 2000.0) var max_fall_speed: float = 700.0
@export_range(0, 5) var max_air_jumps: int = 1

@export_group("Wall Movement")
@export_range(1.0, 700.0) var wall_slide_speed: float = 80.0
@export_range(1.0, 1000.0) var wall_jump_force_x: float = 360.0
@export_range(1.0, 1500.0) var wall_jump_force_y: float = 560.0
@export_range(0.0, 0.5) var wall_jump_input_lock: float = 0.15

@export_group("Dash")
@export_range(1.0, 2000.0) var dash_speed: float = 700.0
@export_range(0.01, 1.0) var dash_duration: float = 0.16
@export_range(0.0, 3.0) var dash_cooldown: float = 0.45
## Fraction of horizontal speed retained after a dash. Walls cancel it.
@export_range(0.0, 1.0) var dash_momentum_retention: float = 0.45
## Seconds to remember a press while awaiting cooldown, landing, or control.
@export_range(0.0, 0.5) var dash_buffer_time: float = 0.1

@export_group("Super Dash")
@export_range(1.0, 5000.0, 1.0, "or_greater") var super_dash_distance: float = 420.0
@export_range(0.05, 5.0) var super_dash_charge_time: float = 0.8
@export_range(1.0, 5000.0, 1.0, "or_greater") var super_dash_speed: float = 1200.0
@export_range(0.0, 1000.0, 1.0, "or_greater") var super_dash_damage: float = 40.0
@export_range(0.0, 10.0) var super_dash_cooldown: float = 1.2

@export_group("Dust")
@export var dust_enabled: bool = true
@export_range(1, 64) var dust_amount: int = 18
@export var dust_lifetime: float = 0.45

var jumps_used: int = 0
var coyote_remaining: float = 0.0
var jump_buffer_remaining: float = 0.0
var jump_cut_applied: bool = false
var apex_assist_active: bool = false
var is_wall_sliding: bool = false
var wall_jump_lock_remaining: float = 0.0
var last_wall_jump_side: int = 0
var last_wall_jump_id: int = 0
var facing_direction: float = 1.0
var dash_direction: float = 1.0
var is_dashing: bool = false
var air_dash_used: bool = false
var dash_remaining: float = 0.0
var dash_cooldown_remaining: float = 0.0
var dash_buffer_remaining: float = 0.0
var is_super_charging: bool = false
var is_super_dashing: bool = false
var super_charge_elapsed: float = 0.0
var super_distance_remaining: float = 0.0
var super_cooldown_remaining: float = 0.0
var super_dash_direction: float = 1.0

@onready var wall_left: RayCast2D = $WallLeft
@onready var wall_right: RayCast2D = $WallRight
@onready var charge_bar: ProgressBar = $ChargeBar
@onready var super_hitbox = $SuperDashHitbox


func _physics_process(delta: float) -> void:
	wall_jump_lock_remaining = maxf(wall_jump_lock_remaining - delta, 0.0)
	dash_cooldown_remaining = maxf(dash_cooldown_remaining - delta, 0.0)
	super_cooldown_remaining = maxf(super_cooldown_remaining - delta, 0.0)
	dash_buffer_remaining = maxf(dash_buffer_remaining - delta, 0.0)
	var dash_pressed := Input.is_action_just_pressed("dash")
	if dash_pressed and not is_super_dashing:
		dash_buffer_remaining = dash_buffer_time
	var direction := Input.get_axis("move_left", "move_right")
	if not is_dashing and not is_super_dashing and wall_jump_lock_remaining <= 0.0 and not is_zero_approx(direction):
		facing_direction = signf(direction)
	var grounded := is_on_floor() and velocity.y >= 0.0
	if grounded:
		air_dash_used = false
	jump_buffer_remaining = maxf(jump_buffer_remaining - delta, 0.0)
	var pressed := Input.is_action_just_pressed("jump")
	if pressed:
		jump_buffer_remaining = jump_buffer_time
	update_super_charge(delta)
	if is_super_dashing:
		dash_buffer_remaining = 0.0
		process_super_dash(delta, grounded)
		return
	if dash_pressed or dash_buffer_remaining > 0.0:
		try_dash(grounded)
	if is_dashing:
		process_dash(delta, grounded)
		return
	if wall_jump_lock_remaining <= 0.0:
		apply_horizontal_movement(direction, grounded, delta)

	if grounded:
		apex_assist_active = false
		last_wall_jump_side = 0
		last_wall_jump_id = 0
		jumps_used = 0
		coyote_remaining = coyote_time
		velocity.y = 0.0
	else:
		coyote_remaining = maxf(coyote_remaining - delta, 0.0)
		if coyote_remaining <= 0.0:
			jumps_used = maxi(jumps_used, 1)
		var pull := gravity
		if velocity.y >= 0.0:
			pull *= fall_gravity_multiplier
		if apex_assist_active and absf(velocity.y) < apex_velocity_threshold:
			pull *= apex_gravity_multiplier
		velocity.y = minf(velocity.y + pull * delta, max_fall_speed)

	apply_wall_slide(grounded)
	if pressed or jump_buffer_remaining > 0.0:
		if is_wall_sliding:
			try_wall_jump()
		else:
			try_jump(grounded)
	cut_jump_if_released()
	apply_wall_slide(grounded)

	move_and_slide()
	if is_on_floor() or not is_on_wall():
		is_wall_sliding = false

	if is_on_floor():
		apex_assist_active = false
		air_dash_used = false
		last_wall_jump_side = 0
		last_wall_jump_id = 0
		jumps_used = 0
		coyote_remaining = coyote_time
		if not grounded:
			spawn_dust()
		if jump_buffer_remaining > 0.0:
			try_jump(true)
			cut_jump_if_released()
		if dash_buffer_remaining > 0.0 and velocity.y >= 0.0:
			try_dash(true)


func apply_horizontal_movement(direction: float, grounded: bool, delta: float) -> void:
	var target_speed := direction * run_speed
	var acceleration := ground_acceleration if grounded else air_acceleration
	var deceleration := ground_deceleration if grounded else air_deceleration
	var braking := is_zero_approx(direction) or velocity.x * direction < 0.0
	braking = braking or absf(velocity.x) > absf(target_speed)
	velocity.x = move_toward(velocity.x, target_speed, (deceleration if braking else acceleration) * delta)


func try_dash(grounded: bool) -> void:
	if is_dashing or is_super_dashing or dash_cooldown_remaining > 0.0 or wall_jump_lock_remaining > 0.0:
		return
	if not grounded and air_dash_used:
		return
	cancel_super_charge()
	dash_buffer_remaining = 0.0
	apex_assist_active = false
	is_dashing = true
	is_wall_sliding = false
	dash_direction = facing_direction
	dash_remaining = dash_duration
	if not grounded:
		air_dash_used = true
		coyote_remaining = 0.0


func process_dash(delta: float, grounded: bool) -> void:
	# No gravity during the dash; snapping maintains existing floor contact.
	velocity = Vector2(dash_direction * dash_speed, 0.0)
	move_and_slide()
	if grounded:
		apply_floor_snap()
	if is_on_floor():
		air_dash_used = false
		jumps_used = 0
		last_wall_jump_side = 0
		last_wall_jump_id = 0
		coyote_remaining = coyote_time
		if not grounded:
			spawn_dust()
	else:
		air_dash_used = true
		coyote_remaining = 0.0
	dash_remaining = maxf(dash_remaining - delta, 0.0)
	if dash_remaining <= 0.0 or is_on_wall():
		is_dashing = false
		dash_remaining = 0.0
		dash_cooldown_remaining = dash_cooldown
		velocity.x = 0.0 if is_on_wall() else dash_direction * dash_speed * dash_momentum_retention


func update_super_charge(delta: float) -> void:
	if is_super_dashing:
		return
	if Input.is_action_just_pressed("super_dash"):
		if not is_dashing and wall_jump_lock_remaining <= 0.0 and super_cooldown_remaining <= 0.0:
			is_super_charging = true
			super_charge_elapsed = 0.0
	if not is_super_charging:
		return
	if Input.is_action_pressed("super_dash"):
		super_charge_elapsed = minf(super_charge_elapsed + delta, super_dash_charge_time)
		charge_bar.show()
		charge_bar.value = super_charge_elapsed / super_dash_charge_time
		charge_bar.modulate = Color.GREEN if super_charge_elapsed >= super_dash_charge_time else Color.CYAN
	else:
		var ready_to_dash := super_charge_elapsed >= super_dash_charge_time
		cancel_super_charge()
		if ready_to_dash and not is_dashing and wall_jump_lock_remaining <= 0.0:
			is_super_dashing = true
			apex_assist_active = false
			is_wall_sliding = false
			super_dash_direction = facing_direction
			super_distance_remaining = super_dash_distance
			coyote_remaining = 0.0
			jump_buffer_remaining = 0.0
			super_hitbox.begin_dash(super_dash_damage)


func cancel_super_charge() -> void:
	is_super_charging = false
	super_charge_elapsed = 0.0
	charge_bar.hide()
	charge_bar.value = 0.0


func process_super_dash(delta: float, grounded: bool) -> void:
	var start := global_position
	var step_distance := minf(super_dash_speed * delta, super_distance_remaining)
	velocity = Vector2(super_dash_direction * step_distance / delta, gravity * delta if grounded else 0.0)
	move_and_slide()
	super_hitbox.scan_travel(start, global_position)
	var travelled := absf(global_position.x - start.x)
	super_distance_remaining = maxf(super_distance_remaining - travelled, 0.0)
	if is_on_floor():
		air_dash_used = false
		jumps_used = 0
		last_wall_jump_side = 0
		last_wall_jump_id = 0
		coyote_remaining = coyote_time
		if not grounded:
			spawn_dust()
	if super_distance_remaining <= 0.01 or is_on_wall() or travelled < 0.001:
		is_super_dashing = false
		super_distance_remaining = 0.0
		super_cooldown_remaining = super_dash_cooldown
		super_hitbox.end_dash()
		velocity.x = 0.0


func apply_wall_slide(grounded: bool) -> void:
	is_wall_sliding = false
	var direction := Input.get_axis("move_left", "move_right")
	if grounded or velocity.y <= 0.0 or is_zero_approx(direction) or wall_jump_lock_remaining > 0.0:
		return
	var ray := wall_left if direction < 0.0 else wall_right
	ray.force_raycast_update()
	if not ray.is_colliding():
		return
	if ray.get_collision_normal().x * signf(direction) > -0.9:
		return
	velocity.y = minf(velocity.y, wall_slide_speed)
	is_wall_sliding = true


func try_wall_jump() -> void:
	var side := -1 if Input.get_axis("move_left", "move_right") < 0.0 else 1
	var ray := wall_left if side < 0 else wall_right
	var wall := ray.get_collider()
	jump_buffer_remaining = 0.0
	if wall == null:
		return
	var wall_id := wall.get_instance_id()
	if side == last_wall_jump_side or wall_id == last_wall_jump_id:
		return
	last_wall_jump_side = side
	last_wall_jump_id = wall_id
	cancel_super_charge()
	facing_direction = -side
	air_dash_used = false
	velocity = Vector2(-side * wall_jump_force_x, -wall_jump_force_y)
	wall_jump_lock_remaining = wall_jump_input_lock
	apex_assist_active = false
	coyote_remaining = 0.0
	jumps_used = 1
	# Wall jumps use their full impulse, even after releasing jump.
	jump_cut_applied = true
	is_wall_sliding = false
	spawn_dust()


func try_jump(grounded: bool) -> void:
	var ground_jump := grounded or coyote_remaining > 0.0
	if not ground_jump and jumps_used >= max_air_jumps + 1:
		return
	var height := jump_height if ground_jump else double_jump_height
	velocity.y = -sqrt(2.0 * gravity * height)
	jumps_used = 1 if ground_jump else maxi(jumps_used, 1) + 1
	coyote_remaining = 0.0
	jump_buffer_remaining = 0.0
	jump_cut_applied = false
	apex_assist_active = true
	spawn_dust()


func cut_jump_if_released() -> void:
	if velocity.y < 0.0 and not jump_cut_applied:
		if not Input.is_action_pressed("jump"):
			velocity.y *= jump_cut_multiplier
			jump_cut_applied = true
			apex_assist_active = false


func reset_jump_state() -> void:
	apex_assist_active = false
	dash_buffer_remaining = 0.0
	cancel_super_charge()
	is_super_dashing = false
	super_distance_remaining = 0.0
	super_cooldown_remaining = 0.0
	super_hitbox.end_dash()
	is_dashing = false
	air_dash_used = false
	dash_remaining = 0.0
	dash_cooldown_remaining = 0.0
	wall_jump_lock_remaining = 0.0
	last_wall_jump_side = 0
	last_wall_jump_id = 0
	is_wall_sliding = false
	jumps_used = 0
	coyote_remaining = 0.0
	jump_buffer_remaining = 0.0
	jump_cut_applied = false


func spawn_dust() -> void:
	if not dust_enabled:
		return
	var dust := DUST_SCENE.instantiate() as GPUParticles2D
	dust.amount = dust_amount
	dust.lifetime = maxf(dust_lifetime, 0.05)
	get_parent().add_child(dust)
	dust.global_position = global_position + Vector2(0, 26)
	dust.finished.connect(dust.queue_free)
	dust.restart()
