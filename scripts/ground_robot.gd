extends CharacterBody2D

const BODY := preload("res://art/enemy/servos_actuators_01.png")
const SPARKS := preload("res://scripts/bullet_impact.gd")
const LOOT := preload("res://scenes/robot_loot.tscn")
enum State { PATROL, DETECT, CHASE, ATTACK, HURT, DEATH }

@export var player: CharacterBody2D
@export_range(1, 10000) var max_health := 100.0
@export_range(1, 500) var patrol_speed := 58.0
@export_range(1, 700) var chase_speed := 138.0
@export_range(1, 1600) var detection_range := 210.0
@export_range(0.05, 2) var detect_time := 0.35
@export_range(1, 100) var damage := 10.0
@export_range(32, 160) var attack_range := 68.0
@export_range(0.1, 3) var warning_time := 0.55
@export_range(0.1, 5) var cooldown := 1.25
@export_range(0.05, 1) var hurt_time := 0.18
@export var special_push := Vector2(245, 155)
@export var gravity := 1200.0
@export_group("Loot")
@export_range(0, 999) var metal_drop := 6
@export_range(0, 999) var electronics_drop := 3

var state := State.PATROL
var facing := -1.0
var remaining := 0.0
var recovery := 0.0
var spin := 0.0
var strike_side := 0.0
@onready var health = $Health
@onready var half_size: Vector2 = $CollisionShape2D.shape.size * 0.5

func _ready() -> void:
	health.max_health = max_health
	health.reset_health()
	health.depleted.connect(die)
	if player:
		add_collision_exception_with(player)

func enter(next: State, duration := 0.0) -> void:
	state = next
	remaining = duration
	velocity.x = 0.0
	queue_redraw()

func take_damage(amount: float) -> void:
	if state == State.DEATH or amount <= 0.0 or not is_finite(amount):
		return
	health.take_damage(amount)
	if state != State.DEATH:
		enter(State.HURT, hurt_time)

func receive_knockback(impulse: Vector2) -> void:
	if state == State.HURT:
		velocity = impulse

func receive_special_push(direction: Vector2) -> void:
	receive_knockback(special_push * direction)

func die() -> void:
	enter(State.DEATH, 0.4)
	set_deferred("collision_layer", 0)
	var sparks = SPARKS.new()
	get_parent().add_child(sparks)
	sparks.global_position = global_position
	if metal_drop > 0 or electronics_drop > 0:
		var loot = LOOT.instantiate()
		loot.amounts = Vector2i(metal_drop, electronics_drop)
		loot.position = position
		get_parent().call_deferred("add_child", loot)

func ray_hits_world(from: Vector2, to: Vector2) -> bool:
	var ray := PhysicsRayQueryParameters2D.create(from, to, 1, [get_rid()])
	if player:
		ray.exclude = [get_rid(), player.get_rid()]
	return not get_world_2d().direct_space_state.intersect_ray(ray).is_empty()

func floor_ahead(delta: float) -> bool:
	var foot := global_position + Vector2(signf(velocity.x) * (half_size.x + 2.0) + velocity.x * delta, half_size.y - 4)
	return ray_hits_world(foot, foot + Vector2.DOWN * 12)

func in_reach(offset: Vector2) -> bool:
	return absf(offset.y) <= 38 and absf(offset.x) <= attack_range and offset.x * facing >= -4.0

func _physics_process(delta: float) -> void:
	remaining = maxf(0.0, remaining - delta)
	recovery = maxf(0.0, recovery - delta)
	queue_redraw()
	if state == State.DEATH:
		if remaining <= 0.0:
			queue_free()
		return
	var offset := Vector2.ZERO
	var seen := false
	if is_instance_valid(player) and not player.is_dead:
		offset = player.global_position - global_position
		seen = offset.length() <= detection_range and not ray_hits_world(global_position, player.global_position)
	match state:
		State.PATROL:
			if seen:
				enter(State.DETECT, detect_time)
			else:
				velocity.x = facing * patrol_speed
		State.DETECT:
			if not seen:
				enter(State.PATROL)
			elif remaining <= 0.0:
				enter(State.CHASE)
		State.CHASE:
			if not seen:
				enter(State.PATROL)
			else:
				if not is_zero_approx(offset.x):
					facing = signf(offset.x)
				velocity.x = 0.0
				if in_reach(offset):
					if recovery <= 0.0 and is_on_floor():
						enter(State.ATTACK, warning_time)
				elif absf(offset.x) > 2.0:
					velocity.x = facing * chase_speed
		State.ATTACK:
			# Lock the warned side, then recheck cover and range on the strike.
			if remaining <= 0.0:
				if seen and in_reach(offset):
					player.take_damage(damage)
				recovery = cooldown
				strike_side = facing
				enter(State.CHASE)
		State.HURT:
			velocity.x = move_toward(velocity.x, 0.0, 420.0 * delta)
			if remaining <= 0.0:
				enter(State.CHASE if seen else State.PATROL)
	if is_on_floor() and velocity.x != 0.0 and not floor_ahead(delta):
		velocity.x = 0.0
		if state == State.PATROL:
			facing *= -1
	velocity.y += gravity * delta
	move_and_slide()
	if is_on_wall() and state == State.PATROL:
		facing *= -1
	spin += get_position_delta().x / 7.0

func _draw() -> void:
	var red := Color("ff5146")
	var amber := Color("ffbd51")
	var dark := Color("111923")
	var light := Color("a5bacd")
	if state == State.DEATH:
		modulate.a = remaining / 0.4
	else:
		draw_rect(Rect2(-26, -37, 52, 5), dark)
		draw_rect(Rect2(-26, -37, 52 * health.current_health / max_health, 5), red)
	if state == State.ATTACK:
		var start := Vector2(0, 21)
		var end := start + Vector2(facing * attack_range, 0)
		draw_line(start, end, Color(red, 0.35), 6)
		draw_line(start, start.lerp(end, 1.0 - remaining / warning_time), red, 5)
	if state in [State.DETECT, State.ATTACK]:
		draw_string(ThemeDB.fallback_font, Vector2(-4, -43), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, red if state == State.ATTACK else amber)
	if recovery > cooldown - 0.1 and state == State.CHASE:
		var tip := Vector2(strike_side * attack_range, 0)
		draw_line(Vector2.ZERO, tip, red, 8)
		draw_line(Vector2.ZERO, tip, Color.WHITE, 3)
	var drop := Vector2(0, 24 * (1.0 - modulate.a))
	draw_set_transform(drop, 0, Vector2(1, modulate.a))
	draw_line(Vector2(-17, 16), Vector2(17, 16), dark, 16)
	for x in [-17, 0, 17]:
		var hub := Vector2(x, 16)
		draw_circle(hub, 8, dark)
		draw_circle(hub, 5, light)
		draw_line(hub, hub + Vector2.from_angle(spin) * 5, dark, 2)
	draw_set_transform(drop, 0, Vector2(-facing, modulate.a))
	draw_texture_rect(BODY, Rect2(-26, -29, 52, 49), false)
	draw_set_transform(drop, 0, Vector2(1, modulate.a))
	var eye := Vector2(facing * 14, -6)
	draw_circle(eye, 9, dark)
	draw_circle(eye, 6, red if state in [State.ATTACK, State.CHASE] else amber)
	draw_circle(eye + Vector2(facing * 2, -1), 2, Color.WHITE)
	if state == State.HURT:
		draw_rect(Rect2(-22, -22, 44, 44), Color(1, 1, 1, 0.42 * remaining / hurt_time))
