extends CharacterBody2D

const StreetLadder = preload("res://scripts/street_ladder.gd")
const DUST_SCENE = preload("res://scenes/dust.tscn")
const DASH_BURST_SCENE = preload("res://scenes/dash_burst.tscn")
const SLAM_WAVE = preload("res://scripts/slam_wave.gd")
const CHARGE_INTERRUPTS := [
	&"move_left", &"move_right", &"jump", &"dash", &"slide", &"crouch", &"climb",
	&"super_down", &"combat_down", &"attack", &"shoot", &"precision_aim", &"reload",
	&"switch_weapon", &"weapon_wheel", &"upgrade_weapon", &"use_capsule"
]

signal slam_impacted(height: float, damage: float, radius: float)
signal respawned
signal controlled_mech_changed(mech: Node)

var controlled_mech: Node:
	set(value):
		if controlled_mech == value:
			return
		controlled_mech = value
		controlled_mech_changed.emit(value)

@export_group("Medical capsules")
@export_range(1, 6) var capsule_capacity := 3
@export_range(1, 1000) var capsule_healing := 30
var capsules := 0

@export_group("Respawn")
@export_range(0.1, 10.0, 0.05) var respawn_delay := 1.5
@export_range(0.0, 10.0, 0.05) var invulnerability_time := 2.0
var checkpoint_position: Vector2
var is_dead := false
var death_remaining := 0.0
var protection_remaining := 0.0

@export_group("Horizontal Movement")
@export_range(1.0, 1000.0) var walk_speed := 136.0
@export_range(1.0, 1000.0) var run_speed := 280.0
@export_range(0.0, 2.0, 0.01) var run_delay := 0.25
## Speed gained per second while accelerating on the ground.
@export_range(1.0, 10000.0) var acceleration := 2200.0
## Ground braking when releasing, reversing, or shedding extra dash speed.
@export_range(1.0, 10000.0) var deceleration := 5600.0
var move_held := 0.0
var released_run_side := 0.0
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
@export_range(0.0, 3.0, 0.05) var wall_slide_duration := 1.0
@export_range(1.0, 1000.0) var wall_jump_force_x: float = 360.0
@export_range(1.0, 1500.0) var wall_jump_force_y: float = 560.0
@export_range(0.0, 0.5) var wall_jump_input_lock: float = 0.15
## Braking when steering back after a wall kick into open space.
@export_range(100.0, 6000.0) var wall_turn_brake := 3200.0

@export_group("Ladder")
@export_range(40, 420) var ladder_speed := 145.0

@export_group("Ledge")
@export var catch_walk_off := true
@export_range(1.0, 20.0) var ledge_reach: float = 10.0
@export_range(0.0, 0.3, 0.01) var ledge_climb_buffer := 0.15
@export_range(8.0, 40.0) var ledge_hang_offset: float = 20.0
@export_range(50.0, 800.0) var ledge_climb_speed: float = 320.0
@export_range(0.1, 1.0) var ledge_regrab_delay: float = 0.35

@export_group("Vault")
@export_range(1.0, 120.0) var max_vault_height: float = 56.0
## Minimum duration. Wide obstacles need more time at the incoming speed.
@export_range(0.05, 1.0) var vault_duration: float = 0.3
## Time to lift and settle on either side of the obstacle.
@export_range(0.05, 0.15, 0.01) var vault_ramp_time := 0.08
@export_range(1.0, 300.0) var vault_max_width: float = 96.0
@export_range(1.0, 500.0) var vault_min_run_speed: float = 120.0

@export_group("Dash")
@export_range(1.0, 2000.0) var dash_speed: float = 700.0
@export_range(0.01, 1.0) var dash_duration: float = 0.16
@export_range(0.0, 3.0) var dash_cooldown: float = 0.45
## Fraction of horizontal speed retained after a dash. Walls cancel it.
@export_range(0.0, 1.0) var dash_momentum_retention: float = 0.45
## Seconds to remember a press while awaiting cooldown, landing, or control.
@export_range(0.0, 0.5) var dash_buffer_time: float = 0.1
@export_range(1, 5) var dash_count: int = 2
@export var dash_effect_color: Color = Color(0.1, 0.65, 1.0, 0.75)
@export_range(0.01, 0.2) var dash_afterimage_interval: float = 0.025
@export_range(0.05, 1.0) var dash_afterimage_lifetime: float = 0.22

@export_group("Slide")
@export_range(1.0, 1500.0) var slide_speed: float = 500.0
@export_range(0.05, 2.0) var slide_duration: float = 0.75
@export_range(1.0, 3000.0) var slide_deceleration: float = 450.0
@export_range(0.0, 2.0) var slide_cooldown: float = 0.35
@export_range(1.0, 500.0) var slide_min_run_speed: float = 100.0
@export_range(12.0, 48.0) var slide_height: float = 28.0
## Slow movement is available if the slide ends under a low ceiling.
@export_range(1.0, 280.0) var low_clearance_speed: float = 90.0

@export_group("Super Dash")
@export_range(1.0, 5000.0, 1.0, "or_greater") var super_dash_distance: float = 420.0
@export_range(0.05, 5.0) var super_dash_charge_time: float = 0.8
@export_range(1.0, 5000.0, 1.0, "or_greater") var super_dash_speed: float = 1200.0
@export_range(0.0, 1000.0, 1.0, "or_greater") var super_dash_damage: float = 40.0
@export_range(0.0, 10.0) var super_dash_cooldown: float = 1.2

