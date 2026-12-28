extends Control

const HOME_SCREEN_SCENE: PackedScene = preload("res://scenes/screens/home_screen.tscn")
const HERO_LIST_SCREEN_SCENE: PackedScene = preload("res://scenes/screens/hero_list_screen.tscn")
const FORMATION_SCREEN_SCENE: PackedScene = preload("res://scenes/screens/formation_screen.tscn")
const SUMMON_SCREEN_SCENE: PackedScene = preload("res://scenes/screens/summon_screen.tscn")
const INVENTORY_SCREEN_SCENE: PackedScene = preload("res://scenes/screens/inventory_screen.tscn")
const QUEST_SCREEN_SCENE: PackedScene = preload("res://scenes/screens/quest_screen.tscn")
const TOWER_SCREEN_SCENE: PackedScene = preload("res://scenes/modes/tower_screen.tscn")
const ARENA_SCREEN_SCENE: PackedScene = preload("res://scenes/modes/arena_screen.tscn")
const BATTLE_SCREEN_SCENE: PackedScene = preload("res://scenes/screens/battle_screen.tscn")

const TAB_ORDER: Array[String] = ["home", "heroes", "formation", "summon", "inventory", "quest"]

var _current_tab: String = ""
var _current_screen: Node = null
var _mode_screen: Control = null
var _prebattle_screen: Control = null
var _battle_screen: Control = null
var _tab_tween: Tween = null
var _fx_overlay: Control = null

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
	UiThemeHelper.apply_dark_hud_panel(bottom_nav, 8)
	summoner_avatar.texture = GameState.get_hero_portrait_texture("summoner_main")
	gold_icon.texture = GameState.get_ui_icon("currency_gold")
	exp_icon.texture = GameState.get_ui_icon("currency_exp")
	gem_icon.texture = GameState.get_ui_icon("currency_gem")
	ticket_icon.texture = GameState.get_ui_icon("currency_ticket")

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
	GameState.quests_changed.connect(_refresh_top_bar_meta)

	_apply_safe_area()
	get_viewport().size_changed.connect(_apply_safe_area)

	_setup_audio_controls()
	AudioManager.play_bgm("bgm_lobby", 0.35)

	_on_state_loaded()
	switch_tab("home")


func _setup_audio_controls() -> void:
	audio_popup.visible = false
	audio_popup.z_index = 110
	UiThemeHelper.apply_teal_cta(shop_btn)
	shop_btn.pressed.connect(func() -> void: shop_popup.call("open_popup"))
	UiThemeHelper.apply_bronze_button(audio_btn)
	UiThemeHelper.apply_parchment_panel(audio_panel, 16)
	UiThemeHelper.apply_bronze_button(mute_toggle_btn)
	UiThemeHelper.apply_teal_cta(close_audio_btn)
	audio_title.add_theme_color_override("font_color", UiThemeHelper.COL_INK_DARK)
	bgm_lbl.add_theme_color_override("font_color", UiThemeHelper.COL_INK_DARK)
	sfx_lbl.add_theme_color_override("font_color", UiThemeHelper.COL_INK_DARK)

	audio_btn.pressed.connect(func() -> void:
		_sync_audio_ui()
		UiThemeHelper.pop_in_popup(audio_popup, audio_panel)
	)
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


