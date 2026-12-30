class_name BattleEngine
extends RefCounted

const MAX_ROUNDS: int = 15
const ATTACK_RAGE_GAIN: int = 50
const HIT_RAGE_GAIN: int = 15
const CRIT_HIT_RAGE_GAIN: int = 20

var units: Array[BattleUnit] = []
var events: Array[BattleEvent] = []
var winner_team: int = -1
var total_rounds: int = 0
var total_player_damage: int = 0
var _summoner_rage: int = 0
var _world_boss_mode: bool = false
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func run_battle(
	player_units: Array[BattleUnit],
	enemy_units: Array[BattleUnit],
	seed_val: int = 0,
	max_rounds_override: int = 0,
	world_boss_mode: bool = false
) -> Dictionary:
	units.clear()
	events.clear()
	winner_team = -1
	total_rounds = 0
	total_player_damage = 0
	_summoner_rage = 0
	_world_boss_mode = world_boss_mode
	var eff_max_rounds: int = max_rounds_override if max_rounds_override > 0 else MAX_ROUNDS

	if seed_val != 0:
		_rng.seed = seed_val
	else:
		_rng.randomize()

	for u: BattleUnit in player_units:
		if u != null:
			units.append(u)
	for u: BattleUnit in enemy_units:
		if u != null:
			units.append(u)

	var initial_snapshots: Array[Dictionary] = []
	for u: BattleUnit in units:
		initial_snapshots.append(u.to_snapshot())

	var start_ev: BattleEvent = BattleEvent.new()
	start_ev.type = BattleEvent.Type.BATTLE_START
	start_ev.log_text = "Trận chiến bắt đầu!"
	events.append(start_ev)

	if _check_winner() != -1:
		_finalize_battle()
		return _build_result(initial_snapshots)

	for round_idx: int in range(1, eff_max_rounds + 1):
		total_rounds = round_idx
		var r_ev: BattleEvent = BattleEvent.new()
		r_ev.type = BattleEvent.Type.ROUND_START
		r_ev.round_num = round_idx
		r_ev.log_text = "— Hiệp %d —" % round_idx
		events.append(r_ev)

		var turn_order: Array[BattleUnit] = _get_turn_order()
		for actor: BattleUnit in turn_order:
			if not actor.is_alive():
				continue
			if _check_winner() != -1:
				break

			_execute_unit_turn(actor, round_idx)

			if actor.team == 0 and _check_winner() == -1:
				_summoner_rage = clampi(_summoner_rage + 20, 0, 100)
				if _summoner_rage >= 100:
					_trigger_summoner_skill(round_idx)

			if _check_winner() != -1:
				break

		if _check_winner() != -1:
			break

	if _world_boss_mode:
		# Trùm Thế Giới luôn hoàn thành trận đấu và ghi nhận tổng sát thương đã gây ra
		winner_team = 0
	else:
		if winner_team == -1:
			winner_team = _check_winner()
		if winner_team == -1:
			# Hết 15 hiệp chưa hạ hết địch -> phe tấn công thua
			winner_team = 1

	_finalize_battle()
	return _build_result(initial_snapshots)


func _build_result(initial_snapshots: Array[Dictionary]) -> Dictionary:
	return {
		"winner_team": winner_team,
		"rounds": total_rounds,
		"total_player_damage": total_player_damage,
		"events": events,
		"initial_snapshots": initial_snapshots,
	}


func _finalize_battle() -> void:
	var end_ev: BattleEvent = BattleEvent.new()
	end_ev.type = BattleEvent.Type.BATTLE_END
	end_ev.round_num = total_rounds
	end_ev.winner_team = winner_team
	end_ev.log_text = "CHIẾN THẮNG!" if winner_team == 0 else "THẤT BẠI!"
	events.append(end_ev)


