extends CanvasLayer

const Wheel = preload("res://scripts/weapon_wheel.gd")
const Weapon = preload("res://scripts/gun_combat.gd").Weapon
const METAL = preload("res://art/loot/ingots_01.png")
const CHIP = preload("res://art/loot/circuit_boards_01.png")
const CYAN := Color("37f5ec")
const GOLD := Color("ffb539")
const DARK := Color("09121f")
const PANEL := Color("19283b")
const EDGE := Color("495f79")
const MUTED := Color("a2b9ce")
const BUY := Rect2(704, 403, 314, 56)
const CLOSE := Rect2(968, 73, 50, 44)
var canvas := Control.new()
var upgrades
var selected := 0
var hover := -1
var origin := Vector2.ZERO
var zoom := 1.0

func _ready() -> void:
	layer = 30
	process_mode = Node.PROCESS_MODE_WHEN_PAUSED
	hide()
	add_child(canvas)
	canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	canvas.draw.connect(render)
	canvas.resized.connect(canvas.queue_redraw)

func open(model: Node) -> void:
	upgrades = model
	upgrades.sword.cancel()
	selected = upgrades.gun.weapon
	hover = -1
	show()
	get_tree().paused = true
	canvas.queue_redraw()

func close() -> void:
	hide()
	get_tree().paused = false

func row(index: int) -> Rect2:
	return Rect2(132, 201 + 90 * index, 248, 78)

func hit(at: Vector2) -> int:
	for i in Weapon.size():
		if row(i).has_point(at):
			return i
	if BUY.has_point(at):
		return 3
	if CLOSE.has_point(at):
		return 4
	return -1

func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventMouse:
		hover = hit((event.position - origin) / zoom)
		canvas.queue_redraw()
	if event.is_action_pressed("ui_cancel"):
		close()
	elif event.is_action_pressed("upgrade_weapon"):
		upgrades.upgrade(selected)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if hover == 4 and not event.pressed:
			close()
		elif not event.pressed:
			return
		elif hover == 3:
			upgrades.upgrade(selected)
		elif hover >= 0 and hover < Weapon.size():
			selected = hover
	else:
		return
	canvas.queue_redraw()
	get_viewport().set_input_as_handled()

func plate(rect: Rect2, color: Color, border: Color, cut := 7.0) -> void:
	var a := rect.position
	var b := rect.end
	var outline := PackedVector2Array([a + Vector2(cut,0), Vector2(b.x-cut,a.y), Vector2(b.x,a.y+cut),
		b - Vector2(0,cut), b - Vector2(cut,0), Vector2(a.x+cut,b.y), Vector2(a.x,b.y-cut),
		a + Vector2(0,cut), a + Vector2(cut,0)])
	canvas.draw_colored_polygon(outline, color)
	canvas.draw_polyline(outline, border, 2, true)

func label(x: float, y: float, value: String, pixels := 16, color := Color.WHITE, width := -1.0) -> void:
	canvas.draw_string(ThemeDB.fallback_font, Vector2(x,y), value,
		HORIZONTAL_ALIGNMENT_CENTER if width > 0 else HORIZONTAL_ALIGNMENT_LEFT, width, pixels, color)

func icon(texture: Texture2D, x: float, y: float, side: float) -> void:
	canvas.draw_texture_rect(texture, Rect2(x,y,side,side), false)

func render() -> void:
	if not visible or upgrades == null:
		return
	zoom = minf(canvas.size.x / 1152.0, canvas.size.y / 648.0)
	origin = (canvas.size - Vector2(1152,648) * zoom) / 2
	canvas.draw_rect(Rect2(Vector2.ZERO, canvas.size), Color(0.01,0.025,0.06,0.73))
	canvas.draw_set_transform(origin, 0, Vector2.ONE * zoom)
	plate(Rect2(96, 52, 960, 544), PANEL, EDGE, 22)
	plate(Rect2(104, 60, 944, 528), DARK, Color("30475e"), 17)
	for i in 5:
		var x := 146 + i * 16
		canvas.draw_line(Vector2(x,104), Vector2(x+12,86), GOLD, 8)
	plate(Rect2(317, 46, 518, 87), PANEL, CYAN, 22)
	label(317, 101, "FUSION  STATION", 34, Color.WHITE, 518)
	plate(CLOSE, PANEL if hover != 4 else Color("62422b"), GOLD)
	label(968, 103, "×", 27, GOLD, 50)
	label(132, 180, "WEAPON UPGRADES", 15, MUTED)
	label(416, 180, "FUSION GRID", 15, MUTED)
	var names := Weapon.keys()
	for i in names.size():
		var r := row(i)
		var y := r.position.y
		plate(r, Color("0d3947") if selected == i else PANEL, CYAN if selected == i or hover == i else EDGE)
		icon(Wheel.ICONS[names[i]], 145, y+10, 56)
		label(214, y+33, names[i], 18)
		for slot in upgrades.MAX_LEVEL:
			canvas.draw_rect(Rect2(214+slot*37,y+49,32,6), GOLD if slot < upgrades.levels[i] else EDGE)
		if upgrades.gun.weapon == i:
			canvas.draw_circle(Vector2(360,y+20), 4, CYAN)
	var price: Vector2i = upgrades.cost(selected)
	var stock: Vector2i = upgrades.resources
	var level: int = upgrades.levels[selected]
	var full: bool = level >= upgrades.MAX_LEVEL
	var ready: bool = not full and upgrades.affordable(selected)
	for i in 9:
		var x := 416 + (i % 3) * 90
		var y := 201 + floori(i / 3.0) * 90
		plate(Rect2(x,y,78,78), PANEL if i != 4 else Color("40311d"), EDGE if i != 4 else GOLD)
		if i == 4:
			icon(Wheel.ICONS[names[selected]], x+6, y+6, 66)
		elif i == 1 or i == 7:
			icon(METAL if i == 1 else CHIP, x+10, y+6, 55)
			label(x+48, y+68, "×%d" % (price.x if i == 1 else price.y), 14)
	label(704, 220, names[selected], 25)
	label(904, 218, "LEVEL  %d / %d" % [level, upgrades.MAX_LEVEL], 16, GOLD)
	canvas.draw_rect(Rect2(704,232,314,3), CYAN)
	label(704, 266, "Fully upgraded" if full else "Next level    " + upgrades.bonus_text(selected), 19, CYAN)
	for i in 2:
		var y := 282 + i * 55
		plate(Rect2(704,y,314,46), PANEL, EDGE)
		icon(METAL if i == 0 else CHIP, 715,y+4,38)
		label(764,y+29,"Metal" if i == 0 else "Electronics")
		label(919,y+29,"%d / %d" % [stock[i],price[i]],16,Color("83f5ac") if stock[i] >= price[i] else Color("ff9278"),94)
	var action := "MAX LEVEL" if full else ("[ G ]   UPGRADE" if ready else "NEED PARTS")
	plate(BUY, (Color("ffce66") if hover == 3 else GOLD) if ready else PANEL, GOLD if ready else EDGE)
	label(704,439,action,21,DARK if ready else MUTED,314)
	plate(Rect2(132,487,886,73),PANEL,EDGE)
	label(155,530,"SALVAGE",16,MUTED)
	icon(METAL,267,499,48)
	label(324,531,str(stock.x),20)
	icon(CHIP,410,499,48)
	label(469,531,str(stock.y),20)
	canvas.draw_circle(Vector2(627,524),4,CYAN)
	label(642,530,"Equipped",16,MUTED)
	label(880,530,"ESC   Close",16,MUTED)
