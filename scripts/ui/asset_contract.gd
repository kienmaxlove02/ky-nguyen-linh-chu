class_name AssetContract
extends RefCounted

## Quản lý toàn bộ hợp đồng asset từ ChatGPT/Codex với fallback procedural an toàn 100%:
## - assets/vfx/        : slash, arrow, orb, impact, ring, beam, spark, smoke (.png, 512x512, nền đen, blend Add)
## - assets/ui/status/  : stun, burn, poison, def_down, atk_down, spd_down, shield (.png, 128x128, trong suốt)
## - assets/ui/         : btn_primary, btn_secondary, panel_dark (384x128, 9-slice),
##                        frame_r, frame_sr, frame_ssr (256x256), red_dot (64x64)
## - assets/poses/      : <hero_id>_cast.png (512x512, trong suốt)

static var _tex_cache: Dictionary = {} # path -> Texture2D or null
static var _vfx_fallback_cache: Dictionary = {} # vfx_name -> ImageTexture
static var _red_dot_fallback: ImageTexture = null


static func _load_optional(path: String) -> Texture2D:
	if _tex_cache.has(path):
		return _tex_cache[path] as Texture2D
	var tex: Texture2D = null
	if ResourceLoader.exists(path):
		tex = load(path) as Texture2D
	_tex_cache[path] = tex
	return tex


static func has_vfx_texture(vfx_name: String) -> bool:
	var key: String = vfx_name.strip_edges().to_lower()
	return _load_optional("res://assets/vfx/%s.png" % key) != null


static func get_vfx_texture(vfx_name: String) -> Texture2D:
	var key: String = vfx_name.strip_edges().to_lower()
	var external: Texture2D = _load_optional("res://assets/vfx/%s.png" % key)
	if external != null:
		return external
	if _vfx_fallback_cache.has(key):
		return _vfx_fallback_cache[key] as Texture2D
	var generated: ImageTexture = _generate_vfx_fallback(key)
	_vfx_fallback_cache[key] = generated
	return generated


static func get_status_icon(status_key: String) -> Texture2D:
	var key: String = status_key.strip_edges().to_lower()
	return _load_optional("res://assets/ui/status/%s.png" % key)


static func status_key_from_tag(tag_text: String) -> String:
	match tag_text.strip_edges():
		"Choáng":
			return "stun"
		"Đốt":
			return "burn"
		"Độc":
			return "poison"
		"DEF-":
			return "def_down"
		"ATK-":
			return "atk_down"
		"Chậm":
			return "spd_down"
		"Khiên":
			return "shield"
		"ATK+":
			return "atk_up"
		"DEF+":
			return "def_up"
		_:
			return ""


static func get_ui_texture(ui_name: String) -> Texture2D:
	return _load_optional("res://assets/ui/%s.png" % ui_name.strip_edges().to_lower())


static func get_svg_icon(icon_name: String) -> Texture2D:
	return _load_optional("res://assets/ui/icons/%s.svg" % icon_name.strip_edges().to_lower())


static func get_rarity_frame(rarity: GameEnums.Rarity) -> Texture2D:
	match rarity:
		GameEnums.Rarity.SSR:
			return get_ui_texture("frame_ssr")
		GameEnums.Rarity.SR:
			return get_ui_texture("frame_sr")
		_:
			return get_ui_texture("frame_r")


