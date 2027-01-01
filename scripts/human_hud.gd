extends CanvasLayer

const HEART = preload("res://scripts/health_heart.gd")
@export_range(1, 20) var heart_count: int = 5
@export var high_color: Color = Color("e24b55")
@export var medium_color: Color = Color("f29a45")
@export var low_color: Color = Color("ff4b58")
@export var empty_color: Color = Color("533440")
@export_range(0.1, 0.9) var medium_threshold: float = 0.6
@export_range(0.1, 2.0) var blink_period: float = 0.7
@export_range(0.0, 6.0) var damage_shake_strength: float = 2.0
@export_range(0.05, 1.0) var damage_shake_duration: float = 0.25
@onready var health = get_parent().get_node("Health")
@onready var row: HBoxContainer = $Root/Panel/Content/Hearts
@onready var value_label: Label = $Root/Panel/Content/Header/Value
var hearts: Array[Control] = []
var previous_health: float = -1.0

func _ready() -> void:
	for index in range(heart_count):
		var heart = HEART.new()
		row.add_child(heart)
		hearts.append(heart)
	health.changed.connect(update_health)
	update_health(health.current_health, health.max_health)
	var upgrades = get_parent().get_node("WeaponUpgrades")
	upgrades.resources_changed.connect(update_resources)
	update_resources(upgrades.resources)

func update_resources(amounts: Vector2i) -> void:
	$Root/Resources/Metal.text = "Metal   %d" % amounts.x
	$Root/Resources/Electronics.text = "Electronics   %d" % amounts.y

func update_health(current: float, maximum: float) -> void:
	var ratio := clampf(current / maxf(maximum, 1.0), 0.0, 1.0)
	# Quantize presentation only; leave real health and damage unchanged.
	var halves := ceili(ratio * heart_count * 2.0 - 0.00001)
	var low := current > 0.0 and halves <= 2
	var tint := low_color if low else (medium_color if ratio <= medium_threshold else high_color)
	for index in range(hearts.size()):
		var heart = hearts[index]
		var new_fill := clampf((halves - index * 2) * 0.5, 0.0, 1.0)
		if previous_health >= 0.0 and current < previous_health:
			var per_heart := maximum / heart_count
			if current < (index + 1) * per_heart and previous_health > index * per_heart:
				heart.shake_remaining = damage_shake_duration
		heart.fill_amount = new_fill
		heart.fill_color = tint
		heart.outline_color = empty_color
		heart.blink = low and index == 0
		heart.blink_period = blink_period
		heart.shake_strength = damage_shake_strength
		heart.shake_duration = damage_shake_duration
		heart.queue_redraw()
	previous_health = current
	value_label.text = "%.0f / %.0f" % [current, maximum]
	value_label.modulate = tint

func set_controlled(active: bool) -> void:
	visible = active
