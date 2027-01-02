extends Control

const Supply = preload("res://scripts/supply.gd")
const INK := Color("07111c")
const STEEL := Color("50667a")
const EDGE := Color("9fb6bf")
const COPPER := Color("ed9850")
const MINT := Color("60ffbd")
const SYMBOLS := {&"shield":"SH", &"stamina":"ST", &"oxygen":"O₂", &"temperature":"°C"}
@export var blood := Color("f04050")
@export var power := Color("21d8ef")
@export_range(0.05, 0.5) var low_threshold := 0.2
@export_range(0.05, 1.0) var transition_time := 0.25
var mechanical := false
var hp := 1.0
var energy := 1.0
var shown_hp := 1.0
var trail := 1.0
var shown_energy := 1.0
var flash := 0.0
var pulse := 0.0
var sections := 3
var capsules := 0
var slots := 3
var indicators := {}
var statuses := {}

func set_health(value: float, maximum: float) -> void:
	var ratio := clampf(value / maxf(1, maximum), 0, 1)
	if hp != ratio:
		flash = signf(ratio - hp)
		hp = ratio

func set_energy(value: float, maximum: float, count: int) -> void:
	energy = clampf(value / maxf(1, maximum), 0, 1)
	sections = count

func set_capsules(count: int, capacity: int) -> void:
	if count != capsules or slots != capacity:
		capsules = count
		slots = capacity
		$Ammo.position.x = 84 + slots * 18
		queue_redraw()

func set_indicator(kind: StringName, fraction: float, relevant := true) -> void:
	if not relevant:
		indicators.erase(kind)
	elif SYMBOLS.has(kind):
		indicators[kind] = clampf(fraction, 0, 1)
	queue_redraw()

func set_status(id: StringName, icon: Texture2D) -> void:
	if icon == null:
		statuses.erase(id)
	else:
		statuses[id] = icon
	queue_redraw()

func snap() -> void:
	shown_hp = hp
	trail = hp
	shown_energy = energy
	flash = 0
	queue_redraw()

func low() -> bool:
	return hp > 0 and hp <= low_threshold

func _process(delta: float) -> void:
	if shown_hp == hp and trail == hp and shown_energy == energy and flash == 0 and not low():
		return
	var step := delta / transition_time
	shown_hp = move_toward(shown_hp, hp, step * 1.6)
	shown_energy = move_toward(shown_energy, energy, step)
	flash = move_toward(flash, 0, step * 0.65)
	if flash > -0.5:
		trail = move_toward(trail, hp, step * 0.65)
	pulse = fmod(pulse + delta * 7.0, TAU)
	queue_redraw()

func box(x: float, y: float, w: float, h: float, tint: Color) -> void:
	draw_rect(Rect2(x,y,w,h), tint)

# Stepped corners keep the bevels aligned to the two-pixel grid.
func plate(x: int, y: int, w: int, h: int, bevel: int, tint: Color) -> void:
	box(x,y+bevel,w,h-2*bevel,tint)
	for i in range(0,bevel,2):
		box(x+bevel-i,y+i,w-2*(bevel-i),2,tint)
		box(x+bevel-i,y+h-i-2,w-2*(bevel-i),2,tint)

func rail(y: int, width_px: int, height_px: int, fill: float, tint: Color, divisions: int) -> void:
	var x := 54
	plate(x-6,y-6,width_px+20,height_px+14,8,INK)
	plate(x-4,y-4,width_px+16,height_px+8,6,STEEL)
	box(x,y-4,width_px+4,2,EDGE)
	plate(x-2,y-2,width_px+8,height_px+4,4,INK)
	for row in range(0,height_px,2):
		var end := width_px - maxi(0,row - 2)
		var n := mini(end,roundi(width_px * fill))
		box(x,y+row,end,2,Color("1f2b38"))
		if height_px > 10 and trail > shown_hp:
			box(x,y+row,mini(end,roundi(width_px*trail)),2,Color("ffbc75"))
		var shade := tint.darkened(0.38 * row / height_px)
		if row == 2:
			shade = tint.lightened(0.55)
		box(x,y+row,n,2,shade)
		if n > 3:
			box(x+n-2,y+row,2,2,tint.lightened(0.7))
		for i in range(1,divisions):
			box(x+roundi(width_px*float(i)/divisions)-row/2.0,y+row,3,2,INK)
	# Slotted brass end cap and reflected light on the lower lip.
	box(x+6,y+height_px+2,roundi((width_px-20)*fill),2,Color(tint,0.32))
	for i in 3:
		box(x+width_px+5-i*2,y+i*4,3,4,COPPER)
		box(x+width_px+5-i*2,y+i*4,2,2,Color("ffd08a"))