func _get_turn_order() -> Array[BattleUnit]:
	var alive: Array[BattleUnit] = []
	for u: BattleUnit in units:
		if u.is_alive():
			alive.append(u)
	alive.sort_custom(func(a: BattleUnit, b: BattleUnit) -> bool:
		var spd_a: int = a.get_effective_spd()
		var spd_b: int = b.get_effective_spd()
		if spd_a != spd_b:
			return spd_a > spd_b
		if a.team != b.team:
			return a.team < b.team
		return a.slot < b.slot
	)
	return alive


func _execute_unit_turn(actor: BattleUnit, round_idx: int) -> void:
	if actor.has_status(GameEnums.StatusType.STUN):
		var stun_ev: BattleEvent = BattleEvent.new()
		stun_ev.type = BattleEvent.Type.UNIT_ACTION
		stun_ev.round_num = round_idx
		stun_ev.actor_id = actor.unit_id
		stun_ev.actor_rage = actor.rage
		stun_ev.log_text = "%s bị Choáng, bỏ qua lượt!" % actor.name
		events.append(stun_ev)
		_process_turn_end(actor, round_idx)
		return

	if actor.rage >= BattleUnit.MAX_RAGE and actor.skill != null:
		_cast_active_skill(actor, round_idx)
	else:
		_perform_basic_attack(actor, round_idx)

	if actor.is_alive():
		_process_turn_end(actor, round_idx)


func _trigger_summoner_skill(round_idx: int) -> void:
	_summoner_rage = 0
	var allies: Array[BattleUnit] = _get_alive_team(0)
	var enemies: Array[BattleUnit] = _get_alive_team(1)
	if allies.is_empty() or enemies.is_empty():
		return

	var sum_atk: float = 0.0
	for a: BattleUnit in allies:
		sum_atk += a.get_effective_atk()
	var avg_atk: float = sum_atk / float(allies.size())

	var s_ev: BattleEvent = BattleEvent.new()
	s_ev.type = BattleEvent.Type.SUMMONER_SKILL
	s_ev.round_num = round_idx
	s_ev.skill_name = "Linh Chủ Hiệu Triệu"
	s_ev.summoner_rage = 0
	s_ev.log_text = "★ LINH CHỦ kích hoạt [Linh Chủ Hiệu Triệu] công kích toàn sân & tăng Công đội ta!"
	events.append(s_ev)

	for e: BattleUnit in enemies:
		if not e.is_alive():
			continue
		var dmg: int = maxi(1, int(round(avg_atk * 0.65 * (300.0 / (300.0 + e.get_effective_def())))))
		var res: Dictionary = e.take_damage(dmg)
		total_player_damage += dmg
		var d_ev: BattleEvent = BattleEvent.new()
		d_ev.type = BattleEvent.Type.DAMAGE
		d_ev.round_num = round_idx
		d_ev.actor_id = "SUMMONER"
		d_ev.target_id = e.unit_id
		d_ev.is_skill = true
		d_ev.skill_name = "Linh Chủ Hiệu Triệu"
		d_ev.amount = dmg
		d_ev.shield_absorbed = int(res["shield_absorbed"])
		d_ev.target_hp = e.hp
		d_ev.target_max_hp = e.max_hp
		d_ev.target_shield = e.shield
		d_ev.target_rage = e.rage
		d_ev.target_status_tags = e.get_status_tags()
		d_ev.log_text = "Linh Chủ gây %d ST lên %s" % [dmg, e.name]
		events.append(d_ev)
		if bool(res["killed"]):
			var die_ev: BattleEvent = BattleEvent.new()
			die_ev.type = BattleEvent.Type.UNIT_DIE
			die_ev.round_num = round_idx
			die_ev.actor_id = "SUMMONER"
			die_ev.target_id = e.unit_id
			die_ev.log_text = "%s đã gục ngã!" % e.name
			events.append(die_ev)

	for a: BattleUnit in allies:
		if a.is_alive():
			a.apply_status(GameEnums.StatusType.ATK_UP, 2, 0.15, avg_atk)
			var st_ev: BattleEvent = BattleEvent.new()
			st_ev.type = BattleEvent.Type.STATUS_APPLY
			st_ev.round_num = round_idx
			st_ev.actor_id = "SUMMONER"
			st_ev.target_id = a.unit_id
			st_ev.status_type = GameEnums.StatusType.ATK_UP
			st_ev.target_hp = a.hp
			st_ev.target_max_hp = a.max_hp
			st_ev.target_shield = a.shield
			st_ev.target_rage = a.rage
			st_ev.target_status_tags = a.get_status_tags()
			events.append(st_ev)


