extends CharacterBody2D

const DUST_SCENE = preload("res://scenes/dust.tscn")

@export var run_speed: float = 280.0
@export var gravity: float = 1200.0
@export var dust_enabled: bool = true
@export_range(1, 64) var dust_amount: int = 18
@export var dust_lifetime: float = 0.45

var was_rising: bool = false


func _physics_process(delta: float) -> void:
	var direction := Input.get_axis("move_left", "move_right")
	velocity.x = direction * run_speed

	if not is_on_floor():
		velocity.y += gravity * delta
	else:
		velocity.y = 0.0

	var was_on_floor := is_on_floor()
	var is_rising := velocity.y < 0.0
	if is_rising and not was_rising:
		spawn_dust()
	move_and_slide()
	if not was_on_floor and is_on_floor():
		spawn_dust()
	was_rising = is_rising and not is_on_floor()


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
