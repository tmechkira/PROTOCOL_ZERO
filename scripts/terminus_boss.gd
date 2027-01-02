extends Node2D

enum State { WAITING, WARNING, CHARGE, BURST, SLAM, RECOVERY, DEFEATED }
const WIDTH := 1500.0
const IDLE := Vector2(1070, -65)
const ATTACKS := [State.CHARGE, State.BURST, State.SLAM]
const NAMES := ["GROUND CHARGE", "PROJECTILE BURST", "JUMP SLAM"]

@export var player: CharacterBody2D
@export var entrance_sign: Node2D
@export_range(1, 10000) var max_health := 820.0
@export_range(0.01, 0.49) var max_hit_fraction := 0.15
@export_range(1.05, 2.5) var phase_two_speed := 1.35
@export_range(0.1, 5) var recovery_time := 1.2
@export_range(90, 450) var trigger_x := 180.0
@export_group("Ground Charge")
@export_range(0.3, 4) var charge_warning := 1.1
@export_range(100, 2000) var charge_speed := 790.0
@export_range(1, 100) var charge_damage := 16.0
@export_group("Projectile Burst")
@export_range(0.3, 4) var burst_warning := 0.95
@export_range(1, 12) var shot_count := 4
@export_range(0.1, 1) var shot_interval := 0.24
@export_range(100, 1500) var shot_speed := 490.0
@export_range(1, 100) var shot_damage := 6.0
@export_range(2, 20) var shot_radius := 8.0
@export_group("Jump Slam")
@export_range(0.3, 4) var slam_warning := 0.85
@export_range(0.3, 3) var jump_duration := 0.86
@export_range(60, 440) var jump_height := 260.0
@export_range(40, 450) var slam_radius := 185.0
@export_range(10, 120) var slam_height := 44.0
@export_range(1, 100) var slam_damage := 22.0
@export_group("Reward")
@export_range(0, 999) var reward_metal := 20
@export_range(0, 999) var reward_electronics := 10

@onready var health = $Health
@onready var body = $Body
@onready var display = $HUD/Display
var camera
var state := State.WAITING
var attack := 0
var phase_two := false
var elapsed := 0.0
var duration := 0.0
var start_x := 0.0
var target_x := 0.0
var aim := Vector2.LEFT
var facing := -1.0
var charge_hit := false
var shots := 0
var bolts: Array[Vector2] = []
var flash := 0.0
var impact := 0.0
var complete := false
var old_limit: int
var old_zoom: Vector2

func _ready() -> void:
	health.max_health = max_health
	health.reset_health()
	display.hide()
	if not player:
		set_physics_process(false)
		return
	camera = player.get_node("Camera2D")
	health.depleted.connect(defeat)
	player.respawned.connect(reset_fight)
	player.get_node("Health").depleted.connect(reset_fight)

func active() -> bool:
	return state != State.WAITING and state != State.DEFEATED

func set_arena(locked: bool) -> void:
	$Gate/Shape.set_deferred("disabled", not locked)
	$Body/Shape.set_deferred("disabled", not locked)
	if entrance_sign:
		entrance_sign.visible = not locked and not complete
	if locked:
		old_limit = camera.limit_left
		old_zoom = camera.base_zoom
		camera.limit_left = int(global_position.x)
		camera.base_zoom = Vector2.ONE * 0.77
	else:
		camera.limit_left = old_limit
		camera.base_zoom = old_zoom
	camera.clear_shake()
	camera.reset_smoothing()
	camera.force_update_scroll()
	bolts.clear()
	impact = 0.0
	queue_redraw()

func _draw() -> void:
	if not active():
		return
	var hot := Color("ff6739")
	var bright := Color("ffe29b")
	draw_rect(Rect2(0,-1468,24,1468),Color("202435"))
	for i in 50:
		draw_line(Vector2(3,-i*24),Vector2(21,-i*24-12),hot,7)
	draw_rect(Rect2(22,-1468,3,1468),bright)
	draw_rect(Rect2(body.position.x-66,-4,132,6),Color("100e23ae"))
	if state == State.WARNING:
		var pulse := 0.19 + 0.12 * sin(elapsed * 27)
		if attack == 0:
			var left := minf(start_x,target_x) - 70
			var width := absf(start_x-target_x) + 140
			draw_rect(Rect2(left,-130,width,130),Color(hot,pulse))
			draw_dashed_line(Vector2(left,-130),Vector2(left+width,-130),bright,3,15)
			for i in range(1,ceili(width/70)):
				var p := Vector2(start_x+facing*(i-1)*70,-59)
				draw_polyline(PackedVector2Array([p+Vector2(-facing*12,-14),p,p+Vector2(-facing*12,14)]),bright,5)
		elif attack == 1:
			draw_line(muzzle(),muzzle()+aim*1800,Color(hot,pulse),shot_radius*2)
			draw_dashed_line(muzzle(),muzzle()+aim*1800,bright,3,16)
			draw_circle(muzzle(),12+13*elapsed/duration,hot,false,3)
	if (state == State.WARNING and attack == 2) or state == State.SLAM or impact > 0:
		draw_rect(Rect2(target_x-slam_radius,-slam_height,slam_radius*2,slam_height),Color(hot,0.45))
		for side in [-1,1]:
			var edge := Vector2(target_x+side*slam_radius,0)
			draw_line(edge,edge+Vector2.UP*66,bright,4)
		for i in 3:
			var p := Vector2(target_x,-68-i*36)
			draw_polyline(PackedVector2Array([p+Vector2(-20,-17),p,p+Vector2(20,-17)]),bright,5)
		if impact > 0:
			draw_arc(Vector2(target_x,0),slam_radius*(1-impact/0.34),PI,TAU,42,Color(hot,impact*3),9)
	for bolt in bolts:
		draw_line(bolt-aim*22,bolt,hot,shot_radius)
		draw_circle(bolt,shot_radius+5,Color(hot,0.36))
		draw_circle(bolt,shot_radius,hot)
		draw_circle(bolt,shot_radius*0.65,bright)

