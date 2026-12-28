extends Control

signal battle_closed

const UNIT_VIEW_SCENE: PackedScene = preload("res://scenes/components/battle_unit_view.tscn")

var _speed_mult: float = 1.0
var _playback_token: int = 0
var _shake_tween: Tween = null
var _battle_result: Dictionary = {}
var _unit_views: Dictionary = {} # unit_id -> Control (BattleUnitView)
var _log_lines: Array[String] = []
var _current_stage_id: int = 1
var _custom_config: Dictionary = {}
var _is_campaign: bool = true

@onready var backdrop: FantasyBackdrop = $Backdrop
@onready var header_panel: PanelContainer = $MainVBox/HeaderPanel
@onready var summoner_portrait: TextureRect = $MainVBox/HeaderPanel/HeaderRow/SummonerPortrait
@onready var summoner_label: Label = $MainVBox/HeaderPanel/HeaderRow/SummonerBox/SummonerLabel
@onready var summoner_bar: ProgressBar = $MainVBox/HeaderPanel/HeaderRow/SummonerBox/SummonerRageBar
@onready var title_label: Label = $MainVBox/HeaderPanel/HeaderRow/CenterBox/TitleLabel
@onready var round_label: Label = $MainVBox/HeaderPanel/HeaderRow/CenterBox/RoundLabel
@onready var elem_help_btn: Button = $MainVBox/HeaderPanel/HeaderRow/ElemHelpBtn
@onready var speed_btn: Button = $MainVBox/HeaderPanel/HeaderRow/SpeedBtn
@onready var skip_btn: Button = $MainVBox/HeaderPanel/HeaderRow/SkipBtn
@onready var retreat_btn: Button = $MainVBox/HeaderPanel/HeaderRow/RetreatBtn

@onready var arena_area: HBoxContainer = $MainVBox/ArenaArea
@onready var player_back_col: VBoxContainer = $MainVBox/ArenaArea/PlayerBackCol
@onready var player_front_col: VBoxContainer = $MainVBox/ArenaArea/PlayerFrontCol
@onready var center_banner: PanelContainer = $MainVBox/ArenaArea/CenterSpacer/CenterBanner
@onready var skill_banner_label: Label = $MainVBox/ArenaArea/CenterSpacer/CenterBanner/SkillBannerLabel
@onready var enemy_front_col: VBoxContainer = $MainVBox/ArenaArea/EnemyFrontCol
@onready var enemy_back_col: VBoxContainer = $MainVBox/ArenaArea/EnemyBackCol

@onready var aura_badge_label: Label = $MainVBox/BottomBar/Row/AuraBadgeLabel
@onready var log_label: Label = $MainVBox/BottomBar/Row/LogLabel
@onready var elem_help_popup: PanelContainer = $ElemHelpPopup
@onready var summoner_cut_in: Control = $SummonerCutIn
@onready var cut_in_tex: TextureRect = $SummonerCutIn/CutInTex
@onready var cut_in_label: Label = $SummonerCutIn/CutInLabel

@onready var result_overlay: Control = $ResultOverlay
@onready var result_panel: PanelContainer = $ResultOverlay/Center/Panel
@onready var result_title: Label = $ResultOverlay/Center/Panel/VBox/ResultTitle
@onready var result_detail: Label = $ResultOverlay/Center/Panel/VBox/ResultDetail
@onready var reward_label: Label = $ResultOverlay/Center/Panel/VBox/RewardPanel/RewardLabel
@onready var next_btn: Button = $ResultOverlay/Center/Panel/VBox/BtnRow/NextBtn
@onready var retry_btn: Button = $ResultOverlay/Center/Panel/VBox/BtnRow/RetryBtn
@onready var home_btn: Button = $ResultOverlay/Center/Panel/VBox/BtnRow/HomeBtn


func _ready() -> void:
	backdrop.set_backdrop("battle", "battle_arena")
	summoner_portrait.texture = GameState.get_hero_portrait_texture("summoner_main")
	cut_in_tex.texture = GameState.get_hero_portrait_texture("summoner_ult_cutin")
	summoner_cut_in.visible = false
	UiThemeHelper.apply_dark_hud_panel(header_panel, 8)
	UiThemeHelper.apply_parchment_panel(result_panel, 16)
	UiThemeHelper.apply_teal_cta(next_btn)
	UiThemeHelper.apply_bronze_button(retry_btn)
	UiThemeHelper.apply_bronze_button(home_btn)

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
	speed_btn.pressed.connect(_on_speed_pressed)
	skip_btn.pressed.connect(_on_skip_pressed)
	retreat_btn.pressed.connect(_on_home_pressed)
	next_btn.pressed.connect(_on_next_pressed)
	retry_btn.pressed.connect(_on_retry_pressed)
	home_btn.pressed.connect(_on_home_pressed)
	result_overlay.visible = false
	elem_help_popup.visible = false
	_update_speed_button()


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


