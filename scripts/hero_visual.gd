extends AnimatedSprite2D

# Presentation only. Never writes to the player's velocity, position or shapes.
@onready var player = get_parent()
@onready var gun = player.get_node("GunCombat")

func _process(_delta: float) -> void:
	update_visual()

func update_visual() -> void:
	var state: StringName = &"idle"
	if player.is_super_dashing:
		state = &"super_dash"
	elif player.is_slamming:
		state = &"super_down"
	elif player.is_dashing:
		state = &"dash"
	elif player.is_vaulting:
		state = &"vault"
	elif player.is_ledge_climbing:
		state = &"climb"
	elif player.is_ledge_hanging:
		state = &"ledge_grab"
	elif player.is_low_profile:
		state = &"slide"
	elif player.is_wall_sliding:
		state = &"wall_slide"
	elif not player.is_on_floor():
		state = &"jump" if player.velocity.y < 0.0 else &"fall"
	elif absf(player.velocity.x) > 5.0:
		state = &"run"
	# Firing can face opposite the movement direction. Vertical aim keeps the last side.
	if gun.can_fire() and (Input.is_action_pressed("shoot") or gun.flash_remaining > 0.0):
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
	modulate = Color(0.55, 0.85, 1.0) if state in [&"dash", &"super_dash", &"super_down"] else Color.WHITE
	speed_scale = 1.0
	if state == &"run":
		speed_scale = clampf(absf(player.velocity.x) / maxf(player.run_speed, 1.0), 0.4, 2.0)
	elif state == &"vault":
		speed_scale = sprite_frames.get_frame_count(state) / (sprite_frames.get_animation_speed(state) * maxf(player.vault_duration, 0.05))
	if player.get_node("SwordCombat").hit_stop_remaining > 0.0:
		speed_scale = 0.0
