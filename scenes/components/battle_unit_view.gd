extends Control

## Hiển thị 1 tướng trên sân đấu 16:9 theo phong cách video tham khảo:
## Overhead HUD (Lv + HP bar mỏng + Rage bar mỏng + Buff tags) phía trên nhân vật đứng trên vòng phép
var unit_id: String = ""
var team: int = 0
var _is_dead: bool = false
var _hp_fill_style: StyleBoxFlat = null
var _rage_fill_style: StyleBoxFlat = null

@onready var overhead_box: VBoxContainer = $VBox/Overhead
@onready var lv_label: Label = $VBox/Overhead/TopLine/LvLabel
@onready var status_label: Label = $VBox/Overhead/TopLine/StatusLabel
@onready var hp_bar: ProgressBar = $VBox/Overhead/HpBar
@onready var rage_bar: ProgressBar = $VBox/Overhead/RageBar
@onready var silhouette: HeroSilhouette = $VBox/Silhouette
@onready var name_label: Label = $VBox/NameLabel
@onready var fx_layer: Control = $FxLayer


func _ready() -> void:
	_setup_bar_styles()


func _setup_bar_styles() -> void:
	var bg_style: StyleBoxFlat = StyleBoxFlat.new()
	bg_style.bg_color = Color(0.06, 0.06, 0.08, 0.92)
	bg_style.set_corner_radius_all(3)

	_hp_fill_style = StyleBoxFlat.new()
	_hp_fill_style.bg_color = Color(0.24, 0.82, 0.44, 1.0)
	_hp_fill_style.set_corner_radius_all(3)
	hp_bar.add_theme_stylebox_override("background", bg_style)
	hp_bar.add_theme_stylebox_override("fill", _hp_fill_style)

	_rage_fill_style = StyleBoxFlat.new()
	_rage_fill_style.bg_color = Color(0.96, 0.72, 0.16, 1.0)
	_rage_fill_style.set_corner_radius_all(2)
	rage_bar.add_theme_stylebox_override("background", bg_style.duplicate())
	rage_bar.add_theme_stylebox_override("fill", _rage_fill_style)


func setup_empty(_slot_index: int, _is_enemy: bool) -> void:
	unit_id = ""
	_is_dead = false
	visible = true
	modulate = Color(1, 1, 1, 0.0)


func setup_from_snapshot(snap: Dictionary) -> void:
	unit_id = str(snap["unit_id"])
	team = int(snap["team"])
	_is_dead = false
	visible = true
	modulate = Color(1, 1, 1, 1)

	var el: GameEnums.Element = int(snap["element"]) as GameEnums.Element
	var hc: GameEnums.HeroClass = int(snap["hero_class"]) as GameEnums.HeroClass
	var rar: GameEnums.Rarity = int(snap["rarity"]) as GameEnums.Rarity
	var is_boss: bool = bool(snap["is_boss"])
	var el_col: Color = GameEnums.element_color(el)

	silhouette.setup(str(snap.get("hero_id", "")), el, hc, rar, is_boss, team == 1)

	if _hp_fill_style != null:
		_hp_fill_style.bg_color = Color(0.24, 0.82, 0.44, 1.0) if team == 0 else Color(0.90, 0.30, 0.28, 1.0)

	lv_label.text = "BOSS Lv.%d" % int(snap["level"]) if is_boss else "Lv.%d %s" % [int(snap["level"]), GameEnums.element_to_vi(el)]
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

	var sh_txt: String = " +%d" % shield if shield > 0 else ""
	var tag_str: String = " ".join(status_tags)
	status_label.text = (tag_str + sh_txt).strip_edges()

	if _hp_fill_style != null and max_hp > 0 and team == 0:
		var ratio: float = float(hp) / float(max_hp)
		if ratio <= 0.25:
			_hp_fill_style.bg_color = Color(0.94, 0.28, 0.24, 1.0)
		elif ratio <= 0.50:
			_hp_fill_style.bg_color = Color(0.96, 0.72, 0.20, 1.0)
		else:
			_hp_fill_style.bg_color = Color(0.24, 0.82, 0.44, 1.0)

	if _rage_fill_style != null:
		_rage_fill_style.bg_color = Color(1.0, 0.92, 0.34, 1.0) if rage >= BattleUnit.MAX_RAGE else Color(0.95, 0.64, 0.16, 1.0)


