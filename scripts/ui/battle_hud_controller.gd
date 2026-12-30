class_name BattleHudController
extends RefCounted

## Quản lý toàn bộ lớp HUD trong trận: thanh trên cùng, thanh Nộ Linh Chủ,
## thanh đội hình 5 tướng phía dưới (HP/Nộ), nhật ký chiến đấu và trạng thái tốc độ/âm thanh.

var title_label: Label = null
var round_label: Label = null
var summoner_bar: ProgressBar = null
var summoner_label: Label = null
var summoner_cast_btn: Button = null
var summoner_auto_btn: Button = null
var speed_btn: Button = null
var audio_btn: Button = null
var log_label: Label = null
var aura_badge_label: Label = null
var team_strip_row: HBoxContainer = null

var _team_strip_widgets: Dictionary = {}
var _log_lines: Array[String] = []
var _max_rounds: int = BattleEngine.MAX_ROUNDS


func bind(nodes: Dictionary) -> void:
	title_label = nodes.get("title_label", null) as Label
	round_label = nodes.get("round_label", null) as Label
	summoner_bar = nodes.get("summoner_bar", null) as ProgressBar
	summoner_label = nodes.get("summoner_label", null) as Label
	summoner_cast_btn = nodes.get("summoner_cast_btn", null) as Button
	summoner_auto_btn = nodes.get("summoner_auto_btn", null) as Button
	speed_btn = nodes.get("speed_btn", null) as Button
	audio_btn = nodes.get("audio_btn", null) as Button
	log_label = nodes.get("log_label", null) as Label
	aura_badge_label = nodes.get("aura_badge_label", null) as Label
	team_strip_row = nodes.get("team_strip_row", null) as HBoxContainer


func reset_for_battle(header_text: String, max_rounds: int, aura_or_modifier: String) -> void:
	_max_rounds = maxi(1, max_rounds)
	_log_lines.clear()
	if log_label != null:
		log_label.text = TranslationServer.translate("BATTLE_ENTERING")
	if title_label != null:
		title_label.text = header_text
	update_round(1)
	if summoner_cast_btn != null:
		summoner_cast_btn.disabled = true
		summoner_cast_btn.text = TranslationServer.translate("BATTLE_SUMMONER_CAST")
		UiThemeHelper.apply_bronze_button(summoner_cast_btn)
	if summoner_bar != null:
		summoner_bar.max_value = 100.0
		summoner_bar.value = 0.0
	if summoner_label != null:
		summoner_label.text = "Linh Chủ: 0/100"
	if aura_badge_label != null:
		aura_badge_label.text = aura_or_modifier


func update_round(round_num: int) -> void:
	if round_label != null:
		round_label.text = "Hiệp %d / %d" % [round_num, _max_rounds]


func update_summoner_rage(rage_val: int) -> void:
	if summoner_bar != null:
		summoner_bar.value = float(clampi(rage_val, 0, 100))
	if summoner_label != null:
		summoner_label.text = "Linh Chủ Nộ: %d/100" % clampi(rage_val, 0, 100)


func append_log(line: String) -> void:
	_log_lines.append(line)
	if _log_lines.size() > 2:
		_log_lines.remove_at(0)
	if log_label != null:
		log_label.text = "  •  ".join(_log_lines)


func sync_audio_button() -> void:
	if audio_btn != null and is_instance_valid(audio_btn):
		audio_btn.text = ""
		audio_btn.icon = AssetContract.get_svg_icon("ic_sound_off" if AudioManager.muted else "ic_sound_on")
		audio_btn.expand_icon = true
		audio_btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sync_summoner_auto_button()


func sync_summoner_auto_button() -> void:
	if summoner_auto_btn == null or not is_instance_valid(summoner_auto_btn):
		return
	var is_auto: bool = AudioManager.auto_summoner_skill
	summoner_auto_btn.text = "Auto: BẬT" if is_auto else "Auto: TẮT"
	if is_auto:
		UiThemeHelper.apply_teal_cta(summoner_auto_btn)
	else:
		UiThemeHelper.apply_bronze_button(summoner_auto_btn)