@export_group("Super Down")
@export_range(1.0, 5000.0) var slam_speed: float = 1200.0
@export_range(0.0, 2.0) var slam_cooldown: float = 0.35
@export_range(0.0, 1000.0, 1.0, "or_greater") var min_damage: float = 20.0
@export_range(0.0, 1000.0, 1.0, "or_greater") var max_damage: float = 100.0
## Below this drop height, the slam causes no damage, wave, shake, or dust.
@export_range(0.0, 1000.0, 1.0, "or_greater") var min_height: float = 60.0
@export_range(0.0, 2000.0, 1.0, "or_greater") var max_height: float = 320.0
@export_range(1.0, 500.0) var min_radius: float = 55.0
@export_range(1.0, 1000.0) var max_radius: float = 180.0
@export_range(0.0, 30.0) var slam_min_shake: float = 2.0
@export_range(0.0, 30.0) var slam_max_shake: float = 10.0
@export_range(0.01, 1.0) var slam_shake_duration: float = 0.25
@export_range(1, 128) var slam_min_dust: int = 12
@export_range(1, 128) var slam_max_dust: int = 64
@export_range(0.05, 1.0) var slam_wave_lifetime: float = 0.35
@export var slam_wave_color: Color = Color(0.2, 0.75, 1.0, 0.85)
@export_flags_2d_physics var slam_target_mask: int = 2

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
var wall_contact_side: int = 0
var wall_flight := 0
var mouse_active := false
var wall_slide_elapsed := 0.0
var wall_jump_lock_remaining: float = 0.0
var last_wall_jump_side: int = 0
var last_wall_jump_id: int = 0
var facing_direction: float = 1.0
var dash_direction: Vector2 = Vector2.RIGHT
var is_dashing: bool = false
var dashes_used: int = 0
var dash_distance_remaining: float = 0.0
var buffered_dash_direction: Vector2 = Vector2.RIGHT
var dash_chain_queued: bool = false
var dash_has_effect: bool = false
var afterimage_remaining: float = 0.0
var dash_remaining: float = 0.0
var dash_cooldown_remaining: float = 0.0
var dash_buffer_remaining: float = 0.0
var is_super_charging: bool = false
var is_super_dashing: bool = false
var super_charge_elapsed: float = 0.0
var super_distance_remaining: float = 0.0
var super_cooldown_remaining: float = 0.0
var super_dash_direction: float = 1.0
var is_sliding: bool = false
var is_low_profile: bool = false
var slide_remaining: float = 0.0
var slide_cooldown_remaining: float = 0.0
var standing_shape: RectangleShape2D
var short_shape: RectangleShape2D
var is_slamming: bool = false
var slam_start_y: float = 0.0
var slam_cooldown_remaining: float = 0.0
var last_slam_impact: Dictionary = {}
var is_ledge_hanging: bool = false
var ladder: StreetLadder
var ladder_crossing := false
var is_ledge_climbing: bool = false
var ledge_climb_across: bool = false
var ledge_side: int = 0
var ledge_cooldown_remaining: float = 0.0
var climb_buffer_remaining := 0.0
var ledge_stand_position: Vector2
var ledge_corner_position: Vector2
var ledge_support: Node2D
var walk_off_side := 0
var walk_off_feet := Vector2.ZERO
var is_vaulting: bool = false
var vault_points: Array[Vector2] = []
var vault_segment: int = 0
var vault_travel_time := 0.0
var vault_saved_speed: float = 0.0

@onready var wall_left: RayCast2D = $WallLeft
@onready var vault_front: RayCast2D = $VaultFront
@onready var vault_top: RayCast2D = $VaultTop
@onready var vault_back: RayCast2D = $VaultBack
@onready var vault_landing: RayCast2D = $VaultLanding
@onready var ledge_wall: RayCast2D = $LedgeWall
@onready var ledge_head: RayCast2D = $LedgeHead
@onready var ledge_top: RayCast2D = $LedgeTop
@onready var wall_right: RayCast2D = $WallRight
@onready var super_hitbox = $SuperDashHitbox
@onready var body_shape: CollisionShape2D = $CollisionShape2D
@onready var body_visual: AnimatedSprite2D = $Visual


func collect_capsules(amount: int) -> int:
	var added := clampi(amount, 0, capsule_capacity - capsules)
	capsules += added
	return added

func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("use_capsule") or is_dead or controlled_mech != null:
		return
	if capsules > 0 and not $GunCombat.wheel.visible and $Health.current_health < $Health.max_health:
		capsules -= 1
		$Health.heal(capsule_healing)
		get_viewport().set_input_as_handled()


func _ready() -> void:
	checkpoint_position = global_position
	$Health.depleted.connect(die)
	# Each player owns its shapes; changing posture never changes another player.
	standing_shape = body_shape.shape.duplicate() as RectangleShape2D
	short_shape = RectangleShape2D.new()
	body_shape.shape = standing_shape


func take_damage(amount: float) -> void:
	$Health.take_damage(amount)


func die() -> void:
	if is_dead:
		return
	is_dead = true
	death_remaining = respawn_delay
	velocity = Vector2.ZERO
	reset_jump_state()
	$GunCombat.wheel.hide()
	$GunCombat.ammo_label.text = "RESPAWNING..."
	$GunCombat.hide()
	$GunCombat.set_physics_process(false)
	$SwordCombat.set_physics_process(false)
	body_visual.update_visual()


func respawn() -> void:
	is_dead = false
	death_remaining = 0.0
	global_position = checkpoint_position
	velocity = Vector2.ZERO
	facing_direction = 1.0
	reset_jump_state()
	$GunCombat.reset_loadout()
	$GunCombat.set_physics_process(true)
	$SwordCombat.set_physics_process(true)
	$GunCombat.show()
	protection_remaining = invulnerability_time
	$Health.invulnerable = protection_remaining > 0.0
	$Health.reset_health()
	body_visual.update_visual()
	respawned.emit()


func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		mouse_active = true


func wall_facing_side() -> int:
	if is_on_floor() or is_dead:
		return 0
	return wall_flight if wall_flight != 0 else wall_contact_side


func move_axis() -> float:
	if wall_flight != 0:
		return float(wall_flight)
	return Input.get_axis("move_left", "move_right")


