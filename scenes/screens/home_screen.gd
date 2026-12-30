extends Control

signal campaign_battle_requested(stage_id: int)
signal tower_requested
signal arena_requested
signal summon_requested
signal world_boss_requested
signal weekly_trial_requested
signal tutorial_action_requested(target: String)
signal settings_requested

@onready var backdrop: FantasyBackdrop = $Backdrop

@onready var tower_btn: Button = $MapLayer/TowerNode
@onready var summon_btn: Button = $MapLayer/SummonNode
@onready var arena_btn: Button = $MapLayer/ArenaNode
@onready var idle_btn: Button = $MapLayer/IdleChestWrap/IdleChestNode
@onready var idle_fill_bar: ProgressBar = $MapLayer/IdleChestWrap/IdleFillBar

@onready var campaign_panel: PanelContainer = $MapLayer/CampaignCenterCard
@onready var campaign_header: Label = $MapLayer/CampaignCenterCard/VBox/CampaignHeader
@onready var prev_stage_btn: Button = $MapLayer/CampaignCenterCard/VBox/NavRow/PrevStageBtn
@onready var stage_code_label: Label = $MapLayer/CampaignCenterCard/VBox/NavRow/StageCodeLabel
@onready var next_stage_btn: Button = $MapLayer/CampaignCenterCard/VBox/NavRow/NextStageBtn
@onready var stage_info_label: Label = $MapLayer/CampaignCenterCard/VBox/StageInfoLabel
@onready var fight_btn: Button = $MapLayer/CampaignCenterCard/VBox/FightBtn

@onready var right_rail: PanelContainer = $MapLayer/RightRailPanel
@onready var gift_code_btn: Button = $MapLayer/RightRailPanel/VBox/QuickRow/GiftCodeBtn
@onready var settings_btn: Button = $MapLayer/RightRailPanel/VBox/QuickRow/SettingsBtn
@onready var aura_strip_label: Label = $MapLayer/RightRailPanel/VBox/AuraStripLabel
@onready var feedback_label: Label = $MapLayer/RightRailPanel/VBox/FeedbackLabel

@onready var idle_popup: Control = $IdleRewardPopup
@onready var gift_code_popup: Control = $GiftCodePopup

var _idle_refresh_accum: float = 0.0
var _auto_adv_accum: float = 0.0
var _selected_stage_id: int = 1

var _world_boss_btn: Button = null
var _weekly_trial_btn: Button = null
var _auto_adv_btn: Button = null
var _auto_adv_status_lbl: Label = null
var _tutorial_card: PanelContainer = null
var _tut_title_lbl: Label = null
var _tut_desc_lbl: Label = null
var _tut_action_btn: Button = null
var _tut_skip_btn: Button = null
var _offline_overlay: Control = null
var _offline_panel: PanelContainer = null
var _offline_msg_lbl: Label = null


