class_name HeroSilhouette
extends Control

## Hiển thị nhân vật toàn thân trong suốt trên sân đấu (không khung thẻ vuông) với:
## - Lớp nền sân (bóng đổ bầu dục dưới chân + vòng pháp trận hệ xoay khi tới lượt / đầy Nộ)
## - Sprite nhân vật riêng (HeroSprite) chạy shader 2.5D ghim chân (thở, đung đưa, nghiêng đòn, ép giãn, chớp trắng, tan biến)
## - Chuyển đổi tư thế hành động tự động: IDLE / ATTACK / CAST / HURT (từ assets/sprites/ & assets/poses/)
## - Hào quang trạng thái trên thân: Khiên pha lê (Shield), Lửa thiêu đốt (Burn), Độc tố (Poison)

const UNIT_FX_SHADER: Shader = preload("res://shaders/unit_fx.gdshader")
const VFX_ADD_SHADER: Shader = preload("res://shaders/vfx_additive.gdshader")

var hero_id: String = ""
var element: GameEnums.Element = GameEnums.Element.FIRE
var hero_class: GameEnums.HeroClass = GameEnums.HeroClass.WARRIOR
var rarity: GameEnums.Rarity = GameEnums.Rarity.R
var is_boss: bool = false
var flip_x: bool = false
var animate_idle: bool = false
var show_battle_frame: bool = false # true = chế độ chiến binh đứng tự do trên sân đấu (có bóng chân & pháp trận)

var _tex: Texture2D = null
var _attack_pose_tex: Texture2D = null
var _cast_pose_tex: Texture2D = null
var _hurt_pose_tex: Texture2D = null
var _sprite_rect: TextureRect = null
var _shield_dome_rect: TextureRect = null
var _fx_mat: ShaderMaterial = null

var _pose_mode: String = "idle" # "idle" | "attack" | "cast" | "hurt"
var _pose_timer: float = 0.0
var _is_dead: bool = false
var _is_active_turn: bool = false
var _anim_time: float = 0.0
var _phase: float = 0.0
var _skill_glow_val: float = 0.0
var _has_shield_aura: bool = false
var _has_burn_aura: bool = false
var _has_poison_aura: bool = false
var _lean_val: float = 0.0
var _squash_val: float = 0.0


func _ready() -> void:
	_phase = randf_range(0.0, TAU)
	_ensure_sprite_node()
	_sync_sprite_texture()
	set_process(animate_idle or _pose_timer > 0.0 or _has_burn_aura or _has_poison_aura or _has_shield_aura)


func _ensure_sprite_node() -> void:
	if _sprite_rect == null:
		_sprite_rect = get_node_or_null("HeroSprite") as TextureRect
	if _sprite_rect == null:
		_sprite_rect = TextureRect.new()
		_sprite_rect.name = "HeroSprite"
		_sprite_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		_sprite_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_sprite_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_sprite_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_sprite_rect)
	if _fx_mat == null:
		_fx_mat = ShaderMaterial.new()
		_fx_mat.shader = UNIT_FX_SHADER
		_fx_mat.set_shader_parameter("hit_flash", 0.0)
		_fx_mat.set_shader_parameter("skill_glow", 0.0)
		_fx_mat.set_shader_parameter("glow_color", GameEnums.element_color(element))
		_fx_mat.set_shader_parameter("grayscale", 0.0)
		_fx_mat.set_shader_parameter("anim_time", _phase)
		_fx_mat.set_shader_parameter("idle_amp", 0.0)
		_fx_mat.set_shader_parameter("lean_x", 0.0)
		_fx_mat.set_shader_parameter("squash_y", 0.0)
		_fx_mat.set_shader_parameter("dissolve", 0.0)
		_sprite_rect.material = _fx_mat
	if _shield_dome_rect == null:
		_shield_dome_rect = get_node_or_null("ShieldDomeFx") as TextureRect
	if _shield_dome_rect == null:
		_shield_dome_rect = TextureRect.new()
		_shield_dome_rect.name = "ShieldDomeFx"
		_shield_dome_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		_shield_dome_rect.offset_left = -8.0
		_shield_dome_rect.offset_right = 8.0
		_shield_dome_rect.offset_top = -8.0
		_shield_dome_rect.offset_bottom = 8.0
		_shield_dome_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_shield_dome_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_shield_dome_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_shield_dome_rect.visible = false
		var smat: ShaderMaterial = ShaderMaterial.new()
		smat.shader = VFX_ADD_SHADER
		smat.set_shader_parameter("tint_color", Color(0.55, 0.94, 1.0, 1.0))
		smat.set_shader_parameter("intensity", 1.15)
		smat.set_shader_parameter("alpha_mult", 0.72)
		_shield_dome_rect.material = smat
		add_child(_shield_dome_rect)


