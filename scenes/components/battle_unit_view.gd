extends PanelContainer

var unit_id: String = ""
var team: int = 0
var _is_dead: bool = false
var _hp_fill_style: StyleBoxFlat = null
var _rage_fill_style: StyleBoxFlat = null
var _base_panel_style: StyleBoxFlat = null

@onready var element_bar: ColorRect = $VBox/ElementBar
@onready var portrait_icon: TextureRect = $VBox/TopRow/PortraitIcon
@onready var name_label: Label = $VBox/TopRow/NameLabel
@onready var lv_label: Label = $VBox/TopRow/LvLabel
@onready var role_label: Label = $VBox/MidRow/RoleLabel
@onready var status_label: Label = $VBox/MidRow/StatusLabel
@onready var hp_bar: ProgressBar = $VBox/HpBar
@onready var hp_text: Label = $VBox/HpBar/HpText
@onready var rage_bar: ProgressBar = $VBox/RageBar
@onready var rage_text: Label = $VBox/RageBar/RageText
@onready var fx_layer: Control = $FxLayer


func _ready() -> void:
	_setup_bar_styles()


func _setup_bar_styles() -> void:
	var bg_style: StyleBoxFlat = StyleBoxFlat.new()
	bg_style.bg_color = Color(0.08, 0.1, 0.16, 1.0)
	bg_style.set_corner_radius_all(4)

	_hp_fill_style = StyleBoxFlat.new()
	_hp_fill_style.bg_color = Color(0.22, 0.76, 0.40, 1.0)
	_hp_fill_style.set_corner_radius_all(4)
	hp_bar.add_theme_stylebox_override("background", bg_style)
	hp_bar.add_theme_stylebox_override("fill", _hp_fill_style)

	_rage_fill_style = StyleBoxFlat.new()
	_rage_fill_style.bg_color = Color(0.95, 0.66, 0.16, 1.0)
	_rage_fill_style.set_corner_radius_all(4)
	rage_bar.add_theme_stylebox_override("background", bg_style.duplicate())
	rage_bar.add_theme_stylebox_override("fill", _rage_fill_style)


func setup_empty(slot_index: int, is_enemy: bool) -> void:
	unit_id = ""
	_is_dead = false
	portrait_icon.visible = false
	modulate = Color(1, 1, 1, 0.25)
	element_bar.color = Color(0.3, 0.34, 0.42, 0.5)
	var row_txt: String = "Trước" if slot_index < 2 else "Sau"
	name_label.text = "Trống"
	lv_label.text = "%s %d" % [row_txt, slot_index + 1]
	role_label.text = "Phe địch" if is_enemy else "Phe ta"
	status_label.text = ""
	hp_bar.max_value = 1
	hp_bar.value = 0
	hp_text.text = "-"
	rage_bar.max_value = 100
	rage_bar.value = 0
	rage_text.text = ""


func setup_from_snapshot(snap: Dictionary) -> void:
	unit_id = str(snap["unit_id"])
	team = int(snap["team"])
	_is_dead = false
	modulate = Color(1, 1, 1, 1)

	var el: GameEnums.Element = int(snap["element"]) as GameEnums.Element
	var hc: GameEnums.HeroClass = int(snap["hero_class"]) as GameEnums.HeroClass
	var is_boss: bool = bool(snap["is_boss"])

	var el_color: Color = GameEnums.element_color(el)
	element_bar.color = el_color

	_base_panel_style = StyleBoxFlat.new()
	_base_panel_style.bg_color = Color(0.14, 0.17, 0.27, 0.96) if team == 0 else Color(0.20, 0.13, 0.18, 0.96)
	_base_panel_style.border_color = Color(0.98, 0.78, 0.25, 1.0) if is_boss else Color(el_color.r, el_color.g, el_color.b, 0.75)
	_base_panel_style.set_border_width_all(3 if is_boss else 2)
	_base_panel_style.set_corner_radius_all(10)
	_base_panel_style.content_margin_left = 8.0
	_base_panel_style.content_margin_top = 6.0
	_base_panel_style.content_margin_right = 8.0
	_base_panel_style.content_margin_bottom = 6.0
	add_theme_stylebox_override("panel", _base_panel_style)

	if _hp_fill_style != null:
		_hp_fill_style.bg_color = Color(0.22, 0.76, 0.42, 1.0) if team == 0 else Color(0.86, 0.30, 0.30, 1.0)

	name_label.text = str(snap["name"])
	var portrait: Texture2D = GameState.get_hero_portrait_texture(str(snap.get("hero_id", "")))
	portrait_icon.visible = portrait != null
	portrait_icon.texture = portrait
	lv_label.text = "BOSS Lv.%d" % int(snap["level"]) if is_boss else "Lv.%d" % int(snap["level"])
	lv_label.add_theme_color_override("font_color", Color(1.0, 0.84, 0.32, 1.0) if is_boss else Color(0.82, 0.86, 0.94, 1.0))

	role_label.text = "%s %s" % [GameEnums.class_badge(hc), GameEnums.element_to_vi(el)]
	role_label.add_theme_color_override("font_color", el_color)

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