func _ready() -> void:
	backdrop.set_backdrop("town", "town_lobby")

	# Biển tên công trình nổi gọn ngay trên tranh nền, dùng icon SVG thống nhất (không emoji)
	tower_btn.icon = AssetContract.get_svg_icon("ic_tower")
	tower_btn.expand_icon = true
	tower_btn.clip_text = true
	tower_btn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS

	summon_btn.icon = AssetContract.get_svg_icon("ic_summon")
	summon_btn.expand_icon = true
	summon_btn.clip_text = true
	summon_btn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS

	arena_btn.icon = AssetContract.get_svg_icon("ic_arena")
	arena_btn.expand_icon = true
	arena_btn.clip_text = true
	arena_btn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS

	gift_code_btn.icon = AssetContract.get_svg_icon("ic_gift")
	gift_code_btn.expand_icon = true
	gift_code_btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	gift_code_btn.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP

	settings_btn.icon = AssetContract.get_svg_icon("ic_settings")
	settings_btn.expand_icon = true
	settings_btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	settings_btn.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP

	fight_btn.icon = AssetContract.get_svg_icon("ic_campaign")
	fight_btn.expand_icon = true

	UiThemeHelper.apply_building_button(tower_btn, GameEnums.element_color(GameEnums.Element.WATER))
	UiThemeHelper.apply_building_button(summon_btn, GameEnums.rarity_color(GameEnums.Rarity.SR))
	UiThemeHelper.apply_building_button(arena_btn, GameEnums.element_color(GameEnums.Element.FIRE))
	UiThemeHelper.apply_building_button(idle_btn, UiThemeHelper.COL_GOLD_BORDER)

	# Khung Chiến dịch nền tối trong nhẹ để tranh Thị Trấn vẫn là nhân vật chính
	campaign_panel.add_theme_stylebox_override(
		"panel",
		UiThemeHelper.make_panel_style(Color(0.078, 0.11, 0.18, 0.88), UiThemeHelper.COL_GOLD_BORDER, 16, 2, 12)
	)
	right_rail.add_theme_stylebox_override(
		"panel",
		UiThemeHelper.make_panel_style(Color(0.078, 0.11, 0.18, 0.86), UiThemeHelper.COL_GOLD_BORDER, 16, 2, 10)
	)
	UiThemeHelper.apply_teal_cta(fight_btn)
	UiThemeHelper.apply_bronze_button(prev_stage_btn)
	UiThemeHelper.apply_bronze_button(next_stage_btn)
	UiThemeHelper.apply_bronze_button(gift_code_btn)
	UiThemeHelper.apply_bronze_button(settings_btn)

	UiThemeHelper.apply_heading_font(stage_code_label, 24)
	stage_code_label.add_theme_color_override("font_color", UiThemeHelper.COL_PARCHMENT_BG)
	campaign_header.add_theme_color_override("font_color", UiThemeHelper.COL_GOLD_BORDER)
	stage_info_label.add_theme_color_override("font_color", UiThemeHelper.COL_PARCHMENT_BG)

	tower_btn.pressed.connect(func() -> void: tower_requested.emit())
	summon_btn.pressed.connect(func() -> void: summon_requested.emit())
	arena_btn.pressed.connect(func() -> void: arena_requested.emit())
	idle_btn.pressed.connect(func() -> void: idle_popup.call("open_popup"))

	prev_stage_btn.pressed.connect(_on_prev_stage_pressed)
	next_stage_btn.pressed.connect(_on_next_stage_pressed)
	fight_btn.pressed.connect(_on_fight_pressed)
	gift_code_btn.pressed.connect(func() -> void: gift_code_popup.call("open_popup"))
	settings_btn.pressed.connect(func() -> void: settings_requested.emit())

	GameState.state_loaded.connect(_on_progress_synced)
	GameState.campaign_progress_changed.connect(_on_progress_synced)
	GameState.modes_progress_changed.connect(refresh_ui)
	GameState.heroes_changed.connect(refresh_ui)
	GameState.formation_changed.connect(refresh_ui)
	GameState.resources_changed.connect(refresh_ui)
	GameState.save_feedback.connect(_on_save_feedback)

	_setup_stage4_lobby_widgets()
	_selected_stage_id = GameState.get_next_campaign_stage_id()
	feedback_label.text = ""
	refresh_ui()
	call_deferred("_check_offline_progress_on_enter")


func _process(delta: float) -> void:
	_idle_refresh_accum += delta
	if _idle_refresh_accum >= 1.0:
		_idle_refresh_accum = 0.0
		_refresh_idle_chest()
	if GameState.auto_advance_enabled and GameState.is_feature_unlocked("auto_advance"):
		_auto_adv_accum += delta
		if _auto_adv_accum >= 12.0:
			_auto_adv_accum = 0.0
			var res: Dictionary = IdleManager.try_auto_advance_once()
			if bool(res.get("advanced", false)):
				_selected_stage_id = GameState.get_next_campaign_stage_id()
				feedback_label.text = "Tự vượt Ải %s! (+%sV, +%s EXP)" % [
					str(res["stage_code"]),
					UiFormat.compact_short(int(res["gold"])),
					UiFormat.compact_short(int(res["exp_stone"])),
				]
				feedback_label.add_theme_color_override("font_color", Color(0.46, 0.96, 0.64, 1.0))
				refresh_ui()
	else:
		_auto_adv_accum = 0.0


func _on_progress_synced() -> void:
	_selected_stage_id = GameState.get_next_campaign_stage_id()
	refresh_ui()