func _physics_process(delta: float) -> void:
	if is_on_floor() or (is_on_wall() and get_wall_normal().x * wall_flight < 0.0):
		wall_flight = 0
	if is_dead:
		death_remaining -= delta
		if death_remaining <= 0.0:
			respawn()
		else:
			velocity.y = minf(max_fall_speed, velocity.y + gravity * delta)
			move_and_slide()
		return
	if protection_remaining > 0.0:
		protection_remaining = maxf(0.0, protection_remaining - delta)
		$Health.invulnerable = protection_remaining > 0.0
	$GunCombat.update_weapon_selection()
	# Measure real movement keys, never the forced direction of a wall jump.
	var input_side := Input.get_axis("move_left", "move_right")
	if not is_zero_approx(input_side):
		# A reversal during the short braking interval continues the run.
		if released_run_side * input_side < 0.0 and not is_zero_approx(velocity.x):
			move_held = run_delay
		released_run_side = 0.0
		move_held += delta
	elif not Input.is_action_pressed("move_left") and not Input.is_action_pressed("move_right"):
		if move_held > run_delay and is_on_floor():
			released_run_side = signf(velocity.x)
		elif is_zero_approx(velocity.x) or not is_on_floor():
			released_run_side = 0.0
		move_held = 0.0
	if $SwordCombat.consume_hit_stop(delta):
		return
	if is_vaulting:
		process_vault(delta)
		return
	ledge_cooldown_remaining = maxf(ledge_cooldown_remaining - delta, 0.0)
	climb_buffer_remaining = maxf(0.0, climb_buffer_remaining - delta)
	if Input.is_action_just_pressed("climb"):
		climb_buffer_remaining = ledge_climb_buffer
	if is_ledge_hanging or is_ledge_climbing:
		process_ledge(delta)
		return
	slam_cooldown_remaining = maxf(slam_cooldown_remaining - delta, 0.0)
	slide_cooldown_remaining = maxf(slide_cooldown_remaining - delta, 0.0)
	if is_low_profile and not is_sliding and not (is_on_floor() and Input.is_action_pressed("crouch")):
		try_stand_up()
	wall_jump_lock_remaining = maxf(wall_jump_lock_remaining - delta, 0.0)
	dash_cooldown_remaining = maxf(dash_cooldown_remaining - delta, 0.0)
	super_cooldown_remaining = maxf(super_cooldown_remaining - delta, 0.0)
	dash_buffer_remaining = maxf(dash_buffer_remaining - delta, 0.0)
	if process_ladder(delta):
		return
	var dash_pressed := Input.is_action_just_pressed("dash")
	if dash_pressed and not is_super_dashing:
		dash_buffer_remaining = dash_buffer_time
		buffered_dash_direction = get_requested_dash_direction()
		if is_dashing and dashes_used < dash_count:
			dash_chain_queued = true
	var direction := move_axis()
	if not is_dashing and not is_super_dashing and wall_jump_lock_remaining <= 0.0 and not is_zero_approx(direction):
		facing_direction = signf(direction)
	var grounded := is_on_floor() and velocity.y >= 0.0
	if grounded and mouse_active and absf(velocity.x) < 5.0 and is_zero_approx(direction) and not is_dashing and not is_super_dashing and not $GunCombat.wheel.visible and not $SwordCombat.attacking:
		var dx := get_global_mouse_position().x - global_position.x
		if absf(dx) > 1.0:
			facing_direction = signf(dx)
	var sword_click: bool = not $GunCombat.equipped and Input.is_action_just_pressed("shoot")
	var strike := Input.is_action_just_pressed("attack") or sword_click
	var slam_pressed := Input.is_action_just_pressed("super_down") or (strike and Input.is_action_pressed("combat_down") and not grounded)
	if slam_pressed and not $GunCombat.wheel.visible:
		try_start_slam(grounded)
	if is_slamming:
		process_slam()
		return
	jump_buffer_remaining = maxf(jump_buffer_remaining - delta, 0.0)
	var pressed := Input.is_action_just_pressed("jump")
	if pressed:
		jump_buffer_remaining = jump_buffer_time
	if not $GunCombat.wheel.visible:
		update_super_charge(delta)
	if is_super_dashing:
		dash_buffer_remaining = 0.0
		dash_chain_queued = false
		process_super_dash(delta, grounded)
		return
	if dash_pressed or dash_buffer_remaining > 0.0 or dash_chain_queued:
		try_dash(grounded)
	if is_dashing:
		process_dash(delta, grounded)
		return
	if grounded and Input.is_action_pressed("crouch") and not is_low_profile:
		set_low_profile(true)
	if Input.is_action_just_pressed("slide"):
		try_start_slide(grounded, direction)
	if is_sliding:
		velocity.x = move_toward(velocity.x, 0.0, slide_deceleration * delta)
		slide_remaining = maxf(slide_remaining - delta, 0.0)
		if slide_remaining <= 0.0 or is_zero_approx(velocity.x) or not grounded:
			end_slide()
	elif wall_jump_lock_remaining <= 0.0:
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

	if is_wall_sliding:
		wall_slide_elapsed += delta
	if grounded or wall_contact_side == 0:
		wall_slide_elapsed = 0.0
	apply_wall_slide(grounded)
	if pressed or jump_buffer_remaining > 0.0:
		if not grounded and wall_contact_side != 0 and wall_jump_lock_remaining <= 0.0:
			try_wall_jump()
		else:
			try_jump(grounded)
	cut_jump_if_released()
	if try_start_vault(grounded, direction, delta):
		process_vault(delta)
		return
	# Give a late ground jump priority over catching the lip behind us.
	if walk_off_side != 0:
		if grounded or velocity.y < 0.0 or is_low_profile or Input.is_action_pressed("slide"):
			walk_off_side = 0
		elif coyote_remaining <= 0.0:
			var side := walk_off_side
			walk_off_side = 0
			if try_grab_ledge(false, side):
				process_ledge(delta)
				return
	if try_grab_ledge(grounded):
		process_ledge(delta)
		return
	apply_wall_slide(grounded)

	move_and_slide()
	if catch_walk_off and grounded and not is_on_floor() and velocity.y >= 0.0 and not is_low_profile and not is_zero_approx(velocity.x):
		walk_off_side = -int(signf(velocity.x))
		walk_off_feet = global_position + Vector2.DOWN * standing_shape.size.y * 0.5
	if is_sliding and (is_on_wall() or not is_on_floor()):
		end_slide()
	if is_low_profile and not is_sliding and not (is_on_floor() and Input.is_action_pressed("crouch")):
		try_stand_up()
	apply_wall_slide(is_on_floor())

	if is_on_floor():
		apex_assist_active = false
		if not grounded:
			dashes_used = 0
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


func configure_vault_ray(ray: RayCast2D, origin: Vector2, target: Vector2) -> void:
	ray.global_position = origin
	ray.target_position = target
	ray.collision_mask = collision_mask
	ray.force_raycast_update()


