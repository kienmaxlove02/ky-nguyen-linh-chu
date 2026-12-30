class_name WeeklyTrialSystem
extends RefCounted

const WEEK_SECONDS: int = 7 * 86400


static func ensure_weekly_reset() -> void:
	var cur_wid: String = ArenaSystem.compute_season_id_from_date(GameState.get_trusted_today_date())
	if GameState.weekly_trial_week_id != cur_wid:
		GameState.weekly_trial_week_id = cur_wid
		GameState.weekly_trial_cleared_stage = 0
		GameState.weekly_trial_claimed_stages.clear()
		GameState.call_deferred("emit_signal", "modes_progress_changed")


static func get_days_left() -> int:
	ensure_weekly_reset()
	var now_u: int = GameState.get_trusted_now_unix()
	var rem_sec: int = WEEK_SECONDS - (now_u % WEEK_SECONDS)
	return maxi(1, int(ceil(float(rem_sec) / 86400.0)))


static func get_current_theme() -> Dictionary:
	ensure_weekly_reset()
	var themes_raw: Variant = GameState.weekly_trials_config.get("themes", [])
	if not (themes_raw is Array) or (themes_raw as Array).is_empty():
		return {"id": "default", "name": "Thử Thách Tuần", "description": "", "modifier": {}}
	var themes: Array = themes_raw as Array
	var week_num: int = int(GameState.weekly_trial_week_id.trim_prefix("S")) if GameState.weekly_trial_week_id.begins_with("S") else 0
	return (themes[posmod(week_num, themes.size())] as Dictionary).duplicate(true)


static func get_stages() -> Array[Dictionary]:
	ensure_weekly_reset()
	var out: Array[Dictionary] = []
	var raw_st: Variant = GameState.weekly_trials_config.get("stages", [])
	if not (raw_st is Array):
		return out
	for s_v: Variant in (raw_st as Array):
		if s_v is Dictionary:
			var s: Dictionary = (s_v as Dictionary).duplicate(true)
			var num: int = int(s.get("stage", 0))
			s["cleared"] = num <= GameState.weekly_trial_cleared_stage
			s["unlocked"] = num <= GameState.weekly_trial_cleared_stage + 1
			out.append(s)
	return out


static func get_stage_data(stage_num: int) -> Dictionary:
	for s: Dictionary in get_stages():
		if int(s.get("stage", 0)) == stage_num:
			return s
	return {}


static func can_challenge_stage(stage_num: int) -> Dictionary:
	ensure_weekly_reset()
	if not GameState.is_feature_unlocked("weekly_trial"):
		return {"ok": false, "reason": GameState.get_feature_lock_hint("weekly_trial")}
	var st: Dictionary = get_stage_data(stage_num)
	if st.is_empty():
		return {"ok": false, "reason": "Ải thử thách không tồn tại."}
	if stage_num > GameState.weekly_trial_cleared_stage + 1:
		return {"ok": false, "reason": "Hãy vượt Ải Thử Thách %d trước!" % (stage_num - 1)}
	if GameState.get_formation_power() <= 0:
		return {"ok": false, "reason": "Đội hình chưa có tướng xuất trận!"}
	return {"ok": true, "reason": ""}


static func _matches_ally_element(unit: BattleUnit, modifier: Dictionary) -> bool:
	var single_el: String = str(modifier.get("ally_element", "")).strip_edges().to_upper()
	var multi_el: Variant = modifier.get("ally_elements", [])
	if single_el.is_empty() and (not (multi_el is Array) or (multi_el as Array).is_empty()):
		return true
	var u_el: String = GameEnums.element_to_string(unit.element)
	if not single_el.is_empty() and u_el == single_el:
		return true
	if multi_el is Array:
		for e_v: Variant in (multi_el as Array):
			if str(e_v).to_upper() == u_el:
				return true
	return false


static func build_player_units_with_modifier() -> Array[BattleUnit]:
	var units: Array[BattleUnit] = BattleEngine.build_player_units_from_state()
	var theme: Dictionary = get_current_theme()
	var mod: Dictionary = theme.get("modifier", {}) as Dictionary
	var hp_p: float = float(mod.get("ally_hp_pct", 0.0))
	var atk_p: float = float(mod.get("ally_atk_pct", 0.0))
	var def_p: float = float(mod.get("ally_def_pct", 0.0))
	var crit_b: float = float(mod.get("ally_crit_bonus", 0.0))
	var cdmg_b: float = float(mod.get("ally_crit_dmg_bonus", 0.0))

	for u: BattleUnit in units:
		if not _matches_ally_element(u, mod):
			continue
		if hp_p > 0.0:
			u.max_hp = int(round(float(u.max_hp) * (1.0 + hp_p)))
			u.hp = u.max_hp
		if atk_p > 0.0:
			u.base_atk = int(round(float(u.base_atk) * (1.0 + atk_p)))
		if def_p > 0.0:
			u.base_def = int(round(float(u.base_def) * (1.0 + def_p)))
		if crit_b > 0.0:
			u.crit_rate = clampf(u.crit_rate + crit_b, 0.05, 0.95)
		if cdmg_b > 0.0:
			u.crit_dmg += cdmg_b
	return units


