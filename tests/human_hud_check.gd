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
	check(health.current_health == 100 and hud.hearts.size() == 5, "Initial full health and five hearts")
	await key(KEY_H)
	check(health.current_health == 85 and hud.hearts[4].fill_amount == 0.5 and hud.hearts[4].shake_remaining > 0 and hud.hearts[0].shake_remaining == 0, "H damage shows half heart and shakes damaged heart only")
	await key(KEY_J)
	check(health.current_health == 100, "J heals with upper clamp")
	health.take_damage(1000)
	health.take_damage(1)
	check(health.current_health == 0 and depletion_count == 1 and hud.hearts[0].fill_amount == 0, "Zero clamp, empty HUD, one depletion signal")
	health.take_damage(-10)
	health.heal(-10)
	check(health.current_health == 0, "Negative amounts ignored")
	await key(KEY_K)
	check(health.current_health == 0 and p.is_dead, "K cannot skip death")
	for i in range(ceilf((p.respawn_delay + p.invulnerability_time) * Engine.physics_ticks_per_second) + 3):
		await physics_frame
	check(health.current_health == 100 and hud.hearts[4].fill_amount == 1, "Respawn restores five full hearts")
	health.take_damage(10)
	await key(KEY_K)
	check(health.current_health == 100, "K resets health")
	health.take_damage(50)
	check(hud.hearts[0].fill_color == hud.medium_color and hud.hearts[2].fill_amount == 0.5, "Medium orange and half heart")
	health.take_damage(40)
	check(hud.hearts[0].blink and not hud.hearts[1].blink and hud.hearts[0].fill_amount == 0.5, "Last half heart blinks, empty outlines stay")
	health.reset_health()
	check(not hud.hearts[0].blink, "Healing stops blink")
	check(hud.get_node("Root/Panel").position == Vector2(24, 16), "Top-left small margin")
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
	check(hud.visible and hud.value_label.text == "65 / 100", "HUD shows current value when restored")
	check(p.body_shape.shape.size == Vector2(32, 56), "Player collision unchanged")
	if DisplayServer.get_name() != "headless":
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://human_hud_preview.png")
	print("HUMAN HUD CHECK FAILURES: ", failures)
	quit(0 if failures == 0 else 1)
