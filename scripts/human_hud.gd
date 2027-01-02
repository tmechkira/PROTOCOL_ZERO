extends CanvasLayer

@onready var player = get_parent()
@onready var health = player.get_node("Health")
@onready var sword = player.get_node("SwordCombat")
@onready var display = $Root/Vitals
@onready var jump_debug: Label = $Root/JumpDebug
var mech: Node

func _ready() -> void:
	health.changed.connect(update_health)
	player.controlled_mech_changed.connect(switch_mech)
	var upgrades = player.get_node("WeaponUpgrades")
	upgrades.resources_changed.connect(update_resources)
	update_resources(upgrades.resources)
	player.ready.connect(func(): switch_mech(player.controlled_mech))
	$Root.resized.connect(resize_display)
	resize_display()

func resize_display() -> void:
	var factor := clampf($Root.size.x / 920.0, 0.55, 1.0)
	display.scale = Vector2.ONE * factor
	$Root/Resources.scale = Vector2.ONE * factor
	$Root/Resources.pivot_offset.x = $Root/Resources.size.x

func update_resources(amounts: Vector2i) -> void:
	$Root/Resources/Metal.text = "Metal   %d" % amounts.x
	$Root/Resources/Electronics.text = "Electronics   %d" % amounts.y

func update_health(current: float, maximum: float) -> void:
	if not mech:
		display.set_health(current, maximum)

# A pilotable actor supplies Health and Battery nodes using health.gd.
func switch_mech(next: Node) -> void:
	if is_instance_valid(mech):
		mech.tree_exiting.disconnect(exit_mech)
	mech = next
	if mech:
		mech.tree_exiting.connect(exit_mech)
	display.mechanical = mech != null
	display.get_node("Ammo").visible = not mech
	display.indicators.clear()
	display.statuses.clear()
	sync_values()
	display.snap()

func exit_mech() -> void:
	player.controlled_mech = null

func sync_values() -> void:
	if mech:
		var hull = mech.get_node("Health")
		var battery = mech.get_node("Battery")
		display.set_health(hull.current_health, hull.max_health)
		display.set_energy(battery.current_health, battery.max_health, 1)
	else:
		update_health(health.current_health, health.max_health)
		display.set_energy(sword.cells, sword.cell_capacity, sword.cell_capacity)
		display.set_capsules(player.capsules, player.capsule_capacity)

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.keycode == KEY_F1 and event.pressed and not event.echo:
		jump_debug.visible = not jump_debug.visible
		get_viewport().set_input_as_handled()

func _process(_delta: float) -> void:
	sync_values()
	if jump_debug.visible:
		update_jump_debug()

func update_jump_debug() -> void:
	var p = player
	jump_debug.text = "\n".join([
		"LEDGE    /    Walk-off %s" % ("ON" if p.catch_walk_off else "OFF"),
		"Reach %.0f    Hang %.0f px" % [p.ledge_reach, p.ledge_hang_offset],
		"Climb %.0f px/s    Regrab %.2f s" % [p.ledge_climb_speed, p.ledge_regrab_delay],
		"Climb buffer    %.2f / %.2f s" % [p.climb_buffer_remaining, p.ledge_climb_buffer],
		"VAULT    /    Min speed %.0f px/s" % p.vault_min_run_speed,
		"Max height %.0f    Width %.0f px" % [p.max_vault_height, p.vault_max_width],
		"Min %.2f s    Ramp %.2f s" % [p.vault_duration, p.vault_ramp_time],
		"Last vault    %.2f s    %.0f px/s" % [p.vault_travel_time, absf(p.vault_saved_speed)],
	])

func set_controlled(active: bool) -> void:
	visible = active
