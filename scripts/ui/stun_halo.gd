class_name StunHalo
extends Control

## Vòng sao quay 3 cánh trên đầu tướng khi dính trạng thái Choáng (STUN).
## Chỉ bật _process khi visible = true để tiết kiệm CPU trên Android.

var _angle: float = 0.0
var _active: bool = false


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	set_process(false)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = _active
	set_process(_active)


func set_stunned(enabled: bool) -> void:
	if _active == enabled and visible == enabled:
		return
	_active = enabled
	visible = enabled
	set_process(enabled)
	if enabled:
		queue_redraw()


func _process(delta: float) -> void:
	if not _active:
		set_process(false)
		return
	if not is_visible_in_tree():
		return
	_angle = fmod(_angle + delta * 3.6, TAU)
	queue_redraw()


func _draw() -> void:
	if not _active:
		return
	var cx: float = size.x * 0.5
	var cy: float = minf(22.0, size.y * 0.16)
	var rx: float = clampf(size.x * 0.24, 22.0, 42.0)
	var ry: float = rx * 0.34

	# Vòng quỹ đạo mờ nhẹ
	var ring_pts: PackedVector2Array = PackedVector2Array()
	for i: int in range(25):
		var a: float = (float(i) / 24.0) * TAU
		ring_pts.append(Vector2(cx + cos(a) * rx, cy + sin(a) * ry))
	draw_polyline(ring_pts, Color(1.0, 0.88, 0.34, 0.45), 1.6, true)

	# 3 ngôi sao vàng quay quanh trục elip
	for s_idx: int in range(3):
		var a: float = _angle + float(s_idx) * (TAU / 3.0)
		var sx: float = cx + cos(a) * rx
		var sy: float = cy + sin(a) * ry
		var depth_scale: float = 0.78 + 0.32 * ((sin(a) + 1.0) * 0.5)
		var star_r: float = 7.5 * depth_scale
		_draw_four_point_star(Vector2(sx, sy), star_r, Color(1.0, 0.92, 0.32, 0.96), Color(1.0, 0.98, 0.84, 1.0))


func _draw_four_point_star(center: Vector2, radius: float, outer_col: Color, core_col: Color) -> void:
	var inner: float = radius * 0.34
	var pts: PackedVector2Array = PackedVector2Array([
		center + Vector2(0.0, -radius),
		center + Vector2(inner, -inner),
		center + Vector2(radius, 0.0),
		center + Vector2(inner, inner),
		center + Vector2(0.0, radius),
		center + Vector2(-inner, inner),
		center + Vector2(-radius, 0.0),
		center + Vector2(-inner, -inner),
	])
	draw_colored_polygon(pts, outer_col)
	draw_circle(center, inner * 0.85, core_col)
