extends Control

signal battle_closed
signal battle_shortcut_requested(tab_name: String)

const UNIT_VIEW_SCENE: PackedScene = preload("res://scenes/components/battle_unit_view.tscn")

static var _battle_seq: int = 0

var _speed_mult: float = 1.0
var _is_paused: bool = false
var _manual_summoner_triggered: bool = false
var _waiting_manual_summoner: bool = false
var _playback_token: int = 0
var _current_battle_id: String = ""
var _outcome_committed: bool = false
var _committed_reward_text: String = ""
var _committed_reward_items: Array[Dictionary] = []
var _committed_can_next: bool = false
var _committed_can_retry: bool = true
var _surrender_overlay: Control = null
var _surrender_panel: PanelContainer = null
var _pause_overlay: Control = null
var _pause_panel: PanelContainer = null
var _team_strip_widgets: Dictionary = {} # unit_id -> {card, hp_bar, rage_bar, port}
var _shake_tween: Tween = null
var _zoom_tween: Tween = null
var _flash_tween: Tween = null
var _dimmer_tween: Tween = null
var _cutin_tween: Tween = null
var _hero_cutin_tween: Tween = null
var _banner_tween: Tween = null
var _skill_tweens: Array[Tween] = []
var _result_tweens: Array[Tween] = []
var _result_shown: bool = false
var _arena_origin_x: float = 0.0
var _arena_origin_captured: bool = false
var _battle_result: Dictionary = {}
var _unit_views: Dictionary = {} # unit_id -> Control (BattleUnitView)
var _unit_meta: Dictionary = {} # unit_id -> {hero_id, name, element, hero_class, rarity, team, target_type, effect_type}
var _log_lines: Array[String] = []
var _current_stage_id: int = 1
var _custom_config: Dictionary = {}
var _is_campaign: bool = true

@onready var backdrop: FantasyBackdrop = $Backdrop
@onready var header_panel: PanelContainer = $MainVBox/HeaderPanel
@onready var summoner_portrait: TextureRect = $MainVBox/HeaderPanel/HeaderRow/SummonerPortrait
@onready var summoner_label: Label = $MainVBox/HeaderPanel/HeaderRow/SummonerBox/SummonerLabel
@onready var summoner_bar: ProgressBar = $MainVBox/HeaderPanel/HeaderRow/SummonerBox/SummonerRageBar
@onready var summoner_cast_btn: Button = $MainVBox/HeaderPanel/HeaderRow/SummonerCastBtn
@onready var summoner_auto_btn: Button = $MainVBox/HeaderPanel/HeaderRow/SummonerAutoBtn
@onready var title_label: Label = $MainVBox/HeaderPanel/HeaderRow/CenterBox/TitleLabel
@onready var round_label: Label = $MainVBox/HeaderPanel/HeaderRow/CenterBox/RoundLabel
@onready var elem_help_btn: Button = $MainVBox/HeaderPanel/HeaderRow/ElemHelpBtn
@onready var audio_btn: Button = $MainVBox/HeaderPanel/HeaderRow/AudioBtn
@onready var speed_btn: Button = $MainVBox/HeaderPanel/HeaderRow/SpeedBtn
@onready var pause_btn: Button = $MainVBox/HeaderPanel/HeaderRow/PauseBtn
@onready var skip_btn: Button = $MainVBox/HeaderPanel/HeaderRow/SkipBtn
@onready var retreat_btn: Button = $MainVBox/HeaderPanel/HeaderRow/RetreatBtn

@onready var arena_area: HBoxContainer = $MainVBox/ArenaArea
@onready var player_back_col: VBoxContainer = $MainVBox/ArenaArea/PlayerBackCol
@onready var player_front_col: VBoxContainer = $MainVBox/ArenaArea/PlayerFrontCol
@onready var center_banner: PanelContainer = $CenterBanner
@onready var skill_banner_label: Label = $CenterBanner/SkillBannerLabel
@onready var impact_flash: ColorRect = $ImpactFlash
@onready var enemy_front_col: VBoxContainer = $MainVBox/ArenaArea/EnemyFrontCol
@onready var enemy_back_col: VBoxContainer = $MainVBox/ArenaArea/EnemyBackCol

@onready var bottom_bar: PanelContainer = $MainVBox/BottomBar
@onready var team_strip_row: HBoxContainer = $MainVBox/BottomBar/Row/TeamStripRow
@onready var aura_badge_label: Label = $MainVBox/BottomBar/Row/MetaCol/AuraBadgeLabel
@onready var log_label: Label = $MainVBox/BottomBar/Row/MetaCol/LogLabel
@onready var skill_dimmer: ColorRect = $SkillDimmer
@onready var vfx_layer: BattleVfxLayer = $VfxLayer

@onready var hero_cast_cut_in: Control = $HeroCastCutIn
@onready var hero_cast_band: PanelContainer = $HeroCastCutIn/Band
@onready var hero_cast_portrait: TextureRect = $HeroCastCutIn/Band/Row/CastPortrait
@onready var hero_cast_hero_title: Label = $HeroCastCutIn/Band/Row/TextCol/HeroTitle
@onready var hero_cast_skill_title: Label = $HeroCastCutIn/Band/Row/TextCol/SkillTitle

@onready var elem_help_popup: PanelContainer = $ElemHelpPopup
@onready var summoner_cut_in: Control = $SummonerCutIn
@onready var cut_in_tex: TextureRect = $SummonerCutIn/CutInTex
@onready var cut_in_label: Label = $SummonerCutIn/CutInLabel

@onready var result_overlay: Control = $ResultOverlay
@onready var result_panel: PanelContainer = $ResultOverlay/Center/Panel
@onready var result_title: Label = $ResultOverlay/Center/Panel/VBox/ResultTitle
@onready var result_detail: Label = $ResultOverlay/Center/Panel/VBox/ResultDetail
@onready var reward_panel: PanelContainer = $ResultOverlay/Center/Panel/VBox/RewardPanel
@onready var reward_label: Label = $ResultOverlay/Center/Panel/VBox/RewardPanel/RewardVBox/RewardLabel
@onready var reward_cards_row: HBoxContainer = $ResultOverlay/Center/Panel/VBox/RewardPanel/RewardVBox/RewardCardsRow
@onready var defeat_shortcut_row: HBoxContainer = $ResultOverlay/Center/Panel/VBox/DefeatShortcutRow
@onready var go_heroes_btn: Button = $ResultOverlay/Center/Panel/VBox/DefeatShortcutRow/GoHeroesBtn
@onready var go_formation_btn: Button = $ResultOverlay/Center/Panel/VBox/DefeatShortcutRow/GoFormationBtn
@onready var stats_toggle_btn: Button = $ResultOverlay/Center/Panel/VBox/StatsToggleBtn
@onready var damage_stats_panel: PanelContainer = $ResultOverlay/Center/Panel/VBox/DamageStatsPanel
@onready var damage_stats_vbox: VBoxContainer = $ResultOverlay/Center/Panel/VBox/DamageStatsPanel/StatsVBox
@onready var next_btn: Button = $ResultOverlay/Center/Panel/VBox/BtnRow/NextBtn
@onready var retry_btn: Button = $ResultOverlay/Center/Panel/VBox/BtnRow/RetryBtn
@onready var home_btn: Button = $ResultOverlay/Center/Panel/VBox/BtnRow/HomeBtn


func _ready() -> void:
	backdrop.set_backdrop("battle", "battle_arena")
	summoner_portrait.texture = GameState.get_hero_portrait_texture("summoner_main")
	cut_in_tex.texture = GameState.get_hero_portrait_texture("summoner_ult_cutin")
	summoner_cut_in.visible = false
	hero_cast_cut_in.visible = false
	skill_dimmer.visible = false

	# Phân tầng z_index: thường (0) < SkillDimmer (25) < tướng tung chiêu/lao tới (40) < HUD (55) < VFX (60) < Số sát thương (62) < Flash/Banner (64-66) < CutIn (70+) < Result (90)
	skill_dimmer.z_index = 25
	header_panel.z_index = 55
	bottom_bar.z_index = 55
	vfx_layer.z_index = 60
	impact_flash.z_index = 64
	center_banner.z_index = 66
	hero_cast_cut_in.z_index = 70
	elem_help_popup.z_index = 75
	summoner_cut_in.z_index = 80
	result_overlay.z_index = 90

	UiThemeHelper.apply_dark_hud_panel(header_panel, 8)
	UiThemeHelper.apply_dark_hud_panel(bottom_bar, 6)
	UiThemeHelper.apply_dark_hud_panel(center_banner, 8)
	UiThemeHelper.apply_dark_hud_panel(elem_help_popup, 12)
	UiThemeHelper.apply_bronze_button(elem_help_btn)
	UiThemeHelper.apply_bronze_button(audio_btn)
	UiThemeHelper.apply_bronze_button(speed_btn)
	UiThemeHelper.apply_bronze_button(pause_btn)
	UiThemeHelper.apply_bronze_button(skip_btn)
	UiThemeHelper.apply_danger_button(retreat_btn)
	UiThemeHelper.apply_bronze_button(summoner_cast_btn)
	UiThemeHelper.apply_bronze_button(summoner_auto_btn)
	summoner_cast_btn.disabled = true

	UiThemeHelper.apply_parchment_panel(result_panel, 16)
	UiThemeHelper.apply_dark_hud_panel(reward_panel, 10)
	UiThemeHelper.apply_dark_hud_panel(damage_stats_panel, 10)
	UiThemeHelper.apply_heading_font(result_title, 36)
	UiThemeHelper.apply_heading_font(hero_cast_skill_title, 34)
	UiThemeHelper.apply_heading_font(cut_in_label, 34)
	UiThemeHelper.apply_teal_cta(next_btn)
	UiThemeHelper.apply_bronze_button(retry_btn)
	UiThemeHelper.apply_bronze_button(home_btn)
	UiThemeHelper.apply_bronze_button(stats_toggle_btn)
	go_heroes_btn.icon = AssetContract.get_svg_icon("ic_heroes")
	go_heroes_btn.expand_icon = true
	go_formation_btn.icon = AssetContract.get_svg_icon("ic_formation")
	go_formation_btn.expand_icon = true
	UiThemeHelper.apply_bronze_button(go_heroes_btn)
	UiThemeHelper.apply_bronze_button(go_formation_btn)

	result_detail.add_theme_color_override("font_color", UiThemeHelper.COL_INK_DARK)

	var s_bg: StyleBoxFlat = StyleBoxFlat.new()
	s_bg.bg_color = Color(0.08, 0.06, 0.05, 1.0)
	s_bg.set_corner_radius_all(4)
	var s_fill: StyleBoxFlat = StyleBoxFlat.new()
	s_fill.bg_color = Color(0.98, 0.80, 0.24, 1.0)
	s_fill.set_corner_radius_all(4)
	summoner_bar.add_theme_stylebox_override("background", s_bg)
	summoner_bar.add_theme_stylebox_override("fill", s_fill)

	elem_help_btn.pressed.connect(func() -> void: elem_help_popup.visible = not elem_help_popup.visible)
	audio_btn.pressed.connect(func() -> void: AudioManager.toggle_mute())
	AudioManager.settings_changed.connect(_sync_battle_audio_btn)
	_sync_battle_audio_btn()
	speed_btn.pressed.connect(_on_speed_pressed)
	pause_btn.pressed.connect(_toggle_pause)
	summoner_auto_btn.pressed.connect(_on_summoner_auto_toggled)
	summoner_cast_btn.pressed.connect(_on_summoner_cast_pressed)
	stats_toggle_btn.pressed.connect(_on_stats_toggle_pressed)
	skip_btn.pressed.connect(_on_skip_pressed)
	retreat_btn.text = "Đầu Hàng"
	retreat_btn.pressed.connect(_on_retreat_pressed)
	next_btn.pressed.connect(_on_next_pressed)
	retry_btn.pressed.connect(_on_retry_pressed)
	home_btn.pressed.connect(_on_home_pressed)
	_build_surrender_dialog()
	_build_pause_dialog()
	go_heroes_btn.pressed.connect(func() -> void:
		_playback_token += 1
		_clear_overlays_and_vfx()
		battle_shortcut_requested.emit("heroes")
	)
	go_formation_btn.pressed.connect(func() -> void:
		_playback_token += 1
		_clear_overlays_and_vfx()
		battle_shortcut_requested.emit("formation")
	)
	# Thêm 2 nút tắt Kho Đồ & Triệu Hồi vào hàng gợi ý thua trận
	for extra: Dictionary in [
		{"name": "GoInventoryBtn", "text": "Kho Đồ", "tab": "inventory"},
		{"name": "GoSummonBtn", "text": "Triệu Hồi", "tab": "summon"},
	]:
		if defeat_shortcut_row.get_node_or_null(str(extra["name"])) == null:
			var eb: Button = Button.new()
			eb.name = str(extra["name"])
			eb.custom_minimum_size = Vector2(0, 44)
			eb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			eb.text = str(extra["text"])
			eb.add_theme_font_size_override("font_size", 15)
			UiThemeHelper.apply_bronze_button(eb)
			var tab_copy: String = str(extra["tab"])
			eb.pressed.connect(func() -> void:
				_playback_token += 1
				_clear_overlays_and_vfx()
				battle_shortcut_requested.emit(tab_copy)
			)
			defeat_shortcut_row.add_child(eb)
	result_overlay.visible = false
	elem_help_popup.visible = false
	var saved_spd: int = AudioManager.battle_speed_idx
	_speed_mult = 3.0 if saved_spd >= 2 else (2.0 if saved_spd == 1 else 1.0)
	_update_speed_button()
	_sync_summoner_auto_btn()
	call_deferred("_capture_arena_origin")


