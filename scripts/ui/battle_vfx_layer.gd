class_name BattleVfxLayer
extends Control

## Lớp hiển thị VFX chiến đấu:
## - 8 texture hợp đồng assets/vfx/*.png (blend Add + tô màu từ GameEnums.element_color)
## - 4 mẫu tuyệt kỹ theo SkillTarget (ALL_ENEMIES mưa/sóng, ROW quét hàng, RANDOM tia liên tiếp, SINGLE tụ lực + tia lớn)
## - Pool 14 node CPUParticles2D tái sử dụng (không tạo/xóa liên tục -> giữ 60 FPS trên Android tầm trung)

const VFX_ADD_SHADER: Shader = preload("res://shaders/vfx_additive.gdshader")
const PARTICLE_POOL_SIZE: int = 14

var _active_tweens: Array[Tween] = []
var _fx_root: Control = null
var _pool_root: Node2D = null
var _particle_pool: Array[CPUParticles2D] = []
var _pool_cursor: int = 0
var _soft_dot_tex: ImageTexture = null
var _add_canvas_mat: CanvasItemMaterial = null


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ensure_layers_and_pool()


func _ensure_layers_and_pool() -> void:
	if _fx_root == null:
		_fx_root = Control.new()
		_fx_root.name = "FxSpritesRoot"
		_fx_root.set_anchors_preset(Control.PRESET_FULL_RECT)
		_fx_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_fx_root)
	if _pool_root == null:
		_pool_root = Node2D.new()
		_pool_root.name = "ParticlePoolRoot"
		add_child(_pool_root)
	if _soft_dot_tex == null:
		_soft_dot_tex = _build_soft_dot_texture()
	if _add_canvas_mat == null:
		_add_canvas_mat = CanvasItemMaterial.new()
		_add_canvas_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		_add_canvas_mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	if _particle_pool.is_empty():
		for i: int in range(PARTICLE_POOL_SIZE):
			var p: CPUParticles2D = CPUParticles2D.new()
			p.name = "PooledFx_%d" % i
			p.texture = _soft_dot_tex
			p.material = _add_canvas_mat
			p.one_shot = true
			p.emitting = false
			p.visible = false
			p.explosiveness = 0.85
			p.local_coords = false
			_pool_root.add_child(p)
			_particle_pool.append(p)


func _build_soft_dot_texture() -> ImageTexture:
	var sz: int = 16
	var half: float = 7.5
	var img: Image = Image.create_empty(sz, sz, false, Image.FORMAT_RGBA8)
	for y: int in range(sz):
		for x: int in range(sz):
			var dx: float = (float(x) - half) / half
			var dy: float = (float(y) - half) / half
			var d: float = sqrt(dx * dx + dy * dy)
			var a: float = clampf(pow(maxf(0.0, 1.0 - d), 1.8), 0.0, 1.0)
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, a))
	return ImageTexture.create_from_image(img)


func get_pool_size() -> int:
	_ensure_layers_and_pool()
	return _particle_pool.size()


func clear_all() -> void:
	for tw: Tween in _active_tweens:
		if tw != null and tw.is_valid():
			tw.kill()
	_active_tweens.clear()

	if _fx_root != null:
		for child: Node in _fx_root.get_children():
			child.queue_free()

	for p: CPUParticles2D in _particle_pool:
		if p != null and is_instance_valid(p):
			p.emitting = false
			p.visible = false


func _track_tween(tw: Tween) -> Tween:
	if tw == null:
		return null
	_prune_finished_tweens()
	_active_tweens.append(tw)
	return tw


func _prune_finished_tweens() -> void:
	var kept: Array[Tween] = []
	for tw: Tween in _active_tweens:
		if tw != null and tw.is_valid():
			kept.append(tw)
	_active_tweens = kept


