extends SceneTree

var failures := 0
var boss
var p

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

func wait_state(state: int, frames := 320) -> void:
	for i in frames:
		if boss.state == state:
			return
		await ticks(1)
	check(false, "Timed out waiting for " + str(state))

func preview(label: String) -> void:
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://boss_" + label + ".png")

func enter() -> void:
	Input.action_press("move_right")
	await ticks(42)
	Input.action_release("move_right")
	await ticks(9)
	check(boss.active() and not boss.get_node("Gate/Shape").disabled and boss.display.visible, "Gate closes and bar appears")

func run() -> void:
	var level = load("res://scenes/boss_test.tscn").instantiate()
	root.add_child(level)
	p = level.get_node("Player")
	boss = level.get_node("TerminusBoss")
	var hp = p.get_node("Health")
	var gun = p.get_node("GunCombat")
	var wallet = p.get_node("WeaponUpgrades")
	await ticks(6)
	boss.take_damage(99999)
	check(not boss.active() and boss.health.current_health == boss.max_health, "Safe start outside trigger")
	await enter()
	await preview("charge")
	Input.action_press("move_left")
	await ticks(62)
	Input.action_release("move_left")
	check(p.position.x >= 37339 and p.position.x < 37344, "Physical gate blocks retreat at " + str(p.position))
	await wait_state(boss.State.RECOVERY)
	check(hp.current_health == 100 - boss.charge_damage, "Charge hits once")
	p.position.x = 38100
	await wait_state(boss.State.WARNING)
	check(boss.attack == 1 and boss.bolts.is_empty(), "Burst telegraph precedes shots")
	await preview("burst")
	await wait_state(boss.State.BURST)
	await ticks(34)
	check(boss.bolts.size() > 0, "Burst emits projectiles")
	await wait_state(boss.State.RECOVERY)
	check(hp.current_health == 100 - boss.charge_damage - boss.shot_count * boss.shot_damage, "Projectiles hit and expire")
	await wait_state(boss.State.WARNING)
	check(boss.attack == 2, "Slam warning")
	await wait_state(boss.State.SLAM)
	await ticks(23)
	await preview("slam")
	var before: float = hp.current_health
	await wait_state(boss.State.RECOVERY)
	check(hp.current_health == before - boss.slam_damage, "Impact damages at landing")
	boss.take_damage(100000)
	check(boss.health.current_health > 0, "Single hit capped")
	while boss.health.current_health > boss.max_health * 0.5:
		boss.take_damage(boss.health.current_health - boss.max_health * 0.5)
	check(not boss.phase_two, "Exactly half still phase one")
	boss.take_damage(1)
	var clock: float = boss.elapsed
	await ticks(6)
	check(boss.phase_two and boss.elapsed - clock > 0.11, "Phase two faster under half")
	await wait_state(boss.State.BURST)
	await ticks(3)
	p.take_damage(999)
	await ticks(3)
	check(p.is_dead and not boss.active() and boss.bolts.is_empty() and not boss.display.visible, "Death clears active burst and HUD")
	check(boss.health.current_health == boss.max_health and not boss.phase_two and boss.get_node("Gate/Shape").disabled, "Health, phase and gate reset")
	await ticks(100)
	check(not p.is_dead and p.position.x < 37480, "Retry spawn")
	await enter()
	# Hold the first warning while exercising real weapon hit detection.
	boss.duration = 20
	p.position.x = boss.body.global_position.x - 106
	p.facing_direction = 1
	await ticks(3)
	Input.action_press("attack")
	await ticks(2)
	Input.action_release("attack")
	await ticks(26)
	check(boss.health.current_health == boss.max_health - 15, "Sword damages boss")
	for weapon in [gun.Weapon.PISTOL, gun.Weapon.RIFLE]:
		before = boss.health.current_health
		gun.equip_weapon(weapon)
		gun.aim = Vector2.RIGHT
		gun.try_shoot()
		await ticks(9)
		check(boss.health.current_health == before - (gun.rifle_damage if gun.is_rifle else gun.damage), "Gun hit " + str(weapon))
	before = boss.health.current_health
	p.position.x = boss.body.global_position.x - 240
	Input.action_press("super_dash")
	await ticks(55)
	Input.action_release("super_dash")
	await ticks(26)
	check(boss.health.current_health == before - p.super_dash_damage, "Super Dash hits once")
	before = boss.health.current_health
	p.position = boss.body.global_position + Vector2(-35,-205)
	p.velocity = Vector2.ZERO
	await ticks(3)
	Input.action_press("super_down")
	await ticks(2)
	Input.action_release("super_down")
	await ticks(18)
	check(boss.health.current_health < before and boss.health.current_health > 0, "Super Down damages without executing")
	var initial: Vector2i = wallet.resources
	# Finish through the same bullet path used during play.
	p.position.x = boss.body.global_position.x - 130
	for i in 11:
		if boss.complete:
			break
		boss.take_damage(100000 if boss.health.current_health > boss.max_health * boss.max_hit_fraction else boss.health.current_health - 1)
		if boss.health.current_health <= 1:
			break
	gun.aim = Vector2.RIGHT
	gun.try_shoot()
	await ticks(4)
	check(paused and boss.complete and boss.display.visible and boss.get_node("Gate/Shape").disabled, "Area complete opens gate")
	await preview("victory")
	var esc := InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.pressed = true
	root.push_input(esc, true)
	await ticks(2)
	check(not paused and not boss.display.visible, "Esc closes victory and resumes play")
	var reward := Vector2i(boss.reward_metal, boss.reward_electronics)
	p.respawn()
	await ticks(5)
	boss.take_damage(100000)
	check(wallet.resources == initial + reward and boss.complete, "Reward once across respawn")
	print("BOSS CHECK FAILURES: ", failures)
	quit(0 if failures == 0 else 1)