func try_start_vault(grounded: bool, direction: float, delta: float) -> bool:
	if not grounded or velocity.y < 0.0 or is_low_profile or is_sliding or is_dashing or is_super_dashing or is_super_charging or is_slamming or is_ledge_hanging or is_ledge_climbing:
		return false
	if absf(velocity.x) < vault_min_run_speed or direction * velocity.x <= 0.0:
		return false
	var side := signf(velocity.x)
	var half := standing_shape.size * 0.5
	var feet_y := global_position.y + half.y
	var step := absf(velocity.x) * delta
	var ramp := absf(velocity.x) * vault_ramp_time
	var reach := half.x + ramp + step + 1.0
	configure_vault_ray(vault_front, Vector2(global_position.x, feet_y - 2.0), Vector2(side * reach, 0.0))
	if not vault_front.is_colliding() or vault_front.get_collision_normal().x * side > -0.9:
		return false
	var obstacle := vault_front.get_collider()
	var near_x := vault_front.get_collision_point().x
	configure_vault_ray(vault_top, Vector2(near_x + side, feet_y - max_vault_height - 2.0), Vector2(0.0, max_vault_height + 2.0))
	if not vault_top.is_colliding() or vault_top.get_collider() != obstacle or vault_top.get_collision_normal().y > -0.9:
		return false
	var top_y := vault_top.get_collision_point().y
	var height := feet_y - top_y
	if height <= 0.0 or height > max_vault_height + 0.1:
		return false
	# Cast back from beyond the maximum width: a wide wall is never a vault.
	configure_vault_ray(vault_back, Vector2(near_x + side * (vault_max_width + 2.0), feet_y - 2.0), Vector2(-side * (vault_max_width + 2.0), 0.0))
	if not vault_back.is_colliding() or vault_back.get_collider() != obstacle or vault_back.get_collision_normal().x * side < 0.9:
		return false
	var far_x := vault_back.get_collision_point().x
	if absf(far_x - near_x) > vault_max_width:
		return false
	var approach := (near_x - global_position.x) * side - half.x
	if approach < step:
		return false
	var clear_distance := (far_x - global_position.x) * side + half.x
	var steps := ceili(maxf(clear_distance + maxf(ramp, step) + 1.0, absf(velocity.x) * vault_duration) / step)
	var travel := step * steps
	var end_x := global_position.x + side * travel
	# Require supported ground on both sides of the landing footprint.
	for offset in [-half.x + 1.0, half.x - 1.0]:
		configure_vault_ray(vault_landing, Vector2(end_x + offset, feet_y - 4.0), Vector2(0.0, 8.0))
		if not vault_landing.is_colliding() or vault_landing.get_collision_normal().y > -0.9:
			return false
	# Sweep exactly the same samples that will be taken in physics ticks.
	# Reach full clearance before the leading edge crosses the obstacle.
	var previous := global_position
	var points: Array[Vector2] = []
	var lift_end := maxf(step, floorf((approach - 0.1) / step) * step)
	var lower_start := ceilf((clear_distance + 0.1) / step) * step
	for i in range(1, steps + 1):
		var distance := step * i
		var lift := smoothstep(0.0, lift_end, distance)
		lift *= 1.0 - smoothstep(lower_start, travel, distance)
		var point := global_position + Vector2(side * distance, -maxf(0.15, (height + 2.0) * lift))
		if not ledge_space_clear(point) or not ledge_path_clear(previous, point):
			return false
		points.append(point)
		previous = point
	vault_points = points
	vault_segment = 0
	vault_travel_time = steps * delta
	vault_saved_speed = velocity.x
	is_vaulting = true
	velocity.y = 0.0
	jump_buffer_remaining = 0.0
	coyote_remaining = 0.0
	apex_assist_active = false
	return true


func process_vault(_delta: float) -> void:
	var motion := vault_points[vault_segment] - global_position
	if move_and_collide(motion) != null:
		is_vaulting = false
		velocity = Vector2.ZERO
		vault_points.clear()
		return
	vault_segment += 1
	if vault_segment >= vault_points.size():
		is_vaulting = false
		velocity = Vector2(vault_saved_speed, 0.0)
		vault_points.clear()


func process_ladder(delta: float) -> bool:
	var axis := Input.get_axis("climb", "crouch")
	if not is_instance_valid(ladder):
		if is_zero_approx(axis) or is_low_profile or is_dashing or is_super_dashing or is_slamming:
			return false
		if wall_flight != 0 or ledge_cooldown_remaining > 0:
			return false
		for candidate in get_tree().get_nodes_in_group("street_ladder"):
			if candidate.entry(self, axis > 0):
				ladder = candidate
				break
		if not is_instance_valid(ladder):
			return false
		ladder_crossing = false
		facing_direction = ladder.platform_side
		walk_off_side = 0
		wall_contact_side = 0
		is_wall_sliding = false
		jump_buffer_remaining = 0
		dash_buffer_remaining = 0
		coyote_remaining = 0
		jumps_used = max_air_jumps + 1
		cancel_super_charge()
		$SwordCombat.cancel()

	if Input.is_action_just_pressed("jump"):
		ladder = null
		ledge_cooldown_remaining = ledge_regrab_delay
		velocity.x = move_axis() * run_speed
		try_jump(true)
		jumps_used = max_air_jumps + 1
		move_and_slide()
		return true

	# Step sideways only above the solid corner. Never disable collision.
	var top := ladder.global_position.y - standing_shape.size.y * 0.5 - 0.5
	var bottom: float = top + ladder.height + 0.5
	var rail: float = ladder.rail_x()
	var target := global_position
	var exiting := false
	if ladder_crossing:
		target = Vector2(ladder.global_position.x + ladder.platform_side * StreetLadder.OFFSET, top)
		exiting = true
	elif absf(global_position.x - rail) > 0.1:
		if global_position.y < top + 2 and global_position.y > top + 0.1:
			target.y = top
		else:
			target.x = rail
	elif axis < 0:
		target.y = top
	elif axis > 0:
		target.y = bottom
		exiting = true
	else:
		velocity = Vector2.ZERO
		return true

	var motion := global_position.move_toward(target, ladder_speed * delta) - global_position
	velocity = motion / delta
	var blocked := move_and_collide(motion) != null
	if blocked or (exiting and global_position.distance_to(target) < 0.1):
		ladder = null
		velocity = Vector2.DOWN * 40
		move_and_slide()
		if is_on_floor():
			dashes_used = 0
			jumps_used = 0
	elif axis < 0 and absf(global_position.x - rail) < 0.1 and absf(global_position.y - top) < 0.1:
		ladder_crossing = true
	return true


