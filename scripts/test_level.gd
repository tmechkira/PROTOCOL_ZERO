extends Node2D

@export var respawn_y: float = 800.0

@onready var player: CharacterBody2D = $Player
@onready var camera: Camera2D = $Player/Camera2D

var start_position: Vector2


func _ready() -> void:
	start_position = player.global_position
	if has_node("SlamHUD/Readout"):
		player.connect("slam_impacted", _on_slam_impacted)


func _on_slam_impacted(height: float, damage: float, radius: float) -> void:
	$SlamHUD/Readout.text = "SUPER DOWN | Height: %.1f px | Damage: %.1f | Radius: %.1f px" % [height, damage, radius]


func _physics_process(_delta: float) -> void:
	if player.global_position.y > respawn_y:
		player.global_position = start_position
		player.velocity = Vector2.ZERO
		player.call("reset_jump_state")
		camera.reset_smoothing()
		camera.force_update_scroll()
