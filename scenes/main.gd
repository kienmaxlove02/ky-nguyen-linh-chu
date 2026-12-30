extends Control

const HOME_SCREEN_SCENE: PackedScene = preload("res://scenes/screens/home_screen.tscn")
const HERO_LIST_SCREEN_SCENE: PackedScene = preload("res://scenes/screens/hero_list_screen.tscn")
const FORMATION_SCREEN_SCENE: PackedScene = preload("res://scenes/screens/formation_screen.tscn")
const SUMMON_SCREEN_SCENE: PackedScene = preload("res://scenes/screens/summon_screen.tscn")
const INVENTORY_SCREEN_SCENE: PackedScene = preload("res://scenes/screens/inventory_screen.tscn")
const QUEST_SCREEN_SCENE: PackedScene = preload("res://scenes/screens/quest_screen.tscn")
const TOWER_SCREEN_SCENE: PackedScene = preload("res://scenes/modes/tower_screen.tscn")
const ARENA_SCREEN_SCENE: PackedScene = preload("res://scenes/modes/arena_screen.tscn")
const WORLD_BOSS_SCREEN_SCENE: PackedScene = preload("res://scenes/modes/world_boss_screen.tscn")
const WEEKLY_TRIAL_SCREEN_SCENE: PackedScene = preload("res://scenes/modes/weekly_trial_screen.tscn")
const BATTLE_SCREEN_SCENE: PackedScene = preload("res://scenes/screens/battle_screen.tscn")
const GIFT_CODE_POPUP_SCENE: PackedScene = preload("res://scenes/components/gift_code_popup.tscn")

const TAB_ORDER: Array[String] = ["home", "heroes", "formation", "summon", "inventory", "quest"]

var _current_tab: String = ""
var _current_screen: Node = null
var _mode_screen: Control = null
var _prebattle_screen: Control = null
var _battle_screen: Control = null
var _tab_tween: Tween = null
var _fx_overlay: Control = null
var _reset_confirm_overlay: Control = null
var _reset_confirm_panel: PanelContainer = null
var _reset_step_label: Label = null
var _reset_confirm_btn: Button = null
var _reset_step: int = 1
var _exit_confirm_overlay: Control = null
var _exit_confirm_panel: PanelContainer = null
var _shortage_overlay: Control = null
var _shortage_panel: PanelContainer = null
var _shortage_msg_label: Label = null
var _shortage_btn_box: VBoxContainer = null
var _return_battle_btn: Button = null
var _return_battle_ctx: Dictionary = {}
var _last_known_power: int = -1
var _power_toast_tween: Tween = null
var _reduce_motion_btn: Button = null
var _global_gift_popup: Control = null

var _pending_mode: String = "" # "campaign", "tower", "arena"
var _pending_stage_or_floor: int = 1
var _pending_arena_opponent: Dictionary = {}

# Giá trị đang hiển thị để chạy số mượt & hiệu ứng thưởng bay về thanh trên cùng
var _currencies_initialized: bool = false
var _disp_gold: int = 0
var _disp_exp: int = 0
var _disp_gems: int = 0
var _disp_tickets: int = 0
var _currency_tweens: Dictionary = {} # key -> Tween
var _icon_pulse_tweens: Dictionary = {} # icon -> Tween
var _pending_fly_rewards: Array[Dictionary] = []
var _safe_insets: Vector4 = Vector4.ZERO # left, top, right, bottom

@onready var main_layout: VBoxContainer = $Layout
@onready var top_bar: PanelContainer = $Layout/TopBar
@onready var bottom_nav: PanelContainer = $Layout/BottomNav

@onready var summoner_avatar: TextureRect = $Layout/TopBar/Row/ProfileBox/SummonerAvatar
@onready var player_badge: Label = $Layout/TopBar/Row/ProfileBox/PlayerBadge
@onready var power_label: Label = $Layout/TopBar/Row/ProfileBox/PowerLabel
@onready var gold_icon: TextureRect = $Layout/TopBar/Row/CurrencyRow/GoldIcon
@onready var gold_label: Label = $Layout/TopBar/Row/CurrencyRow/GoldLabel
@onready var exp_icon: TextureRect = $Layout/TopBar/Row/CurrencyRow/ExpIcon
@onready var exp_label: Label = $Layout/TopBar/Row/CurrencyRow/ExpLabel
@onready var gem_icon: TextureRect = $Layout/TopBar/Row/CurrencyRow/GemIcon
@onready var gem_label: Label = $Layout/TopBar/Row/CurrencyRow/GemLabel
@onready var ticket_icon: TextureRect = $Layout/TopBar/Row/CurrencyRow/TicketIcon
@onready var ticket_label: Label = $Layout/TopBar/Row/CurrencyRow/TicketLabel
@onready var shop_btn: Button = $Layout/TopBar/Row/ShopBtn
@onready var audio_btn: Button = $Layout/TopBar/Row/AudioBtn
@onready var shop_popup: Control = $ShopPopup

@onready var audio_popup: Control = $AudioPopup
@onready var audio_panel: PanelContainer = $AudioPopup/Center/Panel
@onready var audio_title: Label = $AudioPopup/Center/Panel/VBox/Title
@onready var bgm_lbl: Label = $AudioPopup/Center/Panel/VBox/BgmRow/BgmLbl
@onready var bgm_slider: HSlider = $AudioPopup/Center/Panel/VBox/BgmRow/BgmSlider
@onready var sfx_lbl: Label = $AudioPopup/Center/Panel/VBox/SfxRow/SfxLbl
@onready var sfx_slider: HSlider = $AudioPopup/Center/Panel/VBox/SfxRow/SfxSlider
@onready var mute_toggle_btn: Button = $AudioPopup/Center/Panel/VBox/BtnRow/MuteToggleBtn
@onready var close_audio_btn: Button = $AudioPopup/Center/Panel/VBox/BtnRow/CloseAudioBtn

@onready var screen_host: Control = $Layout/ScreenHost

@onready var btn_home: Button = $Layout/BottomNav/NavRow/BtnHome
@onready var btn_heroes: Button = $Layout/BottomNav/NavRow/BtnHeroes
@onready var btn_formation: Button = $Layout/BottomNav/NavRow/BtnFormation
@onready var btn_summon: Button = $Layout/BottomNav/NavRow/BtnSummon
@onready var btn_inventory: Button = $Layout/BottomNav/NavRow/BtnInventory
@onready var btn_quest: Button = $Layout/BottomNav/NavRow/BtnQuest


func _ready() -> void:
	UiThemeHelper.apply_dark_hud_panel(top_bar, 8)
	UiThemeHelper.apply_dark_hud_panel(bottom_nav, 6)
	summoner_avatar.texture = GameState.get_hero_portrait_texture("summoner_main")
	gold_icon.texture = GameState.get_ui_icon("currency_gold")
	exp_icon.texture = GameState.get_ui_icon("currency_exp")
	gem_icon.texture = GameState.get_ui_icon("currency_gem")
	ticket_icon.texture = GameState.get_ui_icon("currency_ticket")

	# Nâng cỡ chữ tối thiểu 20px cho thanh tài nguyên & hồ sơ
	player_badge.add_theme_font_size_override("font_size", 20)
	power_label.add_theme_font_size_override("font_size", 20)
	for c_lbl: Label in [gold_label, exp_label, gem_label, ticket_label]:
		c_lbl.add_theme_font_size_override("font_size", 20)
		c_lbl.add_theme_color_override("font_color", UiThemeHelper.COL_PARCHMENT_BG)

	# Gắn icon SVG thống nhất cho 6 nút điều hướng dưới cùng (không dùng emoji)
	var nav_icons: Dictionary = {
		btn_home: "ic_home",
		btn_heroes: "ic_heroes",
		btn_formation: "ic_formation",
		btn_summon: "ic_summon",
		btn_inventory: "ic_inventory",
		btn_quest: "ic_quest",
	}
	for b_v: Variant in nav_icons.keys():
		var nb: Button = b_v as Button
		nb.icon = AssetContract.get_svg_icon(str(nav_icons[b_v]))
		nb.expand_icon = true
		nb.clip_text = true
		nb.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS

	# Nút '+' cạnh Ngọc Linh mở nhanh Cửa Hàng
	var curr_row: HBoxContainer = $Layout/TopBar/Row/CurrencyRow as HBoxContainer
	if curr_row != null and curr_row.get_node_or_null("AddGemBtn") == null:
		var plus_b: Button = Button.new()
		plus_b.name = "AddGemBtn"
		plus_b.custom_minimum_size = Vector2(30.0, 30.0)
		plus_b.icon = AssetContract.get_svg_icon("ic_plus")
		plus_b.expand_icon = true
		plus_b.flat = true
		plus_b.tooltip_text = "Mở Cửa Hàng Ngọc Linh"
		UiThemeHelper.apply_press_bounce(plus_b)
		plus_b.pressed.connect(func() -> void: shop_popup.call("open_popup"))
		curr_row.add_child(plus_b)
		curr_row.move_child(plus_b, gem_label.get_index() + 1)

	# Lớp hiệu ứng bay thưởng nổi trên toàn giao diện
	_fx_overlay = Control.new()
	_fx_overlay.name = "RewardFlyOverlay"
	_fx_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fx_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fx_overlay.z_index = 120
	add_child(_fx_overlay)

	btn_home.pressed.connect(func() -> void: switch_tab("home"))
	btn_heroes.pressed.connect(func() -> void: switch_tab("heroes"))
	btn_formation.pressed.connect(func() -> void: switch_tab("formation"))
	btn_summon.pressed.connect(func() -> void: switch_tab("summon"))
	btn_inventory.pressed.connect(func() -> void: switch_tab("inventory"))
	btn_quest.pressed.connect(func() -> void: switch_tab("quest"))

	GameState.state_loaded.connect(_on_state_loaded)
	GameState.resources_changed.connect(_on_resources_changed)
	GameState.heroes_changed.connect(_refresh_top_bar_meta)
	GameState.formation_changed.connect(_refresh_top_bar_meta)
	GameState.inventory_changed.connect(_refresh_top_bar_meta)
	GameState.quests_changed.connect(_refresh_top_bar_meta)
	GameState.resource_shortage_requested.connect(_open_shortage_guide)

	_apply_safe_area()
	get_viewport().size_changed.connect(_apply_safe_area)
	get_tree().set_auto_accept_quit(false)

	_setup_audio_controls()
	_build_reset_confirm_dialog()
	_build_exit_confirm_dialog()
	_build_shortage_guide_dialog()
	_build_return_battle_pill()
	AudioManager.play_bgm("bgm_lobby", 0.35)

	_on_state_loaded()
	switch_tab("home")


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_handle_back_request()
	elif what == NOTIFICATION_WM_CLOSE_REQUEST:
		SaveManager.save_game()
		get_tree().quit()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_handle_back_request()


