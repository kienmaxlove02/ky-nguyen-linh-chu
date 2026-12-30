extends Control

signal quest_navigate_requested(quest_id: String)

var _cd_accum: float = 0.0

@onready var header_panel: PanelContainer = $RootHBox/HeaderPanel
@onready var date_label: Label = $RootHBox/HeaderPanel/VBox/DateLabel
@onready var activity_bar: ProgressBar = $RootHBox/HeaderPanel/VBox/ActivityBar
@onready var activity_label: Label = $RootHBox/HeaderPanel/VBox/ActivityLabel
@onready var milestone_row: VBoxContainer = $RootHBox/HeaderPanel/VBox/MilestoneRow
@onready var claim_all_btn: Button = $RootHBox/HeaderPanel/VBox/ClaimAllBtn
@onready var feedback_label: Label = $RootHBox/HeaderPanel/VBox/FeedbackLabel
@onready var quest_panel: PanelContainer = $RootHBox/QuestPanel
@onready var quest_list: VBoxContainer = $RootHBox/QuestPanel/Scroll/QuestList


func _ready() -> void:
	UiThemeHelper.apply_dark_hud_panel(header_panel, 12)
	UiThemeHelper.apply_dark_hud_panel(quest_panel, 12)
	claim_all_btn.custom_minimum_size.y = 72.0
	claim_all_btn.add_theme_font_size_override("font_size", 20)
	UiThemeHelper.apply_teal_cta(claim_all_btn)

	date_label.add_theme_font_size_override("font_size", 18)
	date_label.add_theme_color_override("font_color", UiThemeHelper.COL_GOLD_BORDER)
	activity_label.add_theme_font_size_override("font_size", 20)
	activity_label.add_theme_color_override("font_color", UiThemeHelper.COL_PARCHMENT_BG)

	var bar_bg: StyleBoxFlat = StyleBoxFlat.new()
	bar_bg.bg_color = Color(0.05, 0.08, 0.13, 1.0)
	bar_bg.set_corner_radius_all(6)
	var bar_fill: StyleBoxFlat = StyleBoxFlat.new()
	bar_fill.bg_color = UiThemeHelper.COL_GOLD_BORDER
	bar_fill.set_corner_radius_all(6)
	activity_bar.add_theme_stylebox_override("background", bar_bg)
	activity_bar.add_theme_stylebox_override("fill", bar_fill)

	claim_all_btn.pressed.connect(_on_claim_all)
	GameState.quests_changed.connect(refresh_ui)
	GameState.state_loaded.connect(refresh_ui)

	feedback_label.text = ""
	QuestSystem.ensure_daily_reset()
	refresh_ui()


func _process(delta: float) -> void:
	_cd_accum += delta
	if _cd_accum >= 1.0:
		_cd_accum = 0.0
		_update_reset_countdown()


func _update_reset_countdown() -> void:
	var now_dt: Dictionary = Time.get_datetime_dict_from_system()
	var sec_today: int = int(now_dt.get("hour", 0)) * 3600 + int(now_dt.get("minute", 0)) * 60 + int(now_dt.get("second", 0))
	var rem: int = maxi(0, 86400 - sec_today)
	var hh: int = rem / 3600
	var mm: int = (rem % 3600) / 60
	var ss: int = rem % 60
	date_label.text = "NHIỆM VỤ NGÀY (%s)\nLàm mới sau: %02d:%02d:%02d" % [GameState.daily_quest_date, hh, mm, ss]


func refresh_ui() -> void:
	QuestSystem.ensure_daily_reset()
	var pts: int = QuestSystem.get_activity_points()
	_update_reset_countdown()
	activity_bar.max_value = 100.0
	activity_bar.value = float(mini(100, pts))
	activity_label.text = "Điểm Năng Động: %d / 100" % pts

	_rebuild_milestones(pts)
	_rebuild_quests()
	claim_all_btn.disabled = not QuestSystem.has_claimable_anything()


func _rebuild_milestones(pts: int) -> void:
	for c: Node in milestone_row.get_children():
		c.queue_free()

	for m: Dictionary in GameState.daily_milestones:
		var req: int = int(m.get("points", 40))
		var claimed: bool = QuestSystem.is_milestone_claimed(req)
		var ready: bool = pts >= req and not claimed

		var btn: Button = Button.new()
		btn.custom_minimum_size = Vector2(0, 68)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.add_theme_font_size_override("font_size", 18)

		var status_str: String = "Đã mở" if claimed else ("MỞ NGAY!" if ready else "%d / %d điểm" % [mini(pts, req), req])
		btn.text = "%s\n%s" % [str(m.get("title", "Rương")), status_str]
		btn.disabled = not ready
		if ready:
			UiThemeHelper.apply_teal_cta(btn)
		else:
			UiThemeHelper.apply_bronze_button(btn)
		UiThemeHelper.set_red_dot(btn, ready, 14.0, -4.0, 4.0)

		var req_copy: int = req
		btn.pressed.connect(func() -> void: _on_claim_milestone(req_copy))
		milestone_row.add_child(btn)


