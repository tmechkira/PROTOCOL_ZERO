extends SceneTree

var failures := 0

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
		push_error(label)

func run() -> void:
	var level = load("res://scenes/death_test.tscn").instantiate()
	var second = load("res://scenes/checkpoint.tscn").instantiate()
	second.position = Vector2(595, 540)
	level.add_child(second)
	root.add_child(level)
	var p = level.get_node("Player")
	var gun = p.get_node("GunCombat")
	var sword = p.get_node("SwordCombat")
	var health = p.get_node("Health")
	var visual = p.get_node("Visual")
	var hud = p.get_node("HumanHUD")
	var bot = level.get_node("GroundRobot")
	var checkpoint = level.get_node("Checkpoint")
	var start: Vector2 = p.position
	var spawn: Vector2 = bot.position
	await ticks(4)
	check(p.checkpoint_position == start and not checkpoint.active, "Start is default checkpoint")
	p.position = checkpoint.position
	await ticks(5)
	check(checkpoint.active and p.checkpoint_position == checkpoint.position, "Touch activates checkpoint")
	p.position = second.position
	await ticks(4)
	check(second.active and not checkpoint.active and p.checkpoint_position == second.position, "Second beacon replaces the first")
	p.position = checkpoint.position
	await ticks(4)
	check(checkpoint.active and not second.active and p.checkpoint_position == checkpoint.position, "Last beacon wins when backtracking")
	p.position = bot.position - Vector2(50, 4)
	health.take_damage(90)
	gun.equip_weapon(gun.Weapon.RIFLE)
	gun.pistol.ammo = 3
	gun.rifle.ammo = 2
	gun.start_reload()
	for i in 100:
		if p.is_dead:
			break
		await physics_frame
	check(p.is_dead and health.current_health == 0 and visual.animation == &"death", "Robot causes depletion and death animation")
	check(hud.hearts[0].fill_amount == 0 and hud.value_label.text == "0 / 100", "HUD shows empty health")
	var at: Vector2 = p.position
	var actions := ["jump","move_left","dash","attack","shoot","reload","switch_weapon","weapon_wheel","super_dash"]
	for action in actions:
		Input.action_press(action)
	await ticks(30)
	check(p.is_dead and absf(p.position.x - at.x) < 0.1 and not p.is_dashing and not p.is_super_charging, "Movement and charge disabled while dead")
	check(not gun.wheel.visible and not gun.try_shoot() and not sword.attacking and gun.shots_fired == 0, "No weapon input while dead")
	for action in actions:
		Input.action_release(action)
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://death_preview.png")
	await ticks(56)
	check(p.is_dead, "No early respawn")
	await ticks(8)
	check(not p.is_dead and p.position.distance_to(checkpoint.position) < 1 and health.current_health == health.max_health, "Full health at last checkpoint")
	check(hud.hearts[4].fill_amount == 1 and hud.value_label.text == "100 / 100", "HUD full after respawn")
	check(not gun.equipped and gun.pistol.ammo == 12 and gun.rifle.ammo == 30 and gun.rifle.reload_remaining == 0, "Sword equipped, both magazines restored")
	check(not is_instance_valid(bot), "Previous robot replaced")
	bot = level.get_node("GroundRobot")
	check(bot.player == p and bot.position.distance_to(spawn) < 10 and bot.health.current_health == 100 and bot.state == bot.State.PATROL, "Robot resets to patrol at spawn")
	p.take_damage(20)
	health.take_damage(5)
	check(health.current_health == 100 and health.invulnerable, "Damage blocked during protection")
	var blink := false
	for i in 16:
		await physics_frame
		visual.update_visual()
		if visual.modulate.a < 1:
			blink = true
	check(blink, "Player blinks")
	await ticks(108)
	p.take_damage(15)
	check(not health.invulnerable and health.current_health == 85 and visual.modulate.a == 1, "Protection expires")
	bot.take_damage(200)
	await ticks(28)
	check(not level.has_node("GroundRobot"), "Robot removed after defeat")
	p.jumps_used = 2
	p.dashes_used = 2
	p.position.y = level.respawn_y + 80
	await ticks(4)
	check(p.position.distance_to(checkpoint.position) < 1 and health.current_health == 100 and p.jumps_used == 0 and p.dashes_used == 0, "Fall resets movement and health at checkpoint")
	check(level.has_node("GroundRobot") and level.get_node("GroundRobot/Health").current_health == 100, "Defeated robot restored")
	p.respawn_delay = 0.2
	p.invulnerability_time = 0.0
	await ticks(122)
	sword.begin_swing()
	health.take_damage(100)
	check(p.is_dead and not sword.attacking and not sword.active, "Death cancels sword")
	await ticks(15)
	check(not p.is_dead and not health.invulnerable and p.position.distance_to(checkpoint.position) < 1, "Custom delay and zero protection")
	print("DEATH CHECK FAILURES: ", failures)
	quit(0 if failures == 0 else 1)