func refresh_ui() -> void:
	var max_selectable: int = GameState.get_next_campaign_stage_id()
	_selected_stage_id = clampi(_selected_stage_id, 1, maxi(1, max_selectable))

	if GameState.is_feature_unlocked("tower"):
		tower_btn.text = "THÁP LINH GIỚI\nTầng %d / %d" % [
			TowerSystem.get_current_floor(),
			TowerSystem.get_max_floor(),
		]
	else:
		tower_btn.text = "THÁP LINH GIỚI\nKhóa (Vượt Ải 1-6)"

	var pity_limit: int = GachaSystem.get_pity_limit()
	if GameState.is_feature_unlocked("summon"):
		summon_btn.text = "ĐÀI TRIỆU HỒI\nSSR %d/%d • %d/%d" % [
			GameState.pity_counter,
			pity_limit,
			GameState.owned_heroes.size(),
			GameState.hero_defs.size(),
		]
	else:
		summon_btn.text = "ĐÀI TRIỆU HỒI\nKhóa (Vượt Ải 1-2)"
	var can_pull_any: bool = GameState.is_feature_unlocked("summon") and (GameState.summon_tickets >= 1 or GameState.gems >= GachaSystem.get_single_gem_cost())
	UiThemeHelper.set_red_dot(summon_btn, can_pull_any, 20.0, -8.0, 8.0)

	var rank_info: Dictionary = ArenaSystem.get_rank_info(GameState.arena_points)
	var season_info: Dictionary = ArenaSystem.get_season_info()
	if GameState.is_feature_unlocked("arena"):
		arena_btn.text = "ĐẤU TRƯỜNG\n%s • %d lượt" % [
			str(rank_info["name"]),
			ArenaSystem.get_remaining_attempts(),
		]
	else:
		arena_btn.text = "ĐẤU TRƯỜNG\nKhóa (Vượt Ải 1-8)"
	UiThemeHelper.set_red_dot(arena_btn, GameState.is_feature_unlocked("arena") and bool(season_info["can_claim"]), 20.0, -8.0, 8.0)

	_refresh_stage4_lobby_widgets()

	var aura: Dictionary = GameState.get_formation_aura()
	var aura_name: String = str(aura["name"])
	if aura_name.begins_with("Chưa"):
		aura_name = "Chưa có cộng hưởng"
	aura_strip_label.text = "Đội %s • %s" % [GameState.formation_preset, aura_name]

	_refresh_campaign_card(max_selectable)
	_refresh_idle_chest()


func _refresh_campaign_card(max_selectable: int) -> void:
	var stage_def: StageDefinition = GameState.get_stage_definition(_selected_stage_id)
	if stage_def == null:
		stage_info_label.text = "Không có dữ liệu ải."
		fight_btn.disabled = true
		return

	campaign_header.text = "CHIẾN DỊCH %d/%d • %s" % [
		GameState.highest_stage_id,
		GameState.get_total_stages(),
		stage_def.chapter_name,
	]
	var cleared: bool = _selected_stage_id <= GameState.highest_stage_id
	stage_code_label.text = "Ải %s: %s" % [stage_def.code, stage_def.name]

	if not cleared:
		var tk: String = " • +%d Vé" % stage_def.first_clear_tickets if stage_def.first_clear_tickets > 0 else ""
		stage_info_label.text = "Lần đầu: +%s Vàng • +%s EXP • +%s Ngọc%s" % [
			UiFormat.compact_number(stage_def.first_clear_gold),
			UiFormat.compact_number(stage_def.first_clear_exp),
			UiFormat.compact_number(stage_def.first_clear_gems),
			tk,
		]
	else:
		stage_info_label.text = "Đã vượt • Đánh lại: +%s Vàng • +%s EXP" % [
			UiFormat.compact_number(stage_def.repeat_gold),
			UiFormat.compact_number(stage_def.repeat_exp),
		]

	prev_stage_btn.disabled = _selected_stage_id <= 1
	next_stage_btn.disabled = _selected_stage_id >= max_selectable
	fight_btn.text = "CHIẾN ĐẤU ẢI %s" % stage_def.code
	fight_btn.disabled = GameState.get_formation_power() <= 0