func open_settings_popup() -> void:
	_sync_audio_ui()
	UiThemeHelper.pop_in_popup(audio_popup, audio_panel)


func _setup_audio_controls() -> void:
	audio_popup.visible = false
	audio_popup.z_index = 110
	shop_btn.icon = AssetContract.get_svg_icon("ic_shop")
	shop_btn.expand_icon = true
	UiThemeHelper.apply_teal_cta(shop_btn)
	shop_btn.pressed.connect(func() -> void: shop_popup.call("open_popup"))
	audio_btn.icon = AssetContract.get_svg_icon("ic_settings")
	audio_btn.expand_icon = true
	audio_btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	audio_btn.tooltip_text = "Cài Đặt"
	UiThemeHelper.apply_bronze_button(audio_btn)
	UiThemeHelper.apply_parchment_panel(audio_panel, 16)
	UiThemeHelper.apply_bronze_button(mute_toggle_btn)
	UiThemeHelper.apply_teal_cta(close_audio_btn)
	UiThemeHelper.apply_heading_font(audio_title, 32)
	audio_title.add_theme_color_override("font_color", UiThemeHelper.COL_INK_DARK)
	bgm_lbl.add_theme_color_override("font_color", UiThemeHelper.COL_INK_DARK)
	bgm_lbl.add_theme_font_size_override("font_size", 20)
	sfx_lbl.add_theme_color_override("font_color", UiThemeHelper.COL_INK_DARK)
	sfx_lbl.add_theme_font_size_override("font_size", 20)

	# Thêm tùy chọn Giảm rung & chớp + khu vực Quản Lý Dữ Liệu (Reset 2 bước) ngay trong Cài đặt
	var settings_vbox: VBoxContainer = audio_panel.get_node("VBox") as VBoxContainer
	if settings_vbox != null and settings_vbox.get_node_or_null("DangerSection") == null:
		_reduce_motion_btn = Button.new()
		_reduce_motion_btn.name = "ReduceMotionBtn"
		_reduce_motion_btn.custom_minimum_size = Vector2(0, 54)
		_reduce_motion_btn.add_theme_font_size_override("font_size", 20)
		UiThemeHelper.apply_bronze_button(_reduce_motion_btn)
		_reduce_motion_btn.pressed.connect(func() -> void: AudioManager.toggle_reduce_motion())
		settings_vbox.add_child(_reduce_motion_btn)
		settings_vbox.move_child(_reduce_motion_btn, settings_vbox.get_child_count() - 2)

		var gift_btn: Button = Button.new()
		gift_btn.name = "SettingsGiftCodeBtn"
		gift_btn.custom_minimum_size = Vector2(0, 54)
		gift_btn.text = "Nhập Mã Quà Tặng"
		gift_btn.icon = AssetContract.get_svg_icon("ic_gift")
		gift_btn.expand_icon = true
		gift_btn.add_theme_font_size_override("font_size", 20)
		UiThemeHelper.apply_bronze_button(gift_btn)
		gift_btn.pressed.connect(_open_global_gift_code)
		settings_vbox.add_child(gift_btn)
		settings_vbox.move_child(gift_btn, settings_vbox.get_child_count() - 2)

		var sep: HSeparator = HSeparator.new()
		settings_vbox.add_child(sep)
		var danger_box: VBoxContainer = VBoxContainer.new()
		danger_box.name = "DangerSection"
		danger_box.add_theme_constant_override("separation", 8)
		var save_info: Label = Label.new()
		save_info.text = "Dữ liệu game được tự động lưu và sao lưu (.bak) an toàn."
		save_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		save_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		save_info.add_theme_font_size_override("font_size", 18)
		save_info.add_theme_color_override("font_color", UiThemeHelper.COL_INK_MUTED)
		danger_box.add_child(save_info)

		var reset_btn: Button = Button.new()
		reset_btn.name = "OpenResetConfirmBtn"
		reset_btn.custom_minimum_size = Vector2(0, 54)
		reset_btn.text = "Đặt Lại Dữ Liệu Mới (Xóa Save)..."
		reset_btn.add_theme_font_size_override("font_size", 20)
		UiThemeHelper.apply_danger_button(reset_btn)
		reset_btn.pressed.connect(_open_reset_confirm_step1)
		danger_box.add_child(reset_btn)
		settings_vbox.add_child(danger_box)

	audio_btn.pressed.connect(open_settings_popup)
	close_audio_btn.pressed.connect(func() -> void: audio_popup.visible = false)
	mute_toggle_btn.pressed.connect(func() -> void: AudioManager.toggle_mute())
	bgm_slider.value_changed.connect(func(v: float) -> void:
		AudioManager.set_bgm_volume(v / 100.0)
	)
	sfx_slider.value_changed.connect(func(v: float) -> void:
		AudioManager.set_sfx_volume(v / 100.0)
	)
	AudioManager.settings_changed.connect(_sync_audio_ui)
	_sync_audio_ui()


func _build_reset_confirm_dialog() -> void:
	_reset_confirm_overlay = Control.new()
	_reset_confirm_overlay.name = "ResetConfirmOverlay"
	_reset_confirm_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_reset_confirm_overlay.visible = false
	_reset_confirm_overlay.z_index = 125
	add_child(_reset_confirm_overlay)

	var dim: ColorRect = ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.02, 0.04, 0.80)
	_reset_confirm_overlay.add_child(dim)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_reset_confirm_overlay.add_child(center)

	_reset_confirm_panel = PanelContainer.new()
	_reset_confirm_panel.custom_minimum_size = Vector2(520.0, 0.0)
	UiThemeHelper.apply_parchment_panel(_reset_confirm_panel, 16)
	center.add_child(_reset_confirm_panel)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	_reset_confirm_panel.add_child(vb)

	var title_l: Label = Label.new()
	title_l.text = "XÁC NHẬN ĐẶT LẠI DỮ LIỆU"
	title_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiThemeHelper.apply_heading_font(title_l, 28)
	title_l.add_theme_color_override("font_color", UiThemeHelper.COL_DANGER)
	vb.add_child(title_l)

	_reset_step_label = Label.new()
	_reset_step_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_reset_step_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_reset_step_label.add_theme_font_size_override("font_size", 16)
	_reset_step_label.add_theme_color_override("font_color", UiThemeHelper.COL_INK_DARK)
	vb.add_child(_reset_step_label)

	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	vb.add_child(row)

	var cancel_btn: Button = Button.new()
	cancel_btn.custom_minimum_size = Vector2(0, 48)
	cancel_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cancel_btn.text = "Hủy Bỏ"
	UiThemeHelper.apply_bronze_button(cancel_btn)
	cancel_btn.pressed.connect(func() -> void: _reset_confirm_overlay.visible = false)
	row.add_child(cancel_btn)

	_reset_confirm_btn = Button.new()
	_reset_confirm_btn.custom_minimum_size = Vector2(0, 48)
	_reset_confirm_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiThemeHelper.apply_teal_cta(_reset_confirm_btn)
	_reset_confirm_btn.pressed.connect(_on_reset_confirm_step_pressed)
	row.add_child(_reset_confirm_btn)


