extends Node

signal resources_changed(amounts: Vector2i)

const Weapon = preload("res://scripts/gun_combat.gd").Weapon
const MAX_LEVEL := 3

@export_group("Sword")
@export_range(0, 999) var sword_metal_cost := 2
@export_range(0, 999) var sword_electronics_cost := 1
@export_range(1, 100) var sword_damage_bonus := 3
@export_group("Pistol")
@export_range(0, 999) var pistol_metal_cost := 2
@export_range(0, 999) var pistol_electronics_cost := 1
@export_range(1, 100) var pistol_damage_bonus := 2
@export_group("Rifle")
@export_range(0, 999) var rifle_metal_cost := 2
@export_range(0, 999) var rifle_electronics_cost := 1
@export_range(1, 100) var rifle_magazine_bonus := 5

# X = metal, Y = electronic components. Both persist for this player instance.
var resources := Vector2i.ZERO
var levels := {Weapon.SWORD: 0, Weapon.PISTOL: 0, Weapon.RIFLE: 0}
@onready var gun = get_parent().get_node("GunCombat")
@onready var sword = get_parent().get_node("SwordCombat")

func collect(amounts: Vector2i) -> void:
	resources += amounts
	resources_changed.emit(resources)

func cost() -> Vector2i:
	match gun.weapon:
		Weapon.SWORD:
			return Vector2i(sword_metal_cost, sword_electronics_cost)
		Weapon.PISTOL:
			return Vector2i(pistol_metal_cost, pistol_electronics_cost)
		_:
			return Vector2i(rifle_metal_cost, rifle_electronics_cost)

func bonus_text() -> String:
	match gun.weapon:
		Weapon.SWORD:
			return "+%d damage" % sword_damage_bonus
		Weapon.PISTOL:
			return "+%d damage" % pistol_damage_bonus
		_:
			return "+%d rounds" % rifle_magazine_bonus

func affordable() -> bool:
	var price := cost()
	return resources.x >= price.x and resources.y >= price.y

func upgrade() -> bool:
	var weapon: int = gun.weapon
	if get_parent().is_dead or gun.wheel.visible or levels[weapon] >= MAX_LEVEL or not affordable():
		return false
	resources -= cost()
	levels[weapon] += 1
	match weapon:
		Weapon.SWORD:
			sword.combo_damage += Vector3.ONE * sword_damage_bonus
			sword.air_damage += sword_damage_bonus
		Weapon.PISTOL:
			gun.damage += pistol_damage_bonus
		Weapon.RIFLE:
			gun.rifle_magazine_size += rifle_magazine_bonus
			gun.rifle.ammo += rifle_magazine_bonus
			gun.update_counter()
	resources_changed.emit(resources)
	return true