func _run_and_play(header_text: String, player_units: Array[BattleUnit], enemy_units: Array[BattleUnit]) -> void:
	_playback_token += 1
	var my_token: int = _playback_token

	result_overlay.visible = false
	elem_help_popup.visible = false
	skip_btn.disabled = false
	_log_lines.clear()
	log_label.text = "Đang vào trận..."
	title_label.text = header_text
	round_label.text = "Hiệp 1 / %d" % BattleEngine.MAX_ROUNDS
	skill_banner_label.text = "⚔ GIAO CHIẾN ⚔"
	summoner_bar.max_value = 100.0
	summoner_bar.value = 0.0
	summoner_label.text = "Linh Chủ Nộ: 0/100"
	var aura: Dictionary = GameState.get_formation_aura()
	aura_badge_label.text = "Aura: %s" % str(aura["name"])

	var engine: BattleEngine = BattleEngine.new()
	_battle_result = engine.run_battle(player_units, enemy_units)
	_build_board(_battle_result["initial_snapshots"])
	_play_events_async(my_token)


func _build_board(initial_snapshots: Array) -> void:
	_unit_views.clear()
	for col: VBoxContainer in [player_back_col, player_front_col, enemy_front_col, enemy_back_col]:
		for child: Node in col.get_children():
			child.queue_free()

	var snap_by_key: Dictionary = {}
	for raw_snap: Variant in initial_snapshots:
		if raw_snap is Dictionary:
			var snap: Dictionary = raw_snap
			snap_by_key["%d_%d" % [int(snap["team"]), int(snap["slot"])]] = snap

	# Đội Ta bên TRÁI: Hàng sau ngoài trái, Hàng trước sát giữa sân
	var p_back: Array[int] = FormationSynergy.get_back_slots(GameState.formation_preset)
	var p_front: Array[int] = FormationSynergy.get_front_slots(GameState.formation_preset)
	_populate_col(player_back_col, 0, p_back, snap_by_key)
	_populate_col(player_front_col, 0, p_front, snap_by_key)

	# Đội Địch bên PHẢI: Hàng trước sát giữa sân, Hàng sau ngoài phải
	var e_front: Array[int] = [0, 1]
	var e_back: Array[int] = [2, 3, 4]
	_populate_col(enemy_front_col, 1, e_front, snap_by_key)
	_populate_col(enemy_back_col, 1, e_back, snap_by_key)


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


func _play_events_async(token: int) -> void:
	var events_list: Array = _battle_result.get("events", [])
	await get_tree().create_timer(0.32 / _speed_mult).timeout
	if token != _playback_token:
		return

	for raw_ev: Variant in events_list:
		if token != _playback_token:
			return
		var ev: BattleEvent = raw_ev as BattleEvent
		if ev == null:
			continue
		var wait_sec: float = _apply_event_to_ui(ev)
		if wait_sec > 0.0:
			await get_tree().create_timer(wait_sec / _speed_mult).timeout
			if token != _playback_token:
				return