func _capture_arena_origin() -> void:
	if arena_area != null:
		_arena_origin_x = arena_area.position.x
		_arena_origin_captured = true


func _exit_tree() -> void:
	if AudioManager != null and AudioManager.settings_changed.is_connected(_sync_battle_audio_btn):
		AudioManager.settings_changed.disconnect(_sync_battle_audio_btn)


func _sync_battle_audio_btn() -> void:
	if audio_btn != null and is_instance_valid(audio_btn):
		audio_btn.text = ""
		audio_btn.icon = AssetContract.get_svg_icon("ic_sound_off" if AudioManager.muted else "ic_sound_on")
		audio_btn.expand_icon = true
		audio_btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sync_summoner_auto_btn()


func _sync_summoner_auto_btn() -> void:
	if summoner_auto_btn == null or not is_instance_valid(summoner_auto_btn):
		return
	var is_auto: bool = AudioManager.auto_summoner_skill
	summoner_auto_btn.text = "Auto: BẬT" if is_auto else "Auto: TẮT"
	if is_auto:
		UiThemeHelper.apply_teal_cta(summoner_auto_btn)
	else:
		UiThemeHelper.apply_bronze_button(summoner_auto_btn)


func _on_summoner_auto_toggled() -> void:
	AudioManager.set_auto_summoner_skill(not AudioManager.auto_summoner_skill)
	if AudioManager.auto_summoner_skill and _waiting_manual_summoner:
		_manual_summoner_triggered = true


func _on_summoner_cast_pressed() -> void:
	if _waiting_manual_summoner:
		_manual_summoner_triggered = true


func _on_stats_toggle_pressed() -> void:
	damage_stats_panel.visible = not damage_stats_panel.visible
	stats_toggle_btn.text = "Ẩn Thống Kê Sát Thương" if damage_stats_panel.visible else "Xem Thống Kê Sát Thương"


func _play_class_attack_sfx(hc: GameEnums.HeroClass) -> void:
	match hc:
		GameEnums.HeroClass.WARRIOR, GameEnums.HeroClass.ASSASSIN:
			AudioManager.play_sfx("sfx_slash")
		GameEnums.HeroClass.ARCHER:
			AudioManager.play_sfx("sfx_arrow")
		_:
			AudioManager.play_sfx("sfx_magic")


func start_campaign_stage(stage_id: int) -> void:
	_is_campaign = true
	_current_stage_id = stage_id
	_custom_config.clear()

	var stage_def: StageDefinition = GameState.get_stage_definition(stage_id)
	if stage_def == null:
		battle_closed.emit()
		return

	var player_units: Array[BattleUnit] = BattleEngine.build_player_units_from_state()
	var enemy_units: Array[BattleUnit] = BattleEngine.build_enemy_units_from_stage(stage_def)
	_run_and_play("Ải %s: %s" % [stage_def.code, stage_def.name], player_units, enemy_units)


func start_custom_battle(config: Dictionary) -> void:
	_is_campaign = false
	_custom_config = config
	var header_text: String = str(config.get("title", "Chiến Đấu"))
	var p_units: Array[BattleUnit] = []
	for u: Variant in config.get("player_units", []):
		if u is BattleUnit:
			p_units.append(u)
	var e_units: Array[BattleUnit] = []
	for u: Variant in config.get("enemy_units", []):
		if u is BattleUnit:
			e_units.append(u)
	_run_and_play(header_text, p_units, e_units)


func _clear_overlays_and_vfx() -> void:
	if vfx_layer != null:
		vfx_layer.clear_all()
	for tw: Tween in _skill_tweens:
		if tw != null and tw.is_valid():
			tw.kill()
	_skill_tweens.clear()
	for rtw: Tween in _result_tweens:
		if rtw != null and rtw.is_valid():
			rtw.kill()
	_result_tweens.clear()
	if _banner_tween != null and _banner_tween.is_valid():
		_banner_tween.kill()
		_banner_tween = null
	if _shake_tween != null and _shake_tween.is_valid():
		_shake_tween.kill()
		_shake_tween = null
	if _zoom_tween != null and _zoom_tween.is_valid():
		_zoom_tween.kill()
		_zoom_tween = null
	if _flash_tween != null and _flash_tween.is_valid():
		_flash_tween.kill()
		_flash_tween = null
	if impact_flash != null:
		impact_flash.visible = false
	if arena_area != null:
		arena_area.scale = Vector2.ONE
		if _arena_origin_captured:
			arena_area.position.x = _arena_origin_x
	if _dimmer_tween != null and _dimmer_tween.is_valid():
		_dimmer_tween.kill()
		_dimmer_tween = null
	if skill_dimmer != null:
		skill_dimmer.visible = false
		skill_dimmer.modulate.a = 0.0
	if _cutin_tween != null and _cutin_tween.is_valid():
		_cutin_tween.kill()
		_cutin_tween = null
	if _hero_cutin_tween != null and _hero_cutin_tween.is_valid():
		_hero_cutin_tween.kill()
		_hero_cutin_tween = null
	summoner_cut_in.visible = false
	hero_cast_cut_in.visible = false
	hero_cast_cut_in.position.x = 0.0
	for uid: Variant in _unit_views.keys():
		var view: Control = _unit_views[uid] as Control
		if view != null and is_instance_valid(view):
			view.call("set_active_turn", false)
			view.call("reset_action_state")


func _set_skill_dimmer(active: bool, speed_mult: float) -> void:
	if skill_dimmer == null or not is_inside_tree():
		return
	if _dimmer_tween != null and _dimmer_tween.is_valid():
		_dimmer_tween.kill()
	var dur: float = 0.12 / maxf(1.0, speed_mult)
	if active:
		skill_dimmer.visible = true
		_dimmer_tween = create_tween()
		_dimmer_tween.tween_property(skill_dimmer, "modulate:a", 1.0, dur)
	else:
		_dimmer_tween = create_tween()
		_dimmer_tween.tween_property(skill_dimmer, "modulate:a", 0.0, dur)
		_dimmer_tween.tween_callback(func() -> void: skill_dimmer.visible = false)


func _run_and_play(header_text: String, player_units: Array[BattleUnit], enemy_units: Array[BattleUnit]) -> void:
	_playback_token += 1
	var my_token: int = _playback_token
	_result_shown = false

	_clear_overlays_and_vfx()
	result_overlay.visible = false
	elem_help_popup.visible = false
	skip_btn.disabled = false
	next_btn.disabled = false
	retry_btn.disabled = false
	home_btn.disabled = false
	go_heroes_btn.disabled = false
	go_formation_btn.disabled = false
	_log_lines.clear()
	log_label.text = "Đang vào trận..."
	title_label.text = header_text
	var max_r_override: int = int(_custom_config.get("max_rounds", 0)) if not _is_campaign else 0
	var is_wb: bool = bool(_custom_config.get("world_boss_mode", false)) if not _is_campaign else false
	var eff_max_r: int = max_r_override if max_r_override > 0 else BattleEngine.MAX_ROUNDS
	round_label.text = "Hiệp 1 / %d" % eff_max_r
	center_banner.visible = true
	center_banner.modulate.a = 1.0
	center_banner.scale = Vector2.ONE
	skill_banner_label.text = "GIAO CHIẾN"
	_is_paused = false
	_waiting_manual_summoner = false
	_manual_summoner_triggered = false
	if _pause_overlay != null:
		_pause_overlay.visible = false
	summoner_cast_btn.disabled = true
	summoner_cast_btn.text = "Hiệu Triệu"
	UiThemeHelper.apply_bronze_button(summoner_cast_btn)
	summoner_bar.max_value = 100.0
	summoner_bar.value = 0.0
	summoner_label.text = "Linh Chủ: 0/100"
	var aura: Dictionary = GameState.get_formation_aura()
	var mod_badge: String = str(_custom_config.get("modifier_badge", "")) if not _is_campaign else ""
	aura_badge_label.text = mod_badge if not mod_badge.is_empty() else ("Cộng hưởng: %s" % str(aura["name"]))

	var engine: BattleEngine = BattleEngine.new()
	_battle_result = engine.run_battle(player_units, enemy_units, 0, max_r_override, is_wb)
	_battle_seq += 1
	_current_battle_id = "%s_%d_%d" % ["camp" if _is_campaign else "custom", GameState.get_trusted_now_unix(), _battle_seq]
	_outcome_committed = false
	_commit_battle_outcome_immediately()
	_build_board(_battle_result["initial_snapshots"])
	_play_groups_async(my_token)


