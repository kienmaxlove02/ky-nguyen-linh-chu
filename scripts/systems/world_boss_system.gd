class_name WorldBossSystem
extends RefCounted


static func get_max_attempts() -> int:
	return maxi(1, int(GameState.world_boss_config.get("max_daily_attempts", 2)))


static func get_max_rounds() -> int:
	return maxi(5, int(GameState.world_boss_config.get("max_rounds", 10)))


static func ensure_daily_reset() -> void:
	var today: String = GameState.get_trusted_today_date()
	if GameState.world_boss_date != today:
		GameState.world_boss_date = today
		GameState.world_boss_attempts = 0
		GameState.world_boss_daily_best = 0
		GameState.world_boss_claimed_milestones.clear()
		GameState.call_deferred("emit_signal", "modes_progress_changed")


static func get_remaining_attempts() -> int:
	ensure_daily_reset()
	return maxi(0, get_max_attempts() - GameState.world_boss_attempts)


static func get_today_boss() -> Dictionary:
	ensure_daily_reset()
	var bosses_raw: Variant = GameState.world_boss_config.get("bosses", [])
	if not (bosses_raw is Array) or (bosses_raw as Array).is_empty():
		return {}
	var bosses: Array = bosses_raw as Array
	var unix_day: int = int(Time.get_unix_time_from_datetime_string(GameState.get_trusted_today_date() + "T00:00:00"))
	var day_num: int = int(floor(float(maxi(0, unix_day)) / 86400.0))
	var idx: int = day_num % bosses.size()
	return (bosses[idx] as Dictionary).duplicate(true)


static func can_challenge() -> Dictionary:
	ensure_daily_reset()
	if not GameState.is_feature_unlocked("world_boss"):
		return {"ok": false, "reason": GameState.get_feature_lock_hint("world_boss")}
	if get_remaining_attempts() <= 0:
		return {"ok": false, "reason": "Đã hết %d lượt khiêu chiến Trùm Thế Giới hôm nay!" % get_max_attempts()}
	if GameState.get_formation_power() <= 0:
		return {"ok": false, "reason": "Đội hình chưa có tướng xuất trận!"}
	return {"ok": true, "reason": ""}


static func build_boss_units() -> Array[BattleUnit]:
	var boss: Dictionary = get_today_boss()
	var list: Array[BattleUnit] = []
	if boss.is_empty():
		return list
	var hid: String = str(boss.get("hero_id", "hero_viem_long"))
	var def: HeroDefinition = GameState.get_hero_definition(hid)
	if def == null:
		return list

	# Scale cấp Trùm nhẹ theo tiến độ để cả tân thủ lẫn cuối game đều có 10 hiệp gây sát thương hấp dẫn
	var avg_lv: int = 1
	var cnt: int = 0
	for fid: String in GameState.formation:
		var inst: HeroInstance = GameState.get_hero_instance(fid)
		if inst != null:
			avg_lv += inst.level
			cnt += 1
	if cnt > 0:
		avg_lv = maxi(1, int(round(float(avg_lv - 1) / float(cnt))))
	var boss_lv: int = clampi(maxi(15, int(round(float(avg_lv) * 0.92))), 15, 140)
	var boss_star: int = clampi(2 + int(floor(float(boss_lv) / 30.0)), 2, 6)

	var stats: StatCalculator.HeroStats = StatCalculator.compute_preview_stats(def, boss_lv, boss_star)
	var skill_def: SkillDefinition = GameState.get_skill_definition(def.skill_id)
	var unit: BattleUnit = BattleUnit.create_from_definition(
		"E0",
		1,
		0,
		def,
		stats,
		boss_lv,
		boss_star,
		skill_def,
		true,
		1.0,
		true
	)
	unit.name = str(boss.get("name", def.name))
	unit.element = GameEnums.element_from_string(str(boss.get("element", "FIRE")))
	unit.max_hp = 99999999
	unit.hp = unit.max_hp
	unit.base_atk = maxi(35, int(round(float(unit.base_atk) * float(boss.get("atk_scale", 1.15)) * 0.85)))
	unit.base_def = maxi(20, int(round(float(unit.base_def) * float(boss.get("def_scale", 1.0)) * 0.85)))
	unit.immortal = true
	list.append(unit)
	return list