func setup(p_hero_id: String, p_el: GameEnums.Element, p_class: GameEnums.HeroClass, p_rarity: GameEnums.Rarity, p_boss: bool = false, p_flip_x: bool = false) -> void:
	hero_id = p_hero_id
	element = p_el
	hero_class = p_class
	rarity = p_rarity
	is_boss = p_boss
	flip_x = p_flip_x
	_is_dead = false
	_is_active_turn = false
	_pose_mode = "idle"
	_pose_timer = 0.0
	_skill_glow_val = 0.0
	_has_shield_aura = false
	_has_burn_aura = false
	_has_poison_aura = false
	_lean_val = 0.0
	_squash_val = 0.0

	_tex = GameState.get_hero_portrait_texture(hero_id)
	_attack_pose_tex = AssetContract.get_attack_pose_texture(hero_id)
	_cast_pose_tex = AssetContract.get_cast_pose_texture(hero_id) if AssetContract.has_cast_pose(hero_id) else null
	_hurt_pose_tex = AssetContract.get_hurt_pose_texture(hero_id)

	_ensure_sprite_node()
	_fx_mat.set_shader_parameter("glow_color", GameEnums.element_color(element))
	_fx_mat.set_shader_parameter("grayscale", 0.0)
	_fx_mat.set_shader_parameter("hit_flash", 0.0)
	_fx_mat.set_shader_parameter("skill_glow", 0.0)
	_fx_mat.set_shader_parameter("lean_x", 0.0)
	_fx_mat.set_shader_parameter("squash_y", 0.0)
	_fx_mat.set_shader_parameter("dissolve", 0.0)

	# Trên sân đấu, mở rộng nhẹ khung sprite để nhân vật đứng lớn và uy phong hơn
	var pad_top: float = -6.0 if show_battle_frame else 2.0
	var pad_bot: float = -4.0 if show_battle_frame else -2.0
	var pad_side: float = -8.0 if show_battle_frame else 2.0
	_sprite_rect.offset_left = pad_side
	_sprite_rect.offset_right = -pad_side
	_sprite_rect.offset_top = pad_top
	_sprite_rect.offset_bottom = pad_bot
	_sprite_rect.flip_h = flip_x

	_sync_sprite_texture()
	queue_redraw()


func _sync_sprite_texture() -> void:
	if _sprite_rect == null:
		return
	var active_tex: Texture2D = get_active_texture()
	_sprite_rect.texture = active_tex
	_sprite_rect.visible = active_tex != null
	_sprite_rect.flip_h = flip_x


func get_active_texture() -> Texture2D:
	match _pose_mode:
		"attack":
			if _attack_pose_tex != null:
				return _attack_pose_tex
			if _cast_pose_tex != null:
				return _cast_pose_tex
		"cast":
			if _cast_pose_tex != null:
				return _cast_pose_tex
			if _attack_pose_tex != null:
				return _attack_pose_tex
		"hurt":
			if _hurt_pose_tex != null:
				return _hurt_pose_tex
	return _tex


func set_idle_animation(enabled: bool) -> void:
	animate_idle = enabled
	_ensure_sprite_node()
	var rm: bool = UiThemeHelper.is_reduce_motion(self)
	_fx_mat.set_shader_parameter("idle_amp", 1.0 if (animate_idle and not _is_dead and not rm) else 0.0)
	_update_processing()
	queue_redraw()


func set_active_turn(active: bool) -> void:
	if _is_active_turn == active:
		return
	_is_active_turn = active
	_update_processing()
	queue_redraw()


func set_hit_flash(val: float) -> void:
	_ensure_sprite_node()
	_fx_mat.set_shader_parameter("hit_flash", clampf(val, 0.0, 1.0))


func set_skill_glow(val: float, col: Color = Color(-1.0, -1.0, -1.0, 1.0)) -> void:
	_ensure_sprite_node()
	_skill_glow_val = clampf(val, 0.0, 1.0)
	var use_col: Color = GameEnums.element_color(element) if col.r < 0.0 else col
	_fx_mat.set_shader_parameter("glow_color", use_col)
	_fx_mat.set_shader_parameter("skill_glow", _skill_glow_val)
	queue_redraw()


