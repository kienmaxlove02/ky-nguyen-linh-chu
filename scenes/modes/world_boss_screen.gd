extends Control

signal world_boss_closed
signal world_boss_battle_requested

var _header_sub_label: Label = null
var _boss_portrait: TextureRect = null
var _boss_name_label: Label = null
var _boss_desc_label: Label = null
var _record_label: Label = null
var _fight_btn: Button = null
var _milestones_vbox: VBoxContainer = null
var _feedback_label: Label = null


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
	bg_tex.modulate = Color(0.55, 0.50, 0.58, 1.0)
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
	back_btn.pressed.connect(func() -> void: world_boss_closed.emit())
	hdr_row.add_child(back_btn)

	var title_vb: VBoxContainer = VBoxContainer.new()
	title_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_vb.add_theme_constant_override("separation", 2)
	hdr_row.add_child(title_vb)

	var ttl: Label = Label.new()
	ttl.text = "TRÙM THẾ GIỚI OFFLINE"
	UiThemeHelper.apply_heading_font(ttl, 30)
	ttl.add_theme_color_override("font_color", UiThemeHelper.COL_GOLD_BORDER)
	title_vb.add_child(ttl)

	_header_sub_label = Label.new()
	_header_sub_label.add_theme_font_size_override("font_size", 18)
	_header_sub_label.add_theme_color_override("font_color", UiThemeHelper.COL_PARCHMENT_BG)
	title_vb.add_child(_header_sub_label)

	# Body: Left Boss card + Right 8 Milestones
	var body: HBoxContainer = HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 12)
	root_vb.add_child(body)

	var left_panel: PanelContainer = UiKit.make_panel("dark", 14)
	left_panel.custom_minimum_size = Vector2(410.0, 0.0)
	body.add_child(left_panel)

	var lvb: VBoxContainer = VBoxContainer.new()
	lvb.add_theme_constant_override("separation", 10)
	lvb.alignment = BoxContainer.ALIGNMENT_CENTER
	left_panel.add_child(lvb)

	_boss_portrait = TextureRect.new()
	_boss_portrait.custom_minimum_size = Vector2(210.0, 210.0)
	_boss_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_boss_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_boss_portrait.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	lvb.add_child(_boss_portrait)

	_boss_name_label = Label.new()
	_boss_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiThemeHelper.apply_heading_font(_boss_name_label, 28)
	_boss_name_label.add_theme_color_override("font_color", UiThemeHelper.COL_GOLD_BORDER)
	lvb.add_child(_boss_name_label)

	_boss_desc_label = Label.new()
	_boss_desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_boss_desc_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_desc_label.add_theme_font_size_override("font_size", 18)
	_boss_desc_label.add_theme_color_override("font_color", UiThemeHelper.COL_PARCHMENT_BG)
	lvb.add_child(_boss_desc_label)

	_record_label = Label.new()
	_record_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_record_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_record_label.add_theme_font_size_override("font_size", 19)
	_record_label.add_theme_color_override("font_color", Color(0.55, 0.96, 0.78, 1.0))
	lvb.add_child(_record_label)

	_fight_btn = UiKit.make_button("KHIÊU CHIẾN TRÙM (10 HIỆP)", "primary", "ic_campaign", Vector2(280.0, 80.0))
	_fight_btn.pressed.connect(func() -> void: world_boss_battle_requested.emit())
	lvb.add_child(_fight_btn)

	_feedback_label = Label.new()
	_feedback_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_feedback_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_feedback_label.add_theme_font_size_override("font_size", 16)
	_feedback_label.text = ""
	lvb.add_child(_feedback_label)

	# Right milestones panel
	var right_panel: PanelContainer = UiKit.make_panel("dark", 12)
	right_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(right_panel)

	var rvb: VBoxContainer = VBoxContainer.new()
	rvb.add_theme_constant_override("separation", 8)
	right_panel.add_child(rvb)

	var m_title: Label = Label.new()
	m_title.text = "MỐC THƯỞNG SÁT THƯƠNG TRONG NGÀY (8 MỐC)"
	UiThemeHelper.apply_heading_font(m_title, 22)
	m_title.add_theme_color_override("font_color", UiThemeHelper.COL_GOLD_BORDER)
	rvb.add_child(m_title)

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rvb.add_child(scroll)

	_milestones_vbox = VBoxContainer.new()
	_milestones_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_milestones_vbox.add_theme_constant_override("separation", 8)
	scroll.add_child(_milestones_vbox)


