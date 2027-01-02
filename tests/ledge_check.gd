extends SceneTree

var p
var failures: int = 0

func _initialize() -> void:
	call_deferred("run_checks")

func frames(count: int) -> void:
	for i in range(count):
		await physics_frame
		await process_frame

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)
	else:
		print("PASS ", label)

func place(at: Vector2, falling: float = 100.0) -> void:
	p.reset_jump_state()
	p.global_position = at
	p.velocity = Vector2(0, falling)
	p.ledge_cooldown_remaining = 0.0
	p.dashes_used = p.dash_count
	p.jumps_used = 2
	p.dash_cooldown_remaining = 1.0
	await frames(2)

func press(action: String) -> void:
	Input.action_press(action)
	await frames(1)
	Input.action_release(action)
	await frames(1)

func walk_off(action: String) -> void:
	await place(Vector2(360, 419), 0)
	Input.action_press(action)
	for i in 36:
		await physics_frame
		if not p.is_on_floor():
			break
	Input.action_release(action)

func physical(code: Key, label: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = label
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func check_azerty() -> void:
	await place(Vector2(275,485))
	check(p.is_ledge_hanging and p.jumps_used == p.max_air_jumps + 1, "Near miss catches with no air jump")
	var y: float = p.position.y
	physical(KEY_S, KEY_S, true)
	await frames(1)
	check(not p.is_ledge_hanging and p.position.y > y and not p.is_slamming, "S drops on the first tick")
	physical(KEY_S, KEY_S, false)
	await place(Vector2(272,468))
	check(not p.is_ledge_hanging, "Beyond tolerance stays clear")
	for side in [-1,1]:
		await place(Vector2(283 if side == 1 else 437, 468))
		var code := KEY_A if side == 1 else KEY_D
		var label := KEY_Q if side == 1 else KEY_D
		physical(code, label, true)
		physical(KEY_SPACE, KEY_SPACE, true)
		var before: Vector2 = p.position
		await frames(1)
		check((p.position.x-before.x)*side < 0 and p.position.y < before.y, "Immediate AZERTY jump away, side %d" % side)
		check(p.jumps_used == p.max_air_jumps + 1, "No restored double jump on release")
		physical(KEY_SPACE, KEY_SPACE, false)
		physical(code, label, false)
	await place(Vector2(283,426), 135)
	physical(KEY_W, KEY_Z, true)
	await frames(1)
	physical(KEY_W, KEY_Z, false)
	check(not p.is_ledge_hanging and p.climb_buffer_remaining > 0, "Z buffered before contact")
	await frames(6)
	check(p.is_ledge_climbing and p.jumps_used == p.max_air_jumps + 1, "Buffered climb starts on catch")
	await frames(20)
	check(p.is_on_floor() and p.position.y < 421, "Faster climb finishes on platform")
	await place(Vector2(283,390), 10)
	physical(KEY_W, KEY_Z, true)
	await frames(1)
	physical(KEY_W, KEY_Z, false)
	await frames(16)
	check(p.is_ledge_hanging and not p.is_ledge_climbing, "Expired input does not climb")

func run_checks() -> void:
	var level = load("res://scenes/ledge_test.tscn").instantiate()
	root.add_child(level)
	p = level.get_node("Player")
	await frames(4)
	await check_azerty()
	await place(Vector2(283, 468))
	check(p.is_ledge_hanging and p.ledge_side == 1, "Left edge grabs while falling")
	check(p.dashes_used == 0 and p.jumps_used == p.max_air_jumps + 1 and p.dash_cooldown_remaining == 0, "Grab blocks air jump and restores dashes")
	var hang: Vector2 = p.position
	await frames(30)
	check(p.position.is_equal_approx(hang), "Hang holds without input")
	await press("climb")
	await frames(50)
	check(not p.is_ledge_hanging and not p.is_ledge_climbing and p.is_on_floor() and p.position.x > 300 and p.position.y < 421, "Up climbs onto platform")
	await place(Vector2(437, 468))
	check(p.is_ledge_hanging and p.ledge_side == -1, "Right edge grabs")
	await press("jump")
	await frames(50)
	check(p.is_on_floor() and p.position.x < 420 and p.position.y < 421, "Space climbs from right")
	await place(Vector2(283, 468))
	await press("slide")
	await frames(8)
	check(not p.is_ledge_hanging and p.position.y > hang.y, "Down drops without immediate regrab")
	await place(Vector2(283, 468))
	Input.action_press("move_left")
	await press("jump")
	check(not p.is_ledge_hanging and p.velocity.x < 0 and p.velocity.y < 0, "Space plus opposite jumps away")
	var away_velocity: Vector2 = p.velocity
	p.try_jump(false)
	check(p.velocity == away_velocity, "No air jump after ledge jump-away")
	Input.action_release("move_left")
	await place(Vector2(283, 468), -100)
	check(not p.is_ledge_hanging, "No grab while rising")
	await place(Vector2(683, 468))
	check(not p.is_ledge_hanging, "Low roof blocks standing and grab")
	await place(Vector2(283, 510))
	check(p.is_wall_sliding and not p.is_ledge_hanging, "Mid-wall still slides")
	await press("jump")
	check(p.velocity.x < 0 and p.velocity.y < 0, "Mid-wall still jumps")
	for mode in ["is_slamming", "is_super_dashing", "is_dashing"]:
		p.reset_jump_state()
		p.position = Vector2(283, 468)
		p.velocity = Vector2(0, 100)
		p.ledge_cooldown_remaining = 0
		p.set(mode, true)
		check(not p.try_grab_ledge(false), "No ledge grab during " + mode)
		p.set(mode, false)
	await place(Vector2(283, 468))
	p.reset_jump_state()
	check(not p.is_ledge_hanging and not p.is_ledge_climbing, "Respawn clears ledge states")
	for action in ["move_left", "move_right"]:
		await walk_off(action)
		await frames(14)
		check(p.is_ledge_hanging and p.ledge_side == (1 if action == "move_left" else -1), "Catch straight edge from above: " + action)
		await press("climb")
		await frames(32)
		check(p.is_on_floor() and p.position.y < 421, "Climb back after walk-off")
	await walk_off("move_right")
	await press("jump")
	check(p.velocity.y < 0 and not p.is_ledge_hanging and p.jumps_used == 1, "Late ground jump wins over catch")
	var ledge = level.get_node("Ledges/LowLedge")
	ledge.add_to_group("trap")
	await walk_off("move_left")
	await frames(20)
	check(not p.is_ledge_hanging and p.position.y > 470, "Walk off trap without catching")
	await place(Vector2(283, 468))
	check(not p.is_ledge_hanging, "No falling grab on trap")
	ledge.remove_from_group("trap")
	var spikes := Area2D.new()
	spikes.add_to_group("trap")
	var hitbox := CollisionShape2D.new()
	hitbox.shape = RectangleShape2D.new()
	spikes.add_child(hitbox)
	level.add_child(spikes)
	spikes.global_position = Vector2(310, 442)
	await walk_off("move_left")
	await frames(20)
	check(not p.is_ledge_hanging and p.position.y > 470, "Trap area on a normal platform blocks catch")
	spikes.queue_free()
	ledge.rotation = 0.08
	await place(Vector2(283, 468))
	check(not p.is_ledge_hanging, "No grab on sloped lip")
	print("LEDGE CHECK FAILURES: ", failures)
	quit(0 if failures == 0 else 1)
