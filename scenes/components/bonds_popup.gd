extends Control

signal closed

var _summary_label: Label = null
var _list_vbox: VBoxContainer = null


func _ready() -> void:
	_build_ui()
	GameState.heroes_changed.connect(func() -> void:
		if visible:
			refresh_ui()
	)


func _build_ui() -> void:
	var dim: ColorRect = ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.04, 0.06, 0.11, 0.82)
	add_child(dim)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel: PanelContainer = UiKit.make_panel("dark", 14)
	panel.custom_minimum_size = Vector2(960.0, 580.0)
	center.add_child(panel)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	panel.add_child(vb)

	var hdr: HBoxContainer = HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 10)
	vb.add_child(hdr)

	var ttl: Label = Label.new()
	ttl.text = "LIÊN KẾT DUYÊN TƯỚNG (CỘNG CHỈ SỐ TOÀN ĐỘI)"
	ttl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiThemeHelper.apply_heading_font(ttl, 26)
	ttl.add_theme_color_override("font_color", UiThemeHelper.COL_GOLD_BORDER)
	hdr.add_child(ttl)

	var close_btn: Button = UiKit.make_button("Đóng", "secondary", "", Vector2(132.0, 54.0))
	close_btn.pressed.connect(func() -> void:
		visible = false
		closed.emit()
	)
	hdr.add_child(close_btn)

	_summary_label = Label.new()
	_summary_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_summary_label.add_theme_font_size_override("font_size", 19)
	_summary_label.add_theme_color_override("font_color", Color(0.50, 0.96, 0.74, 1.0))
	vb.add_child(_summary_label)

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(scroll)

	_list_vbox = VBoxContainer.new()
	_list_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list_vbox.add_theme_constant_override("separation", 8)
	scroll.add_child(_list_vbox)


func open_popup() -> void:
	visible = true
	refresh_ui()


func refresh_ui() -> void:
	if _summary_label == null or _list_vbox == null:
		return
	_summary_label.text = BondSystem.get_total_summary_text()
	for c: Node in _list_vbox.get_children():
		c.queue_free()

	for st: Dictionary in BondSystem.get_all_bond_statuses():
		_list_vbox.add_child(_build_bond_card(st))


func _build_bond_card(st: Dictionary) -> PanelContainer:
	var t1_on: bool = bool(st.get("tier1_active", false))
	var t2_on: bool = bool(st.get("tier2_active", false))
	var card: PanelContainer = PanelContainer.new()
	var bcol: Color = UiThemeHelper.COL_GOLD_BORDER if t2_on else (UiThemeHelper.COL_TEAL_TOP if t1_on else Color(0.36, 0.40, 0.48, 0.72))
	var bg: Color = Color(0.08, 0.20, 0.22, 0.95) if t1_on else Color(0.06, 0.086, 0.145, 0.94)
	card.add_theme_stylebox_override("panel", UiThemeHelper.make_panel_style(bg, bcol, 10, 2, 10))

	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	card.add_child(vb)

	var top_row: HBoxContainer = HBoxContainer.new()
	vb.add_child(top_row)

	var nm: Label = Label.new()
	nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nm.text = "%s  (%d/%d sở hữu • %d/%d đạt 3★)" % [
		str(st.get("name", "")),
		int(st.get("owned_count", 0)),
		int(st.get("total_count", 0)),
		int(st.get("star3_count", 0)),
		int(st.get("total_count", 0)),
	]
	nm.add_theme_font_size_override("font_size", 19)
	nm.add_theme_color_override("font_color", UiThemeHelper.COL_GOLD_BORDER if t1_on else UiThemeHelper.COL_PARCHMENT_BG)
	top_row.add_child(nm)

	var status_lbl: Label = Label.new()
	status_lbl.text = "BẬC 2 KÍCH HOẠT" if t2_on else ("BẬC 1 KÍCH HOẠT" if t1_on else "CHƯA KÍCH HOẠT")
	status_lbl.add_theme_font_size_override("font_size", 16)
	status_lbl.add_theme_color_override("font_color", Color(0.46, 0.96, 0.64, 1.0) if t1_on else Color(0.68, 0.72, 0.80, 1.0))
	top_row.add_child(status_lbl)

	var heroes_row: HBoxContainer = HBoxContainer.new()
	heroes_row.add_theme_constant_override("separation", 8)
	vb.add_child(heroes_row)

	var hids: Array = st.get("hero_ids", []) as Array
	for raw_id: Variant in hids:
		var hid: String = str(raw_id)
		var hdef: HeroDefinition = GameState.get_hero_definition(hid)
		if hdef == null:
			continue
		var inst: HeroInstance = GameState.get_hero_instance(hid)
		var owned: bool = inst != null
		var pbox: PanelContainer = PanelContainer.new()
		pbox.custom_minimum_size = Vector2(68.0, 74.0)
		var pcol: Color = GameEnums.rarity_color(hdef.rarity) if owned else Color(0.32, 0.34, 0.40, 0.7)
		pbox.add_theme_stylebox_override("panel", UiThemeHelper.make_panel_style(Color(0.08, 0.11, 0.18, 0.95), pcol, 8, 2, 3))
		var pvb: VBoxContainer = VBoxContainer.new()
		pvb.alignment = BoxContainer.ALIGNMENT_CENTER
		pvb.add_theme_constant_override("separation", 1)
		pbox.add_child(pvb)

		var pic: TextureRect = TextureRect.new()
		pic.custom_minimum_size = Vector2(46.0, 46.0)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.texture = GameState.get_hero_portrait_texture(hid)
		pic.modulate = Color(1, 1, 1, 1) if owned else Color(0.42, 0.42, 0.46, 0.65)
		pvb.add_child(pic)

		var hl: Label = Label.new()
		hl.text = "%d★" % inst.star if owned else "Chưa có"
		hl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		hl.add_theme_font_size_override("font_size", 12)
		hl.add_theme_color_override("font_color", UiThemeHelper.COL_GOLD_BORDER if (owned and inst.star >= 3) else Color(0.78, 0.80, 0.86, 1.0))
		pvb.add_child(hl)
		heroes_row.add_child(pbox)

	var bonus_lbl: Label = Label.new()
	bonus_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bonus_lbl.add_theme_font_size_override("font_size", 16)
	bonus_lbl.text = "Mốc 1 (Đủ tướng): %s   |   Mốc 2 (Đủ 3★): %s" % [str(st.get("tier1_text", "")), str(st.get("tier2_text", ""))]
	bonus_lbl.add_theme_color_override("font_color", Color(0.72, 0.94, 0.84, 1.0) if t1_on else Color(0.75, 0.78, 0.84, 1.0))
	vb.add_child(bonus_lbl)
	return card
