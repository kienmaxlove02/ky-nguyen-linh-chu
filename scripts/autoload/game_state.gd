extends Node

signal state_loaded
signal resources_changed
signal heroes_changed
signal formation_changed
signal campaign_progress_changed
signal inventory_changed
signal quests_changed
signal modes_progress_changed
signal save_feedback(message: String, ok: bool)
signal resource_shortage_requested(resource_key: String, reason: String)

const HEROES_DATA_PATH: String = "res://data/heroes.json"
const SKILLS_DATA_PATH: String = "res://data/skills.json"
const STAGES_DATA_PATH: String = "res://data/stages.json"
const EQUIPMENT_DATA_PATH: String = "res://data/equipment.json"
const GIFT_CODES_DATA_PATH: String = "res://data/gift_codes.json"
const ARENA_RANKS_DATA_PATH: String = "res://data/arena_ranks.json"
const EVOLVE_RULES_DATA_PATH: String = "res://data/evolve_rules.json"
const GACHA_CONFIG_DATA_PATH: String = "res://data/gacha_config.json"
const TOWER_DATA_PATH: String = "res://data/tower_floors.json"
const QUESTS_DATA_PATH: String = "res://data/quests.json"
const RUNES_DATA_PATH: String = "res://data/runes.json"
const BONDS_DATA_PATH: String = "res://data/bonds.json"
const WORLD_BOSS_DATA_PATH: String = "res://data/world_boss.json"
const WEEKLY_TRIALS_DATA_PATH: String = "res://data/weekly_trials.json"
const FORMATION_SIZE: int = 5
const MAX_EQUIPMENTS: int = 120

const FEATURE_UNLOCK_STAGES: Dictionary = {
	"summon": 2,
	"inventory": 2,
	"enhance": 2,
	"quests": 4,
	"auto_advance": 4,
	"tower": 6,
	"fusion": 6,
	"arena": 8,
	"skill_upgrade": 8,
	"bonds": 8,
	"world_boss": 10,
	"weekly_trial": 15,
}

# Master data loaded from JSON
var skill_defs: Dictionary = {} # String -> SkillDefinition
var hero_defs: Dictionary = {}  # String -> HeroDefinition
var hero_order: Array[String] = []
var stage_defs: Dictionary = {} # int -> StageDefinition
var stage_order: Array[int] = []
var equip_defs: Dictionary = {} # String -> EquipmentDefinition
var equip_order: Array[String] = []
var rune_defs: Dictionary = {}  # rune_id: String -> Dictionary
var rune_order: Array[String] = []
var gift_codes: Dictionary = {} # CODE: String -> Dictionary
var arena_ranks: Array[Dictionary] = []
var evolve_rules: Dictionary = {} # from_star: int -> Dictionary
var gacha_config: Dictionary = {}
var tower_floors: Dictionary = {} # floor: int -> Dictionary
var daily_quests: Array[Dictionary] = []
var daily_milestones: Array[Dictionary] = []
var bond_defs: Array[Dictionary] = []
var world_boss_config: Dictionary = {}
var weekly_trials_config: Dictionary = {}
var _portrait_cache: Dictionary = {} # hero_id -> Texture2D or null
var _tex_cache: Dictionary = {}      # path -> Texture2D or null

# Player runtime state
var player_name: String = "Linh Chủ"
var gold: int = 0
var exp_stone: int = 0
var gems: int = 0
var summon_tickets: int = 0
var hero_shards: int = 0 # Mảnh Linh Hồn (quy đổi từ bản sao tướng đã đạt 6★)

var owned_heroes: Dictionary = {} # hero_id: String -> HeroInstance
var formation: Array[String] = ["", "", "", "", ""]
var formation_preset: String = "2-3" # "2-3" hoặc "3-2"
var equipments: Dictionary = {}   # uid: String -> EquipmentInstance
var owned_runes: Dictionary = {}  # rune_id: String -> int (số lượng Cổ Ngữ đang sở hữu)
var has_unseen_inventory: bool = false

var highest_stage_id: int = 0
var tower_floor: int = 1
var arena_points: int = 1000
var pity_counter: int = 0
var last_idle_claim_unix: int = 0
var idle_equip_remainder_sec: int = 0
var max_seen_unix: int = 0
var max_seen_date: String = ""

var arena_daily_date: String = ""
var arena_attempts_used: int = 0
var arena_defeated_ids: Array[String] = []
var arena_highest_rank_index: int = 0
var arena_season_id: String = ""
var arena_season_claimed_id: String = ""
var arena_season_matches: int = 0

var daily_quest_date: String = ""
var daily_quest_progress: Dictionary = {}
var daily_quest_claimed: Dictionary = {}
var daily_milestone_claimed: Array[int] = []
var redeemed_codes: Array[String] = []
var saved_formations: Array[Dictionary] = [] # 3 đội mẫu: [{"name", "preset", "slots"}]
var summon_history: Array[Dictionary] = []   # Lịch sử 30 lượt triệu hồi gần nhất
var auto_advance_enabled: bool = false
var world_boss_date: String = ""
var world_boss_attempts: int = 0
var world_boss_daily_best: int = 0
var world_boss_all_time_best: int = 0
var world_boss_claimed_milestones: Array[String] = []
var weekly_trial_week_id: String = ""
var weekly_trial_cleared_stage: int = 0
var weekly_trial_claimed_stages: Array[int] = []
var arena_season_wins: int = 0
var arena_season_claimed_milestones: Array[int] = []
var tutorial_step: int = 0
var tutorial_done: bool = false
var tutorial_claimed_steps: Array[int] = []
var pending_offline_report: Dictionary = {} # Không lưu save, hiện 1 lần khi vào Sảnh sau offline
var next_equipment_seq: int = 1
var _settled_battle_ids: Dictionary = {} # battle_id -> true (chống nhận kết quả trận 2 lần)


func _ready() -> void:
	load_master_data()


