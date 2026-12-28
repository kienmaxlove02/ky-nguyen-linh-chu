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

var _current_tab: String = ""
var _current_screen: Node = null
var _mode_screen: Control = null
var _prebattle_screen: Control = null
var _battle_screen: Control = null

var _pending_mode: String = "" # "campaign", "tower", "arena"
var _pending_stage_or_floor: int = 1
var _pending_arena_opponent: Dictionary = {}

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

	btn_home.pressed.connect(func() -> void: switch_tab("home"))
	btn_heroes.pressed.connect(func() -> void: switch_tab("heroes"))
	btn_formation.pressed.connect(func() -> void: switch_tab("formation"))
	btn_summon.pressed.connect(func() -> void: switch_tab("summon"))
	btn_inventory.pressed.connect(func() -> void: switch_tab("inventory"))
	btn_quest.pressed.connect(func() -> void: switch_tab("quest"))

	GameState.state_loaded.connect(_refresh_top_bar)
	GameState.resources_changed.connect(_refresh_top_bar)
	GameState.heroes_changed.connect(_refresh_top_bar)
	GameState.formation_changed.connect(_refresh_top_bar)
	GameState.quests_changed.connect(_refresh_top_bar)

	_refresh_top_bar()
	switch_tab("home")


func _refresh_top_bar() -> void:
	player_badge.text = "%s • Ải %d/%d" % [GameState.player_name, GameState.highest_stage_id, GameState.get_total_stages()]
	gold_label.text = "%d" % GameState.gold
	exp_label.text = "%d" % GameState.exp_stone
	gem_label.text = "%d" % GameState.gems
	ticket_label.text = "%d" % GameState.summon_tickets
	power_label.text = "LC: %d" % GameState.get_formation_power()

	var can_pull_any: bool = GameState.summon_tickets >= 1 or GameState.gems >= GachaSystem.get_single_gem_cost()
	btn_summon.text = "Triệu Hồi !" if can_pull_any else "Triệu Hồi"
	btn_quest.text = "Nhiệm Vụ !" if QuestSystem.has_claimable_anything() else "Nhiệm Vụ"


func switch_tab(tab_name: String) -> void:
	if _current_tab == tab_name and _current_screen != null:
		return
	_current_tab = tab_name

	if _current_screen != null:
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

	_update_nav_buttons()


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


# === CHẾ ĐỘ THÁP LINH GIỚI ===

func open_tower_mode() -> void:
	if _mode_screen != null or _battle_screen != null:
		return
	var tower: Control = TOWER_SCREEN_SCENE.instantiate() as Control
	add_child(tower)
	_mode_screen = tower
	tower.connect("tower_closed", _close_mode_screen)
	tower.connect("tower_battle_requested", open_tower_prebattle)


# === CHẾ ĐỘ ĐẤU TRƯỜNG AI ===

func open_arena_mode() -> void:
	if _mode_screen != null or _battle_screen != null:
		return
	var arena: Control = ARENA_SCREEN_SCENE.instantiate() as Control
	add_child(arena)
	_mode_screen = arena
	arena.connect("arena_closed", _close_mode_screen)
	arena.connect("arena_battle_requested", open_arena_prebattle)


func _close_mode_screen() -> void:
	if _mode_screen != null:
		_mode_screen.queue_free()
		_mode_screen = null
	_refresh_top_bar()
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
	pre.call("setup_prebattle_mode", title_txt, enemy_power, enemy_hint, enemy_units)
	pre.connect("prebattle_cancelled", _close_prebattle)
	pre.connect("prebattle_confirmed", _launch_pending_battle)


func _close_prebattle() -> void:
	if _prebattle_screen != null:
		_prebattle_screen.queue_free()
		_prebattle_screen = null
	_refresh_top_bar()


func _launch_pending_battle() -> void:
	if _prebattle_screen != null:
		_prebattle_screen.queue_free()
		_prebattle_screen = null

	match _pending_mode:
		"campaign":
			start_campaign_battle(_pending_stage_or_floor)
		"tower":
			_start_tower_battle(_pending_stage_or_floor)
		"arena":
			_start_arena_battle(_pending_arena_opponent)


func start_campaign_battle(stage_id: int) -> void:
	if _battle_screen != null:
		return
	var battle: Control = BATTLE_SCREEN_SCENE.instantiate() as Control
	add_child(battle)
	_battle_screen = battle
	battle.connect("battle_closed", _on_battle_closed)
	battle.call("start_campaign_stage", stage_id)


func _start_tower_battle(floor_num: int) -> void:
	if _battle_screen != null:
		return
	var battle: Control = BATTLE_SCREEN_SCENE.instantiate() as Control
	add_child(battle)
	_battle_screen = battle
	battle.connect("battle_closed", _on_battle_closed)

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
		_battle_screen.queue_free()
		_battle_screen = null
	_start_tower_battle(floor_num)


func _start_arena_battle(opponent: Dictionary) -> void:
	if _battle_screen != null:
		return
	var battle: Control = BATTLE_SCREEN_SCENE.instantiate() as Control
	add_child(battle)
	_battle_screen = battle
	battle.connect("battle_closed", _on_battle_closed)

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
		_battle_screen.queue_free()
		_battle_screen = null
	_start_arena_battle(opponent)


func _on_battle_closed() -> void:
	if _battle_screen != null:
		_battle_screen.queue_free()
		_battle_screen = null
	_refresh_top_bar()
	if _mode_screen != null and _mode_screen.has_method("refresh_ui"):
		_mode_screen.call("refresh_ui")
	if _current_screen != null and _current_screen.has_method("refresh_ui"):
		_current_screen.call("refresh_ui")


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
