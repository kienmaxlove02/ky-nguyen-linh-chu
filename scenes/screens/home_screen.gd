extends Control

signal campaign_battle_requested(stage_id: int)
signal tower_requested
signal arena_requested

@onready var banner_panel: PanelContainer = $Scroll/VBox/BannerPanel
@onready var subtitle_label: Label = $Scroll/VBox/BannerPanel/BannerVBox/SubtitleLabel

@onready var campaign_panel: PanelContainer = $Scroll/VBox/CampaignPanel
@onready var campaign_header: Label = $Scroll/VBox/CampaignPanel/VBox/CampaignHeader
@onready var stage_info_label: Label = $Scroll/VBox/CampaignPanel/VBox/StageInfoLabel
@onready var prev_stage_btn: Button = $Scroll/VBox/CampaignPanel/VBox/NavRow/PrevStageBtn
@onready var stage_code_label: Label = $Scroll/VBox/CampaignPanel/VBox/NavRow/StageCodeLabel
@onready var next_stage_btn: Button = $Scroll/VBox/CampaignPanel/VBox/NavRow/NextStageBtn
@onready var fight_btn: Button = $Scroll/VBox/CampaignPanel/VBox/FightBtn

@onready var idle_panel: PanelContainer = $Scroll/VBox/IdlePreviewPanel
@onready var idle_info_label: Label = $Scroll/VBox/IdlePreviewPanel/VBox/IdleInfoLabel
@onready var open_idle_btn: Button = $Scroll/VBox/IdlePreviewPanel/VBox/ActionRow/OpenIdleBtn
@onready var open_gift_code_btn: Button = $Scroll/VBox/IdlePreviewPanel/VBox/ActionRow/OpenGiftCodeBtn

@onready var tower_panel: PanelContainer = $Scroll/VBox/ModesGrid/TowerPanel
@onready var tower_info_label: Label = $Scroll/VBox/ModesGrid/TowerPanel/VBox/TowerInfoLabel
@onready var open_tower_btn: Button = $Scroll/VBox/ModesGrid/TowerPanel/VBox/OpenTowerBtn
@onready var arena_panel: PanelContainer = $Scroll/VBox/ModesGrid/ArenaPanel
@onready var arena_info_label: Label = $Scroll/VBox/ModesGrid/ArenaPanel/VBox/ArenaInfoLabel
@onready var open_arena_btn: Button = $Scroll/VBox/ModesGrid/ArenaPanel/VBox/OpenArenaBtn

@onready var team_panel: PanelContainer = $Scroll/VBox/TeamSummaryPanel
@onready var formation_summary_label: Label = $Scroll/VBox/TeamSummaryPanel/VBox/FormationSummaryLabel

@onready var save_btn: Button = $Scroll/VBox/SaveTestPanel/VBox/ButtonRow/SaveBtn
@onready var load_btn: Button = $Scroll/VBox/SaveTestPanel/VBox/ButtonRow/LoadBtn
@onready var reset_btn: Button = $Scroll/VBox/SaveTestPanel/VBox/ButtonRow/ResetBtn
@onready var feedback_label: Label = $Scroll/VBox/SaveTestPanel/VBox/FeedbackLabel

@onready var idle_popup: Control = $IdleRewardPopup
@onready var gift_code_popup: Control = $GiftCodePopup

var _idle_refresh_accum: float = 0.0
var _selected_stage_id: int = 1