func load_master_data() -> void:
	skill_defs.clear()
	hero_defs.clear()
	hero_order.clear()
	stage_defs.clear()
	stage_order.clear()
	equip_defs.clear()
	equip_order.clear()
	gift_codes.clear()
	arena_ranks.clear()
	evolve_rules.clear()
	gacha_config.clear()
	tower_floors.clear()
	daily_quests.clear()
	daily_milestones.clear()
	rune_defs.clear()
	rune_order.clear()
	bond_defs.clear()
	world_boss_config.clear()
	weekly_trials_config.clear()

	var skills_json: Dictionary = _read_json_dict(SKILLS_DATA_PATH)
	var skills_list: Variant = skills_json.get("skills", [])
	if skills_list is Array:
		for raw_skill: Variant in skills_list:
			if raw_skill is Dictionary:
				var skill_def: SkillDefinition = SkillDefinition.from_dict(raw_skill)
				if not skill_def.id.is_empty():
					skill_defs[skill_def.id] = skill_def

	var heroes_json: Dictionary = _read_json_dict(HEROES_DATA_PATH)
	var heroes_list: Variant = heroes_json.get("heroes", [])
	if heroes_list is Array:
		for raw_hero: Variant in heroes_list:
			if raw_hero is Dictionary:
				var hero_def: HeroDefinition = HeroDefinition.from_dict(raw_hero)
				if not hero_def.id.is_empty():
					hero_defs[hero_def.id] = hero_def
					hero_order.append(hero_def.id)

	var stages_json: Dictionary = _read_json_dict(STAGES_DATA_PATH)
	var stages_list: Variant = stages_json.get("stages", [])
	if stages_list is Array:
		for raw_stage: Variant in stages_list:
			if raw_stage is Dictionary:
				var stage_def: StageDefinition = StageDefinition.from_dict(raw_stage)
				if stage_def.id > 0:
					stage_defs[stage_def.id] = stage_def
					stage_order.append(stage_def.id)
	stage_order.sort()

	var eq_json: Dictionary = _read_json_dict(EQUIPMENT_DATA_PATH)
	var eq_list: Variant = eq_json.get("equipments", [])
	if eq_list is Array:
		for raw_eq: Variant in eq_list:
			if raw_eq is Dictionary:
				var eq_def: EquipmentDefinition = EquipmentDefinition.from_dict(raw_eq)
				if not eq_def.id.is_empty():
					equip_defs[eq_def.id] = eq_def
					equip_order.append(eq_def.id)

	var codes_json: Dictionary = _read_json_dict(GIFT_CODES_DATA_PATH)
	var codes_list: Variant = codes_json.get("gift_codes", [])
	if codes_list is Array:
		for raw_code: Variant in codes_list:
			if raw_code is Dictionary:
				var code_key: String = str(raw_code.get("code", "")).strip_edges().to_upper()
				if not code_key.is_empty():
					gift_codes[code_key] = (raw_code as Dictionary).duplicate(true)

	var arena_json: Dictionary = _read_json_dict(ARENA_RANKS_DATA_PATH)
	var ranks_list: Variant = arena_json.get("ranks", [])
	if ranks_list is Array:
		for raw_r: Variant in ranks_list:
			if raw_r is Dictionary:
				arena_ranks.append((raw_r as Dictionary).duplicate(true))

	var evolve_json: Dictionary = _read_json_dict(EVOLVE_RULES_DATA_PATH)
	var ev_list: Variant = evolve_json.get("rules", [])
	if ev_list is Array:
		for raw_ev: Variant in ev_list:
			if raw_ev is Dictionary:
				var f_star: int = int(raw_ev.get("from_star", 0))
				if f_star > 0:
					evolve_rules[f_star] = (raw_ev as Dictionary).duplicate(true)

	gacha_config = _read_json_dict(GACHA_CONFIG_DATA_PATH)

	var tower_json: Dictionary = _read_json_dict(TOWER_DATA_PATH)
	var floors_list: Variant = tower_json.get("floors", [])
	if floors_list is Array:
		for raw_f: Variant in floors_list:
			if raw_f is Dictionary:
				var fnum: int = int(raw_f.get("floor", 0))
				if fnum > 0:
					tower_floors[fnum] = (raw_f as Dictionary).duplicate(true)

	var quests_json: Dictionary = _read_json_dict(QUESTS_DATA_PATH)
	var q_list: Variant = quests_json.get("daily_quests", [])
	if q_list is Array:
		for raw_q: Variant in q_list:
			if raw_q is Dictionary:
				daily_quests.append((raw_q as Dictionary).duplicate(true))
	var m_list: Variant = quests_json.get("milestones", [])
	if m_list is Array:
		for raw_m: Variant in m_list:
			if raw_m is Dictionary:
				daily_milestones.append((raw_m as Dictionary).duplicate(true))

	var runes_json: Dictionary = _read_json_dict(RUNES_DATA_PATH)
	var r_list: Variant = runes_json.get("runes", [])
	if r_list is Array:
		for raw_rn: Variant in r_list:
			if raw_rn is Dictionary:
				var rid: String = str(raw_rn.get("id", ""))
				if not rid.is_empty():
					rune_defs[rid] = (raw_rn as Dictionary).duplicate(true)
					rune_order.append(rid)

	var bonds_json: Dictionary = _read_json_dict(BONDS_DATA_PATH)
	var b_list: Variant = bonds_json.get("bonds", [])
	if b_list is Array:
		for raw_b: Variant in b_list:
			if raw_b is Dictionary:
				bond_defs.append((raw_b as Dictionary).duplicate(true))

	world_boss_config = _read_json_dict(WORLD_BOSS_DATA_PATH)
	weekly_trials_config = _read_json_dict(WEEKLY_TRIALS_DATA_PATH)