func update_vitals(
	hp: int,
	max_hp: int,
	shield: int,
	rage: int,
	status_tags: Array[String],
	animate: bool = true
) -> void:
	hp_bar.max_value = maxi(1, max_hp)
	rage_bar.max_value = BattleUnit.MAX_RAGE

	if animate and is_inside_tree():
		var tw: Tween = create_tween()
		tw.set_parallel(true)
		tw.tween_property(hp_bar, "value", float(hp), 0.16)
		tw.tween_property(rage_bar, "value", float(rage), 0.16)
	else:
		hp_bar.value = float(hp)
		rage_bar.value = float(rage)

	if shield > 0:
		hp_text.text = "%d/%d (+%d)" % [hp, max_hp, shield]
	else:
		hp_text.text = "%d/%d" % [hp, max_hp]
	rage_text.text = "Nộ %d/100" % rage
	status_label.text = " ".join(status_tags)

	# Đổi màu HP động theo % máu còn lại & làm sáng thanh Nộ khi đầy 100
	if _hp_fill_style != null and max_hp > 0:
		var ratio: float = float(hp) / float(max_hp)
		if team == 0:
			if ratio <= 0.25:
				_hp_fill_style.bg_color = Color(0.92, 0.28, 0.24, 1.0)
			elif ratio <= 0.50:
				_hp_fill_style.bg_color = Color(0.94, 0.70, 0.20, 1.0)
			else:
				_hp_fill_style.bg_color = Color(0.22, 0.78, 0.44, 1.0)
	if _rage_fill_style != null:
		_rage_fill_style.bg_color = Color(1.0, 0.90, 0.30, 1.0) if rage >= BattleUnit.MAX_RAGE else Color(0.92, 0.60, 0.14, 1.0)


func update_rage(rage: int) -> void:
	rage_bar.max_value = BattleUnit.MAX_RAGE
	if is_inside_tree():
		var tw: Tween = create_tween()
		tw.tween_property(rage_bar, "value", float(rage), 0.14)
	else:
		rage_bar.value = float(rage)
	rage_text.text = "Nộ %d/100" % rage


func play_attack_lunge(is_skill: bool, speed_mult: float) -> void:
	if not is_inside_tree() or _is_dead:
		return
	pivot_offset = size * 0.5
	var target_scale: Vector2 = Vector2(1.12, 1.12) if is_skill else Vector2(1.06, 1.06)
	var dur: float = 0.12 / maxf(1.0, speed_mult)
	var tw: Tween = create_tween()
	tw.tween_property(self, "scale", target_scale, dur)
	tw.tween_property(self, "scale", Vector2.ONE, dur)
	if is_skill:
		var glow_tw: Tween = create_tween()
		glow_tw.tween_property(self, "modulate", Color(1.3, 1.2, 0.8, 1.0), dur)
		glow_tw.tween_property(self, "modulate", Color(1, 1, 1, 1), dur)


func play_hit_flash(is_crit: bool, speed_mult: float) -> void:
	if not is_inside_tree() or _is_dead:
		return
	pivot_offset = size * 0.5
	var dur: float = 0.11 / maxf(1.0, speed_mult)
	var flash_col: Color = Color(1.4, 0.55, 0.35, 1.0) if is_crit else Color(1.25, 0.65, 0.65, 1.0)
	var tw: Tween = create_tween()
	tw.set_parallel(true)
	tw.tween_property(self, "modulate", flash_col, dur * 0.5)
	tw.tween_property(self, "scale", Vector2(0.94, 0.94), dur * 0.5)
	tw.chain().set_parallel(true)
	tw.tween_property(self, "modulate", Color(1, 1, 1, 1), dur)
	tw.tween_property(self, "scale", Vector2.ONE, dur)


func mark_dead() -> void:
	_is_dead = true
	status_label.text = "GỤC"
	hp_bar.value = 0
	rage_bar.value = 0
	if is_inside_tree():
		var tw: Tween = create_tween()
		tw.tween_property(self, "modulate", Color(0.55, 0.55, 0.6, 0.32), 0.22)
	else:
		modulate = Color(0.55, 0.55, 0.6, 0.32)


func spawn_floating_text(text_val: String, col: Color, is_big: bool, speed_mult: float) -> void:
	if not is_inside_tree():
		return
	var lbl: Label = Label.new()
	lbl.text = text_val
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_color_override("font_color", col)
	lbl.add_theme_color_override("font_outline_color", Color(0.05, 0.06, 0.1, 1.0))
	lbl.add_theme_constant_override("outline_size", 4)
	lbl.add_theme_font_size_override("font_size", 24 if is_big else 19)
	lbl.position = Vector2(10.0, 26.0)
	lbl.size = Vector2(maxf(160.0, size.x - 20.0), 34.0)
	fx_layer.add_child(lbl)

	var dur: float = 0.68 / maxf(1.0, speed_mult)
	var tw: Tween = create_tween()
	tw.set_parallel(true)
	tw.tween_property(lbl, "position:y", lbl.position.y - 44.0, dur)
	tw.tween_property(lbl, "modulate:a", 0.0, dur)
	tw.chain().tween_callback(lbl.queue_free)
