extends SceneTree

var failures := 0

func _initialize() -> void:
	call_deferred("run_checks")

func ticks(count: int) -> void:
	for i in range(count):
		await physics_frame

func tap(action: String) -> void:
	Input.action_press(action)
	await physics_frame
	Input.action_release(action)
	await physics_frame

func check(ok: bool, label: String) -> void:
	if ok:
		print("PASS ", label)
	else:
		failures += 1
		push_error(label)

func run_checks() -> void:
	var level = load("res://scenes/rifle_test.tscn").instantiate()
	root.add_child(level)
	var player = level.get_node("Player")
	var gun = player.get_node("GunCombat")
	var target = level.get_node("VulnerableDummy")
	await ticks(5)
	check(not gun.equipped, "Start with sword")
	await tap("switch_weapon")
	gun.aim = Vector2.UP
	check(gun.try_shoot() and gun.pistol.ammo == 11 and gun.reload_time == 1.1, "Pistol retains original settings")
	await tap("switch_weapon")
	check(gun.is_rifle and gun.ammo_label.text.begins_with("RIFLE  30 / 30"), "Rifle selected with full HUD")
	var velocity: Vector2 = player.velocity
	gun.aim = Vector2.RIGHT
	check(gun.try_shoot() and player.velocity == velocity and gun.flash_remaining > 0, "Independent cooldown and visual recoil")
	check(gun.spread == gun.rifle_spread_per_shot, "Spread starts after accurate first shot")
	await ticks(15)
	check(target.hits_received == 1 and target.total_damage == 7, "Rifle hits once for 7")
	await tap("reload")
	check(gun.rifle.reload_remaining > 0 and not gun.try_shoot(), "Reload prevents fire")
	await tap("switch_weapon")
	check(not gun.equipped and gun.rifle.reload_remaining == 0, "Sword cancels reload")
	await tap("switch_weapon")
	check(gun.pistol.ammo == 11 and gun.ammo_label.text.begins_with("PISTOL  11 / 12"), "Pistol magazine retained")
	await tap("switch_weapon")
	check(gun.rifle.ammo == 29 and gun.spread == 0, "Rifle magazine retained")
	Input.action_press("shoot")
	await ticks(6)
	check(gun.rifle.ammo == 28, "Only one bullet during first six ticks")
	await ticks(1)
	check(gun.rifle.ammo == 27 and gun.spread > gun.rifle_spread_per_shot, "Second shot after 0.1 s with increasing spread")
	await ticks(53)
	check(gun.rifle.ammo == 19 and gun.spread == gun.rifle_max_spread, "10 shots in one second and spread capped")
	Input.action_release("shoot")
	await ticks(30)
	check(gun.spread == 0, "Release restores accuracy")
	Input.action_press("shoot")
	await ticks(125)
	Input.action_release("shoot")
	check(gun.rifle.ammo == 0 and not gun.try_shoot(), "Empty rifle stops firing")
	await tap("reload")
	check(gun.rifle.reload_remaining == 1.8 and "RELOADING" in gun.ammo_label.text, "Rifle HUD shows 1.8 second reload")
	await ticks(107)
	check(gun.rifle.ammo == 0, "No early refill")
	await ticks(1)
	check(gun.rifle.ammo == 30 and gun.pistol.ammo == 11, "Only rifle refills at 108 ticks")
	player.position.x = 50
	await ticks(2)
	gun.aim = Vector2.LEFT
	var index: int = level.get_child_count()
	check(gun.try_shoot() and level.get_child(index).spent, "Near wall stops rifle bullet before muzzle")
	await ticks(3)
	print("RIFLE CHECK FAILURES: ", failures)
	quit(0 if failures == 0 else 1)