func _refresh_idle_chest() -> void:
	var p: Dictionary = IdleManager.preview_rewards()
	var elapsed_sec: int = int(p["elapsed_sec"])
	var max_sec: int = int(p["max_sec"])
	var pct: int = clampi(int(round(float(elapsed_sec) * 100.0 / float(maxi(1, max_sec)))), 0, 100)
	var has_loot: bool = int(p["gold"]) > 0 or int(p["equip_rolls"]) > 0
	idle_btn.icon = GameState.get_ui_icon("idle_chest_open" if has_loot else "idle_chest_closed")
	idle_btn.expand_icon = true
	idle_btn.clip_text = true
	idle_btn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	idle_btn.text = "RƯƠNG %d%%\n+%s V • +%s EXP" % [
		pct,
		UiFormat.compact_short(int(p["gold"])),
		UiFormat.compact_short(int(p["exp_stone"])),
	]
	idle_fill_bar.max_value = float(max_sec)
	idle_fill_bar.value = float(elapsed_sec)
	UiThemeHelper.set_red_dot(idle_btn, has_loot, 20.0, -8.0, 8.0)


func _on_prev_stage_pressed() -> void:
	_selected_stage_id = maxi(1, _selected_stage_id - 1)
	_refresh_campaign_card(GameState.get_next_campaign_stage_id())


func _on_next_stage_pressed() -> void:
	_selected_stage_id = mini(GameState.get_next_campaign_stage_id(), _selected_stage_id + 1)
	_refresh_campaign_card(GameState.get_next_campaign_stage_id())


func _on_fight_pressed() -> void:
	campaign_battle_requested.emit(_selected_stage_id)


func _on_save_feedback(message: String, ok: bool) -> void:
	feedback_label.text = message
	var col: Color = Color(0.50, 0.96, 0.66, 1.0) if ok else UiThemeHelper.COL_DANGER.lightened(0.25)
	feedback_label.add_theme_color_override("font_color", col)