func refresh_ui() -> void:
	WorldBossSystem.ensure_daily_reset()
	var boss: Dictionary = WorldBossSystem.get_today_boss()
	var rem: int = WorldBossSystem.get_remaining_attempts()
	var max_a: int = WorldBossSystem.get_max_attempts()
	var el: GameEnums.Element = GameEnums.element_from_string(str(boss.get("element", "FIRE")))
	var hid: String = str(boss.get("hero_id", "hero_viem_long"))

	_header_sub_label.text = "Xoay vòng 4 hệ mỗi ngày  •  Lượt hôm nay: %d/%d  •  LC Đội Ta: %s" % [
		rem, max_a, UiFormat.compact_number(GameState.get_formation_power())
	]

	var cast_tex: Texture2D = AssetContract.get_cast_pose_texture(hid)
	_boss_portrait.texture = cast_tex if cast_tex != null else GameState.get_hero_portrait_texture(hid)
	_boss_name_label.text = "%s (%s)" % [str(boss.get("name", "Trùm Thế Giới")), GameEnums.element_to_vi(el)]
	_boss_name_label.add_theme_color_override("font_color", GameEnums.element_color(el).lightened(0.22))
	_boss_desc_label.text = "%s\n%s" % [str(boss.get("title", "")), str(boss.get("description", ""))]
	_record_label.text = "Sát thương cao nhất hôm nay: %s\nKỷ lục mọi thời đại: %s" % [
		UiFormat.compact_number(GameState.world_boss_daily_best),
		UiFormat.compact_number(GameState.world_boss_all_time_best),
	]

	var chk: Dictionary = WorldBossSystem.can_challenge()
	_fight_btn.disabled = not bool(chk["ok"])
	_fight_btn.add_theme_font_size_override("font_size", 21)
	_fight_btn.text = "KHIÊU CHIẾN (%d/%d)" % [rem, max_a] if rem > 0 else "HẾT LƯỢT HÔM NAY"
	if bool(chk["ok"]):
		UiThemeHelper.apply_teal_cta(_fight_btn)
	else:
		UiThemeHelper.apply_bronze_button(_fight_btn)

	for c: Node in _milestones_vbox.get_children():
		c.queue_free()

	for m: Dictionary in WorldBossSystem.get_milestones_status():
		_milestones_vbox.add_child(_build_milestone_row(m))


func _build_milestone_row(m: Dictionary) -> PanelContainer:
	var claimed: bool = bool(m.get("claimed", false))
	var can_claim: bool = bool(m.get("can_claim", false))
	var req_dmg: int = int(m.get("damage", 0))

	var card: PanelContainer = PanelContainer.new()
	var border_col: Color = UiThemeHelper.COL_GOLD_BORDER if can_claim else (Color(0.28, 0.56, 0.42, 0.85) if claimed else Color(0.35, 0.40, 0.50, 0.7))
	var bg_col: Color = Color(0.08, 0.22, 0.22, 0.94) if can_claim else Color(0.06, 0.086, 0.145, 0.92)
	card.add_theme_stylebox_override("panel", UiThemeHelper.make_panel_style(bg_col, border_col, 10, 2, 10))

	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	card.add_child(row)

	var info_vb: VBoxContainer = VBoxContainer.new()
	info_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_vb.add_theme_constant_override("separation", 4)
	row.add_child(info_vb)

	var top_lbl: Label = Label.new()
	top_lbl.text = "%s  (Đạt %s / %s ST)" % [
		str(m.get("title", "")),
		UiFormat.compact_short(mini(GameState.world_boss_daily_best, req_dmg)),
		UiFormat.compact_short(req_dmg),
	]
	top_lbl.add_theme_font_size_override("font_size", 19)
	top_lbl.add_theme_color_override("font_color", UiThemeHelper.COL_GOLD_BORDER if can_claim else UiThemeHelper.COL_PARCHMENT_BG)
	info_vb.add_child(top_lbl)

	var rew_parts: Array[String] = [
		"+%s Vàng" % UiFormat.compact_short(int(m.get("gold", 0))),
		"+%s EXP" % UiFormat.compact_short(int(m.get("exp_stone", 0))),
		"+%d Ngọc" % int(m.get("gems", 0)),
		"+%d Mảnh" % int(m.get("shards", 0)),
	]
	var rid: String = str(m.get("rune_id", ""))
	if not rid.is_empty():
		var rdef: Dictionary = GameState.rune_defs.get(rid, {}) as Dictionary
		rew_parts.append("+1 %s" % str(rdef.get("name", rid)))

	var rew_lbl: Label = Label.new()
	rew_lbl.text = "  •  ".join(rew_parts)
	rew_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rew_lbl.add_theme_font_size_override("font_size", 16)
	rew_lbl.add_theme_color_override("font_color", Color(0.76, 0.90, 0.84, 1.0))
	info_vb.add_child(rew_lbl)

	var btn: Button = Button.new()
	btn.custom_minimum_size = Vector2(140.0, 58.0)
	btn.add_theme_font_size_override("font_size", 18)
	if claimed:
		btn.text = "Đã Nhận"
		btn.disabled = true
		UiThemeHelper.apply_bronze_button(btn)
	elif can_claim:
		btn.text = "NHẬN QUÀ"
		UiThemeHelper.apply_teal_cta(btn)
		var mid: String = str(m.get("id", ""))
		btn.pressed.connect(func() -> void: _on_claim_milestone(mid))
	else:
		btn.text = "Chưa Đạt"
		btn.disabled = true
		UiThemeHelper.apply_bronze_button(btn)
	row.add_child(btn)
	return card


func _on_claim_milestone(mid: String) -> void:
	var res: Dictionary = WorldBossSystem.claim_milestone(mid)
	_feedback_label.text = str(res["message"])
	_feedback_label.add_theme_color_override("font_color", Color(0.46, 0.96, 0.64, 1.0) if bool(res["ok"]) else UiThemeHelper.COL_DANGER.lightened(0.25))
	refresh_ui()
