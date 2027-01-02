extends SceneTree

var failures := 0
var wheel

func _initialize() -> void:
	call_deferred("run_checks")

func check(ok: bool, label: String) -> void:
	if ok:
		print("PASS ", label)
	else:
		failures += 1
		push_error(label)

func frames(count := 2) -> void:
	for i in count:
		await physics_frame
		await process_frame

func tab(held: bool) -> void:
	var key := InputEventKey.new()
	key.physical_keycode = KEY_TAB
	key.pressed = held
	Input.parse_input_event(key)
	Input.flush_buffered_events()
	await frames()

func point(offset: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = wheel.size * 0.5 + offset
	motion.global_position = motion.position
	root.push_input(motion, true)
	await frames()

func run_checks() -> void:
	var level = load("res://scenes/rifle_test.tscn").instantiate()
	root.add_child(level)
	var player = level.get_node("Player")
	var gun = player.get_node("GunCombat")
	var sword = player.get_node("SwordCombat")
	wheel = gun.wheel
	await frames(5)
	Input.action_press("attack")
	await frames()
	Input.action_release("attack")
	check(sword.attacking, "Sword works before Tab")
	await tab(true)
	check(wheel.visible and not sword.attacking and not sword.active, "Tab opens and cancels sword")
	for action in ["move_right", "attack", "switch_weapon", "super_dash"]:
		Input.action_press(action)
	await point(Vector2(112, 65))
	check(player.velocity.x > 0 and not player.is_super_charging, "Movement works but charge blocked")
	check(wheel.visible and gun.weapon == gun.Weapon.PISTOL and not sword.attacking and wheel.current == 1, "Pistol equipped immediately while holding Tab")
	Input.action_press("jump")
	await frames(4)
	Input.action_release("jump")
	Input.action_press("super_down")
	await frames()
	Input.action_release("super_down")
	check(not player.is_on_floor() and not player.is_slamming, "Jump works but slam blocked")
	for action in ["move_right", "attack", "switch_weapon", "super_dash"]:
		Input.action_release(action)
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://wheel_preview.png")
	Input.action_press("shoot")
	await frames()
	check(gun.shots_fired == 0 and not gun.try_shoot() and gun.pistol.ammo == 12, "Pistol fire blocked")
	await point(Vector2(-112, 65))
	check(wheel.visible and gun.is_rifle and gun.ammo_label.text.begins_with("RIFLE"), "Same Tab hold switches to rifle and updates HUD")
	await point(Vector2.ZERO)
	check(gun.shots_fired == 0 and wheel.hovered == -1, "Rifle fire blocked and center neutral")
	Input.action_release("shoot")
	await tab(false)
	check(not wheel.visible and gun.is_rifle, "Release closes and keeps rifle")
	await tab(true)
	check(gun.is_rifle, "Opening alone keeps current weapon")
	await point(Vector2.UP * 120)
	check(wheel.visible and not gun.equipped, "Top equips sword before release")
	await tab(false)
	check(not gun.equipped, "Top equips sword")
	Input.action_press("switch_weapon")
	await frames()
	Input.action_release("switch_weapon")
	check(gun.weapon == gun.Weapon.PISTOL and gun.try_shoot(), "X and shooting work after close")
	print("WEAPON WHEEL CHECK FAILURES: ", failures)
	quit(0 if failures == 0 else 1)