func _setup_stage4_lobby_widgets() -> void:
	var map_layer: Control = $MapLayer as Control
	if map_layer == null:
		return

	# 1. Nút công trình Trùm Thế Giới (trái, dưới Tháp)
	_world_boss_btn = Button.new()
	_world_boss_btn.name = "WorldBossNode"
	_world_boss_btn.layout_mode = 1
	_world_boss_btn.anchor_left = 0.04
	_world_boss_btn.anchor_top = 0.44
	_world_boss_btn.anchor_right = 0.27
	_world_boss_btn.anchor_bottom = 0.59
	_world_boss_btn.add_theme_font_size_override("font_size", 18)
	_world_boss_btn.icon = AssetContract.get_svg_icon("ic_atk")
	_world_boss_btn.expand_icon = true
	_world_boss_btn.clip_text = true
	_world_boss_btn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	UiThemeHelper.apply_building_button(_world_boss_btn, UiThemeHelper.COL_DANGER)
	_world_boss_btn.pressed.connect(func() -> void: world_boss_requested.emit())
	map_layer.add_child(_world_boss_btn)

	# 2. Nút công trình Thử Thách Tuần (phải, dưới Đấu Trường)
	_weekly_trial_btn = Button.new()
	_weekly_trial_btn.name = "WeeklyTrialNode"
	_weekly_trial_btn.layout_mode = 1
	_weekly_trial_btn.anchor_left = 0.73
	_weekly_trial_btn.anchor_top = 0.44
	_weekly_trial_btn.anchor_right = 0.96
	_weekly_trial_btn.anchor_bottom = 0.59
	_weekly_trial_btn.add_theme_font_size_override("font_size", 18)
	_weekly_trial_btn.icon = AssetContract.get_svg_icon("ic_star")
	_weekly_trial_btn.expand_icon = true
	_weekly_trial_btn.clip_text = true
	_weekly_trial_btn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	UiThemeHelper.apply_building_button(_weekly_trial_btn, GameEnums.element_color(GameEnums.Element.WIND))
	_weekly_trial_btn.pressed.connect(func() -> void: weekly_trial_requested.emit())
	map_layer.add_child(_weekly_trial_btn)

	# 3. Thanh Tự Đánh & Tự Vượt Ải ngay trong khung Chiến Dịch trên Sảnh
	var camp_vb: VBoxContainer = $MapLayer/CampaignCenterCard/VBox as VBoxContainer
	if camp_vb != null:
		fight_btn.custom_minimum_size.y = 58.0
		var auto_row: HBoxContainer = HBoxContainer.new()
		auto_row.name = "AutoAdvanceRow"
		auto_row.add_theme_constant_override("separation", 8)
		camp_vb.add_child(auto_row)

		_auto_adv_btn = Button.new()
		_auto_adv_btn.custom_minimum_size = Vector2(174.0, 40.0)
		_auto_adv_btn.add_theme_font_size_override("font_size", 16)
		_auto_adv_btn.clip_text = true
		_auto_adv_btn.pressed.connect(_on_toggle_auto_advance)
		auto_row.add_child(_auto_adv_btn)

		_auto_adv_status_lbl = Label.new()
		_auto_adv_status_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_auto_adv_status_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_auto_adv_status_lbl.clip_text = true
		_auto_adv_status_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		_auto_adv_status_lbl.add_theme_font_size_override("font_size", 16)
		_auto_adv_status_lbl.add_theme_color_override("font_color", Color(0.60, 0.96, 0.78, 1.0))
		auto_row.add_child(_auto_adv_status_lbl)

	# 4. Thẻ Hướng Dẫn Tân Thủ (6 bước, tự ẩn sau khi hoàn thành/bỏ qua)
	_tutorial_card = PanelContainer.new()
	_tutorial_card.name = "TutorialOverlayCard"
	_tutorial_card.layout_mode = 1
	_tutorial_card.anchor_left = 0.295
	_tutorial_card.anchor_top = 0.21
	_tutorial_card.anchor_right = 0.705
	_tutorial_card.anchor_bottom = 0.46
	_tutorial_card.add_theme_stylebox_override(
		"panel",
		UiThemeHelper.make_panel_style(Color(0.06, 0.14, 0.22, 0.93), UiThemeHelper.COL_GOLD_BORDER, 14, 2, 10)
	)
	map_layer.add_child(_tutorial_card)

	var tvb: VBoxContainer = VBoxContainer.new()
	tvb.add_theme_constant_override("separation", 4)
	_tutorial_card.add_child(tvb)

	_tut_title_lbl = Label.new()
	UiThemeHelper.apply_heading_font(_tut_title_lbl, 20)
	_tut_title_lbl.add_theme_color_override("font_color", UiThemeHelper.COL_GOLD_BORDER)
	tvb.add_child(_tut_title_lbl)

	_tut_desc_lbl = Label.new()
	_tut_desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tut_desc_lbl.add_theme_font_size_override("font_size", 16)
	_tut_desc_lbl.add_theme_color_override("font_color", UiThemeHelper.COL_PARCHMENT_BG)
	tvb.add_child(_tut_desc_lbl)

	var trow: HBoxContainer = HBoxContainer.new()
	trow.add_theme_constant_override("separation", 8)
	tvb.add_child(trow)

	_tut_action_btn = Button.new()
	_tut_action_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tut_action_btn.custom_minimum_size = Vector2(0.0, 44.0)
	_tut_action_btn.add_theme_font_size_override("font_size", 17)
	UiThemeHelper.apply_teal_cta(_tut_action_btn)
	_tut_action_btn.pressed.connect(_on_tutorial_action_pressed)
	trow.add_child(_tut_action_btn)

	_tut_skip_btn = Button.new()
	_tut_skip_btn.custom_minimum_size = Vector2(104.0, 44.0)
	_tut_skip_btn.text = "Bỏ qua"
	_tut_skip_btn.add_theme_font_size_override("font_size", 16)
	UiThemeHelper.apply_bronze_button(_tut_skip_btn)
	_tut_skip_btn.pressed.connect(func() -> void:
		TutorialSystem.skip_tutorial()
		refresh_ui()
	)
	trow.add_child(_tut_skip_btn)

	# 5. Popup Báo Cáo Tiến Bộ Offline
	_build_offline_report_dialog()


