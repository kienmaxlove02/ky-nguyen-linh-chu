extends Control

## Hiển thị 1 tướng trên sân đấu 16:9:
## - Overhead HUD (Lv + Icon trạng thái assets/ui/status/*.png + HP bar vệt trắng trễ + Rage bar)
## - StunHalo sao quay trên đầu khi dính Choáng (STUN)
## - Silhouette tách khỏi VBoxContainer qua SpriteHolder, hỗ trợ spotlight tung chiêu & lao tới cận chiến

var unit_id: String = ""
var hero_id: String = ""
var team: int = 0
var element: GameEnums.Element = GameEnums.Element.FIRE
var hero_class: GameEnums.HeroClass = GameEnums.HeroClass.WARRIOR
var rarity: GameEnums.Rarity = GameEnums.Rarity.R

var _is_dead: bool = false
var _hp_fill_style: StyleBoxFlat = null
var _hp_delay_fill_style: StyleBoxFlat = null
var _rage_fill_style: StyleBoxFlat = null
var _hp_tween: Tween = null
var _hp_delay_tween: Tween = null
var _rage_tween: Tween = null
var _action_tween: Tween = null
var _hit_tween: Tween = null
var _death_tween: Tween = null
var _spotlight_tween: Tween = null
var _float_tweens: Array[Tween] = []
var _float_seq: int = 0
var _spotlight_active: bool = false
var _last_status_tags: Array[String] = []
var _last_shield: int = 0

@onready var overhead_box: VBoxContainer = $VBox/Overhead
@onready var lv_label: Label = $VBox/Overhead/TopLine/LvLabel
@onready var status_icon_row: HBoxContainer = $VBox/Overhead/TopLine/StatusIconRow
@onready var hp_delay_bar: ProgressBar = $VBox/Overhead/HpBarWrap/HpDelayBar
@onready var hp_bar: ProgressBar = $VBox/Overhead/HpBarWrap/HpBar
@onready var rage_bar: ProgressBar = $VBox/Overhead/RageBar
@onready var sprite_holder: Control = $VBox/SpriteHolder
@onready var silhouette: HeroSilhouette = $VBox/SpriteHolder/Silhouette
@onready var stun_halo: StunHalo = $VBox/SpriteHolder/StunHalo
@onready var name_label: Label = $VBox/NameLabel
@onready var fx_layer: Control = $FxLayer


func _ready() -> void:
	_setup_bar_styles()


func _setup_bar_styles() -> void:
	var bg_style: StyleBoxFlat = StyleBoxFlat.new()
	bg_style.bg_color = Color(0.06, 0.06, 0.08, 0.92)
	bg_style.set_corner_radius_all(3)

	_hp_delay_fill_style = StyleBoxFlat.new()
	_hp_delay_fill_style.bg_color = Color(0.98, 0.95, 0.86, 0.92)
	_hp_delay_fill_style.set_corner_radius_all(3)
	hp_delay_bar.add_theme_stylebox_override("background", bg_style)
	hp_delay_bar.add_theme_stylebox_override("fill", _hp_delay_fill_style)

	_hp_fill_style = StyleBoxFlat.new()
	_hp_fill_style.bg_color = Color(0.24, 0.82, 0.44, 1.0)
	_hp_fill_style.set_corner_radius_all(3)
	hp_bar.add_theme_stylebox_override("background", StyleBoxEmpty.new())
	hp_bar.add_theme_stylebox_override("fill", _hp_fill_style)

	_rage_fill_style = StyleBoxFlat.new()
	_rage_fill_style.bg_color = Color(0.96, 0.72, 0.16, 1.0)
	_rage_fill_style.set_corner_radius_all(2)
	rage_bar.add_theme_stylebox_override("background", bg_style.duplicate())
	rage_bar.add_theme_stylebox_override("fill", _rage_fill_style)


func setup_empty(_slot_index: int, _is_enemy: bool) -> void:
	reset_action_state()
	unit_id = ""
	hero_id = ""
	_is_dead = false
	visible = true
	z_index = 0
	modulate = Color(1, 1, 1, 0.0)
	silhouette.set_idle_animation(false)
	stun_halo.set_stunned(false)


