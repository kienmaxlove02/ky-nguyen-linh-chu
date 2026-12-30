extends Control

signal arena_closed
signal arena_battle_requested(opponent: Dictionary)

var _opponents: Array[Dictionary] = []
var _season_label: Label = null
var _season_claim_btn: Button = null
var _season_feedback_label: Label = null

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
	UiThemeHelper.apply_parchment_panel(list_panel, 10)
	UiThemeHelper.apply_bronze_button(back_btn)
	UiThemeHelper.apply_bronze_button(refresh_btn)

	back_btn.pressed.connect(func() -> void: arena_closed.emit())
	refresh_btn.pressed.connect(_roll_opponents)
	GameState.modes_progress_changed.connect(refresh_ui)
	GameState.formation_changed.connect(refresh_ui)
	GameState.heroes_changed.connect(refresh_ui)
	GameState.state_loaded.connect(refresh_ui)

	_setup_season_controls()
	_roll_opponents()


func _setup_season_controls() -> void:
	var rank_vb: VBoxContainer = rank_panel.get_node("VBox") as VBoxContainer
	if rank_vb == null:
		return
	var sep: HSeparator = HSeparator.new()
	rank_vb.add_child(sep)

	_season_label = Label.new()
	_season_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_season_label.add_theme_font_size_override("font_size", 14)
	_season_label.add_theme_color_override("font_color", Color(0.98, 0.88, 0.56, 1.0))
	rank_vb.add_child(_season_label)

	_season_claim_btn = Button.new()
	_season_claim_btn.custom_minimum_size = Vector2(0, 44)
	_season_claim_btn.add_theme_font_size_override("font_size", 15)
	_season_claim_btn.pressed.connect(_on_claim_season_pressed)
	rank_vb.add_child(_season_claim_btn)

	_season_feedback_label = Label.new()
	_season_feedback_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_season_feedback_label.add_theme_font_size_override("font_size", 13)
	_season_feedback_label.text = ""
	rank_vb.add_child(_season_feedback_label)


func _on_claim_season_pressed() -> void:
	var res: Dictionary = ArenaSystem.claim_season_reward()
	if _season_feedback_label != null:
		_season_feedback_label.text = str(res["message"])
		_season_feedback_label.add_theme_color_override(
			"font_color",
			Color(0.46, 0.96, 0.64, 1.0) if bool(res["ok"]) else Color(1.0, 0.56, 0.48, 1.0)
		)
	refresh_ui()


func _roll_opponents() -> void:
	GameState.arena_defeated_ids.clear()
	_opponents = ArenaSystem.generate_ai_opponents()
	refresh_ui()


func refresh_ui() -> void:
	var rinfo: Dictionary = ArenaSystem.get_rank_info(GameState.arena_points)
	var next_pts: int = int(rinfo["next_points"])
	var next_str: String = "Mốc thăng hạng kế tiếp: %d điểm" % next_pts if next_pts > 0 else "ĐÃ ĐẠT HẠNG CAO NHẤT: HUYỀN THOẠI!"
	var rem_att: int = ArenaSystem.get_remaining_attempts()
	rank_label.text = (
		"Hạng hiện tại: [%s]  •  Điểm: %d  •  Lượt hôm nay: %d / %d\n"
		+ "%s\n"
		+ "Thưởng mỗi trận thắng: +%d Vàng | +%d Ngọc | +120 EXP  (Đội ta: %d LC)"
	) % [
		str(rinfo["name"]),
		GameState.arena_points,
		rem_att,
		ArenaSystem.DAILY_FREE_ATTEMPTS,
		next_str,
		int(rinfo["win_gold"]),
		int(rinfo["win_gems"]),
		GameState.get_formation_power(),
	]

	for c: Node in opp_vbox.get_children():
		c.queue_free()

	for opp: Dictionary in _opponents:
		opp_vbox.add_child(_build_opponent_card(opp))

	_refresh_season_panel()


