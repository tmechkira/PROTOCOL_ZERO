extends SceneTree
var p
func _initialize() -> void:
	call_deferred("run_checks")
func frames(count: int) -> void:
	for i in range(count):
		await physics_frame
		await process_frame
func run_checks() -> void:
	var level = load("res://scenes/wall_jump_test.tscn").instantiate()
	root.add_child(level)
	p = level.get_node("Player")
	await frames(4)
	Input.action_press("move_left")
	Input.action_press("jump")
	for i in range(120):
		await frames(1)
		if p.is_wall_sliding:
			break
	assert(p.is_wall_sliding, "Initial slide failed")
	Input.action_release("jump")
	await frames(1)
	var previous_y: float = p.position.y
	for index in range(3):
		var side = -1 if index % 2 == 0 else 1
		Input.action_press("jump")
		await frames(1)
		assert(p.last_wall_jump_side == side and p.velocity.y < 0, "Wall jump failed")
		assert(p.velocity.x * -side > 0, "Wrong push direction")
		assert(p.jumps_used == p.max_air_jumps + 1, "Air jump must stay consumed")
		Input.action_release("jump")
		await frames(4)
		assert(p.velocity.x * -side > 0, "Input lock failed")
		Input.action_release("move_left")
		Input.action_release("move_right")
		Input.action_press("move_right" if side == -1 else "move_left")
		if index < 2:
			for i in range(120):
				await frames(1)
				if p.is_wall_sliding:
					break
			assert(p.is_wall_sliding, "Opposite wall not reached")
			assert(p.position.y < previous_y - 50, "No climbing progress")
			previous_y = p.position.y
		print("PASS alternating wall jump ", index + 1)
	Input.action_release("move_right")
	Input.action_release("move_left")
	p.position = Vector2(456.1, 400)
	p.velocity = Vector2(0, 100)
	p.move_and_slide()
	p.wall_jump_lock_remaining = 0
	Input.action_press("move_left")
	await frames(3)
	assert(p.is_wall_sliding)
	for i in range(3):
		Input.action_press("jump")
		await frames(1)
		assert(p.velocity.y >= 0 and p.jumps_used == p.max_air_jumps + 1, "Same wall spam allowed")
		Input.action_release("jump")
		await frames(1)
	print("PASS same wall spam blocked without consuming consumed air jump")
	Input.action_release("move_left")
	await frames(150)
	assert(p.is_on_floor() and p.last_wall_jump_side == 0, "Landing reset failed")
	p.position.y = 900
	await frames(5)
	assert(p.last_wall_jump_side == 0 and p.wall_jump_lock_remaining == 0, "Respawn reset failed")
	print("PASS landing and respawn reset")
	p.position = Vector2(456.1, 360)
	p.reset_jump_state()
	p.velocity = Vector2(0, 100)
	p.jumps_used = 1
	p.apply_wall_slide(false)
	assert(p.jumps_used == p.max_air_jumps + 1, "Unused air jump not consumed by wall contact")
	p.try_wall_jump()
	var wall_velocity: Vector2 = p.velocity
	p.try_jump(false)
	assert(p.velocity == wall_velocity, "Extra air jump after wall jump")
	print("PASS unused air jump consumed at wall; extra jump after wall jump blocked")
	p.position = Vector2(540, 540)
	p.velocity = Vector2.ZERO
	await frames(4)
	assert(p.is_on_floor() and p.jumps_used == 0)
	p.try_jump(true)
	p.coyote_remaining = 0
	p.velocity.y = 100
	p.try_jump(false)
	assert(p.velocity.y < 0 and p.jumps_used == 2)
	print("PASS landing restores normal double jump")
	quit()