func _acquire_particle() -> CPUParticles2D:
	_ensure_layers_and_pool()
	for i: int in range(_particle_pool.size()):
		var idx: int = (_pool_cursor + i) % _particle_pool.size()
		var cand: CPUParticles2D = _particle_pool[idx]
		if cand != null and is_instance_valid(cand) and not cand.emitting:
			_pool_cursor = (idx + 1) % _particle_pool.size()
			return cand
	var fallback: CPUParticles2D = _particle_pool[_pool_cursor]
	_pool_cursor = (_pool_cursor + 1) % _particle_pool.size()
	if fallback != null and is_instance_valid(fallback):
		fallback.emitting = false
		return fallback
	return null


# === POOLED CPUPARTICLES2D EMITTERS ===

func emit_impact_particles(pos: Vector2, col: Color, is_crit: bool, speed_mult: float) -> void:
	if not is_inside_tree():
		return
	var p: CPUParticles2D = _acquire_particle()
	if p == null:
		return
	var spd: float = maxf(1.0, speed_mult)
	p.position = pos
	p.visible = true
	p.amount = 16 if is_crit else 10
	p.lifetime = clampf(0.38 / spd, 0.16, 0.42)
	p.explosiveness = 0.92
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 10.0
	p.direction = Vector2(0.0, -1.0)
	p.spread = 180.0
	p.gravity = Vector2(0.0, 260.0)
	p.initial_velocity_min = 130.0 if is_crit else 85.0
	p.initial_velocity_max = 280.0 if is_crit else 190.0
	p.scale_amount_min = 0.75 if is_crit else 0.55
	p.scale_amount_max = 1.45 if is_crit else 1.05
	p.color = col.lightened(0.28)
	p.restart()
	p.emitting = true


func emit_charge_particles(pos: Vector2, col: Color, speed_mult: float) -> void:
	if not is_inside_tree():
		return
	var p: CPUParticles2D = _acquire_particle()
	if p == null:
		return
	var spd: float = maxf(1.0, speed_mult)
	p.position = pos
	p.visible = true
	p.amount = 14
	p.lifetime = clampf(0.36 / spd, 0.16, 0.40)
	p.explosiveness = 0.65
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 48.0
	p.direction = Vector2(0.0, -1.0)
	p.spread = 180.0
	p.gravity = Vector2(0.0, -90.0)
	p.initial_velocity_min = 45.0
	p.initial_velocity_max = 115.0
	p.scale_amount_min = 0.65
	p.scale_amount_max = 1.35
	p.color = col.lightened(0.32)
	p.restart()
	p.emitting = true


func emit_smoke_particles(pos: Vector2, col: Color, speed_mult: float) -> void:
	if not is_inside_tree():
		return
	var p: CPUParticles2D = _acquire_particle()
	if p == null:
		return
	var spd: float = maxf(1.0, speed_mult)
	p.position = pos
	p.visible = true
	p.amount = 12
	p.lifetime = clampf(0.48 / spd, 0.22, 0.52)
	p.explosiveness = 0.80
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 22.0
	p.direction = Vector2(0.0, -1.0)
	p.spread = 120.0
	p.gravity = Vector2(0.0, -120.0)
	p.initial_velocity_min = 35.0
	p.initial_velocity_max = 95.0
	p.scale_amount_min = 1.2
	p.scale_amount_max = 2.2
	p.color = Color(col.r * 0.75 + 0.15, col.g * 0.75 + 0.15, col.b * 0.75 + 0.15, 0.75)
	p.restart()
	p.emitting = true


func emit_rain_particles(center_pos: Vector2, col: Color, speed_mult: float) -> void:
	if not is_inside_tree():
		return
	var p: CPUParticles2D = _acquire_particle()
	if p == null:
		return
	var spd: float = maxf(1.0, speed_mult)
	p.position = center_pos + Vector2(0.0, -140.0)
	p.visible = true
	p.amount = 18
	p.lifetime = clampf(0.36 / spd, 0.16, 0.40)
	p.explosiveness = 0.55
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(210.0, 24.0)
	p.direction = Vector2(0.0, 1.0)
	p.spread = 14.0
	p.gravity = Vector2(0.0, 680.0)
	p.initial_velocity_min = 240.0
	p.initial_velocity_max = 420.0
	p.scale_amount_min = 0.75
	p.scale_amount_max = 1.35
	p.color = col.lightened(0.30)
	p.restart()
	p.emitting = true


