extends Control

signal weekly_trial_closed
signal weekly_trial_battle_requested(stage_num: int)

var _header_sub_label: Label = null
var _theme_title_label: Label = null
var _theme_desc_label: Label = null
var _stages_vbox: VBoxContainer = null


func _ready() -> void:
	_build_layout()
	GameState.modes_progress_changed.connect(refresh_ui)
	GameState.formation_changed.connect(refresh_ui)
	GameState.heroes_changed.connect(refresh_ui)
	GameState.state_loaded.connect(refresh_ui)
	refresh_ui()


func _build_layout() -> void:
	var bg_tex: TextureRect = TextureRect.new()
	bg_tex.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg_tex.texture = GameState.get_cached_texture("res://assets/backgrounds/bg_battle.png")
	bg_tex.modulate = Color(0.48, 0.56, 0.64, 1.0)
	add_child(bg_tex)

	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 14)
	margin.add_theme_constant_override("margin_right", 14)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_bottom", 10)
	add_child(margin)

	var root_vb: VBoxContainer = VBoxContainer.new()
	root_vb.add_theme_constant_override("separation", 10)
	margin.add_child(root_vb)

	# Header
	var hdr: PanelContainer = UiKit.make_panel("dark", 10)
	root_vb.add_child(hdr)
	var hdr_row: HBoxContainer = HBoxContainer.new()
	hdr_row.add_theme_constant_override("separation", 12)
	hdr.add_child(hdr_row)

	var back_btn: Button = UiKit.make_button("Quay lại", "secondary", "ic_back", Vector2(176.0, 56.0))
	back_btn.pressed.connect(func() -> void: weekly_trial_closed.emit())
	hdr_row.add_child(back_btn)

	var title_vb: VBoxContainer = VBoxContainer.new()
	title_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_vb.add_theme_constant_override("separation", 2)
	hdr_row.add_child(title_vb)

	var ttl: Label = Label.new()
	ttl.text = "THỬ THÁCH TUẦN (7 ẢI LUẬT ĐẶC BIỆT)"
	UiThemeHelper.apply_heading_font(ttl, 28)
	ttl.add_theme_color_override("font_color", UiThemeHelper.COL_GOLD_BORDER)
	title_vb.add_child(ttl)

	_header_sub_label = Label.new()
	_header_sub_label.add_theme_font_size_override("font_size", 18)
	_header_sub_label.add_theme_color_override("font_color", UiThemeHelper.COL_PARCHMENT_BG)
	title_vb.add_child(_header_sub_label)

	# Weekly theme banner
	var theme_panel: PanelContainer = PanelContainer.new()
	theme_panel.add_theme_stylebox_override(
		"panel",
		UiThemeHelper.make_panel_style(Color(0.06, 0.20, 0.24, 0.94), UiThemeHelper.COL_GOLD_BORDER, 12, 2, 12)
	)
	root_vb.add_child(theme_panel)

	var tvb: VBoxContainer = VBoxContainer.new()
	tvb.add_theme_constant_override("separation", 4)
	theme_panel.add_child(tvb)

	_theme_title_label = Label.new()
	UiThemeHelper.apply_heading_font(_theme_title_label, 24)
	_theme_title_label.add_theme_color_override("font_color", UiThemeHelper.COL_GOLD_BORDER)
	tvb.add_child(_theme_title_label)

	_theme_desc_label = Label.new()
	_theme_desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_theme_desc_label.add_theme_font_size_override("font_size", 18)
	_theme_desc_label.add_theme_color_override("font_color", UiThemeHelper.COL_PARCHMENT_BG)
	tvb.add_child(_theme_desc_label)

	# Stage list
	var list_panel: PanelContainer = UiKit.make_panel("dark", 10)
	list_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vb.add_child(list_panel)

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	list_panel.add_child(scroll)

	_stages_vbox = VBoxContainer.new()
	_stages_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_stages_vbox.add_theme_constant_override("separation", 10)
	scroll.add_child(_stages_vbox)


func refresh_ui() -> void:
	WeeklyTrialSystem.ensure_weekly_reset()
	var theme: Dictionary = WeeklyTrialSystem.get_current_theme()
	var stages: Array[Dictionary] = WeeklyTrialSystem.get_stages()
	var days_left: int = WeeklyTrialSystem.get_days_left()

	_header_sub_label.text = "Tiến độ tuần này: %d / %d ải  •  Làm mới sau %d ngày  •  LC Đội Ta: %s" % [
		GameState.weekly_trial_cleared_stage,
		stages.size(),
		days_left,
		UiFormat.compact_number(GameState.get_formation_power()),
	]
	_theme_title_label.text = "LUẬT TUẦN NÀY: %s" % str(theme.get("name", ""))
	_theme_desc_label.text = str(theme.get("description", ""))

	for c: Node in _stages_vbox.get_children():
		c.queue_free()

	for st: Dictionary in stages:
		_stages_vbox.add_child(_build_stage_card(st))