static func build_enemy_units(stage_num: int) -> Array[BattleUnit]:
	var list: Array[BattleUnit] = []
	var st: Dictionary = get_stage_data(stage_num)
	if st.is_empty():
		return list
	var theme: Dictionary = get_current_theme()
	var mod: Dictionary = theme.get("modifier", {}) as Dictionary
	var e_hp_p: float = float(mod.get("enemy_hp_pct", 0.0))
	var e_atk_p: float = float(mod.get("enemy_atk_pct", 0.0))
	var e_def_p: float = float(mod.get("enemy_def_pct", 0.0))

	var lv: int = maxi(1, int(st.get("level", 20)))
	var star: int = clampi(int(st.get("star", 2)), 1, 6)
	var sc: float = maxf(0.5, float(st.get("scale", 1.0)))
	var raw_e: Variant = st.get("enemies", [])
	if not (raw_e is Array):
		return list
	for idx: int in range(mini(5, (raw_e as Array).size())):
		var hid: String = str((raw_e as Array)[idx])
		var def: HeroDefinition = GameState.get_hero_definition(hid)
		if def == null:
			continue
		var stats: StatCalculator.HeroStats = StatCalculator.compute_preview_stats(def, lv, star)
		var sk: SkillDefinition = GameState.get_skill_definition(def.skill_id)
		var u: BattleUnit = BattleUnit.create_from_definition(
			"E%d" % idx, 1, idx, def, stats, lv, star, sk, idx == 0, sc, idx < 2
		)
		if e_hp_p > 0.0:
			u.max_hp = int(round(float(u.max_hp) * (1.0 + e_hp_p)))
			u.hp = u.max_hp
		if e_atk_p > 0.0:
			u.base_atk = int(round(float(u.base_atk) * (1.0 + e_atk_p)))
		if e_def_p > 0.0:
			u.base_def = int(round(float(u.base_def) * (1.0 + e_def_p)))
		list.append(u)
	return list


static func record_stage_victory(stage_num: int) -> String:
	ensure_weekly_reset()
	var st: Dictionary = get_stage_data(stage_num)
	if st.is_empty():
		return "Hoàn thành ải Thử Thách Tuần!"

	var first_this_week: bool = not GameState.weekly_trial_claimed_stages.has(stage_num)
	if stage_num > GameState.weekly_trial_cleared_stage:
		GameState.weekly_trial_cleared_stage = stage_num

	if first_this_week:
		GameState.weekly_trial_claimed_stages.append(stage_num)
		var g: int = int(st.get("gold", 20000))
		var e: int = int(st.get("exp_stone", 10000))
		var gm: int = int(st.get("gems", 100))
		var tk: int = int(st.get("tickets", 0))
		var sh: int = int(st.get("shards", 0))
		var eq_r: String = str(st.get("equip_rarity", "")).to_upper()

		GameState.add_resources(g, e, gm, tk)
		if sh > 0:
			GameState.add_hero_shards(sh, true)

		var parts: Array[String] = [
			"+%s Vàng" % UiFormat.compact_number(g),
			"+%s EXP" % UiFormat.compact_number(e),
			"+%d Ngọc" % gm,
		]
		if tk > 0:
			parts.append("+%d Vé" % tk)
		if sh > 0:
			parts.append("+%d Mảnh" % sh)
		if not eq_r.is_empty():
			var item: EquipmentInstance = _grant_random_equip(GameEnums.rarity_from_string(eq_r))
			if item != null:
				parts.append("+1 %s (%s)" % [item.name, eq_r])

		GameState.modes_progress_changed.emit()
		SaveManager.save_game()
		return "VƯỢT %s THÀNH CÔNG!\n%s" % [str(st.get("name", "Ải Tuần")), " | ".join(parts)]

	SaveManager.save_game()
	return "Đã luyện tập lại Ải Thử Thách %d (đã nhận thưởng tuần này)." % stage_num


static func _grant_random_equip(rar: GameEnums.Rarity) -> EquipmentInstance:
	var pool: Array[String] = []
	for tid: String in GameState.equip_order:
		var def: EquipmentDefinition = GameState.get_equipment_definition(tid)
		if def != null and def.rarity == rar:
			pool.append(tid)
	if pool.is_empty():
		return null
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.randomize()
	return GameState.create_and_add_equipment(pool[rng.randi_range(0, pool.size() - 1)], true)


static func has_playable_stages() -> bool:
	if not GameState.is_feature_unlocked("weekly_trial"):
		return false
	ensure_weekly_reset()
	return GameState.weekly_trial_cleared_stage < get_stages().size()
