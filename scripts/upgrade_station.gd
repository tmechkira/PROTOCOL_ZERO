extends Node2D

@export var player: CharacterBody2D
@export_range(30, 160) var reach := 78.0
const GOLD := Color("ffce76")
const MINT := Color("73f5ce")
var nearby := false
var status := ""
var title := ""
var tint := GOLD

func _physics_process(_delta: float) -> void:
	var available: bool = is_instance_valid(player) and not player.is_dead and global_position.distance_to(player.global_position) <= reach
	if available:
		var upgrades = player.get_node("WeaponUpgrades")
		var gun = upgrades.gun
		available = not gun.wheel.visible
		if available:
			if Input.is_action_just_pressed("upgrade_weapon"):
				upgrades.upgrade()
			var level: int = upgrades.levels[gun.weapon]
			title = "%s    %d / %d" % [gun.Weapon.keys()[gun.weapon], level, upgrades.MAX_LEVEL]
			if level == upgrades.MAX_LEVEL:
				status = "MAX LEVEL"
				tint = MINT
			else:
				var price: Vector2i = upgrades.cost()
				var can_buy: bool = upgrades.affordable()
				tint = MINT if can_buy else GOLD
				var hint := "[G]" if can_buy else "Need parts"
				status = "%s   %s   /   %d Metal   %d Electronics" % [hint, upgrades.bonus_text(), price.x, price.y]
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
	draw_rect(Rect2(-180, -222, 360, 60), Color("19283b"))
	draw_rect(Rect2(-180, -222, 3, 60), tint)
	draw_string(font, Vector2(-176, -200), title, HORIZONTAL_ALIGNMENT_CENTER, 352, 15, Color.WHITE)
	draw_string(font, Vector2(-176, -176), status, HORIZONTAL_ALIGNMENT_CENTER, 352, 13, tint)