func hub(tint: Color) -> void:
	plate(0,0,60,58,14,INK)
	plate(2,2,56,52,12,STEEL)
	plate(4,2,52,48,12,EDGE)
	plate(4,6,52,46,10,Color("34465b"))
	plate(8,8,44,40,10,INK)
	plate(10,10,40,36,10,tint.darkened(0.62))
	plate(12,12,36,32,8,Color("101e2a"))
	for x in [4,50]:
		box(x,20,6,16,INK)
		box(x,22,6,10,COPPER)
		box(x,22,6,2,Color("ffe2ab"))
	for p in [Vector2(14,6),Vector2(42,6),Vector2(14,46),Vector2(42,46)]:
		box(p.x,p.y,4,4,INK)
		box(p.x,p.y,2,2,EDGE)
	if mechanical:
		plate(18,18,24,20,4,COPPER)
		box(20,24,20,8,INK)
		box(22,26,16,3,power)
		box(26,36,8,4,STEEL)
	else:
		for r in [12,16,20]:
			draw_circle(Vector2(30,28),r,Color(tint,0.09))
		box(26,16,8,24,tint)
		box(18,24,24,8,tint)
		box(26,16,8,2,Color.WHITE)
		box(18,24,8,2,Color.WHITE)
		box(34,24,8,2,Color.WHITE)

func _draw() -> void:
	var tint := COPPER if mechanical else blood
	if low():
		tint = tint.lerp(Color("ffb49c"),0.32 + 0.32 * sin(pulse))
		draw_circle(Vector2(30,28),34,Color(tint,0.15 + sin(pulse)*0.09))
	tint = tint.lerp(MINT if flash > 0 else Color.WHITE,absf(flash)*0.78)
	rail(10,218,16,shown_hp,tint,1)
	rail(36,178,8,shown_energy,power,sections)
	for x in [62, 208]:
		plate(x,0,42,10,4,INK)
		box(x+4,2,34,4,STEEL)
		box(x+6,2,30,2,EDGE)
		for i in 3:
			box(x+8+10*i,4,4,4,INK)
	for i in 9:
		box(110+10*i,4,6,2,STEEL)
	for i in 4:
		box(76+i*48,26,2,4,INK)
	hub(tint)
	if mechanical:
		draw_string(ThemeDB.fallback_font,Vector2(62,68),"HULL   /   BATTERY",0,-1,12,COPPER)
	else:
		plate(56,50,22+slots*18,24,6,INK)
		draw_string(ThemeDB.fallback_font,Vector2(63,66),"V",0,-1,12,MINT)
		for i in slots:
			draw_set_transform(Vector2(86+i*18,62))
			Supply.capsule(self, i < capsules)
		draw_set_transform(Vector2.ZERO)
	var x := 6
	for kind in indicators:
		plate(x,78,54,20,4,INK)
		draw_string(ThemeDB.fallback_font,Vector2(x+4,92),SYMBOLS[kind],0,-1,11,Color.WHITE)
		box(x+24,86,26,4,STEEL)
		box(x+24,86,roundi(26*indicators[kind]),4,COPPER if kind == &"temperature" else power)
		x += 58
	for icon in statuses.values():
		draw_texture_rect(icon,Rect2(x,78,20,20),false)
		x += 24
