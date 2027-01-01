extends Camera2D

var base_zoom: Vector2
var base_offset: Vector2
var strength: float = 0.0
var remaining: float = 0.0
var duration: float = 0.0


func _ready() -> void:
	base_zoom = zoom
	base_offset = offset


func shake(amount: float, seconds: float) -> void:
	strength = maxf(amount, 0.0)
	duration = maxf(seconds, 0.01)
	remaining = duration


func clear_shake() -> void:
	remaining = 0.0
	zoom = base_zoom
	offset = base_offset
	force_update_scroll()


func _process(delta: float) -> void:
	if remaining <= 0.0:
		return
	remaining = maxf(remaining - delta, 0.0)
	if remaining <= 0.0:
		clear_shake()
		return
	var fade := remaining / duration
	var view_size := get_viewport_rect().size
	# A slight temporary zoom leaves room to shake a one-screen level safely.
	var padding := 1.0 + 4.0 * strength * fade / maxf(minf(view_size.x, view_size.y), 1.0)
	zoom = base_zoom * padding
	offset = base_offset
	force_update_scroll()
	var center := get_screen_center_position()
	var half_view := view_size / zoom * 0.5
	var displacement := Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * strength * fade
	displacement.x = clampf(displacement.x, limit_left + half_view.x - center.x, limit_right - half_view.x - center.x)
	displacement.y = clampf(displacement.y, limit_top + half_view.y - center.y, limit_bottom - half_view.y - center.y)
	offset = base_offset + displacement
	force_update_scroll()
