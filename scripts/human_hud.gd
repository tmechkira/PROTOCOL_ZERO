extends CanvasLayer

@export_range(1, 20) var segment_count: int = 10
@export var health_color: Color = Color("e24b55")
@export var empty_color: Color = Color("38232c")
@onready var health = get_parent().get_node("Health")
@onready var segments: HBoxContainer = $Root/Panel/Content/Segments
@onready var value_label: Label = $Root/Panel/Content/Header/Value
var fills: Array[ColorRect] = []

func _ready() -> void:
	for index in range(segment_count):
		var cell := ColorRect.new()
		cell.color = empty_color
		cell.custom_minimum_size = Vector2(0, 10)
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
		segments.add_child(cell)
		var fill := ColorRect.new()
		fill.color = health_color
		fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cell.add_child(fill)
		fill.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		fills.append(fill)
	health.changed.connect(update_health)
	update_health(health.current_health, health.max_health)

func update_health(current: float, maximum: float) -> void:
	var filled_segments := clampf(current / maxf(maximum, 1.0), 0.0, 1.0) * segment_count
	for index in range(fills.size()):
		fills[index].anchor_right = clampf(filled_segments - index, 0.0, 1.0)
	value_label.text = "%.0f / %.0f" % [current, maximum]

func set_controlled(active: bool) -> void:
	visible = active