func set_lean(val: float) -> void:
	_ensure_sprite_node()
	_lean_val = clampf(val, -0.30, 0.30)
	var dir_sign: float = -1.0 if flip_x else 1.0
	_fx_mat.set_shader_parameter("lean_x", _lean_val * dir_sign)


func set_squash(val: float) -> void:
	_ensure_sprite_node()
	_squash_val = clampf(val, -0.20, 0.20)
	_fx_mat.set_shader_parameter("squash_y", _squash_val)


func set_dissolve(val: float) -> void:
	_ensure_sprite_node()
	_fx_mat.set_shader_parameter("dissolve", clampf(val, 0.0, 1.0))


func set_status_auras(tags: Array[String], has_shield: bool) -> void:
	_has_shield_aura = has_shield or tags.has("Khiên")
	_has_burn_aura = tags.has("Đốt")
	_has_poison_aura = tags.has("Độc")
	_ensure_sprite_node()
	if _shield_dome_rect != null:
		if _has_shield_aura and show_battle_frame and not _is_dead and AssetContract.has_vfx_texture("vfx_shield_dome"):
			_shield_dome_rect.texture = AssetContract.get_vfx_texture("vfx_shield_dome")
			_shield_dome_rect.visible = true
		else:
			_shield_dome_rect.visible = false
	_update_processing()
	queue_redraw()


func set_dead_state(dead: bool) -> void:
	_is_dead = dead
	_is_active_turn = false
	_ensure_sprite_node()
	_fx_mat.set_shader_parameter("grayscale", 1.0 if dead else 0.0)
	if dead:
		_fx_mat.set_shader_parameter("skill_glow", 0.0)
		_fx_mat.set_shader_parameter("hit_flash", 0.0)
		_fx_mat.set_shader_parameter("idle_amp", 0.0)
		_fx_mat.set_shader_parameter("lean_x", 0.0)
		_fx_mat.set_shader_parameter("squash_y", 0.0)
		_skill_glow_val = 0.0
		_pose_mode = "idle"
		_pose_timer = 0.0
		_has_shield_aura = false
		_has_burn_aura = false
		_has_poison_aura = false
		if _shield_dome_rect != null:
			_shield_dome_rect.visible = false
		_sync_sprite_texture()
	_update_processing()
	queue_redraw()


func play_attack_pose(duration: float = 0.30) -> void:
	if _is_dead:
		return
	_pose_mode = "attack"
	_pose_timer = maxf(0.10, duration)
	_sync_sprite_texture()
	_update_processing()


func play_cast_pose(duration: float = 0.48) -> void:
	if _is_dead:
		return
	_pose_mode = "cast"
	_pose_timer = maxf(0.12, duration)
	_sync_sprite_texture()
	_update_processing()


func play_hurt_pose(duration: float = 0.20) -> void:
	if _is_dead:
		return
	_pose_mode = "hurt"
	_pose_timer = maxf(0.08, duration)
	_sync_sprite_texture()
	_update_processing()


func _update_processing() -> void:
	var need: bool = (animate_idle and not _is_dead) or _pose_timer > 0.0 or _is_active_turn or _has_shield_aura or _has_burn_aura or _has_poison_aura
	set_process(need)


func _process(delta: float) -> void:
	if _pose_timer > 0.0:
		_pose_timer -= delta
		if _pose_timer <= 0.0:
			_pose_timer = 0.0
			_pose_mode = "idle"
			_sync_sprite_texture()

	if _is_dead and _pose_timer <= 0.0:
		set_process(false)
		return

	if not is_visible_in_tree():
		return

	_anim_time += delta
	var rm: bool = UiThemeHelper.is_reduce_motion(self)
	if _fx_mat != null:
		_fx_mat.set_shader_parameter("anim_time", _anim_time + _phase)
		_fx_mat.set_shader_parameter("idle_amp", 1.0 if (animate_idle and not _is_dead and not rm) else 0.0)

	if show_battle_frame and (_is_active_turn or _skill_glow_val > 0.12 or is_boss or _has_shield_aura or _has_burn_aura or _has_poison_aura):
		queue_redraw()


