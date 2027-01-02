extends Area2D

enum Kind { CAPSULE, CELL }
@export var kind := Kind.CAPSULE
@export_range(1, 12) var amount := 1
var clock := 0.0

func _ready() -> void:
	body_entered.connect(collect)

func collect(body: Node) -> void:
	if not body.has_method("collect_capsules") or body.is_dead or amount <= 0:
		return
	if kind == Kind.CAPSULE:
		amount -= body.collect_capsules(amount)
	else:
		amount -= body.get_node("SwordCombat").collect_cells(amount)
	if amount == 0:
		queue_free()

func _process(delta: float) -> void:
	clock += delta
	queue_redraw()

static func capsule(canvas: CanvasItem, filled: bool) -> void:
	var rim := Color("d3efed") if filled else Color("526576")
	canvas.draw_rect(Rect2(-5,-10,10,20), Color("07121e"))
	canvas.draw_rect(Rect2(-7,-8,14,16), Color("07121e"))
	canvas.draw_rect(Rect2(-3,-8,6,16), rim)
	canvas.draw_rect(Rect2(-5,-6,10,12), rim)
	canvas.draw_rect(Rect2(-5,-1,10,2), Color("142332"))
	canvas.draw_rect(Rect2(-4,1,8,5), Color("12dca7") if filled else Color("1f3041"))
	canvas.draw_rect(Rect2(-1,-7,2,5), Color("075745"))
	canvas.draw_rect(Rect2(-3,-5,6,2), Color("075745"))
	if filled:
		canvas.draw_rect(Rect2(-3,1,2,4), Color("b6ffe5"))

func _draw() -> void:
	var tint := Color("52ffbd") if kind == Kind.CAPSULE else Color("58ecff")
	draw_rect(Rect2(-12,16,24,2), tint)
	draw_set_transform(Vector2(0,roundf(sin(clock * 3) * 3)), 0, Vector2.ONE * 1.5)
	for r in [15,12,10]:
		draw_circle(Vector2.ZERO, r, Color(tint,0.09))
	if kind == Kind.CAPSULE:
		capsule(self, true)
	else:
		draw_rect(Rect2(-7,-10,14,20), Color("0a1725"))
		draw_rect(Rect2(-5,-8,10,16), tint)
		draw_rect(Rect2(-3,-10,6,2), Color.WHITE)
		draw_colored_polygon(PackedVector2Array([Vector2(2,-7),Vector2(-4,1),Vector2(0,1),Vector2(-2,7),Vector2(4,-1),Vector2(0,-1)]), Color("0b2844"))