func _apply_event_to_ui(ev: BattleEvent) -> float:
	if not ev.log_text.is_empty():
		_append_log(ev.log_text)

	match ev.type:
		BattleEvent.Type.BATTLE_START:
			return 0.22
		BattleEvent.Type.ROUND_START:
			round_label.text = "Hiệp %d / %d" % [ev.round_num, BattleEngine.MAX_ROUNDS]
			skill_banner_label.text = "HIỆP %d" % ev.round_num
			return 0.26
		BattleEvent.Type.UNIT_ACTION:
			summoner_bar.value = float(ev.summoner_rage)
			summoner_label.text = "Linh Chủ Nộ: %d/100" % ev.summoner_rage
			var actor_view: Control = _unit_views.get(ev.actor_id, null) as Control
			if actor_view != null:
				actor_view.call("update_rage", ev.actor_rage)
				actor_view.call("play_attack_lunge", ev.is_skill, _speed_mult)
			if ev.is_skill:
				skill_banner_label.text = "★ %s ★" % ev.skill_name
				_pulse_banner(Color(1.0, 0.88, 0.36, 1.0))
				return 0.38
			return 0.20
		BattleEvent.Type.SUMMONER_SKILL:
			summoner_bar.value = 0.0
			summoner_label.text = "Linh Chủ Nộ: 0/100"
			skill_banner_label.text = "⚡ %s ⚡" % ev.skill_name
			_pulse_banner(Color(0.34, 0.96, 0.92, 1.0))
			_play_summoner_cutin(ev.skill_name)
			_shake_arena(10.0)
			return 0.72
		BattleEvent.Type.DAMAGE:
			var target_view: Control = _unit_views.get(ev.target_id, null) as Control
			if target_view != null:
				target_view.call("update_vitals", ev.target_hp, ev.target_max_hp, ev.target_shield, ev.target_rage, ev.target_status_tags, true)
				target_view.call("play_hit_flash", ev.is_crit, _speed_mult)
				if ev.is_crit:
					_shake_arena(6.0)
				var txt: String = "-%d" % ev.amount
				if ev.is_crit:
					txt = "CRIT -%d!" % ev.amount
				elif ev.elem_advantage > 0:
					txt = "-%d (Khắc)" % ev.amount
				var col: Color = Color(1.0, 0.82, 0.22, 1.0) if ev.is_crit else (
					Color(1.0, 0.52, 0.32, 1.0) if ev.elem_advantage > 0 else Color(0.99, 0.96, 0.94, 1.0)
				)
				target_view.call("spawn_floating_text", txt, col, ev.is_crit, _speed_mult)
			return 0.22
		BattleEvent.Type.HEAL:
			var heal_view: Control = _unit_views.get(ev.target_id, null) as Control
			if heal_view != null:
				heal_view.call("update_vitals", ev.target_hp, ev.target_max_hp, ev.target_shield, ev.target_rage, ev.target_status_tags, true)
				heal_view.call("spawn_floating_text", "+%d" % ev.amount, Color(0.34, 0.96, 0.56, 1.0), false, _speed_mult)
			return 0.20
		BattleEvent.Type.STATUS_APPLY:
			var st_view: Control = _unit_views.get(ev.target_id, null) as Control
			if st_view != null:
				st_view.call("update_vitals", ev.target_hp, ev.target_max_hp, ev.target_shield, ev.target_rage, ev.target_status_tags, true)
				st_view.call("spawn_floating_text", "+%s" % BattleEngine.status_label(ev.status_type), Color(0.54, 0.86, 1.0, 1.0), false, _speed_mult)
			return 0.14
		BattleEvent.Type.BURN_TICK:
			var burn_view: Control = _unit_views.get(ev.target_id, null) as Control
			if burn_view != null:
				burn_view.call("update_vitals", ev.target_hp, ev.target_max_hp, ev.target_shield, ev.target_rage, ev.target_status_tags, true)
				burn_view.call("spawn_floating_text", "-%d" % ev.amount, Color(1.0, 0.45, 0.20, 1.0), false, _speed_mult)
			return 0.16
		BattleEvent.Type.UNIT_DIE:
			var dead_view: Control = _unit_views.get(ev.target_id, null) as Control
			if dead_view != null:
				dead_view.call("mark_dead")
			return 0.18
		BattleEvent.Type.BATTLE_END:
			_show_battle_result()
			return 0.0
		_:
			return 0.0


func _append_log(line: String) -> void:
	_log_lines.append(line)
	if _log_lines.size() > 2:
		_log_lines.remove_at(0)
	log_label.text = "  •  ".join(_log_lines)


func _show_battle_result() -> void:
	skip_btn.disabled = true
	var won: bool = int(_battle_result.get("winner_team", 1)) == 0
	var rounds: int = int(_battle_result.get("rounds", 0))

	if won:
		result_title.text = "CHIẾN THẮNG!"
		result_title.add_theme_color_override("font_color", Color(0.76, 0.48, 0.06, 1.0))
	else:
		result_title.text = "THẤT BẠI"
		result_title.add_theme_color_override("font_color", Color(0.76, 0.18, 0.16, 1.0))

	result_detail.text = "Kết thúc sau %d / %d hiệp." % [rounds, BattleEngine.MAX_ROUNDS]

	if _is_campaign:
		if won:
			var reward: Dictionary = GameState.record_campaign_victory(_current_stage_id)
			var header_r: String = "THƯỞNG VƯỢT LẦN ĐẦU:" if bool(reward["is_first_clear"]) else "THƯỞNG ĐÁNH LẠI:"
			var parts: Array[String] = ["+%d Vàng" % int(reward["gold"]), "+%d Đá EXP" % int(reward["exp_stone"])]
			if int(reward["gems"]) > 0:
				parts.append("+%d Ngọc Linh" % int(reward["gems"]))
			if int(reward["tickets"]) > 0:
				parts.append("+%d Vé Triệu Hồi" % int(reward["tickets"]))
			reward_label.text = "%s\n%s" % [header_r, "   |   ".join(parts)]
			next_btn.visible = _current_stage_id < GameState.get_total_stages()
		else:
			reward_label.text = "Gợi ý: Hãy nâng cấp tướng, mặc trang bị đủ bộ hoặc đổi đội hình 2-3 / 3-2!"
			next_btn.visible = false
	else:
		if won and _custom_config.has("on_victory"):
			var cb: Callable = _custom_config["on_victory"]
			reward_label.text = str(cb.call())
		elif not won and _custom_config.has("on_defeat"):
			var dcb: Callable = _custom_config["on_defeat"]
			reward_label.text = str(dcb.call())
		else:
			reward_label.text = "Trận đấu kết thúc."
		next_btn.visible = won and bool(_custom_config.get("can_next", false))

	result_overlay.visible = true


