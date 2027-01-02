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
	var level = load("res://scenes/super_dash_test.tscn").instantiate()
	root.add_child(level)
	var p = level.get_node("Player")
	var gun = p.get_node("GunCombat")
	var sword = p.get_node("SwordCombat")
	var full := ceili(p.super_dash_charge_time * 60) + 2
	await ticks(4)
	for action in ["move_left", "move_right", "jump", "dash", "slide", "crouch", "climb", "super_down", "attack", "shoot", "precision_aim", "reload", "switch_weapon", "weapon_wheel", "upgrade_weapon"]:
		p.respawn()
		await ticks(3)
		if action in ["precision_aim", "reload"]:
			gun.equip_weapon(gun.Weapon.PISTOL)
			gun.pistol.ammo -= 1
		Input.action_press("super_dash")
		await ticks(full)
		check(p.is_super_charging and p.super_charge_elapsed >= p.super_dash_charge_time and not p.has_node("ChargeBar"), "Ready without meter before " + action)
		Input.action_press(action)
		await ticks(2)
		check(not p.is_super_charging and not p.is_super_dashing and p.super_charge_elapsed == 0, action + " cancels full charge")
		match action:
			"jump": check(p.velocity.y < 0, "Jump still works")
			"dash": check(p.is_dashing, "Normal dash still works")
			"shoot": check(sword.charging, "Click begins sword charge")
			"attack": check(sword.attacking, "F strikes immediately")
			"reload": check(gun.state.reload_remaining > 0, "Reload starts")
			"precision_aim": check(gun.is_focusing(), "Focus starts")
		Input.action_release(action)
		await ticks(4)
		check(not p.is_super_charging, "Held E stays cancelled")
		Input.action_release("super_dash")
		await ticks(2)
		check(not p.is_super_dashing and not p.super_hitbox.active and p.super_cooldown_remaining == 0, "No dash on release")
	p.respawn()
	await ticks(4)
	gun.equip_weapon(gun.Weapon.RIFLE)
	Input.action_press("super_dash")
	await ticks(8)
	Input.action_press("shoot")
	await ticks(2)
	check(not p.is_super_charging and gun.shots_fired == 1, "Gun interrupts partial charge and fires")
	Input.action_release("shoot")
	Input.action_release("super_dash")
	await ticks(3)
	Input.action_press("super_dash")
	await ticks(full)
	Input.action_release("super_dash")
	Input.action_press("jump")
	await ticks(2)
	check(not p.is_super_dashing and p.velocity.y < 0, "Jump wins on E release tick")
	Input.action_release("jump")
	p.respawn()
	await ticks(4)
	Input.action_press("move_right")
	await ticks(3)
	Input.action_press("super_dash")
	await ticks(6)
	Input.action_release("move_right")
	await ticks(full)
	check(p.is_super_charging, "Movement held before E does not cancel")
	p.facing_direction = 1
	p.mouse_active = false
	Input.action_release("super_dash")
	await ticks(2)
	check(p.is_super_dashing, "Fresh uninterrupted charge still dashes")
	await ticks(25)
	check(level.get_node("VulnerableDummy").hits_received == 1 and level.get_node("ImmuneDummy").hits_received == 0, "Damage filters intact")
	print("SUPER DASH CHECK FAILURES: ", failures)
	quit(int(failures != 0))