# === 4 MẪU TUYỆT KỸ THEO SKILL TARGET ===

func _element_signature_vfx(element: GameEnums.Element) -> String:
	match element:
		GameEnums.Element.FIRE:
			return "vfx_fire_phoenix"
		GameEnums.Element.WIND:
			return "vfx_wind_tornado"
		GameEnums.Element.EARTH:
			return "vfx_earth_spikes"
		GameEnums.Element.WATER:
			return "vfx_water_ice"
	return "impact"


func play_skill_rain_wave(
	from_pos: Vector2,
	target_positions: Array[Vector2],
	element: GameEnums.Element,
	is_heal: bool,
	travel_dur: float,
	speed_mult: float
) -> void:
	## Mẫu 1 (ALL_ENEMIES / ALL_ALLIES): Mưa năng lượng + sóng quét toàn sân (+ VFX đặc trưng 4 hệ nếu có)
	var col: Color = GameEnums.element_color(element)
	var spd: float = maxf(1.0, speed_mult)
	var center: Vector2 = _calc_centroid(target_positions, size * 0.5)

	# Sóng lớn lan rộng từ người tung sang phía đích
	var cast_ring: String = "vfx_magic_circle" if AssetContract.has_vfx_texture("vfx_magic_circle") else "ring"
	_spawn_burst(cast_ring, from_pos, 60.0, 290.0, col, maxf(0.18, travel_dur * 1.15), 1.85, 0.0, 0.4)
	_spawn_burst("ring", center, 90.0, 420.0, col, maxf(0.22, travel_dur * 1.25), 1.65, 0.0, -0.3)

	if is_heal:
		emit_charge_particles(center, col, spd)
		var heal_key: String = "vfx_holy_pillar" if AssetContract.has_vfx_texture("vfx_holy_pillar") else "ring"
		for pos: Vector2 in target_positions:
			_spawn_burst(heal_key, pos - Vector2(0.0, 14.0), 72.0, 195.0, col, maxf(0.24, travel_dur * 1.2), 1.7, 0.0, 0.0)
			play_magic_orb(pos + Vector2(0.0, 56.0), pos - Vector2(0.0, 24.0), element, true, travel_dur)
	else:
		emit_rain_particles(center, col, spd)
		var elem_vfx: String = _element_signature_vfx(element)
		if AssetContract.has_vfx_texture(elem_vfx):
			_spawn_burst(elem_vfx, center, 130.0, 390.0, Color.WHITE, maxf(0.28, travel_dur * 1.45), 1.65, 0.0, 0.0)
		for pos: Vector2 in target_positions:
			var sky_start: Vector2 = pos + Vector2(randf_range(-42.0, 42.0), -220.0)
			_spawn_rain_bolt(sky_start, pos, col, travel_dur)


func play_skill_row_sweep(
	from_pos: Vector2,
	target_positions: Array[Vector2],
	element: GameEnums.Element,
	travel_dur: float,
	speed_mult: float
) -> void:
	## Mẫu 2 (FRONT_ROW / BACK_ROW): Đòn quét dọc/ngang trọn hàng mục tiêu
	var col: Color = GameEnums.element_color(element)
	var spd: float = maxf(1.0, speed_mult)
	var center: Vector2 = _calc_centroid(target_positions, size * 0.5)
	var min_y: float = center.y - 120.0
	var max_y: float = center.y + 120.0
	if not target_positions.is_empty():
		min_y = target_positions[0].y
		max_y = target_positions[0].y
		for p: Vector2 in target_positions:
			min_y = minf(min_y, p.y)
			max_y = maxf(max_y, p.y)
		min_y -= 75.0
		max_y += 75.0

	var top_pt: Vector2 = Vector2(center.x, min_y)
	var bot_pt: Vector2 = Vector2(center.x, max_y)

	# Tia dẫn từ người tung tới tâm hàng + vệt chém quét dọc toàn bộ hàng + hiệu ứng đặc trưng theo hệ
	_spawn_beam(from_pos, center, col, maxf(0.18, travel_dur * 1.15), 1.65)
	_spawn_beam(top_pt, bot_pt, col, maxf(0.22, travel_dur * 1.3), 1.95)
	_spawn_sweep_slash(top_pt, bot_pt, col, maxf(0.16, travel_dur))
	var elem_vfx: String = _element_signature_vfx(element)
	if AssetContract.has_vfx_texture(elem_vfx):
		_spawn_burst(elem_vfx, center, 110.0, 310.0, Color.WHITE, maxf(0.26, travel_dur * 1.35), 1.6, 0.0, 0.0)
	emit_charge_particles(center, col, spd)