func _refresh_stage4_lobby_widgets() -> void:
	if _world_boss_btn != null:
		if GameState.is_feature_unlocked("world_boss"):
			var wb: Dictionary = WorldBossSystem.get_today_boss()
			var rem: int = WorldBossSystem.get_remaining_attempts()
			_world_boss_btn.text = "TRÙM THẾ GIỚI\n%s • %d lượt" % [str(wb.get("name", "Boss")).split(" ")[0], rem]
			UiThemeHelper.set_red_dot(_world_boss_btn, rem > 0 or WorldBossSystem.has_claimable_milestone(), 18.0, -8.0, 8.0)
		else:
			_world_boss_btn.text = "TRÙM THẾ GIỚI\nKhóa (Vượt Ải 1-10)"
			UiThemeHelper.set_red_dot(_world_boss_btn, false)

	if _weekly_trial_btn != null:
		if GameState.is_feature_unlocked("weekly_trial"):
			var total_w: int = WeeklyTrialSystem.get_stages().size()
			_weekly_trial_btn.text = "THỬ THÁCH TUẦN\n%d/%d ải • Còn %d ngày" % [
				GameState.weekly_trial_cleared_stage, total_w, WeeklyTrialSystem.get_days_left()
			]
			UiThemeHelper.set_red_dot(_weekly_trial_btn, WeeklyTrialSystem.has_playable_stages(), 18.0, -8.0, 8.0)
		else:
			_weekly_trial_btn.text = "THỬ THÁCH TUẦN\nKhóa (Vượt Ải 2-5)"
			UiThemeHelper.set_red_dot(_weekly_trial_btn, false)

	if _auto_adv_btn != null and _auto_adv_status_lbl != null:
		if not GameState.is_feature_unlocked("auto_advance"):
			_auto_adv_btn.text = "Tự Vượt Ải (Ải 1-4)"
			_auto_adv_btn.disabled = true
			UiThemeHelper.apply_bronze_button(_auto_adv_btn)
			_auto_adv_status_lbl.text = "Vượt Ải 1-4 để mở Tự Đánh & Tự Vượt Ải"
		else:
			_auto_adv_btn.disabled = false
			if GameState.auto_advance_enabled:
				_auto_adv_btn.text = "Tự Vượt Ải: BẬT"
				UiThemeHelper.apply_teal_cta(_auto_adv_btn)
				var next_st: StageDefinition = GameState.get_stage_definition(GameState.get_next_campaign_stage_id())
				var code_s: String = next_st.code if next_st != null else str(GameState.highest_stage_id)
				_auto_adv_status_lbl.text = "Đội đang tự công phá Ải %s (online & offline)" % code_s
			else:
				_auto_adv_btn.text = "Tự Vượt Ải: TẮT"
				UiThemeHelper.apply_bronze_button(_auto_adv_btn)
				_auto_adv_status_lbl.text = "Bật để đội tự leo ải khi đủ lực chiến"

	if _tutorial_card != null:
		var t_active: bool = TutorialSystem.is_active()
		_tutorial_card.visible = t_active
		if t_active:
			var info: Dictionary = TutorialSystem.get_current_step_info()
			_tut_title_lbl.text = "%s  (+%sV • +%d Ngọc)" % [
				str(info.get("title", "")),
				UiFormat.compact_short(int(info.get("gold", 0))),
				int(info.get("gems", 0)),
			]
			_tut_desc_lbl.text = str(info.get("description", ""))
			var done: bool = bool(info.get("completed", false))
			_tut_action_btn.text = "NHẬN THƯỞNG BƯỚC NÀY!" if done else str(info.get("action_label", "Đi tới"))
			UiThemeHelper.set_red_dot(_tut_action_btn, done, 14.0, -4.0, 4.0)


func _on_toggle_auto_advance() -> void:
	var next_state: bool = not GameState.auto_advance_enabled
	var res: Dictionary = IdleManager.set_auto_advance_enabled(next_state)
	feedback_label.text = str(res["message"])
	feedback_label.add_theme_color_override("font_color", Color(0.50, 0.96, 0.66, 1.0) if bool(res["ok"]) else UiThemeHelper.COL_DANGER.lightened(0.25))
	if next_state and bool(res["ok"]):
		var adv: Dictionary = IdleManager.try_auto_advance_once()
		if bool(adv.get("advanced", false)):
			feedback_label.text = "Đội vừa tự vượt Ải %s! (+%sV)" % [str(adv["stage_code"]), UiFormat.compact_short(int(adv["gold"]))]
	refresh_ui()