func _rebuild_quests() -> void:
	for c: Node in quest_list.get_children():
		c.queue_free()

	var pbg: StyleBoxFlat = StyleBoxFlat.new()
	pbg.bg_color = Color(0.04, 0.06, 0.11, 1.0)
	pbg.set_corner_radius_all(4)
	var pfill: StyleBoxFlat = StyleBoxFlat.new()
	pfill.bg_color = UiThemeHelper.COL_TEAL_TOP
	pfill.set_corner_radius_all(4)

	for q: Dictionary in GameState.daily_quests:
		var qid: String = str(q.get("id", ""))
		var target: int = maxi(1, int(q.get("target", 1)))
		var prog: int = QuestSystem.get_progress(qid)
		var claimed: bool = QuestSystem.is_quest_claimed(qid)
		var done: bool = prog >= target

		var card: PanelContainer = PanelContainer.new()
		card.add_theme_stylebox_override(
			"panel",
			UiThemeHelper.make_panel_style(Color(0.06, 0.086, 0.145, 0.94), UiThemeHelper.COL_GOLD_BORDER if done and not claimed else Color(0.45, 0.48, 0.56, 0.65), 10, 2 if done and not claimed else 1, 10)
		)
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		card.add_child(row)

		var info: VBoxContainer = VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_theme_constant_override("separation", 5)
		row.add_child(info)

		var title_row: HBoxContainer = HBoxContainer.new()
		info.add_child(title_row)

		var title_lbl: Label = Label.new()
		title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		title_lbl.text = str(q.get("title", ""))
		title_lbl.add_theme_color_override("font_color", UiThemeHelper.COL_PARCHMENT_BG)
		title_lbl.add_theme_font_size_override("font_size", 20)
		title_row.add_child(title_lbl)

		var prog_lbl: Label = Label.new()
		prog_lbl.text = "%d / %d" % [mini(prog, target), target]
		prog_lbl.add_theme_color_override("font_color", Color(0.48, 0.96, 0.68, 1.0) if done else UiThemeHelper.COL_GOLD_BORDER)
		prog_lbl.add_theme_font_size_override("font_size", 18)
		title_row.add_child(prog_lbl)

		# Thanh tiến độ trực quan
		var pbar: ProgressBar = ProgressBar.new()
		pbar.custom_minimum_size = Vector2(0.0, 10.0)
		pbar.max_value = float(target)
		pbar.value = float(mini(prog, target))
		pbar.show_percentage = false
		pbar.add_theme_stylebox_override("background", pbg)
		pbar.add_theme_stylebox_override("fill", pfill)
		info.add_child(pbar)

		# Hàng ô thưởng nhỏ có icon thay cho dòng chữ dài
		var rw_row: HBoxContainer = HBoxContainer.new()
		rw_row.add_theme_constant_override("separation", 12)
		info.add_child(rw_row)
		_add_mini_reward(rw_row, "currency_gold", int(q.get("gold", 0)), UiThemeHelper.COL_GOLD_BORDER)
		_add_mini_reward(rw_row, "currency_exp", int(q.get("exp_stone", 0)), Color(0.54, 0.94, 0.72, 1.0))
		_add_mini_reward(rw_row, "currency_gem", int(q.get("gems", 0)), Color(0.78, 0.66, 1.0, 1.0))
		var pt_l: Label = Label.new()
		pt_l.text = "+%d Năng động" % int(q.get("points", 20))
		pt_l.add_theme_font_size_override("font_size", 16)
		pt_l.add_theme_color_override("font_color", Color(0.84, 0.86, 0.92, 1.0))
		rw_row.add_child(pt_l)

		var btn: Button = Button.new()
		btn.custom_minimum_size = Vector2(138, 64)
		btn.add_theme_font_size_override("font_size", 19)
		if claimed:
			btn.text = "Đã nhận"
			btn.disabled = true
			UiThemeHelper.apply_bronze_button(btn)
		elif done:
			btn.text = "Nhận Quà"
			UiThemeHelper.apply_teal_cta(btn)
			UiThemeHelper.set_red_dot(btn, true, 12.0, -4.0, 4.0)
			var id_copy: String = qid
			btn.pressed.connect(func() -> void: _on_claim_quest(id_copy))
		else:
			btn.text = "Đi tới"
			btn.disabled = false
			UiThemeHelper.apply_bronze_button(btn)
			var nav_id: String = qid
			btn.pressed.connect(func() -> void: quest_navigate_requested.emit(nav_id))
		row.add_child(btn)

		quest_list.add_child(card)


func _add_mini_reward(parent: HBoxContainer, icon_key: String, amount: int, col: Color) -> void:
	if amount <= 0:
		return
	var box: HBoxContainer = HBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	var ic: TextureRect = TextureRect.new()
	ic.custom_minimum_size = Vector2(22.0, 22.0)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.texture = GameState.get_ui_icon(icon_key)
	box.add_child(ic)
	var lbl: Label = Label.new()
	lbl.text = "+%s" % UiFormat.compact_short(amount)
	lbl.add_theme_font_size_override("font_size", 16)
	lbl.add_theme_color_override("font_color", col)
	box.add_child(lbl)
	parent.add_child(box)


func _on_claim_quest(quest_id: String) -> void:
	var res: Dictionary = QuestSystem.claim_quest(quest_id)
	_show_feedback(str(res["message"]), bool(res["ok"]))


func _on_claim_milestone(points_req: int) -> void:
	var res: Dictionary = QuestSystem.claim_milestone(points_req)
	_show_feedback(str(res["message"]), bool(res["ok"]))


func _on_claim_all() -> void:
	var res: Dictionary = QuestSystem.claim_all_available()
	_show_feedback(str(res["message"]), bool(res["ok"]))


func _show_feedback(msg: String, ok: bool) -> void:
	feedback_label.text = msg
	var col: Color = Color(0.50, 0.96, 0.66, 1.0) if ok else UiThemeHelper.COL_DANGER.lightened(0.25)
	feedback_label.add_theme_color_override("font_color", col)