func _open_global_gift_code() -> void:
	audio_popup.visible = false
	if _global_gift_popup == null:
		_global_gift_popup = GIFT_CODE_POPUP_SCENE.instantiate() as Control
		_global_gift_popup.z_index = 122
		add_child(_global_gift_popup)
	_global_gift_popup.call("open_popup")


func _open_reset_confirm_step1() -> void:
	_reset_step = 1
	_reset_step_label.text = "BƯỚC 1/2: Bạn có chắc muốn xóa toàn bộ tiến độ hiện tại (tướng, cấp độ, trang bị, ải đã vượt) để chơi lại từ đầu?"
	_reset_confirm_btn.text = "Tiếp Tục (1/2)"
	UiThemeHelper.pop_in_popup(_reset_confirm_overlay, _reset_confirm_panel)


func _on_reset_confirm_step_pressed() -> void:
	if _reset_step == 1:
		_reset_step = 2
		_reset_step_label.text = "BƯỚC 2/2: CẢNH BÁO CUỐI CÙNG!\nToàn bộ file lưu và bản sao lưu (.bak) sẽ bị xóa vĩnh viễn và không thể khôi phục."
		_reset_confirm_btn.text = "XÓA VĨNH VIỄN"
		return
	_reset_confirm_overlay.visible = false
	audio_popup.visible = false
	SaveManager.reset_save()


func _build_exit_confirm_dialog() -> void:
	_exit_confirm_overlay = Control.new()
	_exit_confirm_overlay.name = "ExitConfirmOverlay"
	_exit_confirm_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_exit_confirm_overlay.visible = false
	_exit_confirm_overlay.z_index = 130
	add_child(_exit_confirm_overlay)

	var dim: ColorRect = ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.02, 0.04, 0.78)
	_exit_confirm_overlay.add_child(dim)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_exit_confirm_overlay.add_child(center)

	_exit_confirm_panel = PanelContainer.new()
	_exit_confirm_panel.custom_minimum_size = Vector2(460.0, 0.0)
	UiThemeHelper.apply_parchment_panel(_exit_confirm_panel, 16)
	center.add_child(_exit_confirm_panel)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	_exit_confirm_panel.add_child(vb)

	var title_l: Label = Label.new()
	title_l.text = "THOÁT KỶ NGUYÊN LINH CHỦ?"
	title_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_l.add_theme_font_size_override("font_size", 22)
	title_l.add_theme_color_override("font_color", UiThemeHelper.COL_INK_DARK)
	vb.add_child(title_l)

	var desc_l: Label = Label.new()
	desc_l.text = "Tiến độ đã được tự động lưu. Bạn có muốn thoát game không?"
	desc_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc_l.add_theme_font_size_override("font_size", 16)
	desc_l.add_theme_color_override("font_color", UiThemeHelper.COL_INK_MUTED)
	vb.add_child(desc_l)

	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	vb.add_child(row)

	var stay_btn: Button = Button.new()
	stay_btn.custom_minimum_size = Vector2(0, 48)
	stay_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stay_btn.text = "Ở Lại"
	UiThemeHelper.apply_teal_cta(stay_btn)
	stay_btn.pressed.connect(func() -> void: _exit_confirm_overlay.visible = false)
	row.add_child(stay_btn)

	var quit_btn: Button = Button.new()
	quit_btn.custom_minimum_size = Vector2(0, 48)
	quit_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	quit_btn.text = "Thoát Game"
	UiThemeHelper.apply_bronze_button(quit_btn)
	quit_btn.pressed.connect(func() -> void:
		SaveManager.save_game()
		get_tree().quit()
	)
	row.add_child(quit_btn)


func _handle_back_request() -> void:
	# Ngăn xếp Back Android: Popup tầng cao -> Trận đấu -> Màn phụ -> Popup trong tab -> Tab về Sảnh -> Hỏi thoát
	if _exit_confirm_overlay != null and _exit_confirm_overlay.visible:
		_exit_confirm_overlay.visible = false
		return
	if _reset_confirm_overlay != null and _reset_confirm_overlay.visible:
		_reset_confirm_overlay.visible = false
		return
	if _shortage_overlay != null and _shortage_overlay.visible:
		_shortage_overlay.visible = false
		return
	if shop_popup != null and shop_popup.visible:
		shop_popup.visible = false
		return
	if _global_gift_popup != null and _global_gift_popup.visible:
		_global_gift_popup.visible = false
		return
	if audio_popup != null and audio_popup.visible:
		audio_popup.visible = false
		return
	if _battle_screen != null and is_instance_valid(_battle_screen):
		if _battle_screen.has_method("request_back_action"):
			_battle_screen.call("request_back_action")
		return
	if _prebattle_screen != null and is_instance_valid(_prebattle_screen):
		_close_prebattle()
		return
	if _mode_screen != null and is_instance_valid(_mode_screen):
		_close_mode_screen()
		return
	if _close_active_tab_popup():
		return
	if _current_tab != "home":
		switch_tab("home")
		return
	UiThemeHelper.pop_in_popup(_exit_confirm_overlay, _exit_confirm_panel)


func _close_active_tab_popup() -> bool:
	if _current_screen == null or not is_instance_valid(_current_screen):
		return false
	# HomeScreen popups
	var offline_p: Control = _current_screen.get_node_or_null("OfflineReportOverlay") as Control
	if offline_p != null and offline_p.visible:
		offline_p.visible = false
		return true
	var idle_p: Control = _current_screen.get_node_or_null("IdleRewardPopup") as Control
	if idle_p != null and idle_p.visible:
		idle_p.visible = false
		return true
	var gift_p: Control = _current_screen.get_node_or_null("GiftCodePopup") as Control
	if gift_p != null and gift_p.visible:
		gift_p.visible = false
		return true
	# HeroListScreen popups (Bonds / RunePicker / EquipPicker trước rồi HeroDetailPopup)
	var detail_p: Control = _current_screen.get_node_or_null("HeroDetailPopup") as Control
	if detail_p != null and detail_p.visible:
		var bonds_p: Control = detail_p.get_node_or_null("BondsPopup") as Control
		if bonds_p != null and bonds_p.visible:
			bonds_p.visible = false
			return true
		var rune_p: Control = detail_p.get_node_or_null("RunePickerOverlay") as Control
		if rune_p != null and rune_p.visible:
			rune_p.visible = false
			return true
		var picker_p: Control = detail_p.get_node_or_null("EquipPickerPopup") as Control
		if picker_p != null and picker_p.visible:
			picker_p.visible = false
			return true
		if detail_p.has_method("_on_close_pressed"):
			detail_p.call("_on_close_pressed")
		else:
			detail_p.visible = false
		return true
	# InventoryScreen popups
	if _current_screen.has_method("close_top_popup") and bool(_current_screen.call("close_top_popup")):
		return true
	# SummonScreen overlays
	var s_anim: Control = _current_screen.get_node_or_null("SummonAnimOverlay") as Control
	if s_anim != null and s_anim.visible:
		if _current_screen.has_method("_on_skip_summon_anim"):
			_current_screen.call("_on_skip_summon_anim")
		return true
	var s_res: Control = _current_screen.get_node_or_null("ResultOverlay") as Control
	if s_res != null and s_res.visible:
		if _current_screen.has_method("_on_close_result"):
			_current_screen.call("_on_close_result")
		else:
			s_res.visible = false
		return true
	return false


func _sync_audio_ui() -> void:
	var bgm_pct: int = int(round(AudioManager.bgm_volume * 100.0))
	var sfx_pct: int = int(round(AudioManager.sfx_volume * 100.0))
	bgm_lbl.text = "Nhạc nền: %d%%" % bgm_pct
	sfx_lbl.text = "Hiệu ứng: %d%%" % sfx_pct
	if not is_equal_approx(bgm_slider.value, float(bgm_pct)):
		bgm_slider.set_value_no_signal(float(bgm_pct))
	if not is_equal_approx(sfx_slider.value, float(sfx_pct)):
		sfx_slider.set_value_no_signal(float(sfx_pct))
	audio_btn.text = ""
	audio_btn.icon = AssetContract.get_svg_icon("ic_sound_off" if AudioManager.muted else "ic_settings")
	mute_toggle_btn.text = "Bật Tiếng" if AudioManager.muted else "Tắt Tiếng"
	mute_toggle_btn.icon = AssetContract.get_svg_icon("ic_sound_on" if AudioManager.muted else "ic_sound_off")
	mute_toggle_btn.expand_icon = true
	if _reduce_motion_btn != null:
		_reduce_motion_btn.text = "Giảm rung & chớp: ĐANG BẬT" if AudioManager.reduce_motion else "Giảm rung & chớp: Tắt"