func _perform_basic_attack(actor: BattleUnit, round_idx: int) -> void:
	var target: BattleUnit = _pick_basic_target(actor)
	if target == null:
		return

	actor.add_rage(ATTACK_RAGE_GAIN)

	var act_ev: BattleEvent = BattleEvent.new()
	act_ev.type = BattleEvent.Type.UNIT_ACTION
	act_ev.round_num = round_idx
	act_ev.actor_id = actor.unit_id
	act_ev.target_id = target.unit_id
	act_ev.is_skill = false
	act_ev.skill_name = "Đánh thường"
	act_ev.actor_rage = actor.rage
	act_ev.summoner_rage = _summoner_rage
	act_ev.log_text = "%s đánh thường vào %s" % [actor.name, target.name]
	events.append(act_ev)

	_apply_damage_hit(actor, target, 1.0, 0.0, false, "Đánh thường", round_idx)


func _cast_active_skill(actor: BattleUnit, round_idx: int) -> void:
	var skill: SkillDefinition = actor.skill
	actor.rage = 0

	var act_ev: BattleEvent = BattleEvent.new()
	act_ev.type = BattleEvent.Type.UNIT_ACTION
	act_ev.round_num = round_idx
	act_ev.actor_id = actor.unit_id
	act_ev.is_skill = true
	act_ev.skill_name = skill.name
	act_ev.actor_rage = actor.rage
	act_ev.summoner_rage = _summoner_rage
	act_ev.log_text = "%s tung tuyệt kỹ [%s]!" % [actor.name, skill.name]
	events.append(act_ev)

	var skill_scale: float = 1.0 + 0.10 * float(maxi(0, actor.skill_level - 1))
	var status_bonus_chance: float = 0.06 if actor.skill_level >= 5 else (0.03 if actor.skill_level == 4 else 0.0)
	var targets: Array[BattleUnit] = _pick_skill_targets(actor, skill.target_type)
	if skill.effect_type == GameEnums.SkillEffectType.HEAL:
		for ally: BattleUnit in targets:
			if not ally.is_alive():
				continue
			var heal_raw: int = StatCalculator.compute_heal(actor.get_effective_atk(), skill.multiplier * skill_scale, _rng)
			var actual_heal: int = ally.heal(heal_raw)
			var h_ev: BattleEvent = BattleEvent.new()
			h_ev.type = BattleEvent.Type.HEAL
			h_ev.round_num = round_idx
			h_ev.actor_id = actor.unit_id
			h_ev.target_id = ally.unit_id
			h_ev.is_skill = true
			h_ev.skill_name = skill.name
			h_ev.amount = actual_heal
			h_ev.target_hp = ally.hp
			h_ev.target_max_hp = ally.max_hp
			h_ev.target_shield = ally.shield
			h_ev.target_rage = ally.rage
			h_ev.target_status_tags = ally.get_status_tags()
			h_ev.log_text = "%s hồi +%d HP cho %s" % [actor.name, actual_heal, ally.name]
			events.append(h_ev)
	else:
		for enemy: BattleUnit in targets:
			if not enemy.is_alive():
				continue
			_apply_damage_hit(actor, enemy, skill.multiplier * skill_scale, skill.bonus_crit, true, skill.name, round_idx)

	# Hồi máu phụ cho đồng minh (ví dụ Mục Sư vừa đánh vừa hồi máu)
	if skill.secondary_heal_mult > 0.0:
		var injured: Array[BattleUnit] = _get_alive_team(actor.team)
		injured.sort_custom(func(a: BattleUnit, b: BattleUnit) -> bool:
			return a.get_hp_ratio() < b.get_hp_ratio()
		)
		var h_count: int = mini(3, injured.size())
		for i: int in range(h_count):
			var ally: BattleUnit = injured[i]
			var h_raw: int = StatCalculator.compute_heal(actor.get_effective_atk(), skill.secondary_heal_mult * skill_scale, _rng)
			var h_actual: int = ally.heal(h_raw)
			if h_actual > 0:
				var h_ev2: BattleEvent = BattleEvent.new()
				h_ev2.type = BattleEvent.Type.HEAL
				h_ev2.round_num = round_idx
				h_ev2.actor_id = actor.unit_id
				h_ev2.target_id = ally.unit_id
				h_ev2.is_skill = true
				h_ev2.skill_name = skill.name
				h_ev2.amount = h_actual
				h_ev2.target_hp = ally.hp
				h_ev2.target_max_hp = ally.max_hp
				h_ev2.target_shield = ally.shield
				h_ev2.target_rage = ally.rage
				h_ev2.target_status_tags = ally.get_status_tags()
				h_ev2.log_text = "%s hồi +%d HP cho %s" % [actor.name, h_actual, ally.name]
				events.append(h_ev2)

	# Tự hồi máu cho bản thân
	if skill.self_heal_mult > 0.0 and actor.is_alive():
		var sh_raw: int = StatCalculator.compute_heal(actor.get_effective_atk(), skill.self_heal_mult * skill_scale, _rng)
		var sh_actual: int = actor.heal(sh_raw)
		if sh_actual > 0:
			var sh_ev: BattleEvent = BattleEvent.new()
			sh_ev.type = BattleEvent.Type.HEAL
			sh_ev.round_num = round_idx
			sh_ev.actor_id = actor.unit_id
			sh_ev.target_id = actor.unit_id
			sh_ev.is_skill = true
			sh_ev.skill_name = skill.name
			sh_ev.amount = sh_actual
			sh_ev.target_hp = actor.hp
			sh_ev.target_max_hp = actor.max_hp
			sh_ev.target_shield = actor.shield
			sh_ev.target_rage = actor.rage
			sh_ev.target_status_tags = actor.get_status_tags()
			sh_ev.log_text = "%s tự hồi +%d HP" % [actor.name, sh_actual]
			events.append(sh_ev)

	# Hồi Nộ cho đồng minh
	if skill.ally_rage_gain > 0:
		for ally_r: BattleUnit in _get_alive_team(actor.team):
			if ally_r.unit_id == actor.unit_id:
				continue
			ally_r.add_rage(skill.ally_rage_gain)
			var r_ev: BattleEvent = BattleEvent.new()
			r_ev.type = BattleEvent.Type.STATUS_APPLY
			r_ev.round_num = round_idx
			r_ev.actor_id = actor.unit_id
			r_ev.target_id = ally_r.unit_id
			r_ev.status_type = GameEnums.StatusType.NONE
			r_ev.target_hp = ally_r.hp
			r_ev.target_max_hp = ally_r.max_hp
			r_ev.target_shield = ally_r.shield
			r_ev.target_rage = ally_r.rage
			r_ev.target_status_tags = ally_r.get_status_tags()
			r_ev.log_text = "%s tiếp +%d Nộ cho %s" % [actor.name, skill.ally_rage_gain, ally_r.name]
			events.append(r_ev)

	# Áp hiệu ứng phụ (Buff / Shield / Debuff / Stun / Burn / Poison)
	if skill.status_effect != GameEnums.StatusType.NONE and skill.status_duration > 0:
		var status_targets: Array[BattleUnit] = []
		if skill.status_target_self:
			if skill.status_effect == GameEnums.StatusType.SHIELD:
				if actor.is_alive():
					status_targets.append(actor)
			else:
				status_targets = _get_alive_team(actor.team)
		else:
			for t: BattleUnit in targets:
				if t.is_alive():
					status_targets.append(t)

		for st_target: BattleUnit in status_targets:
			var eff_chance: float = clampf(skill.status_chance + (status_bonus_chance if skill.status_chance < 1.0 else 0.0), 0.0, 1.0)
			if eff_chance < 1.0 and _rng.randf() > eff_chance:
				continue
			st_target.apply_status(skill.status_effect, skill.status_duration, skill.status_value, actor.get_effective_atk())
			var st_ev: BattleEvent = BattleEvent.new()
			st_ev.type = BattleEvent.Type.STATUS_APPLY
			st_ev.round_num = round_idx
			st_ev.actor_id = actor.unit_id
			st_ev.target_id = st_target.unit_id
			st_ev.status_type = skill.status_effect
			st_ev.target_hp = st_target.hp
			st_ev.target_max_hp = st_target.max_hp
			st_ev.target_shield = st_target.shield
			st_ev.target_rage = st_target.rage
			st_ev.target_status_tags = st_target.get_status_tags()
			st_ev.log_text = "%s nhận hiệu ứng [%s]" % [st_target.name, status_label(skill.status_effect)]
			events.append(st_ev)


