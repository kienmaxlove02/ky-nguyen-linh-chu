class_name FantasyBackdrop
extends Control

## Vẽ nền kỳ ảo procedural cho 16:9 (và tự ưu tiên nạp ảnh PNG từ res://assets/bg/<bg_key>.png nếu có)
@export var bg_key: String = "town_lobby"
@export var mode: String = "town" # "town", "battle", "tower", "arena", "summon", "element"
@export var accent_color: Color = Color(0.85, 0.45, 0.20, 1.0)

var _tex: Texture2D = null
var _time: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_try_load_texture()
	queue_redraw()


func set_backdrop(p_mode: String, p_key: String = "", p_accent: Color = Color(0.85, 0.45, 0.20, 1.0)) -> void:
	mode = p_mode
	bg_key = p_key
	accent_color = p_accent
	_try_load_texture()
	queue_redraw()


func _try_load_texture() -> void:
	_tex = null
	if not bg_key.is_empty():
		var path: String = "res://assets/bg/%s.png" % bg_key
		if ResourceLoader.exists(path):
			_tex = load(path) as Texture2D
	set_process(_tex == null)


func _process(delta: float) -> void:
	if _tex != null:
		set_process(false)
		return
	_time += delta
	if is_visible_in_tree():
		queue_redraw()


func _draw() -> void:
	if size.x <= 2.0 or size.y <= 2.0:
		return
	var rect: Rect2 = Rect2(Vector2.ZERO, size)
	if _tex != null:
		draw_texture_rect(_tex, rect, false)
		# Phủ tối nhẹ để HUD luôn nổi bật
		draw_rect(rect, Color(0.05, 0.04, 0.03, 0.22))
		return

	match mode:
		"town":
			_draw_town_sky_island(rect)
		"battle":
			_draw_battle_temple(rect)
		"tower":
			_draw_tower_sky(rect)
		"arena":
			_draw_arena_colosseum(rect)
		"summon":
			_draw_summon_altar(rect)
		"element":
			_draw_elemental_cavern(rect)
		_:
			_draw_town_sky_island(rect)


func _draw_vertical_gradient(rect: Rect2, top_col: Color, mid_col: Color, bot_col: Color) -> void:
	var steps: int = 18
	var h: float = rect.size.y / float(steps)
	for i: int in range(steps):
		var t: float = float(i) / float(steps - 1)
		var c: Color = top_col.lerp(mid_col, t * 2.0) if t < 0.5 else mid_col.lerp(bot_col, (t - 0.5) * 2.0)
		draw_rect(Rect2(0.0, float(i) * h, rect.size.x, h + 1.5), c)


func _draw_town_sky_island(rect: Rect2) -> void:
	_draw_vertical_gradient(
		rect,
		Color(0.11, 0.16, 0.29, 1.0),
		Color(0.26, 0.24, 0.34, 1.0),
		Color(0.14, 0.11, 0.09, 1.0)
	)
	var w: float = rect.size.x
	var h: float = rect.size.y

	# Vầng sáng mặt trời hoàng hôn sau đảo trời
	var sun_pos: Vector2 = Vector2(w * 0.52, h * 0.26)
	draw_circle(sun_pos, 180.0, Color(0.98, 0.72, 0.32, 0.10))
	draw_circle(sun_pos, 110.0, Color(1.0, 0.80, 0.42, 0.16))
	draw_circle(sun_pos, 52.0, Color(1.0, 0.90, 0.64, 0.26))

	# Đám mây bay chậm
	var drift: float = sin(_time * 0.35) * 18.0
	draw_circle(Vector2(w * 0.18 + drift, h * 0.24), 56.0, Color(0.95, 0.88, 0.78, 0.09))
	draw_circle(Vector2(w * 0.23 + drift, h * 0.25), 42.0, Color(0.95, 0.88, 0.78, 0.08))
	draw_circle(Vector2(w * 0.82 - drift, h * 0.22), 62.0, Color(0.95, 0.86, 0.74, 0.09))

	# Đảo trời lớn ở trung tâm (nền cho các công trình)
	var island: PackedVector2Array = PackedVector2Array([
		Vector2(w * 0.06, h * 0.52),
		Vector2(w * 0.22, h * 0.40),
		Vector2(w * 0.50, h * 0.36),
		Vector2(w * 0.78, h * 0.41),
		Vector2(w * 0.94, h * 0.54),
		Vector2(w * 0.84, h * 0.84),
		Vector2(w * 0.50, h * 0.92),
		Vector2(w * 0.16, h * 0.84),
	])
	draw_colored_polygon(island, Color(0.20, 0.16, 0.13, 0.92))
	draw_polyline(island, Color(0.76, 0.58, 0.28, 0.45), 3.0)

	# Con đường đá tỏa ra từ trung tâm đảo
	var road_center: Vector2 = Vector2(w * 0.50, h * 0.58)
	draw_circle(road_center, 74.0, Color(0.32, 0.26, 0.20, 0.85))
	draw_arc(road_center, 74.0, 0.0, TAU, 36, Color(0.86, 0.70, 0.36, 0.55), 3.0)
	draw_line(road_center, Vector2(w * 0.20, h * 0.50), Color(0.38, 0.31, 0.23, 0.7), 16.0)
	draw_line(road_center, Vector2(w * 0.80, h * 0.50), Color(0.38, 0.31, 0.23, 0.7), 16.0)
	draw_line(road_center, Vector2(w * 0.50, h * 0.28), Color(0.38, 0.31, 0.23, 0.7), 14.0)
	draw_line(road_center, Vector2(w * 0.22, h * 0.78), Color(0.38, 0.31, 0.23, 0.7), 14.0)

	# Hạt linh khí bay lơ lửng
	for i: int in range(16):
		var px: float = fmod(float(i * 97) + _time * 10.0, w)
		var py: float = h * 0.18 + fmod(float(i * 53) + sin(_time + float(i)) * 14.0, h * 0.65)
		draw_circle(Vector2(px, py), 2.5, Color(1.0, 0.88, 0.52, 0.42))


