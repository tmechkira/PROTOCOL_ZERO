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
	await frames(3)
	await directional_checks(level)
	await mouse_checks()
	print("SWORD CHECK FAILURES: ", failures)
	quit(0 if failures == 0 else 1)

func click(pressed: bool, offset := Vector2.ZERO) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = root.get_final_transform() * p.get_global_transform_with_canvas() * (offset if offset != Vector2.ZERO else Vector2(sword.mouse_side() * 100,0))
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func slash(offset: Vector2) -> void:
	click(true, offset)
	await frames(2)
	click(false, offset)
	await frames(6)

func preview(axis: String) -> void:
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://slash_" + axis + ".png")

func directional_checks(level: Node) -> void:
	var above = level.get_node("OverheadTarget")
	var below = level.get_node("DropTarget")
	var behind = level.get_node("ImmuneDummy")
	var old: Vector2 = behind.position
	var start: int = enemy.hits_received
	p.position = Vector2(720,540)
	p.velocity = Vector2.ZERO
	p.facing_direction = 1
	enemy.position = p.position + Vector2(60,0)
	behind.position = p.position - Vector2(60,0)
	enemy.velocity = Vector2.ZERO
	await frames(3)
	await slash(Vector2(120,10))
	check(sword.strike_axis == Vector2.RIGHT and enemy.hits_received == start+1 and above.hits_received == 0 and behind.hits_received == 0, "Forward swing only hits front")
	await preview("forward")
	await slash(Vector2(-5,-150))
	check(sword.queued and sword.queued_axis == Vector2.UP, "Buffer stores up direction")
	await frames(18)
	check(sword.strike_axis == Vector2.UP and above.total_damage == 20 and sword.hitbox.position.y < 0, "Overhead combo hits above for 20")
	await preview("up")
	await slash(Vector2(-160,12))
	await frames(18)
	check(sword.strike_axis == Vector2.LEFT and behind.total_damage == 30 and behind.velocity.x < 0, "Back swing hits behind for 30")
	check(above.hits_received == 1 and enemy.hits_received == start+1, "Combo hits each intended target only once")
	await preview("back")
	await frames(34)
	await slash(Vector2(8,180))
	check(sword.strike_axis == Vector2.RIGHT and not p.is_slamming, "No downward strike on floor")
	await frames(30)
	p.position = Vector2(954,446)
	p.velocity = Vector2.ZERO
	await frames(2)
	await slash(Vector2(0,120))
	check(sword.strike_axis == Vector2.DOWN and sword.air_swing and not p.is_slamming, "Mouse down alone is an air cut")
	check(below.total_damage == 18 and below.hits_received == 1 and sword.hit_stop_remaining > 0, "Down hit deals 18 with hit stop")
	await preview("down")
	await frames(40)
	behind.position = old
	behind.velocity = Vector2.ZERO
	sword.reset_combat()

func mouse_checks() -> void:
	var gun = p.get_node("GunCombat")
	p.position = Vector2(600,540)
	p.velocity = Vector2.ZERO
	await frames(4)
	var side: float = sword.mouse_side()
	enemy.position = p.position + Vector2(side * 50,0)
	enemy.velocity = Vector2.ZERO
	enemy.health.reset_health()
	await frames(3)
	var start: float = enemy.total_damage
	click(true)
	await frames(3)
	click(false)
	await frames(8)
	check(enemy.total_damage == start + 15 and gun.shots_fired == 0, "LMB tap hits once, no bullet")
	click(true)
	await frames(2)
	click(false)
	await frames(18)
	check(sword.combo_index == 2 and not sword.charged, "LMB tap buffers combo")
	await frames(44)
	start = enemy.total_damage
	enemy.position = p.position + Vector2(side * 98,0)
	enemy.velocity = Vector2.ZERO
	await frames(3)
	click(true)
	await frames(ceili(sword.charge_time * 60) + 8)
	check(sword.charging and sword.charge_elapsed == sword.charge_time and enemy.total_damage == start, "Full charge waits for release")
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://sword_ready.png")
	click(false)
	await frames(7)
	check(sword.charged and enemy.total_damage == start + 60 and enemy.velocity.x * side > 200, "Charged hit extends reach and knockback")
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://sword_strike.png")
	await frames(36)
	check(enemy.total_damage == start + 60 and not sword.attacking and not sword.charging, "No second hit or leftover charge")
	click(true)
	await frames(14)
	Input.action_press("weapon_wheel")
	await frames(2)
	click(false)
	Input.action_release("weapon_wheel")
	await frames(3)
	check(not sword.charging and not sword.attacking and sword.cells == sword.cell_capacity - 1, "Wheel cancels charge without spending a second cell")
	click(true)
	await frames(14)
	gun.equip_weapon(gun.Weapon.PISTOL)
	await frames(4)
	check(not sword.charging and sword.cells == sword.cell_capacity - 1 and gun.shots_fired == 0, "Switching during charge does not fire")
	click(false)
	await frames(3)
	click(true)
	await frames(2)
	click(false)
	check(gun.shots_fired == 1 and not sword.attacking, "Fresh click fires equipped gun only")
	await frames(4)
	gun.equip_weapon(gun.Weapon.SWORD)
	p.position.y -= 160
	await frames(3)
	Input.action_press("combat_down")
	click(true)
	await frames(2)
	click(false)
	Input.action_release("combat_down")
	check(p.is_slamming and not sword.charging, "Down and click in air triggers slam")
	await frames(25)
	click(true)
	await frames(8)
	p.take_damage(1000)
	click(false)
	check(p.is_dead and not sword.charging and not sword.attacking, "Death clears charge")
