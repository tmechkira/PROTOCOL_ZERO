extends Node2D

const IMPACT = preload("res://scripts/bullet_impact.gd")
var direction := Vector2.RIGHT
var speed := 1000.0
var damage := 12.0
var remaining := 1.5
var tint := Color("ffe4a1")
var shooter_rid: RID
var spent := false

func _ready() -> void:
	add_to_group("player_bullet")

func _physics_process(delta: float) -> void:
	if spent:
		return
	var step := minf(delta, remaining)
	travel(speed * step)
	remaining -= delta
	if remaining <= 0.0:
		queue_free()

func travel(distance: float) -> void:
	if spent:
		return
	var end := global_position + direction * distance
	var ray := PhysicsRayQueryParameters2D.create(global_position, end, 3, [shooter_rid])
	ray.collide_with_areas = true
	ray.hit_from_inside = true
	var hit := get_world_2d().direct_space_state.intersect_ray(ray)
	if hit.is_empty():
		global_position = end
		return
	spent = true
	global_position = hit.position
	var target = hit.collider
	if target.is_in_group("gun_vulnerable") and target.has_method("take_damage"):
		target.take_damage(damage)
		if target.has_method("receive_knockback"):
			target.receive_knockback(direction * 55.0)
	var impact = IMPACT.new()
	impact.tint = tint
	if target is StaticBody2D:
		impact.surface_normal = hit.normal
	get_parent().add_child(impact)
	impact.global_position = global_position
	queue_free()

func _draw() -> void:
	draw_line(-direction * 8.0, direction * 2.0, tint, 2.0, true)