func _commit_battle_outcome_immediately() -> void:
	if _outcome_committed:
		return
	if not GameState.mark_battle_settled(_current_battle_id):
		_outcome_committed = true
		return
	_outcome_committed = true

	var won: bool = int(_battle_result.get("winner_team", 1)) == 0
	_committed_reward_items.clear()
	_committed_can_next = false
	_committed_can_retry = true

	if _is_campaign:
		if won:
			var reward: Dictionary = GameState.record_campaign_victory(_current_stage_id)
			_committed_reward_text = "THƯỞNG VƯỢT LẦN ĐẦU" if bool(reward["is_first_clear"]) else "THƯỞNG ĐÁNH LẠI"
			if int(reward["gold"]) > 0:
				_committed_reward_items.append({"icon": "currency_gold", "name": "Vàng", "amount": "+%s" % UiFormat.compact_number(int(reward["gold"])), "col": Color(0.98, 0.84, 0.36, 1.0)})
			if int(reward["exp_stone"]) > 0:
				_committed_reward_items.append({"icon": "currency_exp", "name": "Đá EXP", "amount": "+%s" % UiFormat.compact_number(int(reward["exp_stone"])), "col": Color(0.56, 0.94, 0.72, 1.0)})
			if int(reward["gems"]) > 0:
				_committed_reward_items.append({"icon": "currency_gem", "name": "Ngọc Linh", "amount": "+%s" % UiFormat.compact_number(int(reward["gems"])), "col": Color(0.78, 0.66, 1.0, 1.0)})
			if int(reward["tickets"]) > 0:
				_committed_reward_items.append({"icon": "currency_ticket", "name": "Vé Triệu Hồi", "amount": "+%s" % UiFormat.compact_number(int(reward["tickets"])), "col": Color(0.98, 0.74, 0.44, 1.0)})
			_committed_can_next = _current_stage_id < GameState.get_total_stages()
		else:
			_committed_reward_text = _build_defeat_diagnosis()
			_committed_can_next = false
	else:
		if bool(_custom_config.get("world_boss_mode", false)) and _custom_config.has("on_world_boss_done"):
			var wb_cb: Callable = _custom_config["on_world_boss_done"]
			_committed_reward_text = str(wb_cb.call(int(_battle_result.get("total_player_damage", 0))))
		elif won and _custom_config.has("on_victory"):
			var cb: Callable = _custom_config["on_victory"]
			_committed_reward_text = str(cb.call())
		elif not won and _custom_config.has("on_defeat"):
			var dcb: Callable = _custom_config["on_defeat"]
			_committed_reward_text = str(dcb.call())
		else:
			_committed_reward_text = "Trận đấu kết thúc."
		_committed_can_next = won and bool(_custom_config.get("can_next", false))
		if won and not bool(_custom_config.get("can_retry_on_win", true)):
			_committed_can_retry = false
		elif _custom_config.has("can_retry_check"):
			var rchk: Callable = _custom_config["can_retry_check"]
			_committed_can_retry = bool(rchk.call())


func _build_board(initial_snapshots: Array) -> void:
	_unit_views.clear()
	_unit_meta.clear()
	for col: VBoxContainer in [player_back_col, player_front_col, enemy_front_col, enemy_back_col]:
		for child: Node in col.get_children():
			col.remove_child(child)
			child.queue_free()

	var snap_by_key: Dictionary = {}
	for raw_snap: Variant in initial_snapshots:
		if raw_snap is Dictionary:
			var snap: Dictionary = raw_snap
			snap_by_key["%d_%d" % [int(snap["team"]), int(snap["slot"])]] = snap
			var hid: String = str(snap.get("hero_id", ""))
			var t_type: GameEnums.SkillTarget = GameEnums.SkillTarget.FRONT_SINGLE
			var e_type: GameEnums.SkillEffectType = GameEnums.SkillEffectType.DAMAGE
			var hdef: HeroDefinition = GameState.get_hero_definition(hid)
			if hdef != null:
				var sdef: SkillDefinition = GameState.get_skill_definition(hdef.skill_id)
				if sdef != null:
					t_type = sdef.target_type
					e_type = sdef.effect_type
			_unit_meta[str(snap["unit_id"])] = {
				"hero_id": hid,
				"name": str(snap.get("name", "")),
				"element": int(snap["element"]) as GameEnums.Element,
				"hero_class": int(snap["hero_class"]) as GameEnums.HeroClass,
				"rarity": int(snap["rarity"]) as GameEnums.Rarity,
				"team": int(snap["team"]),
				"target_type": t_type,
				"effect_type": e_type,
			}

	var p_back: Array[int] = FormationSynergy.get_back_slots(GameState.formation_preset)
	var p_front: Array[int] = FormationSynergy.get_front_slots(GameState.formation_preset)
	_populate_col(player_back_col, 0, p_back, snap_by_key)
	_populate_col(player_front_col, 0, p_front, snap_by_key)

	var e_front: Array[int] = [0, 1]
	var e_back: Array[int] = [2, 3, 4]
	_populate_col(enemy_front_col, 1, e_front, snap_by_key)
	_populate_col(enemy_back_col, 1, e_back, snap_by_key)
	_build_team_strip(initial_snapshots)


func _build_team_strip(initial_snapshots: Array) -> void:
	_team_strip_widgets.clear()
	for c: Node in team_strip_row.get_children():
		team_strip_row.remove_child(c)
		c.queue_free()
	var hp_bg: StyleBoxFlat = StyleBoxFlat.new()
	hp_bg.bg_color = Color(0.05, 0.07, 0.12, 1.0)
	hp_bg.set_corner_radius_all(3)
	var hp_fill: StyleBoxFlat = StyleBoxFlat.new()
	hp_fill.bg_color = Color(0.24, 0.86, 0.48, 1.0)
	hp_fill.set_corner_radius_all(3)
	var rg_fill: StyleBoxFlat = StyleBoxFlat.new()
	rg_fill.bg_color = UiThemeHelper.COL_GOLD_BORDER
	rg_fill.set_corner_radius_all(3)

	for raw_snap: Variant in initial_snapshots:
		if not (raw_snap is Dictionary):
			continue
		var snap: Dictionary = raw_snap
		if int(snap.get("team", 1)) != 0:
			continue
		var uid: String = str(snap["unit_id"])
		var hid: String = str(snap.get("hero_id", ""))
		var el: GameEnums.Element = int(snap["element"]) as GameEnums.Element
		var card: PanelContainer = PanelContainer.new()
		card.custom_minimum_size = Vector2(96.0, 52.0)
		card.add_theme_stylebox_override("panel", UiThemeHelper.make_panel_style(Color(0.06, 0.09, 0.15, 0.94), GameEnums.element_color(el), 8, 2, 4))
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 5)
		card.add_child(row)

		var port: TextureRect = TextureRect.new()
		port.custom_minimum_size = Vector2(36.0, 36.0)
		port.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		port.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		port.texture = GameState.get_hero_portrait_texture(hid)
		row.add_child(port)

		var bars: VBoxContainer = VBoxContainer.new()
		bars.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bars.alignment = BoxContainer.ALIGNMENT_CENTER
		bars.add_theme_constant_override("separation", 4)
		row.add_child(bars)

		var hbar: ProgressBar = ProgressBar.new()
		hbar.custom_minimum_size = Vector2(0.0, 9.0)
		hbar.max_value = float(maxi(1, int(snap.get("max_hp", 100))))
		hbar.value = float(int(snap.get("hp", int(snap.get("max_hp", 100)))))
		hbar.show_percentage = false
		hbar.add_theme_stylebox_override("background", hp_bg)
		hbar.add_theme_stylebox_override("fill", hp_fill)
		bars.add_child(hbar)

		var rbar: ProgressBar = ProgressBar.new()
		rbar.custom_minimum_size = Vector2(0.0, 8.0)
		rbar.max_value = 100.0
		rbar.value = float(int(snap.get("rage", 0)))
		rbar.show_percentage = false
		rbar.add_theme_stylebox_override("background", hp_bg)
		rbar.add_theme_stylebox_override("fill", rg_fill)
		bars.add_child(rbar)

		team_strip_row.add_child(card)
		_team_strip_widgets[uid] = {"card": card, "hp_bar": hbar, "rage_bar": rbar, "port": port}


func _sync_team_strip_unit(uid: String, hp: int, max_hp: int, rage: int, is_dead: bool = false) -> void:
	if not _team_strip_widgets.has(uid):
		return
	var w: Dictionary = _team_strip_widgets[uid] as Dictionary
	var hbar: ProgressBar = w["hp_bar"] as ProgressBar
	var rbar: ProgressBar = w["rage_bar"] as ProgressBar
	var card: PanelContainer = w["card"] as PanelContainer
	if is_instance_valid(hbar) and max_hp > 0:
		hbar.max_value = float(max_hp)
		hbar.value = float(maxi(0, hp))
	if is_instance_valid(rbar) and rage >= 0:
		rbar.value = float(clampi(rage, 0, 100))
	if is_instance_valid(card):
		card.modulate = Color(0.45, 0.45, 0.50, 0.72) if is_dead else Color.WHITE


func _populate_col(container: VBoxContainer, team_id: int, slots: Array[int], snap_by_key: Dictionary) -> void:
	for slot_idx: int in slots:
		var view: Control = UNIT_VIEW_SCENE.instantiate() as Control
		container.add_child(view)
		var key: String = "%d_%d" % [team_id, slot_idx]
		if snap_by_key.has(key):
			var snap: Dictionary = snap_by_key[key]
			view.call("setup_from_snapshot", snap)
			_unit_views[str(snap["unit_id"])] = view
		else:
			view.call("setup_empty", slot_idx, team_id == 1)


func _get_unit_global_center(uid: String) -> Vector2:
	var view: Control = _unit_views.get(uid, null) as Control
	if view == null or not is_instance_valid(view):
		return vfx_layer.global_position + vfx_layer.size * 0.5
	return view.call("get_vfx_center_global") as Vector2


func _get_unit_vfx_pos(uid: String) -> Vector2:
	return _get_unit_global_center(uid) - vfx_layer.global_position


func _get_targets_global_centroid(tids: Array[String]) -> Vector2:
	if tids.is_empty():
		return vfx_layer.global_position + vfx_layer.size * 0.5
	var sum_pos: Vector2 = Vector2.ZERO
	var cnt: int = 0
	for tid: String in tids:
		if _unit_views.has(tid):
			sum_pos += _get_unit_global_center(tid)
			cnt += 1
	if cnt == 0:
		return vfx_layer.global_position + vfx_layer.size * 0.5
	return sum_pos / float(cnt)


