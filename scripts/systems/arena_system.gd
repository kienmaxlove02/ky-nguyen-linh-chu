class_name ArenaSystem
extends RefCounted

const AI_NAMES: Array[String] = [
	"Bắc Hải Linh Sư",
	"Lôi Đình Kiếm Chủ",
	"Nguyệt Ảnh Tông Sư",
	"Xích Hỏa Tướng Quân",
	"Huyền Phong Lữ Khách",
	"Thạch Đỉnh Hộ Pháp",
	"Vân Khung Du Hiệp",
	"Thanh Long Đạo Chủ",
	"Hàn Sương Quân Vương",
]


static func get_rank_info(points: int) -> Dictionary:
	var ranks: Array[Dictionary] = GameState.arena_ranks
	if ranks.is_empty():
		return {
			"index": 0,
			"name": "Đồng",
			"min_points": 800,
			"next_points": 1200,
			"win_points": 25,
			"lose_points": -12,
			"win_gold": 300,
			"win_gems": 25,
			"season_gems": 200,
			"season_tickets": 0,
		}

	var current_idx: int = 0
	for i: int in range(ranks.size()):
		if points >= int(ranks[i].get("min_points", 0)):
			current_idx = i

	var cur: Dictionary = ranks[current_idx]
	var next_pts: int = -1
	if current_idx + 1 < ranks.size():
		next_pts = int(ranks[current_idx + 1].get("min_points", 9999))

	return {
		"index": current_idx,
		"name": str(cur.get("name", "Sắt II")),
		"min_points": int(cur.get("min_points", 800)),
		"next_points": next_pts,
		"win_points": int(cur.get("win_points", 25)),
		"lose_points": int(cur.get("lose_points", -12)),
		"win_gold": int(cur.get("win_gold", 300)),
		"win_gems": int(cur.get("win_gems", 25)),
		"season_gems": int(cur.get("season_gems", 200)),
		"season_tickets": int(cur.get("season_tickets", 0)),
	}


static func generate_ai_opponents() -> Array[Dictionary]:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.randomize()

	var player_avg_lv: int = 1
	var player_avg_star: int = 1
	var count_h: int = 0
	for hid: String in GameState.formation:
		var inst: HeroInstance = GameState.get_hero_instance(hid)
		if inst != null:
			player_avg_lv += inst.level
			player_avg_star += inst.star
			count_h += 1
	if count_h > 0:
		player_avg_lv = maxi(1, int(round(float(player_avg_lv - 1) / float(count_h))))
		player_avg_star = clampi(int(round(float(player_avg_star - 1) / float(count_h))), 1, 6)

	var tiers: Array[Dictionary] = [
		{"label": "Vừa Sức", "scale": 0.84, "pt_offset": -40, "bonus_pts": 20},
		{"label": "Cân Tài", "scale": 1.00, "pt_offset": 15,  "bonus_pts": 28},
		{"label": "Cao Thủ", "scale": 1.18, "pt_offset": 90,  "bonus_pts": 38},
	]

	var used_names: Array[String] = []
	var opponents: Array[Dictionary] = []
	var all_ids: Array[String] = GameState.hero_order.duplicate()
	if all_ids.is_empty():
		return opponents

	for tier_cfg: Dictionary in tiers:
		var ai_name: String = AI_NAMES[rng.randi_range(0, AI_NAMES.size() - 1)]
		while used_names.has(ai_name) and used_names.size() < AI_NAMES.size():
			ai_name = AI_NAMES[rng.randi_range(0, AI_NAMES.size() - 1)]
		used_names.append(ai_name)

		var picked_team: Array[Dictionary] = []
		var picked_ids: Array[String] = []
		for slot_idx: int in range(5):
			var chosen_id: String = all_ids[rng.randi_range(0, all_ids.size() - 1)]
			var tries: int = 0
			while picked_ids.has(chosen_id) and tries < 10:
				chosen_id = all_ids[rng.randi_range(0, all_ids.size() - 1)]
				tries += 1
			picked_ids.append(chosen_id)
			picked_team.append({
				"slot": slot_idx,
				"hero_id": chosen_id,
				"level": maxi(1, player_avg_lv + rng.randi_range(-1, 1)),
				"star": player_avg_star,
				"scale": float(tier_cfg["scale"]),
			})

		var ai_units: Array[BattleUnit] = build_enemy_units_from_roster(picked_team)
		var ai_power: int = 0
		for u: BattleUnit in ai_units:
			var tmp: StatCalculator.HeroStats = StatCalculator.HeroStats.new()
			tmp.max_hp = u.max_hp
			tmp.atk = u.base_atk
			tmp.def = u.base_def
			tmp.spd = u.base_spd
			tmp.crit_rate = u.crit_rate
			ai_power += StatCalculator.compute_power(tmp)

		opponents.append({
			"name": ai_name,
			"tier_label": str(tier_cfg["label"]),
			"points": maxi(800, GameState.arena_points + int(tier_cfg["pt_offset"])),
			"win_points": int(tier_cfg["bonus_pts"]),
			"power": ai_power,
			"roster": picked_team,
		})

	return opponents


