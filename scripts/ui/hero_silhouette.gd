class_name HeroSilhouette
extends Control

## Hiển thị ảnh nhân vật thật (assets/portraits/<hero_id>.png) hoặc biểu tượng chiến binh cách điệu theo Hệ & Nghề
var hero_id: String = ""
var element: GameEnums.Element = GameEnums.Element.FIRE
var hero_class: GameEnums.HeroClass = GameEnums.HeroClass.WARRIOR
var rarity: GameEnums.Rarity = GameEnums.Rarity.R
var is_boss: bool = false
var flip_x: bool = false
var _tex: Texture2D = null


func setup(p_hero_id: String, p_el: GameEnums.Element, p_class: GameEnums.HeroClass, p_rarity: GameEnums.Rarity, p_boss: bool = false, p_flip_x: bool = false) -> void:
	hero_id = p_hero_id
	element = p_el
	hero_class = p_class
	rarity = p_rarity
	is_boss = p_boss
	flip_x = p_flip_x
	_tex = GameState.get_hero_portrait_texture(hero_id)
	queue_redraw()


func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	if w <= 2.0 or h <= 2.0:
		return

	var el_col: Color = GameEnums.element_color(element)
	var rar_col: Color = GameEnums.rarity_color(rarity)

	# Bệ vòng phép dưới chân
	var base_c: Vector2 = Vector2(w * 0.5, h * 0.88)
	draw_circle(base_c, minf(w, h) * 0.30, Color(el_col.r, el_col.g, el_col.b, 0.24))
	draw_arc(base_c, minf(w, h) * 0.28, 0.0, TAU, 28, Color(rar_col.r, rar_col.g, rar_col.b, 0.72), 2.2)

	if _tex != null:
		var pad: float = 2.0
		var side: float = maxf(8.0, minf(w - pad * 2.0, h - pad * 2.0))
		var rx: float = (w - side) * 0.5
		var ry: float = (h - side) * 0.5
		if flip_x:
			draw_set_transform(Vector2(rx + side, ry), 0.0, Vector2(-1.0, 1.0))
			draw_texture_rect(_tex, Rect2(Vector2.ZERO, Vector2(side, side)), false)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		else:
			draw_texture_rect(_tex, Rect2(rx, ry, side, side), false)
		return

	# Vẽ hình bóng nhân vật kỳ ảo theo Nghề + màu Hệ
	var cx: float = w * 0.5
	var cy: float = h * 0.52
	var sc: float = minf(w, h) * 0.0085

	# Hào quang sau lưng
	draw_circle(Vector2(cx, cy - 8.0 * sc), 38.0 * sc, Color(el_col.r, el_col.g, el_col.b, 0.24))
	if rarity == GameEnums.Rarity.SSR or is_boss:
		draw_arc(Vector2(cx, cy - 8.0 * sc), 42.0 * sc, 0.0, TAU, 24, Color(1.0, 0.84, 0.30, 0.72), 2.2)

	# Áo choàng / thân hình
	var cloak_col: Color = Color(el_col.r * 0.55, el_col.g * 0.55, el_col.b * 0.55, 1.0)
	var body_poly: PackedVector2Array = PackedVector2Array([
		Vector2(cx - 22.0 * sc, cy + 32.0 * sc),
		Vector2(cx - 14.0 * sc, cy - 10.0 * sc),
		Vector2(cx + 14.0 * sc, cy - 10.0 * sc),
		Vector2(cx + 22.0 * sc, cy + 32.0 * sc),
	])
	draw_colored_polygon(body_poly, cloak_col)
	draw_polyline(body_poly, rar_col, 1.8)

	# Đầu & giáp vai
	draw_circle(Vector2(cx, cy - 22.0 * sc), 12.0 * sc, Color(0.95, 0.88, 0.78, 1.0))
	draw_arc(Vector2(cx, cy - 22.0 * sc), 12.0 * sc, PI, TAU, 16, el_col, 4.0 * sc)

	# Vũ khí đặc trưng theo 5 Nghề
	var wp_col: Color = Color(0.98, 0.90, 0.64, 1.0)
	match hero_class:
		GameEnums.HeroClass.WARRIOR:
			# Khiên + đại kiếm
			draw_rect(Rect2(cx - 32.0 * sc, cy - 6.0 * sc, 16.0 * sc, 28.0 * sc), el_col)
			draw_line(Vector2(cx + 22.0 * sc, cy + 16.0 * sc), Vector2(cx + 30.0 * sc, cy - 34.0 * sc), wp_col, 4.5 * sc)
		GameEnums.HeroClass.ASSASSIN:
			# Song đoản đao chéo sáng
			draw_line(Vector2(cx - 28.0 * sc, cy + 12.0 * sc), Vector2(cx - 6.0 * sc, cy - 24.0 * sc), wp_col, 3.2 * sc)
			draw_line(Vector2(cx + 28.0 * sc, cy + 12.0 * sc), Vector2(cx + 6.0 * sc, cy - 24.0 * sc), wp_col, 3.2 * sc)
		GameEnums.HeroClass.ARCHER:
			# Cung dài cong
			draw_arc(Vector2(cx + 12.0 * sc, cy), 26.0 * sc, -PI * 0.45, PI * 0.45, 16, wp_col, 3.5 * sc)
			draw_line(Vector2(cx + 14.0 * sc, cy - 25.0 * sc), Vector2(cx + 14.0 * sc, cy + 25.0 * sc), Color(0.9, 0.95, 1.0, 0.8), 1.5 * sc)
		GameEnums.HeroClass.MAGE:
			# Quyền trượng phép & cầu năng lượng
			draw_line(Vector2(cx + 22.0 * sc, cy + 30.0 * sc), Vector2(cx + 22.0 * sc, cy - 26.0 * sc), Color(0.65, 0.46, 0.24, 1.0), 3.5 * sc)
			draw_circle(Vector2(cx + 22.0 * sc, cy - 30.0 * sc), 9.0 * sc, el_col.lightened(0.35))
		GameEnums.HeroClass.PRIEST:
			# Thánh trượng hình chữ thập / vầng hào quang
			draw_line(Vector2(cx + 22.0 * sc, cy + 28.0 * sc), Vector2(cx + 22.0 * sc, cy - 24.0 * sc), wp_col, 3.2 * sc)
			draw_line(Vector2(cx + 14.0 * sc, cy - 16.0 * sc), Vector2(cx + 30.0 * sc, cy - 16.0 * sc), wp_col, 3.2 * sc)
			draw_circle(Vector2(cx, cy - 38.0 * sc), 6.0 * sc, Color(0.55, 0.98, 0.72, 0.85))
