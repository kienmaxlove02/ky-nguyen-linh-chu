extends Control

@onready var altar_panel: PanelContainer = $RootHBox/LeftCol/AltarPanel
@onready var pity_bar: ProgressBar = $RootHBox/LeftCol/AltarPanel/VBox/PityBar
@onready var pity_label: Label = $RootHBox/LeftCol/AltarPanel/VBox/PityLabel
@onready var rate_panel: PanelContainer = $RootHBox/RightCol/RatePanel
@onready var rate_label: Label = $RootHBox/RightCol/RatePanel/RateLabel
@onready var balance_label: Label = $RootHBox/LeftCol/BalanceLabel
@onready var pull1_btn: Button = $RootHBox/LeftCol/PullRow/Pull1Btn
@onready var pull10_btn: Button = $RootHBox/LeftCol/PullRow/Pull10Btn
@onready var feedback_label: Label = $RootHBox/LeftCol/FeedbackLabel
@onready var pool_scroll_vbox: VBoxContainer = $RootHBox/RightCol/PoolPanel/VBox/Scroll/PoolVBox

@onready var result_overlay: Control = $ResultOverlay
@onready var result_panel: PanelContainer = $ResultOverlay/Center/Panel
@onready var result_header: Label = $ResultOverlay/Center/Panel/VBox/ResultHeader
@onready var result_grid: GridContainer = $ResultOverlay/Center/Panel/VBox/Scroll/ResultGrid
@onready var again_btn: Button = $ResultOverlay/Center/Panel/VBox/BtnRow/AgainBtn
@onready var close_result_btn: Button = $ResultOverlay/Center/Panel/VBox/BtnRow/CloseResultBtn

var _last_pull_count: int = 1


func _ready() -> void:
	UiThemeHelper.apply_dark_hud_panel(altar_panel, 14)
	UiThemeHelper.apply_parchment_panel(rate_panel, 12)
	UiThemeHelper.apply_bronze_button(pull1_btn)
	UiThemeHelper.apply_teal_cta(pull10_btn)
	UiThemeHelper.apply_parchment_panel(result_panel, 14)
	UiThemeHelper.apply_teal_cta(again_btn)
	UiThemeHelper.apply_bronze_button(close_result_btn)

	rate_label.add_theme_color_override("font_color", UiThemeHelper.COL_INK_DARK)
	result_header.add_theme_color_override("font_color", UiThemeHelper.COL_INK_DARK)

	var pity_bg: StyleBoxFlat = StyleBoxFlat.new()
	pity_bg.bg_color = Color(0.10, 0.08, 0.06, 1.0)
	pity_bg.set_corner_radius_all(6)
	var pity_fill: StyleBoxFlat = StyleBoxFlat.new()
	pity_fill.bg_color = Color(0.95, 0.74, 0.22, 1.0)
	pity_fill.set_corner_radius_all(6)
	pity_bar.add_theme_stylebox_override("background", pity_bg)
	pity_bar.add_theme_stylebox_override("fill", pity_fill)

	pull1_btn.pressed.connect(func() -> void: _do_summon(1))
	pull10_btn.pressed.connect(func() -> void: _do_summon(10))
	again_btn.pressed.connect(func() -> void: _do_summon(_last_pull_count))
	close_result_btn.pressed.connect(func() -> void: result_overlay.visible = false)

	GameState.resources_changed.connect(refresh_ui)
	GameState.state_loaded.connect(refresh_ui)

	result_overlay.visible = false
	feedback_label.text = ""
	_populate_ssr_preview()
	refresh_ui()


func refresh_ui() -> void:
	var pity_limit: int = GachaSystem.get_pity_limit()
	var pity_now: int = GameState.pity_counter
	var remain: int = maxi(1, pity_limit - pity_now)
	pity_bar.max_value = float(pity_limit)
	pity_bar.value = float(pity_now)
	pity_label.text = "Bảo hiểm SSR: %d / %d  (Còn %d lượt chắc chắn nhận SSR!)" % [pity_now, pity_limit, remain]

	var rates: Dictionary = GachaSystem.get_rates_display()
	var ssr_cnt: int = 0
	var sr_cnt: int = 0
	var r_cnt: int = 0
	for def: HeroDefinition in GameState.get_all_hero_definitions():
		match def.rarity:
			GameEnums.Rarity.SSR:
				ssr_cnt += 1
			GameEnums.Rarity.SR:
				sr_cnt += 1
			_:
				r_cnt += 1

	rate_label.text = (
		"BẢNG TỈ LỆ TRIỆU HỒI (CHỈ DÙNG TIỀN TRONG GAME)\n"
		+ "SSR: %d%% (%d tướng)   |   SR: %d%% (%d tướng)   |   R: %d%% (%d tướng)\n"
		+ "• Quay x10 giảm 10%% Ngọc và đảm bảo ít nhất 1 SR trở lên.\n"
		+ "• Bảo hiểm cứng: Tối đa %d lượt chắc chắn ra SSR (tự reset khi trúng SSR)."
	) % [
		int(round(float(rates["SSR"]) * 100.0)), ssr_cnt,
		int(round(float(rates["SR"]) * 100.0)), sr_cnt,
		int(round(float(rates["R"]) * 100.0)), r_cnt,
		pity_limit,
	]

	balance_label.text = "Đang có: %d Vé Triệu Hồi   |   %d Ngọc Linh" % [GameState.summon_tickets, GameState.gems]

	var single_gem: int = GachaSystem.get_single_gem_cost()
	var ten_gem: int = GachaSystem.get_ten_gem_cost()
	if GameState.summon_tickets >= 1:
		pull1_btn.icon = GameState.get_ui_icon("currency_ticket")
		pull1_btn.text = "TRIỆU HỒI x1\n(1 Vé Triệu Hồi)"
	else:
		pull1_btn.icon = GameState.get_ui_icon("currency_gem")
		pull1_btn.text = "TRIỆU HỒI x1\n(%d Ngọc Linh)" % single_gem
	pull1_btn.expand_icon = true

	if GameState.summon_tickets >= 10:
		pull10_btn.icon = GameState.get_ui_icon("currency_ticket")
		pull10_btn.text = "TRIỆU HỒI x10\n(10 Vé Triệu Hồi)"
	else:
		pull10_btn.icon = GameState.get_ui_icon("currency_gem")
		pull10_btn.text = "TRIỆU HỒI x10\n(%d Ngọc Linh)" % ten_gem
	pull10_btn.expand_icon = true