func _get_unit_element(uid: String, fallback: GameEnums.Element = GameEnums.Element.FIRE) -> GameEnums.Element:
	if _unit_meta.has(uid):
		return _unit_meta[uid]["element"] as GameEnums.Element
	return fallback


func _get_unit_class(uid: String) -> GameEnums.HeroClass:
	if _unit_meta.has(uid):
		return _unit_meta[uid]["hero_class"] as GameEnums.HeroClass
	return GameEnums.HeroClass.WARRIOR


func _get_unit_skill_target(uid: String) -> GameEnums.SkillTarget:
	if _unit_meta.has(uid):
		return _unit_meta[uid]["target_type"] as GameEnums.SkillTarget
	return GameEnums.SkillTarget.FRONT_SINGLE


static func classify_skill_pattern(target_type: GameEnums.SkillTarget) -> String:
	match target_type:
		GameEnums.SkillTarget.ALL_ENEMIES, GameEnums.SkillTarget.ALL_ALLIES:
			return "ALL"
		GameEnums.SkillTarget.FRONT_ROW, GameEnums.SkillTarget.BACK_ROW:
			return "ROW"
		GameEnums.SkillTarget.RANDOM_TWO_ENEMIES, GameEnums.SkillTarget.RANDOM_THREE_ENEMIES, GameEnums.SkillTarget.RANDOM_FOUR_ENEMIES:
			return "RANDOM"
		_:
			return "SINGLE"


func _is_melee_class(hc: GameEnums.HeroClass) -> bool:
	return hc == GameEnums.HeroClass.WARRIOR or hc == GameEnums.HeroClass.ASSASSIN


func _wait_scaled(sec_at_x1: float, token: int) -> bool:
	if token != _playback_token or not is_inside_tree():
		return false
	var tree: SceneTree = get_tree()
	if tree == null:
		return false
	while _is_paused and token == _playback_token and is_inside_tree():
		await tree.process_frame
	if token != _playback_token or not is_inside_tree():
		return false
	if sec_at_x1 <= 0.0:
		return true
	await tree.create_timer(sec_at_x1 / maxf(1.0, _speed_mult)).timeout
	while _is_paused and token == _playback_token and is_inside_tree():
		await tree.process_frame
	return token == _playback_token and is_inside_tree()


func _play_groups_async(token: int) -> void:
	var groups: Array[BattleDirector.ActionGroup] = BattleDirector.build_groups(_battle_result.get("events", []))
	if not await _wait_scaled(0.28, token):
		return
	if not _arena_origin_captured:
		_capture_arena_origin()

	for group: BattleDirector.ActionGroup in groups:
		if token != _playback_token or not is_inside_tree():
			return
		match group.kind:
			BattleDirector.ActionGroup.Kind.BATTLE_START:
				if group.lead_event != null and not group.lead_event.log_text.is_empty():
					_append_log(group.lead_event.log_text)
				if not await _wait_scaled(0.18, token):
					return
			BattleDirector.ActionGroup.Kind.ROUND_START:
				var r_ev: BattleEvent = group.lead_event
				if r_ev != null:
					round_label.text = "Hiệp %d / %d" % [r_ev.round_num, BattleEngine.MAX_ROUNDS]
					skill_banner_label.text = "HIỆP %d" % r_ev.round_num
					_pulse_banner(Color(0.96, 0.88, 0.54, 1.0))
					if not r_ev.log_text.is_empty():
						_append_log(r_ev.log_text)
				if not await _wait_scaled(0.22, token):
					return
			BattleDirector.ActionGroup.Kind.UNIT_TURN:
				if not await _play_unit_turn_group(group, token):
					return
			BattleDirector.ActionGroup.Kind.SUMMONER_TURN:
				if not await _play_summoner_turn_group(group, token):
					return
			BattleDirector.ActionGroup.Kind.BATTLE_END:
				if group.lead_event != null and not group.lead_event.log_text.is_empty():
					_append_log(group.lead_event.log_text)
				_show_battle_result()
				return


func _play_unit_turn_group(group: BattleDirector.ActionGroup, token: int) -> bool:
	var lead: BattleEvent = group.lead_event
	if lead == null:
		return true

	if not group.is_stun_skip():
		summoner_bar.value = float(lead.summoner_rage)
		summoner_label.text = "Linh Chủ: %d/100" % lead.summoner_rage

	var actor_view: Control = _unit_views.get(lead.actor_id, null) as Control
	var actor_el: GameEnums.Element = _get_unit_element(lead.actor_id)
	var actor_hc: GameEnums.HeroClass = _get_unit_class(lead.actor_id)

	if actor_view != null and is_instance_valid(actor_view):
		actor_view.call("update_rage", lead.actor_rage)
		actor_view.call("set_active_turn", true)
	_sync_team_strip_unit(lead.actor_id, -1, -1, lead.actor_rage, false)
	if not lead.log_text.is_empty():
		_append_log(lead.log_text)

	# Trường hợp bị Choáng mất lượt
	if group.is_stun_skip():
		if actor_view != null and is_instance_valid(actor_view):
			actor_view.call("play_stunned_shake", _speed_mult)
			actor_view.call("spawn_floating_text", "Choáng!", Color(1.0, 0.86, 0.30, 1.0), false, _speed_mult)
		var ok_s: bool = await _wait_scaled(0.26, token)
		if actor_view != null and is_instance_valid(actor_view):
			actor_view.call("set_active_turn", false)
			actor_view.call("clear_stun_visual")
		if not ok_s:
			return false
		return await _resolve_burn_ticks(group, token)

	if lead.is_skill:
		var ok_skill: bool = await _play_active_skill_group(group, actor_view, actor_el, actor_hc, token)
		if actor_view != null and is_instance_valid(actor_view):
			actor_view.call("set_active_turn", false)
		if not ok_skill:
			return false
	else:
		var ok_basic: bool = await _play_basic_attack_group(group, actor_view, actor_el, actor_hc, token)
		if actor_view != null and is_instance_valid(actor_view):
			actor_view.call("set_active_turn", false)
		if not ok_basic:
			return false

	return await _resolve_burn_ticks(group, token)


func _play_basic_attack_group(
	group: BattleDirector.ActionGroup,
	actor_view: Control,
	actor_el: GameEnums.Element,
	actor_hc: GameEnums.HeroClass,
	token: int
) -> bool:
	var lead: BattleEvent = group.lead_event
	var actor_vfx_pos: Vector2 = _get_unit_vfx_pos(lead.actor_id)

	if _is_melee_class(actor_hc) and not group.damage_events.is_empty():
		var tid: String = group.damage_events[0].target_id
		var strike_global: Vector2 = _get_unit_global_center(tid)
		var impact_cb: Callable = func() -> void:
			if token != _playback_token or not is_inside_tree():
				return
			_play_class_attack_sfx(actor_hc)
			vfx_layer.play_melee_strike(actor_vfx_pos, _get_unit_vfx_pos(tid), actor_hc, actor_el, false, _speed_mult)
			_resolve_group_impacts(group, actor_el)

		if actor_view != null:
			var p_tex: Texture2D = actor_view.call("get_portrait_texture") as Texture2D
			var is_enemy: bool = int(_unit_meta.get(lead.actor_id, {}).get("team", 0)) == 1
			vfx_layer.play_dash_afterimages(actor_vfx_pos, _get_unit_vfx_pos(tid), p_tex, is_enemy, actor_el, 0.18 / maxf(1.0, _speed_mult))
			if actor_hc == GameEnums.HeroClass.ASSASSIN:
				vfx_layer.play_cast_aura(actor_vfx_pos, actor_el, _speed_mult * 1.4)
				actor_view.call("play_assassin_blink_to", strike_global, false, _speed_mult, impact_cb)
			else:
				actor_view.call("play_melee_dash_to", strike_global, false, _speed_mult, impact_cb)
		else:
			impact_cb.call()
		return await _wait_scaled(0.54, token)

	# Đánh thường tầm xa: Cung Thủ tên cong parabol, Pháp Sư / Mục Sư cầu phép (~0.50s ở x1)
	if actor_view != null:
		actor_view.call("play_ranged_cast", false, _speed_mult)
	if not await _wait_scaled(0.08, token):
		return false

	var travel_x1: float = 0.20
	var travel_dur: float = travel_x1 / maxf(1.0, _speed_mult)
	if not group.damage_events.is_empty():
		_play_class_attack_sfx(actor_hc)
		var dst_pos: Vector2 = _get_unit_vfx_pos(group.damage_events[0].target_id)
		if actor_hc == GameEnums.HeroClass.ARCHER:
			vfx_layer.play_curved_arrow(actor_vfx_pos, dst_pos, actor_el, false, travel_dur)
		else:
			vfx_layer.play_magic_orb(actor_vfx_pos, dst_pos, actor_el, false, travel_dur)
		if not await _wait_scaled(travel_x1, token):
			return false

	_resolve_group_impacts(group, actor_el)
	return await _wait_scaled(0.20, token)


