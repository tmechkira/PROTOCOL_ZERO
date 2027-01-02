extends SceneTree

var failures := 0
var p
var gun
var pose

func _initialize() -> void:
	call_deferred("run")

func ticks(count: int) -> void:
	for i in count:
		await physics_frame
	await process_frame
	p.get_node("Visual").update_visual()

func check(ok: bool, label: String) -> void:
	if ok:
		print("PASS ", label)
	else:
		failures += 1
		push_error(label)

func point_at(offset: Vector2) -> void:
	# Synthetic mouse motion does not move the OS cursor in a headless run.
	gun.set_physics_process(false)
	gun.position.y = p.body_shape.position.y
	var point: Vector2 = gun.global_position + gun.pivot() + offset
	gun.aim = gun.direction_to_point(point)
	gun.queue_redraw()

func focus(enabled: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_RIGHT
	event.pressed = enabled
	event.position = root.get_mouse_position()
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func preview(label: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	var center := Vector2i(p.get_global_transform_with_canvas().origin)
	var capture := root.get_texture().get_image().get_region(Rect2i(center - Vector2i(80,65),Vector2i(160,130)))
	capture.resize(640,520,Image.INTERPOLATE_NEAREST)
	capture.save_png("user://pose_" + label + ".png")

func run() -> void:
	var level = load("res://scenes/field_test.tscn").instantiate()
	root.add_child(level)
	p = level.get_node("Player")
	gun = p.get_node("GunCombat")
	pose = p.get_node("GunPose")
	await ticks(6)
	gun.equip_weapon(gun.Weapon.PISTOL)
	point_at(Vector2(300,-85))
	await ticks(3)
	var still: float = gun.shot_spread()
	check(pose.visible and pose.head_pitch < 0 and gun.aim.x > 0.9, "Pistol tracks cursor above right")
	await preview("pistol")
	gun.equip_weapon(gun.Weapon.RIFLE)
	Input.action_press("move_right")
	await ticks(10)
	point_at(Vector2(-130,-47))
	await ticks(3)
	check(pose.leg_side > 0 and pose.upper_side < 0 and p.velocity.x > 0 and gun.aim.x < 0, "Move right and aim left")
	var walking: float = gun.shot_spread()
	await ticks(ceili(p.run_delay * Engine.physics_ticks_per_second))
	check(p.velocity.x == p.run_speed, "Holding movement reaches run speed")
	var running: float = gun.shot_spread()
	await preview("run")
	focus(true)
	await ticks(8)
	check(gun.is_focusing() and p.velocity.x == gun.walk_speed and gun.shots_fired == 0, "Right mouse walks and focuses without firing")
	var focused: float = gun.shot_spread()
	focus(false)
	check(still < walking and walking < running and focused < walking, "Accuracy order and focus bonus")
	Input.action_release("move_right")
	Input.action_press("move_left")
	await ticks(16)
	point_at(Vector2(210,45))
	await ticks(3)
	check(pose.leg_side < 0 and pose.upper_side > 0 and pose.head_pitch > 0, "Move left and look down right")
	await preview("back")
	Input.action_release("move_left")
	await ticks(10)
	Input.action_press("crouch")
	await ticks(4)
	check(gun.shot_spread() < still and p.is_low_profile, "Crouch steadier than idle")
	point_at(Vector2(235,0))
	await ticks(2)
	await preview("low")
	Input.action_release("crouch")
	Input.action_press("jump")
	await ticks(12)
	point_at(Vector2(5,-190))
	await ticks(3)
	check(gun.shot_spread() > running and gun.aim.y < -0.99, "Air spread highest and upward aim")
	await preview("up")
	Input.action_release("jump")
	await ticks(58)
	gun.set_physics_process(true)
	var health = p.get_node("Health")
	p.take_damage(20)
	gun.rifle.ammo = 4
	var key := InputEventKey.new()
	key.physical_keycode = KEY_R
	key.pressed = true
	Input.parse_input_event(key)
	Input.flush_buffered_events()
	await ticks(3)
	check(gun.state.reload_remaining > 0 and health.current_health == 80, "R reloads without healing")
	key.pressed = false
	Input.parse_input_event(key)
	gun.equip_weapon(gun.Weapon.SWORD)
	await ticks(3)
	check(not pose.visible and p.get_node("Visual").visible, "Sword restores full sprite")
	print("AIM CHECK FAILURES: ",failures)
	quit(int(failures != 0))
