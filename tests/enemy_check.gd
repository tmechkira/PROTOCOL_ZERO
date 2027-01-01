extends SceneTree

var failures := 0
var level
var p
var bot
var hp

func _initialize() -> void:
	call_deferred("run")

func ticks(count: int) -> void:
	for i in count:
		await physics_frame

func check(ok: bool, label: String) -> void:
	if ok:
		print("PASS ", label)
	else:
		push_error(label)
		failures += 1

func setup(distance: float) -> void:
	if is_instance_valid(level):
		level.queue_free()
		await ticks(2)
	level = load("res://scenes/enemy_test.tscn").instantiate()
	root.add_child(level)
	p = level.get_node("Player")
	bot = level.get_node("GroundRobot")
	hp = p.get_node("Health")
	p.position.x = bot.position.x - distance
	await ticks(3)

func wait_state(expected: int, limit: int) -> bool:
	for i in limit:
		if bot.state == expected:
			return true
		await physics_frame
	return false

func run() -> void:
	await setup(650)
	bot.position.x = 401
	bot.detection_range = 100
	await ticks(50)
	check(bot.state == bot.State.PATROL and bot.facing > 0 and bot.position.x > 400, "Patrol reverses at ledge")
	bot.detection_range = 450
	check(await wait_state(bot.State.DETECT, 8), "Detect player")
	check(await wait_state(bot.State.CHASE, 35), "Chase after detection")
	await ticks(90)
	check(bot.position.x >= 384 and bot.is_on_floor() and bot.velocity.x == 0, "Chase stops at gap")
	await setup(180)
	check(await wait_state(bot.State.ATTACK, 110), "Chase reaches attack warning")
	await ticks(14)
	check(hp.current_health == 100, "No damage during warning")
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://enemy_preview.png")
	p.position.x -= 110
	await ticks(25)
	check(hp.current_health == 100 and bot.recovery > 0, "Dodge avoids strike, cooldown starts")
	p.position.x = bot.position.x - 44
	await ticks(48)
	check(hp.current_health == 100 and bot.state != bot.State.ATTACK, "Cannot attack during cooldown")
	check(await wait_state(bot.State.ATTACK, 45), "Second warning")
	await ticks(38)
	check(hp.current_health == 90, "One hit damages player through Health")
	for side in [1, -1]:
		await setup(50 * side)
		p.facing_direction = side
		var key := InputEventKey.new()
		key.physical_keycode = KEY_F
		key.pressed = true
		Input.parse_input_event(key)
		Input.flush_buffered_events()
		await ticks(2)
		key.pressed = false
		Input.parse_input_event(key)
		Input.flush_buffered_events()
		check(await wait_state(bot.State.HURT, 12) and bot.health.current_health == 85 and bot.velocity.x * side > 0, "F deals 15 and pushes robot, side " + str(side))
	await setup(170)
	var gun = p.get_node("GunCombat")
	for weapon in [gun.Weapon.PISTOL, gun.Weapon.RIFLE]:
		gun.equip_weapon(weapon)
		gun.aim = Vector2.RIGHT
		gun.try_shoot()
		var expected := 88 if weapon == gun.Weapon.PISTOL else 81
		check(await wait_state(bot.State.HURT, 18) and bot.health.current_health == expected and bot.velocity.x > 0, "Gun damage and knockback " + str(weapon))
		await ticks(14)
	await setup(230)
	Input.action_press("super_dash")
	await ticks(55)
	Input.action_release("super_dash")
	check(await wait_state(bot.State.HURT, 25) and bot.health.current_health == 60 and bot.velocity.x > 0, "Charged super dash damage and knockback")
	await setup(35)
	p.position.y -= 140
	await ticks(3)
	Input.action_press("super_down")
	await ticks(2)
	Input.action_release("super_down")
	check(await wait_state(bot.State.HURT, 15) and bot.health.current_health < 100 and bot.velocity.y < 0, "Super Down damage and knockback")
	await setup(35)
	p.position.y -= 35
	await ticks(3)
	Input.action_press("super_down")
	await ticks(2)
	Input.action_release("super_down")
	await ticks(6)
	check(p.is_on_floor() and not p.last_slam_impact.active and bot.health.current_health == 100, "Low slam leaves robot unharmed")
	await setup(-48)
	check(await wait_state(bot.State.ATTACK, 50), "Attack can be interrupted")
	check(bot.facing > 0, "Attack faces player on right")
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://enemy_right.png")
	bot.take_damage(100)
	check(bot.state == bot.State.DEATH and bot.health.current_health == 0, "Death at zero")
	await ticks(45)
	check(not is_instance_valid(bot) and hp.current_health == 100, "Dead robot removed without striking")
	print("ENEMY CHECK FAILURES: ", failures)
	quit(0 if failures == 0 else 1)
