class_name ArenaSystem
extends RefCounted

const DAILY_FREE_ATTEMPTS: int = 5
const SEASON_MIN_MATCHES: int = 3
const SEASON_SECONDS: int = 7 * 86400
const SEASON_WIN_MILESTONES: Array[Dictionary] = [
	{"wins": 3, "gold": 25000, "gems": 150, "tickets": 1, "shards": 10},
	{"wins": 10, "gold": 60000, "gems": 300, "tickets": 2, "shards": 25},
	{"wins": 20, "gold": 120000, "gems": 500, "tickets": 3, "shards": 45},
]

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
			"season_exp": 600,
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
		"season_exp": int(cur.get("season_exp", 600)),
		"season_gems": int(cur.get("season_gems", 200)),
		"season_tickets": int(cur.get("season_tickets", 0)),
	}


static func compute_season_id_from_date(date_str: String) -> String:
	var unix_day: int = int(Time.get_unix_time_from_datetime_string(date_str + "T00:00:00"))
	if unix_day <= 0:
		unix_day = int(Time.get_unix_time_from_system())
	var week_num: int = int(floor(float(unix_day) / float(SEASON_SECONDS)))
	return "S%d" % week_num


static func ensure_season_sync() -> void:
	var cur_sid: String = compute_season_id_from_date(GameState.get_trusted_today_date())
	if GameState.arena_season_id != cur_sid:
		GameState.arena_season_id = cur_sid
		GameState.arena_season_matches = 0
		GameState.arena_season_wins = 0
		GameState.arena_season_claimed_milestones.clear()
		GameState.call_deferred("emit_signal", "modes_progress_changed")


static func get_season_win_milestones_status() -> Array[Dictionary]:
	ensure_season_sync()
	var out: Array[Dictionary] = []
	for m: Dictionary in SEASON_WIN_MILESTONES:
		var w: int = int(m["wins"])
		var entry: Dictionary = m.duplicate(true)
		var claimed: bool = GameState.arena_season_claimed_milestones.has(w)
		var unlocked: bool = GameState.arena_season_wins >= w
		entry["claimed"] = claimed
		entry["unlocked"] = unlocked
		entry["can_claim"] = unlocked and not claimed
		out.append(entry)
	return out


static func claim_season_win_milestone(target_wins: int) -> Dictionary:
	ensure_season_sync()
	for m: Dictionary in get_season_win_milestones_status():
		if int(m["wins"]) != target_wins:
			continue
		if bool(m["claimed"]):
			return {"ok": false, "message": "Đã nhận mốc %d trận thắng mùa này!" % target_wins}
		if not bool(m["unlocked"]):
			return {"ok": false, "message": "Cần thắng %d trận mùa này (hiện %d)." % [target_wins, GameState.arena_season_wins]}
		GameState.arena_season_claimed_milestones.append(target_wins)
		GameState.add_resources(int(m["gold"]), 0, int(m["gems"]), int(m["tickets"]))
		GameState.add_hero_shards(int(m["shards"]), true)
		GameState.modes_progress_changed.emit()
		SaveManager.save_game()
		return {
			"ok": true,
			"message": "Nhận mốc %d thắng mùa giải: +%s Vàng | +%d Ngọc | +%d Vé | +%d Mảnh!" % [
				target_wins, UiFormat.compact_number(int(m["gold"])), int(m["gems"]), int(m["tickets"]), int(m["shards"])
			],
		}
	return {"ok": false, "message": "Không tìm thấy mốc thưởng."}


static func get_season_info() -> Dictionary:
	ensure_season_sync()
	var cur_sid: String = GameState.arena_season_id
	var now_u: int = GameState.get_trusted_now_unix()
	var rem_sec: int = SEASON_SECONDS - (now_u % SEASON_SECONDS)
	var days_left: int = maxi(1, int(ceil(float(rem_sec) / 86400.0)))
	var rinfo: Dictionary = get_rank_info(GameState.arena_points)
	var claimed: bool = GameState.arena_season_claimed_id == cur_sid
	var matches: int = GameState.arena_season_matches
	var can_claim: bool = (not claimed) and (matches >= SEASON_MIN_MATCHES)
	return {
		"season_id": cur_sid,
		"days_left": days_left,
		"matches": matches,
		"min_matches": SEASON_MIN_MATCHES,
		"claimed": claimed,
		"can_claim": can_claim,
		"rank_name": str(rinfo["name"]),
		"rank_index": int(rinfo["index"]),
		"season_exp": int(rinfo.get("season_exp", 600)),
		"season_gems": int(rinfo.get("season_gems", 200)),
		"season_tickets": int(rinfo.get("season_tickets", 0)),
		"grants_ssr_rune": int(rinfo["index"]) >= 7,
	}


