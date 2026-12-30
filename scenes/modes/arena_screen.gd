extends Control

signal arena_closed
signal arena_battle_requested(opponent: Dictionary)

var _opponents: Array[Dictionary] = []
var _season_label: Label = null
var _season_claim_btn: Button = null
var _season_milestones_row: HBoxContainer = null
var _season_feedback_label: Label = null
var _countdown_label: Label = null
var _attempt_bar: ProgressBar = null
var _cd_accum: float = 0.0

@onready var header_panel: PanelContainer = $VBox/HeaderPanel
@onready var back_btn: Button = $VBox/HeaderPanel/Row/BackBtn
@onready var rank_panel: PanelContainer = $VBox/BodyRow/RankPanel
@onready var rank_label: Label = $VBox/BodyRow/RankPanel/VBox/RankLabel
@onready var refresh_btn: Button = $VBox/BodyRow/RankPanel/VBox/RefreshBtn
@onready var list_panel: PanelContainer = $VBox/BodyRow/ListPanel
@onready var opp_vbox: VBoxContainer = $VBox/BodyRow/ListPanel/Scroll/OppVBox


func _ready() -> void:
	UiThemeHelper.apply_dark_hud_panel(header_panel, 10)
	UiThemeHelper.apply_dark_hud_panel(rank_panel, 12)
	UiThemeHelper.apply_dark_hud_panel(list_panel, 10)

	back_btn.text = "Quay lại"
	back_btn.icon = AssetContract.get_svg_icon("ic_back")
	back_btn.expand_icon = true
	back_btn.custom_minimum_size = Vector2(120.0, 56.0)
	UiThemeHelper.apply_bronze_button(back_btn)

	refresh_btn.custom_minimum_size.y = 56.0
	refresh_btn.add_theme_font_size_override("font_size", 19)
	UiThemeHelper.apply_bronze_button(refresh_btn)

	rank_label.add_theme_font_size_override("font_size", 18)
	rank_label.add_theme_color_override("font_color", UiThemeHelper.COL_PARCHMENT_BG)

	back_btn.pressed.connect(func() -> void: arena_closed.emit())
	refresh_btn.pressed.connect(_roll_opponents)
	GameState.modes_progress_changed.connect(refresh_ui)
	GameState.formation_changed.connect(refresh_ui)
	GameState.heroes_changed.connect(refresh_ui)
	GameState.state_loaded.connect(refresh_ui)

	_setup_season_controls()
	_roll_opponents()


func _process(delta: float) -> void:
	_cd_accum += delta
	if _cd_accum >= 1.0:
		_cd_accum = 0.0
		_update_countdown_text()


func _update_countdown_text() -> void:
	if _countdown_label == null:
		return
	var now_dt: Dictionary = Time.get_datetime_dict_from_system()
	var sec_today: int = int(now_dt.get("hour", 0)) * 3600 + int(now_dt.get("minute", 0)) * 60 + int(now_dt.get("second", 0))
	var rem_sec: int = maxi(0, 86400 - sec_today)
	var hh: int = rem_sec / 3600
	var mm: int = (rem_sec % 3600) / 60
	var ss: int = rem_sec % 60
	var sinfo: Dictionary = ArenaSystem.get_season_info()
	_countdown_label.text = "Làm mới lượt sau: %02d:%02d:%02d  •  Mùa giải còn %d ngày" % [hh, mm, ss, int(sinfo["days_left"])]


