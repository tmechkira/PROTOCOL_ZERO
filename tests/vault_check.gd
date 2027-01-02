extends SceneTree

var p
var level
var failures: int = 0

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

func place(x: float) -> void:
	Input.action_release("move_left")
	Input.action_release("move_right")
	p.reset_jump_state()
	p.position = Vector2(x, 540)
	p.velocity = Vector2.ZERO
	await frames(4)

func run_vault(x: float, side: int, duration: float) -> void:
	await place(x)
	p.vault_duration = duration
	Input.action_press("move_right" if side > 0 else "move_left")
	var before: float
	for i in range(90):
		before = p.position.x
		await frames(1)
		if p.is_vaulting:
			break
	check(p.is_vaulting, "Running starts vault, side " + str(side))
	var saved: float = p.vault_saved_speed
	var ticks := 1
	var frame_step := saved / Engine.physics_ticks_per_second
	# Ground separation can shift the first two samples within the existing body margin.
	var tolerance: float = p.safe_margin
	var continuous := absf(p.position.x - before - frame_step) < tolerance
	while p.is_vaulting and ticks < 100:
		before = p.position.x
		await frames(1)
		ticks += 1
		continuous = continuous and absf(p.position.x - before - frame_step) < tolerance
	before = p.position.x
	await frames(1)
	check(continuous and absf(p.position.x - before - frame_step) < tolerance, "Constant horizontal speed from entry through exit")
	check(absf(p.velocity.x - saved) < 0.01 and p.velocity.x * side > 0, "Exit retains incoming horizontal speed")
	# Both test obstacles span 40 px. Include the body width and approach/exit.
	var crossing: float = (40.0 + p.body_shape.shape.size.x) / absf(saved) + 2.0 * p.vault_ramp_time
	check(absf(ticks / 60.0 - maxf(duration, crossing)) < 0.04, "Duration respects minimum and physical crossing time")
	Input.action_release("move_right")
	Input.action_release("move_left")
	await frames(10)
	check(p.is_on_floor(), "Vault ends on supported ground")

func blocker(at: Vector2, size: Vector2) -> StaticBody2D:
	var body := StaticBody2D.new()
	var collision := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = size
	collision.shape = shape
	body.add_child(collision)
	level.add_child(body)
	body.position = at
	return body

func run_checks() -> void:
	level = load("res://scenes/vault_test.tscn").instantiate()
	root.add_child(level)
	p = level.get_node("Player")
	await frames(4)
	await run_vault(160, 1, 0.3)
	check(p.position.x > 336, "Low obstacle fully crossed")
	await run_vault(430, 1, 0.47)
	check(p.position.x > 586, "Medium obstacle fully crossed")
	await run_vault(430, -1, 0.3)
	check(p.position.x < 264, "Reverse vault fully crossed")
	await place(700)
	Input.action_press("move_right")
	await frames(50)
	check(not p.is_vaulting and p.position.x < 785 and p.is_on_wall(), "Tall wall never vaulted")
	p.max_vault_height = 30
	await place(430)
	Input.action_press("move_right")
	await frames(50)
	check(not p.is_vaulting and p.position.x < 515, "Lower exported height rejects medium obstacle")
	p.max_vault_height = 56
	var roof := blocker(Vector2(300, 480), Vector2(180, 16))
	await place(160)
	Input.action_press("move_right")
	await frames(45)
	check(not p.is_vaulting and p.position.x < 265, "Low ceiling blocks vault path")
	roof.queue_free()
	await frames(2)
	var blocked_exit := blocker(Vector2(350, 520), Vector2(24, 96))
	await place(160)
	Input.action_press("move_right")
	await frames(45)
	check(not p.is_vaulting and p.position.x < 265, "Occupied other side blocks vault")
	blocked_exit.queue_free()
	await frames(2)
	var low_shape = level.get_node("VaultObstacles/Low/CollisionShape2D")
	var original_shape = low_shape.shape
	var wide_shape := RectangleShape2D.new()
	wide_shape.size = Vector2(140, 24)
	low_shape.shape = wide_shape
	await place(120)
	Input.action_press("move_right")
	await frames(45)
	check(not p.is_vaulting and p.position.x < 215, "Too-wide obstacle rejected")
	low_shape.shape = original_shape
	# A short ground segment leaves a pit immediately beyond the low obstacle.
	var floor_shape = level.get_node("Ground/CollisionShape2D")
	var original_floor = floor_shape.shape
	var short_floor := RectangleShape2D.new()
	short_floor.size = Vector2(320, 80)
	floor_shape.shape = short_floor
	level.get_node("Ground").position.x = 160
	await place(160)
	Input.action_press("move_right")
	await frames(45)
	check(not p.is_vaulting and p.position.x < 265, "Pit on other side prevents vault")
	floor_shape.shape = original_floor
	level.get_node("Ground").position.x = 576
	await place(260)
	p.velocity.x = 0
	check(not p.try_start_vault(true, 1, 1.0 / 60), "Standing still never vaults")
	p.velocity.x = 280
	check(not p.try_start_vault(false, 1, 1.0 / 60), "Airborne never auto vaults")
	for flag in ["is_sliding", "is_low_profile", "is_dashing", "is_super_dashing", "is_slamming", "is_ledge_hanging", "is_ledge_climbing", "is_super_charging"]:
		p.set(flag, true)
		check(not p.try_start_vault(true, 1, 1.0 / 60), "Vault does not interrupt " + flag)
		p.set(flag, false)
	await place(160)
	Input.action_press("move_right")
	for i in range(60):
		await frames(1)
		if p.is_vaulting:
			break
	var surprise := blocker(Vector2(300, 490), Vector2(40, 40))
	await frames(30)
	check(not p.is_vaulting and p.position.x < 265, "New obstacle interrupts vault without tunneling")
	surprise.queue_free()
	p.is_vaulting = true
	p.reset_jump_state()
	check(not p.is_vaulting and p.vault_points.is_empty(), "Respawn clears vault")
	print("VAULT CHECK FAILURES: ", failures)
	quit(0 if failures == 0 else 1)