func _populate_ssr_preview() -> void:
	for child: Node in pool_scroll_vbox.get_children():
		child.queue_free()
	var ssr_names: Array[String] = []
	for def: HeroDefinition in GameState.get_all_hero_definitions():
		if def.rarity == GameEnums.Rarity.SSR:
			ssr_names.append("★ %s [%s • %s]" % [def.name, GameEnums.element_to_vi(def.element), GameEnums.class_to_vi(def.hero_class)])
	var lbl: Label = Label.new()
	lbl.text = "Danh sách 12 Linh Tướng SSR có thể triệu hồi:\n" + "   •   ".join(ssr_names)
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.add_theme_font_size_override("font_size", 15)
	lbl.add_theme_color_override("font_color", Color(0.98, 0.88, 0.56, 1.0))
	pool_scroll_vbox.add_child(lbl)


func _do_summon(count: int) -> void:
	_last_pull_count = count
	var res: Dictionary = GachaSystem.perform_summon(count, true)
	if not bool(res["ok"]):
		feedback_label.text = str(res["message"])
		feedback_label.add_theme_color_override("font_color", Color(1.0, 0.48, 0.45, 1.0))
		return

	feedback_label.text = str(res["message"])
	feedback_label.add_theme_color_override("font_color", Color(0.48, 0.96, 0.64, 1.0))
	_show_results(res)
	refresh_ui()


func _show_results(res: Dictionary) -> void:
	var results: Array = res.get("results", [])
	result_header.text = "KẾT QUẢ TRIỆU HỒI %dx  (Bảo hiểm SSR: %d/%d)" % [
		results.size(),
		int(res["pity_counter"]),
		int(res["pity_limit"]),
	]
	again_btn.text = "Quay Tiếp %dx" % _last_pull_count
	result_grid.columns = 5 if results.size() > 1 else 1

	for child: Node in result_grid.get_children():
		child.queue_free()

	for raw_item: Variant in results:
		if not (raw_item is Dictionary):
			continue
		var entry: Dictionary = raw_item
		var r: GameEnums.Rarity = int(entry["rarity"]) as GameEnums.Rarity
		var el: GameEnums.Element = int(entry["element"]) as GameEnums.Element
		var hc: GameEnums.HeroClass = int(entry["hero_class"]) as GameEnums.HeroClass
		var rar_col: Color = GameEnums.rarity_color(r)

		var card: PanelContainer = PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var bg_c: Color = Color(0.26, 0.20, 0.08, 1.0) if r == GameEnums.Rarity.SSR else (
			Color(0.20, 0.14, 0.28, 1.0) if r == GameEnums.Rarity.SR else Color(0.15, 0.19, 0.26, 1.0)
		)
		card.add_theme_stylebox_override("panel", UiThemeHelper.make_panel_style(bg_c, rar_col, 10, 3 if r == GameEnums.Rarity.SSR else 2, 8))

		var vb: VBoxContainer = VBoxContainer.new()
		vb.add_theme_constant_override("separation", 4)
		card.add_child(vb)

		var top_lbl: Label = Label.new()
		var pity_tag: String = " ★BẢO HIỂM!" if bool(entry["triggered_pity"]) else ""
		top_lbl.text = "[%s] %s%s" % [GameEnums.rarity_to_string(r), GameEnums.element_to_vi(el), pity_tag]
		top_lbl.add_theme_color_override("font_color", rar_col)
		top_lbl.add_theme_font_size_override("font_size", 14)
		top_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vb.add_child(top_lbl)

		var p_tex: TextureRect = TextureRect.new()
		p_tex.custom_minimum_size = Vector2(0, 88)
		p_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		p_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		p_tex.texture = GameState.get_hero_portrait_texture(str(entry["hero_id"]))
		vb.add_child(p_tex)

		var name_lbl: Label = Label.new()
		name_lbl.text = str(entry["name"])
		name_lbl.add_theme_color_override("font_color", Color(1.0, 0.98, 0.92, 1.0))
		name_lbl.add_theme_font_size_override("font_size", 16)
		name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vb.add_child(name_lbl)

		var sub_lbl: Label = Label.new()
		var own_tag: String = "MỚI!" if bool(entry["is_new"]) else "+1 Bản sao"
		sub_lbl.text = "%s • %s" % [GameEnums.class_to_vi(hc), own_tag]
		sub_lbl.add_theme_color_override("font_color", Color(0.48, 0.96, 0.64, 1.0) if bool(entry["is_new"]) else Color(0.95, 0.84, 0.56, 1.0))
		sub_lbl.add_theme_font_size_override("font_size", 13)
		sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vb.add_child(sub_lbl)

		result_grid.add_child(card)

	result_overlay.visible = true
