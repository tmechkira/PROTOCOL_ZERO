extends SceneTree

var failures := 0
var p

func _initialize() -> void:
	call_deferred("run")

func ticks(count: int) -> void:
	for i in count:
		await physics_frame

func check(ok: bool, label: String) -> void:
	if ok:
		print("PASS ", label)
	else:
		failures += 1
		push_error(label + " at " + str(p.position))

func run() -> void:
	var level = load("res://scenes/ladder_test.tscn").instantiate()
	root.add_child(level)
	p = level.get_node("Player")
	var gun = p.get_node("GunCombat")
	await ticks(5)
	var start: Vector2 = p.position
	check(p.is_on_floor() and not p.ladder, "No automatic grab on approach")
	Input.action_press("climb")
	await ticks(35)
	Input.action_release("climb")
	await ticks(3)
	var mid: Vector2 = p.position
	check(p.ladder != null and mid.y < start.y - 60 and mid.y > 398, "Climb half way")
	Input.action_press("attack")
	Input.action_press("dash")
	await ticks(4)
	Input.action_release("attack")
	Input.action_release("dash")
	check(not p.is_dashing and not p.get_node("SwordCombat").attacking, "No attack or dash while holding")
	gun.equip_weapon(gun.Weapon.PISTOL)
	Input.action_press("shoot")
	await ticks(10)
	Input.action_release("shoot")
	check(p.position == mid and gun.shots_fired == 0, "Release holds position without firing")
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://ladder_mid.png")
	Input.action_press("climb")
	await ticks(65)
	Input.action_release("climb")
	check(p.is_on_floor() and not p.ladder and p.position.y < 371 and p.position.x > 1856, "Exit safely on roof")
	Input.action_press("super_down")
	Input.action_press("crouch")
	await ticks(49)
	Input.action_release("super_down")
	Input.action_release("crouch")
	await ticks(3)
	check(p.ladder != null and not p.is_slamming and p.position.y > 410, "Descend from roof without slam")
	Input.action_press("crouch")
	await ticks(53)
	Input.action_release("crouch")
	await ticks(5)
	check(p.is_on_floor() and not p.ladder and p.position.distance_to(start) < 1 and not p.is_low_profile, "Walkable exit at foot")
	Input.action_press("move_left")
	await ticks(22)
	Input.action_release("move_left")
	await ticks(10)
	Input.action_press("crouch")
	await ticks(3)
	check(p.is_low_profile and not p.ladder, "Crouch still works away from ladder")
	Input.action_release("crouch")
	Input.action_press("move_right")
	Input.action_press("climb")
	await ticks(56)
	Input.action_release("move_right")
	Input.action_release("climb")
	check(p.ladder != null and absf(p.position.x - start.x) < 1, "Grab from a running approach")
	Input.action_press("move_left")
	Input.action_press("jump")
	await ticks(9)
	Input.action_release("jump")
	Input.action_release("move_left")
	check(not p.ladder and p.velocity.y < 0 and p.position.x < start.x - 15, "Jump away")
	p.respawn()
	await ticks(4)
	Input.action_press("climb")
	await ticks(25)
	Input.action_release("climb")
	check(p.ladder != null, "Reattach")
	p.get_node("Health").invulnerable = false
	p.protection_remaining = 0
	p.take_damage(1000)
	check(p.is_dead and not p.ladder, "Death releases ladder")
	await ticks(100)
	check(p.is_on_floor() and not p.is_dead and not p.ladder, "Respawn restores walking")
	print("LADDER CHECK FAILURES: ", failures)
	quit(int(failures != 0))