func _setup_season_controls() -> void:
	var rank_vb: VBoxContainer = rank_panel.get_node("VBox") as VBoxContainer
	if rank_vb == null:
		return

	_attempt_bar = ProgressBar.new()
	_attempt_bar.custom_minimum_size = Vector2(0.0, 14.0)
	_attempt_bar.max_value = float(ArenaSystem.DAILY_FREE_ATTEMPTS)
	_attempt_bar.show_percentage = false
	var bg: StyleBoxFlat = StyleBoxFlat.new()
	bg.bg_color = Color(0.05, 0.08, 0.13, 1.0)
	bg.set_corner_radius_all(5)
	var fill: StyleBoxFlat = StyleBoxFlat.new()
	fill.bg_color = UiThemeHelper.COL_TEAL_TOP
	fill.set_corner_radius_all(5)
	_attempt_bar.add_theme_stylebox_override("background", bg)
	_attempt_bar.add_theme_stylebox_override("fill", fill)
	rank_vb.add_child(_attempt_bar)
	rank_vb.move_child(_attempt_bar, 1)

	_countdown_label = Label.new()
	_countdown_label.add_theme_font_size_override("font_size", 16)
	_countdown_label.add_theme_color_override("font_color", UiThemeHelper.COL_GOLD_BORDER)
	_countdown_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rank_vb.add_child(_countdown_label)
	rank_vb.move_child(_countdown_label, 2)

	var sep: HSeparator = HSeparator.new()
	rank_vb.add_child(sep)

	_season_label = Label.new()
	_season_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_season_label.add_theme_font_size_override("font_size", 17)
	_season_label.add_theme_color_override("font_color", UiThemeHelper.COL_PARCHMENT_BG)
	rank_vb.add_child(_season_label)

	_season_claim_btn = Button.new()
	_season_claim_btn.custom_minimum_size = Vector2(0, 56)
	_season_claim_btn.add_theme_font_size_override("font_size", 19)
	_season_claim_btn.pressed.connect(_on_claim_season_pressed)
	rank_vb.add_child(_season_claim_btn)

	_season_milestones_row = HBoxContainer.new()
	_season_milestones_row.add_theme_constant_override("separation", 6)
	rank_vb.add_child(_season_milestones_row)

	_season_feedback_label = Label.new()
	_season_feedback_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_season_feedback_label.add_theme_font_size_override("font_size", 16)
	_season_feedback_label.text = ""
	rank_vb.add_child(_season_feedback_label)


func _on_claim_season_pressed() -> void:
	var res: Dictionary = ArenaSystem.claim_season_reward()
	if _season_feedback_label != null:
		_season_feedback_label.text = str(res["message"])
		_season_feedback_label.add_theme_color_override(
			"font_color",
			Color(0.46, 0.96, 0.64, 1.0) if bool(res["ok"]) else UiThemeHelper.COL_DANGER.lightened(0.25)
		)
	refresh_ui()


func _roll_opponents() -> void:
	GameState.arena_defeated_ids.clear()
	_opponents = ArenaSystem.generate_ai_opponents()
	refresh_ui()


func refresh_ui() -> void:
	var rinfo: Dictionary = ArenaSystem.get_rank_info(GameState.arena_points)
	var next_pts: int = int(rinfo["next_points"])
	var next_str: String = "Mốc kế tiếp: %s điểm" % UiFormat.compact_number(next_pts) if next_pts > 0 else "HẠNG CAO NHẤT: HUYỀN THOẠI"
	var rem_att: int = ArenaSystem.get_remaining_attempts()
	rank_label.text = (
		"Hạng [%s]  •  %s điểm\n"
		+ "Lượt hôm nay: %d / %d  •  %s\n"
		+ "Thắng: +%s Vàng • +%s Ngọc • +120 EXP  (Đội ta: %s LC)"
	) % [
		str(rinfo["name"]),
		UiFormat.compact_number(GameState.arena_points),
		rem_att,
		ArenaSystem.DAILY_FREE_ATTEMPTS,
		next_str,
		UiFormat.compact_number(int(rinfo["win_gold"])),
		UiFormat.compact_number(int(rinfo["win_gems"])),
		UiFormat.compact_number(GameState.get_formation_power()),
	]
	if _attempt_bar != null:
		_attempt_bar.max_value = float(ArenaSystem.DAILY_FREE_ATTEMPTS)
		_attempt_bar.value = float(rem_att)
	_update_countdown_text()

	for c: Node in opp_vbox.get_children():
		c.queue_free()

	for opp: Dictionary in _opponents:
		opp_vbox.add_child(_build_opponent_card(opp))

	_refresh_season_panel()