func _apply_damage_hit(
	actor: BattleUnit,
	target: BattleUnit,
	skill_mult: float,
	bonus_crit: float,
	is_skill: bool,
	skill_name: String,
	round_idx: int
) -> void:
	var calc: Dictionary = StatCalculator.compute_damage(
		actor.get_effective_atk(),
		target.get_effective_def(),
		skill_mult,
		actor.element,
		target.element,
		actor.crit_rate,
		actor.crit_dmg,
		bonus_crit,
		_rng
	)
	var dmg_amount: int = int(calc["amount"])
	var is_crit: bool = bool(calc["is_crit"])
	var elem_adv: int = int(calc["elem_advantage"])

	var hit_res: Dictionary = target.take_damage(dmg_amount)
	if actor.team == 0 and target.team == 1:
		total_player_damage += dmg_amount
	if not bool(hit_res["killed"]):
		target.add_rage(CRIT_HIT_RAGE_GAIN if is_crit else HIT_RAGE_GAIN)

	var d_ev: BattleEvent = BattleEvent.new()
	d_ev.type = BattleEvent.Type.DAMAGE
	d_ev.round_num = round_idx
	d_ev.actor_id = actor.unit_id
	d_ev.target_id = target.unit_id
	d_ev.is_skill = is_skill
	d_ev.skill_name = skill_name
	d_ev.amount = dmg_amount
	d_ev.shield_absorbed = int(hit_res["shield_absorbed"])
	d_ev.is_crit = is_crit
	d_ev.elem_advantage = elem_adv
	d_ev.target_hp = target.hp
	d_ev.target_max_hp = target.max_hp
	d_ev.target_shield = target.shield
	d_ev.target_rage = target.rage
	d_ev.target_status_tags = target.get_status_tags()

	var crit_txt: String = " BẠO KÍCH!" if is_crit else ""
	var adv_txt: String = " (Khắc hệ)" if elem_adv > 0 else (" (Bị khắc)" if elem_adv < 0 else "")
	d_ev.log_text = "%s gây %d ST lên %s%s%s" % [actor.name, dmg_amount, target.name, crit_txt, adv_txt]
	events.append(d_ev)

	# Cổ Ngữ Huyết Hồn: Hút máu theo sát thương gây ra
	if actor.lifesteal_pct > 0.0 and actor.is_alive() and dmg_amount > 0:
		var ls_raw: int = maxi(1, int(round(float(dmg_amount) * actor.lifesteal_pct)))
		var ls_actual: int = actor.heal(ls_raw)
		if ls_actual > 0:
			var ls_ev: BattleEvent = BattleEvent.new()
			ls_ev.type = BattleEvent.Type.HEAL
			ls_ev.round_num = round_idx
			ls_ev.actor_id = actor.unit_id
			ls_ev.target_id = actor.unit_id
			ls_ev.is_skill = is_skill
			ls_ev.skill_name = "Huyết Hồn"
			ls_ev.amount = ls_actual
			ls_ev.target_hp = actor.hp
			ls_ev.target_max_hp = actor.max_hp
			ls_ev.target_shield = actor.shield
			ls_ev.target_rage = actor.rage
			ls_ev.target_status_tags = actor.get_status_tags()
			ls_ev.log_text = "%s hút +%d HP (Huyết Hồn)" % [actor.name, ls_actual]
			events.append(ls_ev)

	if bool(hit_res["killed"]):
		var die_ev: BattleEvent = BattleEvent.new()
		die_ev.type = BattleEvent.Type.UNIT_DIE
		die_ev.round_num = round_idx
		die_ev.actor_id = actor.unit_id
		die_ev.target_id = target.unit_id
		die_ev.log_text = "%s đã gục ngã!" % target.name
		events.append(die_ev)