static func claim_season_reward() -> Dictionary:
	var info: Dictionary = get_season_info()
	if bool(info["claimed"]):
		return {"ok": false, "message": "Bạn đã nhận thưởng Mùa Giải tuần này rồi!"}
	if not bool(info["can_claim"]):
		return {"ok": false, "message": "Cần đánh ít nhất %d trận Đấu Trường trong tuần (%d/%d)." % [SEASON_MIN_MATCHES, int(info["matches"]), SEASON_MIN_MATCHES]}

	var s_exp: int = int(info["season_exp"])
	var s_gems: int = int(info["season_gems"])
	var s_tk: int = int(info["season_tickets"])
	GameState.arena_season_claimed_id = str(info["season_id"])
	GameState.add_resources(0, s_exp, s_gems, s_tk)

	var parts: Array[String] = ["+%d Đá EXP" % s_exp, "+%d Ngọc" % s_gems]
	if s_tk > 0:
		parts.append("+%d Vé Triệu Hồi" % s_tk)

	if bool(info["grants_ssr_rune"]):
		var rng: RandomNumberGenerator = RandomNumberGenerator.new()
		rng.randomize()
		var rid: String = GameState.roll_rune_reward(true, true, rng)
		if not rid.is_empty():
			var rdef: Dictionary = GameState.rune_defs.get(rid, {}) as Dictionary
			parts.append("+1 %s (SSR)" % str(rdef.get("name", rid)))
			GameState.inventory_changed.emit()

	GameState.modes_progress_changed.emit()
	SaveManager.save_game()
	return {
		"ok": true,
		"message": "Nhận thưởng Mùa Giải [%s]: %s!" % [str(info["rank_name"]), " | ".join(parts)],
	}


static func ensure_daily_reset() -> void:
	var today: String = GameState.get_trusted_today_date()
	if GameState.arena_daily_date != today:
		GameState.arena_daily_date = today
		GameState.arena_attempts_used = 0
		GameState.arena_defeated_ids.clear()
		GameState.call_deferred("emit_signal", "modes_progress_changed")


static func get_remaining_attempts() -> int:
	ensure_daily_reset()
	return maxi(0, DAILY_FREE_ATTEMPTS - GameState.arena_attempts_used)


static func is_opponent_defeated(opp_id: String) -> bool:
	ensure_daily_reset()
	return not opp_id.is_empty() and GameState.arena_defeated_ids.has(opp_id)


static func can_challenge(opponent: Dictionary) -> Dictionary:
	ensure_daily_reset()
	if get_remaining_attempts() <= 0:
		return {"ok": false, "reason": "Đã hết %d lượt Đấu Trường hôm nay! Hãy quay lại vào ngày mai." % DAILY_FREE_ATTEMPTS}
	var oid: String = str(opponent.get("id", ""))
	if is_opponent_defeated(oid):
		return {"ok": false, "reason": "Bạn đã đánh bại đối thủ này. Hãy bấm 'Làm Mới Đối Thủ' để tìm đối thủ mới."}
	if GameState.get_formation_power() <= 0:
		return {"ok": false, "reason": "Đội hình chưa có tướng xuất trận!"}
	return {"ok": true, "reason": ""}


static func generate_ai_opponents() -> Array[Dictionary]:
	ensure_daily_reset()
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

	var now_stamp: int = GameState.get_trusted_now_unix()
	var opp_idx: int = 0
	for tier_cfg: Dictionary in tiers:
		opp_idx += 1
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
			"id": "opp_%d_%d" % [now_stamp, opp_idx],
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
	ensure_daily_reset()
	ensure_season_sync()
	GameState.arena_attempts_used += 1
	GameState.arena_season_matches += 1
	var old_rank: Dictionary = get_rank_info(GameState.arena_points)
	var delta_pts: int = int(opponent.get("win_points", 25)) if won else int(old_rank.get("lose_points", -12))
	GameState.arena_points = maxi(800, GameState.arena_points + delta_pts)
	var new_rank: Dictionary = get_rank_info(GameState.arena_points)

	QuestSystem.record_event("q_arena", 1)
	if won:
		GameState.arena_season_wins += 1
		var oid: String = str(opponent.get("id", ""))
		if not oid.is_empty() and not GameState.arena_defeated_ids.has(oid):
			GameState.arena_defeated_ids.append(oid)
		var g: int = int(old_rank.get("win_gold", 300))
		var gm: int = int(old_rank.get("win_gems", 25))
		var promo_txt: String = ""
		var new_idx: int = int(new_rank["index"])
		if new_idx > GameState.arena_highest_rank_index:
			GameState.arena_highest_rank_index = new_idx
			var bonus_gems: int = 120
			gm += bonus_gems
			promo_txt = "\n★ THĂNG HẠNG LẦN ĐẦU [%s]! Thưởng thêm +%d Ngọc!" % [str(new_rank["name"]), bonus_gems]
		GameState.add_resources(g, 120, gm, 0)
		GameState.modes_progress_changed.emit()
		SaveManager.save_game()
		return "THẮNG ĐẤU TRƯỜNG! +%d điểm (Hiện: %d • %s | Còn %d/%d lượt)\n+%d Vàng | +120 Đá EXP | +%d Ngọc%s" % [
			delta_pts, GameState.arena_points, str(new_rank["name"]),
			get_remaining_attempts(), DAILY_FREE_ATTEMPTS, g, gm, promo_txt
		]
	else:
		GameState.add_resources(80, 40, 0, 0)
		GameState.modes_progress_changed.emit()
		SaveManager.save_game()
		return "THUA ĐẤU TRƯỜNG (%d điểm • Hiện: %d • %s | Còn %d/%d lượt)\nThưởng khích lệ: +80 Vàng | +40 Đá EXP" % [
			delta_pts, GameState.arena_points, str(new_rank["name"]),
			get_remaining_attempts(), DAILY_FREE_ATTEMPTS
		]