func _refresh_season_panel() -> void:
	if _season_label == null or _season_claim_btn == null:
		return
	var sinfo: Dictionary = ArenaSystem.get_season_info()
	var tk_str: String = " • +%d Vé" % int(sinfo["season_tickets"]) if int(sinfo["season_tickets"]) > 0 else ""
	var rune_str: String = " • +1 Cổ Ngữ SSR" if bool(sinfo["grants_ssr_rune"]) else ""
	_season_label.text = (
		"MÙA GIẢI TUẦN (%s)\n"
		+ "Quà [%s]: +%s Ngọc • +%s EXP%s%s\n"
		+ "Tiến độ: %d / %d trận tuần này"
	) % [
		str(sinfo["season_id"]),
		str(sinfo["rank_name"]),
		UiFormat.compact_number(int(sinfo["season_gems"])),
		UiFormat.compact_number(int(sinfo["season_exp"])),
		tk_str,
		rune_str,
		mini(int(sinfo["matches"]), int(sinfo["min_matches"])),
		int(sinfo["min_matches"]),
	]
	if bool(sinfo["claimed"]):
		_season_claim_btn.text = "Đã Nhận Quà Mùa Này"
		_season_claim_btn.disabled = true
		UiThemeHelper.apply_bronze_button(_season_claim_btn)
	elif bool(sinfo["can_claim"]):
		_season_claim_btn.text = "NHẬN QUÀ MÙA GIẢI"
		_season_claim_btn.disabled = false
		UiThemeHelper.apply_teal_cta(_season_claim_btn)
	else:
		_season_claim_btn.text = "Cần %d/%d trận để nhận" % [int(sinfo["matches"]), int(sinfo["min_matches"])]
		_season_claim_btn.disabled = true
		UiThemeHelper.apply_bronze_button(_season_claim_btn)
	UiThemeHelper.set_red_dot(_season_claim_btn, bool(sinfo["can_claim"]), 14.0, -4.0, 3.0)

	if _season_milestones_row != null:
		for c: Node in _season_milestones_row.get_children():
			c.queue_free()
		for m: Dictionary in ArenaSystem.get_season_win_milestones_status():
			var tw: int = int(m["wins"])
			var mb: Button = Button.new()
			mb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			mb.custom_minimum_size = Vector2(0.0, 48.0)
			mb.add_theme_font_size_override("font_size", 14)
			mb.clip_text = true
			if bool(m["claimed"]):
				mb.text = "%d Thắng (OK)" % tw
				mb.disabled = true
				UiThemeHelper.apply_bronze_button(mb)
			elif bool(m["can_claim"]):
				mb.text = "Nhận %dW" % tw
				UiThemeHelper.apply_teal_cta(mb)
				mb.pressed.connect(func() -> void: _on_claim_win_milestone(tw))
			else:
				mb.text = "%d/%d Thắng" % [mini(GameState.arena_season_wins, tw), tw]
				mb.disabled = true
				UiThemeHelper.apply_bronze_button(mb)
			_season_milestones_row.add_child(mb)


func _on_claim_win_milestone(target_wins: int) -> void:
	var res: Dictionary = ArenaSystem.claim_season_win_milestone(target_wins)
	if _season_feedback_label != null:
		_season_feedback_label.text = str(res["message"])
		_season_feedback_label.add_theme_color_override(
			"font_color",
			Color(0.46, 0.96, 0.64, 1.0) if bool(res["ok"]) else UiThemeHelper.COL_DANGER.lightened(0.25)
		)
	refresh_ui()