func setup_from_snapshot(snap: Dictionary) -> void:
	reset_action_state()
	unit_id = str(snap["unit_id"])
	hero_id = str(snap.get("hero_id", ""))
	team = int(snap["team"])
	_is_dead = false
	visible = true
	z_index = 0
	modulate = Color(1, 1, 1, 1)

	element = int(snap["element"]) as GameEnums.Element
	hero_class = int(snap["hero_class"]) as GameEnums.HeroClass
	rarity = int(snap["rarity"]) as GameEnums.Rarity
	var is_boss: bool = bool(snap["is_boss"])
	var el_col: Color = GameEnums.element_color(element)

	silhouette.position = Vector2.ZERO
	silhouette.rotation = 0.0
	silhouette.scale = Vector2.ONE
	silhouette.show_battle_frame = true
	silhouette.setup(hero_id, element, hero_class, rarity, is_boss, team == 1)
	silhouette.set_idle_animation(true)
	stun_halo.set_stunned(false)

	if _hp_fill_style != null:
		_hp_fill_style.bg_color = Color(0.24, 0.82, 0.44, 1.0) if team == 0 else Color(0.90, 0.30, 0.28, 1.0)

	lv_label.text = "BOSS Lv.%d" % int(snap["level"]) if is_boss else "Lv.%d %s" % [int(snap["level"]), GameEnums.element_to_vi(element)]
	lv_label.add_theme_color_override("font_color", Color(1.0, 0.86, 0.30, 1.0) if is_boss else el_col.lightened(0.25))
	name_label.text = str(snap["name"])
	name_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.62, 1.0) if is_boss else Color(0.98, 0.96, 0.90, 1.0))

	var tags: Array[String] = []
	var raw_tags: Variant = snap.get("status_tags", [])
	if raw_tags is Array:
		for t: Variant in raw_tags:
			tags.append(str(t))

	update_vitals(
		int(snap["hp"]),
		int(snap["max_hp"]),
		int(snap["shield"]),
		int(snap["rage"]),
		tags,
		false
	)


func set_active_turn(active: bool) -> void:
	if silhouette != null:
		silhouette.set_active_turn(active and not _is_dead)


func get_portrait_texture() -> Texture2D:
	return silhouette.get_active_texture() if silhouette != null else null


func get_vfx_center_global() -> Vector2:
	if sprite_holder != null and is_inside_tree():
		return sprite_holder.get_global_rect().get_center()
	return get_global_rect().get_center()


func reset_action_state() -> void:
	for tw: Tween in [_action_tween, _hit_tween, _death_tween, _spotlight_tween, _hp_tween, _hp_delay_tween, _rage_tween]:
		if tw != null and tw.is_valid():
			tw.kill()
	_action_tween = null
	_hit_tween = null
	_death_tween = null
	_spotlight_tween = null
	_hp_tween = null
	_hp_delay_tween = null
	_rage_tween = null

	for ftw: Tween in _float_tweens:
		if ftw != null and ftw.is_valid():
			ftw.kill()
	_float_tweens.clear()
	if fx_layer != null:
		for child: Node in fx_layer.get_children():
			child.queue_free()

	z_index = 0
	_spotlight_active = false
	if silhouette != null:
		silhouette.z_index = 0
		silhouette.set_hit_flash(0.0)
		silhouette.set_skill_glow(0.0, GameEnums.element_color(element))
		if not _is_dead:
			silhouette.position = Vector2.ZERO
			silhouette.rotation = 0.0
			silhouette.scale = Vector2.ONE


func set_cast_spotlight(active: bool, speed_mult: float = 1.0) -> void:
	if _is_dead or silhouette == null:
		return
	if not active and not _spotlight_active:
		if z_index == 40:
			z_index = 0
		return
	_spotlight_active = active
	if _spotlight_tween != null and _spotlight_tween.is_valid():
		_spotlight_tween.kill()
	silhouette.pivot_offset = silhouette.size * 0.5
	var spd: float = maxf(1.0, speed_mult)
	if active:
		z_index = 40
		silhouette.set_skill_glow(1.0, GameEnums.element_color(element))
		silhouette.play_cast_pose(0.55 / spd)
		if is_inside_tree():
			_spotlight_tween = create_tween()
			_spotlight_tween.tween_property(silhouette, "scale", Vector2(1.22, 1.22), 0.12 / spd).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		else:
			silhouette.scale = Vector2(1.22, 1.22)
	else:
		if is_inside_tree():
			_spotlight_tween = create_tween()
			_spotlight_tween.set_parallel(true)
			_spotlight_tween.tween_property(silhouette, "scale", Vector2.ONE, 0.14 / spd)
			_spotlight_tween.tween_method(func(v: float) -> void:
				if not _is_dead:
					silhouette.set_skill_glow(v, GameEnums.element_color(element))
			, 1.0, 0.0, 0.16 / spd)
			_spotlight_tween.chain().tween_callback(func() -> void:
				if z_index == 40:
					z_index = 0
			)
		else:
			silhouette.scale = Vector2.ONE
			silhouette.set_skill_glow(0.0, GameEnums.element_color(element))
			z_index = 0