func _apply_safe_area() -> void:
	# Chừa vùng an toàn cho màn hình tai thỏ / đục lỗ trên Android / iOS (màn ngang 16:9)
	_safe_insets = Vector4.ZERO
	if OS.has_feature("mobile"):
		var win_sz: Vector2i = DisplayServer.window_get_size()
		var safe: Rect2i = DisplayServer.get_display_safe_area()
		var vp_sz: Vector2 = get_viewport_rect().size
		if win_sz.x > 0 and win_sz.y > 0 and safe.size.x > 0 and safe.size.y > 0 and vp_sz.x > 0.0 and vp_sz.y > 0.0:
			var scale_x: float = vp_sz.x / float(win_sz.x)
			var scale_y: float = vp_sz.y / float(win_sz.y)
			var pad_left: float = minf(64.0, maxf(0.0, float(safe.position.x) * scale_x))
			var pad_top: float = minf(36.0, maxf(0.0, float(safe.position.y) * scale_y))
			var pad_right: float = minf(64.0, maxf(0.0, float(win_sz.x - (safe.position.x + safe.size.x)) * scale_x))
			var pad_bottom: float = minf(28.0, maxf(0.0, float(win_sz.y - (safe.position.y + safe.size.y)) * scale_y))
			_safe_insets = Vector4(pad_left, pad_top, pad_right, pad_bottom)

	_apply_safe_insets_to(main_layout)
	_apply_safe_insets_to(_mode_screen)
	_apply_safe_insets_to(_prebattle_screen)
	_apply_safe_insets_to(_battle_screen)


func _apply_safe_insets_to(ctrl: Control) -> void:
	if ctrl == null or not is_instance_valid(ctrl):
		return
	ctrl.offset_left = _safe_insets.x
	ctrl.offset_top = _safe_insets.y
	ctrl.offset_right = -_safe_insets.z
	ctrl.offset_bottom = -_safe_insets.w


func _on_state_loaded() -> void:
	_currencies_initialized = true
	_disp_gold = GameState.gold
	_disp_exp = GameState.exp_stone
	_disp_gems = GameState.gems
	_disp_tickets = GameState.summon_tickets
	_last_known_power = GameState.get_formation_power()
	gold_label.text = UiFormat.compact_number(_disp_gold)
	exp_label.text = UiFormat.compact_number(_disp_exp)
	gem_label.text = UiFormat.compact_number(_disp_gems)
	ticket_label.text = UiFormat.compact_number(_disp_tickets)
	_refresh_top_bar_meta()


func _on_resources_changed() -> void:
	if not _currencies_initialized:
		_on_state_loaded()
		return

	_handle_currency_delta("gold", _disp_gold, GameState.gold, gold_label, gold_icon, "currency_gold")
	_handle_currency_delta("exp", _disp_exp, GameState.exp_stone, exp_label, exp_icon, "currency_exp")
	_handle_currency_delta("gems", _disp_gems, GameState.gems, gem_label, gem_icon, "currency_gem")
	_handle_currency_delta("tickets", _disp_tickets, GameState.summon_tickets, ticket_label, ticket_icon, "currency_ticket")

	_disp_gold = GameState.gold
	_disp_exp = GameState.exp_stone
	_disp_gems = GameState.gems
	_disp_tickets = GameState.summon_tickets
	_refresh_top_bar_meta()


func _handle_currency_delta(
	key: String,
	old_val: int,
	new_val: int,
	lbl: Label,
	dest_icon: TextureRect,
	icon_key: String
) -> void:
	if old_val == new_val:
		lbl.text = UiFormat.compact_number(new_val)
		return
	_roll_currency_label(key, lbl, old_val, new_val)
	if new_val > old_val:
		var count: int = clampi(int(ceil(float(new_val - old_val) / 50.0)), 3, 6)
		if icon_key == "currency_ticket" or icon_key == "currency_gem":
			count = clampi(new_val - old_val, 3, 6)
		if main_layout.visible:
			_spawn_flying_reward_icons(icon_key, dest_icon, count)
		else:
			var merged: bool = false
			for existing: Dictionary in _pending_fly_rewards:
				if str(existing["icon_key"]) == icon_key:
					existing["count"] = mini(6, int(existing["count"]) + count)
					merged = true
					break
			if not merged:
				_pending_fly_rewards.append({
					"icon_key": icon_key,
					"dest_icon": dest_icon,
					"count": count,
				})