func _ready() -> void:
	UiThemeHelper.apply_dark_hud_panel(banner_panel, 12)
	UiThemeHelper.apply_parchment_panel(campaign_panel, 14)
	UiThemeHelper.apply_parchment_panel(idle_panel, 12)
	UiThemeHelper.apply_dark_hud_panel(tower_panel, 10)
	UiThemeHelper.apply_dark_hud_panel(arena_panel, 10)
	UiThemeHelper.apply_parchment_card(team_panel, 12)

	UiThemeHelper.apply_teal_cta(fight_btn)
	UiThemeHelper.apply_teal_cta(open_idle_btn)
	UiThemeHelper.apply_bronze_button(open_gift_code_btn)
	UiThemeHelper.apply_bronze_button(open_tower_btn)
	UiThemeHelper.apply_bronze_button(open_arena_btn)
	UiThemeHelper.apply_bronze_button(prev_stage_btn)
	UiThemeHelper.apply_bronze_button(next_stage_btn)
	UiThemeHelper.apply_bronze_button(save_btn)
	UiThemeHelper.apply_bronze_button(load_btn)
	UiThemeHelper.apply_bronze_button(reset_btn)

	campaign_header.add_theme_color_override("font_color", UiThemeHelper.COL_INK_DARK)
	stage_code_label.add_theme_color_override("font_color", UiThemeHelper.COL_INK_DARK)
	stage_info_label.add_theme_color_override("font_color", UiThemeHelper.COL_INK_MUTED)
	idle_info_label.add_theme_color_override("font_color", UiThemeHelper.COL_INK_DARK)
	formation_summary_label.add_theme_color_override("font_color", UiThemeHelper.COL_INK_DARK)

	prev_stage_btn.pressed.connect(_on_prev_stage_pressed)
	next_stage_btn.pressed.connect(_on_next_stage_pressed)
	fight_btn.pressed.connect(_on_fight_pressed)
	open_idle_btn.pressed.connect(func() -> void: idle_popup.call("open_popup"))
	open_gift_code_btn.pressed.connect(func() -> void: gift_code_popup.call("open_popup"))
	open_tower_btn.pressed.connect(func() -> void: tower_requested.emit())
	open_arena_btn.pressed.connect(func() -> void: arena_requested.emit())

	save_btn.pressed.connect(func() -> void: SaveManager.save_game())
	load_btn.pressed.connect(func() -> void: SaveManager.load_game())
	reset_btn.pressed.connect(func() -> void: SaveManager.reset_save())

	GameState.state_loaded.connect(_on_progress_synced)
	GameState.campaign_progress_changed.connect(_on_progress_synced)
	GameState.modes_progress_changed.connect(refresh_ui)
	GameState.heroes_changed.connect(refresh_ui)
	GameState.formation_changed.connect(refresh_ui)
	GameState.save_feedback.connect(_on_save_feedback)

	_selected_stage_id = GameState.get_next_campaign_stage_id()
	feedback_label.text = "Hồ sơ lưu tự động: user://save_data.json"
	refresh_ui()


func _process(delta: float) -> void:
	_idle_refresh_accum += delta
	if _idle_refresh_accum >= 1.0:
		_idle_refresh_accum = 0.0
		_refresh_idle_preview()


func _on_progress_synced() -> void:
	_selected_stage_id = GameState.get_next_campaign_stage_id()
	refresh_ui()


func refresh_ui() -> void:
	var total_stages: int = GameState.get_total_stages()
	var max_selectable: int = GameState.get_next_campaign_stage_id()
	_selected_stage_id = clampi(_selected_stage_id, 1, maxi(1, max_selectable))

	var aura: Dictionary = GameState.get_formation_aura()
	subtitle_label.text = (
		"Linh Chủ: %s  •  Chiến Dịch: %d/%d  •  Tướng: %d/%d\n"
		+ "Đội hình %s • %s"
	) % [
		GameState.player_name,
		GameState.highest_stage_id,
		total_stages,
		GameState.owned_heroes.size(),
		GameState.hero_defs.size(),
		GameState.formation_preset,
		str(aura["name"]),
	]

	_refresh_campaign_panel(max_selectable)

	var rank_info: Dictionary = ArenaSystem.get_rank_info(GameState.arena_points)
	tower_info_label.text = "Tầng hiện tại: %d / %d" % [TowerSystem.get_current_floor(), TowerSystem.get_max_floor()]
	arena_info_label.text = "[%s] • %d điểm" % [str(rank_info["name"]), GameState.arena_points]

	var lines: Array[String] = []
	for slot_idx: int in range(GameState.FORMATION_SIZE):
		var is_front: bool = FormationSynergy.is_front_slot(slot_idx, GameState.formation_preset)
		var row_name: String = "Trước" if is_front else "Sau"
		var hid: String = GameState.formation[slot_idx]
		if hid.is_empty() or not GameState.has_hero(hid):
			lines.append("Ô %d (%s): [Trống]" % [slot_idx + 1, row_name])
		else:
			var def: HeroDefinition = GameState.get_hero_definition(hid)
			var inst: HeroInstance = GameState.get_hero_instance(hid)
			var stats: StatCalculator.HeroStats = GameState.get_hero_stats(hid)
			lines.append(
				"Ô %d (%s): %s [%s %s] %s Lv.%d — LC: %d"
				% [
					slot_idx + 1,
					row_name,
					def.name,
					GameEnums.element_to_vi(def.element),
					GameEnums.class_badge(def.hero_class),
					"★".repeat(inst.star),
					inst.level,
					stats.power,
				]
			)
	formation_summary_label.text = "\n".join(lines)
	_refresh_idle_preview()


