extends Control

signal campaign_battle_requested(stage_id: int)
signal tower_requested
signal arena_requested
signal summon_requested

@onready var backdrop: FantasyBackdrop = $Backdrop

@onready var tower_btn: Button = $MapLayer/TowerNode
@onready var summon_btn: Button = $MapLayer/SummonNode
@onready var arena_btn: Button = $MapLayer/ArenaNode
@onready var idle_btn: Button = $MapLayer/IdleChestNode

@onready var campaign_panel: PanelContainer = $MapLayer/CampaignCenterCard
@onready var campaign_header: Label = $MapLayer/CampaignCenterCard/VBox/CampaignHeader
@onready var prev_stage_btn: Button = $MapLayer/CampaignCenterCard/VBox/NavRow/PrevStageBtn
@onready var stage_code_label: Label = $MapLayer/CampaignCenterCard/VBox/NavRow/StageCodeLabel
@onready var next_stage_btn: Button = $MapLayer/CampaignCenterCard/VBox/NavRow/NextStageBtn
@onready var stage_info_label: Label = $MapLayer/CampaignCenterCard/VBox/StageInfoLabel
@onready var fight_btn: Button = $MapLayer/CampaignCenterCard/VBox/FightBtn

@onready var right_rail: PanelContainer = $MapLayer/RightRailPanel
@onready var gift_code_btn: Button = $MapLayer/RightRailPanel/VBox/GiftCodeBtn
@onready var save_btn: Button = $MapLayer/RightRailPanel/VBox/SaveRow/SaveBtn
@onready var load_btn: Button = $MapLayer/RightRailPanel/VBox/SaveRow/LoadBtn
@onready var reset_btn: Button = $MapLayer/RightRailPanel/VBox/ResetBtn
@onready var aura_strip_label: Label = $MapLayer/RightRailPanel/VBox/AuraStripLabel
@onready var feedback_label: Label = $MapLayer/RightRailPanel/VBox/FeedbackLabel

@onready var idle_popup: Control = $IdleRewardPopup
@onready var gift_code_popup: Control = $GiftCodePopup

var _idle_refresh_accum: float = 0.0
var _selected_stage_id: int = 1


func _ready() -> void:
	backdrop.set_backdrop("town", "town_lobby")

	UiThemeHelper.apply_building_button(tower_btn, Color(0.28, 0.62, 0.88, 1.0))
	UiThemeHelper.apply_building_button(summon_btn, Color(0.76, 0.42, 0.94, 1.0))
	UiThemeHelper.apply_building_button(arena_btn, Color(0.92, 0.44, 0.24, 1.0))
	UiThemeHelper.apply_building_button(idle_btn, Color(0.96, 0.76, 0.22, 1.0))

	UiThemeHelper.apply_parchment_panel(campaign_panel, 14)
	UiThemeHelper.apply_dark_hud_panel(right_rail, 10)
	UiThemeHelper.apply_teal_cta(fight_btn)
	UiThemeHelper.apply_bronze_button(prev_stage_btn)
	UiThemeHelper.apply_bronze_button(next_stage_btn)
	UiThemeHelper.apply_teal_cta(gift_code_btn)
	UiThemeHelper.apply_bronze_button(save_btn)
	UiThemeHelper.apply_bronze_button(load_btn)
	UiThemeHelper.apply_bronze_button(reset_btn)

	campaign_header.add_theme_color_override("font_color", UiThemeHelper.COL_INK_DARK)
	stage_code_label.add_theme_color_override("font_color", UiThemeHelper.COL_INK_DARK)
	stage_info_label.add_theme_color_override("font_color", UiThemeHelper.COL_INK_MUTED)

	tower_btn.pressed.connect(func() -> void: tower_requested.emit())
	summon_btn.pressed.connect(func() -> void: summon_requested.emit())
	arena_btn.pressed.connect(func() -> void: arena_requested.emit())
	idle_btn.pressed.connect(func() -> void: idle_popup.call("open_popup"))

	prev_stage_btn.pressed.connect(_on_prev_stage_pressed)
	next_stage_btn.pressed.connect(_on_next_stage_pressed)
	fight_btn.pressed.connect(_on_fight_pressed)
	gift_code_btn.pressed.connect(func() -> void: gift_code_popup.call("open_popup"))
	save_btn.pressed.connect(func() -> void: SaveManager.save_game())
	load_btn.pressed.connect(func() -> void: SaveManager.load_game())
	reset_btn.pressed.connect(func() -> void: SaveManager.reset_save())

	GameState.state_loaded.connect(_on_progress_synced)
	GameState.campaign_progress_changed.connect(_on_progress_synced)
	GameState.modes_progress_changed.connect(refresh_ui)
	GameState.heroes_changed.connect(refresh_ui)
	GameState.formation_changed.connect(refresh_ui)
	GameState.resources_changed.connect(refresh_ui)
	GameState.save_feedback.connect(_on_save_feedback)

	_selected_stage_id = GameState.get_next_campaign_stage_id()
	feedback_label.text = "Sẵn sàng."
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

	tower_btn.text = "🏰 THÁP LINH GIỚI\nTầng %d / %d\n(Boss mỗi 5 tầng)" % [
		TowerSystem.get_current_floor(),
		TowerSystem.get_max_floor(),
	]

	summon_btn.text = "✨ ĐÀI TRIỆU HỒI LINH HỒN\nBảo hiểm SSR: %d / 60  •  Tướng: %d / %d" % [
		GameState.pity_counter,
		GameState.owned_heroes.size(),
		GameState.hero_defs.size(),
	]
	var can_pull_any: bool = GameState.summon_tickets >= 1 or GameState.gems >= GachaSystem.get_single_gem_cost()
	UiThemeHelper.set_red_dot(summon_btn, can_pull_any, 20.0, -8.0, 8.0)

	var rank_info: Dictionary = ArenaSystem.get_rank_info(GameState.arena_points)
	arena_btn.text = "⚔ ĐẤU TRƯỜNG AI\nHạng: %s\nĐiểm: %d" % [
		str(rank_info["name"]),
		GameState.arena_points,
	]

	var aura: Dictionary = GameState.get_formation_aura()
	aura_strip_label.text = "Đội %s • %s" % [GameState.formation_preset, str(aura["name"])]

	_refresh_campaign_card(max_selectable)
	_refresh_idle_chest()