func _process_turn_end(actor: BattleUnit, round_idx: int) -> void:
	var tick_res: Dictionary = actor.tick_turn_end_statuses()
	var burn_dmg: int = int(tick_res["burn_damage"])
	if burn_dmg > 0:
		if actor.team == 1:
			total_player_damage += burn_dmg
		var b_ev: BattleEvent = BattleEvent.new()
		b_ev.type = BattleEvent.Type.BURN_TICK
		b_ev.round_num = round_idx
		b_ev.target_id = actor.unit_id
		b_ev.amount = burn_dmg
		b_ev.target_hp = actor.hp
		b_ev.target_max_hp = actor.max_hp
		b_ev.target_shield = actor.shield
		b_ev.target_rage = actor.rage
		b_ev.target_status_tags = actor.get_status_tags()
		b_ev.log_text = "%s chịu %d ST Thiêu Đốt" % [actor.name, burn_dmg]
		events.append(b_ev)

		if bool(tick_res["burn_killed"]):
			var die_ev: BattleEvent = BattleEvent.new()
			die_ev.type = BattleEvent.Type.UNIT_DIE
			die_ev.round_num = round_idx
			die_ev.target_id = actor.unit_id
			die_ev.log_text = "%s đã gục ngã vì Thiêu Đốt!" % actor.name
			events.append(die_ev)

	var expired_list: Variant = tick_res.get("expired_types", [])
	if actor.is_alive() and expired_list is Array and not (expired_list as Array).is_empty():
		var exp_ev: BattleEvent = BattleEvent.new()
		exp_ev.type = BattleEvent.Type.STATUS_EXPIRE
		exp_ev.round_num = round_idx
		exp_ev.target_id = actor.unit_id
		exp_ev.status_type = int((expired_list as Array)[0]) as GameEnums.StatusType
		exp_ev.target_hp = actor.hp
		exp_ev.target_max_hp = actor.max_hp
		exp_ev.target_shield = actor.shield
		exp_ev.target_rage = actor.rage
		exp_ev.target_status_tags = actor.get_status_tags()
		exp_ev.log_text = "%s hết hiệu ứng [%s]" % [actor.name, status_label(exp_ev.status_type)]
		events.append(exp_ev)


