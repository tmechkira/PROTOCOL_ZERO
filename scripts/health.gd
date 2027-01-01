extends Node

signal changed(current: float, maximum: float)
signal depleted

@export_range(1.0, 10000.0) var max_health: float = 100.0
var current_health: float = 0.0
var invulnerable := false

func _ready() -> void:
	reset_health()

func take_damage(amount: float) -> void:
	if invulnerable or not is_finite(amount) or amount <= 0.0:
		return
	var previous := current_health
	current_health = maxf(0.0, current_health - amount)
	if current_health != previous:
		changed.emit(current_health, max_health)
		if current_health == 0.0:
			depleted.emit()

func heal(amount: float) -> void:
	if not is_finite(amount) or amount <= 0.0:
		return
	var previous := current_health
	current_health = minf(max_health, current_health + amount)
	if current_health != previous:
		changed.emit(current_health, max_health)

func reset_health() -> void:
	max_health = maxf(1.0, max_health)
	current_health = max_health
	changed.emit(current_health, max_health)
