extends SceneTree

var p
var level
var failed := false
var vaults := 0
var sliding := false
var climbed := false
var was_vaulting := false

func _initialize() -> void:
	call_deferred("run")

func ticks(n: int) -> void:
	for i in n:
		await physics_frame
		if p.is_vaulting and not was_vaulting:
			vaults += 1
		was_vaulting = p.is_vaulting
		sliding = sliding or p.is_low_profile
		climbed = climbed or p.is_ledge_climbing

func check(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		push_error(message + " at " + str(p.position))
		quit(1)
	else:
		print("PASS ",message)

func run_to(x: float) -> void:
	for i in 700:
		if p.position.x >= x:
			return
		await ticks(1)
	check(false, "Cannot reach " + str(x))

func jump_at(x: float, twice := false, dash := false) -> void:
	await run_to(x)
	Input.action_press("jump")
	await ticks(21)
	Input.action_release("jump")
	await ticks(2)
	if twice:
		Input.action_press("jump")
		await ticks(21)
		Input.action_release("jump")
	if dash:
		for i in 2:
			Input.action_press("dash")
			await ticks(2)
			Input.action_release("dash")
			await ticks(8)
		check(p.dashes_used == 2, "Double dash over break")

func slide_at(x: float) -> void:
	await run_to(x - 52)
	sliding = false
	Input.action_press("slide")
	await ticks(3)
	Input.action_release("slide")
	await run_to(x + 212)
	check(sliding and not p.is_low_profile, "Slide under shutter")

func climb() -> void:
	for i in 110:
		if p.is_ledge_hanging:
			break
		await ticks(1)
	check(p.is_ledge_hanging, "Catch ledge")
	climbed = false
	Input.action_press("dash_up")
	await ticks(3)
	Input.action_release("dash_up")
	await ticks(36)
	check(climbed and not p.is_ledge_climbing, "Climb onto roof")

func shaft(right: float) -> void:
	await run_to(right - 18)
	Input.action_press("jump")
	await ticks(21)
	Input.action_release("jump")
	await ticks(2)
	var side := 1
	var kicks := 0
	for i in 220:
		if p.is_ledge_hanging or p.position.x > right + 10:
			break
		if p.wall_contact_side == side and p.wall_jump_lock_remaining <= 0:
			Input.action_release("move_right" if side == 1 else "move_left")
			Input.action_press("move_left" if side == 1 else "move_right")
			Input.action_press("jump")
			await ticks(2)
			Input.action_release("jump")
			side *= -1
			kicks += 1
		await ticks(1)
	Input.action_release("move_left")
	Input.action_press("move_right")
	if p.is_ledge_hanging:
		await climb()
	await run_to(right + 80)
	check(kicks >= 2 and p.position.y < 181, "Alternating wall jumps")

func run() -> void:
	level = load("res://scenes/area_01.tscn").instantiate()
	root.add_child(level)
	p = level.get_node("Player")
	await ticks(5)
	var start := Engine.get_physics_frames()
	check(get_nodes_in_group("checkpoint").size() == 2 and level.enemy_spawns.size() == 10, "Two checkpoints and ten robots")
	Input.action_press("move_right")
	await jump_at(1640, true)
	await run_to(2110)
	check(vaults == 2 and p.position.y < 400, "Vaults and double jump")
	await jump_at(2820)
	await slide_at(3590)
	await jump_at(4770, true)
	await jump_at(5910, true, true)
	await jump_at(7800)
	await run_to(8580)
	check(level.active_checkpoint == level.get_node("Checkpoint1") and level.get_node("UpgradeStation").nearby, "First checkpoint and station")
	await shaft(9890)
	await jump_at(10600)
	await jump_at(11500)
	await jump_at(12900, true, true)
	await slide_at(13845)
	await jump_at(14220, true)
	await climb()
	await jump_at(15360)
	await jump_at(17440, true)
	await jump_at(18440, true)
	await jump_at(19590)
	await jump_at(20480, true, true)
	await jump_at(21940)
	await run_to(22600)
	check(level.active_checkpoint == level.get_node("Checkpoint2"), "Second checkpoint")
	await shaft(23988)
	await jump_at(24700)
	await jump_at(25600, true, true)
	await jump_at(26870)
	await slide_at(27620)
	await jump_at(28120, true)
	await climb()
	await jump_at(29140)
	await jump_at(30330, true)
	await jump_at(31430, true)
	await jump_at(32350, true, true)
	await jump_at(33340)
	await jump_at(34640)
	await jump_at(37050, true)
	await run_to(38050)
	Input.action_release("move_right")
	check(p.is_on_floor() and p.position.x >= 37300, "Reached arena")
	for enemy in get_nodes_in_group("respawn_enemy"):
		if enemy.position.x >= 37300:
			check(false, "Enemy in arena")
	print("Traversal seconds: ", (Engine.get_physics_frames() - start) / 60.0)
	Input.action_press("move_left")
	await ticks(175)
	Input.action_release("move_left")
	for i in 45:
		if p.is_ledge_hanging:
			break
		await ticks(1)
	check(p.is_ledge_hanging, "Catch arena edge from above")
	Input.action_press("slide")
	await ticks(2)
	Input.action_release("slide")
	# A drop next to a vertical face goes through the normal wall slide.
	for i in 210:
		if p.position.x < 30000:
			break
		await ticks(1)
	check(p.position.distance_to(level.active_checkpoint.position) < 2, "Drop returns to checkpoint two")
	check(get_nodes_in_group("respawn_enemy").size() == 10, "Patrols reset once")
	print("AREA 01 CHECK FAILURES: ", int(failed))
	quit(int(failed))