func ledge_space_clear(at: Vector2) -> bool:
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = standing_shape
	query.transform = Transform2D(0.0, at)
	query.collision_mask = collision_mask
	query.exclude = [get_rid()]
	return get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty()


func ledge_path_clear(from: Vector2, to: Vector2) -> bool:
	return not test_move(Transform2D(0.0, from), to - from)


func unsafe_ledge(support: Node, edge: Vector2, side: int) -> bool:
	if support.is_in_group("trap") or support.is_in_group("no_ledge_grab"):
		return true
	# Also reject trigger areas across the landing and hanging positions.
	var query := PhysicsShapeQueryParameters2D.new()
	var box := RectangleShape2D.new()
	box.size = standing_shape.size * 2.0
	query.shape = box
	query.transform = Transform2D(0.0, edge + Vector2(side, 0))
	query.collide_with_areas = true
	query.exclude = [get_rid()]
	for hit in get_world_2d().direct_space_state.intersect_shape(query):
		if hit.collider.is_in_group("trap"):
			return true
	return false


func try_grab_ledge(grounded: bool, from_top := 0) -> bool:
	if grounded or velocity.y <= 0.0 or is_low_profile or is_dashing or is_super_dashing or is_slamming or ledge_cooldown_remaining > 0.0 or wall_jump_lock_remaining > 0.0:
		return false
	var half := standing_shape.size * 0.5
	for side in [int(facing_direction), -int(facing_direction)]:
		if from_top != 0 and side != from_top:
			continue
		ledge_wall.global_position = global_position if from_top == 0 else walk_off_feet + Vector2.DOWN * 4.0
		ledge_wall.target_position = Vector2(side * (half.x + ledge_reach), 0.0)
		ledge_head.global_position = ledge_wall.global_position - Vector2.DOWN * (half.y + ledge_reach)
		ledge_head.target_position = ledge_wall.target_position
		ledge_wall.force_raycast_update()
		ledge_head.force_raycast_update()
		if not ledge_wall.is_colliding() or ledge_head.is_colliding():
			continue
		if ledge_wall.get_collision_normal().x * side > -0.9999:
			continue
		var edge_x := ledge_wall.get_collision_point().x
		ledge_top.global_position = Vector2(edge_x + side * 2.0, ledge_head.global_position.y)
		ledge_top.target_position = Vector2(0.0, half.y + ledge_reach)
		ledge_top.force_raycast_update()
		if not ledge_top.is_colliding() or ledge_top.get_collision_normal().y > -0.9999 or ledge_top.get_collider() != ledge_wall.get_collider():
			continue
		var top_y := ledge_top.get_collision_point().y
		if from_top != 0 and (absf(top_y - walk_off_feet.y) > 1.0 or global_position.distance_to(walk_off_feet - Vector2.DOWN * half.y) > half.x * 3.0):
			continue
		if unsafe_ledge(ledge_top.get_collider(), Vector2(edge_x, top_y), side):
			continue
		var hang := Vector2(edge_x - side * (half.x + 1.0), top_y + ledge_hang_offset)
		var stand := Vector2(edge_x + side * (half.x + 1.0), top_y - half.y - 1.0)
		var corner := Vector2(hang.x, stand.y)
		if not ledge_space_clear(hang) or not ledge_space_clear(corner) or not ledge_space_clear(stand) or not ledge_path_clear(global_position, hang) or not ledge_path_clear(hang, corner) or not ledge_path_clear(corner, stand):
			continue
		wall_flight = 0
		ledge_support = ledge_top.get_collider() as Node2D
		walk_off_side = 0
		ledge_side = side
		ledge_stand_position = stand
		ledge_corner_position = corner
		global_position = hang
		velocity = Vector2.ZERO
		is_ledge_hanging = true
		is_wall_sliding = false
		wall_contact_side = 0
		facing_direction = side
		jumps_used = max_air_jumps + 1
		dashes_used = 0
		dash_cooldown_remaining = 0.0
		dash_buffer_remaining = 0.0
		dash_chain_queued = false
		# Only unused Space presses reach this point. Normal jumps keep priority.
		climb_buffer_remaining = maxf(climb_buffer_remaining, minf(ledge_climb_buffer, jump_buffer_remaining))
		jump_buffer_remaining = 0.0
		coyote_remaining = 0.0
		cancel_super_charge()
		return true
	return false


func release_ledge() -> void:
	climb_buffer_remaining = 0.0
	is_ledge_hanging = false
	is_ledge_climbing = false
	ledge_cooldown_remaining = ledge_regrab_delay
	velocity = Vector2.ZERO
	jump_buffer_remaining = 0.0
	apex_assist_active = false


func process_ledge(delta: float) -> void:
	velocity = Vector2.ZERO
	if not is_instance_valid(ledge_support):
		release_ledge()
		return
	if is_ledge_climbing:
		var target := ledge_corner_position
		if global_position.distance_to(target) < 0.1:
			ledge_climb_across = true
		if ledge_climb_across:
			target = ledge_stand_position
		var motion := global_position.move_toward(target, ledge_climb_speed * delta) - global_position
		if move_and_collide(motion) != null:
			release_ledge()
			return
		if global_position.distance_to(ledge_stand_position) < 0.1:
			release_ledge()
		return
	var opposite := Input.get_axis("move_left", "move_right") * ledge_side < 0.0
	if Input.is_action_just_pressed("jump") and opposite:
		release_ledge()
		velocity = Vector2(-ledge_side * wall_jump_force_x, -wall_jump_force_y)
		facing_direction = -ledge_side
		wall_flight = -ledge_side if has_opposite_wall(-ledge_side) else 0
		wall_jump_lock_remaining = wall_jump_input_lock
		last_wall_jump_side = ledge_side
		last_wall_jump_id = ledge_support.get_instance_id()
		jump_cut_applied = true
		move_and_slide()
	elif Input.is_action_just_pressed("slide") or Input.is_action_just_pressed("crouch"):
		release_ledge()
		velocity.y = gravity * fall_gravity_multiplier * delta
		move_and_slide()
	elif climb_buffer_remaining > 0.0 or Input.is_action_just_pressed("climb") or Input.is_action_just_pressed("jump"):
		climb_buffer_remaining = 0.0
		if ledge_space_clear(ledge_stand_position) and ledge_path_clear(global_position, ledge_corner_position) and ledge_path_clear(ledge_corner_position, ledge_stand_position):
			is_ledge_hanging = false
			is_ledge_climbing = true
			ledge_climb_across = false