func _play_active_skill_group(
	group: BattleDirector.ActionGroup,
	actor_view: Control,
	actor_el: GameEnums.Element,
	actor_hc: GameEnums.HeroClass,
	token: int
) -> bool:
	var lead: BattleEvent = group.lead_event
	var actor_vfx_pos: Vector2 = _get_unit_vfx_pos(lead.actor_id)
	var target_type: GameEnums.SkillTarget = _get_unit_skill_target(lead.actor_id)
	var pattern: String = classify_skill_pattern(target_type)
	var spd: float = maxf(1.0, _speed_mult)

	# 1. Tối nền + phóng to người tung + hiện tên chiêu (không lặp tên khi có SSR cut-in)
	_set_skill_dimmer(true, spd)
	if actor_view != null:
		actor_view.call("set_cast_spotlight", true, spd)
	vfx_layer.play_cast_aura(actor_vfx_pos, actor_el, spd)
	AudioManager.play_sfx("sfx_magic", 0.05, 1.0)

	var showed_ssr: bool = false
	if _unit_meta.has(lead.actor_id):
		var meta: Dictionary = _unit_meta[lead.actor_id]
		var rar: GameEnums.Rarity = meta["rarity"] as GameEnums.Rarity
		var hid: String = str(meta["hero_id"])
		if rar == GameEnums.Rarity.SSR or AssetContract.has_cast_pose(hid):
			_play_hero_cast_cutin(meta, lead.skill_name)
			showed_ssr = true

	if not showed_ssr:
		skill_banner_label.text = lead.skill_name
		_pulse_banner(GameEnums.element_color(actor_el).lightened(0.28))

	# Tối ưu thời lượng ở x2/x3 để tổng tuyệt kỹ giữ <= 1.2s ở x1
	var spotlight_wait: float = 0.30 if showed_ssr else 0.16
	if not await _wait_scaled(spotlight_wait, token):
		return false

	var is_heal_only: bool = group.damage_events.is_empty() and not group.heal_events.is_empty()
	var effect_target_ids: Array[String] = _collect_primary_target_ids(group)
	var target_vfx_positions: Array[Vector2] = []
	for tid: String in effect_target_ids:
		target_vfx_positions.append(_get_unit_vfx_pos(tid))

	# 2. Thực thi theo 4 mẫu SkillTarget
	var actor_valid: bool = actor_view != null and is_instance_valid(actor_view)
	match pattern:
		"ALL":
			# Mẫu 1: Mưa / sóng toàn sân
			if actor_valid:
				actor_view.call("play_ranged_cast", true, spd)
			var travel_x1: float = 0.24
			vfx_layer.play_skill_rain_wave(actor_vfx_pos, target_vfx_positions, actor_el, is_heal_only, travel_x1 / spd, spd)
			if not await _wait_scaled(travel_x1, token):
				return false
			_resolve_group_impacts(group, actor_el)
			_set_skill_dimmer(false, spd)
			if not await _wait_scaled(0.24, token):
				return false

		"ROW":
			# Mẫu 2: Quét ngang/dọc trọn hàng trước hoặc hàng sau
			if _is_melee_class(actor_hc) and not group.damage_events.is_empty():
				var row_centroid_global: Vector2 = _get_targets_global_centroid(effect_target_ids)
				var impact_cb: Callable = func() -> void:
					if token != _playback_token or not is_inside_tree():
						return
					vfx_layer.play_skill_row_sweep(actor_vfx_pos, target_vfx_positions, actor_el, 0.20 / spd, spd)
					_resolve_group_impacts(group, actor_el)
					_set_skill_dimmer(false, spd)
				if actor_valid:
					var p_tex_r: Texture2D = actor_view.call("get_portrait_texture") as Texture2D
					var is_en_r: bool = int(_unit_meta.get(lead.actor_id, {}).get("team", 0)) == 1
					vfx_layer.play_dash_afterimages(actor_vfx_pos, row_centroid_global - vfx_layer.global_position, p_tex_r, is_en_r, actor_el, 0.18 / spd)
					actor_view.call("play_melee_dash_to", row_centroid_global, true, spd, impact_cb)
				else:
					impact_cb.call()
				if not await _wait_scaled(0.54, token):
					return false
			else:
				if actor_valid:
					actor_view.call("play_ranged_cast", true, spd)
				var row_travel: float = 0.22
				vfx_layer.play_skill_row_sweep(actor_vfx_pos, target_vfx_positions, actor_el, row_travel / spd, spd)
				if not await _wait_scaled(row_travel, token):
					return false
				_resolve_group_impacts(group, actor_el)
				_set_skill_dimmer(false, spd)
				if not await _wait_scaled(0.24, token):
					return false

		"RANDOM":
			# Mẫu 3: Nhiều tia liên tiếp cách nhau 0.08s
			if actor_valid:
				actor_view.call("play_ranged_cast", true, spd)
			if not await _play_random_staggered_skill(group, actor_vfx_pos, actor_hc, actor_el, token):
				return false
			_set_skill_dimmer(false, spd)
			if not await _wait_scaled(0.22, token):
				return false

		_:
			# Mẫu 4 (SINGLE / LOWEST_HP_ALLIES): Hồi máu dùng sóng hồi sinh; tấn công dùng tụ lực + tia/đòn lớn
			if is_heal_only:
				if actor_valid:
					actor_view.call("play_ranged_cast", true, spd)
				var heal_travel: float = 0.22
				vfx_layer.play_skill_rain_wave(actor_vfx_pos, target_vfx_positions, actor_el, true, heal_travel / spd, spd)
				if not await _wait_scaled(heal_travel, token):
					return false
				_resolve_group_impacts(group, actor_el)
				_set_skill_dimmer(false, spd)
				if not await _wait_scaled(0.22, token):
					return false
			else:
				var primary_tid: String = group.get_primary_target_id()
				var primary_vfx: Vector2 = _get_unit_vfx_pos(primary_tid)
				if _is_melee_class(actor_hc) and not group.damage_events.is_empty():
					var strike_global: Vector2 = _get_unit_global_center(primary_tid)
					var impact_cb_s: Callable = func() -> void:
						if token != _playback_token or not is_inside_tree():
							return
						vfx_layer.play_skill_single_focus(actor_vfx_pos, primary_vfx, actor_hc, actor_el, 0.22 / spd, spd)
						_resolve_group_impacts(group, actor_el)
						_set_skill_dimmer(false, spd)
					if actor_valid:
						var p_tex_s: Texture2D = actor_view.call("get_portrait_texture") as Texture2D
						var is_en_s: bool = int(_unit_meta.get(lead.actor_id, {}).get("team", 0)) == 1
						vfx_layer.play_dash_afterimages(actor_vfx_pos, primary_vfx, p_tex_s, is_en_s, actor_el, 0.18 / spd)
						actor_view.call("play_melee_dash_to", strike_global, true, spd, impact_cb_s)
					else:
						impact_cb_s.call()
					if not await _wait_scaled(0.54, token):
						return false
				else:
					if actor_valid:
						actor_view.call("play_ranged_cast", true, spd)
					var focus_travel: float = 0.24
					vfx_layer.play_skill_single_focus(actor_vfx_pos, primary_vfx, actor_hc, actor_el, focus_travel / spd, spd)
					if not await _wait_scaled(focus_travel, token):
						return false
					_resolve_group_impacts(group, actor_el)
					_set_skill_dimmer(false, spd)
					if not await _wait_scaled(0.24, token):
						return false

	if actor_view != null and is_instance_valid(actor_view):
		actor_view.call("set_cast_spotlight", false, spd)
	return true


func _play_random_staggered_skill(
	group: BattleDirector.ActionGroup,
	actor_vfx_pos: Vector2,
	actor_hc: GameEnums.HeroClass,
	actor_el: GameEnums.Element,
	token: int
) -> bool:
	var stagger_x1: float = 0.08
	var bolt_travel_x1: float = 0.14
	var last_bolt_dur: float = bolt_travel_x1 / maxf(1.0, _speed_mult)

	# Dọn tween đã chạy xong để tránh tích tụ trong trận dài
	var alive_tws: Array[Tween] = []
	for tw: Tween in _skill_tweens:
		if tw != null and tw.is_valid():
			alive_tws.append(tw)
	_skill_tweens = alive_tws

	# Bản đồ UNIT_DIE theo target_id để tướng ngã đúng lúc tia của nó chạm tới
	var die_by_tid: Dictionary = {}
	for die_ev: BattleEvent in group.action_die_events:
		die_by_tid[die_ev.target_id] = die_ev

	var fired_count: int = group.damage_events.size()
	if fired_count == 0:
		_resolve_group_impacts(group, actor_el)
		return true

	for idx: int in range(fired_count):
		if token != _playback_token or not is_inside_tree():
			return false
		var cur_spd: float = maxf(1.0, _speed_mult)
		var bolt_travel_dur: float = bolt_travel_x1 / cur_spd
		last_bolt_dur = bolt_travel_dur
		var d_ev: BattleEvent = group.damage_events[idx]
		var dst_pos: Vector2 = _get_unit_vfx_pos(d_ev.target_id)
		_play_class_attack_sfx(actor_hc)
		vfx_layer.play_skill_random_bolt(actor_vfx_pos, dst_pos, actor_hc, actor_el, bolt_travel_dur)

		var captured_ev: BattleEvent = d_ev
		var captured_die: BattleEvent = die_by_tid.get(d_ev.target_id, null) as BattleEvent
		var hit_tw: Tween = create_tween()
		if hit_tw != null:
			_skill_tweens.append(hit_tw)
			hit_tw.tween_interval(bolt_travel_dur)
			hit_tw.tween_callback(func() -> void:
				if token != _playback_token or not is_inside_tree():
					return
				_apply_single_damage_event(captured_ev, actor_el)
				AudioManager.play_sfx("sfx_hit", 0.06, 2.5 if captured_ev.is_crit else 0.0)
				if captured_ev.is_crit:
					_shake_arena(5.5)
				if captured_die != null:
					_apply_single_die_event(captured_die)
			)

		if idx < fired_count - 1:
			if not await _wait_scaled(stagger_x1, token):
				return false

	# Chờ đúng thời lượng tia cuối cùng chạm đích (không bị lệch nếu người chơi đổi x1/x2/x3 giữa chừng)
	var tree: SceneTree = get_tree()
	if tree == null or not is_inside_tree() or token != _playback_token:
		return false
	await tree.create_timer(last_bolt_dur + 0.02).timeout
	if token != _playback_token or not is_inside_tree():
		return false

	# Áp dụng các hồi máu / hiệu ứng phụ kèm theo kỹ năng
	_apply_heals_and_statuses(group, actor_el)
	return true


func _collect_primary_target_ids(group: BattleDirector.ActionGroup) -> Array[String]:
	var out: Array[String] = []
	for d_ev: BattleEvent in group.damage_events:
		if not out.has(d_ev.target_id):
			out.append(d_ev.target_id)
	if out.is_empty():
		for h_ev: BattleEvent in group.heal_events:
			if not out.has(h_ev.target_id):
				out.append(h_ev.target_id)
	if out.is_empty():
		for st_ev: BattleEvent in group.status_events:
			if not out.has(st_ev.target_id):
				out.append(st_ev.target_id)
	return out


func _play_summoner_turn_group(group: BattleDirector.ActionGroup, token: int) -> bool:
	var lead: BattleEvent = group.lead_event
	if lead == null:
		return true

	# Khi tắt Auto Linh Chủ, cho phép người chơi bấm nút Hiệu Triệu (tự kích hoạt sau 2.8s để không kẹt trận)
	if not AudioManager.auto_summoner_skill and is_inside_tree():
		summoner_bar.value = 100.0
		summoner_label.text = "Linh Chủ: SẴN SÀNG!"
		summoner_cast_btn.disabled = false
		summoner_cast_btn.text = "TUNG CHIÊU!"
		UiThemeHelper.apply_teal_cta(summoner_cast_btn)
		_waiting_manual_summoner = true
		_manual_summoner_triggered = false
		var wait_left: float = 2.8
		var tree: SceneTree = get_tree()
		while wait_left > 0.0 and not _manual_summoner_triggered and token == _playback_token and is_inside_tree():
			if not _is_paused:
				wait_left -= get_process_delta_time()
			await tree.process_frame
		_waiting_manual_summoner = false
		summoner_cast_btn.disabled = true
		summoner_cast_btn.text = "Hiệu Triệu"
		UiThemeHelper.apply_bronze_button(summoner_cast_btn)
		if token != _playback_token or not is_inside_tree():
			return false

	summoner_bar.value = 0.0
	summoner_label.text = "Linh Chủ: 0/100"
	skill_banner_label.text = lead.skill_name
	_pulse_banner(GameEnums.element_color(GameEnums.Element.WATER).lightened(0.32))
	if not lead.log_text.is_empty():
		_append_log(lead.log_text)
	_set_skill_dimmer(true, _speed_mult)
	_play_summoner_cutin(lead.skill_name)
	vfx_layer.play_cast_aura(vfx_layer.size * 0.5, GameEnums.Element.FIRE, _speed_mult)

	if not await _wait_scaled(0.42, token):
		return false

	var enemy_positions: Array[Vector2] = []
	for d_ev: BattleEvent in group.damage_events:
		enemy_positions.append(_get_unit_vfx_pos(d_ev.target_id))
	vfx_layer.play_skill_rain_wave(vfx_layer.size * 0.5, enemy_positions, GameEnums.Element.FIRE, false, 0.18 / maxf(1.0, _speed_mult), _speed_mult)
	if not await _wait_scaled(0.18, token):
		return false

	_resolve_group_impacts(group, GameEnums.Element.FIRE)
	_set_skill_dimmer(false, _speed_mult)
	_shake_arena(7.0)
	return await _wait_scaled(0.30, token)


