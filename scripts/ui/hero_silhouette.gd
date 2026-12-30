class_name HeroSilhouette
extends Control

## Hiển thị ảnh nhân vật thật (assets/portraits/<hero_id>.png) với khung chiến đấu, hào quang hệ,
## bóng chân, vòng lượt hành động, shader unit_fx.gdshader, hoạt ảnh thở và cast pose SSR.

const UNIT_FX_SHADER: Shader = preload("res://shaders/unit_fx.gdshader")

var hero_id: String = ""
var element: GameEnums.Element = GameEnums.Element.FIRE
var hero_class: GameEnums.HeroClass = GameEnums.HeroClass.WARRIOR
var rarity: GameEnums.Rarity = GameEnums.Rarity.R
var is_boss: bool = false
var flip_x: bool = false
var animate_idle: bool = false
var show_battle_frame: bool = false

var _tex: Texture2D = null
var _cast_pose_tex: Texture2D = null
var _frame_tex: Texture2D = null
var _using_cast_pose: bool = false
var _is_dead: bool = false
var _is_active_turn: bool = false
var _anim_time: float = 0.0
var _phase: float = 0.0
var _fx_mat: ShaderMaterial = null
var _skill_glow_val: float = 0.0
var _cast_pose_timer: float = 0.0


func _ready() -> void:
	_phase = randf_range(0.0, TAU)
	_ensure_shader()
	set_process(animate_idle or _cast_pose_timer > 0.0)


func _ensure_shader() -> void:
	if _fx_mat != null:
		return
	_fx_mat = ShaderMaterial.new()
	_fx_mat.shader = UNIT_FX_SHADER
	_fx_mat.set_shader_parameter("hit_flash", 0.0)
	_fx_mat.set_shader_parameter("skill_glow", 0.0)
	_fx_mat.set_shader_parameter("glow_color", GameEnums.element_color(element))
	_fx_mat.set_shader_parameter("grayscale", 0.0)
	material = _fx_mat


func setup(p_hero_id: String, p_el: GameEnums.Element, p_class: GameEnums.HeroClass, p_rarity: GameEnums.Rarity, p_boss: bool = false, p_flip_x: bool = false) -> void:
	hero_id = p_hero_id
	element = p_el
	hero_class = p_class
	rarity = p_rarity
	is_boss = p_boss
	flip_x = p_flip_x
	_is_dead = false
	_is_active_turn = false
	_using_cast_pose = false
	_cast_pose_timer = 0.0
	_tex = GameState.get_hero_portrait_texture(hero_id)
	_cast_pose_tex = AssetContract.get_cast_pose_texture(hero_id) if AssetContract.has_cast_pose(hero_id) else null
	_frame_tex = AssetContract.get_rarity_frame(rarity)
	_ensure_shader()
	_fx_mat.set_shader_parameter("glow_color", GameEnums.element_color(element))
	_fx_mat.set_shader_parameter("grayscale", 0.0)
	_fx_mat.set_shader_parameter("hit_flash", 0.0)
	_fx_mat.set_shader_parameter("skill_glow", 0.0)
	_skill_glow_val = 0.0
	queue_redraw()


func set_idle_animation(enabled: bool) -> void:
	animate_idle = enabled
	set_process(animate_idle or _cast_pose_timer > 0.0)
	if not animate_idle:
		queue_redraw()


func set_active_turn(active: bool) -> void:
	if _is_active_turn == active:
		return
	_is_active_turn = active
	queue_redraw()


func set_hit_flash(val: float) -> void:
	_ensure_shader()
	_fx_mat.set_shader_parameter("hit_flash", clampf(val, 0.0, 1.0))


func set_skill_glow(val: float, col: Color = Color(-1.0, -1.0, -1.0, 1.0)) -> void:
	_ensure_shader()
	_skill_glow_val = clampf(val, 0.0, 1.0)
	var use_col: Color = GameEnums.element_color(element) if col.r < 0.0 else col
	_fx_mat.set_shader_parameter("glow_color", use_col)
	_fx_mat.set_shader_parameter("skill_glow", _skill_glow_val)
	queue_redraw()


func set_dead_state(dead: bool) -> void:
	_is_dead = dead
	_is_active_turn = false
	_ensure_shader()
	_fx_mat.set_shader_parameter("grayscale", 1.0 if dead else 0.0)
	if dead:
		_fx_mat.set_shader_parameter("skill_glow", 0.0)
		_fx_mat.set_shader_parameter("hit_flash", 0.0)
		_skill_glow_val = 0.0
		_using_cast_pose = false
		_cast_pose_timer = 0.0
	queue_redraw()


func play_cast_pose(duration: float = 0.45) -> void:
	if _cast_pose_tex == null or _is_dead:
		return
	_using_cast_pose = true
	_cast_pose_timer = maxf(0.12, duration)
	set_process(true)
	queue_redraw()


func get_active_texture() -> Texture2D:
	return _cast_pose_tex if (_using_cast_pose and _cast_pose_tex != null) else _tex