func try_start_slam(grounded: bool) -> void:
	if grounded or is_slamming or is_super_dashing or slam_cooldown_remaining > 0.0:
		return
	if is_low_profile and not try_stand_up():
		return
	end_slide()
	cancel_super_charge()
	is_slamming = true
	slam_start_y = global_position.y
	is_dashing = false
	dash_remaining = 0.0
	dash_distance_remaining = 0.0
	dash_chain_queued = false
	dash_has_effect = false
	dash_buffer_remaining = 0.0
	jump_buffer_remaining = 0.0
	wall_jump_lock_remaining = 0.0
	is_wall_sliding = false
	coyote_remaining = 0.0
	apex_assist_active = false
	velocity = Vector2(0.0, slam_speed)


func process_slam() -> void:
	velocity = Vector2(0.0, slam_speed)
	move_and_slide()
	if not is_on_floor():
		return
	is_slamming = false
	slam_cooldown_remaining = slam_cooldown
	velocity = Vector2.ZERO
	jumps_used = 0
	dashes_used = 0
	last_wall_jump_side = 0
	last_wall_jump_id = 0
	coyote_remaining = coyote_time
	jump_buffer_remaining = 0.0
	dash_buffer_remaining = 0.0
	dash_chain_queued = false
	last_slam_impact = get_slam_impact_values(maxf(global_position.y - slam_start_y, 0.0))
	var impact_point := global_position + Vector2(0.0, standing_shape.size.y * 0.5)
	if last_slam_impact.active:
		apply_slam_damage(impact_point, last_slam_impact.damage, last_slam_impact.radius)
		spawn_slam_effects(impact_point, last_slam_impact)
	print("SUPER DOWN | active=%s | height=%.1f | damage=%.1f | radius=%.1f" % [last_slam_impact.active, last_slam_impact.height, last_slam_impact.damage, last_slam_impact.radius])
	slam_impacted.emit(last_slam_impact.height, last_slam_impact.damage, last_slam_impact.radius)


func get_slam_impact_values(height: float) -> Dictionary:
	if height < min_height:
		return {"active": false, "height": height, "damage": 0.0, "radius": 0.0, "shake": 0.0, "dust": 0}
	var ratio := 0.0
	if max_height > min_height:
		ratio = clampf((height - min_height) / (max_height - min_height), 0.0, 1.0)
	elif height > min_height:
		ratio = 1.0
	return {
		"active": true,
		"height": height,
		"damage": lerpf(min_damage, maxf(max_damage, min_damage), ratio),
		"radius": lerpf(min_radius, maxf(max_radius, min_radius), ratio),
		"shake": lerpf(slam_min_shake, maxf(slam_max_shake, slam_min_shake), ratio),
		"dust": roundi(lerpf(float(slam_min_dust), float(maxi(slam_max_dust, slam_min_dust)), ratio))
	}


func apply_slam_damage(point: Vector2, damage: float, radius: float) -> void:
	var shape := CircleShape2D.new()
	shape.radius = radius
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = shape
	query.transform = Transform2D(0.0, point)
	query.collision_mask = slam_target_mask
	query.collide_with_areas = true
	query.collide_with_bodies = true
	query.exclude = [get_rid()]
	var hit_targets: Dictionary = {}
	for hit in get_world_2d().direct_space_state.intersect_shape(query, 128):
		var target: Node = hit.collider
		var target_id := target.get_instance_id()
		if hit_targets.has(target_id) or not target.is_in_group("super_down_vulnerable"):
			continue
		hit_targets[target_id] = true
		if target.has_method("take_damage"):
			target.call("take_damage", damage)
			if damage > 0.0 and target.has_method("receive_special_push"):
				target.receive_special_push(Vector2(signf(target.global_position.x - point.x), -1.0))


func spawn_slam_effects(point: Vector2, impact: Dictionary) -> void:
	var wave = SLAM_WAVE.new()
	wave.name = "SlamShockwave"
	wave.radius = impact.radius
	wave.lifetime = slam_wave_lifetime
	wave.color = slam_wave_color
	wave.z_index = 1
	get_parent().add_child(wave)
	wave.global_position = point
	if dust_enabled:
		var dust := DUST_SCENE.instantiate() as GPUParticles2D
		dust.name = "SlamDust"
		dust.amount = impact.dust
		dust.lifetime = maxf(dust_lifetime, 0.05)
		dust.process_material = dust.process_material.duplicate()
		dust.process_material.emission_box_extents = Vector3(impact.radius * 0.2, 1.0, 0.0)
		get_parent().add_child(dust)
		dust.global_position = point - Vector2(0.0, 2.0)
		dust.finished.connect(dust.queue_free)
		dust.restart()
	var camera := get_node_or_null("Camera2D")
	if camera != null and camera.has_method("shake"):
		camera.call("shake", impact.shake, slam_shake_duration)


func apply_horizontal_movement(direction: float, grounded: bool, delta: float) -> void:
	var target_speed := direction * (low_clearance_speed if is_low_profile else run_speed)
	if grounded and not is_low_profile:
		if $GunCombat.is_focusing():
			target_speed = direction * minf(run_speed, $GunCombat.walk_speed)
		elif move_held <= run_delay + 0.000001:
			target_speed = direction * minf(run_speed, walk_speed)
		elif velocity.x * direction < 0.0:
			velocity.x = -velocity.x
	var gain := acceleration if grounded else air_acceleration
	var brake := deceleration if grounded else air_deceleration
	if not grounded and wall_flight == 0 and last_wall_jump_side != 0 and direction * last_wall_jump_side > 0.0 and velocity.x * direction < 0.0:
		brake = wall_turn_brake
	var braking := is_zero_approx(direction) or velocity.x * direction < 0.0
	braking = braking or absf(velocity.x) > absf(target_speed)
	velocity.x = move_toward(velocity.x, target_speed, (brake if braking else gain) * delta)


func get_requested_dash_direction() -> Vector2:
	var horizontal := move_axis()
	if not is_zero_approx(horizontal):
		return Vector2(signf(horizontal), 0.0)
	return Vector2(facing_direction, 0.0)


