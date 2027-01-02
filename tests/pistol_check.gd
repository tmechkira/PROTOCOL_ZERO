extends SceneTree

var failures := 0

func _initialize() -> void:
	call_deferred("run_checks")

func frames(count: int) -> void:
	for i in range(count):
		await physics_frame
		await process_frame

func check(ok: bool, label: String) -> void:
	if ok:
		print("PASS ", label)
	else:
		failures += 1
		push_error(label)

func run_checks() -> void:
	var level = load("res://scenes/pistol_test.tscn").instantiate()
	root.add_child(level)
	var p = level.get_node("Player")
	var gun = p.get_node("GunCombat")
	var target = level.get_node("VulnerableDummy")
	await frames(4)
	check(not gun.equipped and not gun.try_shoot(), "Sword selected: gun cannot shoot")
	Input.action_press("switch_weapon")
	await frames(1)
	Input.action_release("switch_weapon")
	check(gun.equipped, "X switches to pistol")
	for i in range(8):
		var expected := Vector2.from_angle(i * PI / 4.0)
		check(gun.aim_direction(expected.rotated(0.1) * 100).is_equal_approx(expected.rotated(0.1)), "Continuous aim " + str(i))
	gun.aim = Vector2.RIGHT
	check(gun.try_shoot() and gun.pistol.ammo == 11, "Shot consumes one round")
	check(not gun.try_shoot(), "Fire rate blocks immediate second shot")
	await frames(12)
	check(target.hits_received == 1 and target.total_damage == gun.damage, "Bullet hits target once using existing damage system")
	gun.pistol.ammo = 0
	gun.pistol.cooldown = 0
	check(not gun.try_shoot(), "Empty magazine cannot shoot")
	gun.start_reload()
	check(not gun.try_shoot() and gun.pistol.reload_remaining > 0, "Reload blocks shooting")
	await frames(70)
	check(gun.pistol.ammo == gun.magazine_size and gun.pistol.reload_remaining == 0, "Reload fills magazine after duration")
	for flag in ["is_super_dashing", "is_slamming", "is_ledge_hanging"]:
		p.set(flag, true)
		var old_ammo: int = gun.pistol.ammo
		check(not gun.try_shoot() and gun.pistol.ammo == old_ammo, "No shooting during " + flag)
		p.set(flag, false)
	# Ray sweep must catch walls even in the first muzzle segment.
	var wall := StaticBody2D.new()
	var collision := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(6, 150)
	collision.shape = shape
	wall.add_child(collision)
	level.add_child(wall)
	wall.position = Vector2(185, 520)
	await frames(2)
	var hits: int = target.hits_received
	gun.aim = Vector2.RIGHT
	gun.pistol.cooldown = 0
	gun.try_shoot()
	await frames(15)
	check(target.hits_received == hits, "Muzzle-adjacent wall blocks bullet and target damage")
	wall.queue_free()
	await frames(2)
	# Shots while running and airborne do not modify player physics.
	p.velocity = Vector2(100, -200)
	gun.pistol.cooldown = 0
	gun.aim = Vector2.UP
	check(gun.try_shoot() and p.velocity == Vector2(100, -200), "Shooting preserves running/jump velocity; recoil is visual")
	gun.start_reload()
	Input.action_press("switch_weapon")
	await frames(1)
	Input.action_release("switch_weapon")
	check(gun.is_rifle and gun.pistol.reload_remaining == 0, "Switching to rifle cancels pistol reload")
	await frames(1)
	Input.action_press("switch_weapon")
	await frames(1)
	Input.action_release("switch_weapon")
	check(not gun.equipped, "Rifle cycles to sword")
	check(gun.ammo_label.text.begins_with("SWORD"), "HUD reflects selected weapon")
	level.queue_free()
	await frames(2)
	await check_controls()
	print("PISTOL CHECK FAILURES: ", failures)
	quit(0 if failures == 0 else 1)

func send_key(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func hold_fire(pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func check_controls() -> void:
	var level = load("res://scenes/pistol_test.tscn").instantiate()
	root.add_child(level)
	var p = level.get_node("Player")
	var gun = p.get_node("GunCombat")
	var target = level.get_node("VulnerableDummy")
	await frames(4)
	send_key(KEY_X, true)
	await frames(1)
	send_key(KEY_X, false)
	check(gun.equipped, "Physical X equips pistol")
	send_key(KEY_D, true)
	await frames(4)
	hold_fire(true)
	await physics_frame
	await physics_frame
	check(gun.shots_fired == 1 and p.is_on_floor() and p.velocity.x > 0, "Left click fires while running")
	send_key(KEY_D, false)
	send_key(KEY_SPACE, true)
	# Measure the second shot in physics ticks, independent of rendering speed.
	var interval := roundi(Engine.physics_ticks_per_second / gun.fire_rate)
	for tick in range(1, interval):
		await physics_frame
	check(gun.shots_fired == 1, "Held fire respects cooldown")
	await physics_frame
	check(gun.shots_fired == 2 and gun.pistol.ammo == 10 and not p.is_on_floor(), "Held fire repeats on time during jump")
	hold_fire(false)
	send_key(KEY_SPACE, false)
	await frames(2)
	send_key(KEY_R, true)
	await frames(1)
	send_key(KEY_R, false)
	check(gun.pistol.reload_remaining > 0 and gun.pistol.ammo == 10, "Physical R starts reload")
	await frames(70)
	check(gun.pistol.ammo == gun.magazine_size and gun.shots_fired == 2, "Reload completes and releasing fire stops shots")
	send_key(KEY_X, true)
	await frames(1)
	send_key(KEY_X, false)
	await frames(1)
	send_key(KEY_X, true)
	await frames(1)
	send_key(KEY_X, false)
	p.position = target.position - Vector2(50, 0)
	p.velocity = Vector2.ZERO
	await frames(3)
	var before: float = target.total_damage
	send_key(KEY_F, true)
	await frames(1)
	send_key(KEY_F, false)
	await frames(8)
	check(not gun.equipped and target.total_damage == before + 15, "X back to sword then F deals 15 damage")
