extends Node2D

@export var respawn_y: float = 800.0
@export var health_test_controls: bool = true
@export_range(1.0, 1000.0) var health_test_amount: float = 15.0

@onready var player: CharacterBody2D = $Player
@onready var camera: Camera2D = $Player/Camera2D

var enemy_spawns: Array[Dictionary] = []
var active_checkpoint: Area2D


func _ready() -> void:
	player.respawned.connect(_on_respawn)
	for marker in get_tree().get_nodes_in_group("checkpoint"):
		if is_ancestor_of(marker):
			marker.body_entered.connect(_touch_checkpoint.bind(marker))
	for enemy in get_tree().get_nodes_in_group("respawn_enemy"):
		if not is_ancestor_of(enemy):
			continue
		# Keep the scene and Inspector overrides even if the enemy is freed.
		var settings := {}
		for property in enemy.get_script().get_script_property_list():
			if property.usage & PROPERTY_USAGE_STORAGE:
				settings[property.name] = enemy.get(property.name)
		enemy_spawns.append({"scene": load(enemy.scene_file_path), "parent": enemy.get_parent(),
			"name": enemy.name, "transform": enemy.transform, "settings": settings})
	player.get_node("HumanHUD/Root/TestHint").visible = health_test_controls
	if has_node("SlamHUD/Readout"):
		player.connect("slam_impacted", _on_slam_impacted)


func _on_slam_impacted(height: float, damage: float, radius: float) -> void:
	$SlamHUD/Readout.text = "SUPER DOWN | Height: %.1f px | Damage: %.1f | Radius: %.1f px" % [height, damage, radius]


func _unhandled_key_input(event: InputEvent) -> void:
	if player.is_dead or not health_test_controls or not event is InputEventKey or not event.pressed or event.echo:
		return
	var health = player.get_node("Health")
	match event.physical_keycode:
		KEY_H:
			health.take_damage(health_test_amount)
		KEY_J:
			health.heal(health_test_amount)
		KEY_K:
			health.reset_health()
		_:
			return
	get_viewport().set_input_as_handled()


func _touch_checkpoint(body: Node2D, marker: Area2D) -> void:
	if body != player or player.is_dead or marker == active_checkpoint:
		return
	if is_instance_valid(active_checkpoint):
		active_checkpoint.set_active(false)
	active_checkpoint = marker
	marker.set_active(true)
	player.checkpoint_position = marker.global_position


func _on_respawn() -> void:
	camera.reset_smoothing()
	camera.force_update_scroll()
	for node in get_tree().get_nodes_in_group("respawn_enemy") + get_tree().get_nodes_in_group("player_bullet"):
		if is_ancestor_of(node):
			node.queue_free()
			node.get_parent().remove_child(node)
	for spawn in enemy_spawns:
		var enemy = spawn.scene.instantiate()
		enemy.name = spawn.name
		enemy.transform = spawn.transform
		for key in spawn.settings:
			enemy.set(key, spawn.settings[key])
		spawn.parent.add_child(enemy)


func _physics_process(_delta: float) -> void:
	if not player.is_dead and player.global_position.y > respawn_y:
		player.respawn()