func try_dash(_grounded: bool) -> void:
	if is_dashing or is_super_dashing or dash_cooldown_remaining > 0.0 or wall_jump_lock_remaining > 0.0:
		return
	if dashes_used >= dash_count:
		return
	if is_low_profile:
		if not try_stand_up():
			return
		end_slide()
	cancel_super_charge()
	dash_buffer_remaining = 0.0
	dash_chain_queued = false
	apex_assist_active = false
	is_dashing = true
	is_wall_sliding = false
	dash_direction = buffered_dash_direction
	if not is_zero_approx(dash_direction.x):
		facing_direction = dash_direction.x
	dashes_used += 1
	dash_distance_remaining = dash_speed * dash_duration
	dash_remaining = dash_distance_remaining / dash_speed
	coyote_remaining = 0.0
	dash_has_effect = dashes_used == 2
	afterimage_remaining = 0.0
	if dash_has_effect:
		spawn_dash_burst()
		spawn_dash_afterimage()


func process_dash(delta: float, grounded: bool) -> void:
	# No gravity during the dash; snapping maintains existing floor contact.
	var start := global_position
	var step_distance := minf(dash_speed * delta, dash_distance_remaining)
	velocity = dash_direction * step_distance / delta
	move_and_slide()
	if grounded:
		apply_floor_snap()
	var travelled := maxf((global_position - start).dot(dash_direction), 0.0)
	dash_distance_remaining = maxf(dash_distance_remaining - travelled, 0.0)
	if is_on_floor():
		if not grounded:
			dashes_used = 0
		jumps_used = 0
		last_wall_jump_side = 0
		last_wall_jump_id = 0
		coyote_remaining = coyote_time
		if not grounded:
			spawn_dust()
	else:
		coyote_remaining = 0.0
	if dash_has_effect:
		afterimage_remaining -= delta
		if afterimage_remaining <= 0.0:
			spawn_dash_afterimage()
			afterimage_remaining = dash_afterimage_interval
	dash_remaining = maxf(dash_remaining - delta, 0.0)
	var blocked := is_on_wall()
	if dash_distance_remaining <= 0.01 or blocked or travelled < 0.001:
		is_dashing = false
		dash_remaining = 0.0
		dash_distance_remaining = 0.0
		dash_has_effect = false
		# Remaining charges can chain immediately; landing alone replenishes them.
		dash_cooldown_remaining = dash_cooldown if dashes_used >= dash_count else 0.0
		velocity = Vector2.ZERO if blocked else Vector2(dash_direction.x * dash_speed * dash_momentum_retention, 0.0)


func spawn_dash_afterimage() -> void:
	body_visual.update_visual()
	var ghost := Sprite2D.new()
	ghost.name = "DashAfterimage"
	ghost.texture = body_visual.sprite_frames.get_frame_texture(body_visual.animation, body_visual.frame)
	ghost.flip_h = body_visual.flip_h
	ghost.modulate = dash_effect_color
	ghost.z_index = -1
	get_parent().add_child(ghost, true)
	ghost.global_transform = body_visual.global_transform
	var fade := ghost.create_tween()
	fade.tween_property(ghost, "modulate:a", 0.0, dash_afterimage_lifetime)
	fade.tween_callback(ghost.queue_free)


func spawn_dash_burst() -> void:
	var burst := DASH_BURST_SCENE.instantiate() as GPUParticles2D
	burst.modulate = dash_effect_color
	burst.process_material = burst.process_material.duplicate()
	burst.process_material.direction = Vector3(-dash_direction.x, -dash_direction.y, 0.0)
	get_parent().add_child(burst)
	burst.global_position = global_position
	burst.finished.connect(burst.queue_free)
	burst.restart()


func try_start_slide(grounded: bool, direction: float) -> void:
	if not grounded or is_sliding or is_low_profile or slide_cooldown_remaining > 0.0:
		return
	if wall_jump_lock_remaining > 0.0 or absf(velocity.x) < slide_min_run_speed or is_zero_approx(direction):
		return
	cancel_super_charge()
	is_sliding = true
	slide_remaining = slide_duration
	velocity.x = signf(velocity.x) * slide_speed
	set_low_profile(true)


func end_slide() -> void:
	if is_sliding:
		is_sliding = false
		slide_remaining = 0.0
		slide_cooldown_remaining = slide_cooldown
	try_stand_up()


func set_low_profile(short: bool) -> void:
	is_low_profile = short
	var width := standing_shape.size.x
	var full_height := standing_shape.size.y
	var height := clampf(slide_height, 1.0, full_height - 1.0) if short else full_height
	if short:
		short_shape.size = Vector2(width, height)
	body_shape.shape = short_shape if short else standing_shape
	# Keep the feet at the same world position when the collider shrinks.
	body_shape.position.y = (full_height - height) * 0.5
	wall_left.position.y = body_shape.position.y
	wall_right.position.y = body_shape.position.y


func can_stand_up() -> bool:
	if not is_low_profile:
		return true
	# Test the entire extra head/torso volume, not just a single upward ray.
	var clearance_shape := RectangleShape2D.new()
	clearance_shape.size = Vector2(standing_shape.size.x, standing_shape.size.y - short_shape.size.y)
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = clearance_shape
	query.transform = global_transform * Transform2D(0.0, Vector2(0.0, -short_shape.size.y * 0.5))
	query.collision_mask = collision_mask
	query.exclude = [get_rid()]
	query.collide_with_areas = false
	query.margin = safe_margin * 0.5
	return get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty()


func try_stand_up() -> bool:
	if not can_stand_up():
		return false
	if is_low_profile:
		set_low_profile(false)
	return true


func update_super_charge(delta: float) -> void:
	if is_super_dashing or not (is_super_charging or Input.is_action_just_pressed("super_dash")):
		return
	# A new action wins even on the tick E is released. Held movement is allowed.
	for action in CHARGE_INTERRUPTS:
		if Input.is_action_just_pressed(action):
			cancel_super_charge()
			return
	if is_low_profile:
		cancel_super_charge()
		return
	if Input.is_action_just_pressed("super_dash"):
		if not is_dashing and wall_jump_lock_remaining <= 0.0 and super_cooldown_remaining <= 0.0:
			is_super_charging = true
			super_charge_elapsed = 0.0
	if not is_super_charging:
		return
	if Input.is_action_pressed("super_dash"):
		super_charge_elapsed = minf(super_charge_elapsed + delta, super_dash_charge_time)
	elif Input.is_action_just_released("super_dash"):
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