func _refresh_season_panel() -> void:
	if _season_label == null or _season_claim_btn == null:
		return
	var sinfo: Dictionary = ArenaSystem.get_season_info()
	var tk_str: String = " | +%d Vé" % int(sinfo["season_tickets"]) if int(sinfo["season_tickets"]) > 0 else ""
	var rune_str: String = " | +1 Cổ Ngữ SSR" if bool(sinfo["grants_ssr_rune"]) else ""
	_season_label.text = (
		"MÙA GIẢI TUẦN (%s • Còn %d ngày)\n"
		+ "Thưởng hạng [%s]: +%d Ngọc | +%d EXP%s%s\n"
		+ "Điều kiện: Đánh %d / %d trận tuần này"
	) % [
		str(sinfo["season_id"]),
		int(sinfo["days_left"]),
		str(sinfo["rank_name"]),
		int(sinfo["season_gems"]),
		int(sinfo["season_exp"]),
		tk_str,
		rune_str,
		mini(int(sinfo["matches"]), int(sinfo["min_matches"])),
		int(sinfo["min_matches"]),
	]
	if bool(sinfo["claimed"]):
		_season_claim_btn.text = "✓ Đã Nhận Thưởng Mùa Này"
		_season_claim_btn.disabled = true
		UiThemeHelper.apply_bronze_button(_season_claim_btn)
	elif bool(sinfo["can_claim"]):
		_season_claim_btn.text = "★ NHẬN QUÀ MÙA GIẢI"
		_season_claim_btn.disabled = false
		UiThemeHelper.apply_teal_cta(_season_claim_btn)
	else:
		_season_claim_btn.text = "Cần đủ %d/%d trận để nhận" % [int(sinfo["matches"]), int(sinfo["min_matches"])]
		_season_claim_btn.disabled = true
		UiThemeHelper.apply_bronze_button(_season_claim_btn)
	UiThemeHelper.set_red_dot(_season_claim_btn, bool(sinfo["can_claim"]), 14.0, -4.0, 3.0)


func _build_opponent_card(opp: Dictionary) -> PanelContainer:
	var card: PanelContainer = PanelContainer.new()
	UiThemeHelper.apply_parchment_card(card, 12)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	card.add_child(vbox)

	var top_row: HBoxContainer = HBoxContainer.new()
	vbox.add_child(top_row)

	var name_lbl: Label = Label.new()
	name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_lbl.text = "%s  [%s]" % [str(opp["name"]), str(opp["tier_label"])]
	name_lbl.add_theme_color_override("font_color", UiThemeHelper.COL_INK_DARK)
	name_lbl.add_theme_font_size_override("font_size", 20)
	top_row.add_child(name_lbl)

	var pts_lbl: Label = Label.new()
	pts_lbl.text = "Điểm: %d (+%d)" % [int(opp["points"]), int(opp["win_points"])]
	pts_lbl.add_theme_color_override("font_color", Color(0.64, 0.24, 0.14, 1.0))
	pts_lbl.add_theme_font_size_override("font_size", 16)
	top_row.add_child(pts_lbl)

	var power_lbl: Label = Label.new()
	power_lbl.text = "Lực Chiến AI: %d" % int(opp["power"])
	power_lbl.add_theme_color_override("font_color", UiThemeHelper.COL_INK_MUTED)
	power_lbl.add_theme_font_size_override("font_size", 16)
	vbox.add_child(power_lbl)

	var names: Array[String] = []
	var raw_roster: Variant = opp.get("roster", [])
	if raw_roster is Array:
		for raw_e: Variant in raw_roster:
			if raw_e is Dictionary:
				var def: HeroDefinition = GameState.get_hero_definition(str(raw_e.get("hero_id", "")))
				if def != null:
					names.append("%s (%s Lv.%d)" % [def.name, GameEnums.element_to_vi(def.element), int(raw_e.get("level", 1))])

	var team_lbl: Label = Label.new()
	team_lbl.text = "Đội AI: " + ", ".join(names)
	team_lbl.add_theme_color_override("font_color", UiThemeHelper.COL_INK_DARK)
	team_lbl.add_theme_font_size_override("font_size", 14)
	team_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(team_lbl)

	var fight_btn: Button = Button.new()
	fight_btn.custom_minimum_size = Vector2(0, 48)
	fight_btn.add_theme_font_size_override("font_size", 18)
	var chk: Dictionary = ArenaSystem.can_challenge(opp)
	var defeated: bool = ArenaSystem.is_opponent_defeated(str(opp.get("id", "")))
	if defeated:
		fight_btn.text = "✓ ĐÃ ĐÁNH BẠI %s" % str(opp["name"]).to_upper()
		fight_btn.disabled = true
		UiThemeHelper.apply_bronze_button(fight_btn)
	elif ArenaSystem.get_remaining_attempts() <= 0:
		fight_btn.text = "HẾT LƯỢT HÔM NAY (0/%d)" % ArenaSystem.DAILY_FREE_ATTEMPTS
		fight_btn.disabled = true
		UiThemeHelper.apply_bronze_button(fight_btn)
	else:
		fight_btn.text = "THÁCH ĐẤU %s" % str(opp["name"]).to_upper()
		fight_btn.disabled = not bool(chk["ok"])
		UiThemeHelper.apply_teal_cta(fight_btn)
		var opp_copy: Dictionary = opp.duplicate(true)
		fight_btn.pressed.connect(func() -> void: arena_battle_requested.emit(opp_copy))
	vbox.add_child(fight_btn)

	return card
