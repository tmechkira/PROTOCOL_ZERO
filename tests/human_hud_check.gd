extends SceneTree

var failures := 0
var depletion_count := 0

func _initialize() -> void:
	call_deferred("run_checks")

func check(ok: bool, label: String) -> void:
	if ok:
		print("PASS ", label)
	else:
		failures += 1
		push_error(label)

func key(code: int) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = true
	Input.parse_input_event(event)
	await process_frame
	event = InputEventKey.new()
	event.physical_keycode = code
	Input.parse_input_event(event)
	await process_frame

func run_checks() -> void:
	var level = load("res://scenes/test_level.tscn").instantiate()
	root.add_child(level)
	await physics_frame
	await process_frame
	var p = level.get_node("Player")
	var health = p.get_node("Health")
	var hud = p.get_node("HumanHUD")
	health.depleted.connect(func(): depletion_count += 1)
	var d = hud.display
	check(health.current_health == 100 and d.hp == 1 and d.energy == 1, "Full vitals")
	await key(KEY_H)
	check(health.current_health == 85 and is_equal_approx(d.hp,0.85) and d.flash < 0 and d.trail > d.hp, "Damage trail")
	await key(KEY_J)
	check(health.current_health == 100 and d.flash > 0, "J heals with upper clamp")
	health.take_damage(1000)
	health.take_damage(1)
	check(health.current_health == 0 and depletion_count == 1 and d.hp == 0, "Zero clamp, empty HUD, one depletion signal")
	health.take_damage(-10)
	health.heal(-10)
	check(health.current_health == 0, "Negative amounts ignored")
	await key(KEY_K)
	check(health.current_health == 0 and p.is_dead, "K cannot skip death")
	for i in range(ceilf((p.respawn_delay + p.invulnerability_time) * Engine.physics_ticks_per_second) + 3):
		await physics_frame
	check(health.current_health == 100 and d.hp == 1, "Respawn restores health")
	health.take_damage(10)
	await key(KEY_K)
	check(health.current_health == 100, "K resets health")
	health.take_damage(50)
	check(d.hp == 0.5 and not d.low(), "Half health")
	health.take_damage(40)
	check(d.low(), "Low health pulse")
	health.reset_health()
	check(not d.low(), "Healing stops blink")
	check(d.position == Vector2(16, 14), "Top-left small margin")
	level.health_test_controls = false
	await key(KEY_H)
	check(health.current_health == 100, "Test shortcuts can be disabled")
	var other = load("res://scripts/health.gd").new()
	other.max_health = 240
	root.add_child(other)
	health.take_damage(35)
	check(other.current_health == 240 and health.current_health == 65, "Independent health instances")
	hud.set_controlled(false)
	check(not hud.visible, "HUD can hide when human is not controlled")
	hud.set_controlled(true)
	check(hud.visible and is_equal_approx(d.hp,0.65), "HUD shows current value when restored")
	check(p.body_shape.shape.size == Vector2(32, 56), "Player collision unchanged")
	var sword = p.get_node("SwordCombat")
	var start = p.position
	p.position = level.get_node("Capsule1").position
	for i in 4:
		await physics_frame
	check(p.capsules == 1, "Collect capsule by walking")
	await key(KEY_V)
	check(p.capsules == 0 and health.current_health == 95, "V consumes one and heals 30")
	health.reset_health()
	p.collect_capsules(9)
	await key(KEY_V)
	check(p.capsules == 3, "Cap and full HP protection")
	p.position = level.get_node("Cell1").position
	for i in 4:
		await physics_frame
	check(level.has_node("Cell1"), "Full cells leave pickup")
	p.position = start
	for i in 4:
		await physics_frame
	for i in 4:
		await process_frame
		Input.action_press("shoot")
		for tick in 53:
			await physics_frame
		await process_frame
		Input.action_release("shoot")
		await physics_frame
		await physics_frame
		check(sword.attacking and sword.charged == (i < 3) and sword.cells == maxi(0, 2-i), "Charge limit %d" % i)
		for tick in 32:
			await physics_frame
	check(d.energy == 0, "Empty sword gauge")
	p.position = level.get_node("Cell1").position
	for i in 5:
		await physics_frame
	check(sword.cells == 1 and not level.has_node("Cell1") and d.shown_energy < d.energy, "Cell recovers one with animation")
	p.die()
	await key(KEY_V)
	p.respawn()
	check(p.capsules == 3 and sword.cells == 1, "No healing while dead or free refill on respawn")
	health.invulnerable = false
	health.max_health = 160
	health.reset_health()
	health.take_damage(40)
	check(d.hp == 0.75 and d.size.x == 290, "Fixed width upgraded health")
	var mech := Node.new()
	for part in ["Health", "Battery"]:
		var meter = load("res://scripts/health.gd").new()
		meter.name = part
		mech.add_child(meter)
	root.add_child(mech)
	p.controlled_mech = mech
	mech.get_node("Health").take_damage(50)
	mech.get_node("Battery").take_damage(75)
	await process_frame
	await process_frame
	check(d.mechanical and d.hp == 0.5 and d.energy == 0.25, "Live hull and battery")
	mech.queue_free()
	await process_frame
	await process_frame
	check(not d.mechanical and d.hp == 0.75 and d.sections == 3, "Return to human")
	for kind in d.SYMBOLS:
		d.set_indicator(kind,0.3)
	d.set_status(&"example", hud.get_node("Root/Resources/Ingot").texture)
	await process_frame
	check(d.indicators.size() == 4 and d.statuses.size() == 1, "Optional gauges and status icon")
	d.set_status(&"example", null)
	for kind in d.SYMBOLS:
		d.set_indicator(kind,0.0,false)
	d.set_indicator(&"oxygen",0.3)
	check(d.indicators.size() == 1, "Relevant oxygen")
	d.set_indicator(&"oxygen",1.0,false)
	check(d.indicators.is_empty(), "Secondary indicators hide")
	if DisplayServer.get_name() != "headless":
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://human_hud_preview.png")
	print("HUMAN HUD CHECK FAILURES: ", failures)
	quit(0 if failures == 0 else 1)
