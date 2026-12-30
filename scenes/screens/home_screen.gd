extends Control

signal campaign_battle_requested(stage_id: int)
signal tower_requested
signal arena_requested
signal summon_requested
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
var _selected_stage_id: int = 1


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

	_selected_stage_id = GameState.get_next_campaign_stage_id()
	feedback_label.text = ""
	refresh_ui()


func _process(delta: float) -> void:
	_idle_refresh_accum += delta
	if _idle_refresh_accum >= 1.0:
		_idle_refresh_accum = 0.0
		_refresh_idle_chest()


func _on_progress_synced() -> void:
	_selected_stage_id = GameState.get_next_campaign_stage_id()
	refresh_ui()


func refresh_ui() -> void:
	var max_selectable: int = GameState.get_next_campaign_stage_id()
	_selected_stage_id = clampi(_selected_stage_id, 1, maxi(1, max_selectable))

	tower_btn.text = "THÁP LINH GIỚI\nTầng %d / %d" % [
		TowerSystem.get_current_floor(),
		TowerSystem.get_max_floor(),
	]

	var pity_limit: int = GachaSystem.get_pity_limit()
	summon_btn.text = "ĐÀI TRIỆU HỒI\nSSR %d/%d • %d/%d" % [
		GameState.pity_counter,
		pity_limit,
		GameState.owned_heroes.size(),
		GameState.hero_defs.size(),
	]
	var can_pull_any: bool = GameState.summon_tickets >= 1 or GameState.gems >= GachaSystem.get_single_gem_cost()
	UiThemeHelper.set_red_dot(summon_btn, can_pull_any, 20.0, -8.0, 8.0)

	var rank_info: Dictionary = ArenaSystem.get_rank_info(GameState.arena_points)
	var season_info: Dictionary = ArenaSystem.get_season_info()
	arena_btn.text = "ĐẤU TRƯỜNG\n%s • %d lượt" % [
		str(rank_info["name"]),
		ArenaSystem.get_remaining_attempts(),
	]
	UiThemeHelper.set_red_dot(arena_btn, bool(season_info["can_claim"]), 20.0, -8.0, 8.0)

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
		UiFormat.compact_number(int(p["gold"])),
		UiFormat.compact_number(int(p["exp_stone"])),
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