func _pick_basic_target(actor: BattleUnit) -> BattleUnit:
	var enemy_team: int = 1 - actor.team
	var enemies: Array[BattleUnit] = _get_alive_team(enemy_team)
	if enemies.is_empty():
		return null

	if actor.hero_class == GameEnums.HeroClass.ASSASSIN:
		var back_enemies: Array[BattleUnit] = _filter_row(enemies, false)
		var pool: Array[BattleUnit] = back_enemies if not back_enemies.is_empty() else enemies
		return _pick_lowest_hp_ratio(pool)

	var front_enemies: Array[BattleUnit] = _filter_row(enemies, true)
	var default_pool: Array[BattleUnit] = front_enemies if not front_enemies.is_empty() else enemies
	default_pool.sort_custom(func(a: BattleUnit, b: BattleUnit) -> bool: return a.slot < b.slot)
	return default_pool[0]


func _pick_skill_targets(actor: BattleUnit, target_type: GameEnums.SkillTarget) -> Array[BattleUnit]:
	var enemy_team: int = 1 - actor.team
	var enemies: Array[BattleUnit] = _get_alive_team(enemy_team)
	var allies: Array[BattleUnit] = _get_alive_team(actor.team)
	var out: Array[BattleUnit] = []

	match target_type:
		GameEnums.SkillTarget.FRONT_SINGLE:
			var t: BattleUnit = _pick_basic_target(actor)
			if t != null:
				out.append(t)
			return out
		GameEnums.SkillTarget.BACK_LOWEST_HP:
			var back: Array[BattleUnit] = _filter_row(enemies, false)
			var pool: Array[BattleUnit] = back if not back.is_empty() else enemies
			var chosen: BattleUnit = _pick_lowest_hp_ratio(pool)
			if chosen != null:
				out.append(chosen)
			return out
		GameEnums.SkillTarget.LOWEST_HP_ENEMY:
			var chosen_e: BattleUnit = _pick_lowest_hp_ratio(enemies)
			if chosen_e != null:
				out.append(chosen_e)
			return out
		GameEnums.SkillTarget.HIGHEST_ATK_ENEMY:
			if not enemies.is_empty():
				var best_atk: BattleUnit = enemies[0]
				for e: BattleUnit in enemies:
					if e.get_effective_atk() > best_atk.get_effective_atk():
						best_atk = e
				out.append(best_atk)
			return out
		GameEnums.SkillTarget.FRONT_ROW:
			var front: Array[BattleUnit] = _filter_row(enemies, true)
			return front if not front.is_empty() else enemies
		GameEnums.SkillTarget.BACK_ROW:
			var back_all: Array[BattleUnit] = _filter_row(enemies, false)
			return back_all if not back_all.is_empty() else enemies
		GameEnums.SkillTarget.ALL_ENEMIES:
			return enemies
		GameEnums.SkillTarget.RANDOM_TWO_ENEMIES:
			return _pick_random_n(enemies, 2)
		GameEnums.SkillTarget.RANDOM_THREE_ENEMIES:
			return _pick_random_n(enemies, 3)
		GameEnums.SkillTarget.RANDOM_FOUR_ENEMIES:
			return _pick_random_n(enemies, 4)
		GameEnums.SkillTarget.LOWEST_HP_ALLIES:
			var sorted_allies: Array[BattleUnit] = allies.duplicate()
			sorted_allies.sort_custom(func(a: BattleUnit, b: BattleUnit) -> bool:
				return a.get_hp_ratio() < b.get_hp_ratio()
			)
			var pick_count: int = mini(2, sorted_allies.size())
			for i: int in range(pick_count):
				out.append(sorted_allies[i])
			return out
		GameEnums.SkillTarget.ALL_ALLIES:
			return allies
		_:
			return out