func _build_opponent_card(opp: Dictionary) -> PanelContainer:
	var card: PanelContainer = PanelContainer.new()
	card.add_theme_stylebox_override(
		"panel",
		UiThemeHelper.make_panel_style(Color(0.06, 0.086, 0.145, 0.94), UiThemeHelper.COL_GOLD_BORDER, 12, 2, 10)
	)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	card.add_child(vbox)

	var top_row: HBoxContainer = HBoxContainer.new()
	vbox.add_child(top_row)

	var name_lbl: Label = Label.new()
	name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_lbl.text = "%s  [%s]" % [str(opp["name"]), str(opp["tier_label"])]
	name_lbl.add_theme_color_override("font_color", UiThemeHelper.COL_GOLD_BORDER)
	name_lbl.add_theme_font_size_override("font_size", 21)
	top_row.add_child(name_lbl)

	var pts_lbl: Label = Label.new()
	pts_lbl.text = "LC %s  •  %sđ (+%d)" % [
		UiFormat.compact_number(int(opp["power"])),
		UiFormat.compact_number(int(opp["points"])),
		int(opp["win_points"]),
	]
	pts_lbl.add_theme_color_override("font_color", UiThemeHelper.COL_PARCHMENT_BG)
	pts_lbl.add_theme_font_size_override("font_size", 18)
	top_row.add_child(pts_lbl)

	# Hàng chân dung 5 tướng AI + nút Thách Đấu bên phải
	var mid_row: HBoxContainer = HBoxContainer.new()
	mid_row.add_theme_constant_override("separation", 8)
	vbox.add_child(mid_row)

	var portrait_row: HBoxContainer = HBoxContainer.new()
	portrait_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	portrait_row.add_theme_constant_override("separation", 6)
	mid_row.add_child(portrait_row)

	var raw_roster: Variant = opp.get("roster", [])
	if raw_roster is Array:
		for raw_e: Variant in raw_roster:
			if not (raw_e is Dictionary):
				continue
			var ed: Dictionary = raw_e
			var hid: String = str(ed.get("hero_id", ""))
			var def: HeroDefinition = GameState.get_hero_definition(hid)
			if def == null:
				continue
			var pbox: PanelContainer = PanelContainer.new()
			pbox.custom_minimum_size = Vector2(64.0, 68.0)
			pbox.add_theme_stylebox_override("panel", UiThemeHelper.make_panel_style(Color(0.08, 0.11, 0.18, 0.96), GameEnums.element_color(def.element), 8, 2, 3))
			var pvb: VBoxContainer = VBoxContainer.new()
			pvb.alignment = BoxContainer.ALIGNMENT_CENTER
			pvb.add_theme_constant_override("separation", 1)
			pbox.add_child(pvb)

			var pic: TextureRect = TextureRect.new()
			pic.custom_minimum_size = Vector2(44.0, 44.0)
			pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			pic.texture = GameState.get_hero_portrait_texture(hid)
			pvb.add_child(pic)

			var lvl: Label = Label.new()
			lvl.text = "Lv.%d" % int(ed.get("level", 1))
			lvl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			lvl.add_theme_font_size_override("font_size", 12)
			lvl.add_theme_color_override("font_color", UiThemeHelper.COL_PARCHMENT_BG)
			pvb.add_child(lvl)
			portrait_row.add_child(pbox)

	var fight_btn: Button = Button.new()
	fight_btn.custom_minimum_size = Vector2(180, 68)
	fight_btn.add_theme_font_size_override("font_size", 20)
	var chk: Dictionary = ArenaSystem.can_challenge(opp)
	var defeated: bool = ArenaSystem.is_opponent_defeated(str(opp.get("id", "")))
	if defeated:
		fight_btn.text = "ĐÃ THẮNG"
		fight_btn.disabled = true
		UiThemeHelper.apply_bronze_button(fight_btn)
	elif ArenaSystem.get_remaining_attempts() <= 0:
		fight_btn.text = "HẾT LƯỢT"
		fight_btn.disabled = true
		UiThemeHelper.apply_bronze_button(fight_btn)
	else:
		fight_btn.text = "THÁCH ĐẤU"
		fight_btn.icon = AssetContract.get_svg_icon("ic_arena")
		fight_btn.expand_icon = true
		fight_btn.disabled = not bool(chk["ok"])
		UiThemeHelper.apply_teal_cta(fight_btn)
		var opp_copy: Dictionary = opp.duplicate(true)
		fight_btn.pressed.connect(func() -> void: arena_battle_requested.emit(opp_copy))
	mid_row.add_child(fight_btn)

	return card
