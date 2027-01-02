extends SceneTree

var failures := 0

func _initialize() -> void:
	call_deferred("run")

func ticks(count: int) -> void:
	for i in count:
		await physics_frame

func click_at(point: Vector2) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = point
	for down in [true, false]:
		event.pressed = down
		root.push_input(event, true)
		await ticks(2)

func press_g() -> void:
	var key := InputEventKey.new()
	key.physical_keycode = KEY_G
	key.pressed = true
	Input.parse_input_event(key)
	Input.flush_buffered_events()
	await ticks(3)
	key.pressed = false
	Input.parse_input_event(key)
	Input.flush_buffered_events()
	await ticks(2)

func check(ok: bool, label: String) -> void:
	if ok:
		print("PASS ", label)
	else:
		failures += 1
		push_error(label)

func preview(file: String) -> void:
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://" + file + ".png")

func run() -> void:
	var level = load("res://scenes/loot_test.tscn").instantiate()
	root.add_child(level)
	var p = level.get_node("Player")
	var gun = p.get_node("GunCombat")
	var sword = p.get_node("SwordCombat")
	var u = p.get_node("WeaponUpgrades")
	var station = level.get_node("UpgradeStation")
	var hud = p.get_node("HumanHUD/Root/Resources")
	var bot = level.get_node("GroundRobot")
	await ticks(4)
	p.position = station.position + Vector2.UP * 28
	await press_g()
	check(station.nearby and u.resources == Vector2i.ZERO and u.levels[0] == 0, "No free upgrades")
	check(station.menu.visible and paused, "G opens station and pauses play")
	await preview("loot_empty")
	await click_at(station.menu.row(2).get_center())
	check(station.menu.selected == 2 and gun.weapon == 0, "Browse rifle without equipping")
	await click_at(station.menu.BUY.get_center())
	check(u.levels[2] == 0, "Empty stock blocks click purchase")
	await click_at(station.menu.CLOSE.get_center())
	check(not paused and not station.menu.visible, "Close station resumes play")
	for weapon in [gun.Weapon.SWORD, gun.Weapon.PISTOL, gun.Weapon.RIFLE]:
		bot = level.get_node("GroundRobot")
		p.position = bot.position - Vector2(90, 4)
		p.velocity = Vector2.ZERO
		await ticks(3)
		bot.take_damage(1000)
		bot.take_damage(1000)
		await ticks(27)
		check(level.has_node("RobotLoot") and u.resources == Vector2i.ZERO, "Loot stays until player reaches it")
		if weapon == gun.Weapon.SWORD:
			await preview("loot_drop")
		Input.action_press("move_right")
		await ticks(22)
		Input.action_release("move_right")
		await ticks(10)
		check(u.resources == Vector2i(6, 3) and not level.has_node("RobotLoot"), "Walking collects both drops exactly once")
		check(hud.get_node("Metal").text.ends_with("6") and hud.get_node("Electronics").text.ends_with("3"), "Resource HUD updated")
		gun.equip_weapon(weapon)
		await press_g()
		check(u.levels[weapon] == 0 and u.resources == Vector2i(6, 3), "G out of range does nothing")
		p.position = station.position + Vector2.UP * 28
		await ticks(4)
		Input.action_press("weapon_wheel")
		await ticks(2)
		await press_g()
		Input.action_release("weapon_wheel")
		await ticks(2)
		check(u.levels[weapon] == 0, "No upgrade through wheel")
		await press_g()
		check(paused and station.menu.selected == weapon and u.resources == Vector2i(6,3), "Opening selects equipped weapon without spending")
		await click_at(station.menu.BUY.get_center())
		check(u.levels[weapon] == 1 and u.resources == Vector2i(4, 2), "One click buys exactly one tier")
		if weapon == gun.Weapon.SWORD:
			await preview("loot_station")
		await press_g()
		await press_g()
		check(u.levels[weapon] == 3 and u.resources == Vector2i.ZERO, "All three tiers bought for " + gun.Weapon.keys()[weapon])
		station.menu.close()
		p.position.y = level.respawn_y + 100
		await ticks(4)
		check(u.levels[weapon] == 3 and level.has_node("GroundRobot"), "Upgrade survives respawn")
	check(sword.combo_damage == Vector3(24, 29, 39) and sword.air_damage == 27 and sword.charged_damage == 69, "Ground, air and charged sword bonuses")
	check(gun.damage == 18 and gun.rifle_damage == 7 and gun.magazine_size == 12, "Only pistol damage increased")
	check(gun.rifle.ammo == 45 and gun.rifle_magazine_size == 45, "Rifle capacity survives reset")
	u.collect(Vector2i(8, 4))
	for weapon in [gun.Weapon.SWORD, gun.Weapon.PISTOL, gun.Weapon.RIFLE]:
		gun.equip_weapon(weapon)
		await press_g()
		await press_g()
		station.menu.close()
		check(u.levels[weapon] == 3 and u.resources == Vector2i(8, 4), "No cost beyond cap")
	bot = level.get_node("GroundRobot")
	p.position = bot.position - Vector2(50, 4)
	gun.equip_weapon(gun.Weapon.SWORD)
	await ticks(3)
	Input.action_press("attack")
	await ticks(2)
	Input.action_release("attack")
	await ticks(7)
	check(bot.health.current_health == 76, "Upgraded sword deals 24")
	gun.equip_weapon(gun.Weapon.PISTOL)
	gun.aim = Vector2.RIGHT
	gun.try_shoot()
	await ticks(6)
	check(bot.health.current_health == 58, "Upgraded pistol deals 18")
	gun.equip_weapon(gun.Weapon.RIFLE)
	gun.rifle.ammo = 1
	gun.start_reload()
	await ticks(110)
	check(gun.rifle.ammo == 45 and "45 / 45" in gun.ammo_label.text, "Rifle reload and ammo HUD use upgraded size")
	print("LOOT CHECK FAILURES: ", failures)
	quit(0 if failures == 0 else 1)