func _process(delta: float) -> void:
	var needs_redraw: bool = false
	if _cast_pose_timer > 0.0:
		_cast_pose_timer -= delta
		if _cast_pose_timer <= 0.0:
			_cast_pose_timer = 0.0
			_using_cast_pose = false
			needs_redraw = true
	if _is_dead and _cast_pose_timer <= 0.0:
		set_process(false)
		return
	if animate_idle and not _is_dead:
		if is_visible_in_tree():
			_anim_time += delta
			needs_redraw = true
	if not animate_idle and _cast_pose_timer <= 0.0:
		set_process(false)
	if needs_redraw and is_visible_in_tree():
		queue_redraw()


func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	if w <= 2.0 or h <= 2.0:
		return

	var el_col: Color = GameEnums.element_color(element)
	var rar_col: Color = GameEnums.rarity_color(rarity)

	var bob_y: float = 0.0
	var breath_sc: float = 1.0
	if animate_idle and not _is_dead and not UiThemeHelper.is_reduce_motion(self):
		bob_y = sin(_anim_time * 2.9 + _phase) * 2.8
		breath_sc = 1.0 + sin(_anim_time * 2.9 + _phase) * 0.020

	var active_tex: Texture2D = get_active_texture()
	if active_tex != null:
		var pad: float = 4.0
		var side: float = maxf(8.0, minf(w - pad * 2.0, h - pad * 2.0)) * breath_sc
		var rx: float = (w - side) * 0.5
		var ry: float = (h - side) * 0.5 + bob_y

		# Bóng đổ & vòng sáng nền sân (chỉ vẽ gọn ngay dưới chân khung tướng)
		if show_battle_frame and not _is_dead:
			var shadow_rect: Rect2 = Rect2(rx + side * 0.08, ry + side - 5.0, side * 0.84, 10.0)
			draw_rect(shadow_rect, Color(0.02, 0.02, 0.03, 0.52))

			# Vòng hào quang khi đang hành động hoặc đầy Nộ
			var ring_boost: float = maxf(_skill_glow_val, 0.95 if _is_active_turn else 0.0)
			if ring_boost > 0.12 or is_boss:
				var glow_r: Rect2 = Rect2(rx - 4.0, ry - 4.0, side + 8.0, side + 8.0)
				var g_col: Color = Color(1.0, 0.88, 0.34, 0.82) if _is_active_turn else Color(el_col.r, el_col.g, el_col.b, 0.55 + ring_boost * 0.35)
				draw_rect(glow_r, Color(g_col.r, g_col.g, g_col.b, 0.24), true)
				draw_rect(glow_r, g_col, false, 3.0)

		# Nền sẫm gọn sau chân dung (tránh viền thô)
		if show_battle_frame:
			draw_rect(Rect2(rx - 2.0, ry - 2.0, side + 4.0, side + 4.0), Color(0.08, 0.06, 0.05, 0.88))

		if flip_x:
			draw_set_transform(Vector2(rx + side, ry), 0.0, Vector2(-1.0, 1.0))
			draw_texture_rect(active_tex, Rect2(Vector2.ZERO, Vector2(side, side)), false)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		else:
			draw_texture_rect(active_tex, Rect2(rx, ry, side, side), false)

		# Phủ viền chiến đấu theo bậc hiếm + màu hệ (cho tướng trên sân đấu trông sắc nét như thẻ chiến binh)
		if show_battle_frame:
			if _frame_tex != null:
				draw_texture_rect(_frame_tex, Rect2(rx - 3.0, ry - 3.0, side + 6.0, side + 6.0), false)
			else:
				draw_rect(Rect2(rx - 1.0, ry - 1.0, side + 2.0, side + 2.0), rar_col, false, 2.5)
			# Thanh màu hệ mảnh ở cạnh dưới chân dung
			draw_rect(Rect2(rx + 4.0, ry + side - 4.0, side - 8.0, 4.0), el_col)
		return

	# Fallback vẽ hình bóng khi thiếu PNG
	var cx: float = w * 0.5
	var cy: float = h * 0.52 + bob_y
	var sc: float = minf(w, h) * 0.0085 * breath_sc
	draw_circle(Vector2(cx, cy - 8.0 * sc), 38.0 * sc, Color(el_col.r, el_col.g, el_col.b, 0.24 + _skill_glow_val * 0.35))
	var cloak_col: Color = Color(el_col.r * 0.55, el_col.g * 0.55, el_col.b * 0.55, 1.0)
	var body_poly: PackedVector2Array = PackedVector2Array([
		Vector2(cx - 22.0 * sc, cy + 32.0 * sc),
		Vector2(cx - 14.0 * sc, cy - 10.0 * sc),
		Vector2(cx + 14.0 * sc, cy - 10.0 * sc),
		Vector2(cx + 22.0 * sc, cy + 32.0 * sc),
	])
	draw_colored_polygon(body_poly, cloak_col)
	draw_polyline(body_poly, rar_col, 1.8)
	draw_circle(Vector2(cx, cy - 22.0 * sc), 12.0 * sc, Color(0.95, 0.88, 0.78, 1.0))
