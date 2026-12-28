extends Control

@onready var popup_panel: PanelContainer = $Center/Panel
@onready var close_btn: Button = $Center/Panel/VBox/Header/CloseBtn
@onready var code_input: LineEdit = $Center/Panel/VBox/InputRow/CodeInput
@onready var redeem_btn: Button = $Center/Panel/VBox/InputRow/RedeemBtn
@onready var feedback_label: Label = $Center/Panel/VBox/FeedbackLabel
@onready var hint_label: Label = $Center/Panel/VBox/HintPanel/HintLabel
@onready var history_label: Label = $Center/Panel/VBox/HistoryLabel


func _ready() -> void:
	visible = false
	UiThemeHelper.apply_bronze_button(close_btn)
	UiThemeHelper.apply_teal_cta(redeem_btn)
	close_btn.pressed.connect(func() -> void: visible = false)
	redeem_btn.pressed.connect(_on_redeem_pressed)
	code_input.text_submitted.connect(func(_t: String) -> void: _on_redeem_pressed())


func open_popup() -> void:
	code_input.text = ""
	feedback_label.text = "Nhập mã phần thưởng và bấm 'Đổi Mã' (không phân biệt hoa/thường)."
	feedback_label.add_theme_color_override("font_color", Color(0.8, 0.86, 0.95, 1.0))
	_refresh_lists()
	UiThemeHelper.pop_in_popup(self, popup_panel)
	code_input.grab_focus()


func _refresh_lists() -> void:
	var available: Array[String] = []
	for key: Variant in GameState.gift_codes.keys():
		var code_str: String = str(key)
		var mark: String = " [Đã dùng]" if GameState.redeemed_codes.has(code_str) else ""
		available.append("%s%s" % [code_str, mark])
	available.sort()
	hint_label.text = "Danh sách mã quà tặng offline (từ data/gift_codes.json):\n" + "  •  ".join(available)

	var visible_codes: Array[String] = []
	for rc: String in GameState.redeemed_codes:
		if not rc.begins_with("SHOP_ONCE_"):
			visible_codes.append(rc)

	if visible_codes.is_empty():
		history_label.text = "Mã đã nhận: Chưa có."
	else:
		history_label.text = "Mã đã nhận (%d): %s" % [visible_codes.size(), ", ".join(visible_codes)]


func _on_redeem_pressed() -> void:
	var res: Dictionary = GiftCodeSystem.redeem_code(code_input.text)
	feedback_label.text = str(res["message"])
	if bool(res["ok"]):
		feedback_label.add_theme_color_override("font_color", Color(0.45, 0.96, 0.62, 1.0))
		code_input.text = ""
	else:
		feedback_label.add_theme_color_override("font_color", Color(0.98, 0.45, 0.45, 1.0))
	_refresh_lists()