func _refresh_campaign_card(max_selectable: int) -> void:
	var stage_def: StageDefinition = GameState.get_stage_definition(_selected_stage_id)
	if stage_def == null:
		stage_info_label.text = "Không có dữ liệu ải."
		fight_btn.disabled = true
		return

	campaign_header.text = "CHIẾN DỊCH (%d/%d) • %s" % [
		GameState.highest_stage_id,
		GameState.get_total_stages(),
		stage_def.chapter_name,
	]
	var cleared: bool = _selected_stage_id <= GameState.highest_stage_id
	stage_code_label.text = "Ải %s: %s %s" % [stage_def.code, stage_def.name, "[✓]" if cleared else "[MỚI]"]

	var enemy_names: Array[String] = []
	for e: Dictionary in stage_def.enemies:
		var edef: HeroDefinition = GameState.get_hero_definition(str(e.get("hero_id", "")))
		if edef != null:
			var bp: String = "[BOSS] " if bool(e.get("is_boss", false)) else ""
			enemy_names.append("%s%s Lv.%d" % [bp, edef.name, int(e.get("level", 1))])

	var reward_txt: String = ""
	if not cleared:
		var tk: String = " | +%d Vé" % stage_def.first_clear_tickets if stage_def.first_clear_tickets > 0 else ""
		reward_txt = "Thưởng lần đầu: +%d Vàng | +%d EXP | +%d Ngọc%s" % [
			stage_def.first_clear_gold, stage_def.first_clear_exp, stage_def.first_clear_gems, tk
		]
	else:
		reward_txt = "Thưởng đánh lại: +%d Vàng | +%d EXP" % [stage_def.repeat_gold, stage_def.repeat_exp]

	stage_info_label.text = "Đội địch (%d): %s\n%s" % [stage_def.enemies.size(), ", ".join(enemy_names), reward_txt]
	prev_stage_btn.disabled = _selected_stage_id <= 1
	next_stage_btn.disabled = _selected_stage_id >= max_selectable
	fight_btn.text = "⚔ CHIẾN ĐẤU ẢI %s" % stage_def.code
	fight_btn.disabled = GameState.get_formation_power() <= 0


func _refresh_idle_chest() -> void:
	var p: Dictionary = IdleManager.preview_rewards()
	var elapsed_str: String = IdleManager.format_duration(int(p["elapsed_sec"]))
	var has_loot: bool = int(p["gold"]) > 0 or int(p["equip_rolls"]) > 0
	idle_btn.icon = GameState.get_ui_icon("idle_chest_open" if has_loot else "idle_chest_closed")
	idle_btn.expand_icon = true
	idle_btn.clip_text = true
	idle_btn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	idle_btn.text = "RƯƠNG TREO MÁY\n%s / 12:00:00\n+%d Vàng | +%d EXP" % [
		elapsed_str,
		int(p["gold"]),
		int(p["exp_stone"]),
	]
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
	var col: Color = Color(0.50, 0.96, 0.66, 1.0) if ok else Color(0.98, 0.45, 0.45, 1.0)
	feedback_label.add_theme_color_override("font_color", col)