func play_skill_random_bolt(
	from_pos: Vector2,
	to_pos: Vector2,
	hero_class: GameEnums.HeroClass,
	element: GameEnums.Element,
	travel_dur: float
) -> void:
	## Mẫu 3 (RANDOM_TWO/THREE/FOUR_ENEMIES): Tia/đạn tốc độ cao đánh nối tiếp
	if hero_class == GameEnums.HeroClass.ARCHER:
		play_curved_arrow(from_pos, to_pos, element, true, travel_dur)
	elif hero_class == GameEnums.HeroClass.MAGE:
		_spawn_beam(from_pos, to_pos, GameEnums.element_color(element), maxf(0.14, travel_dur * 1.1), 1.8)
	else:
		play_magic_orb(from_pos, to_pos, element, true, travel_dur)


func play_skill_single_focus(
	from_pos: Vector2,
	to_pos: Vector2,
	hero_class: GameEnums.HeroClass,
	element: GameEnums.Element,
	travel_dur: float,
	speed_mult: float
) -> void:
	## Mẫu 4 (Mục tiêu đơn): Tụ lực mạnh + tia/chùm khổng lồ đánh tập trung
	var col: Color = GameEnums.element_color(element)
	var spd: float = maxf(1.0, speed_mult)
	emit_charge_particles(from_pos, col, spd)
	_spawn_burst("ring", from_pos, 145.0, 42.0, col, maxf(0.14, travel_dur * 0.85), 1.85, 0.0, 1.2)

	match hero_class:
		GameEnums.HeroClass.ARCHER:
			play_curved_arrow(from_pos, to_pos, element, true, travel_dur)
			_spawn_beam(from_pos, to_pos, col, maxf(0.20, travel_dur * 1.25), 1.6)
		GameEnums.HeroClass.WARRIOR, GameEnums.HeroClass.ASSASSIN:
			var slash_key: String = "vfx_slash_x" if (hero_class == GameEnums.HeroClass.ASSASSIN and AssetContract.has_vfx_texture("vfx_slash_x")) else "slash"
			_spawn_burst(slash_key, to_pos, 150.0, 270.0, col, maxf(0.22, travel_dur * 1.2), 2.0, -0.65 if slash_key == "slash" else 0.0, 1.45 if slash_key == "slash" else 0.1)
			_spawn_burst("ring", to_pos, 60.0, 240.0, col, maxf(0.26, travel_dur * 1.3), 1.85, 0.0, 0.0)
		_:
			_spawn_beam(from_pos, to_pos, col, maxf(0.26, travel_dur * 1.4), 2.1)
			play_magic_orb(from_pos, to_pos, element, true, travel_dur)
	var single_elem: String = _element_signature_vfx(element)
	if AssetContract.has_vfx_texture(single_elem):
		_spawn_burst(single_elem, to_pos, 95.0, 250.0, Color.WHITE, maxf(0.24, travel_dur * 1.3), 1.55, 0.0, 0.0)


# === CÁC HÀM VFX CƠ BẢN ===

func play_cast_aura(center_local: Vector2, element: GameEnums.Element, speed_mult: float) -> void:
	var col: Color = GameEnums.element_color(element)
	var dur: float = 0.36 / maxf(1.0, speed_mult)
	var ring_key: String = "vfx_magic_circle" if AssetContract.has_vfx_texture("vfx_magic_circle") else "ring"
	_spawn_burst(ring_key, center_local, 58.0, 215.0, col, dur, 1.7, 0.0, 0.55)
	emit_charge_particles(center_local, col, speed_mult)