func clear_stun_visual() -> void:
	if stun_halo != null:
		stun_halo.set_stunned(false)
	if _last_status_tags.has("Choáng"):
		var filtered: Array[String] = []
		for t: String in _last_status_tags:
			if t != "Choáng":
				filtered.append(t)
		_rebuild_status_icons(filtered, _last_shield)


func update_vitals(
	hp: int,
	max_hp: int,
	shield: int,
	rage: int,
	status_tags: Array[String],
	animate: bool = true
) -> void:
	var safe_max: float = float(maxi(1, max_hp))
	var prev_hp: float = hp_bar.value
	hp_bar.max_value = safe_max
	hp_delay_bar.max_value = safe_max
	rage_bar.max_value = BattleUnit.MAX_RAGE

	if animate and is_inside_tree():
		if _hp_tween != null and _hp_tween.is_valid():
			_hp_tween.kill()
		_hp_tween = create_tween()
		_hp_tween.tween_property(hp_bar, "value", float(hp), 0.13).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

		if _hp_delay_tween != null and _hp_delay_tween.is_valid():
			_hp_delay_tween.kill()
		if float(hp) < prev_hp:
			_hp_delay_tween = create_tween()
			_hp_delay_tween.tween_interval(0.16)
			_hp_delay_tween.tween_property(hp_delay_bar, "value", float(hp), 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		else:
			_hp_delay_tween = create_tween()
			_hp_delay_tween.tween_property(hp_delay_bar, "value", float(hp), 0.14)

		if _rage_tween != null and _rage_tween.is_valid():
			_rage_tween.kill()
		_rage_tween = create_tween()
		_rage_tween.tween_property(rage_bar, "value", float(rage), 0.15)
	else:
		hp_bar.value = float(hp)
		hp_delay_bar.value = float(hp)
		rage_bar.value = float(rage)

	_rebuild_status_icons(status_tags, shield)

	if _hp_fill_style != null and max_hp > 0 and team == 0:
		var ratio: float = float(hp) / float(max_hp)
		if ratio <= 0.25:
			_hp_fill_style.bg_color = Color(0.94, 0.28, 0.24, 1.0)
		elif ratio <= 0.50:
			_hp_fill_style.bg_color = Color(0.96, 0.72, 0.20, 1.0)
		else:
			_hp_fill_style.bg_color = Color(0.24, 0.82, 0.44, 1.0)

	_apply_rage_visual(rage)


func update_rage(rage: int) -> void:
	rage_bar.max_value = BattleUnit.MAX_RAGE
	if is_inside_tree():
		if _rage_tween != null and _rage_tween.is_valid():
			_rage_tween.kill()
		_rage_tween = create_tween()
		_rage_tween.tween_property(rage_bar, "value", float(rage), 0.14)
	else:
		rage_bar.value = float(rage)
	_apply_rage_visual(rage)


func _apply_rage_visual(rage: int) -> void:
	var full: bool = rage >= BattleUnit.MAX_RAGE and not _is_dead
	if _rage_fill_style != null:
		_rage_fill_style.bg_color = Color(1.0, 0.92, 0.34, 1.0) if full else Color(0.95, 0.64, 0.16, 1.0)
	if not _is_dead:
		silhouette.set_skill_glow(0.42 if full else 0.0, GameEnums.element_color(element))


func _rebuild_status_icons(status_tags: Array[String], shield: int) -> void:
	_last_status_tags = status_tags.duplicate()
	_last_shield = shield
	for child: Node in status_icon_row.get_children():
		child.queue_free()
	if _is_dead:
		stun_halo.set_stunned(false)
		status_icon_row.add_child(_make_fallback_chip("GỤC", Color(0.32, 0.32, 0.38, 0.95), Color(0.92, 0.86, 0.86, 1.0)))
		return

	var merged_tags: Array[String] = []
	for t: String in status_tags:
		if not t.is_empty() and not merged_tags.has(t):
			merged_tags.append(t)
	if shield > 0 and not merged_tags.has("Khiên"):
		merged_tags.append("Khiên")

	# Bật/tắt vòng sao quay trên đầu khi dính Choáng + hào quang trạng thái trên thân tướng
	stun_halo.set_stunned(merged_tags.has("Choáng"))
	if silhouette != null:
		silhouette.set_status_auras(merged_tags, shield > 0)

	for tag: String in merged_tags:
		var key: String = AssetContract.status_key_from_tag(tag)
		var tex: Texture2D = AssetContract.get_status_icon(key) if not key.is_empty() else null
		if tex != null:
			var icon_rect: TextureRect = TextureRect.new()
			icon_rect.custom_minimum_size = Vector2(18.0, 18.0)
			icon_rect.texture = tex
			icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			icon_rect.tooltip_text = tag
			status_icon_row.add_child(icon_rect)
		else:
			status_icon_row.add_child(_make_status_fallback_chip(tag))


func _make_status_fallback_chip(tag: String) -> Control:
	var code: String = tag.left(3)
	var bg: Color = Color(0.30, 0.36, 0.48, 0.95)
	var fg: Color = Color(1.0, 0.98, 0.92, 1.0)
	match tag:
		"Choáng":
			code = "CHG"
			bg = Color(0.74, 0.56, 0.10, 0.96)
		"Đốt":
			code = "ĐỐT"
			bg = Color(0.78, 0.24, 0.14, 0.96)
		"Độc":
			code = "ĐỘC"
			bg = Color(0.36, 0.62, 0.18, 0.96)
		"Khiên":
			code = "KHI"
			bg = Color(0.18, 0.52, 0.78, 0.96)
		"DEF-":
			code = "D-"
			bg = Color(0.62, 0.22, 0.46, 0.96)
		"ATK-":
			code = "A-"
			bg = Color(0.56, 0.24, 0.34, 0.96)
		"Chậm":
			code = "S-"
			bg = Color(0.20, 0.44, 0.68, 0.96)
		"ATK+":
			code = "A+"
			bg = Color(0.76, 0.44, 0.14, 0.96)
		"DEF+":
			code = "D+"
			bg = Color(0.20, 0.60, 0.42, 0.96)
	return _make_fallback_chip(code, bg, fg, tag)


func _make_fallback_chip(short_text: String, bg_col: Color, fg_col: Color, tip: String = "") -> PanelContainer:
	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = Vector2(20.0, 18.0)
	panel.tooltip_text = tip
	var st: StyleBoxFlat = StyleBoxFlat.new()
	st.bg_color = bg_col
	st.border_color = Color(1.0, 0.94, 0.76, 0.75)
	st.set_border_width_all(1)
	st.set_corner_radius_all(4)
	st.content_margin_left = 3.0
	st.content_margin_right = 3.0
	st.content_margin_top = 0.0
	st.content_margin_bottom = 0.0
	panel.add_theme_stylebox_override("panel", st)

	var lbl: Label = Label.new()
	lbl.text = short_text
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 10)
	lbl.add_theme_color_override("font_color", fg_col)
	panel.add_child(lbl)
	return panel


