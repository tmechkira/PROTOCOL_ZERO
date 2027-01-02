extends AnimatedSprite2D

# Presentation only. Never writes to the player's velocity, position or shapes.
@onready var player = get_parent()
@onready var sword = player.get_node("SwordCombat")
@onready var pose = player.get_node("GunPose")
@onready var gun = player.get_node("GunCombat")

func _process(_delta: float) -> void:
	update_visual()

func update_visual() -> void:
	var state: StringName = &"idle"
	if player.is_dead:
		state = &"death"
	elif player.is_super_dashing:
		state = &"super_dash"
	elif player.is_slamming:
		state = &"super_down"
	elif player.is_dashing:
		state = &"dash"
	elif player.is_vaulting:
		state = &"vault"
	elif player.ladder or player.is_ledge_climbing:
		state = &"climb"
	elif player.is_ledge_hanging:
		state = &"ledge_grab"
	elif player.is_low_profile:
		state = &"slide" if player.is_sliding else &"idle"
	elif player.is_wall_sliding:
		state = &"wall_slide"
	elif not player.is_on_floor():
		state = &"jump" if player.velocity.y < 0.0 else &"fall"
	elif absf(player.velocity.x) > 5.0:
		state = &"walk" if absf(player.velocity.x) <= player.walk_speed or gun.is_focusing() else &"run"
	var movement: float = player.move_axis()
	var wall_side: int = player.wall_facing_side()
	if wall_side != 0:
		flip_h = wall_side < 0
	elif sword.attacking:
		flip_h = sword.direction < 0
	elif sword.charging:
		flip_h = sword.mouse_side() < 0
	elif player.ladder or player.is_dashing or player.is_sliding:
		flip_h = player.facing_direction < 0.0
	elif not is_zero_approx(movement) and not player.is_dead and not player.is_ledge_hanging and not player.is_ledge_climbing:
		flip_h = movement < 0.0
	elif gun.can_fire() and absf(player.velocity.x) < 5.0:
		if not is_zero_approx(gun.aim.x):
			flip_h = gun.aim.x < 0.0
	else:
		flip_h = player.facing_direction < 0.0
	if animation != state or not is_playing():
		# Finished one-shot poses stay on their last frame until the state changes.
		if animation != state or sprite_frames.get_animation_loop(state):
			play(state)
	# Keep a reused Roll pose inside the existing short posture, feet unchanged.
	scale = Vector2(1.0, 0.5 if player.is_low_profile else 1.0)
	position.y = 12.0 if player.is_low_profile else -4.0
	if player.is_dead:
		# Dead1's prone pose extends eight pixels below the standing baseline.
		position.y -= 8.0 * clampf((frame - 2.0) / 3.0, 0.0, 1.0)
	modulate = Color(0.55, 0.85, 1.0) if state in [&"dash", &"super_dash", &"super_down"] else Color.WHITE
	if player.protection_remaining > 0.0 and fmod(player.protection_remaining, 0.2) < 0.1:
		modulate.a = 0.3
	speed_scale = 1.0
	if player.ladder:
		speed_scale = 0.0
		frame = int(absf(player.global_position.y - player.ladder.global_position.y) / 6.0) % sprite_frames.get_frame_count(state)
	elif state == &"walk":
		speed_scale = clampf(absf(player.velocity.x) / player.walk_speed, 0.4, 1.5)
	elif state == &"run":
		speed_scale = clampf(absf(player.velocity.x) / maxf(player.run_speed, 1.0), 0.4, 2.0)
	elif state == &"vault":
		speed_scale = sprite_frames.get_frame_count(state) / (sprite_frames.get_animation_speed(state) * maxf(player.vault_travel_time, 0.05))
	pose.visible = gun.can_fire() and wall_side == 0 and not player.is_dashing and not player.is_sliding and not player.is_wall_sliding
	visible = not pose.visible
	if pose.visible:
		pose.modulate = modulate
		pose.update_pose()
	if sword.hit_stop_remaining > 0.0:
		speed_scale = 0.0