func _refresh_campaign_panel(max_selectable: int) -> void:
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
	stage_code_label.text = "Ải %s %s" % [stage_def.code, "[ĐÃ VƯỢT]" if cleared else "[MỚI]"]

	var enemy_names: Array[String] = []
	for e: Dictionary in stage_def.enemies:
		var edef: HeroDefinition = GameState.get_hero_definition(str(e.get("hero_id", "")))
		if edef != null:
			var bp: String = "[BOSS] " if bool(e.get("is_boss", false)) else ""
			enemy_names.append("%s%s (%s Lv.%d)" % [bp, edef.name, GameEnums.element_to_vi(edef.element), int(e.get("level", 1))])

	var reward_line: String = ""
	if not cleared:
		var tkt: String = " | +%d Vé" % stage_def.first_clear_tickets if stage_def.first_clear_tickets > 0 else ""
		reward_line = "Thưởng vượt lần đầu: +%d Vàng | +%d EXP | +%d Ngọc%s" % [
			stage_def.first_clear_gold,
			stage_def.first_clear_exp,
			stage_def.first_clear_gems,
			tkt,
		]
	else:
		reward_line = "Thưởng đánh lại: +%d Vàng | +%d EXP" % [stage_def.repeat_gold, stage_def.repeat_exp]

	stage_info_label.text = "%s\nĐịch (%d): %s\n%s" % [
		stage_def.name,
		stage_def.enemies.size(),
		", ".join(enemy_names),
		reward_line,
	]

	prev_stage_btn.disabled = _selected_stage_id <= 1
	next_stage_btn.disabled = _selected_stage_id >= max_selectable
	fight_btn.text = "CHIẾN ĐẤU ẢI %s (Xếp Đội Hình)" % stage_def.code
	fight_btn.disabled = GameState.get_formation_power() <= 0


func _refresh_idle_preview() -> void:
	var preview: Dictionary = IdleManager.preview_rewards()
	var elapsed_str: String = IdleManager.format_duration(int(preview["elapsed_sec"]))
	var max_str: String = IdleManager.format_duration(int(preview["max_sec"]))
	var gold_waiting: int = int(preview["gold"])
	open_idle_btn.text = "Rương Treo Máy (!)" if gold_waiting > 0 else "Rương Treo Máy"
	idle_info_label.text = (
		"Tích lũy theo Ải %d: %s / %s  (+%d Vàng/phút | +%d EXP/phút)\n"
		+ "Đang chờ nhận: %d Vàng | %d Đá EXP | %d lượt rơi đồ"
	) % [
		int(preview["stage_id"]),
		elapsed_str,
		max_str,
		int(preview["gold_per_min"]),
		int(preview["exp_per_min"]),
		gold_waiting,
		int(preview["exp_stone"]),
		int(preview["equip_rolls"]),
	]


func _on_prev_stage_pressed() -> void:
	_selected_stage_id = maxi(1, _selected_stage_id - 1)
	_refresh_campaign_panel(GameState.get_next_campaign_stage_id())


func _on_next_stage_pressed() -> void:
	_selected_stage_id = mini(GameState.get_next_campaign_stage_id(), _selected_stage_id + 1)
	_refresh_campaign_panel(GameState.get_next_campaign_stage_id())


func _on_fight_pressed() -> void:
	campaign_battle_requested.emit(_selected_stage_id)


func _on_save_feedback(message: String, ok: bool) -> void:
	feedback_label.text = "Trạng thái: %s" % message
	var col: Color = Color(0.45, 0.92, 0.60, 1.0) if ok else Color(0.96, 0.42, 0.42, 1.0)
	feedback_label.add_theme_color_override("font_color", col)