func _apply_single_damage_event(ev: BattleEvent, actor_el: GameEnums.Element) -> void:
	var target_view: Control = _unit_views.get(ev.target_id, null) as Control
	if target_view == null or not is_instance_valid(target_view):
		return
	var target_pos: Vector2 = _get_unit_vfx_pos(ev.target_id)
	vfx_layer.play_impact_vfx(target_pos, actor_el, ev.is_crit, ev.is_skill, _speed_mult)
	target_view.call("update_vitals", ev.target_hp, ev.target_max_hp, ev.target_shield, ev.target_rage, ev.target_status_tags, true)
	_sync_team_strip_unit(ev.target_id, ev.target_hp, ev.target_max_hp, ev.target_rage, ev.target_hp <= 0)
	target_view.call("play_hit_flash", ev.is_crit, _speed_mult)

	var txt: String = "-%d" % ev.amount
	if ev.is_crit:
		txt = "CRIT -%d!" % ev.amount
	elif ev.elem_advantage > 0:
		txt = "-%d (Khắc)" % ev.amount
	var col: Color = Color(1.0, 0.84, 0.24, 1.0) if ev.is_crit else (
		GameEnums.element_color(actor_el).lightened(0.28) if ev.elem_advantage > 0 else Color(0.99, 0.96, 0.94, 1.0)
	)
	target_view.call("spawn_floating_text", txt, col, ev.is_crit or ev.is_skill, _speed_mult)
	if not ev.log_text.is_empty():
		_append_log(ev.log_text)


func _apply_single_die_event(die_ev: BattleEvent) -> void:
	var dead_view: Control = _unit_views.get(die_ev.target_id, null) as Control
	if dead_view == null or not is_instance_valid(dead_view):
		return
	vfx_layer.play_death_vfx(_get_unit_vfx_pos(die_ev.target_id), _get_unit_element(die_ev.target_id), _speed_mult)
	dead_view.call("mark_dead", true, _speed_mult)
	_sync_team_strip_unit(die_ev.target_id, 0, 100, 0, true)
	if not die_ev.log_text.is_empty():
		_append_log(die_ev.log_text)


func _apply_heals_and_statuses(group: BattleDirector.ActionGroup, actor_el: GameEnums.Element) -> void:
	for h_ev: BattleEvent in group.heal_events:
		var heal_view: Control = _unit_views.get(h_ev.target_id, null) as Control
		if heal_view == null or not is_instance_valid(heal_view):
			continue
		vfx_layer.play_heal_vfx(_get_unit_vfx_pos(h_ev.target_id), actor_el, _speed_mult)
		heal_view.call("update_vitals", h_ev.target_hp, h_ev.target_max_hp, h_ev.target_shield, h_ev.target_rage, h_ev.target_status_tags, true)
		_sync_team_strip_unit(h_ev.target_id, h_ev.target_hp, h_ev.target_max_hp, h_ev.target_rage, false)
		heal_view.call("spawn_floating_text", "+%d" % h_ev.amount, Color(0.34, 0.96, 0.56, 1.0), false, _speed_mult)

	for st_ev: BattleEvent in group.status_events:
		var st_view: Control = _unit_views.get(st_ev.target_id, null) as Control
		if st_view == null or not is_instance_valid(st_view):
			continue
		vfx_layer.play_status_vfx(_get_unit_vfx_pos(st_ev.target_id), actor_el, _speed_mult)
		st_view.call("update_vitals", st_ev.target_hp, st_ev.target_max_hp, st_ev.target_shield, st_ev.target_rage, st_ev.target_status_tags, true)
		st_view.call("spawn_floating_text", "+%s" % BattleEngine.status_label(st_ev.status_type), GameEnums.element_color(actor_el).lightened(0.35), false, _speed_mult)


func _resolve_group_impacts(group: BattleDirector.ActionGroup, actor_el: GameEnums.Element) -> void:
	var any_crit: bool = false
	var any_skill_hit: bool = false

	for ev: BattleEvent in group.damage_events:
		_apply_single_damage_event(ev, actor_el)
		if ev.is_crit:
			any_crit = true
		if ev.is_skill:
			any_skill_hit = true

	if not group.damage_events.is_empty():
		AudioManager.play_sfx("sfx_hit", 0.06, 2.5 if any_crit else 0.0)
	if any_crit:
		_shake_arena(7.5)
		_zoom_punch_arena(1.045)
		_flash_impact(Color(1.0, 0.90, 0.55, 0.24))
	elif any_skill_hit:
		_shake_arena(4.5)
		_zoom_punch_arena(1.028)
		var ec: Color = GameEnums.element_color(actor_el)
		_flash_impact(Color(ec.r, ec.g, ec.b, 0.18))

	_apply_heals_and_statuses(group, actor_el)

	for die_ev: BattleEvent in group.action_die_events:
		_apply_single_die_event(die_ev)


func _resolve_burn_ticks(group: BattleDirector.ActionGroup, token: int) -> bool:
	for exp_ev: BattleEvent in group.expire_events:
		var exp_view: Control = _unit_views.get(exp_ev.target_id, null) as Control
		if exp_view != null and is_instance_valid(exp_view):
			exp_view.call("update_vitals", exp_ev.target_hp, exp_ev.target_max_hp, exp_ev.target_shield, exp_ev.target_rage, exp_ev.target_status_tags, false)
	if group.burn_events.is_empty():
		return true
	for b_ev: BattleEvent in group.burn_events:
		var burn_view: Control = _unit_views.get(b_ev.target_id, null) as Control
		if burn_view == null or not is_instance_valid(burn_view):
			continue
		vfx_layer.play_impact_vfx(_get_unit_vfx_pos(b_ev.target_id), GameEnums.Element.FIRE, false, false, _speed_mult)
		burn_view.call("update_vitals", b_ev.target_hp, b_ev.target_max_hp, b_ev.target_shield, b_ev.target_rage, b_ev.target_status_tags, true)
		burn_view.call("spawn_floating_text", "-%d" % b_ev.amount, GameEnums.element_color(GameEnums.Element.FIRE).lightened(0.20), false, _speed_mult)
		if not b_ev.log_text.is_empty():
			_append_log(b_ev.log_text)
	for bd_ev: BattleEvent in group.burn_die_events:
		_apply_single_die_event(bd_ev)
	return await _wait_scaled(0.16, token)


func _build_defeat_diagnosis() -> String:
	var filled_slots: int = 0
	for hid: String in GameState.formation:
		if not hid.is_empty() and GameState.has_hero(hid):
			filled_slots += 1
	if filled_slots < mini(5, GameState.owned_heroes.size()):
		return "Gợi ý điểm yếu: Đội hình mới xếp %d/5 tướng! Bấm 'Đội Hình' để điền đủ 5 tướng." % filled_slots
	if GameState.has_better_unequipped_gear():
		return "Gợi ý điểm yếu: Trong Kho Đồ đang có trang bị mạnh hơn chưa mặc! Bấm 'Kho Đồ' hoặc 'Nâng Tướng' để lắp ngay."
	if GameState.has_any_hero_actionable_upgrade():
		return "Gợi ý điểm yếu: Tướng chủ lực đủ tài nguyên Lên cấp / Nâng sao! Bấm 'Nâng Tướng' để tăng Lực Chiến."
	if GameState.summon_tickets >= 1 or GameState.gems >= GachaSystem.get_single_gem_cost():
		return "Gợi ý điểm yếu: Hãy thử 'Triệu Hồi' thêm tướng SR/SSR hoặc đổi bố cục 2-3 / 3-2 khắc chế hệ địch."
	return "Gợi ý: Hãy nhận Rương Treo Máy / Nhiệm Vụ để nâng cấp tướng, hoặc sắp lại hàng trước/sau!"


func _append_log(line: String) -> void:
	_log_lines.append(line)
	if _log_lines.size() > 2:
		_log_lines.remove_at(0)
	log_label.text = "  •  ".join(_log_lines)