static func build_enemy_units_from_roster(roster: Array) -> Array[BattleUnit]:
	var list: Array[BattleUnit] = []
	for raw_e: Variant in roster:
		if not (raw_e is Dictionary):
			continue
		var e: Dictionary = raw_e
		var slot_idx: int = int(e.get("slot", 0))
		var hid: String = str(e.get("hero_id", ""))
		var lv: int = maxi(1, int(e.get("level", 1)))
		var st: int = clampi(int(e.get("star", 1)), 1, 6)
		var sc: float = maxf(0.4, float(e.get("scale", 1.0)))
		var def: HeroDefinition = GameState.get_hero_definition(hid)
		if def == null:
			continue
		var stats: StatCalculator.HeroStats = StatCalculator.compute_preview_stats(def, lv, st)
		var skill_def: SkillDefinition = GameState.get_skill_definition(def.skill_id)
		list.append(BattleUnit.create_from_definition(
			"E%d" % slot_idx, 1, slot_idx, def, stats, lv, st, skill_def, false, sc, slot_idx < 2
		))
	return list


static func record_arena_result(won: bool, opponent: Dictionary) -> String:
	var old_rank: Dictionary = get_rank_info(GameState.arena_points)
	var delta_pts: int = int(opponent.get("win_points", 25)) if won else int(old_rank.get("lose_points", -12))
	GameState.arena_points = maxi(800, GameState.arena_points + delta_pts)
	var new_rank: Dictionary = get_rank_info(GameState.arena_points)

	QuestSystem.record_event("q_arena", 1)
	GameState.modes_progress_changed.emit()

	if won:
		var g: int = int(old_rank.get("win_gold", 300))
		var gm: int = int(old_rank.get("win_gems", 25))
		var promo_txt: String = ""
		if int(new_rank["index"]) > int(old_rank["index"]):
			var bonus_gems: int = 120
			gm += bonus_gems
			promo_txt = "\n★ THĂNG HẠNG [%s]! Thưởng thêm +%d Ngọc!" % [str(new_rank["name"]), bonus_gems]
		GameState.add_resources(g, 120, gm, 0)
		SaveManager.save_game()
		return "THẮNG ĐẤU TRƯỜNG! +%d điểm (Hiện: %d • %s)\n+%d Vàng | +120 Đá EXP | +%d Ngọc%s" % [
			delta_pts, GameState.arena_points, str(new_rank["name"]), g, gm, promo_txt
		]
	else:
		GameState.add_resources(80, 40, 0, 0)
		SaveManager.save_game()
		return "THUA ĐẤU TRƯỜNG (%d điểm • Hiện: %d • %s)\nThưởng khích lệ: +80 Vàng | +40 Đá EXP" % [
			delta_pts, GameState.arena_points, str(new_rank["name"])
		]