func reset_fight() -> void:
	if not active():
		return
	state = State.WAITING
	set_arena(false)
	body.position = IDLE
	health.reset_health()
	phase_two = false
	attack = 0
	flash = 0
	facing = -1
	display.hide()
	body.queue_redraw()

func take_damage(amount: float) -> void:
	if not active() or player.is_dead or not is_finite(amount) or amount <= 0:
		return
	health.take_damage(minf(amount, health.max_health * max_hit_fraction))
	phase_two = health.current_health < health.max_health * 0.5
	flash = 0.09

func defeat() -> void:
	if not active():
		return
	state = State.DEFEATED
	complete = true
	set_arena(false)
	body.hide()
	player.get_node("WeaponUpgrades").collect(Vector2i(reward_metal, reward_electronics))
	display.queue_redraw()
	display.process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = true

func begin_warning() -> void:
	state = State.WARNING
	elapsed = 0
	duration = [charge_warning, burst_warning, slam_warning][attack]
	var point := to_local(player.global_position)
	start_x = body.position.x
	facing = 1.0 if point.x >= start_x else -1.0
	aim = (point - muzzle()).normalized()
	if aim.is_zero_approx():
		aim = Vector2(facing, 0)
	if attack == 0:
		if (start_x <= 110 and facing < 0) or (start_x >= WIDTH - 90 and facing > 0):
			facing *= -1
		target_x = WIDTH - 85 if facing > 0 else 105
	else:
		target_x = clampf(point.x, 105, WIDTH - 85)

func muzzle() -> Vector2:
	return body.position + Vector2(0, 6)

func recover() -> void:
	state = State.RECOVERY
	elapsed = 0
	duration = recovery_time
	attack = (attack + 1) % ATTACKS.size()

func player_rect() -> Rect2:
	var shape: CollisionShape2D = player.body_shape
	var size: Vector2 = shape.shape.size
	return Rect2(to_local(shape.global_position) - size * 0.5, size)

func _physics_process(delta: float) -> void:
	if state == State.DEFEATED or player.is_dead:
		return
	if state == State.WAITING:
		var p := to_local(player.global_position)
		if p.x < trigger_x or p.x >= WIDTH or not player.is_on_floor():
			return
		set_arena(true)
		display.show()
		begin_warning()
	flash = maxf(0, flash - delta)
	impact = maxf(0, impact - delta)
	var step := delta * (phase_two_speed if phase_two else 1.0)
	elapsed += step
	var hurtbox := player_rect()
	match state:
		State.WARNING:
			if elapsed >= duration:
				state = ATTACKS[attack]
				elapsed = 0
				shots = 0
				charge_hit = false
		State.CHARGE:
			var before: float = body.position.x
			body.position.x = move_toward(before, target_x, charge_speed * step)
			var sweep := Rect2(minf(before, body.position.x) - 70, -130, absf(before - body.position.x) + 140, 130)
			if not charge_hit and sweep.intersects(hurtbox):
				charge_hit = true
				player.take_damage(charge_damage)
				if not active():
					return
			if is_equal_approx(body.position.x, target_x):
				recover()
		State.BURST:
			if shots < shot_count and elapsed >= shots * shot_interval:
				bolts.append(muzzle())
				shots += 1
		State.SLAM:
			var t := minf(1.0, elapsed / jump_duration)
			body.position = Vector2(lerpf(start_x, target_x, t), IDLE.y - 4 * jump_height * t * (1 - t))
			if t >= 1:
				impact = 0.33
				camera.shake(6, 0.22)
				recover()
				if Rect2(target_x - slam_radius, -slam_height, slam_radius * 2, slam_height + 4).intersects(hurtbox):
					player.take_damage(slam_damage)
					if not active():
						return
		State.RECOVERY:
			if elapsed >= duration:
				begin_warning()
	if state == State.BURST:
		for i in range(bolts.size() - 1, -1, -1):
			var prev := bolts[i]
			bolts[i] += aim * shot_speed * step
			var next := bolts[i]
			var closest := Geometry2D.get_closest_point_to_segment(hurtbox.get_center(), prev, next)
			if hurtbox.grow(shot_radius).has_point(closest):
				bolts.remove_at(i)
				player.take_damage(shot_damage)
				if not active():
					return
			elif not Rect2(24, -1468, WIDTH - 24, 1468).has_point(next):
				bolts.remove_at(i)
		if shots >= shot_count and bolts.is_empty():
			recover()
	display.queue_redraw()
	body.queue_redraw()
	queue_redraw()