func play_melee_dash_to(
	target_global_pos: Vector2,
	is_skill: bool,
	speed_mult: float,
	on_impact_cb: Callable
) -> void:
	if not is_inside_tree() or _is_dead:
		if on_impact_cb.is_valid():
			on_impact_cb.call()
		return
	if _action_tween != null and _action_tween.is_valid():
		_action_tween.kill()
	if _spotlight_tween != null and _spotlight_tween.is_valid():
		_spotlight_tween.kill()

	_spotlight_active = false
	silhouette.position = Vector2.ZERO
	silhouette.rotation = 0.0
	silhouette.scale = Vector2.ONE
	silhouette.pivot_offset = silhouette.size * 0.5
	z_index = 40
	silhouette.z_index = 0

	var dir_x: float = 1.0 if team == 0 else -1.0
	var origin_global: Vector2 = get_vfx_center_global()
	var delta_global: Vector2 = target_global_pos - origin_global
	var dist: float = delta_global.length()
	var strike_offset: Vector2 = Vector2(dir_x * 42.0, 0.0)
	if dist > 72.0:
		strike_offset = delta_global.normalized() * (dist - 68.0)

	var spd: float = maxf(1.0, speed_mult)
	var windup_dur: float = 0.08 / spd
	var dash_dur: float = 0.18 / spd
	var hitstop_dur: float = 0.06 / spd
	var return_dur: float = 0.22 / spd

	if is_skill:
		silhouette.play_cast_pose((dash_dur + hitstop_dur + return_dur * 0.6))
		silhouette.set_skill_glow(1.0, GameEnums.element_color(element))

	var strike_scale: Vector2 = Vector2(1.22, 1.08) if is_skill else Vector2(1.14, 1.05)

	_action_tween = create_tween()
	_action_tween.set_parallel(true)
	_action_tween.tween_property(silhouette, "position", Vector2(-dir_x * 18.0, 5.0), windup_dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_action_tween.tween_property(silhouette, "scale", Vector2(0.94, 1.06), windup_dur)
	_action_tween.tween_method(func(v: float) -> void: silhouette.set_lean(v), 0.0, -0.18, windup_dur)
	_action_tween.tween_method(func(v: float) -> void: silhouette.set_squash(v), 0.0, 0.10, windup_dur)

	_action_tween.chain().tween_callback(func() -> void:
		if not is_skill:
			silhouette.play_attack_pose((dash_dur + hitstop_dur + return_dur * 0.35))
	)
	_action_tween.chain().set_parallel(true)
	_action_tween.tween_property(silhouette, "position", strike_offset + Vector2(0.0, -10.0), dash_dur * 0.65).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_action_tween.tween_property(silhouette, "scale", strike_scale, dash_dur)
	_action_tween.tween_method(func(v: float) -> void: silhouette.set_lean(v), -0.18, 0.24, dash_dur)
	_action_tween.tween_method(func(v: float) -> void: silhouette.set_squash(v), 0.10, -0.06, dash_dur)
	_action_tween.chain().tween_property(silhouette, "position", strike_offset, dash_dur * 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)

	_action_tween.chain().tween_callback(func() -> void:
		silhouette.set_squash(0.08)
		if on_impact_cb.is_valid():
			on_impact_cb.call()
	)
	_action_tween.tween_interval(hitstop_dur)

	_action_tween.chain().set_parallel(true)
	_action_tween.tween_property(silhouette, "position", Vector2.ZERO, return_dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_action_tween.tween_property(silhouette, "scale", Vector2.ONE, return_dur)
	_action_tween.tween_property(silhouette, "rotation", 0.0, return_dur)
	_action_tween.tween_method(func(v: float) -> void: silhouette.set_lean(v), 0.24, 0.0, return_dur)
	_action_tween.tween_method(func(v: float) -> void: silhouette.set_squash(v), 0.08, 0.0, return_dur)
	if is_skill:
		_action_tween.tween_method(func(v: float) -> void:
			if not _is_dead:
				silhouette.set_skill_glow(v, GameEnums.element_color(element))
		, 1.0, 0.0, return_dur)
	_action_tween.chain().tween_callback(func() -> void:
		z_index = 0
		silhouette.z_index = 0
	)


func play_assassin_blink_to(
	target_global_pos: Vector2,
	is_skill: bool,
	speed_mult: float,
	on_impact_cb: Callable
) -> void:
	if not is_inside_tree() or _is_dead:
		if on_impact_cb.is_valid():
			on_impact_cb.call()
		return
	if _action_tween != null and _action_tween.is_valid():
		_action_tween.kill()
	if _spotlight_tween != null and _spotlight_tween.is_valid():
		_spotlight_tween.kill()

	_spotlight_active = false
	silhouette.position = Vector2.ZERO
	silhouette.rotation = 0.0
	silhouette.scale = Vector2.ONE
	silhouette.pivot_offset = silhouette.size * 0.5
	z_index = 42

	var dir_x: float = 1.0 if team == 0 else -1.0
	var origin_global: Vector2 = get_vfx_center_global()
	var delta_global: Vector2 = target_global_pos - origin_global
	var dist: float = delta_global.length()
	var strike_offset: Vector2 = Vector2(dir_x * 46.0, 0.0)
	if dist > 60.0:
		strike_offset = delta_global.normalized() * (dist - 54.0)

	var spd: float = maxf(1.0, speed_mult)
	var crouch_dur: float = 0.06 / spd
	var blink_dur: float = 0.06 / spd
	var combo_dur: float = 0.14 / spd
	var hitstop_dur: float = 0.06 / spd
	var return_dur: float = 0.14 / spd

	if is_skill:
		silhouette.set_skill_glow(1.0, GameEnums.element_color(element))

	_action_tween = create_tween()
	# 1. Nép người + biến mất trong chớp ảnh
	_action_tween.set_parallel(true)
	_action_tween.tween_method(func(v: float) -> void: silhouette.set_lean(v), 0.0, -0.16, crouch_dur)
	_action_tween.tween_property(silhouette, "modulate:a", 0.08, crouch_dur)
	_action_tween.tween_property(silhouette, "scale", Vector2(1.22, 0.84), crouch_dur)

	# 2. Tốc biến xuất hiện ngay sát mục tiêu ở tư thế chém
	_action_tween.chain().tween_callback(func() -> void:
		silhouette.position = strike_offset - Vector2(dir_x * 22.0, 0.0)
		if is_skill:
			silhouette.play_cast_pose(combo_dur + hitstop_dur + 0.12)
		else:
			silhouette.play_attack_pose(combo_dur + hitstop_dur + 0.10)
		silhouette.set_lean(0.26)
	)
	_action_tween.chain().set_parallel(true)
	_action_tween.tween_property(silhouette, "modulate:a", 1.0, blink_dur)
	_action_tween.tween_property(silhouette, "position", strike_offset + Vector2(dir_x * 10.0, 0.0), blink_dur + combo_dur * 0.5).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	_action_tween.tween_property(silhouette, "scale", Vector2(1.18, 1.06) if is_skill else Vector2(1.12, 1.04), blink_dur)

	# 3. Nhát chém liên hoàn + hitstop
	_action_tween.chain().tween_callback(func() -> void:
		if on_impact_cb.is_valid():
			on_impact_cb.call()
	)
	_action_tween.chain().tween_property(silhouette, "position", strike_offset - Vector2(dir_x * 8.0, 4.0), combo_dur * 0.5)
	_action_tween.tween_interval(hitstop_dur)

	# 4. Tốc biến trở về vị trí ban đầu
	_action_tween.chain().set_parallel(true)
	_action_tween.tween_property(silhouette, "modulate:a", 0.20, return_dur * 0.45)
	_action_tween.tween_property(silhouette, "position", Vector2.ZERO, return_dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_action_tween.tween_property(silhouette, "scale", Vector2.ONE, return_dur)
	_action_tween.tween_method(func(v: float) -> void: silhouette.set_lean(v), 0.26, 0.0, return_dur)
	_action_tween.chain().tween_property(silhouette, "modulate:a", 1.0, return_dur * 0.35)
	if is_skill:
		_action_tween.tween_method(func(v: float) -> void:
			if not _is_dead:
				silhouette.set_skill_glow(v, GameEnums.element_color(element))
		, 1.0, 0.0, return_dur)
	_action_tween.chain().tween_callback(func() -> void:
		z_index = 0
		silhouette.z_index = 0
		silhouette.modulate.a = 1.0
	)


func play_ranged_cast(is_skill: bool, speed_mult: float) -> void:
	if not is_inside_tree() or _is_dead:
		return
	if _action_tween != null and _action_tween.is_valid():
		_action_tween.kill()
	if _spotlight_tween != null and _spotlight_tween.is_valid():
		_spotlight_tween.kill()

	_spotlight_active = false
	silhouette.position = Vector2.ZERO
	silhouette.rotation = 0.0
	silhouette.pivot_offset = silhouette.size * 0.5
	z_index = 40 if is_skill else 20

	var dir_x: float = 1.0 if team == 0 else -1.0
	var spd: float = maxf(1.0, speed_mult)
	var windup_dur: float = 0.08 / spd
	var release_dur: float = 0.10 / spd
	var recover_dur: float = 0.18 / spd

	if is_skill:
		silhouette.play_cast_pose((windup_dur + release_dur + recover_dur))
		silhouette.set_skill_glow(1.0, GameEnums.element_color(element))
	else:
		silhouette.play_attack_pose((windup_dur + release_dur + recover_dur * 0.6))

	var is_caster: bool = hero_class == GameEnums.HeroClass.MAGE or hero_class == GameEnums.HeroClass.PRIEST
	var lift_y: float = -16.0 if (is_caster and is_skill) else (-10.0 if is_caster else -2.0)

	_action_tween = create_tween()
	_action_tween.set_parallel(true)
	_action_tween.tween_property(silhouette, "position", Vector2(-dir_x * 12.0, lift_y * 0.6), windup_dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_action_tween.tween_property(silhouette, "scale", Vector2(1.08, 1.14) if is_skill else Vector2(0.97, 1.06), windup_dur)
	_action_tween.tween_method(func(v: float) -> void: silhouette.set_lean(v), 0.0, -0.16, windup_dur)

	_action_tween.chain().set_parallel(true)
	_action_tween.tween_property(silhouette, "position", Vector2(dir_x * 14.0, lift_y), release_dur).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_action_tween.tween_property(silhouette, "scale", Vector2(1.18, 1.12) if is_skill else Vector2(1.08, 1.04), release_dur)
	_action_tween.tween_method(func(v: float) -> void: silhouette.set_lean(v), -0.16, 0.18, release_dur)

	_action_tween.chain().set_parallel(true)
	_action_tween.tween_property(silhouette, "position", Vector2.ZERO, recover_dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	_action_tween.tween_property(silhouette, "scale", Vector2.ONE, recover_dur)
	_action_tween.tween_property(silhouette, "rotation", 0.0, recover_dur)
	_action_tween.tween_method(func(v: float) -> void: silhouette.set_lean(v), 0.18, 0.0, recover_dur)
	if is_skill:
		_action_tween.tween_method(func(v: float) -> void:
			if not _is_dead:
				silhouette.set_skill_glow(v, GameEnums.element_color(element))
		, 1.0, 0.0, recover_dur)
	_action_tween.chain().tween_callback(func() -> void:
		z_index = 0
	)


func play_stunned_shake(speed_mult: float) -> void:
	if not is_inside_tree() or _is_dead:
		return
	if _action_tween != null and _action_tween.is_valid():
		_action_tween.kill()
	stun_halo.set_stunned(true)
	var dur: float = 0.05 / maxf(1.0, speed_mult)
	_action_tween = create_tween()
	_action_tween.tween_property(silhouette, "position:x", -8.0, dur)
	_action_tween.tween_property(silhouette, "position:x", 8.0, dur)
	_action_tween.tween_property(silhouette, "position:x", -5.0, dur)
	_action_tween.tween_property(silhouette, "position:x", 0.0, dur)


func play_hit_flash(is_crit: bool, speed_mult: float) -> void:
	if not is_inside_tree() or _is_dead:
		return
	if _hit_tween != null and _hit_tween.is_valid():
		_hit_tween.kill()
	silhouette.pivot_offset = silhouette.size * 0.5
	var dir_x: float = -1.0 if team == 0 else 1.0
	var kb: float = 18.0 if is_crit else 11.0
	var dur: float = 0.10 / maxf(1.0, speed_mult)

	silhouette.set_hit_flash(1.0)
	silhouette.play_hurt_pose(dur * 1.4)
	_hit_tween = create_tween()
	_hit_tween.set_parallel(true)
	_hit_tween.tween_property(silhouette, "position", Vector2(dir_x * kb, 0.0), dur * 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_hit_tween.tween_property(silhouette, "scale", Vector2(0.86, 1.10), dur * 0.45)
	_hit_tween.tween_method(func(v: float) -> void: silhouette.set_lean(v), 0.0, -0.22 if is_crit else -0.14, dur * 0.45)
	_hit_tween.tween_method(func(v: float) -> void: silhouette.set_squash(v), 0.0, 0.12 if is_crit else 0.07, dur * 0.45)
	_hit_tween.tween_method(func(v: float) -> void:
		silhouette.set_hit_flash(v)
	, 1.0, 0.0, dur * 1.4)
	_hit_tween.chain().set_parallel(true)
	_hit_tween.tween_property(silhouette, "position", Vector2.ZERO, dur).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	_hit_tween.tween_property(silhouette, "scale", Vector2.ONE, dur)
	_hit_tween.tween_property(silhouette, "rotation", 0.0, dur)
	_hit_tween.tween_method(func(v: float) -> void: silhouette.set_lean(v), -0.22 if is_crit else -0.14, 0.0, dur)
	_hit_tween.tween_method(func(v: float) -> void: silhouette.set_squash(v), 0.12 if is_crit else 0.07, 0.0, dur)


func mark_dead(animated: bool = true, speed_mult: float = 1.0) -> void:
	_is_dead = true
	_spotlight_active = false
	for tw: Tween in [_action_tween, _hit_tween, _death_tween, _spotlight_tween, _hp_tween, _hp_delay_tween, _rage_tween]:
		if tw != null and tw.is_valid():
			tw.kill()
	_action_tween = null
	_hit_tween = null
	_death_tween = null
	_spotlight_tween = null
	_hp_tween = null
	_hp_delay_tween = null
	_rage_tween = null

	z_index = 0
	silhouette.z_index = 0
	hp_bar.value = 0.0
	hp_delay_bar.value = 0.0
	rage_bar.value = 0.0
	silhouette.set_idle_animation(false)
	silhouette.set_dead_state(true)
	stun_halo.set_stunned(false)
	_rebuild_status_icons([], 0)

	var fall_dir: float = -1.0 if team == 0 else 1.0
	var fall_rot: float = fall_dir * 0.56
	var fall_pos: Vector2 = Vector2(fall_dir * 12.0, 14.0)

	if animated and is_inside_tree():
		silhouette.pivot_offset = Vector2(silhouette.size.x * 0.5, silhouette.size.y * 0.85)
		var dur: float = 0.34 / maxf(1.0, speed_mult)
		_death_tween = create_tween()
		_death_tween.set_parallel(true)
		_death_tween.tween_property(silhouette, "rotation", fall_rot, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		_death_tween.tween_property(silhouette, "position", fall_pos, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		_death_tween.tween_method(func(v: float) -> void: silhouette.set_dissolve(v), 0.0, 0.82, dur)
		_death_tween.tween_property(self, "modulate", Color(0.55, 0.55, 0.60, 0.18), dur)
	else:
		silhouette.rotation = fall_rot
		silhouette.position = fall_pos
		silhouette.scale = Vector2.ONE
		silhouette.set_dissolve(0.82)
		modulate = Color(0.55, 0.55, 0.60, 0.18)


func spawn_floating_text(text_val: String, col: Color, is_big: bool, speed_mult: float) -> void:
	if not is_inside_tree():
		return
	_float_seq = (_float_seq + 1) % 4
	var lbl: Label = Label.new()
	lbl.text = text_val
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_color_override("font_color", col)
	lbl.add_theme_color_override("font_outline_color", Color(0.04, 0.03, 0.03, 1.0))
	lbl.add_theme_constant_override("outline_size", 5)
	lbl.add_theme_font_size_override("font_size", 32 if is_big else 22)

	var stagger_x: float = (float(_float_seq) - 1.5) * 14.0
	var stagger_y: float = float(_float_seq % 2) * 12.0
	lbl.size = Vector2(maxf(200.0, size.x + 28.0), 42.0)
	lbl.pivot_offset = lbl.size * 0.5
	lbl.position = Vector2(-14.0 + stagger_x, 16.0 + stagger_y)
	lbl.scale = Vector2(0.55, 0.55)
	fx_layer.add_child(lbl)

	var spd: float = maxf(1.0, speed_mult)
	var dur: float = maxf(0.34, 0.64 / spd)
	var pop_dur: float = maxf(0.08, 0.13 / spd)
	var kept_ftw: Array[Tween] = []
	for ftw: Tween in _float_tweens:
		if ftw != null and ftw.is_valid():
			kept_ftw.append(ftw)
	_float_tweens = kept_ftw

	var tw: Tween = create_tween()
	if tw == null:
		lbl.queue_free()
		return
	_float_tweens.append(tw)
	tw.set_parallel(true)
	tw.tween_property(lbl, "scale", Vector2(1.26, 1.26) if is_big else Vector2(1.12, 1.12), pop_dur).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "position:y", lbl.position.y - 46.0, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "modulate:a", 0.0, dur * 0.45).set_delay(dur * 0.55)
	tw.chain().tween_callback(lbl.queue_free)