func _show_battle_result() -> void:
	if _result_shown:
		return
	_result_shown = true
	skip_btn.disabled = true
	for rtw: Tween in _result_tweens:
		if rtw != null and rtw.is_valid():
			rtw.kill()
	_result_tweens.clear()
	result_title.scale = Vector2.ONE
	result_title.modulate.a = 1.0
	var won: bool = int(_battle_result.get("winner_team", 1)) == 0
	var rounds: int = int(_battle_result.get("rounds", 0))

	for child: Node in reward_cards_row.get_children():
		reward_cards_row.remove_child(child)
		child.queue_free()
	reward_cards_row.visible = false
	defeat_shortcut_row.visible = not won

	if won:
		result_title.text = "CHIẾN THẮNG!"
		result_title.add_theme_color_override("font_color", Color(0.76, 0.48, 0.06, 1.0))
		AudioManager.play_sfx("sfx_victory", 0.0, 1.0)
	else:
		result_title.text = "THẤT BẠI"
		result_title.add_theme_color_override("font_color", Color(0.76, 0.18, 0.16, 1.0))
		AudioManager.play_sfx("sfx_defeat", 0.0, 0.0)

	result_detail.text = "Kết thúc sau %d / %d hiệp." % [rounds, BattleEngine.MAX_ROUNDS]

	var reward_items: Array[Dictionary] = _committed_reward_items
	reward_label.text = _committed_reward_text
	next_btn.visible = _committed_can_next
	retry_btn.visible = _committed_can_retry

	if _surrender_overlay != null:
		_surrender_overlay.visible = false
	if _pause_overlay != null:
		_pause_overlay.visible = false
	_is_paused = false
	_populate_damage_stats()
	damage_stats_panel.visible = false
	stats_toggle_btn.text = "Xem Thống Kê Sát Thương"
	UiThemeHelper.pop_in_popup(result_overlay, result_panel)

	if won and is_inside_tree():
		# Tiêu đề CHIẾN THẮNG đập vào mạnh mẽ
		var title_sz: Vector2 = result_title.size
		if title_sz.x <= 1.0 or title_sz.y <= 1.0:
			title_sz = result_title.get_combined_minimum_size()
		result_title.pivot_offset = title_sz * 0.5
		result_title.scale = Vector2(2.05, 2.05)
		result_title.modulate.a = 0.0
		var slam_tw: Tween = create_tween()
		if slam_tw != null:
			_result_tweens.append(slam_tw)
			slam_tw.set_parallel(true)
			slam_tw.tween_property(result_title, "modulate:a", 1.0, 0.14)
			slam_tw.tween_property(result_title, "scale", Vector2(0.94, 0.94), 0.18).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
			slam_tw.chain().tween_property(result_title, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	if not reward_items.is_empty():
		reward_cards_row.visible = true
		for idx: int in range(reward_items.size()):
			var item: Dictionary = reward_items[idx]
			var tile: PanelContainer = _make_reward_tile(item)
			reward_cards_row.add_child(tile)
			if is_inside_tree():
				tile.modulate.a = 0.0
				tile.scale = Vector2(0.6, 0.6)
				tile.pivot_offset = Vector2(60.0, 44.0)
				var t_tw: Tween = create_tween()
				if t_tw != null:
					_result_tweens.append(t_tw)
					t_tw.tween_interval(0.18 + float(idx) * 0.09)
					t_tw.set_parallel(true)
					t_tw.tween_property(tile, "modulate:a", 1.0, 0.16)
					t_tw.tween_property(tile, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _make_reward_tile(item: Dictionary) -> PanelContainer:
	var tile: PanelContainer = PanelContainer.new()
	tile.custom_minimum_size = Vector2(124.0, 88.0)
	tile.add_theme_stylebox_override(
		"panel",
		UiThemeHelper.make_panel_style(Color(0.16, 0.13, 0.10, 0.96), item["col"] as Color, 10, 2, 8)
	)
	var vb: VBoxContainer = VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 3)
	tile.add_child(vb)

	var ic: TextureRect = TextureRect.new()
	ic.custom_minimum_size = Vector2(34.0, 34.0)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.texture = GameState.get_ui_icon(str(item["icon"]))
	vb.add_child(ic)

	var amt: Label = Label.new()
	amt.text = str(item["amount"])
	amt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	amt.add_theme_font_size_override("font_size", 18)
	amt.add_theme_color_override("font_color", item["col"] as Color)
	vb.add_child(amt)

	var nm: Label = Label.new()
	nm.text = str(item["name"])
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nm.add_theme_font_size_override("font_size", 13)
	nm.add_theme_color_override("font_color", Color(0.92, 0.88, 0.80, 1.0))
	vb.add_child(nm)
	return tile


func _on_speed_pressed() -> void:
	var next_idx: int = 0
	if _speed_mult < 1.5:
		_speed_mult = 2.0
		next_idx = 1
	elif _speed_mult < 2.5:
		_speed_mult = 3.0
		next_idx = 2
	else:
		_speed_mult = 1.0
		next_idx = 0
	AudioManager.set_battle_speed_idx(next_idx)
	_update_speed_button()


func _toggle_pause() -> void:
	if _result_shown:
		return
	_is_paused = not _is_paused
	if _pause_overlay != null:
		if _is_paused:
			UiThemeHelper.pop_in_popup(_pause_overlay, _pause_panel)
		else:
			_pause_overlay.visible = false


func _build_pause_dialog() -> void:
	var pop: Dictionary = UiKit.make_popup("TẠM DỪNG TRẬN ĐẤU", Vector2(520.0, 0.0), 96)
	_pause_overlay = pop["overlay"] as Control
	_pause_overlay.name = "PauseOverlay"
	_pause_panel = pop["panel"] as PanelContainer
	var close_b: Button = pop["close_btn"] as Button
	close_b.text = "Tiếp Tục"
	close_b.pressed.connect(func() -> void: _is_paused = false)
	add_child(_pause_overlay)

	var body: VBoxContainer = pop["body"] as VBoxContainer
	var resume_b: Button = UiKit.make_button("Tiếp Tục Chiến Đấu", "primary", "", Vector2(0.0, 72.0))
	resume_b.pressed.connect(func() -> void:
		_is_paused = false
		_pause_overlay.visible = false
	)
	body.add_child(resume_b)

	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	body.add_child(row)

	var skip_b: Button = UiKit.make_button("Xem Kết Quả", "secondary", "", Vector2(0.0, 64.0))
	skip_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	skip_b.pressed.connect(func() -> void:
		_is_paused = false
		_pause_overlay.visible = false
		_on_skip_pressed()
	)
	row.add_child(skip_b)

	var surr_b: Button = UiKit.make_button("Đầu Hàng", "danger", "", Vector2(0.0, 64.0))
	surr_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	surr_b.pressed.connect(func() -> void:
		_is_paused = false
		_pause_overlay.visible = false
		_on_retreat_pressed()
	)
	row.add_child(surr_b)


func _populate_damage_stats() -> void:
	for c: Node in damage_stats_vbox.get_children():
		damage_stats_vbox.remove_child(c)
		c.queue_free()

	var dmg_by_uid: Dictionary = {}
	var heal_by_uid: Dictionary = {}
	for uid_v: Variant in _unit_meta.keys():
		var uid: String = str(uid_v)
		if int((_unit_meta[uid] as Dictionary).get("team", 1)) == 0:
			dmg_by_uid[uid] = 0
			heal_by_uid[uid] = 0

	for raw_ev: Variant in _battle_result.get("events", []):
		var ev: BattleEvent = raw_ev as BattleEvent
		if ev == null:
			continue
		if (ev.type == BattleEvent.Type.DAMAGE or ev.type == BattleEvent.Type.BURN_TICK) and dmg_by_uid.has(ev.actor_id):
			dmg_by_uid[ev.actor_id] = int(dmg_by_uid[ev.actor_id]) + ev.amount
		elif ev.type == BattleEvent.Type.HEAL and heal_by_uid.has(ev.actor_id):
			heal_by_uid[ev.actor_id] = int(heal_by_uid[ev.actor_id]) + ev.amount

	var max_dmg: int = 1
	var uids: Array[String] = []
	for u_v: Variant in dmg_by_uid.keys():
		var uid: String = str(u_v)
		uids.append(uid)
		max_dmg = maxi(max_dmg, int(dmg_by_uid[uid]))
	uids.sort_custom(func(a: String, b: String) -> bool: return int(dmg_by_uid[a]) > int(dmg_by_uid[b]))

	var bar_bg: StyleBoxFlat = StyleBoxFlat.new()
	bar_bg.bg_color = Color(0.06, 0.08, 0.14, 1.0)
	bar_bg.set_corner_radius_all(4)
	var bar_fill: StyleBoxFlat = StyleBoxFlat.new()
	bar_fill.bg_color = UiThemeHelper.COL_GOLD_BORDER
	bar_fill.set_corner_radius_all(4)

	for uid: String in uids:
		var meta: Dictionary = _unit_meta[uid] as Dictionary
		var d_val: int = int(dmg_by_uid[uid])
		var h_val: int = int(heal_by_uid[uid])
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)

		var ic: TextureRect = TextureRect.new()
		ic.custom_minimum_size = Vector2(36.0, 36.0)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.texture = GameState.get_hero_portrait_texture(str(meta.get("hero_id", "")))
		row.add_child(ic)

		var nm: Label = Label.new()
		nm.custom_minimum_size = Vector2(140.0, 0.0)
		nm.text = str(meta.get("name", uid))
		nm.clip_text = true
		nm.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		nm.add_theme_font_size_override("font_size", 17)
		nm.add_theme_color_override("font_color", UiThemeHelper.COL_PARCHMENT_BG)
		row.add_child(nm)

		var bar: ProgressBar = ProgressBar.new()
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bar.custom_minimum_size = Vector2(140.0, 14.0)
		bar.max_value = float(max_dmg)
		bar.value = float(d_val)
		bar.show_percentage = false
		bar.add_theme_stylebox_override("background", bar_bg)
		bar.add_theme_stylebox_override("fill", bar_fill)
		row.add_child(bar)

		var val_l: Label = Label.new()
		val_l.custom_minimum_size = Vector2(145.0, 0.0)
		val_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		var h_str: String = "  +%s HP" % UiFormat.compact_short(h_val) if h_val > 0 else ""
		val_l.text = "%s ST%s" % [UiFormat.compact_number(d_val), h_str]
		val_l.add_theme_font_size_override("font_size", 16)
		val_l.add_theme_color_override("font_color", UiThemeHelper.COL_GOLD_BORDER)
		row.add_child(val_l)

		damage_stats_vbox.add_child(row)


func _update_speed_button() -> void:
	speed_btn.text = "x3" if _speed_mult >= 2.5 else ("x2" if _speed_mult >= 1.5 else "x1")


func _on_skip_pressed() -> void:
	if _result_shown:
		return
	_playback_token += 1
	_clear_overlays_and_vfx()
	var events_list: Array = _battle_result.get("events", [])
	for raw_ev: Variant in events_list:
		var ev: BattleEvent = raw_ev as BattleEvent
		if ev == null:
			continue
		if ev.type == BattleEvent.Type.ROUND_START:
			round_label.text = "Hiệp %d / %d" % [ev.round_num, BattleEngine.MAX_ROUNDS]
		elif ev.type == BattleEvent.Type.UNIT_ACTION:
			if ev.status_type != GameEnums.StatusType.STUN:
				summoner_bar.value = float(ev.summoner_rage)
				summoner_label.text = "Linh Chủ Nộ: %d/100" % ev.summoner_rage
			var av: Control = _unit_views.get(ev.actor_id, null) as Control
			if av != null and is_instance_valid(av):
				av.call("update_rage", ev.actor_rage)
		elif ev.type == BattleEvent.Type.SUMMONER_SKILL:
			summoner_bar.value = 0.0
			summoner_label.text = "Linh Chủ Nộ: 0/100"
		elif ev.type == BattleEvent.Type.DAMAGE or ev.type == BattleEvent.Type.HEAL or ev.type == BattleEvent.Type.STATUS_APPLY or ev.type == BattleEvent.Type.STATUS_EXPIRE or ev.type == BattleEvent.Type.BURN_TICK:
			var v: Control = _unit_views.get(ev.target_id, null) as Control
			if v != null and is_instance_valid(v):
				v.call("update_vitals", ev.target_hp, ev.target_max_hp, ev.target_shield, ev.target_rage, ev.target_status_tags, false)
		elif ev.type == BattleEvent.Type.UNIT_DIE:
			var dv: Control = _unit_views.get(ev.target_id, null) as Control
			if dv != null and is_instance_valid(dv):
				dv.call("mark_dead", false, 1.0)
	_show_battle_result()