func _build_stage_card(st: Dictionary) -> PanelContainer:
	var snum: int = int(st.get("stage", 1))
	var cleared: bool = bool(st.get("cleared", false))
	var unlocked: bool = bool(st.get("unlocked", false))

	var card: PanelContainer = PanelContainer.new()
	var border_col: Color = Color(0.28, 0.70, 0.52, 0.9) if cleared else (UiThemeHelper.COL_GOLD_BORDER if unlocked else Color(0.35, 0.38, 0.46, 0.7))
	card.add_theme_stylebox_override("panel", UiThemeHelper.make_panel_style(Color(0.06, 0.086, 0.145, 0.94), border_col, 10, 2, 10))

	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	card.add_child(row)

	var left_vb: VBoxContainer = VBoxContainer.new()
	left_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_vb.add_theme_constant_override("separation", 6)
	row.add_child(left_vb)

	var name_lbl: Label = Label.new()
	name_lbl.text = "%s  •  Địch Lv.%d (%d★)%s" % [
		str(st.get("name", "Ải %d" % snum)),
		int(st.get("level", 20)),
		int(st.get("star", 2)),
		"  [ĐÃ VƯỢT]" if cleared else "",
	]
	name_lbl.add_theme_font_size_override("font_size", 20)
	name_lbl.add_theme_color_override("font_color", Color(0.48, 0.94, 0.70, 1.0) if cleared else UiThemeHelper.COL_GOLD_BORDER)
	left_vb.add_child(name_lbl)

	var mid_row: HBoxContainer = HBoxContainer.new()
	mid_row.add_theme_constant_override("separation", 8)
	left_vb.add_child(mid_row)

	var raw_e: Variant = st.get("enemies", [])
	if raw_e is Array:
		for e_id_v: Variant in (raw_e as Array):
			var hid: String = str(e_id_v)
			var hdef: HeroDefinition = GameState.get_hero_definition(hid)
			if hdef == null:
				continue
			var pbox: PanelContainer = PanelContainer.new()
			pbox.custom_minimum_size = Vector2(52.0, 52.0)
			pbox.add_theme_stylebox_override("panel", UiThemeHelper.make_panel_style(Color(0.08, 0.11, 0.18, 0.96), GameEnums.element_color(hdef.element), 8, 2, 2))
			var pic: TextureRect = TextureRect.new()
			pic.custom_minimum_size = Vector2(44.0, 44.0)
			pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			pic.texture = GameState.get_hero_portrait_texture(hid)
			pbox.add_child(pic)
			mid_row.add_child(pbox)

	var rew_parts: Array[String] = [
		"+%s Vàng" % UiFormat.compact_short(int(st.get("gold", 0))),
		"+%s EXP" % UiFormat.compact_short(int(st.get("exp_stone", 0))),
		"+%d Ngọc" % int(st.get("gems", 0)),
		"+%d Mảnh" % int(st.get("shards", 0)),
	]
	var tk: int = int(st.get("tickets", 0))
	if tk > 0:
		rew_parts.append("+%d Vé" % tk)
	var eq_r: String = str(st.get("equip_rarity", ""))
	if not eq_r.is_empty():
		rew_parts.append("+1 Đồ %s" % eq_r)

	var rew_lbl: Label = Label.new()
	rew_lbl.text = "Thưởng: " + "  •  ".join(rew_parts)
	rew_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rew_lbl.add_theme_font_size_override("font_size", 16)
	rew_lbl.add_theme_color_override("font_color", UiThemeHelper.COL_PARCHMENT_BG)
	left_vb.add_child(rew_lbl)

	var btn: Button = Button.new()
	btn.custom_minimum_size = Vector2(168.0, 68.0)
	btn.add_theme_font_size_override("font_size", 19)
	if not unlocked:
		btn.text = "KHÓA"
		btn.disabled = true
		UiThemeHelper.apply_bronze_button(btn)
	elif cleared:
		btn.text = "ĐÁNH LẠI"
		UiThemeHelper.apply_bronze_button(btn)
		btn.pressed.connect(func() -> void: weekly_trial_battle_requested.emit(snum))
	else:
		btn.text = "KHIÊU CHIẾN"
		btn.icon = AssetContract.get_svg_icon("ic_campaign")
		btn.expand_icon = true
		UiThemeHelper.apply_teal_cta(btn)
		btn.pressed.connect(func() -> void: weekly_trial_battle_requested.emit(snum))
	row.add_child(btn)
	return card