static func get_red_dot_texture() -> Texture2D:
	var ext: Texture2D = get_ui_texture("red_dot")
	if ext != null:
		return ext
	if _red_dot_fallback != null:
		return _red_dot_fallback
	var img: Image = Image.create_empty(32, 32, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y: int in range(32):
		for x: int in range(32):
			var d: float = Vector2(float(x) - 15.5, float(y) - 15.5).length()
			if d <= 12.0:
				img.set_pixel(x, y, Color(0.96, 0.20, 0.18, 1.0))
			elif d <= 14.5:
				img.set_pixel(x, y, Color(1.0, 0.92, 0.80, 1.0))
	_red_dot_fallback = ImageTexture.create_from_image(img)
	return _red_dot_fallback


static func get_cast_pose_texture(hero_id: String) -> Texture2D:
	if hero_id.is_empty():
		return null
	var pose: Texture2D = _load_optional("res://assets/poses/%s_cast.png" % hero_id)
	if pose != null:
		return pose
	return _load_optional("res://assets/portraits/%s.png" % hero_id)


static func has_cast_pose(hero_id: String) -> bool:
	if hero_id.is_empty():
		return false
	return _load_optional("res://assets/poses/%s_cast.png" % hero_id) != null


static func get_attack_pose_texture(hero_id: String) -> Texture2D:
	if hero_id.is_empty():
		return null
	return _load_optional("res://assets/sprites/%s_attack.png" % hero_id)


static func get_hurt_pose_texture(hero_id: String) -> Texture2D:
	if hero_id.is_empty():
		return null
	return _load_optional("res://assets/sprites/%s_hurt.png" % hero_id)


static func _generate_vfx_fallback(vfx_name: String) -> ImageTexture:
	# Vẽ texture 128x128 trắng/xám trên NỀN ĐEN THUẦN khớp 100% hợp đồng additive VFX
	var sz: int = 128
	var half: float = float(sz) * 0.5
	var img: Image = Image.create_empty(sz, sz, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 1.0))

	for y: int in range(sz):
		for x: int in range(sz):
			var nx: float = (float(x) - half) / half # -1..1
			var ny: float = (float(y) - half) / half
			var r: float = sqrt(nx * nx + ny * ny)
			var val: float = 0.0

			match vfx_name:
				"slash":
					# Vệt chém lưỡi liềm cong sắc nét
					var arc_d: float = absf(r - 0.68)
					var arc_mask: float = clampf(1.0 - arc_d / 0.18, 0.0, 1.0)
					var angle: float = atan2(ny, nx)
					var sweep: float = clampf(1.0 - absf(angle) / 1.45, 0.0, 1.0)
					val = pow(arc_mask, 1.6) * pow(sweep, 0.85)
				"arrow":
					# Mũi tên ánh sáng hướng sang phải (+X)
					var shaft: float = clampf(1.0 - absf(ny) / 0.14, 0.0, 1.0) * clampf((nx + 0.92) / 1.75, 0.0, 1.0)
					var tip: float = clampf(1.0 - (absf(ny) * 2.2 + maxf(0.0, nx - 0.35) * 1.4), 0.0, 1.0)
					if nx > 0.2 and nx < 0.95:
						val = maxf(shaft, tip * 1.15)
					else:
						val = shaft * 0.85
				"orb":
					# Quả cầu năng lượng tâm sáng rực
					val = clampf(pow(maxf(0.0, 1.0 - r), 2.1) * 1.35, 0.0, 1.0)
				"impact":
					# Tia nổ va chạm 8 cánh
					var angle_i: float = atan2(ny, nx)
					var rays: float = pow(absf(cos(angle_i * 4.0)), 3.0)
					var core_i: float = pow(maxf(0.0, 1.0 - r * 1.15), 2.0)
					var star_i: float = rays * pow(maxf(0.0, 1.0 - r), 1.3)
					val = clampf(core_i + star_i * 0.9, 0.0, 1.0)
				"ring":
					# Vòng sóng xung kích đồng tâm
					var ring_d: float = absf(r - 0.72)
					val = pow(clampf(1.0 - ring_d / 0.16, 0.0, 1.0), 1.8)
				"beam":
					# Chùm tia năng lượng ngang kéo dài
					var y_band: float = pow(clampf(1.0 - absf(ny) / 0.32, 0.0, 1.0), 1.9)
					var x_fade: float = clampf(1.0 - pow(absf(nx), 4.0), 0.0, 1.0)
					val = y_band * x_fade
				"spark":
					# Tia lóe hình thoi 4 cánh sắc
					var cross_h: float = pow(clampf(1.0 - absf(ny) / 0.12, 0.0, 1.0), 2.0) * clampf(1.0 - absf(nx), 0.0, 1.0)
					var cross_v: float = pow(clampf(1.0 - absf(nx) / 0.12, 0.0, 1.0), 2.0) * clampf(1.0 - absf(ny), 0.0, 1.0)
					var center_s: float = pow(maxf(0.0, 1.0 - r * 2.0), 2.0)
					val = clampf(maxf(maxf(cross_h, cross_v), center_s), 0.0, 1.0)
				"smoke":
					# Đám khói mềm tỏa tròn
					var puff: float = pow(maxf(0.0, 1.0 - r), 1.65)
					var wave: float = 0.78 + 0.22 * sin(nx * 5.0) * cos(ny * 5.0)
					val = clampf(puff * wave * 0.82, 0.0, 1.0)
				_:
					val = clampf(pow(maxf(0.0, 1.0 - r), 2.0), 0.0, 1.0)

			if val > 0.004:
				img.set_pixel(x, y, Color(val, val, val, 1.0))

	return ImageTexture.create_from_image(img)
