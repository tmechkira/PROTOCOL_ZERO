extends Node2D

@export var player: CharacterBody2D
@export_range(30, 160) var reach := 78.0
const GOLD := Color("ffce76")
const MINT := Color("73f5ce")
var nearby := false
var menu = preload("res://scripts/upgrade_menu.gd").new()

func _ready() -> void:
	add_child(menu)

func _physics_process(_delta: float) -> void:
	var available: bool = is_instance_valid(player) and not player.is_dead and global_position.distance_to(player.global_position) <= reach
	if available:
		available = not player.get_node("GunCombat").wheel.visible
		if available and Input.is_action_just_pressed("upgrade_weapon"):
			menu.open(player.get_node("WeaponUpgrades"))
	if available or nearby:
		queue_redraw()
	nearby = available

func _draw() -> void:
	draw_rect(Rect2(-35, -42, 70, 42), Color("243346"))
	draw_rect(Rect2(-41, -45, 82, 7), GOLD)
	for x in [-33, 23]:
		draw_rect(Rect2(x, -38, 10, 38), Color("65748d"))
	for y in [-28, -21, -14]:
		draw_rect(Rect2(-14, y, 28, 3), Color("101927"))
	draw_rect(Rect2(-36, -4, 72, 4), MINT if nearby else GOLD)
	var font := ThemeDB.fallback_font
	if not nearby:
		draw_string(font, Vector2(-90, -90), "UPGRADES", HORIZONTAL_ALIGNMENT_CENTER, 180, 13, GOLD)
		return
	draw_rect(Rect2(-110, -116, 220, 38), Color("101927"))
	draw_rect(Rect2(-110, -116, 3, 38), MINT)
	draw_string(font, Vector2(-110, -92), "[ G ]    FUSION STATION", HORIZONTAL_ALIGNMENT_CENTER, 220, 15, MINT)