func _on_tutorial_action_pressed() -> void:
	var info: Dictionary = TutorialSystem.get_current_step_info()
	if info.is_empty():
		refresh_ui()
		return
	if bool(info.get("completed", false)):
		var res: Dictionary = TutorialSystem.claim_current_step()
		feedback_label.text = str(res["message"])
		feedback_label.add_theme_color_override("font_color", Color(0.50, 0.96, 0.66, 1.0))
		refresh_ui()
		return
	var target: String = str(info.get("action_target", "campaign"))
	if target == "idle":
		idle_popup.call("open_popup")
	else:
		tutorial_action_requested.emit(target)


func _build_offline_report_dialog() -> void:
	_offline_overlay = Control.new()
	_offline_overlay.name = "OfflineReportOverlay"
	_offline_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_offline_overlay.visible = false
	_offline_overlay.z_index = 115
	add_child(_offline_overlay)

	var dim: ColorRect = ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.03, 0.06, 0.80)
	_offline_overlay.add_child(dim)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_offline_overlay.add_child(center)

	_offline_panel = UiKit.make_panel("parchment", 16)
	_offline_panel.custom_minimum_size = Vector2(560.0, 0.0)
	center.add_child(_offline_panel)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	_offline_panel.add_child(vb)

	var ttl: Label = Label.new()
	ttl.text = "BÁO CÁO TIẾN BỘ OFFLINE"
	ttl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiThemeHelper.apply_heading_font(ttl, 28)
	ttl.add_theme_color_override("font_color", UiThemeHelper.COL_INK_DARK)
	vb.add_child(ttl)

	_offline_msg_lbl = Label.new()
	_offline_msg_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_offline_msg_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_offline_msg_lbl.add_theme_font_size_override("font_size", 18)
	_offline_msg_lbl.add_theme_color_override("font_color", UiThemeHelper.COL_INK_DARK)
	vb.add_child(_offline_msg_lbl)

	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	vb.add_child(row)

	var close_b: Button = UiKit.make_button("Đóng", "secondary", "", Vector2(140.0, 56.0))
	close_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	close_b.pressed.connect(func() -> void: _offline_overlay.visible = false)
	row.add_child(close_b)

	var open_chest_b: Button = UiKit.make_button("Mở Rương Treo Máy", "primary", "", Vector2(200.0, 56.0))
	open_chest_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	open_chest_b.pressed.connect(func() -> void:
		_offline_overlay.visible = false
		idle_popup.call("open_popup")
	)
	row.add_child(open_chest_b)


func _check_offline_progress_on_enter() -> void:
	var rep: Dictionary = IdleManager.process_offline_progress()
	if rep.is_empty():
		return
	var cleared_list: Array = rep.get("stages_cleared", []) as Array
	var dur_txt: String = IdleManager.format_duration(int(rep.get("elapsed_sec", 0)))
	var lines: Array[String] = ["Thời gian vắng mặt: %s" % dur_txt]
	if not cleared_list.is_empty():
		lines.append("Đội đã TỰ VƯỢT %d ải mới: %s → Ải %d!" % [
			cleared_list.size(), ", ".join(cleared_list), int(rep.get("end_stage", 0))
		])
		lines.append("Quà vượt ải đã nhận: +%s Vàng • +%s EXP • +%d Ngọc" % [
			UiFormat.compact_number(int(rep.get("bonus_gold", 0))),
			UiFormat.compact_number(int(rep.get("bonus_exp", 0))),
			int(rep.get("bonus_gems", 0)),
		])
	lines.append("Rương Treo Máy sẵn sàng nhận (theo Ải %d): +%s Vàng • +%s Đá EXP • %d lượt rơi đồ" % [
		maxi(1, int(rep.get("end_stage", 1))),
		UiFormat.compact_number(int(rep.get("idle_gold", 0))),
		UiFormat.compact_number(int(rep.get("idle_exp", 0))),
		int(rep.get("idle_equip_rolls", 0)),
	])
	_offline_msg_lbl.text = "\n".join(lines)
	GameState.pending_offline_report.clear()
	UiThemeHelper.pop_in_popup(_offline_overlay, _offline_panel)
	refresh_ui()
