extends SceneTree
var p
func _initialize() -> void:
	call_deferred("run_checks")
func frames(count: int) -> void:
	for i in range(count):
		await physics_frame
		await process_frame
func check_wall_pose(side: int) -> void:
	var gun = p.get_node("GunCombat")
	gun.aim = Vector2(-side, 0)
	p.body_visual.update_visual()
	assert(p.body_visual.visible and not p.get_node("GunPose").visible, "Mouse pose overrode parkour")
	assert(p.body_visual.flip_h == (side < 0), "Facing away from destination wall")

func run_checks() -> void:
	var level = load("res://scenes/wall_jump_test.tscn").instantiate()
	root.add_child(level)
	p = level.get_node("Player")
	await frames(4)
	var gun = p.get_node("GunCombat")
	gun.equip_weapon(gun.Weapon.PISTOL)
	Input.action_press("move_left")
	Input.action_press("jump")
	for i in range(120):
		await frames(1)
		if p.is_wall_sliding:
			break
	assert(p.is_wall_sliding, "Initial slide failed")
	check_wall_pose(-1)
	Input.action_release("jump")
	await frames(1)
	var previous_y: float = p.position.y
	for index in range(3):
		if index == 1:
			gun.equip_weapon(gun.Weapon.RIFLE)
		var side = -1 if index % 2 == 0 else 1
		Input.action_release("move_left" if side == -1 else "move_right")
		Input.action_press("move_right" if side == -1 else "move_left")
		Input.action_press("jump")
		await frames(1)
		assert(p.last_wall_jump_side == side and p.velocity.y < 0, "Wall jump failed")
		assert(p.velocity.x * -side > 0, "Wrong push direction")
		assert(p.jumps_used == p.max_air_jumps + 1, "Air jump must stay consumed")
		Input.action_release("jump")
		Input.action_release("move_right" if side == -1 else "move_left")
		Input.action_press("move_left" if side == -1 else "move_right")
		await frames(18)
		if index == 2:
			# The third kick clears the pillar, so its top must not lock steering.
			assert(p.wall_flight == 0 and p.move_axis() == side and p.velocity.x * side > 0, "Cannot reverse above pillar")
			print("PASS free steering above opposite pillar")
		else:
			assert(p.wall_flight == -side and p.move_axis() == -side, "Reverse input interrupted flight")
			check_wall_pose(-side)
			assert(p.velocity.x * -side > 0, "Input lock failed")
			for i in range(120):
				await frames(1)
				if p.is_wall_sliding:
					break
			assert(p.wall_flight == 0, "Opposite wall unlocks direction")
			assert(p.is_wall_sliding, "Opposite wall not reached")
			check_wall_pose(-side)
			assert(p.position.y < previous_y - 50, "No climbing progress")
			previous_y = p.position.y
		print("PASS alternating wall jump ", index + 1)
	Input.action_release("move_right")
	Input.action_release("move_left")
	p.wall_flight = 0 # Teleport ends the third flight for the same-wall test.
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
	p.body_visual.update_visual()
	assert(p.get_node("GunPose").visible, "Gun stance missing after landing")
	print("PASS wall facing beats opposite aim and landing restores gun stance")
	gun.equip_weapon(gun.Weapon.SWORD)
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
	p.reset_jump_state()
	p.position = Vector2(623.9, 230)
	p.velocity = Vector2(0, 100)
	p.move_and_slide()
	Input.action_press("move_right")
	await frames(3)
	assert(p.is_wall_sliding)
	Input.action_press("jump")
	await frames(2)
	Input.action_release("jump")
	await frames(38)
	assert(p.position.x > 656 and p.position.y < 160, "Jump over right wall failed")
	print("PASS jump toward reachable top")
	Input.action_release("move_right")
	p.reset_jump_state()
	p.position = Vector2(456, 270)
	p.velocity = Vector2(0, 100)
	await frames(2)
	assert(p.is_wall_sliding)
	await frames(56)
	assert(p.is_wall_sliding)
	await frames(5)
	assert(not p.is_wall_sliding and p.velocity.y > p.wall_slide_speed)
	print("PASS one second wall slide")
	p.position = Vector2(540,540)
	p.velocity = Vector2.ZERO
	await frames(5)
	Input.action_press("crouch")
	await frames(5)
	assert(p.is_low_profile and not p.is_sliding and p.velocity.x == 0)
	Input.action_press("move_right")
	await frames(8)
	assert(p.is_low_profile and p.velocity.x == p.low_clearance_speed)
	Input.action_release("crouch")
	await frames(1)
	assert(not p.is_low_profile)
	Input.action_press("climb")
	Input.action_press("dash")
	await frames(2)
	assert(p.is_dashing and p.dash_direction == Vector2.RIGHT)
	print("PASS crouch, crawl, stand and horizontal dash with up held")
	Input.action_release("dash")
	Input.action_release("climb")
	Input.action_release("move_right")
	for side in [-1, 1]:
		p.reset_jump_state()
		# Exterior pillar faces have no opposite wall within the kick arc.
		p.position = Vector2(384 if side == 1 else 696, 380)
		p.velocity = Vector2(0, 80)
		await frames(3)
		assert(p.wall_contact_side == side, "Missing exterior contact")
		Input.action_press("jump")
		await frames(1)
		Input.action_release("jump")
		assert(p.wall_flight == 0 and p.velocity.x * side < 0, "Open kick must push off without a full lock")
		var back := "move_right" if side == 1 else "move_left"
		Input.action_press(back)
		await frames(18)
		assert(p.velocity.x * side > 0 and not p.is_on_floor(), "Cannot steer back in open space")
		assert(p.jumps_used == p.max_air_jumps + 1, "Free steering restored an air jump")
		Input.action_release(back)
	print("PASS both open walls allow mid-air reversal")
	quit()