func _lock_result_buttons() -> void:
	result_overlay.visible = false
	next_btn.disabled = true
	retry_btn.disabled = true
	home_btn.disabled = true
	go_heroes_btn.disabled = true
	go_formation_btn.disabled = true


func _on_next_pressed() -> void:
	_playback_token += 1
	_lock_result_buttons()
	_clear_overlays_and_vfx()
	if _is_campaign:
		start_campaign_stage(mini(GameState.get_total_stages(), _current_stage_id + 1))
	elif _custom_config.has("on_next"):
		(_custom_config["on_next"] as Callable).call()


func _on_retry_pressed() -> void:
	_playback_token += 1
	_lock_result_buttons()
	_clear_overlays_and_vfx()
	if _is_campaign:
		start_campaign_stage(_current_stage_id)
	elif _custom_config.has("on_retry"):
		(_custom_config["on_retry"] as Callable).call()


func _on_home_pressed() -> void:
	_playback_token += 1
	if _surrender_overlay != null:
		_surrender_overlay.visible = false
	_lock_result_buttons()
	_clear_overlays_and_vfx()
	battle_closed.emit()


func _on_retreat_pressed() -> void:
	if _result_shown:
		_on_home_pressed()
		return
	if _surrender_overlay != null:
		UiThemeHelper.pop_in_popup(_surrender_overlay, _surrender_panel)


func request_back_action() -> bool:
	if elem_help_popup != null and elem_help_popup.visible:
		elem_help_popup.visible = false
		return true
	if _pause_overlay != null and _pause_overlay.visible:
		_is_paused = false
		_pause_overlay.visible = false
		return true
	if _surrender_overlay != null and _surrender_overlay.visible:
		_surrender_overlay.visible = false
		return true
	if _result_shown:
		_on_home_pressed()
		return true
	_on_retreat_pressed()
	return true


func _build_surrender_dialog() -> void:
	_surrender_overlay = Control.new()
	_surrender_overlay.name = "SurrenderOverlay"
	_surrender_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_surrender_overlay.visible = false
	_surrender_overlay.z_index = 95
	add_child(_surrender_overlay)

	var dim: ColorRect = ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.02, 0.04, 0.78)
	_surrender_overlay.add_child(dim)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_surrender_overlay.add_child(center)

	_surrender_panel = PanelContainer.new()
	_surrender_panel.custom_minimum_size = Vector2(540.0, 0.0)
	UiThemeHelper.apply_parchment_panel(_surrender_panel, 16)
	center.add_child(_surrender_panel)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	_surrender_panel.add_child(vb)

	var ttl: Label = Label.new()
	ttl.text = "XÁC NHẬN RỜI TRẬN"
	ttl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ttl.add_theme_font_size_override("font_size", 24)
	ttl.add_theme_color_override("font_color", Color(0.76, 0.18, 0.16, 1.0))
	vb.add_child(ttl)

	var msg: Label = Label.new()
	msg.text = "Kết quả trận đấu đã được chốt ngay khi khai chiến (không thể thoát để né thua và không mất thưởng nếu thắng).\nBạn muốn làm gì?"
	msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	msg.add_theme_font_size_override("font_size", 16)
	msg.add_theme_color_override("font_color", UiThemeHelper.COL_INK_DARK)
	vb.add_child(msg)

	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	vb.add_child(row)

	var resume_btn: Button = Button.new()
	resume_btn.custom_minimum_size = Vector2(0, 48)
	resume_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	resume_btn.text = "Tiếp Tục Xem"
	UiThemeHelper.apply_bronze_button(resume_btn)
	resume_btn.pressed.connect(func() -> void: _surrender_overlay.visible = false)
	row.add_child(resume_btn)

	var skip_show_btn: Button = Button.new()
	skip_show_btn.custom_minimum_size = Vector2(0, 48)
	skip_show_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	skip_show_btn.text = "Xem Kết Quả"
	UiThemeHelper.apply_teal_cta(skip_show_btn)
	skip_show_btn.pressed.connect(func() -> void:
		_surrender_overlay.visible = false
		_on_skip_pressed()
	)
	row.add_child(skip_show_btn)

	var leave_btn: Button = Button.new()
	leave_btn.custom_minimum_size = Vector2(0, 48)
	leave_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	leave_btn.text = "Rời Trận Ngay"
	UiThemeHelper.apply_bronze_button(leave_btn)
	leave_btn.pressed.connect(_on_home_pressed)
	row.add_child(leave_btn)


func _pulse_banner(col: Color) -> void:
	if not is_inside_tree():
		return
	if _banner_tween != null and _banner_tween.is_valid():
		_banner_tween.kill()
	center_banner.visible = true
	center_banner.modulate.a = 1.0
	center_banner.scale = Vector2.ONE
	center_banner.pivot_offset = center_banner.size * 0.5
	skill_banner_label.add_theme_color_override("font_color", col)
	var spd: float = maxf(1.0, _speed_mult)
	var dur: float = 0.12 / spd
	_banner_tween = create_tween()
	if _banner_tween == null:
		return
	_banner_tween.tween_property(center_banner, "scale", Vector2(1.08, 1.12), dur)
	_banner_tween.tween_property(center_banner, "scale", Vector2.ONE, dur)
	_banner_tween.tween_interval(0.55 / spd)
	_banner_tween.tween_property(center_banner, "modulate:a", 0.0, 0.18 / spd)


func _shake_arena(intensity: float) -> void:
	if not is_inside_tree() or AudioManager.reduce_motion:
		return
	if not _arena_origin_captured:
		_capture_arena_origin()
	if _shake_tween != null and _shake_tween.is_valid():
		_shake_tween.kill()
	arena_area.position.x = _arena_origin_x
	var dur: float = 0.04 / maxf(1.0, _speed_mult)
	_shake_tween = create_tween()
	_shake_tween.tween_property(arena_area, "position:x", _arena_origin_x + intensity, dur)
	_shake_tween.tween_property(arena_area, "position:x", _arena_origin_x - intensity, dur)
	_shake_tween.tween_property(arena_area, "position:x", _arena_origin_x, dur)


func _zoom_punch_arena(target_scale: float) -> void:
	if not is_inside_tree() or arena_area == null or AudioManager.reduce_motion:
		return
	if _zoom_tween != null and _zoom_tween.is_valid():
		_zoom_tween.kill()
	arena_area.pivot_offset = arena_area.size * 0.5
	var spd: float = maxf(1.0, _speed_mult)
	_zoom_tween = create_tween()
	_zoom_tween.tween_property(arena_area, "scale", Vector2(target_scale, target_scale), 0.07 / spd).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_zoom_tween.tween_property(arena_area, "scale", Vector2.ONE, 0.15 / spd).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _flash_impact(flash_col: Color) -> void:
	if not is_inside_tree() or impact_flash == null or AudioManager.reduce_motion:
		return
	if _flash_tween != null and _flash_tween.is_valid():
		_flash_tween.kill()
	impact_flash.visible = true
	impact_flash.color = flash_col
	var dur: float = 0.16 / maxf(1.0, _speed_mult)
	_flash_tween = create_tween()
	_flash_tween.tween_property(impact_flash, "color:a", 0.0, dur)
	_flash_tween.tween_callback(func() -> void: impact_flash.visible = false)


func _play_hero_cast_cutin(meta: Dictionary, skill_name: String) -> void:
	if not is_inside_tree():
		return
	if _hero_cutin_tween != null and _hero_cutin_tween.is_valid():
		_hero_cutin_tween.kill()

	var el: GameEnums.Element = meta["element"] as GameEnums.Element
	var el_col: Color = GameEnums.element_color(el)
	var hid: String = str(meta["hero_id"])
	var rar: GameEnums.Rarity = meta["rarity"] as GameEnums.Rarity

	var band_style: StyleBoxFlat = UiThemeHelper.make_panel_style(
		Color(el_col.r * 0.22 + 0.05, el_col.g * 0.22 + 0.04, el_col.b * 0.22 + 0.05, 0.90),
		el_col.lightened(0.25),
		14,
		3,
		12
	)
	hero_cast_band.add_theme_stylebox_override("panel", band_style)

	hero_cast_portrait.texture = AssetContract.get_cast_pose_texture(hid)
	hero_cast_portrait.flip_h = int(meta["team"]) == 1
	hero_cast_hero_title.text = "%s • %s (%s)" % [GameEnums.rarity_to_string(rar), str(meta["name"]).to_upper(), GameEnums.element_to_vi(el)]
	hero_cast_hero_title.add_theme_color_override("font_color", el_col.lightened(0.35))
	hero_cast_skill_title.text = skill_name.to_upper()

	hero_cast_cut_in.visible = true
	hero_cast_cut_in.modulate = Color(1, 1, 1, 0)
	var start_x: float = -70.0 if int(meta["team"]) == 0 else 70.0
	hero_cast_cut_in.position.x = start_x

	# Rút ngắn gọn hơn nữa ở tốc độ x2/x3 để không cản nhịp trận
	var spd: float = maxf(1.0, _speed_mult)
	var hold_base: float = 0.18 if spd >= 2.0 else 0.28
	var in_dur: float = 0.10 / spd
	var hold_dur: float = hold_base / spd
	var out_dur: float = 0.12 / spd

	_hero_cutin_tween = create_tween()
	_hero_cutin_tween.tween_property(hero_cast_cut_in, "modulate:a", 1.0, in_dur)
	_hero_cutin_tween.parallel().tween_property(hero_cast_cut_in, "position:x", 0.0, in_dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_hero_cutin_tween.tween_interval(hold_dur)
	_hero_cutin_tween.tween_property(hero_cast_cut_in, "modulate:a", 0.0, out_dur)
	_hero_cutin_tween.parallel().tween_property(hero_cast_cut_in, "position:x", -start_x * 0.5, out_dur)
	_hero_cutin_tween.tween_callback(func() -> void:
		hero_cast_cut_in.visible = false
		hero_cast_cut_in.position.x = 0.0
	)


func _play_summoner_cutin(skill_name: String) -> void:
	if not is_inside_tree() or cut_in_tex.texture == null:
		return
	if _cutin_tween != null and _cutin_tween.is_valid():
		_cutin_tween.kill()
	cut_in_label.text = skill_name.to_upper()
	summoner_cut_in.visible = true
	summoner_cut_in.modulate = Color(1, 1, 1, 0)
	var dur: float = 0.16 / maxf(1.0, _speed_mult)
	var hold: float = 0.24 / maxf(1.0, _speed_mult)
	_cutin_tween = create_tween()
	_cutin_tween.tween_property(summoner_cut_in, "modulate:a", 1.0, dur)
	_cutin_tween.tween_interval(hold)
	_cutin_tween.tween_property(summoner_cut_in, "modulate:a", 0.0, dur)
	_cutin_tween.tween_callback(func() -> void: summoner_cut_in.visible = false)