func _get_alive_team(team_id: int) -> Array[BattleUnit]:
	var result: Array[BattleUnit] = []
	for u: BattleUnit in units:
		if u.team == team_id and u.is_alive():
			result.append(u)
	return result


func _filter_row(pool: Array[BattleUnit], front: bool) -> Array[BattleUnit]:
	var result: Array[BattleUnit] = []
	for u: BattleUnit in pool:
		if u.is_front_row() == front:
			result.append(u)
	return result


func _pick_lowest_hp_ratio(pool: Array[BattleUnit]) -> BattleUnit:
	if pool.is_empty():
		return null
	var best: BattleUnit = pool[0]
	for u: BattleUnit in pool:
		if u.get_hp_ratio() < best.get_hp_ratio():
			best = u
	return best


func _pick_random_n(pool: Array[BattleUnit], max_n: int) -> Array[BattleUnit]:
	var shuffled: Array[BattleUnit] = pool.duplicate()
	_shuffle_units(shuffled)
	var out: Array[BattleUnit] = []
	var count: int = mini(max_n, shuffled.size())
	for i: int in range(count):
		out.append(shuffled[i])
	return out


func _shuffle_units(arr: Array[BattleUnit]) -> void:
	for i: int in range(arr.size() - 1, 0, -1):
		var j: int = _rng.randi_range(0, i)
		var tmp: BattleUnit = arr[i]
		arr[i] = arr[j]
		arr[j] = tmp