func _read_json_dict(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		push_error("GameState: Không tìm thấy file dữ liệu: %s" % path)
		return {}
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("GameState: Không mở được file: %s" % path)
		return {}
	var text: String = file.get_as_text()
	file.close()
	var parsed: Variant = JSON.parse_string(text)
	if parsed is Dictionary:
		return parsed
	push_error("GameState: JSON không hợp lệ tại %s" % path)
	return {}


func init_new_game() -> void:
	player_name = "Linh Chủ"
	gold = 5000
	exp_stone = 2000
	gems = 1200
	summon_tickets = 5
	hero_shards = 0

	owned_heroes.clear()
	equipments.clear()
	owned_runes.clear()
	has_unseen_inventory = false
	formation = ["", "", "", "", ""]
	formation_preset = "2-3"

	highest_stage_id = 0
	tower_floor = 1
	arena_points = 1000
	pity_counter = 0
	var now_u: int = int(Time.get_unix_time_from_system())
	var today_str: String = Time.get_date_string_from_system()
	last_idle_claim_unix = now_u
	idle_equip_remainder_sec = 0
	max_seen_unix = now_u
	max_seen_date = today_str

	arena_daily_date = today_str
	arena_attempts_used = 0
	arena_defeated_ids.clear()
	arena_highest_rank_index = int(ArenaSystem.get_rank_info(arena_points).get("index", 0))
	arena_season_id = ArenaSystem.compute_season_id_from_date(today_str)
	arena_season_claimed_id = ""
	arena_season_matches = 0

	daily_quest_date = today_str
	daily_quest_progress.clear()
	daily_quest_claimed.clear()
	daily_milestone_claimed.clear()
	redeemed_codes.clear()
	saved_formations.clear()
	summon_history.clear()
	auto_advance_enabled = false
	world_boss_date = today_str
	world_boss_attempts = 0
	world_boss_daily_best = 0
	world_boss_all_time_best = 0
	world_boss_claimed_milestones.clear()
	weekly_trial_week_id = ArenaSystem.compute_season_id_from_date(today_str)
	weekly_trial_cleared_stage = 0
	weekly_trial_claimed_stages.clear()
	arena_season_wins = 0
	arena_season_claimed_milestones.clear()
	tutorial_step = 0
	tutorial_done = false
	tutorial_claimed_steps.clear()
	pending_offline_report.clear()
	next_equipment_seq = 1
	_settled_battle_ids.clear()

	# Đội hình khởi đầu 5 tướng (đủ 5 nghề: 2 hàng trước, 3 hàng sau)
	var starter_ids: Array[String] = [
		"hero_thach_ve",  # Slot 0 - Hàng trước (Chiến Binh SR)
		"hero_am_dinh",   # Slot 1 - Hàng trước (Sát Thủ R)
		"hero_hoa_cung",  # Slot 2 - Hàng sau (Cung Thủ R)
		"hero_xich_phap", # Slot 3 - Hàng sau (Pháp Sư SR)
		"hero_moc_linh",  # Slot 4 - Hàng sau (Mục Sư R)
	]

	for i: int in range(starter_ids.size()):
		var hid: String = starter_ids[i]
		if hero_defs.has(hid):
			add_or_dupe_hero(hid, false)
			formation[i] = hid
	ensure_saved_formations()

	# Tặng sẵn 2 trang bị khởi đầu & 2 Cổ Ngữ SR khởi đầu
	create_and_add_equipment("eq_weapon_r", false)
	create_and_add_equipment("eq_armor_r", false)
	add_rune("rune_fire_atk", 1, false)
	add_rune("rune_water_hp", 1, false)
	has_unseen_inventory = false

	emit_all_signals()


func emit_all_signals() -> void:
	state_loaded.emit()
	resources_changed.emit()
	heroes_changed.emit()
	formation_changed.emit()
	campaign_progress_changed.emit()
	inventory_changed.emit()
	quests_changed.emit()
	modes_progress_changed.emit()


func get_equipment_definition(template_id: String) -> EquipmentDefinition:
	return equip_defs.get(template_id, null) as EquipmentDefinition


func create_and_add_equipment(template_id: String, emit_now: bool = true) -> EquipmentInstance:
	var def: EquipmentDefinition = get_equipment_definition(template_id)
	if def == null:
		return null
	# Giới hạn kho 120 món: nếu đầy và món mới là R thì tự tách thành Vàng; SR/SSR luôn cho nhận (vượt trần nhẹ)
	if equipments.size() >= MAX_EQUIPMENTS and def.rarity == GameEnums.Rarity.R:
		add_resources(def.sell_gold, 0, 0, 0)
		return null
	var uid: String = "eq_%d" % next_equipment_seq
	next_equipment_seq += 1
	var item: EquipmentInstance = def.create_instance(uid)
	equipments[uid] = item
	has_unseen_inventory = true
	if emit_now:
		inventory_changed.emit()
	return item


func is_inventory_full() -> bool:
	return equipments.size() >= MAX_EQUIPMENTS


func add_hero_shards(amount: int, emit_now: bool = true) -> void:
	hero_shards = maxi(0, hero_shards + amount)
	if emit_now:
		resources_changed.emit()


static func shards_for_6star_dupe(rar: GameEnums.Rarity) -> int:
	match rar:
		GameEnums.Rarity.SSR:
			return 100
		GameEnums.Rarity.SR:
			return 30
		_:
			return 10


func add_rune(rune_id: String, count: int = 1, emit_now: bool = true) -> bool:
	if count <= 0 or not rune_defs.has(rune_id):
		return false
	owned_runes[rune_id] = int(owned_runes.get(rune_id, 0)) + count
	has_unseen_inventory = true
	if emit_now:
		inventory_changed.emit()
	return true


func get_rune_owned_count(rune_id: String) -> int:
	return maxi(0, int(owned_runes.get(rune_id, 0)))


func get_rune_equipped_count(rune_id: String) -> int:
	if rune_id.is_empty():
		return 0
	var used: int = 0
	for hid: Variant in owned_heroes.keys():
		var inst: HeroInstance = owned_heroes[hid] as HeroInstance
		if inst != null and inst.rune_id == rune_id:
			used += 1
	return used


func get_rune_free_count(rune_id: String) -> int:
	return maxi(0, get_rune_owned_count(rune_id) - get_rune_equipped_count(rune_id))


func roll_rune_reward(allow_ssr: bool, force_ssr: bool, rng: RandomNumberGenerator) -> String:
	var sr_pool: Array[String] = []
	var ssr_pool: Array[String] = []
	for rid: String in rune_order:
		var rdef: Dictionary = rune_defs.get(rid, {}) as Dictionary
		if str(rdef.get("rarity", "SR")).to_upper() == "SSR":
			ssr_pool.append(rid)
		else:
			sr_pool.append(rid)
	var chosen_pool: Array[String] = sr_pool
	if force_ssr and not ssr_pool.is_empty():
		chosen_pool = ssr_pool
	elif allow_ssr and not ssr_pool.is_empty() and rng.randf() < 0.35:
		chosen_pool = ssr_pool
	if chosen_pool.is_empty():
		chosen_pool = rune_order
	if chosen_pool.is_empty():
		return ""
	var picked: String = chosen_pool[rng.randi_range(0, chosen_pool.size() - 1)]
	add_rune(picked, 1, false)
	return picked


func has_any_hero_actionable_upgrade() -> bool:
	for hid: String in formation:
		if hid.is_empty() or not has_hero(hid):
			continue
		if bool(UpgradeSystem.can_level_up(hid)["ok"]):
			return true
		if bool(UpgradeSystem.can_star_up(hid)["ok"]):
			return true
	for hid_v: Variant in owned_heroes.keys():
		if bool(UpgradeSystem.can_star_up(str(hid_v))["ok"]):
			return true
	return false


func has_better_unequipped_gear() -> bool:
	for hid: String in formation:
		var inst: HeroInstance = get_hero_instance(hid)
		if inst == null:
			continue
		for slot: GameEnums.EquipSlot in [GameEnums.EquipSlot.WEAPON, GameEnums.EquipSlot.ARMOR, GameEnums.EquipSlot.HELM, GameEnums.EquipSlot.BOOTS]:
			var cur_uid: String = inst.get_equipped_uid(slot)
			var cur_score: int = -1
			if not cur_uid.is_empty() and equipments.has(cur_uid):
				var cur_eq: EquipmentInstance = equipments[cur_uid] as EquipmentInstance
				if cur_eq != null:
					cur_score = EquipmentDefinition.compute_item_score(cur_eq)
			for eq: EquipmentInstance in get_unequipped_for_slot(slot):
				if EquipmentDefinition.compute_item_score(eq) > cur_score:
					return true
	return false


func roll_equipment_for_stage(stage_id: int, rng: RandomNumberGenerator) -> EquipmentInstance:
	var eff_stage: int = maxi(1, stage_id)
	var r_pool: Array[String] = []
	var sr_pool: Array[String] = []
	var ssr_pool: Array[String] = []
	for tid: String in equip_order:
		var def: EquipmentDefinition = get_equipment_definition(tid)
		if def == null or def.min_stage > eff_stage:
			continue
		match def.rarity:
			GameEnums.Rarity.R:
				r_pool.append(tid)
			GameEnums.Rarity.SR:
				sr_pool.append(tid)
			GameEnums.Rarity.SSR:
				ssr_pool.append(tid)

	var chosen_pool: Array[String] = r_pool
	var roll_val: float = rng.randf()
	if not ssr_pool.is_empty() and roll_val < 0.12:
		chosen_pool = ssr_pool
	elif not sr_pool.is_empty() and roll_val < 0.42:
		chosen_pool = sr_pool

	if chosen_pool.is_empty():
		return null
	var picked_tid: String = chosen_pool[rng.randi_range(0, chosen_pool.size() - 1)]
	return create_and_add_equipment(picked_tid, false)


func get_all_equipments() -> Array[EquipmentInstance]:
	var list: Array[EquipmentInstance] = []
	for uid: Variant in equipments.keys():
		var eq: EquipmentInstance = equipments[uid] as EquipmentInstance
		if eq != null:
			list.append(eq)
	list.sort_custom(func(a: EquipmentInstance, b: EquipmentInstance) -> bool:
		if int(a.rarity) != int(b.rarity):
			return int(a.rarity) > int(b.rarity)
		return EquipmentDefinition.compute_item_score(a) > EquipmentDefinition.compute_item_score(b)
	)
	return list


func get_unequipped_for_slot(slot: GameEnums.EquipSlot) -> Array[EquipmentInstance]:
	var list: Array[EquipmentInstance] = []
	for eq: EquipmentInstance in get_all_equipments():
		if eq.slot == slot and eq.equipped_hero_id.is_empty():
			list.append(eq)
	return list


func get_hero_portrait_texture(hero_id: String) -> Texture2D:
	if _portrait_cache.has(hero_id):
		return _portrait_cache[hero_id] as Texture2D
	var path: String = "res://assets/portraits/%s.png" % hero_id
	var tex: Texture2D = null
	if ResourceLoader.exists(path):
		tex = load(path) as Texture2D
	_portrait_cache[hero_id] = tex
	return tex


func get_stage_definition(stage_id: int) -> StageDefinition:
	return stage_defs.get(stage_id, null) as StageDefinition


func get_total_stages() -> int:
	return stage_order.size()


func get_next_campaign_stage_id() -> int:
	var max_stage: int = maxi(1, get_total_stages())
	return clampi(highest_stage_id + 1, 1, max_stage)


func record_campaign_victory(stage_id: int) -> Dictionary:
	var stage_def: StageDefinition = get_stage_definition(stage_id)
	if stage_def == null:
		return {"is_first_clear": false, "gold": 0, "exp_stone": 0, "gems": 0, "tickets": 0}

	var is_first_clear: bool = stage_id > highest_stage_id
	var reward_gold: int = stage_def.first_clear_gold if is_first_clear else stage_def.repeat_gold
	var reward_exp: int = stage_def.first_clear_exp if is_first_clear else stage_def.repeat_exp
	var reward_gems: int = stage_def.first_clear_gems if is_first_clear else 0
	var reward_tickets: int = stage_def.first_clear_tickets if is_first_clear else 0

	if is_first_clear:
		highest_stage_id = stage_id
		campaign_progress_changed.emit()

	QuestSystem.record_event("q_campaign", 1)
	add_resources(reward_gold, reward_exp, reward_gems, reward_tickets)
	SaveManager.save_game()

	return {
		"is_first_clear": is_first_clear,
		"gold": reward_gold,
		"exp_stone": reward_exp,
		"gems": reward_gems,
		"tickets": reward_tickets,
	}


func get_hero_definition(hero_id: String) -> HeroDefinition:
	return hero_defs.get(hero_id, null) as HeroDefinition


func get_skill_definition(skill_id: String) -> SkillDefinition:
	return skill_defs.get(skill_id, null) as SkillDefinition


func get_all_hero_definitions() -> Array[HeroDefinition]:
	var result: Array[HeroDefinition] = []
	for hid: String in hero_order:
		var def: HeroDefinition = get_hero_definition(hid)
		if def != null:
			result.append(def)
	return result


func get_hero_instance(hero_id: String) -> HeroInstance:
	return owned_heroes.get(hero_id, null) as HeroInstance


func has_hero(hero_id: String) -> bool:
	return owned_heroes.has(hero_id)


func add_or_dupe_hero(hero_id: String, emit_signal_now: bool = true) -> Dictionary:
	var def: HeroDefinition = get_hero_definition(hero_id)
	if def == null:
		push_error("GameState: hero_id không tồn tại: %s" % hero_id)
		return {"is_new": false, "instance": null, "converted_shards": 0}

	var is_new: bool = false
	var converted_shards: int = 0
	var inst: HeroInstance = get_hero_instance(hero_id)
	if inst == null:
		inst = HeroInstance.new()
		inst.hero_id = hero_id
		inst.level = 1
		inst.star = GameEnums.rarity_base_star(def.rarity)
		inst.dupes = 0
		owned_heroes[hero_id] = inst
		is_new = true
	elif inst.star >= HeroInstance.MAX_STAR:
		# Tướng đã đạt tối đa 6★ -> tự động đổi bản sao trùng thành Mảnh Linh Hồn
		converted_shards = shards_for_6star_dupe(def.rarity)
		hero_shards += converted_shards
		if emit_signal_now:
			resources_changed.emit()
	else:
		inst.dupes += 1

	if emit_signal_now:
		heroes_changed.emit()

	return {"is_new": is_new, "instance": inst, "converted_shards": converted_shards}


func get_hero_equipped_items(hero_id: String) -> Array[EquipmentInstance]:
	var items: Array[EquipmentInstance] = []
	var inst: HeroInstance = get_hero_instance(hero_id)
	if inst == null:
		return items
	for slot_key: String in ["WEAPON", "ARMOR", "HELM", "BOOTS"]:
		var uid: String = str(inst.equipment_uids.get(slot_key, ""))
		if not uid.is_empty() and equipments.has(uid):
			var eq: EquipmentInstance = equipments[uid] as EquipmentInstance
			if eq != null:
				items.append(eq)
	return items


func get_hero_stats(hero_id: String) -> StatCalculator.HeroStats:
	var def: HeroDefinition = get_hero_definition(hero_id)
	if def == null:
		return StatCalculator.HeroStats.new()
	var inst: HeroInstance = get_hero_instance(hero_id)
	if inst == null:
		return StatCalculator.compute_preview_stats(def)
	var eq_items: Array[EquipmentInstance] = get_hero_equipped_items(hero_id)
	var r_def: Dictionary = rune_defs.get(inst.rune_id, {}) as Dictionary
	var b_bonus: Dictionary = compute_active_bond_bonuses()
	return StatCalculator.compute_stats(def, inst, eq_items, equip_defs, r_def, b_bonus)


func compute_active_bond_bonuses() -> Dictionary:
	var total: Dictionary = {
		"hp_pct": 0.0,
		"atk_pct": 0.0,
		"def_pct": 0.0,
		"crit_bonus": 0.0,
		"active_count": 0,
		"tier2_count": 0,
	}
	for bdef: Dictionary in bond_defs:
		var raw_ids: Variant = bdef.get("hero_ids", [])
		if not (raw_ids is Array) or (raw_ids as Array).is_empty():
			continue
		var all_owned: bool = true
		var all_3star: bool = true
		for raw_id: Variant in (raw_ids as Array):
			var inst: HeroInstance = get_hero_instance(str(raw_id))
			if inst == null:
				all_owned = false
				all_3star = false
				break
			if inst.star < 3:
				all_3star = false
		if all_owned:
			total["active_count"] = int(total["active_count"]) + 1
			var t1: Dictionary = bdef.get("tier1", {}) as Dictionary
			total["hp_pct"] = float(total["hp_pct"]) + float(t1.get("hp_pct", 0.0))
			total["atk_pct"] = float(total["atk_pct"]) + float(t1.get("atk_pct", 0.0))
			total["def_pct"] = float(total["def_pct"]) + float(t1.get("def_pct", 0.0))
			total["crit_bonus"] = float(total["crit_bonus"]) + float(t1.get("crit_bonus", 0.0))
		if all_3star:
			total["tier2_count"] = int(total["tier2_count"]) + 1
			var t2: Dictionary = bdef.get("tier2", {}) as Dictionary
			total["hp_pct"] = float(total["hp_pct"]) + float(t2.get("hp_pct", 0.0))
			total["atk_pct"] = float(total["atk_pct"]) + float(t2.get("atk_pct", 0.0))
			total["def_pct"] = float(total["def_pct"]) + float(t2.get("def_pct", 0.0))
			total["crit_bonus"] = float(total["crit_bonus"]) + float(t2.get("crit_bonus", 0.0))
	return total


func get_feature_unlock_stage(feature_key: String) -> int:
	return int(FEATURE_UNLOCK_STAGES.get(feature_key, 0))


func is_feature_unlocked(feature_key: String) -> bool:
	var req: int = get_feature_unlock_stage(feature_key)
	return req <= 0 or highest_stage_id >= req


func get_feature_lock_hint(feature_key: String) -> String:
	var req: int = get_feature_unlock_stage(feature_key)
	var st_def: StageDefinition = get_stage_definition(req)
	var code_txt: String = st_def.code if st_def != null else str(req)
	return "Vượt Ải %s (Ải %d) để mở khóa!" % [code_txt, req]


func set_hero_rune(hero_id: String, rune_id: String) -> bool:
	var inst: HeroInstance = get_hero_instance(hero_id)
	if inst == null:
		return false
	if not rune_id.is_empty():
		if not rune_defs.has(rune_id):
			return false
		if inst.rune_id != rune_id and get_rune_free_count(rune_id) <= 0:
			return false
	inst.rune_id = rune_id
	heroes_changed.emit()
	inventory_changed.emit()
	SaveManager.save_game()
	return true


func get_cached_texture(path: String) -> Texture2D:
	if _tex_cache.has(path):
		return _tex_cache[path] as Texture2D
	var tex: Texture2D = null
	if ResourceLoader.exists(path):
		tex = load(path) as Texture2D
	_tex_cache[path] = tex
	return tex


func get_equipment_icon(template_id: String) -> Texture2D:
	if template_id.is_empty():
		return null
	return get_cached_texture("res://assets/equipment/%s.png" % template_id)


func get_rune_icon(rune_id: String) -> Texture2D:
	if rune_id.is_empty():
		return null
	return get_cached_texture("res://assets/runes/%s.png" % rune_id)


func get_element_icon(el: GameEnums.Element) -> Texture2D:
	return get_cached_texture("res://assets/icons/elem_%s.png" % GameEnums.element_to_string(el).to_lower())


func get_ui_icon(icon_name: String) -> Texture2D:
	return get_cached_texture("res://assets/icons/%s.png" % icon_name)


func get_formation_aura() -> Dictionary:
	return FormationSynergy.compute_aura(formation, hero_defs)


func get_formation_power() -> int:
	var total: int = 0
	for hid: String in formation:
		if not hid.is_empty() and has_hero(hid):
			total += get_hero_stats(hid).power
	var aura: Dictionary = get_formation_aura()
	if bool(aura.get("active", false)):
		var bonus_mult: float = 1.0 + float(aura.get("atk_pct", 0.0)) * 0.65
		total = int(round(float(total) * bonus_mult))
	return total


func set_formation_preset(preset: String) -> void:
	var normalized: String = "3-2" if preset == "3-2" else "2-3"
	if formation_preset == normalized:
		return
	formation_preset = normalized
	formation_changed.emit()
	SaveManager.save_game()


func auto_fill_best_formation() -> void:
	var owned_ids: Array[String] = []
	for hid: Variant in owned_heroes.keys():
		owned_ids.append(str(hid))
	owned_ids.sort_custom(func(a: String, b: String) -> bool:
		return get_hero_stats(a).power > get_hero_stats(b).power
	)
	var top_five: Array[String] = []
	for i: int in range(mini(FORMATION_SIZE, owned_ids.size())):
		top_five.append(owned_ids[i])

	# Xếp Chiến Binh / Sát Thủ lên hàng trước, còn lại hàng sau
	var front_count: int = FormationSynergy.get_front_slots(formation_preset).size()
	top_five.sort_custom(func(a: String, b: String) -> bool:
		var da: HeroDefinition = get_hero_definition(a)
		var db: HeroDefinition = get_hero_definition(b)
		var pa: int = 0 if (da != null and da.hero_class == GameEnums.HeroClass.WARRIOR) else (1 if (da != null and da.hero_class == GameEnums.HeroClass.ASSASSIN) else 2)
		var pb: int = 0 if (db != null and db.hero_class == GameEnums.HeroClass.WARRIOR) else (1 if (db != null and db.hero_class == GameEnums.HeroClass.ASSASSIN) else 2)
		if pa != pb:
			return pa < pb
		return get_hero_stats(a).power > get_hero_stats(b).power
	)
	formation = ["", "", "", "", ""]
	for i: int in range(top_five.size()):
		if i < front_count or i < FORMATION_SIZE:
			formation[i] = top_five[i]
	formation_changed.emit()
	SaveManager.save_game()


func add_resources(add_gold: int, add_exp: int, add_gems: int, add_tickets: int = 0) -> void:
	gold = maxi(0, gold + add_gold)
	exp_stone = maxi(0, exp_stone + add_exp)
	gems = maxi(0, gems + add_gems)
	summon_tickets = maxi(0, summon_tickets + add_tickets)
	resources_changed.emit()


func set_formation_slot(slot_index: int, hero_id: String) -> void:
	if slot_index < 0 or slot_index >= FORMATION_SIZE:
		return
	if not hero_id.is_empty():
		if not has_hero(hero_id):
			return
		# Nếu tướng đã nằm ở ô khác, hoán đổi vị trí
		var existing_index: int = formation.find(hero_id)
		if existing_index != -1 and existing_index != slot_index:
			formation[existing_index] = formation[slot_index]
	formation[slot_index] = hero_id
	formation_changed.emit()
	SaveManager.save_game()


func get_trusted_now_unix() -> int:
	# Ngăn tua lùi đồng hồ máy để gian lận thưởng treo máy hoặc nhiệm vụ
	var sys_now: int = int(Time.get_unix_time_from_system())
	if max_seen_unix <= 0:
		max_seen_unix = sys_now
		return sys_now
	if sys_now < max_seen_unix:
		return max_seen_unix
	max_seen_unix = sys_now
	return sys_now


func get_trusted_today_date() -> String:
	# Chỉ tiến ngày khi đồng hồ hệ thống không bị tua lùi so với max_seen_unix / max_seen_date
	var sys_now: int = int(Time.get_unix_time_from_system())
	var sys_date: String = Time.get_date_string_from_system()
	if max_seen_date.is_empty():
		max_seen_date = sys_date
		if sys_now > max_seen_unix:
			max_seen_unix = sys_now
		return max_seen_date
	if sys_now < max_seen_unix:
		return max_seen_date
	max_seen_unix = sys_now
	if sys_date > max_seen_date:
		max_seen_date = sys_date
	return max_seen_date


func mark_battle_settled(battle_id: String) -> bool:
	if battle_id.is_empty():
		return true
	if _settled_battle_ids.has(battle_id):
		return false
	_settled_battle_ids[battle_id] = true
	if _settled_battle_ids.size() > 64:
		var keys: Array = _settled_battle_ids.keys()
		for i: int in range(keys.size() - 32):
			_settled_battle_ids.erase(keys[i])
	return true


func is_battle_settled(battle_id: String) -> bool:
	return not battle_id.is_empty() and _settled_battle_ids.has(battle_id)


func ensure_saved_formations() -> void:
	while saved_formations.size() < 3:
		var idx: int = saved_formations.size()
		var slots_arr: Array[String] = ["", "", "", "", ""]
		if idx == 0:
			slots_arr = formation.duplicate()
		var pr: String = formation_preset if idx == 0 else ("3-2" if idx == 2 else "2-3")
		saved_formations.append({"name": "Đội %d" % (idx + 1), "preset": pr, "slots": slots_arr})


func save_formation_preset(slot_idx: int) -> void:
	ensure_saved_formations()
	if slot_idx < 0 or slot_idx >= saved_formations.size():
		return
	saved_formations[slot_idx] = {
		"name": "Đội %d" % (slot_idx + 1),
		"preset": formation_preset,
		"slots": formation.duplicate(),
	}
	SaveManager.save_game()
	formation_changed.emit()


func apply_formation_preset(slot_idx: int) -> bool:
	ensure_saved_formations()
	if slot_idx < 0 or slot_idx >= saved_formations.size():
		return false
	var entry: Dictionary = saved_formations[slot_idx]
	var raw_slots: Variant = entry.get("slots", [])
	var next_slots: Array[String] = ["", "", "", "", ""]
	var has_any: bool = false
	if raw_slots is Array:
		for i: int in range(mini(FORMATION_SIZE, (raw_slots as Array).size())):
			var hid: String = str((raw_slots as Array)[i])
			if owned_heroes.has(hid) and not next_slots.has(hid):
				next_slots[i] = hid
				has_any = true
	if not has_any:
		return false
	formation = next_slots
	var pr: String = str(entry.get("preset", "2-3"))
	formation_preset = "3-2" if pr == "3-2" else "2-3"
	SaveManager.save_game()
	formation_changed.emit()
	return true


func record_summon_history(hero_id: String, rarity: GameEnums.Rarity, is_dupe: bool, pity_val: int) -> void:
	summon_history.insert(0, {
		"hero_id": hero_id,
		"rarity": GameEnums.rarity_to_string(rarity),
		"is_dupe": is_dupe,
		"pity": pity_val,
		"unix": get_trusted_now_unix(),
	})
	while summon_history.size() > 30:
		summon_history.pop_back()


func to_save_dict() -> Dictionary:
	var heroes_serialized: Array = []
	for hid: String in owned_heroes.keys():
		var inst: HeroInstance = owned_heroes[hid] as HeroInstance
		if inst != null:
			heroes_serialized.append(inst.to_dict())

	var equips_serialized: Array = []
	for uid: String in equipments.keys():
		var eq: EquipmentInstance = equipments[uid] as EquipmentInstance
		if eq != null:
			equips_serialized.append(eq.to_dict())

	return {
		"player_name": player_name,
		"gold": gold,
		"exp_stone": exp_stone,
		"gems": gems,
		"summon_tickets": summon_tickets,
		"hero_shards": hero_shards,
		"owned_heroes": heroes_serialized,
		"formation": formation.duplicate(),
		"formation_preset": formation_preset,
		"equipments": equips_serialized,
		"owned_runes": owned_runes.duplicate(true),
		"highest_stage_id": highest_stage_id,
		"tower_floor": tower_floor,
		"arena_points": arena_points,
		"pity_counter": pity_counter,
		"last_idle_claim_unix": last_idle_claim_unix,
		"idle_equip_remainder_sec": idle_equip_remainder_sec,
		"max_seen_unix": max_seen_unix,
		"max_seen_date": max_seen_date,
		"arena_daily_date": arena_daily_date,
		"arena_attempts_used": arena_attempts_used,
		"arena_defeated_ids": arena_defeated_ids.duplicate(),
		"arena_highest_rank_index": arena_highest_rank_index,
		"arena_season_id": arena_season_id,
		"arena_season_claimed_id": arena_season_claimed_id,
		"arena_season_matches": arena_season_matches,
		"daily_quest_date": daily_quest_date,
		"daily_quest_progress": daily_quest_progress.duplicate(true),
		"daily_quest_claimed": daily_quest_claimed.duplicate(true),
		"daily_milestone_claimed": daily_milestone_claimed.duplicate(),
		"redeemed_codes": redeemed_codes.duplicate(),
		"saved_formations": saved_formations.duplicate(true),
		"summon_history": summon_history.duplicate(true),
		"auto_advance_enabled": auto_advance_enabled,
		"world_boss_date": world_boss_date,
		"world_boss_attempts": world_boss_attempts,
		"world_boss_daily_best": world_boss_daily_best,
		"world_boss_all_time_best": world_boss_all_time_best,
		"world_boss_claimed_milestones": world_boss_claimed_milestones.duplicate(),
		"weekly_trial_week_id": weekly_trial_week_id,
		"weekly_trial_cleared_stage": weekly_trial_cleared_stage,
		"weekly_trial_claimed_stages": weekly_trial_claimed_stages.duplicate(),
		"arena_season_wins": arena_season_wins,
		"arena_season_claimed_milestones": arena_season_claimed_milestones.duplicate(),
		"tutorial_step": tutorial_step,
		"tutorial_done": tutorial_done,
		"tutorial_claimed_steps": tutorial_claimed_steps.duplicate(),
		"next_equipment_seq": next_equipment_seq,
	}


func load_from_save_dict(data: Dictionary) -> void:
	player_name = str(data.get("player_name", "Linh Chủ"))
	gold = maxi(0, int(data.get("gold", 0)))
	exp_stone = maxi(0, int(data.get("exp_stone", 0)))
	gems = maxi(0, int(data.get("gems", 0)))
	summon_tickets = maxi(0, int(data.get("summon_tickets", 0)))
	hero_shards = maxi(0, int(data.get("hero_shards", 0)))
	has_unseen_inventory = false

	owned_heroes.clear()
	var saved_heroes: Variant = data.get("owned_heroes", [])
	if saved_heroes is Array:
		for raw_h: Variant in saved_heroes:
			if raw_h is Dictionary:
				var inst: HeroInstance = HeroInstance.from_dict(raw_h)
				if hero_defs.has(inst.hero_id):
					owned_heroes[inst.hero_id] = inst

	equipments.clear()
	var max_eq_seq: int = 0
	var saved_eq: Variant = data.get("equipments", [])
	if saved_eq is Array:
		for raw_eq: Variant in saved_eq:
			if raw_eq is Dictionary:
				var eq: EquipmentInstance = EquipmentInstance.from_dict(raw_eq)
				if not eq.uid.is_empty():
					if not eq.equipped_hero_id.is_empty() and not owned_heroes.has(eq.equipped_hero_id):
						eq.equipped_hero_id = ""
					equipments[eq.uid] = eq
					if eq.uid.begins_with("eq_"):
						var num_part: String = eq.uid.substr(3)
						if num_part.is_valid_int():
							max_eq_seq = maxi(max_eq_seq, int(num_part))

	formation = ["", "", "", "", ""]
	var saved_form: Variant = data.get("formation", [])
	if saved_form is Array:
		for i: int in range(mini(FORMATION_SIZE, saved_form.size())):
			var hid: String = str(saved_form[i])
			if owned_heroes.has(hid) and not formation.has(hid):
				formation[i] = hid
	var saved_preset: String = str(data.get("formation_preset", "2-3"))
	formation_preset = "3-2" if saved_preset == "3-2" else "2-3"

	highest_stage_id = maxi(0, int(data.get("highest_stage_id", 0)))
	tower_floor = maxi(1, int(data.get("tower_floor", 1)))
	arena_points = maxi(0, int(data.get("arena_points", 1000)))
	pity_counter = clampi(int(data.get("pity_counter", 0)), 0, GachaSystem.get_pity_limit())

	var real_now: int = int(Time.get_unix_time_from_system())
	var today_str: String = Time.get_date_string_from_system()
	max_seen_unix = maxi(real_now, int(data.get("max_seen_unix", real_now)))
	var saved_max_date: String = str(data.get("max_seen_date", ""))
	if saved_max_date.is_empty() or today_str > saved_max_date:
		max_seen_date = today_str
	else:
		max_seen_date = saved_max_date

	last_idle_claim_unix = int(data.get("last_idle_claim_unix", real_now))
	if last_idle_claim_unix <= 0 or last_idle_claim_unix > max_seen_unix:
		last_idle_claim_unix = max_seen_unix
	idle_equip_remainder_sec = clampi(int(data.get("idle_equip_remainder_sec", 0)), 0, 1799)

	arena_daily_date = str(data.get("arena_daily_date", max_seen_date))
	arena_attempts_used = maxi(0, int(data.get("arena_attempts_used", 0)))
	arena_defeated_ids.clear()
	var saved_defeated: Variant = data.get("arena_defeated_ids", [])
	if saved_defeated is Array:
		for d: Variant in saved_defeated:
			var ds: String = str(d)
			if not ds.is_empty() and not arena_defeated_ids.has(ds):
				arena_defeated_ids.append(ds)
	owned_runes.clear()
	var saved_runes: Variant = data.get("owned_runes", {})
	if saved_runes is Dictionary:
		for rk: Variant in (saved_runes as Dictionary).keys():
			var rid: String = str(rk)
			var cnt: int = maxi(0, int((saved_runes as Dictionary)[rk]))
			if rune_defs.has(rid) and cnt > 0:
				owned_runes[rid] = cnt
	# Đảm bảo mọi Cổ Ngữ đang gắn trên tướng đều được phản ánh trong owned_runes
	var eq_rune_counts: Dictionary = {}
	for hid_r: Variant in owned_heroes.keys():
		var hr: HeroInstance = owned_heroes[hid_r] as HeroInstance
		if hr != null and not hr.rune_id.is_empty() and rune_defs.has(hr.rune_id):
			eq_rune_counts[hr.rune_id] = int(eq_rune_counts.get(hr.rune_id, 0)) + 1
	for rid_c: Variant in eq_rune_counts.keys():
		var r_key: String = str(rid_c)
		owned_runes[r_key] = maxi(int(owned_runes.get(r_key, 0)), int(eq_rune_counts[rid_c]))

	var cur_rank_idx: int = int(ArenaSystem.get_rank_info(arena_points).get("index", 0))
	arena_highest_rank_index = maxi(cur_rank_idx, int(data.get("arena_highest_rank_index", cur_rank_idx)))
	arena_season_id = str(data.get("arena_season_id", ArenaSystem.compute_season_id_from_date(max_seen_date)))
	arena_season_claimed_id = str(data.get("arena_season_claimed_id", ""))
	arena_season_matches = maxi(0, int(data.get("arena_season_matches", 0)))

	daily_quest_date = str(data.get("daily_quest_date", max_seen_date))
	var q_prog: Variant = data.get("daily_quest_progress", {})
	daily_quest_progress = q_prog.duplicate(true) if q_prog is Dictionary else {}
	var q_claim: Variant = data.get("daily_quest_claimed", {})
	daily_quest_claimed = q_claim.duplicate(true) if q_claim is Dictionary else {}

	daily_milestone_claimed.clear()
	var m_claimed: Variant = data.get("daily_milestone_claimed", [])
	if m_claimed is Array:
		for v: Variant in m_claimed:
			daily_milestone_claimed.append(int(v))

	redeemed_codes.clear()
	var r_codes: Variant = data.get("redeemed_codes", [])
	if r_codes is Array:
		for c: Variant in r_codes:
			redeemed_codes.append(str(c).strip_edges().to_upper())

	saved_formations.clear()
	var s_forms: Variant = data.get("saved_formations", [])
	if s_forms is Array:
		for raw_f: Variant in s_forms:
			if raw_f is Dictionary:
				var fd: Dictionary = raw_f
				var sl: Array[String] = ["", "", "", "", ""]
				var raw_sl: Variant = fd.get("slots", [])
				if raw_sl is Array:
					for i: int in range(mini(FORMATION_SIZE, (raw_sl as Array).size())):
						var h_id: String = str((raw_sl as Array)[i])
						if owned_heroes.has(h_id) and not sl.has(h_id):
							sl[i] = h_id
				saved_formations.append({
					"name": str(fd.get("name", "Đội %d" % (saved_formations.size() + 1))),
					"preset": "3-2" if str(fd.get("preset", "2-3")) == "3-2" else "2-3",
					"slots": sl,
				})
	ensure_saved_formations()

	summon_history.clear()
	var s_hist: Variant = data.get("summon_history", [])
	if s_hist is Array:
		for raw_hi: Variant in s_hist:
			if raw_hi is Dictionary and summon_history.size() < 30:
				summon_history.append((raw_hi as Dictionary).duplicate(true))

	auto_advance_enabled = bool(data.get("auto_advance_enabled", false))
	world_boss_date = str(data.get("world_boss_date", max_seen_date))
	world_boss_attempts = maxi(0, int(data.get("world_boss_attempts", 0)))
	world_boss_daily_best = maxi(0, int(data.get("world_boss_daily_best", 0)))
	world_boss_all_time_best = maxi(world_boss_daily_best, int(data.get("world_boss_all_time_best", 0)))
	world_boss_claimed_milestones.clear()
	var wb_cl: Variant = data.get("world_boss_claimed_milestones", [])
	if wb_cl is Array:
		for wm: Variant in wb_cl:
			var wms: String = str(wm)
			if not wms.is_empty() and not world_boss_claimed_milestones.has(wms):
				world_boss_claimed_milestones.append(wms)

	weekly_trial_week_id = str(data.get("weekly_trial_week_id", ArenaSystem.compute_season_id_from_date(max_seen_date)))
	weekly_trial_cleared_stage = maxi(0, int(data.get("weekly_trial_cleared_stage", 0)))
	weekly_trial_claimed_stages.clear()
	var wt_cl: Variant = data.get("weekly_trial_claimed_stages", [])
	if wt_cl is Array:
		for ws: Variant in wt_cl:
			var wsi: int = int(ws)
			if wsi > 0 and not weekly_trial_claimed_stages.has(wsi):
				weekly_trial_claimed_stages.append(wsi)

	arena_season_wins = maxi(0, int(data.get("arena_season_wins", 0)))
	arena_season_claimed_milestones.clear()
	var ar_cl: Variant = data.get("arena_season_claimed_milestones", [])
	if ar_cl is Array:
		for am: Variant in ar_cl:
			var ami: int = int(am)
			if ami > 0 and not arena_season_claimed_milestones.has(ami):
				arena_season_claimed_milestones.append(ami)

	tutorial_step = maxi(0, int(data.get("tutorial_step", 0)))
	tutorial_done = bool(data.get("tutorial_done", highest_stage_id >= 3))
	tutorial_claimed_steps.clear()
	var tut_cl: Variant = data.get("tutorial_claimed_steps", [])
	if tut_cl is Array:
		for ts: Variant in tut_cl:
			var tsi: int = int(ts)
			if not tutorial_claimed_steps.has(tsi):
				tutorial_claimed_steps.append(tsi)

	next_equipment_seq = maxi(maxi(1, max_eq_seq + 1), int(data.get("next_equipment_seq", 1)))
	_settled_battle_ids.clear()

	# Phòng trường hợp save rỗng tướng
	if owned_heroes.is_empty():
		init_new_game()
		return

	emit_all_signals()