func _roll_currency_label(key: String, lbl: Label, from_val: int, to_val: int) -> void:
	if not is_inside_tree() or AudioManager.reduce_motion:
		lbl.text = UiFormat.compact_number(to_val)
		return
	var prev: Tween = _currency_tweens.get(key, null) as Tween
	if prev != null and prev.is_valid():
		prev.kill()
	var tw: Tween = create_tween()
	_currency_tweens[key] = tw
	tw.tween_method(func(v: float) -> void:
		if is_instance_valid(lbl):
			lbl.text = UiFormat.compact_number(int(round(v)))
	, float(from_val), float(to_val), 0.34).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _spawn_flying_reward_icons(icon_key: String, dest_icon: TextureRect, count: int) -> void:
	if _fx_overlay == null or not is_inside_tree() or dest_icon == null or AudioManager.reduce_motion:
		return
	var tex: Texture2D = GameState.get_ui_icon(icon_key)
	if tex == null:
		return
	var origin: Vector2 = size * Vector2(0.50, 0.56)
	var dest: Vector2 = dest_icon.get_global_rect().get_center() - _fx_overlay.global_position

	for i: int in range(count):
		var sp: TextureRect = TextureRect.new()
		sp.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		sp.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		sp.custom_minimum_size = Vector2(28.0, 28.0)
		sp.texture = tex
		sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_fx_overlay.add_child(sp)
		sp.size = Vector2(28.0, 28.0)
		sp.pivot_offset = Vector2(14.0, 14.0)
		var start_p: Vector2 = origin + Vector2(randf_range(-56.0, 56.0), randf_range(-34.0, 34.0))
		var ctrl_p: Vector2 = (start_p + dest) * 0.5 + Vector2(randf_range(-90.0, 90.0), randf_range(-70.0, 30.0))
		sp.position = start_p - sp.pivot_offset
		sp.scale = Vector2(0.4, 0.4)

		var delay_s: float = float(i) * 0.045
		var fly_dur: float = 0.44
		var tw: Tween = create_tween()
		tw.tween_interval(delay_s)
		tw.tween_property(sp, "scale", Vector2(1.15, 1.15), 0.08)
		tw.tween_method(func(t: float) -> void:
			if not is_instance_valid(sp):
				return
			var inv: float = 1.0 - t
			var pos: Vector2 = (inv * inv) * start_p + (2.0 * inv * t) * ctrl_p + (t * t) * dest
			sp.position = pos - sp.pivot_offset
			var sc: float = 1.15 - 0.35 * t
			sp.scale = Vector2(sc, sc)
		, 0.0, 1.0, fly_dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		tw.tween_callback(func() -> void:
			if is_instance_valid(dest_icon) and dest_icon.is_inside_tree():
				var prev_ptw: Tween = _icon_pulse_tweens.get(icon_key, null) as Tween
				if prev_ptw != null and prev_ptw.is_valid():
					prev_ptw.kill()
				dest_icon.pivot_offset = dest_icon.size * 0.5
				var ptw: Tween = dest_icon.create_tween()
				if ptw != null:
					_icon_pulse_tweens[icon_key] = ptw
					ptw.tween_property(dest_icon, "scale", Vector2(1.24, 1.24), 0.07)
					ptw.tween_property(dest_icon, "scale", Vector2.ONE, 0.11).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			if is_instance_valid(sp):
				sp.queue_free()
		)


func _flush_pending_fly_rewards() -> void:
	if _pending_fly_rewards.is_empty() or not main_layout.visible:
		return
	var queued: Array[Dictionary] = _pending_fly_rewards.duplicate()
	_pending_fly_rewards.clear()
	for entry: Dictionary in queued:
		_spawn_flying_reward_icons(
			str(entry["icon_key"]),
			entry["dest_icon"] as TextureRect,
			int(entry["count"])
		)


func _refresh_top_bar_meta() -> void:
	player_badge.text = "%s • Ải %d/%d" % [GameState.player_name, GameState.highest_stage_id, GameState.get_total_stages()]
	var cur_power: int = GameState.get_formation_power()
	power_label.text = "LC %s" % UiFormat.compact_number(cur_power)
	if _last_known_power >= 0 and cur_power != _last_known_power and main_layout.visible:
		_show_power_delta_toast(cur_power - _last_known_power)
	_last_known_power = cur_power

	var can_pull_any: bool = GameState.is_feature_unlocked("summon") and (GameState.summon_tickets >= 1 or GameState.gems >= GachaSystem.get_single_gem_cost())
	btn_summon.text = "Triệu Hồi"
	btn_quest.text = "Nhiệm Vụ"
	UiThemeHelper.set_red_dot(btn_heroes, GameState.has_any_hero_actionable_upgrade(), 16.0, -4.0, 3.0)
	UiThemeHelper.set_red_dot(btn_inventory, GameState.is_feature_unlocked("inventory") and (GameState.has_unseen_inventory or GameState.has_better_unequipped_gear()), 16.0, -4.0, 3.0)
	UiThemeHelper.set_red_dot(btn_summon, can_pull_any, 16.0, -4.0, 3.0)
	UiThemeHelper.set_red_dot(btn_quest, GameState.is_feature_unlocked("quests") and QuestSystem.has_claimable_anything(), 16.0, -4.0, 3.0)
	var first_rech_ready: bool = OS.is_debug_build() and not GameState.redeemed_codes.has("SHOP_ONCE_FIRST_RECHARGE")
	UiThemeHelper.set_red_dot(shop_btn, first_rech_ready, 14.0, -3.0, 3.0)


func _show_power_delta_toast(delta: int) -> void:
	if _fx_overlay == null or not is_inside_tree() or delta == 0:
		return
	var prev_toast: Node = _fx_overlay.get_node_or_null("PowerDeltaToast")
	if prev_toast != null:
		prev_toast.queue_free()
	if _power_toast_tween != null and _power_toast_tween.is_valid():
		_power_toast_tween.kill()

	var lbl: Label = Label.new()
	lbl.name = "PowerDeltaToast"
	var up: bool = delta > 0
	lbl.text = "Lực Chiến %s" % UiFormat.compact_signed(delta)
	lbl.add_theme_font_size_override("font_size", 22)
	lbl.add_theme_color_override("font_color", Color(0.36, 0.98, 0.58, 1.0) if up else Color(1.0, 0.44, 0.40, 1.0))
	lbl.add_theme_color_override("font_outline_color", Color(0.04, 0.03, 0.02, 1.0))
	lbl.add_theme_constant_override("outline_size", 5)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var anchor_pos: Vector2 = power_label.get_global_rect().get_center() - _fx_overlay.global_position
	lbl.position = Vector2(maxf(20.0, anchor_pos.x - 90.0), maxf(54.0, anchor_pos.y + 18.0))
	_fx_overlay.add_child(lbl)

	_power_toast_tween = create_tween()
	if _power_toast_tween == null:
		lbl.queue_free()
		return
	_power_toast_tween.set_parallel(true)
	_power_toast_tween.tween_property(lbl, "position:y", lbl.position.y - 26.0, 0.95).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_power_toast_tween.tween_property(lbl, "modulate:a", 0.0, 0.45).set_delay(0.55)
	_power_toast_tween.chain().tween_callback(func() -> void:
		if is_instance_valid(lbl):
			lbl.queue_free()
	)


func switch_tab(tab_name: String) -> void:
	# Kiểm tra mở khóa theo ải cho các tab nâng cao
	var tab_lock_map: Dictionary = {
		"summon": "summon",
		"inventory": "inventory",
		"quest": "quests",
	}
	if tab_lock_map.has(tab_name):
		var fkey: String = str(tab_lock_map[tab_name])
		if not GameState.is_feature_unlocked(fkey):
			UiKit.show_toast(self, GameState.get_feature_lock_hint(fkey), UiThemeHelper.COL_GOLD_BORDER)
			return
	if _current_tab == tab_name and _current_screen != null:
		return
	var prev_idx: int = TAB_ORDER.find(_current_tab)
	var next_idx: int = TAB_ORDER.find(tab_name)
	var slide_dir: float = 1.0 if (prev_idx == -1 or next_idx >= prev_idx) else -1.0
	_current_tab = tab_name

	if _tab_tween != null and _tab_tween.is_valid():
		_tab_tween.kill()
	if _current_screen != null:
		if _current_screen.get_parent() != null:
			_current_screen.get_parent().remove_child(_current_screen)
		_current_screen.queue_free()
		_current_screen = null

	var next_screen: Control = null
	match tab_name:
		"home":
			next_screen = HOME_SCREEN_SCENE.instantiate() as Control
			next_screen.connect("campaign_battle_requested", open_campaign_prebattle)
			next_screen.connect("tower_requested", open_tower_mode)
			next_screen.connect("arena_requested", open_arena_mode)
			next_screen.connect("summon_requested", func() -> void: switch_tab("summon"))
			next_screen.connect("world_boss_requested", open_world_boss_mode)
			next_screen.connect("weekly_trial_requested", open_weekly_trial_mode)
			next_screen.connect("tutorial_action_requested", _on_tutorial_action)
			next_screen.connect("settings_requested", open_settings_popup)
		"heroes":
			next_screen = HERO_LIST_SCREEN_SCENE.instantiate() as Control
		"formation":
			next_screen = FORMATION_SCREEN_SCENE.instantiate() as Control
		"summon":
			next_screen = SUMMON_SCREEN_SCENE.instantiate() as Control
			next_screen.connect("inspect_hero_requested", _open_hero_detail_by_id)
			next_screen.connect("deploy_hero_requested", _quick_deploy_hero)
		"inventory":
			next_screen = INVENTORY_SCREEN_SCENE.instantiate() as Control
			next_screen.connect("inspect_hero_requested", _open_hero_detail_by_id)
		"quest":
			next_screen = QUEST_SCREEN_SCENE.instantiate() as Control
			next_screen.connect("quest_navigate_requested", _on_quest_navigate)
		_:
			next_screen = HOME_SCREEN_SCENE.instantiate() as Control

	if next_screen != null:
		screen_host.add_child(next_screen)
		_current_screen = next_screen
		_slide_fade_in_tab(next_screen, slide_dir, 0.18)

	_update_nav_buttons()


func _slide_fade_in_tab(ctrl: Control, slide_dir: float, duration: float = 0.16) -> void:
	if ctrl == null or not is_inside_tree() or AudioManager.reduce_motion:
		if ctrl != null:
			ctrl.modulate.a = 1.0
			ctrl.position.x = 0.0
		return
	ctrl.modulate.a = 0.0
	ctrl.position.x = 36.0 * slide_dir
	_tab_tween = create_tween()
	_tab_tween.set_parallel(true)
	_tab_tween.tween_property(ctrl, "modulate:a", 1.0, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tab_tween.tween_property(ctrl, "position:x", 0.0, duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _fade_in_control(ctrl: Control, duration: float = 0.14) -> void:
	if ctrl == null or not is_inside_tree() or AudioManager.reduce_motion:
		if ctrl != null:
			ctrl.modulate.a = 1.0
		return
	ctrl.modulate.a = 0.0
	var tw: Tween = create_tween()
	tw.tween_property(ctrl, "modulate:a", 1.0, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _update_nav_buttons() -> void:
	var nav_map: Dictionary = {
		"home": btn_home,
		"heroes": btn_heroes,
		"formation": btn_formation,
		"summon": btn_summon,
		"inventory": btn_inventory,
		"quest": btn_quest,
	}
	for key: Variant in nav_map.keys():
		var b: Button = nav_map[key] as Button
		var active: bool = str(key) == _current_tab
		b.disabled = active
		if active:
			UiThemeHelper.apply_teal_cta(b)
		else:
			UiThemeHelper.apply_bronze_button(b)


func _sync_layout_visibility() -> void:
	var has_overlay: bool = _battle_screen != null or _prebattle_screen != null or _mode_screen != null
	main_layout.visible = not has_overlay
	if _return_battle_btn != null:
		_return_battle_btn.visible = (not has_overlay) and (not _return_battle_ctx.is_empty())
	if main_layout.visible:
		call_deferred("_flush_pending_fly_rewards")


# === CHẾ ĐỘ THÁP LINH GIỚI ===

func open_tower_mode() -> void:
	if _mode_screen != null or _battle_screen != null:
		return
	if not GameState.is_feature_unlocked("tower"):
		UiKit.show_toast(self, GameState.get_feature_lock_hint("tower"), UiThemeHelper.COL_GOLD_BORDER)
		return
	var tower: Control = TOWER_SCREEN_SCENE.instantiate() as Control
	add_child(tower)
	_mode_screen = tower
	_apply_safe_insets_to(tower)
	_sync_layout_visibility()
	_fade_in_control(tower, 0.16)
	tower.connect("tower_closed", _close_mode_screen)
	tower.connect("tower_battle_requested", open_tower_prebattle)


# === CHẾ ĐỘ ĐẤU TRƯỜNG AI ===

func open_arena_mode() -> void:
	if _mode_screen != null or _battle_screen != null:
		return
	if not GameState.is_feature_unlocked("arena"):
		UiKit.show_toast(self, GameState.get_feature_lock_hint("arena"), UiThemeHelper.COL_GOLD_BORDER)
		return
	var arena: Control = ARENA_SCREEN_SCENE.instantiate() as Control
	add_child(arena)
	_mode_screen = arena
	_apply_safe_insets_to(arena)
	_sync_layout_visibility()
	_fade_in_control(arena, 0.16)
	arena.connect("arena_closed", _close_mode_screen)
	arena.connect("arena_battle_requested", open_arena_prebattle)


# === CHẾ ĐỘ TRÙM THẾ GIỚI OFFLINE ===

func open_world_boss_mode() -> void:
	if _mode_screen != null or _battle_screen != null:
		return
	if not GameState.is_feature_unlocked("world_boss"):
		UiKit.show_toast(self, GameState.get_feature_lock_hint("world_boss"), UiThemeHelper.COL_GOLD_BORDER)
		return
	var wb: Control = WORLD_BOSS_SCREEN_SCENE.instantiate() as Control
	add_child(wb)
	_mode_screen = wb
	_apply_safe_insets_to(wb)
	_sync_layout_visibility()
	_fade_in_control(wb, 0.16)
	wb.connect("world_boss_closed", _close_mode_screen)
	wb.connect("world_boss_battle_requested", open_world_boss_prebattle)


# === CHẾ ĐỘ THỬ THÁCH TUẦN ===

func open_weekly_trial_mode() -> void:
	if _mode_screen != null or _battle_screen != null:
		return
	if not GameState.is_feature_unlocked("weekly_trial"):
		UiKit.show_toast(self, GameState.get_feature_lock_hint("weekly_trial"), UiThemeHelper.COL_GOLD_BORDER)
		return
	var wt: Control = WEEKLY_TRIAL_SCREEN_SCENE.instantiate() as Control
	add_child(wt)
	_mode_screen = wt
	_apply_safe_insets_to(wt)
	_sync_layout_visibility()
	_fade_in_control(wt, 0.16)
	wt.connect("weekly_trial_closed", _close_mode_screen)
	wt.connect("weekly_trial_battle_requested", open_weekly_trial_prebattle)


func _on_tutorial_action(target: String) -> void:
	match target:
		"campaign":
			open_campaign_prebattle(GameState.get_next_campaign_stage_id())
		"heroes":
			switch_tab("heroes")
		"summon":
			if GameState.is_feature_unlocked("summon"):
				switch_tab("summon")
			else:
				open_campaign_prebattle(GameState.get_next_campaign_stage_id())
		"inventory":
			if GameState.is_feature_unlocked("inventory"):
				switch_tab("inventory")
			else:
				open_campaign_prebattle(GameState.get_next_campaign_stage_id())
		_:
			switch_tab("home")


func _close_mode_screen() -> void:
	if _mode_screen != null:
		if _mode_screen.get_parent() != null:
			_mode_screen.get_parent().remove_child(_mode_screen)
		_mode_screen.queue_free()
		_mode_screen = null
	_sync_layout_visibility()
	_refresh_top_bar_meta()
	if _current_screen != null and _current_screen.has_method("refresh_ui"):
		_current_screen.call("refresh_ui")


# === CHUẨN BỊ RA TRẬN (PRE-BATTLE FORMATION) ===

func open_campaign_prebattle(stage_id: int) -> void:
	if _prebattle_screen != null or _battle_screen != null:
		return
	var stage_def: StageDefinition = GameState.get_stage_definition(stage_id)
	if stage_def == null:
		return
	_pending_mode = "campaign"
	_pending_stage_or_floor = stage_id

	var enemy_units: Array[BattleUnit] = BattleEngine.build_enemy_units_from_stage(stage_def)
	var enemy_power: int = _calc_units_power(enemy_units)
	_show_prebattle("Ải %s: %s" % [stage_def.code, stage_def.name], enemy_power, "%d địch" % enemy_units.size(), enemy_units)


func open_tower_prebattle(floor_num: int) -> void:
	if _prebattle_screen != null or _battle_screen != null:
		return
	_pending_mode = "tower"
	_pending_stage_or_floor = floor_num
	var enemy_units: Array[BattleUnit] = TowerSystem.build_enemy_units(floor_num)
	var enemy_power: int = _calc_units_power(enemy_units)
	_show_prebattle("Tháp Linh Giới • Tầng %d" % floor_num, enemy_power, "Thử thách Tháp", enemy_units)


func open_arena_prebattle(opponent: Dictionary) -> void:
	if _prebattle_screen != null or _battle_screen != null:
		return
	var chk: Dictionary = ArenaSystem.can_challenge(opponent)
	if not bool(chk["ok"]):
		return
	_pending_mode = "arena"
	_pending_arena_opponent = opponent.duplicate(true)
	var roster: Array = _pending_arena_opponent.get("roster", [])
	var enemy_units: Array[BattleUnit] = ArenaSystem.build_enemy_units_from_roster(roster)
	_show_prebattle(
		"Đấu Trường • VS %s" % str(opponent.get("name", "AI")),
		int(opponent.get("power", 0)),
		str(opponent.get("tier_label", "AI")),
		enemy_units
	)


func open_world_boss_prebattle() -> void:
	if _prebattle_screen != null or _battle_screen != null:
		return
	var chk: Dictionary = WorldBossSystem.can_challenge()
	if not bool(chk["ok"]):
		UiKit.show_toast(self, str(chk["reason"]), UiThemeHelper.COL_GOLD_BORDER)
		return
	_pending_mode = "world_boss"
	var boss: Dictionary = WorldBossSystem.get_today_boss()
	var enemy_units: Array[BattleUnit] = WorldBossSystem.build_boss_units()
	_show_prebattle(
		"Trùm Thế Giới • %s" % str(boss.get("name", "Boss")),
		0,
		"Đua sát thương %d hiệp" % WorldBossSystem.get_max_rounds(),
		enemy_units
	)


func open_weekly_trial_prebattle(stage_num: int) -> void:
	if _prebattle_screen != null or _battle_screen != null:
		return
	var chk: Dictionary = WeeklyTrialSystem.can_challenge_stage(stage_num)
	if not bool(chk["ok"]):
		UiKit.show_toast(self, str(chk["reason"]), UiThemeHelper.COL_GOLD_BORDER)
		return
	_pending_mode = "weekly_trial"
	_pending_stage_or_floor = stage_num
	var st: Dictionary = WeeklyTrialSystem.get_stage_data(stage_num)
	var enemy_units: Array[BattleUnit] = WeeklyTrialSystem.build_enemy_units(stage_num)
	_show_prebattle(
		"Thử Thách Tuần • %s" % str(st.get("name", "Ải %d" % stage_num)),
		_calc_units_power(enemy_units),
		str(WeeklyTrialSystem.get_current_theme().get("name", "Luật Tuần")),
		enemy_units
	)


func _show_prebattle(title_txt: String, enemy_power: int, enemy_hint: String, enemy_units: Array[BattleUnit]) -> void:
	var pre: Control = FORMATION_SCREEN_SCENE.instantiate() as Control
	add_child(pre)
	_prebattle_screen = pre
	_apply_safe_insets_to(pre)
	_sync_layout_visibility()
	_fade_in_control(pre, 0.16)
	pre.call("setup_prebattle_mode", title_txt, enemy_power, enemy_hint, enemy_units)
	pre.connect("prebattle_cancelled", _close_prebattle)
	pre.connect("prebattle_confirmed", _launch_pending_battle)


func _close_prebattle() -> void:
	if _prebattle_screen != null:
		if _prebattle_screen.get_parent() != null:
			_prebattle_screen.get_parent().remove_child(_prebattle_screen)
		_prebattle_screen.queue_free()
		_prebattle_screen = null
	_sync_layout_visibility()
	_refresh_top_bar_meta()
	if _mode_screen != null and _mode_screen.has_method("refresh_ui"):
		_mode_screen.call("refresh_ui")


func _launch_pending_battle() -> void:
	if _prebattle_screen != null:
		if _prebattle_screen.get_parent() != null:
			_prebattle_screen.get_parent().remove_child(_prebattle_screen)
		_prebattle_screen.queue_free()
		_prebattle_screen = null

	match _pending_mode:
		"campaign":
			start_campaign_battle(_pending_stage_or_floor)
		"tower":
			_start_tower_battle(_pending_stage_or_floor)
		"arena":
			_start_arena_battle(_pending_arena_opponent)
		"world_boss":
			_start_world_boss_battle()
		"weekly_trial":
			_start_weekly_trial_battle(_pending_stage_or_floor)
	_sync_layout_visibility()


func start_campaign_battle(stage_id: int) -> void:
	if _battle_screen != null:
		return
	var battle: Control = BATTLE_SCREEN_SCENE.instantiate() as Control
	add_child(battle)
	_battle_screen = battle
	_apply_safe_insets_to(battle)
	_sync_layout_visibility()
	AudioManager.play_bgm("bgm_battle", 0.35)
	battle.connect("battle_closed", _on_battle_closed)
	battle.connect("battle_shortcut_requested", _on_battle_shortcut)
	battle.call("start_campaign_stage", stage_id)


func _start_tower_battle(floor_num: int) -> void:
	if _battle_screen != null:
		return
	var battle: Control = BATTLE_SCREEN_SCENE.instantiate() as Control
	add_child(battle)
	_battle_screen = battle
	_apply_safe_insets_to(battle)
	_sync_layout_visibility()
	AudioManager.play_bgm("bgm_battle", 0.35)
	battle.connect("battle_closed", _on_battle_closed)
	battle.connect("battle_shortcut_requested", _on_battle_shortcut)

	var f_copy: int = floor_num
	var config: Dictionary = {
		"title": "Tháp Linh Giới • Tầng %d" % f_copy,
		"player_units": BattleEngine.build_player_units_from_state(),
		"enemy_units": TowerSystem.build_enemy_units(f_copy),
		"can_next": f_copy < TowerSystem.get_max_floor(),
		"on_victory": func() -> String:
			return TowerSystem.claim_floor_victory(f_copy),
		"on_defeat": func() -> String:
			return "Chưa vượt được Tầng %d. Hãy nâng cấp tướng hoặc đổi đội hình 2-3 / 3-2!" % f_copy,
		"on_next": func() -> void:
			_restart_tower_battle(mini(TowerSystem.get_max_floor(), f_copy + 1)),
		"on_retry": func() -> void:
			_restart_tower_battle(f_copy),
	}
	battle.call("start_custom_battle", config)


func _restart_tower_battle(floor_num: int) -> void:
	if _battle_screen != null:
		if _battle_screen.get_parent() != null:
			_battle_screen.get_parent().remove_child(_battle_screen)
		_battle_screen.queue_free()
		_battle_screen = null
	_start_tower_battle(floor_num)


func _start_arena_battle(opponent: Dictionary) -> void:
	if _battle_screen != null:
		return
	var chk: Dictionary = ArenaSystem.can_challenge(opponent)
	if not bool(chk["ok"]):
		_sync_layout_visibility()
		if _mode_screen != null and _mode_screen.has_method("refresh_ui"):
			_mode_screen.call("refresh_ui")
		return
	var battle: Control = BATTLE_SCREEN_SCENE.instantiate() as Control
	add_child(battle)
	_battle_screen = battle
	_apply_safe_insets_to(battle)
	_sync_layout_visibility()
	AudioManager.play_bgm("bgm_battle", 0.35)
	battle.connect("battle_closed", _on_battle_closed)
	battle.connect("battle_shortcut_requested", _on_battle_shortcut)

	var opp_copy: Dictionary = opponent.duplicate(true)
	var roster: Array = opp_copy.get("roster", [])
	var config: Dictionary = {
		"title": "Đấu Trường AI • VS %s" % str(opp_copy.get("name", "AI")),
		"player_units": BattleEngine.build_player_units_from_state(),
		"enemy_units": ArenaSystem.build_enemy_units_from_roster(roster),
		"can_next": false,
		"can_retry_on_win": false,
		"can_retry_check": func() -> bool:
			return ArenaSystem.get_remaining_attempts() > 0 and not ArenaSystem.is_opponent_defeated(str(opp_copy.get("id", ""))),
		"on_victory": func() -> String:
			return ArenaSystem.record_arena_result(true, opp_copy),
		"on_defeat": func() -> String:
			return ArenaSystem.record_arena_result(false, opp_copy),
		"on_retry": func() -> void:
			_restart_arena_battle(opp_copy),
	}
	battle.call("start_custom_battle", config)


func _restart_arena_battle(opponent: Dictionary) -> void:
	if _battle_screen != null:
		if _battle_screen.get_parent() != null:
			_battle_screen.get_parent().remove_child(_battle_screen)
		_battle_screen.queue_free()
		_battle_screen = null
	_start_arena_battle(opponent)


func _start_world_boss_battle() -> void:
	if _battle_screen != null:
		return
	var chk: Dictionary = WorldBossSystem.can_challenge()
	if not bool(chk["ok"]):
		_sync_layout_visibility()
		return
	var battle: Control = BATTLE_SCREEN_SCENE.instantiate() as Control
	add_child(battle)
	_battle_screen = battle
	_apply_safe_insets_to(battle)
	_sync_layout_visibility()
	AudioManager.play_bgm("bgm_battle", 0.35)
	battle.connect("battle_closed", _on_battle_closed)
	battle.connect("battle_shortcut_requested", _on_battle_shortcut)

	var boss: Dictionary = WorldBossSystem.get_today_boss()
	var config: Dictionary = {
		"title": "Trùm Thế Giới • %s" % str(boss.get("name", "Boss")),
		"player_units": BattleEngine.build_player_units_from_state(),
		"enemy_units": WorldBossSystem.build_boss_units(),
		"max_rounds": WorldBossSystem.get_max_rounds(),
		"world_boss_mode": true,
		"modifier_badge": "Trùm Thế Giới: Đua tổng sát thương (%d hiệp)" % WorldBossSystem.get_max_rounds(),
		"can_next": false,
		"can_retry_check": func() -> bool:
			return WorldBossSystem.get_remaining_attempts() > 0,
		"on_world_boss_done": func(total_dmg: int) -> String:
			return WorldBossSystem.record_boss_result(total_dmg),
		"on_retry": func() -> void:
			if _battle_screen != null:
				_battle_screen.get_parent().remove_child(_battle_screen)
				_battle_screen.queue_free()
				_battle_screen = null
			_start_world_boss_battle(),
	}
	battle.call("start_custom_battle", config)


func _start_weekly_trial_battle(stage_num: int) -> void:
	if _battle_screen != null:
		return
	var chk: Dictionary = WeeklyTrialSystem.can_challenge_stage(stage_num)
	if not bool(chk["ok"]):
		_sync_layout_visibility()
		return
	var battle: Control = BATTLE_SCREEN_SCENE.instantiate() as Control
	add_child(battle)
	_battle_screen = battle
	_apply_safe_insets_to(battle)
	_sync_layout_visibility()
	AudioManager.play_bgm("bgm_battle", 0.35)
	battle.connect("battle_closed", _on_battle_closed)
	battle.connect("battle_shortcut_requested", _on_battle_shortcut)

	var s_copy: int = stage_num
	var theme: Dictionary = WeeklyTrialSystem.get_current_theme()
	var st: Dictionary = WeeklyTrialSystem.get_stage_data(s_copy)
	var total_w: int = WeeklyTrialSystem.get_stages().size()
	var config: Dictionary = {
		"title": "Thử Thách Tuần • %s" % str(st.get("name", "Ải %d" % s_copy)),
		"player_units": WeeklyTrialSystem.build_player_units_with_modifier(),
		"enemy_units": WeeklyTrialSystem.build_enemy_units(s_copy),
		"modifier_badge": "Luật Tuần: %s" % str(theme.get("name", "")),
		"can_next": s_copy < total_w,
		"on_victory": func() -> String:
			return WeeklyTrialSystem.record_stage_victory(s_copy),
		"on_defeat": func() -> String:
			return "Chưa vượt được Ải Thử Thách %d. Hãy tận dụng Luật Tuần (%s)!" % [s_copy, str(theme.get("name", ""))],
		"on_next": func() -> void:
			if _battle_screen != null:
				_battle_screen.get_parent().remove_child(_battle_screen)
				_battle_screen.queue_free()
				_battle_screen = null
			_start_weekly_trial_battle(mini(total_w, s_copy + 1)),
		"on_retry": func() -> void:
			if _battle_screen != null:
				_battle_screen.get_parent().remove_child(_battle_screen)
				_battle_screen.queue_free()
				_battle_screen = null
			_start_weekly_trial_battle(s_copy),
	}
	battle.call("start_custom_battle", config)


func _on_battle_closed() -> void:
	if _battle_screen != null:
		if _battle_screen.get_parent() != null:
			_battle_screen.get_parent().remove_child(_battle_screen)
		_battle_screen.queue_free()
		_battle_screen = null
	_sync_layout_visibility()
	AudioManager.play_bgm("bgm_lobby", 0.35)
	_refresh_top_bar_meta()
	if _mode_screen != null and _mode_screen.has_method("refresh_ui"):
		_mode_screen.call("refresh_ui")
	if _current_screen != null and _current_screen.has_method("refresh_ui"):
		_current_screen.call("refresh_ui")


func _on_battle_shortcut(tab_name: String) -> void:
	# Lưu ngữ cảnh ải/tầng vừa thua để người chơi bấm 1 chạm quay lại đúng trận sau khi nâng cấp
	if not _pending_mode.is_empty():
		var lbl: String = "Quay lại Ải %d" % _pending_stage_or_floor
		if _pending_mode == "campaign":
			var sdef: StageDefinition = GameState.get_stage_definition(_pending_stage_or_floor)
			if sdef != null:
				lbl = "Quay lại Ải %s" % sdef.code
		elif _pending_mode == "tower":
			lbl = "Quay lại Tháp Tầng %d" % _pending_stage_or_floor
		elif _pending_mode == "arena":
			lbl = "Quay lại Đấu Trường"
		_return_battle_ctx = {
			"mode": _pending_mode,
			"stage_or_floor": _pending_stage_or_floor,
			"opponent": _pending_arena_opponent.duplicate(true),
			"label": lbl,
		}
		if _return_battle_btn != null:
			_return_battle_btn.text = lbl

	if _battle_screen != null:
		if _battle_screen.get_parent() != null:
			_battle_screen.get_parent().remove_child(_battle_screen)
		_battle_screen.queue_free()
		_battle_screen = null
	if _mode_screen != null:
		if _mode_screen.get_parent() != null:
			_mode_screen.get_parent().remove_child(_mode_screen)
		_mode_screen.queue_free()
		_mode_screen = null
	_sync_layout_visibility()
	AudioManager.play_bgm("bgm_lobby", 0.35)
	_refresh_top_bar_meta()
	switch_tab(tab_name)


func _build_return_battle_pill() -> void:
	_return_battle_btn = Button.new()
	_return_battle_btn.name = "ReturnBattlePill"
	_return_battle_btn.visible = false
	_return_battle_btn.z_index = 105
	_return_battle_btn.custom_minimum_size = Vector2(240.0, 52.0)
	_return_battle_btn.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_return_battle_btn.anchor_left = 0.5
	_return_battle_btn.anchor_right = 0.5
	_return_battle_btn.offset_left = -125.0
	_return_battle_btn.offset_right = 125.0
	_return_battle_btn.offset_top = 74.0
	_return_battle_btn.offset_bottom = 126.0
	_return_battle_btn.add_theme_font_size_override("font_size", 20)
	_return_battle_btn.icon = AssetContract.get_svg_icon("ic_back")
	_return_battle_btn.expand_icon = true
	UiThemeHelper.apply_teal_cta(_return_battle_btn)
	_return_battle_btn.pressed.connect(_on_return_battle_pressed)
	add_child(_return_battle_btn)


func _on_return_battle_pressed() -> void:
	var ctx: Dictionary = _return_battle_ctx.duplicate(true)
	_return_battle_ctx.clear()
	if _return_battle_btn != null:
		_return_battle_btn.visible = false
	var mode: String = str(ctx.get("mode", ""))
	match mode:
		"campaign":
			open_campaign_prebattle(int(ctx.get("stage_or_floor", GameState.get_next_campaign_stage_id())))
		"tower":
			open_tower_mode()
			open_tower_prebattle(int(ctx.get("stage_or_floor", TowerSystem.get_current_floor())))
		"arena":
			open_arena_mode()


func _open_hero_detail_by_id(hero_id: String) -> void:
	switch_tab("heroes")
	if _current_screen != null and _current_screen.has_method("open_hero_detail"):
		_current_screen.call("open_hero_detail", hero_id)


func _quick_deploy_hero(hero_id: String) -> void:
	if GameState.has_hero(hero_id) and not GameState.formation.has(hero_id):
		var empty_slot: int = GameState.formation.find("")
		if empty_slot != -1:
			GameState.set_formation_slot(empty_slot, hero_id)
	switch_tab("formation")


func _on_quest_navigate(quest_id: String) -> void:
	match quest_id:
		"q_campaign":
			switch_tab("home")
			open_campaign_prebattle(GameState.get_next_campaign_stage_id())
		"q_idle":
			switch_tab("home")
			if _current_screen != null:
				var idle_p: Control = _current_screen.get_node_or_null("IdleRewardPopup") as Control
				if idle_p != null and idle_p.has_method("open_popup"):
					idle_p.call("open_popup")
		"q_upgrade":
			switch_tab("heroes")
		"q_summon":
			switch_tab("summon")
		"q_tower":
			switch_tab("home")
			open_tower_mode()
		"q_arena":
			switch_tab("home")
			open_arena_mode()
		_:
			switch_tab("home")


func _build_shortage_guide_dialog() -> void:
	_shortage_overlay = Control.new()
	_shortage_overlay.name = "ResourceShortageOverlay"
	_shortage_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shortage_overlay.visible = false
	_shortage_overlay.z_index = 122
	add_child(_shortage_overlay)

	var dim: ColorRect = ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.02, 0.04, 0.78)
	_shortage_overlay.add_child(dim)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shortage_overlay.add_child(center)

	_shortage_panel = PanelContainer.new()
	_shortage_panel.custom_minimum_size = Vector2(520.0, 0.0)
	UiThemeHelper.apply_parchment_panel(_shortage_panel, 16)
	center.add_child(_shortage_panel)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	_shortage_panel.add_child(vb)

	var ttl: Label = Label.new()
	ttl.text = "THIẾU TÀI NGUYÊN — NƠI KIẾM NHANH"
	ttl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ttl.add_theme_font_size_override("font_size", 20)
	ttl.add_theme_color_override("font_color", UiThemeHelper.COL_INK_DARK)
	vb.add_child(ttl)

	_shortage_msg_label = Label.new()
	_shortage_msg_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_shortage_msg_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_shortage_msg_label.add_theme_font_size_override("font_size", 15)
	_shortage_msg_label.add_theme_color_override("font_color", Color(0.76, 0.18, 0.16, 1.0))
	vb.add_child(_shortage_msg_label)

	_shortage_btn_box = VBoxContainer.new()
	_shortage_btn_box.add_theme_constant_override("separation", 8)
	vb.add_child(_shortage_btn_box)

	var close_b: Button = Button.new()
	close_b.custom_minimum_size = Vector2(0, 44)
	close_b.text = "Đóng"
	UiThemeHelper.apply_bronze_button(close_b)
	close_b.pressed.connect(func() -> void: _shortage_overlay.visible = false)
	vb.add_child(close_b)


func _open_shortage_guide(resource_key: String, reason: String) -> void:
	if _shortage_overlay == null:
		return
	_shortage_msg_label.text = reason
	for c: Node in _shortage_btn_box.get_children():
		_shortage_btn_box.remove_child(c)
		c.queue_free()

	var destinations: Array[Dictionary] = []
	match resource_key:
		"gold", "exp":
			destinations = [
				{"label": "Nhận Rương Treo Máy (Vàng & Đá EXP)", "action": "idle"},
				{"label": "Đánh Chiến Dịch (Thưởng Vàng & EXP)", "action": "campaign"},
				{"label": "Leo Tháp Linh Giới", "action": "tower"},
				{"label": "Đổi tại Cửa Hàng Ngọc Linh", "action": "shop"},
			]
		"gems":
			destinations = [
				{"label": "Nhận thưởng Nhiệm Vụ Ngày (+Ngọc)", "action": "quest"},
				{"label": "Đấu Trường AI (+Ngọc & Quà Mùa Giải)", "action": "arena"},
				{"label": "Leo Tháp Linh Giới (+Ngọc & Vé)", "action": "tower"},
			]
		"dupes", "shards":
			destinations = [
				{"label": "Đến Đài Triệu Hồi (Nhận thêm Bản sao / Mảnh 6★)", "action": "summon"},
				{"label": "Đổi Mảnh tại Cửa Hàng", "action": "shop"},
			]
		_:
			destinations = [
				{"label": "Nhận Rương Treo Máy", "action": "idle"},
				{"label": "Làm Nhiệm Vụ Ngày", "action": "quest"},
			]

	for dest: Dictionary in destinations:
		var b: Button = Button.new()
		b.custom_minimum_size = Vector2(0, 44)
		b.text = "Đi tới → " + str(dest["label"])
		b.add_theme_font_size_override("font_size", 15)
		UiThemeHelper.apply_teal_cta(b)
		var act_key: String = str(dest["action"])
		b.pressed.connect(func() -> void:
			_shortage_overlay.visible = false
			shop_popup.visible = false
			match act_key:
				"idle":
					_on_quest_navigate("q_idle")
				"campaign":
					_on_quest_navigate("q_campaign")
				"tower":
					_on_quest_navigate("q_tower")
				"arena":
					_on_quest_navigate("q_arena")
				"quest":
					switch_tab("quest")
				"summon":
					switch_tab("summon")
				"shop":
					shop_popup.call("open_popup")
		)
		_shortage_btn_box.add_child(b)

	UiThemeHelper.pop_in_popup(_shortage_overlay, _shortage_panel)


func _calc_units_power(units: Array[BattleUnit]) -> int:
	var total: int = 0
	for u: BattleUnit in units:
		var tmp: StatCalculator.HeroStats = StatCalculator.HeroStats.new()
		tmp.max_hp = u.max_hp
		tmp.atk = u.base_atk
		tmp.def = u.base_def
		tmp.spd = u.base_spd
		tmp.crit_rate = u.crit_rate
		total += StatCalculator.compute_power(tmp)
	return total