func update_speed_button(speed_mult: float) -> void:
	if speed_btn != null:
		speed_btn.text = "x3" if speed_mult >= 2.5 else ("x2" if speed_mult >= 1.5 else "x1")


func build_team_strip(initial_snapshots: Array) -> void:
	_team_strip_widgets.clear()
	if team_strip_row == null:
		return
	for c: Node in team_strip_row.get_children():
		team_strip_row.remove_child(c)
		c.queue_free()

	var hp_bg: StyleBoxFlat = StyleBoxFlat.new()
	hp_bg.bg_color = Color(0.05, 0.07, 0.12, 1.0)
	hp_bg.set_corner_radius_all(3)
	var hp_fill: StyleBoxFlat = StyleBoxFlat.new()
	hp_fill.bg_color = Color(0.24, 0.86, 0.48, 1.0)
	hp_fill.set_corner_radius_all(3)
	var rg_fill: StyleBoxFlat = StyleBoxFlat.new()
	rg_fill.bg_color = UiThemeHelper.COL_GOLD_BORDER
	rg_fill.set_corner_radius_all(3)

	for raw_snap: Variant in initial_snapshots:
		if not (raw_snap is Dictionary):
			continue
		var snap: Dictionary = raw_snap
		if int(snap.get("team", 1)) != 0:
			continue
		var uid: String = str(snap["unit_id"])
		var hid: String = str(snap.get("hero_id", ""))
		var el: GameEnums.Element = int(snap["element"]) as GameEnums.Element
		var card: PanelContainer = PanelContainer.new()
		card.custom_minimum_size = Vector2(96.0, 52.0)
		card.add_theme_stylebox_override(
			"panel",
			UiThemeHelper.make_panel_style(Color(0.06, 0.09, 0.15, 0.94), GameEnums.element_color(el), 8, 2, 4)
		)
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 5)
		card.add_child(row)

		var port: TextureRect = TextureRect.new()
		port.custom_minimum_size = Vector2(36.0, 36.0)
		port.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		port.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		port.texture = GameState.get_hero_portrait_texture(hid)
		row.add_child(port)

		var bars: VBoxContainer = VBoxContainer.new()
		bars.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bars.alignment = BoxContainer.ALIGNMENT_CENTER
		bars.add_theme_constant_override("separation", 4)
		row.add_child(bars)

		var hbar: ProgressBar = ProgressBar.new()
		hbar.custom_minimum_size = Vector2(0.0, 9.0)
		hbar.max_value = float(maxi(1, int(snap.get("max_hp", 100))))
		hbar.value = float(int(snap.get("hp", int(snap.get("max_hp", 100)))))
		hbar.show_percentage = false
		hbar.add_theme_stylebox_override("background", hp_bg)
		hbar.add_theme_stylebox_override("fill", hp_fill)
		bars.add_child(hbar)

		var rbar: ProgressBar = ProgressBar.new()
		rbar.custom_minimum_size = Vector2(0.0, 8.0)
		rbar.max_value = 100.0
		rbar.value = float(int(snap.get("rage", 0)))
		rbar.show_percentage = false
		rbar.add_theme_stylebox_override("background", hp_bg)
		rbar.add_theme_stylebox_override("fill", rg_fill)
		bars.add_child(rbar)

		team_strip_row.add_child(card)
		_team_strip_widgets[uid] = {"card": card, "hp_bar": hbar, "rage_bar": rbar, "port": port}


func sync_team_strip_unit(uid: String, hp: int, max_hp: int, rage: int, is_dead: bool = false) -> void:
	if not _team_strip_widgets.has(uid):
		return
	var w: Dictionary = _team_strip_widgets[uid] as Dictionary
	var hbar: ProgressBar = w["hp_bar"] as ProgressBar
	var rbar: ProgressBar = w["rage_bar"] as ProgressBar
	var card: PanelContainer = w["card"] as PanelContainer
	if is_instance_valid(hbar) and max_hp > 0:
		hbar.max_value = float(max_hp)
		hbar.value = float(maxi(0, hp))
	if is_instance_valid(rbar) and rage >= 0:
		rbar.value = float(clampi(rage, 0, 100))
	if is_instance_valid(card):
		card.modulate = Color(0.45, 0.45, 0.50, 0.72) if is_dead else Color.WHITE