func _sync_audio_ui() -> void:
	var bgm_pct: int = int(round(AudioManager.bgm_volume * 100.0))
	var sfx_pct: int = int(round(AudioManager.sfx_volume * 100.0))
	bgm_lbl.text = "Nhạc nền: %d%%" % bgm_pct
	sfx_lbl.text = "Hiệu ứng: %d%%" % sfx_pct
	if not is_equal_approx(bgm_slider.value, float(bgm_pct)):
		bgm_slider.set_value_no_signal(float(bgm_pct))
	if not is_equal_approx(sfx_slider.value, float(sfx_pct)):
		sfx_slider.set_value_no_signal(float(sfx_pct))
	audio_btn.text = "🔇" if AudioManager.muted else "🔊"
	mute_toggle_btn.text = "Bật Tiếng" if AudioManager.muted else "Tắt Tiếng"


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
	gold_label.text = "%d" % _disp_gold
	exp_label.text = "%d" % _disp_exp
	gem_label.text = "%d" % _disp_gems
	ticket_label.text = "%d" % _disp_tickets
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
		lbl.text = "%d" % new_val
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
	if not is_inside_tree():
		lbl.text = "%d" % to_val
		return
	var prev: Tween = _currency_tweens.get(key, null) as Tween
	if prev != null and prev.is_valid():
		prev.kill()
	var tw: Tween = create_tween()
	_currency_tweens[key] = tw
	tw.tween_method(func(v: float) -> void:
		if is_instance_valid(lbl):
			lbl.text = "%d" % int(round(v))
	, float(from_val), float(to_val), 0.38).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _spawn_flying_reward_icons(icon_key: String, dest_icon: TextureRect, count: int) -> void:
	if _fx_overlay == null or not is_inside_tree() or dest_icon == null:
		return
	var tex: Texture2D = GameState.get_ui_icon(icon_key)
	if tex == null:
		return
	var origin: Vector2 = size * Vector2(0.50, 0.56)
	var dest: Vector2 = dest_icon.get_global_rect().get_center() - _fx_overlay.global_position

	for i: int in range(count):
		var sp: TextureRect = TextureRect.new()
		sp.texture = tex
		sp.custom_minimum_size = Vector2(28.0, 28.0)
		sp.size = Vector2(28.0, 28.0)
		sp.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		sp.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sp.pivot_offset = sp.size * 0.5
		var start_p: Vector2 = origin + Vector2(randf_range(-56.0, 56.0), randf_range(-34.0, 34.0))
		var ctrl_p: Vector2 = (start_p + dest) * 0.5 + Vector2(randf_range(-90.0, 90.0), randf_range(-70.0, 30.0))
		sp.position = start_p - sp.pivot_offset
		sp.scale = Vector2(0.4, 0.4)
		_fx_overlay.add_child(sp)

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
	power_label.text = "LC: %d" % GameState.get_formation_power()

	var can_pull_any: bool = GameState.summon_tickets >= 1 or GameState.gems >= GachaSystem.get_single_gem_cost()
	btn_summon.text = "Triệu Hồi"
	btn_quest.text = "Nhiệm Vụ"
	UiThemeHelper.set_red_dot(btn_summon, can_pull_any, 16.0, -4.0, 3.0)
	UiThemeHelper.set_red_dot(btn_quest, QuestSystem.has_claimable_anything(), 16.0, -4.0, 3.0)
	var first_rech_ready: bool = not GameState.redeemed_codes.has("SHOP_ONCE_FIRST_RECHARGE")
	UiThemeHelper.set_red_dot(shop_btn, first_rech_ready, 14.0, -3.0, 3.0)


func switch_tab(tab_name: String) -> void:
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
		"heroes":
			next_screen = HERO_LIST_SCREEN_SCENE.instantiate() as Control
		"formation":
			next_screen = FORMATION_SCREEN_SCENE.instantiate() as Control
		"summon":
			next_screen = SUMMON_SCREEN_SCENE.instantiate() as Control
		"inventory":
			next_screen = INVENTORY_SCREEN_SCENE.instantiate() as Control
		"quest":
			next_screen = QUEST_SCREEN_SCENE.instantiate() as Control
		_:
			next_screen = HOME_SCREEN_SCENE.instantiate() as Control

	if next_screen != null:
		screen_host.add_child(next_screen)
		_current_screen = next_screen
		_slide_fade_in_tab(next_screen, slide_dir, 0.18)

	_update_nav_buttons()


func _slide_fade_in_tab(ctrl: Control, slide_dir: float, duration: float = 0.18) -> void:
	if ctrl == null or not is_inside_tree():
		return
	ctrl.modulate.a = 0.0
	ctrl.position.x = 46.0 * slide_dir
	_tab_tween = create_tween()
	_tab_tween.set_parallel(true)
	_tab_tween.tween_property(ctrl, "modulate:a", 1.0, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tab_tween.tween_property(ctrl, "position:x", 0.0, duration).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _fade_in_control(ctrl: Control, duration: float = 0.16) -> void:
	if ctrl == null or not is_inside_tree():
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
	if main_layout.visible:
		call_deferred("_flush_pending_fly_rewards")


# === CHẾ ĐỘ THÁP LINH GIỚI ===

func open_tower_mode() -> void:
	if _mode_screen != null or _battle_screen != null:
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
	var arena: Control = ARENA_SCREEN_SCENE.instantiate() as Control
	add_child(arena)
	_mode_screen = arena
	_apply_safe_insets_to(arena)
	_sync_layout_visibility()
	_fade_in_control(arena, 0.16)
	arena.connect("arena_closed", _close_mode_screen)
	arena.connect("arena_battle_requested", open_arena_prebattle)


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
