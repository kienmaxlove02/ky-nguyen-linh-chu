class_name TowerSystem
extends RefCounted


static func get_max_floor() -> int:
	return maxi(1, GameState.tower_floors.size())


static func get_current_floor() -> int:
	return clampi(GameState.tower_floor, 1, get_max_floor())


static func is_all_cleared() -> bool:
	return GameState.tower_floor > get_max_floor()


static func get_floor_data(floor_num: int) -> Dictionary:
	return GameState.tower_floors.get(floor_num, {}) as Dictionary


static func build_enemy_units(floor_num: int) -> Array[BattleUnit]:
	var list: Array[BattleUnit] = []
	var fdata: Dictionary = get_floor_data(floor_num)
	if fdata.is_empty():
		return list
	var raw_enemies: Variant = fdata.get("enemies", [])
	if not (raw_enemies is Array):
		return list

	for raw_e: Variant in raw_enemies:
		if not (raw_e is Dictionary):
			continue
		var e: Dictionary = raw_e
		var slot_idx: int = int(e.get("slot", 0))
		var hid: String = str(e.get("hero_id", ""))
		var lv: int = maxi(1, int(e.get("level", 1)))
		var st: int = clampi(int(e.get("star", 1)), 1, HeroInstance.MAX_STAR)
		var sc: float = maxf(0.3, float(e.get("scale", 1.0)))
		var boss_flag: bool = bool(e.get("is_boss", false))
		var def: HeroDefinition = GameState.get_hero_definition(hid)
		if def == null:
			continue
		var stats: StatCalculator.HeroStats = StatCalculator.compute_preview_stats(def, lv, st)
		var skill_def: SkillDefinition = GameState.get_skill_definition(def.skill_id)
		var unit: BattleUnit = BattleUnit.create_from_definition(
			"E%d" % slot_idx, 1, slot_idx, def, stats, lv, st, skill_def, boss_flag, sc, slot_idx < 2
		)
		list.append(unit)
	return list


static func compute_enemy_power(floor_num: int) -> int:
	var units: Array[BattleUnit] = build_enemy_units(floor_num)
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


static func claim_floor_victory(floor_num: int) -> String:
	var fdata: Dictionary = get_floor_data(floor_num)
	if fdata.is_empty():
		return "Chiến thắng tầng Tháp!"

	var g: int = int(fdata.get("reward_gold", 300))
	var e: int = int(fdata.get("reward_exp", 150))
	var gm: int = int(fdata.get("reward_gems", 40))
	var tk: int = int(fdata.get("reward_tickets", 0))
	var sh: int = int(fdata.get("reward_shards", 0))
	var eq_id: String = str(fdata.get("reward_equip", ""))

	var is_new_clear: bool = floor_num == GameState.tower_floor
	if is_new_clear:
		GameState.tower_floor += 1
		GameState.add_resources(g, e, gm, tk)
		if sh > 0:
			GameState.add_hero_shards(sh, true)
		var parts: Array[String] = ["+%d Vàng" % g, "+%d Đá EXP" % e, "+%d Ngọc" % gm]
		if tk > 0:
			parts.append("+%d Vé Triệu Hồi" % tk)
		if sh > 0:
			parts.append("+%d Mảnh Tướng" % sh)
		if not eq_id.is_empty():
			var item: EquipmentInstance = GameState.create_and_add_equipment(eq_id, true)
			if item != null:
				parts.append("+1 %s (%s)" % [item.name, GameEnums.rarity_to_string(item.rarity)])

		# Nguồn rơi Cổ Ngữ: chắc chắn rơi ở tầng Boss (bội số 5), 25% rơi ở tầng thường
		var rng: RandomNumberGenerator = RandomNumberGenerator.new()
		rng.randomize()
		var is_boss_floor: bool = (floor_num % 5 == 0)
		if is_boss_floor or rng.randf() < 0.25:
			var allow_ssr: bool = floor_num >= 15
			var force_ssr: bool = is_boss_floor and floor_num >= 25
			var rid: String = GameState.roll_rune_reward(allow_ssr, force_ssr, rng)
			if not rid.is_empty():
				var rdef: Dictionary = GameState.rune_defs.get(rid, {}) as Dictionary
				parts.append("+1 %s (%s)" % [str(rdef.get("name", rid)), str(rdef.get("rarity", "SR"))])
				GameState.inventory_changed.emit()

		QuestSystem.record_event("q_tower", 1)
		GameState.modes_progress_changed.emit()
		SaveManager.save_game()
		return "VƯỢT TẦNG %d THÀNH CÔNG!\n%s" % [floor_num, "  |  ".join(parts)]

	# Chỉ tính nhiệm vụ q_tower khi đã chinh phục hết đỉnh tháp (không tính khi đánh lại tầng cũ lúc đang leo)
	if is_all_cleared():
		QuestSystem.record_event("q_tower", 1)
	SaveManager.save_game()
	return "Đã hoàn thành luyện tập Tầng %d!" % floor_num