func _check_winner() -> int:
	var p_alive: bool = not _get_alive_team(0).is_empty()
	var e_alive: bool = not _get_alive_team(1).is_empty()
	if p_alive and not e_alive:
		winner_team = 0
		return 0
	if e_alive and not p_alive:
		winner_team = 1
		return 1
	if not p_alive and not e_alive:
		winner_team = 1
		return 1
	return -1


static func status_label(st: GameEnums.StatusType) -> String:
	match st:
		GameEnums.StatusType.SHIELD:
			return "Khiên"
		GameEnums.StatusType.ATK_UP:
			return "Tăng Công"
		GameEnums.StatusType.DEF_UP:
			return "Tăng Thủ"
		GameEnums.StatusType.ATK_DOWN:
			return "Giảm Công"
		GameEnums.StatusType.DEF_DOWN:
			return "Phá Giáp"
		GameEnums.StatusType.SPD_DOWN:
			return "Giảm Tốc"
		GameEnums.StatusType.BURN:
			return "Thiêu Đốt"
		GameEnums.StatusType.POISON:
			return "Trúng Độc"
		GameEnums.StatusType.STUN:
			return "Choáng"
		_:
			return "Nộ"


static func build_player_units_from_state() -> Array[BattleUnit]:
	var list: Array[BattleUnit] = []
	var aura: Dictionary = GameState.get_formation_aura()
	var aura_hp: float = float(aura.get("hp_pct", 0.0))
	var aura_atk: float = float(aura.get("atk_pct", 0.0))
	var aura_crit: float = float(aura.get("crit_bonus", 0.0))
	var preset: String = GameState.formation_preset

	for slot_idx: int in range(GameState.FORMATION_SIZE):
		var hid: String = GameState.formation[slot_idx]
		if hid.is_empty() or not GameState.has_hero(hid):
			continue
		var def: HeroDefinition = GameState.get_hero_definition(hid)
		var inst: HeroInstance = GameState.get_hero_instance(hid)
		if def == null or inst == null:
			continue
		var stats: StatCalculator.HeroStats = GameState.get_hero_stats(hid)
		var skill_def: SkillDefinition = GameState.get_skill_definition(def.skill_id)
		var is_front: bool = FormationSynergy.is_front_slot(slot_idx, preset)
		var row_hp: float = 0.15 if is_front else 0.0
		var row_atk: float = 0.0 if is_front else 0.10
		var unit: BattleUnit = BattleUnit.create_from_definition(
			"P%d" % slot_idx,
			0,
			slot_idx,
			def,
			stats,
			inst.level,
			inst.star,
			skill_def,
			false,
			1.0,
			is_front,
			aura_hp + row_hp,
			aura_atk + row_atk,
			aura_crit
		)
		unit.skill_level = inst.skill_level
		list.append(unit)
	return list


static func build_enemy_units_from_stage(stage_def: StageDefinition) -> Array[BattleUnit]:
	var list: Array[BattleUnit] = []
	for enemy_entry: Dictionary in stage_def.enemies:
		var slot_idx: int = int(enemy_entry.get("slot", 0))
		var hid: String = str(enemy_entry.get("hero_id", ""))
		var lv: int = maxi(1, int(enemy_entry.get("level", 1)))
		var st: int = clampi(int(enemy_entry.get("star", 1)), 1, HeroInstance.MAX_STAR)
		var scale: float = maxf(0.25, float(enemy_entry.get("scale", 1.0)))
		var boss_flag: bool = bool(enemy_entry.get("is_boss", false))

		var def: HeroDefinition = GameState.get_hero_definition(hid)
		if def == null:
			continue
		var stats: StatCalculator.HeroStats = StatCalculator.compute_preview_stats(def, lv, st)
		var skill_def: SkillDefinition = GameState.get_skill_definition(def.skill_id)
		var unit: BattleUnit = BattleUnit.create_from_definition(
			"E%d" % slot_idx,
			1,
			slot_idx,
			def,
			stats,
			lv,
			st,
			skill_def,
			boss_flag,
			scale,
			slot_idx < 2
		)
		list.append(unit)
	return list