static func record_boss_result(total_damage: int) -> String:
	ensure_daily_reset()
	var dmg: int = maxi(0, total_damage)
	GameState.world_boss_attempts += 1
	var is_new_record: bool = dmg > GameState.world_boss_all_time_best
	if dmg > GameState.world_boss_daily_best:
		GameState.world_boss_daily_best = dmg
	if dmg > GameState.world_boss_all_time_best:
		GameState.world_boss_all_time_best = dmg

	# Thưởng tham chiến cơ bản mỗi lượt dựa theo sát thương
	var base_gold: int = clampi(4000 + int(floor(float(dmg) * 0.08)), 4000, 120000)
	var base_exp: int = int(round(float(base_gold) * 0.5))
	GameState.add_resources(base_gold, base_exp, 0, 0)
	GameState.modes_progress_changed.emit()
	SaveManager.save_game()

	var rec_txt: String = "\n★ KỶ LỤC CÁ NHÂN MỚI!" if is_new_record else ""
	return "HOÀN THÀNH KHIÊU CHIẾN TRÙM THẾ GIỚI!\nTổng sát thương gây ra: %s%s\nThưởng tham chiến: +%s Vàng | +%s Đá EXP\nHãy nhận thưởng Mốc Sát Thương ở màn Trùm Thế Giới!" % [
		UiFormat.compact_number(dmg),
		rec_txt,
		UiFormat.compact_number(base_gold),
		UiFormat.compact_number(base_exp),
	]


static func get_milestones_status() -> Array[Dictionary]:
	ensure_daily_reset()
	var out: Array[Dictionary] = []
	var raw_ms: Variant = GameState.world_boss_config.get("milestones", [])
	if not (raw_ms is Array):
		return out
	for m_v: Variant in (raw_ms as Array):
		if not (m_v is Dictionary):
			continue
		var m: Dictionary = (m_v as Dictionary).duplicate(true)
		var mid: String = str(m.get("id", ""))
		var req_dmg: int = int(m.get("damage", 0))
		var claimed: bool = GameState.world_boss_claimed_milestones.has(mid)
		var unlocked: bool = GameState.world_boss_daily_best >= req_dmg
		m["claimed"] = claimed
		m["unlocked"] = unlocked
		m["can_claim"] = unlocked and not claimed
		out.append(m)
	return out


static func has_claimable_milestone() -> bool:
	if not GameState.is_feature_unlocked("world_boss"):
		return false
	for m: Dictionary in get_milestones_status():
		if bool(m.get("can_claim", false)):
			return true
	return false


static func claim_milestone(milestone_id: String) -> Dictionary:
	ensure_daily_reset()
	for m: Dictionary in get_milestones_status():
		if str(m.get("id", "")) != milestone_id:
			continue
		if bool(m.get("claimed", false)):
			return {"ok": false, "message": "Mốc thưởng này đã được nhận hôm nay!"}
		if not bool(m.get("unlocked", false)):
			return {"ok": false, "message": "Chưa đạt sát thương yêu cầu (%s)." % UiFormat.compact_number(int(m.get("damage", 0)))}

		var g: int = int(m.get("gold", 0))
		var e: int = int(m.get("exp_stone", 0))
		var gm: int = int(m.get("gems", 0))
		var sh: int = int(m.get("shards", 0))
		var rid: String = str(m.get("rune_id", ""))

		GameState.world_boss_claimed_milestones.append(milestone_id)
		GameState.add_resources(g, e, gm, 0)
		if sh > 0:
			GameState.add_hero_shards(sh, true)
		var parts: Array[String] = [
			"+%s Vàng" % UiFormat.compact_number(g),
			"+%s EXP" % UiFormat.compact_number(e),
			"+%d Ngọc" % gm,
		]
		if sh > 0:
			parts.append("+%d Mảnh" % sh)
		if not rid.is_empty() and GameState.add_rune(rid, 1, true):
			var rdef: Dictionary = GameState.rune_defs.get(rid, {}) as Dictionary
			parts.append("+1 %s" % str(rdef.get("name", rid)))

		GameState.modes_progress_changed.emit()
		SaveManager.save_game()
		return {"ok": true, "message": "Nhận %s thành công: %s!" % [str(m.get("title", "Mốc")), " | ".join(parts)]}

	return {"ok": false, "message": "Không tìm thấy mốc thưởng."}
