extends SceneTree

var failures := 0
var p
var sword
var enemy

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

func attack() -> void:
	Input.action_press("attack")
	await frames(1)
	Input.action_release("attack")

func run_checks() -> void:
	var level = load("res://scenes/sword_test.tscn").instantiate()
	root.add_child(level)
	p = level.get_node("Player")
	sword = p.get_node("SwordCombat")
	enemy = level.get_node("VulnerableDummy")
	await frames(5)
	p.position = Vector2(250, 540)
	p.velocity = Vector2.ZERO
	await frames(3)
	check(enemy.hits_received == 0 and not sword.active, "No idle hitbox damage")
	await attack()
	check(enemy.hits_received == 0 and sword.combo_index == 1 and not sword.active, "First strike windup")
	await frames(6)
	check(enemy.hits_received == 1 and enemy.total_damage == 15, "First swing damage once")
	sword.scan_hits()
	sword.scan_hits()
	check(enemy.hits_received == 1, "Repeated overlap queries do not repeat swing damage")
	check(enemy.visual.color == Color.WHITE and enemy.velocity.x > 0 and sword.hit_stop_remaining > 0, "Flash, knockback and hit stop")
	var at: Vector2 = p.position
	await frames(1)
	check(p.position == at, "Player pauses during hit stop")
	await attack()
	await frames(24)
	check(sword.combo_index == 2, "Buffered second combo strike")
	# Keep the target within sword reach despite knockback.
	enemy.position = p.position + Vector2(45, 0)
	enemy.velocity = Vector2.ZERO
	await attack()
	await frames(24)
	check(sword.combo_index == 3, "Third combo strike")
	await frames(35)
	await attack()
	check(sword.combo_index == 1, "Combo resets after third strike / timeout")
	sword.reset_combat()
	p.position = Vector2(200, 150)
	p.velocity = Vector2.ZERO
	await frames(2)
	await attack()
	check(sword.air_swing and sword.air_used, "Air slash starts")
	await frames(25)
	await attack()
	check(not sword.attacking, "Second air slash blocked until landing")
	sword.reset_combat()
	p.position = Vector2(200, 350)
	p.velocity = Vector2.ZERO
	await frames(2)
	Input.action_press("combat_down")
	await attack()
	check(p.is_slamming and not sword.attacking, "Down plus attack prioritizes Super Down")
	Input.action_release("combat_down")
	await frames(30)
	check(not sword.air_used, "Landing restores air slash")
	p.reset_jump_state()
	p.position = Vector2(250, 540)
	p.velocity = Vector2.ZERO
	enemy.position = Vector2(300, 540)
	enemy.velocity = Vector2.ZERO
	await frames(4)
	var previous_hits: int = enemy.hits_received
	# Put an opaque world wall between the player and a target within range.
	var wall := StaticBody2D.new()
	var collision := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(8, 100)
	collision.shape = shape
	wall.add_child(collision)
	level.add_child(wall)
	wall.position = Vector2(276, 518)
	await frames(2)
	await attack()
	await frames(25)
	check(enemy.hits_received == previous_hits, "Sword cannot damage through wall")
	wall.queue_free()
	sword.reset_combat()
	check(not sword.active and not sword.attacking and sword.hit_stop_remaining == 0, "Respawn/cancel clears sword state")
	print("SWORD CHECK FAILURES: ", failures)
	quit(0 if failures == 0 else 1)