func play_dash_afterimages(
	from_pos: Vector2,
	to_pos: Vector2,
	tex: Texture2D,
	flip_x: bool,
	element: GameEnums.Element,
	dash_dur: float
) -> void:
	if tex == null or not is_inside_tree():
		return
	_ensure_layers_and_pool()
	var col: Color = GameEnums.element_color(element)
	var safe_dur: float = maxf(0.06, dash_dur)
	for i: int in range(3):
		var frac: float = 0.22 + float(i) * 0.26
		var gpos: Vector2 = from_pos.lerp(to_pos, frac)
		var ghost: TextureRect = TextureRect.new()
		ghost.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ghost.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ghost.custom_minimum_size = Vector2(104.0, 104.0)
		ghost.texture = tex
		ghost.flip_h = flip_x
		ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ghost.modulate = Color(col.r * 0.8 + 0.25, col.g * 0.8 + 0.25, col.b * 0.8 + 0.25, 0.0)
		_fx_root.add_child(ghost)
		ghost.size = Vector2(104.0, 104.0)
		ghost.pivot_offset = Vector2(52.0, 52.0)
		ghost.position = gpos - ghost.pivot_offset

		var tw: Tween = _track_tween(create_tween())
		if tw == null:
			ghost.queue_free()
			return
		tw.tween_interval(safe_dur * frac * 0.55)
		tw.tween_property(ghost, "modulate:a", 0.52, 0.03)
		tw.tween_property(ghost, "modulate:a", 0.0, 0.20)
		tw.tween_callback(ghost.queue_free)


func play_melee_strike(
	from_pos: Vector2,
	to_pos: Vector2,
	hero_class: GameEnums.HeroClass,
	element: GameEnums.Element,
	is_skill: bool,
	speed_mult: float
) -> void:
	var col: Color = GameEnums.element_color(element)
	var spd: float = maxf(1.0, speed_mult)
	var angle: float = (to_pos - from_pos).angle()
	if hero_class == GameEnums.HeroClass.ASSASSIN:
		_spawn_burst("smoke", from_pos, 58.0, 148.0, col, 0.24 / spd, 1.35, 0.0, 0.5)
		var s_sz: float = 230.0 if is_skill else 172.0
		if AssetContract.has_vfx_texture("vfx_slash_x"):
			_spawn_burst("vfx_slash_x", to_pos, s_sz * 0.65, s_sz * 1.25, col, 0.24 / spd, 2.1, 0.0, 0.08)
		else:
			_spawn_burst("slash", to_pos, s_sz * 0.55, s_sz * 1.2, col, 0.22 / spd, 2.2, -0.75, 1.05)
			_spawn_burst("slash", to_pos, s_sz * 0.55, s_sz * 1.2, Color(1.0, 0.98, 0.90, 1.0), 0.20 / spd, 1.85, 2.35, -1.05)
	else:
		var slash_sz: float = 248.0 if is_skill else 182.0
		_spawn_burst("slash", to_pos, slash_sz * 0.58, slash_sz * 1.24, col, 0.25 / spd, 2.15 if is_skill else 1.85, angle - 0.60, 1.35)
		_spawn_burst("slash", to_pos, slash_sz * 0.42, slash_sz * 0.95, Color(1.0, 0.98, 0.90, 1.0), 0.18 / spd, 1.65, angle - 0.55, 1.25)
		if is_skill:
			_spawn_burst("ring", to_pos, 56.0, 240.0, col, 0.30 / spd, 1.95, 0.0, 0.0)