func process_super_dash(delta: float, grounded: bool) -> void:
	var start := global_position
	var step_distance := minf(super_dash_speed * delta, super_distance_remaining)
	velocity = Vector2(super_dash_direction * step_distance / delta, gravity * delta if grounded else 0.0)
	move_and_slide()
	super_hitbox.scan_travel(start, global_position)
	var travelled := absf(global_position.x - start.x)
	super_distance_remaining = maxf(super_distance_remaining - travelled, 0.0)
	if is_on_floor():
		if not grounded:
			dashes_used = 0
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
	wall_contact_side = 0
	if is_low_profile or grounded or wall_jump_lock_remaining > 0.0:
		return
	wall_left.force_raycast_update()
	wall_right.force_raycast_update()
	var left_hit := wall_left.is_colliding() and wall_left.get_collision_normal().x > 0.9
	var right_hit := wall_right.is_colliding() and wall_right.get_collision_normal().x < -0.9
	if left_hit and right_hit:
		wall_contact_side = -1 if facing_direction < 0.0 else 1
	elif left_hit:
		wall_contact_side = -1
	elif right_hit:
		wall_contact_side = 1
	# Wall contact consumes air jumps until an actual landing.
	if wall_contact_side != 0:
		if wall_contact_side == wall_flight:
			wall_flight = 0
		jumps_used = max_air_jumps + 1
		coyote_remaining = 0.0
	# Contact is independent of input; upward movement is still allowed.
	if wall_contact_side == 0 or velocity.y <= 0.0 or wall_slide_elapsed + 0.00001 >= wall_slide_duration:
		return
	velocity.y = minf(velocity.y, wall_slide_speed)
	is_wall_sliding = true


# When pushing into a reachable lip, rise beside it and let normal motion
# carry the player across as soon as their feet clear the solid wall.
func can_jump_over_wall(ray: RayCast2D, side: int) -> bool:
	if Input.get_axis("move_left", "move_right") * side <= 0.0:
		return false
	var rise := wall_jump_force_y * wall_jump_force_y / (2.0 * gravity)
	var edge := ray.get_collision_point() + Vector2.RIGHT * side * 2.0
	var start := Vector2(edge.x, global_position.y + standing_shape.size.y * 0.5 - rise)
	if start.y >= edge.y:
		return false
	var query := PhysicsRayQueryParameters2D.create(start, edge, collision_mask, [get_rid()])
	var hit := get_world_2d().direct_space_state.intersect_ray(query)
	return not hit.is_empty() and hit.collider == ray.get_collider() and hit.normal.y < -0.99 and not unsafe_ledge(hit.collider, hit.position, side)


# Sweep the real player shape along the kick arc once, without moving the player.
# A floor, ceiling or a pillar cleared from above is not a destination wall.
func has_opposite_wall(side: int) -> bool:
	var dt := 1.0 / Engine.physics_ticks_per_second
	var pose := global_transform
	var speed := Vector2(side * wall_jump_force_x, -wall_jump_force_y)
	var hit := KinematicCollision2D.new()
	var lock := wall_jump_input_lock
	var horizon := minf(2.0, 2.0 * wall_jump_force_y / gravity + 0.2)
	for tick in ceili(horizon / dt):
		var motion := speed * dt
		if test_move(pose, motion, hit, safe_margin):
			return hit.get_normal().x * side < -0.9
		pose.origin += motion
		lock -= dt
		if lock <= 0.0:
			var rate := air_deceleration if absf(speed.x) > run_speed else air_acceleration
			speed.x = move_toward(speed.x, side * run_speed, rate * dt)
		var pull := gravity if speed.y < 0.0 else gravity * fall_gravity_multiplier
		speed.y = minf(speed.y + pull * dt, max_fall_speed)
	return false


func try_wall_jump() -> void:
	var side := wall_contact_side
	if side == 0:
		return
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
	var over := can_jump_over_wall(ray, side)
	wall_flight = -side if not over and has_opposite_wall(-side) else 0
	facing_direction = side if over else -side
	dashes_used = 0
	dash_cooldown_remaining = 0.0
	dash_buffer_remaining = 0.0
	dash_chain_queued = false
	velocity = Vector2(0.0 if over else -side * wall_jump_force_x, -wall_jump_force_y)
	wall_jump_lock_remaining = 0.0 if over else wall_jump_input_lock
	apex_assist_active = false
	coyote_remaining = 0.0
	jumps_used = max_air_jumps + 1
	# Wall jumps use their full impulse, even after releasing jump.
	jump_cut_applied = true
	is_wall_sliding = false
	wall_contact_side = 0
	spawn_dust()


func try_jump(grounded: bool) -> void:
	var ground_jump := grounded or coyote_remaining > 0.0
	if not ground_jump and jumps_used >= max_air_jumps + 1:
		return
	if is_low_profile:
		if not try_stand_up():
			return
		end_slide()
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
	move_held = 0.0
	released_run_side = 0.0
	ladder = null
	ladder_crossing = false
	wall_flight = 0
	wall_slide_elapsed = 0.0
	$GunCombat.reset_gun()
	$SwordCombat.reset_combat()
	is_vaulting = false
	vault_points.clear()
	vault_segment = 0
	vault_travel_time = 0.0
	vault_saved_speed = 0.0
	is_ledge_hanging = false
	is_ledge_climbing = false
	ledge_climb_across = false
	ledge_cooldown_remaining = 0.0
	climb_buffer_remaining = 0.0
	ledge_support = null
	walk_off_side = 0
	wall_contact_side = 0
	is_slamming = false
	slam_start_y = global_position.y
	slam_cooldown_remaining = 0.0
	var camera := get_node_or_null("Camera2D")
	if camera != null and camera.has_method("clear_shake"):
		camera.call("clear_shake")
	is_sliding = false
	slide_remaining = 0.0
	slide_cooldown_remaining = 0.0
	set_low_profile(false)
	apex_assist_active = false
	dash_buffer_remaining = 0.0
	cancel_super_charge()
	is_super_dashing = false
	super_distance_remaining = 0.0
	super_cooldown_remaining = 0.0
	super_hitbox.end_dash()
	is_dashing = false
	dashes_used = 0
	dash_distance_remaining = 0.0
	dash_chain_queued = false
	dash_has_effect = false
	afterimage_remaining = 0.0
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
