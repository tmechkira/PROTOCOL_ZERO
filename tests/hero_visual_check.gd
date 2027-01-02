extends SceneTree

var failures := 0

func _initialize() -> void:
	call_deferred("run_checks")

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)
	else:
		print("PASS ", label)

func key(physical: Key, label: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = physical
	event.keycode = label
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func ticks(count: int) -> void:
	for i in count:
		await physics_frame
	await process_frame

func check_gait() -> void:
	var level = load("res://scenes/test_level.tscn").instantiate()
	root.add_child(level)
	var p = level.get_node("Player")
	var visual = p.get_node("Visual")
	var gun = p.get_node("GunCombat")
	p.position.x = 140
	await ticks(5)
	key(KEY_A, KEY_Q, true)
	await ticks(8)
	visual.update_visual()
	check(p.velocity.x == -p.walk_speed and visual.animation == &"walk" and not gun.equipped, "AZERTY Q walks left without weapon switch")
	key(KEY_A, KEY_Q, false)
	await ticks(2)
	check(p.velocity.x == 0, "Tap stops quickly")
	key(KEY_D, KEY_D, true)
	await ticks(15)
	check(p.velocity.x == p.walk_speed, "Walk through 0.25 seconds at 60 Hz")
	await ticks(1)
	check(p.velocity.x > p.walk_speed and p.velocity.x < p.run_speed, "Smooth acceleration after delay")
	await ticks(5)
	visual.update_visual()
	check(p.velocity.x == p.run_speed and visual.animation == &"run", "Held D runs")
	key(KEY_D, KEY_D, false)
	key(KEY_A, KEY_Q, true)
	await ticks(1)
	check(p.velocity.x == -p.run_speed, "Reverse without a fresh walk")
	key(KEY_A, KEY_Q, false)
	var stop_x: float = p.position.x
	await ticks(4)
	check(p.velocity.x == 0 and absf(p.position.x-stop_x) < 6, "Run brakes within six pixels")
	key(KEY_X, KEY_X, true)
	await ticks(2)
	key(KEY_X, KEY_X, false)
	check(gun.equipped and p.velocity.x == 0, "Physical X switches without moving")
	level.queue_free()
	await process_frame

func run_checks() -> void:
	await check_gait()
	var level = load("res://scenes/vault_test.tscn").instantiate()
	root.add_child(level)
	var p = level.get_node("Player")
	for i in range(5):
		await physics_frame
		await process_frame
	var visual = p.get_node("Visual")
	check(visual is AnimatedSprite2D, "AnimatedSprite2D replaces rectangle")
	p.set_physics_process(false)
	visual.set_process(false)
	var original_shape: Vector2 = p.body_shape.shape.size
	var original_position: Vector2 = p.position
	var flags := {"is_super_dashing": "super_dash", "is_slamming": "super_down", "is_dashing": "dash", "is_vaulting": "vault", "is_ledge_climbing": "climb", "is_ledge_hanging": "ledge_grab", "is_wall_sliding": "wall_slide"}
	for flag in flags:
		p.set(flag, true)
		visual.update_visual()
		check(visual.animation == flags[flag], "State animation: " + flags[flag])
		p.set(flag, false)
	p.velocity = Vector2.ZERO
	visual.update_visual()
	check(visual.animation == "idle", "Idle animation")
	var gun = p.get_node("GunCombat")
	p.facing_direction = -1
	gun.weapon = gun.Weapon.PISTOL
	gun.aim = Vector2.RIGHT
	visual.update_visual()
	check(not visual.flip_h and gun.shots_fired == 0, "Idle pistol faces right before shooting")
	check(gun.try_shoot(), "Pistol fires while standing")
	visual.update_visual()
	check(not visual.flip_h and p.facing_direction == -1, "Pistol shot faces right without changing movement facing")
	gun.flash_remaining = 0.0
	gun.weapon = gun.Weapon.RIFLE
	p.facing_direction = 1
	gun.aim = Vector2.LEFT
	visual.update_visual()
	check(visual.flip_h and p.velocity == Vector2.ZERO and p.facing_direction == 1, "Idle rifle faces left without firing or moving")
	p.velocity = Vector2(280, 0)
	Input.action_press("move_right")
	Input.action_press("shoot")
	gun.aim = Vector2(-1, -1).normalized()
	visual.update_visual()
	check(not visual.flip_h and p.velocity.x == 280, "Movement wins over rifle aim")
	Input.action_release("move_right")
	p.velocity = Vector2.ZERO
	visual.update_visual()
	gun.aim = gun.aim_direction(Vector2.DOWN * 100)
	visual.update_visual()
	check(visual.flip_h, "Vertical fire keeps the previous side")
	Input.action_release("shoot")
	gun.aim = Vector2.LEFT
	visual.update_visual()
	check(visual.flip_h, "Aim controls facing after releasing fire")
	gun.weapon = gun.Weapon.SWORD
	p.velocity.x = 280
	visual.update_visual()
	check(not visual.flip_h, "Sword restores movement facing")
	check(visual.animation == "run", "Run animation")
	p.position.y -= 100
	p.move_and_slide()
	p.velocity = Vector2(0, -100)
	visual.update_visual()
	check(visual.animation == "jump", "Jump animation")
	p.velocity.y = 100
	visual.update_visual()
	check(visual.animation == "fall", "Fall animation")
	p.facing_direction = -1
	visual.update_visual()
	check(visual.flip_h, "Faces left")
	p.facing_direction = 1
	visual.update_visual()
	check(not visual.flip_h, "Faces right")
	check(p.velocity == Vector2(0, 100) and p.body_shape.shape.size == original_shape, "Visual update leaves velocity and collision unchanged")
	p.is_dashing = true
	p.spawn_dash_afterimage()
	var ghost = level.get_node("DashAfterimage")
	check(ghost is Sprite2D and ghost.texture != null, "Dash trail uses current sprite frame")
	p.is_dashing = false
	for animation in visual.sprite_frames.get_animation_names():
		check(visual.sprite_frames.get_frame_count(animation) > 0 and visual.sprite_frames.get_frame_texture(animation, 0) != null, "Valid frames: " + animation)
	p.position = original_position
	p.velocity = Vector2.ZERO
	visual.update_visual()
	if DisplayServer.get_name() != "headless":
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://hero_preview.png")
	print("HERO VISUAL CHECK FAILURES: ", failures)
	quit(0 if failures == 0 else 1)