func play_curved_arrow(
	from_pos: Vector2,
	to_pos: Vector2,
	element: GameEnums.Element,
	is_skill: bool,
	travel_dur: float
) -> void:
	if not is_inside_tree():
		return
	var col: Color = GameEnums.element_color(element)
	var proj_size: float = 112.0 if is_skill else 86.0
	var rect: TextureRect = _create_vfx_rect("arrow", col, 1.8 if is_skill else 1.5)
	rect.size = Vector2(proj_size * 1.35, proj_size * 0.80)
	rect.pivot_offset = rect.size * 0.5

	var dist: float = from_pos.distance_to(to_pos)
	var arc_h: float = clampf(dist * 0.28, 44.0, 128.0)
	var ctrl: Vector2 = (from_pos + to_pos) * 0.5 + Vector2(0.0, -arc_h)
	rect.position = from_pos - rect.pivot_offset
	rect.rotation = (ctrl - from_pos).angle()

	var safe_dur: float = maxf(0.05, travel_dur)
	var tw: Tween = _track_tween(create_tween())
	if tw == null:
		rect.queue_free()
		return
	tw.tween_method(func(t: float) -> void:
		if not is_instance_valid(rect):
			return
		var inv: float = 1.0 - t
		var pos: Vector2 = (inv * inv) * from_pos + (2.0 * inv * t) * ctrl + (t * t) * to_pos
		var tangent: Vector2 = 2.0 * inv * (ctrl - from_pos) + 2.0 * t * (to_pos - ctrl)
		rect.position = pos - rect.pivot_offset
		if tangent.length_squared() > 0.001:
			rect.rotation = tangent.angle()
	, 0.0, 1.0, safe_dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(rect, "modulate:a", 0.0, 0.05)
	tw.tween_callback(rect.queue_free)


func play_magic_orb(
	from_pos: Vector2,
	to_pos: Vector2,
	element: GameEnums.Element,
	is_skill: bool,
	travel_dur: float
) -> void:
	if not is_inside_tree():
		return
	var col: Color = GameEnums.element_color(element)
	var proj_size: float = 96.0 if is_skill else 72.0
	var rect: TextureRect = _create_vfx_rect("orb", col, 1.8 if is_skill else 1.55)
	rect.size = Vector2(proj_size, proj_size)
	rect.pivot_offset = rect.size * 0.5

	var dist: float = from_pos.distance_to(to_pos)
	var wave_h: float = clampf(dist * 0.14, 18.0, 56.0)
	var ctrl: Vector2 = (from_pos + to_pos) * 0.5 + Vector2(0.0, -wave_h)
	rect.position = from_pos - rect.pivot_offset

	var safe_dur: float = maxf(0.05, travel_dur)
	var tw: Tween = _track_tween(create_tween())
	if tw == null:
		rect.queue_free()
		return
	tw.tween_method(func(t: float) -> void:
		if not is_instance_valid(rect):
			return
		var inv: float = 1.0 - t
		var pos: Vector2 = (inv * inv) * from_pos + (2.0 * inv * t) * ctrl + (t * t) * to_pos
		rect.position = pos - rect.pivot_offset
		var sc: float = 0.85 + 0.30 * sin(t * PI)
		rect.scale = Vector2(sc, sc)
		rect.rotation = t * 4.5
	, 0.0, 1.0, safe_dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(rect, "modulate:a", 0.0, 0.05)
	tw.tween_callback(rect.queue_free)


func play_attack_vfx(
	from_pos: Vector2,
	to_pos: Vector2,
	hero_class: GameEnums.HeroClass,
	element: GameEnums.Element,
	is_skill: bool,
	speed_mult: float
) -> void:
	var spd: float = maxf(1.0, speed_mult)
	match hero_class:
		GameEnums.HeroClass.WARRIOR, GameEnums.HeroClass.ASSASSIN:
			play_melee_strike(from_pos, to_pos, hero_class, element, is_skill, spd)
		GameEnums.HeroClass.ARCHER:
			play_curved_arrow(from_pos, to_pos, element, is_skill, 0.20 / spd)
		GameEnums.HeroClass.MAGE:
			if is_skill:
				_spawn_beam(from_pos, to_pos, GameEnums.element_color(element), 0.26 / spd, 1.75)
			else:
				play_magic_orb(from_pos, to_pos, element, false, 0.20 / spd)
		GameEnums.HeroClass.PRIEST:
			play_magic_orb(from_pos, to_pos, element, is_skill, 0.20 / spd)


func play_impact_vfx(
	target_pos: Vector2,
	element: GameEnums.Element,
	is_crit: bool,
	is_skill: bool,
	speed_mult: float
) -> void:
	var col: Color = GameEnums.element_color(element)
	var spd: float = maxf(1.0, speed_mult)
	var base_sz: float = 215.0 if (is_crit or is_skill) else 148.0
	_spawn_burst("impact", target_pos, base_sz * 0.42, base_sz * 1.22, col, 0.26 / spd, 2.25 if is_crit else 1.8, randf_range(-0.4, 0.4), 0.42)
	_spawn_burst("impact", target_pos, base_sz * 0.28, base_sz * 0.78, Color(1.0, 0.98, 0.92, 1.0), 0.16 / spd, 1.9, randf_range(-0.3, 0.3), -0.3)
	if is_crit or is_skill:
		_spawn_burst("ring", target_pos, 48.0, 225.0 if is_crit else 185.0, col, 0.28 / spd, 2.0, 0.0, 0.0)
	emit_impact_particles(target_pos, col, is_crit, spd)


func play_heal_vfx(target_pos: Vector2, element: GameEnums.Element, speed_mult: float) -> void:
	var col: Color = GameEnums.element_color(element)
	var spd: float = maxf(1.0, speed_mult)
	if AssetContract.has_vfx_texture("vfx_holy_pillar"):
		_spawn_burst("vfx_holy_pillar", target_pos - Vector2(0.0, 12.0), 76.0, 185.0, Color.WHITE, 0.36 / spd, 1.55, 0.0, 0.0)
	else:
		_spawn_burst("ring", target_pos + Vector2(0.0, 22.0), 46.0, 148.0, col, 0.34 / spd, 1.55, 0.0, 0.0)
		_spawn_burst("orb", target_pos, 48.0, 118.0, col, 0.30 / spd, 1.35, 0.0, 0.0)
	emit_charge_particles(target_pos, col, spd)


func play_status_vfx(target_pos: Vector2, element: GameEnums.Element, speed_mult: float) -> void:
	var col: Color = GameEnums.element_color(element)
	var spd: float = maxf(1.0, speed_mult)
	_spawn_burst("ring", target_pos, 38.0, 116.0, col, 0.26 / spd, 1.35, 0.0, 0.0)


func play_death_vfx(target_pos: Vector2, element: GameEnums.Element, speed_mult: float) -> void:
	var col: Color = GameEnums.element_color(element)
	var spd: float = maxf(1.0, speed_mult)
	_spawn_burst("smoke", target_pos, 72.0, 198.0, col, 0.42 / spd, 1.35, randf_range(0.0, TAU), 0.7)
	emit_smoke_particles(target_pos, col, spd)


# === INTERNAL HELPERS ===

func _calc_centroid(pts: Array[Vector2], fallback: Vector2) -> Vector2:
	if pts.is_empty():
		return fallback
	var s: Vector2 = Vector2.ZERO
	for p: Vector2 in pts:
		s += p
	return s / float(pts.size())


func _create_vfx_rect(vfx_name: String, col: Color, intensity: float) -> TextureRect:
	_ensure_layers_and_pool()
	var rect: TextureRect = TextureRect.new()
	rect.texture = AssetContract.get_vfx_texture(vfx_name)
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = VFX_ADD_SHADER
	mat.set_shader_parameter("tint_color", col)
	mat.set_shader_parameter("intensity", intensity)
	mat.set_shader_parameter("alpha_mult", 1.0)
	rect.material = mat
	_fx_root.add_child(rect)
	return rect


func _spawn_rain_bolt(from_pos: Vector2, to_pos: Vector2, col: Color, duration: float) -> void:
	if not is_inside_tree():
		return
	var rect: TextureRect = _create_vfx_rect("beam", col, 1.85)
	rect.size = Vector2(150.0, 62.0)
	rect.pivot_offset = rect.size * 0.5
	rect.position = from_pos - rect.pivot_offset
	rect.rotation = (to_pos - from_pos).angle()

	var safe_dur: float = maxf(0.06, duration)
	var tw: Tween = _track_tween(create_tween())
	if tw == null:
		rect.queue_free()
		return
	tw.tween_property(rect, "position", to_pos - rect.pivot_offset, safe_dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(rect, "modulate:a", 0.0, 0.06)
	tw.tween_callback(rect.queue_free)


func _spawn_sweep_slash(top_pt: Vector2, bot_pt: Vector2, col: Color, duration: float) -> void:
	if not is_inside_tree():
		return
	var rect: TextureRect = _create_vfx_rect("slash", col, 1.95)
	rect.size = Vector2(170.0, 170.0)
	rect.pivot_offset = rect.size * 0.5
	rect.position = top_pt - rect.pivot_offset
	rect.rotation = (bot_pt - top_pt).angle()

	var safe_dur: float = maxf(0.08, duration)
	var tw: Tween = _track_tween(create_tween())
	if tw == null:
		rect.queue_free()
		return
	tw.set_parallel(true)
	tw.tween_property(rect, "position", bot_pt - rect.pivot_offset, safe_dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(rect, "scale", Vector2(1.25, 1.25), safe_dur)
	tw.tween_property(rect, "modulate:a", 0.0, safe_dur * 0.45).set_delay(safe_dur * 0.55)
	tw.chain().tween_callback(rect.queue_free)


func _spawn_burst(
	vfx_name: String,
	center_pos: Vector2,
	start_size: float,
	end_size: float,
	col: Color,
	duration: float,
	intensity: float,
	start_rot: float,
	rot_delta: float
) -> void:
	if not is_inside_tree():
		return
	var safe_dur: float = maxf(0.05, duration)
	var rect: TextureRect = _create_vfx_rect(vfx_name, col, intensity)
	rect.size = Vector2(end_size, end_size)
	rect.pivot_offset = rect.size * 0.5
	rect.position = center_pos - rect.pivot_offset
	var init_scale: float = maxf(0.1, start_size / maxf(1.0, end_size))
	rect.scale = Vector2(init_scale, init_scale)
	rect.rotation = start_rot

	var tw: Tween = _track_tween(create_tween())
	if tw == null:
		rect.queue_free()
		return
	tw.set_parallel(true)
	tw.tween_property(rect, "scale", Vector2.ONE, safe_dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if absf(rot_delta) > 0.01:
		tw.tween_property(rect, "rotation", start_rot + rot_delta, safe_dur)
	tw.tween_property(rect, "modulate:a", 0.0, safe_dur).set_delay(safe_dur * 0.35)
	tw.chain().tween_callback(rect.queue_free)


func _spawn_beam(
	from_pos: Vector2,
	to_pos: Vector2,
	col: Color,
	duration: float,
	intensity: float
) -> void:
	if not is_inside_tree():
		return
	var safe_dur: float = maxf(0.05, duration)
	var dist: float = maxf(80.0, from_pos.distance_to(to_pos))
	var mid: Vector2 = (from_pos + to_pos) * 0.5
	var rect: TextureRect = _create_vfx_rect("beam", col, intensity)
	rect.size = Vector2(dist + 48.0, 118.0)
	rect.pivot_offset = rect.size * 0.5
	rect.position = mid - rect.pivot_offset
	rect.rotation = (to_pos - from_pos).angle()
	rect.scale = Vector2(0.25, 0.45)

	var tw: Tween = _track_tween(create_tween())
	if tw == null:
		rect.queue_free()
		return
	tw.set_parallel(true)
	tw.tween_property(rect, "scale", Vector2(1.0, 1.2), safe_dur * 0.35).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.chain().set_parallel(true)
	tw.tween_property(rect, "scale:y", 0.15, safe_dur * 0.65)
	tw.tween_property(rect, "modulate:a", 0.0, safe_dur * 0.65)
	tw.chain().tween_callback(rect.queue_free)
