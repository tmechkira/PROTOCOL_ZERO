extends Area2D

var amounts := Vector2i.ZERO

func _ready() -> void:
	$Metal.visible = amounts.x > 0
	$Electronics.visible = amounts.y > 0
	body_entered.connect(pick_up)

func _physics_process(_delta: float) -> void:
	# Settle an airborne kill on the platform, ignoring the player on layer 1.
	var ray := PhysicsRayQueryParameters2D.create(global_position, global_position + Vector2.DOWN * 512, 1)
	var player := get_parent().get_node_or_null("Player") as CharacterBody2D
	if player:
		ray.exclude = [player.get_rid()]
	var floor_hit := get_world_2d().direct_space_state.intersect_ray(ray)
	if not floor_hit.is_empty():
		global_position = floor_hit.position + Vector2.UP * 16
	set_physics_process(false)

func pick_up(body: Node2D) -> void:
	var upgrades = body.get_node_or_null("WeaponUpgrades")
	if upgrades == null or body.is_dead or is_queued_for_deletion():
		return
	upgrades.collect(amounts)
	queue_free()

func _draw() -> void:
	draw_rect(Rect2(-23, 14, 46, 2), Color("76f6d0"))
	draw_string(ThemeDB.fallback_font, Vector2(-60, -20), "+%d M   +%d E" % [amounts.x, amounts.y], HORIZONTAL_ALIGNMENT_CENTER, 120, 13, Color("98ffe0"))
