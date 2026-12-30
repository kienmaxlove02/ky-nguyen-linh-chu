extends Control

signal quest_navigate_requested(quest_id: String)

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
	UiThemeHelper.apply_parchment_panel(quest_panel, 10)
	UiThemeHelper.apply_teal_cta(claim_all_btn)

	var bar_bg: StyleBoxFlat = StyleBoxFlat.new()
	bar_bg.bg_color = Color(0.09, 0.07, 0.05, 1.0)
	bar_bg.set_corner_radius_all(6)
	var bar_fill: StyleBoxFlat = StyleBoxFlat.new()
	bar_fill.bg_color = Color(0.96, 0.76, 0.22, 1.0)
	bar_fill.set_corner_radius_all(6)
	activity_bar.add_theme_stylebox_override("background", bar_bg)
	activity_bar.add_theme_stylebox_override("fill", bar_fill)

	claim_all_btn.pressed.connect(_on_claim_all)
	GameState.quests_changed.connect(refresh_ui)
	GameState.state_loaded.connect(refresh_ui)

	feedback_label.text = ""
	QuestSystem.ensure_daily_reset()
	refresh_ui()


func refresh_ui() -> void:
	QuestSystem.ensure_daily_reset()
	var pts: int = QuestSystem.get_activity_points()
	date_label.text = "NHIỆM VỤ NGÀY (%s) — Tự làm mới mỗi ngày" % GameState.daily_quest_date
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
		btn.custom_minimum_size = Vector2(0, 62)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.add_theme_font_size_override("font_size", 14)

		var status_str: String = "Đã mở" if claimed else ("MỞ NGAY!" if ready else "%d/%dđ" % [mini(pts, req), req])
		btn.text = "%s\n%s" % [str(m.get("title", "Rương")), status_str]
		btn.disabled = not ready
		if ready:
			UiThemeHelper.apply_teal_cta(btn)
		else:
			UiThemeHelper.apply_bronze_button(btn)

		var req_copy: int = req
		btn.pressed.connect(func() -> void: _on_claim_milestone(req_copy))
		milestone_row.add_child(btn)


func _rebuild_quests() -> void:
	for c: Node in quest_list.get_children():
		c.queue_free()

	for q: Dictionary in GameState.daily_quests:
		var qid: String = str(q.get("id", ""))
		var target: int = maxi(1, int(q.get("target", 1)))
		var prog: int = QuestSystem.get_progress(qid)
		var claimed: bool = QuestSystem.is_quest_claimed(qid)
		var done: bool = prog >= target

		var card: PanelContainer = PanelContainer.new()
		UiThemeHelper.apply_parchment_card(card, 10)
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		card.add_child(row)

		var info: VBoxContainer = VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_theme_constant_override("separation", 3)
		row.add_child(info)

		var title_lbl: Label = Label.new()
		title_lbl.text = "%s (%d/%d)" % [str(q.get("title", "")), mini(prog, target), target]
		title_lbl.add_theme_color_override("font_color", UiThemeHelper.COL_INK_DARK)
		title_lbl.add_theme_font_size_override("font_size", 18)
		info.add_child(title_lbl)

		var desc_lbl: Label = Label.new()
		desc_lbl.text = "%s\nThưởng: +%d Vàng | +%d EXP | +%d Ngọc | +%dđ" % [
			str(q.get("description", "")),
			int(q.get("gold", 0)),
			int(q.get("exp_stone", 0)),
			int(q.get("gems", 0)),
			int(q.get("points", 20)),
		]
		desc_lbl.add_theme_color_override("font_color", UiThemeHelper.COL_INK_MUTED)
		desc_lbl.add_theme_font_size_override("font_size", 14)
		desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info.add_child(desc_lbl)

		var btn: Button = Button.new()
		btn.custom_minimum_size = Vector2(118, 52)
		btn.add_theme_font_size_override("font_size", 16)
		if claimed:
			btn.text = "Đã nhận"
			btn.disabled = true
			UiThemeHelper.apply_bronze_button(btn)
		elif done:
			btn.text = "Nhận !"
			UiThemeHelper.apply_teal_cta(btn)
			var id_copy: String = qid
			btn.pressed.connect(func() -> void: _on_claim_quest(id_copy))
		else:
			btn.text = "Đi tới →"
			btn.disabled = false
			UiThemeHelper.apply_bronze_button(btn)
			var nav_id: String = qid
			btn.pressed.connect(func() -> void: quest_navigate_requested.emit(nav_id))
		row.add_child(btn)

		quest_list.add_child(card)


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
	var col: Color = Color(0.50, 0.96, 0.66, 1.0) if ok else Color(0.98, 0.56, 0.48, 1.0)
	feedback_label.add_theme_color_override("font_color", col)
