extends Area2D

@export var display_name: String = "Dummy"

var total_damage: float = 0.0
var hits_received: int = 0


func _ready() -> void:
	var vulnerable := is_in_group("super_dash_vulnerable") or is_in_group("super_down_vulnerable")
	$Visual.color = Color(1.0, 0.55, 0.2) if vulnerable else Color(0.55, 0.6, 0.65)
	update_label()
	print("%s: damage received=0" % display_name)


func take_damage(amount: float) -> void:
	total_damage += amount
	hits_received += 1
	print("%s: damage received=%.1f, hits=%d, total=%.1f" % [display_name, amount, hits_received, total_damage])
	update_label()


func update_label() -> void:
	$Label.text = "%s\nHits: %d | Damage: %.1f" % [display_name, hits_received, total_damage]
