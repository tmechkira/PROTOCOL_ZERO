extends Area2D

var active: bool = false
var damage: float = 0.0
var hit_targets: Dictionary = {}

@onready var hit_shape: CollisionShape2D = $CollisionShape2D


func _ready() -> void:
	area_entered.connect(try_hit)
	body_entered.connect(try_hit)
	$Visual.hide()


func begin_dash(amount: float) -> void:
	damage = amount
	hit_targets.clear()
	active = true
	$Visual.show()


func end_dash() -> void:
	active = false
	$Visual.hide()


func scan_travel(start: Vector2, finish: Vector2) -> void:
	if not active:
		return
	# Sweep the Area2D's rectangle over the ACTUAL movement, stopping at walls.
	# This also catches small targets crossed between physics frames.
	var sweep := RectangleShape2D.new()
	sweep.size = hit_shape.shape.size + (finish - start).abs()
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = sweep
	query.transform = Transform2D(0.0, (start + finish) * 0.5)
	query.collision_mask = collision_mask
	query.collide_with_areas = true
	query.collide_with_bodies = true
	query.exclude = [get_rid(), get_parent().get_rid()]
	for hit in get_world_2d().direct_space_state.intersect_shape(query, 128):
		try_hit(hit.collider)


func try_hit(target: Node) -> void:
	if not active or not is_instance_valid(target):
		return
	var target_id := target.get_instance_id()
	if hit_targets.has(target_id):
		return
	hit_targets[target_id] = true
	if not target.is_in_group("super_dash_vulnerable"):
		print("%s: damage received=0 (not vulnerable)" % target.name)
		return
	if target.has_method("take_damage"):
		target.call("take_damage", damage)
		if damage > 0.0 and target.has_method("receive_special_push"):
			target.receive_special_push(Vector2(get_parent().super_dash_direction, -0.5))
