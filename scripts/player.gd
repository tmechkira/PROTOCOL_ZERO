extends CharacterBody2D

const DUST_SCENE = preload("res://scenes/dust.tscn")

@export var run_speed: float = 280.0
@export var gravity: float = 1200.0
@export_range(1.0, 400.0) var jump_height: float = 120.0
@export_range(1.0, 400.0) var double_jump_height: float = 100.0
@export var dust_enabled: bool = true
@export_range(1, 64) var dust_amount: int = 18
@export var dust_lifetime: float = 0.45

var jumps_used: int = 0


func _physics_process(delta: float) -> void:
	var direction := Input.get_axis("move_left", "move_right")
	velocity.x = direction * run_speed

	var was_on_floor := is_on_floor()
	if was_on_floor:
		jumps_used = 0
		velocity.y = 0.0
	else:
		velocity.y += gravity * delta
		# Walking off an edge leaves only the air jump available.
		jumps_used = maxi(jumps_used, 1)

	if Input.is_action_just_pressed("jump") and jumps_used < 2:
		var height := jump_height if jumps_used == 0 else double_jump_height
		velocity.y = -sqrt(2.0 * maxf(gravity, 1.0) * height)
		jumps_used += 1
		spawn_dust()

	move_and_slide()
	if is_on_floor():
		jumps_used = 0
		if not was_on_floor:
			spawn_dust()


func spawn_dust() -> void:
	if not dust_enabled:
		return
	var dust := DUST_SCENE.instantiate() as GPUParticles2D
	dust.amount = dust_amount
	dust.lifetime = maxf(dust_lifetime, 0.05)
	get_parent().add_child(dust)
	dust.global_position = global_position + Vector2(0, 26)
	dust.finished.connect(dust.queue_free)
	dust.restart()
