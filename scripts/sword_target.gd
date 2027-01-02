extends CharacterBody2D

@export var knockback_drag: float = 650.0
@export var anchored := false
@export var gravity: float = 1200.0
@export var flash_duration: float = 0.12
var total_damage := 0.0
var hits_received := 0
var flash_remaining := 0.0
var hit_stop_remaining := 0.0
var respawn_remaining := 0.0
var start_position: Vector2
@onready var health = $Health
@onready var visual: Polygon2D = $Visual

func _ready() -> void:
	start_position = position
	if anchored:
		$Label.position.y = -155
	update_label()

func take_damage(amount: float) -> void:
	if health.current_health <= 0.0 or amount <= 0.0:
		return
	health.take_damage(amount)
	total_damage += amount
	hits_received += 1
	flash_remaining = flash_duration
	visual.color = Color.WHITE
	var number := Label.new()
	number.text = "%.0f" % amount
	number.add_theme_font_size_override("font_size", 20)
	number.position = global_position + (Vector2(34, -24) if anchored else Vector2(-10, -50))
	number.z_index = 10
	get_parent().add_child(number)
	var tween := number.create_tween().set_parallel(true)
	tween.tween_property(number, "position:y", number.position.y - 45, 0.65)
	tween.tween_property(number, "modulate:a", 0.0, 0.65)
	tween.chain().tween_callback(number.queue_free)
	if health.current_health <= 0.0:
		respawn_remaining = 1.5
	update_label()
	print("Sword target: damage=", amount, " hits=", hits_received)

func receive_knockback(impulse: Vector2) -> void:
	if not anchored:
		velocity = impulse

func start_hit_stop(duration: float) -> void:
	hit_stop_remaining = maxf(hit_stop_remaining, duration)

func update_label() -> void:
	$Label.text = "TARGET %.0f / %.0f\nHits: %d" % [health.current_health, health.max_health, hits_received]

func _physics_process(delta: float) -> void:
	if hit_stop_remaining > 0.0:
		hit_stop_remaining = maxf(0.0, hit_stop_remaining - delta)
		return
	flash_remaining = maxf(0.0, flash_remaining - delta)
	visual.color = Color.WHITE if flash_remaining > 0.0 else Color("dc8b46")
	velocity.x = move_toward(velocity.x, 0.0, knockback_drag * delta)
	if not anchored:
		velocity.y += gravity * delta
		move_and_slide()
	if respawn_remaining > 0.0:
		respawn_remaining -= delta
		if respawn_remaining <= 0.0:
			position = start_position
			velocity = Vector2.ZERO
			health.reset_health()
			update_label()