func update_rage(rage: int) -> void:
	rage_bar.max_value = BattleUnit.MAX_RAGE
	if is_inside_tree():
		var tw: Tween = create_tween()
		tw.tween_property(rage_bar, "value", float(rage), 0.14)
	else:
		rage_bar.value = float(rage)
	if _rage_fill_style != null:
		_rage_fill_style.bg_color = Color(1.0, 0.92, 0.34, 1.0) if rage >= BattleUnit.MAX_RAGE else Color(0.95, 0.64, 0.16, 1.0)


func play_attack_lunge(is_skill: bool, speed_mult: float) -> void:
	if not is_inside_tree() or _is_dead:
		return
	silhouette.pivot_offset = silhouette.size * 0.5
	var target_scale: Vector2 = Vector2(1.18, 1.18) if is_skill else Vector2(1.10, 1.10)
	var dur: float = 0.11 / maxf(1.0, speed_mult)
	var tw: Tween = create_tween()
	tw.tween_property(silhouette, "scale", target_scale, dur)
	tw.tween_property(silhouette, "scale", Vector2.ONE, dur)
	if is_skill:
		var glow_tw: Tween = create_tween()
		glow_tw.tween_property(self, "modulate", Color(1.35, 1.25, 0.85, 1.0), dur)
		glow_tw.tween_property(self, "modulate", Color(1, 1, 1, 1), dur)


func play_hit_flash(is_crit: bool, speed_mult: float) -> void:
	if not is_inside_tree() or _is_dead:
		return
	silhouette.pivot_offset = silhouette.size * 0.5
	var dur: float = 0.10 / maxf(1.0, speed_mult)
	var flash_col: Color = Color(1.45, 0.52, 0.32, 1.0) if is_crit else Color(1.30, 0.68, 0.68, 1.0)
	var tw: Tween = create_tween()
	tw.set_parallel(true)
	tw.tween_property(self, "modulate", flash_col, dur * 0.5)
	tw.tween_property(silhouette, "scale", Vector2(0.90, 0.90), dur * 0.5)
	tw.chain().set_parallel(true)
	tw.tween_property(self, "modulate", Color(1, 1, 1, 1), dur)
	tw.tween_property(silhouette, "scale", Vector2.ONE, dur)


func mark_dead() -> void:
	_is_dead = true
	status_label.text = "GỤC"
	hp_bar.value = 0
	rage_bar.value = 0
	if is_inside_tree():
		var tw: Tween = create_tween()
		tw.tween_property(self, "modulate", Color(0.45, 0.45, 0.50, 0.22), 0.22)
	else:
		modulate = Color(0.45, 0.45, 0.50, 0.22)


func spawn_floating_text(text_val: String, col: Color, is_big: bool, speed_mult: float) -> void:
	if not is_inside_tree():
		return
	var lbl: Label = Label.new()
	lbl.text = text_val
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_color_override("font_color", col)
	lbl.add_theme_color_override("font_outline_color", Color(0.04, 0.03, 0.03, 1.0))
	lbl.add_theme_constant_override("outline_size", 5)
	lbl.add_theme_font_size_override("font_size", 26 if is_big else 20)
	lbl.position = Vector2(-10.0, 22.0)
	lbl.size = Vector2(maxf(180.0, size.x + 20.0), 36.0)
	fx_layer.add_child(lbl)

	var dur: float = 0.65 / maxf(1.0, speed_mult)
	var tw: Tween = create_tween()
	tw.set_parallel(true)
	tw.tween_property(lbl, "position:y", lbl.position.y - 46.0, dur)
	tw.tween_property(lbl, "modulate:a", 0.0, dur)
	tw.chain().tween_callback(lbl.queue_free)