func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	if w <= 2.0 or h <= 2.0:
		return

	var el_col: Color = GameEnums.element_color(element)
	var rar_col: Color = GameEnums.rarity_color(rarity)

	# 1. Lớp nền sân đấu: bóng đổ bầu dục mềm dưới chân + vòng pháp trận xoay (không còn khung thẻ vuông!)
	if show_battle_frame and not _is_dead:
		var foot_c: Vector2 = Vector2(w * 0.5, h * 0.90)
		var sh_rx: float = minf(w * 0.36, 56.0)
		var sh_ry: float = sh_rx * 0.28
		_draw_filled_ellipse(foot_c, sh_rx * 1.12, sh_ry * 1.15, Color(0.02, 0.02, 0.04, 0.26))
		_draw_filled_ellipse(foot_c, sh_rx * 0.84, sh_ry * 0.82, Color(0.02, 0.02, 0.04, 0.48))

		# Vòng pháp trận dưới chân khi tới lượt, đầy Nộ hoặc Boss
		var ring_boost: float = maxf(_skill_glow_val, 0.95 if _is_active_turn else 0.0)
		if ring_boost > 0.12 or is_boss:
			var r_col: Color = Color(1.0, 0.88, 0.34, 0.85) if _is_active_turn else Color(el_col.r, el_col.g, el_col.b, 0.65 + ring_boost * 0.30)
			var pulse: float = 1.0 + sin(_anim_time * 5.0 + _phase) * 0.06
			_draw_ellipse_ring(foot_c, sh_rx * 1.24 * pulse, sh_ry * 1.32 * pulse, r_col, 2.5)
			_draw_ellipse_ring(foot_c, sh_rx * 0.95 * pulse, sh_ry * 1.02 * pulse, Color(r_col.r, r_col.g, r_col.b, 0.45), 1.5)
			# Các điểm rune xoay quanh vòng chân
			for k: int in range(4):
				var ang: float = _anim_time * 2.2 + float(k) * (PI * 0.5)
				var pt: Vector2 = foot_c + Vector2(cos(ang) * sh_rx * 1.24 * pulse, sin(ang) * sh_ry * 1.32 * pulse)
				draw_circle(pt, 3.2, r_col)

		# Hào quang trạng thái trực tiếp trên thân tướng
		var body_c: Vector2 = Vector2(w * 0.5, h * 0.50)
		if _has_shield_aura:
			var rad: float = minf(w, h) * 0.44
			draw_circle(body_c, rad, Color(0.28, 0.80, 1.0, 0.12))
			draw_arc(body_c, rad, 0.0, TAU, 32, Color(0.45, 0.90, 1.0, 0.72), 2.5)
		if _has_burn_aura:
			for b_i: int in range(5):
				var bt: float = fmod(_anim_time * 1.8 + float(b_i) * 0.21, 1.0)
				var bx: float = w * (0.28 + float(b_i) * 0.11) + sin(_anim_time * 6.0 + float(b_i)) * 4.0
				var by: float = h * (0.82 - bt * 0.56)
				draw_circle(Vector2(bx, by), 4.0 * (1.0 - bt * 0.6), Color(1.0, 0.46, 0.14, 0.85 * (1.0 - bt)))
		if _has_poison_aura:
			for p_i: int in range(5):
				var pt2: float = fmod(_anim_time * 1.4 + float(p_i) * 0.23, 1.0)
				var px: float = w * (0.30 + float(p_i) * 0.10) + cos(_anim_time * 4.0 + float(p_i)) * 4.0
				var py: float = h * (0.78 - pt2 * 0.50)
				draw_circle(Vector2(px, py), 3.6 * (1.0 - pt2 * 0.5), Color(0.56, 0.94, 0.28, 0.78 * (1.0 - pt2)))

	# 2. Fallback vẽ hình bóng khi thiếu ảnh PNG
	if get_active_texture() == null:
		var cx: float = w * 0.5
		var cy: float = h * 0.52
		var sc: float = minf(w, h) * 0.0085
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


func _draw_filled_ellipse(center: Vector2, rx: float, ry: float, col: Color) -> void:
	var pts: PackedVector2Array = PackedVector2Array()
	var segs: int = 24
	for i: int in range(segs):
		var a: float = float(i) * TAU / float(segs)
		pts.append(center + Vector2(cos(a) * rx, sin(a) * ry))
	draw_colored_polygon(pts, col)


func _draw_ellipse_ring(center: Vector2, rx: float, ry: float, col: Color, width: float) -> void:
	var pts: PackedVector2Array = PackedVector2Array()
	var segs: int = 28
	for i: int in range(segs + 1):
		var a: float = float(i) * TAU / float(segs)
		pts.append(center + Vector2(cos(a) * rx, sin(a) * ry))
	draw_polyline(pts, col, width, true)