func _on_speed_pressed() -> void:
	if _speed_mult < 1.5:
		_speed_mult = 2.0
	elif _speed_mult < 2.5:
		_speed_mult = 3.0
	else:
		_speed_mult = 1.0
	_update_speed_button()


func _update_speed_button() -> void:
	speed_btn.text = "x3" if _speed_mult >= 2.5 else ("x2" if _speed_mult >= 1.5 else "x1")


func _on_skip_pressed() -> void:
	_playback_token += 1
	var events_list: Array = _battle_result.get("events", [])
	for raw_ev: Variant in events_list:
		var ev: BattleEvent = raw_ev as BattleEvent
		if ev == null:
			continue
		if ev.type == BattleEvent.Type.ROUND_START:
			round_label.text = "Hiệp %d / %d" % [ev.round_num, BattleEngine.MAX_ROUNDS]
		elif ev.type == BattleEvent.Type.DAMAGE or ev.type == BattleEvent.Type.HEAL or ev.type == BattleEvent.Type.STATUS_APPLY or ev.type == BattleEvent.Type.BURN_TICK:
			var v: Control = _unit_views.get(ev.target_id, null) as Control
			if v != null:
				v.call("update_vitals", ev.target_hp, ev.target_max_hp, ev.target_shield, ev.target_rage, ev.target_status_tags, false)
		elif ev.type == BattleEvent.Type.UNIT_DIE:
			var dv: Control = _unit_views.get(ev.target_id, null) as Control
			if dv != null:
				dv.call("mark_dead")
	_show_battle_result()


func _on_next_pressed() -> void:
	if _is_campaign:
		start_campaign_stage(mini(GameState.get_total_stages(), _current_stage_id + 1))
	elif _custom_config.has("on_next"):
		(_custom_config["on_next"] as Callable).call()


func _on_retry_pressed() -> void:
	if _is_campaign:
		start_campaign_stage(_current_stage_id)
	elif _custom_config.has("on_retry"):
		(_custom_config["on_retry"] as Callable).call()


func _on_home_pressed() -> void:
	_playback_token += 1
	battle_closed.emit()


func _pulse_banner(col: Color) -> void:
	if not is_inside_tree():
		return
	center_banner.pivot_offset = center_banner.size * 0.5
	skill_banner_label.add_theme_color_override("font_color", col)
	var dur: float = 0.14 / maxf(1.0, _speed_mult)
	var tw: Tween = create_tween()
	tw.tween_property(center_banner, "scale", Vector2(1.08, 1.12), dur)
	tw.tween_property(center_banner, "scale", Vector2.ONE, dur)


func _shake_arena(intensity: float) -> void:
	if not is_inside_tree():
		return
	if _shake_tween != null and _shake_tween.is_valid():
		_shake_tween.kill()
	arena_area.position.x = 0.0
	var dur: float = 0.045 / maxf(1.0, _speed_mult)
	_shake_tween = create_tween()
	_shake_tween.tween_property(arena_area, "position:x", intensity, dur)
	_shake_tween.tween_property(arena_area, "position:x", -intensity, dur)
	_shake_tween.tween_property(arena_area, "position:x", 0.0, dur)


func _play_summoner_cutin(skill_name: String) -> void:
	if not is_inside_tree() or cut_in_tex.texture == null:
		return
	cut_in_label.text = "⚡ %s ⚡" % skill_name.to_upper()
	summoner_cut_in.visible = true
	summoner_cut_in.modulate = Color(1, 1, 1, 0)
	var dur: float = 0.22 / maxf(1.0, _speed_mult)
	var hold: float = 0.34 / maxf(1.0, _speed_mult)
	var tw: Tween = create_tween()
	tw.tween_property(summoner_cut_in, "modulate:a", 1.0, dur)
	tw.tween_interval(hold)
	tw.tween_property(summoner_cut_in, "modulate:a", 0.0, dur)
	tw.tween_callback(func() -> void: summoner_cut_in.visible = false)