func _draw_battle_temple(rect: Rect2) -> void:
	_draw_vertical_gradient(
		rect,
		Color(0.08, 0.07, 0.13, 1.0),
		Color(0.16, 0.12, 0.17, 1.0),
		Color(0.10, 0.08, 0.07, 1.0)
	)
	var w: float = rect.size.x
	var h: float = rect.size.y

	# Trụ đá đền cổ phía sau
	for x_frac: float in [0.10, 0.28, 0.72, 0.90]:
		var px: float = w * x_frac
		draw_rect(Rect2(px - 22.0, h * 0.10, 44.0, h * 0.34), Color(0.13, 0.11, 0.15, 0.85))
		draw_rect(Rect2(px - 28.0, h * 0.10, 56.0, 12.0), Color(0.30, 0.24, 0.19, 0.75))

	# Sàn đá phối cảnh 2.5D
	var floor_poly: PackedVector2Array = PackedVector2Array([
		Vector2(w * 0.03, h * 0.88),
		Vector2(w * 0.12, h * 0.34),
		Vector2(w * 0.88, h * 0.34),
		Vector2(w * 0.97, h * 0.88),
	])
	draw_colored_polygon(floor_poly, Color(0.17, 0.14, 0.13, 0.95))
	draw_polyline(floor_poly, Color(0.68, 0.52, 0.26, 0.55), 3.0)

	# Lưới sàn đá chia 2 bên Trái (Ta) - Phải (Địch)
	draw_line(Vector2(w * 0.50, h * 0.34), Vector2(w * 0.50, h * 0.88), Color(0.86, 0.68, 0.32, 0.32), 2.5)
	for row_t: float in [0.48, 0.62, 0.76]:
		draw_line(Vector2(w * 0.09, h * row_t), Vector2(w * 0.91, h * row_t), Color(0.45, 0.38, 0.32, 0.22), 1.5)

	# Vòng phép trung tâm phát sáng nhẹ
	var c_pos: Vector2 = Vector2(w * 0.50, h * 0.60)
	var pulse: float = 0.12 + 0.06 * sin(_time * 2.0)
	draw_circle(c_pos, 96.0, Color(0.18, 0.68, 0.65, pulse * 0.5))
	draw_arc(c_pos, 92.0, 0.0, TAU, 40, Color(0.86, 0.70, 0.36, 0.35), 2.0)


func _draw_tower_sky(rect: Rect2) -> void:
	_draw_vertical_gradient(rect, Color(0.08, 0.10, 0.20, 1.0), Color(0.18, 0.14, 0.24, 1.0), Color(0.10, 0.08, 0.07, 1.0))
	var w: float = rect.size.x
	var h: float = rect.size.y
	# Hào quang sau ngọn tháp bên trái
	draw_circle(Vector2(w * 0.28, h * 0.45), 230.0, Color(0.95, 0.72, 0.28, 0.08))
	draw_circle(Vector2(w * 0.28, h * 0.45), 140.0, Color(0.24, 0.78, 0.74, 0.10))


func _draw_arena_colosseum(rect: Rect2) -> void:
	_draw_vertical_gradient(rect, Color(0.22, 0.11, 0.09, 1.0), Color(0.16, 0.11, 0.10, 1.0), Color(0.09, 0.07, 0.06, 1.0))
	var w: float = rect.size.x
	var h: float = rect.size.y
	draw_circle(Vector2(w * 0.5, h * 0.18), 240.0, Color(0.96, 0.56, 0.22, 0.10))


func _draw_summon_altar(rect: Rect2) -> void:
	_draw_vertical_gradient(rect, Color(0.07, 0.08, 0.18, 1.0), Color(0.14, 0.11, 0.24, 1.0), Color(0.08, 0.06, 0.10, 1.0))
	var w: float = rect.size.x
	var h: float = rect.size.y
	var center: Vector2 = Vector2(w * 0.32, h * 0.52)
	var rot: float = _time * 0.4
	draw_circle(center, 190.0, Color(0.22, 0.74, 0.72, 0.08))
	draw_arc(center, 165.0, rot, rot + TAU * 0.85, 48, Color(0.96, 0.78, 0.32, 0.45), 3.0)
	draw_arc(center, 120.0, -rot, -rot + TAU * 0.8, 36, Color(0.32, 0.90, 0.86, 0.45), 2.5)


func _draw_elemental_cavern(rect: Rect2) -> void:
	var dark: Color = Color(accent_color.r * 0.16, accent_color.g * 0.16, accent_color.b * 0.16, 1.0)
	var mid: Color = Color(accent_color.r * 0.30, accent_color.g * 0.30, accent_color.b * 0.30, 1.0)
	_draw_vertical_gradient(rect, dark, mid, Color(0.08, 0.06, 0.05, 1.0))
	var center: Vector2 = Vector2(rect.size.x * 0.50, rect.size.y * 0.46)
	draw_circle(center, 210.0, Color(accent_color.r, accent_color.g, accent_color.b, 0.14))
	draw_arc(center, 130.0, 0.0, TAU, 40, Color(accent_color.r, accent_color.g, accent_color.b, 0.38), 3.0)
