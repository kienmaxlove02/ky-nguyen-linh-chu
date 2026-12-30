extends Control

@onready var popup_panel: PanelContainer = $Center/Panel
@onready var close_btn: Button = $Center/Panel/VBox/Header/CloseBtn
@onready var stage_label: Label = $Center/Panel/VBox/StageLabel
@onready var progress_bar: ProgressBar = $Center/Panel/VBox/ProgressBar
@onready var time_label: Label = $Center/Panel/VBox/TimeLabel
@onready var preview_label: Label = $Center/Panel/VBox/PreviewPanel/PreviewLabel
@onready var claim_btn: Button = $Center/Panel/VBox/ClaimBtn
@onready var result_label: Label = $Center/Panel/VBox/ResultScroll/ResultLabel
@onready var test_hint: Label = $Center/Panel/VBox/TestHint
@onready var test_row: HBoxContainer = $Center/Panel/VBox/TestRow
@onready var sim_1h_btn: Button = $Center/Panel/VBox/TestRow/Sim1hBtn
@onready var sim_6h_btn: Button = $Center/Panel/VBox/TestRow/Sim6hBtn
@onready var sim_12h_btn: Button = $Center/Panel/VBox/TestRow/Sim12hBtn

var _tick_accum: float = 0.0


func _ready() -> void:
	visible = false
	UiThemeHelper.apply_teal_cta(claim_btn)
	UiThemeHelper.apply_bronze_button(close_btn)
	UiThemeHelper.apply_bronze_button(sim_1h_btn)
	UiThemeHelper.apply_bronze_button(sim_6h_btn)
	UiThemeHelper.apply_bronze_button(sim_12h_btn)
	close_btn.pressed.connect(func() -> void: visible = false)
	claim_btn.pressed.connect(_on_claim_pressed)
	var is_dbg: bool = OS.is_debug_build()
	test_hint.visible = is_dbg
	test_row.visible = is_dbg
	if is_dbg:
		sim_1h_btn.pressed.connect(func() -> void: _simulate_hours(1))
		sim_6h_btn.pressed.connect(func() -> void: _simulate_hours(6))
		sim_12h_btn.pressed.connect(func() -> void: _simulate_hours(12))


func _process(delta: float) -> void:
	if not visible:
		return
	_tick_accum += delta
	if _tick_accum >= 1.0:
		_tick_accum = 0.0
		refresh()


func open_popup() -> void:
	result_label.text = ""
	refresh()
	UiThemeHelper.pop_in_popup(self, popup_panel)


func refresh() -> void:
	var p: Dictionary = IdleManager.preview_rewards()
	var elapsed: int = int(p["elapsed_sec"])
	var max_sec: int = int(p["max_sec"])
	var gold_val: int = int(p["gold"])
	var exp_val: int = int(p["exp_stone"])
	var rolls: int = int(p["equip_rolls"])

	stage_label.text = "Tính theo Ải cao nhất: Ải %d (+%d Vàng/phút | +%d Đá EXP/phút)" % [
		int(p["stage_id"]),
		int(p["gold_per_min"]),
		int(p["exp_per_min"]),
	]

	progress_bar.max_value = float(max_sec)
	progress_bar.value = float(elapsed)

	var full_tag: String = " [ĐÃ ĐẦY TRẦN 12 GIỜ!]" if elapsed >= max_sec else ""
	time_label.text = "Thời gian tích lũy: %s / %s%s" % [
		IdleManager.format_duration(elapsed),
		IdleManager.format_duration(max_sec),
		full_tag,
	]

	var rem_min: int = int(floor(float(int(p.get("equip_remainder_sec", 0))) / 60.0))
	preview_label.text = (
		"PHẦN THƯỞNG ĐANG CHỜ NHẬN\n"
		+ "Vàng: +%d   |   Đá EXP: +%d\n"
		+ "Lượt cuộn rơi Trang bị (mỗi 30 phút): %d lượt  (Dư tích lũy: %d/30 phút)"
	) % [gold_val, exp_val, rolls, rem_min]

	claim_btn.disabled = gold_val <= 0 and exp_val <= 0 and rolls <= 0


func _on_claim_pressed() -> void:
	var summary: Dictionary = IdleManager.claim_rewards()
	var lines: Array[String] = [
		"Đã nhận +%d Vàng và +%d Đá EXP!" % [int(summary["gold"]), int(summary["exp_stone"])]
	]
	var dropped: Variant = summary.get("dropped_items", [])
	if dropped is Array and not (dropped as Array).is_empty():
		var item_names: Array[String] = []
		for d: Variant in dropped:
			item_names.append(str(d))
		lines.append("Trang bị rơi (%d): %s" % [item_names.size(), ", ".join(item_names)])
	result_label.text = "\n".join(lines)
	refresh()


func _simulate_hours(hours: int) -> void:
	if not OS.is_debug_build():
		return
	IdleManager.add_debug_time_seconds(hours * 3600)
	result_label.text = "Đã giả lập trôi qua +%d giờ (chỉ khả dụng ở bản Debug)." % hours
	refresh()
