class_name StatCalculator
extends RefCounted


class HeroStats:
	extends RefCounted
	var max_hp: int = 1
	var atk: int = 1
	var def: int = 0
	var spd: int = 1
	var crit_rate: float = 0.05
	var crit_dmg: float = 1.50
	var lifesteal_pct: float = 0.0
	var start_shield_pct: float = 0.0
	var power: int = 1
	var active_set_summary: String = ""


static func star_multiplier(star: int) -> float:
	return 1.0 + 0.18 * float(maxi(0, star - 1))


static func compute_stats(
	hero_def: HeroDefinition,
	hero_inst: HeroInstance,
	equipped_items: Array[EquipmentInstance] = [],
	equip_defs_map: Dictionary = {},
	rune_def: Dictionary = {},
	bond_bonuses: Dictionary = {}
) -> HeroStats:
	var stats: HeroStats = HeroStats.new()
	var lv_offset: int = maxi(0, hero_inst.level - 1)
	var s_mult: float = star_multiplier(hero_inst.star)

	var eq_hp: int = 0
	var eq_atk: int = 0
	var eq_def: int = 0
	var eq_spd: int = 0
	var eq_crit: float = 0.0
	var eq_crit_dmg: float = 0.0

	var set_counts: Dictionary = {}
	var set_defs: Dictionary = {}

	for item: EquipmentInstance in equipped_items:
		if item == null:
			continue
		eq_hp += item.get_effective_hp()
		eq_atk += item.get_effective_atk()
		eq_def += item.get_effective_def()
		eq_spd += item.get_effective_spd()
		eq_crit += item.get_effective_crit()
		eq_crit_dmg += item.get_effective_crit_dmg()
		var item_def: EquipmentDefinition = equip_defs_map.get(item.template_id, null) as EquipmentDefinition
		if item_def != null and not item_def.set_id.is_empty():
			set_counts[item_def.set_id] = int(set_counts.get(item_def.set_id, 0)) + 1
			set_defs[item_def.set_id] = item_def

	var set_hp_pct: float = 0.0
	var set_atk_pct: float = 0.0
	var set_crit_bonus: float = 0.0
	var set_notes: Array[String] = []
	for sid: Variant in set_counts.keys():
		var cnt: int = int(set_counts[sid])
		var sdef: EquipmentDefinition = set_defs[sid] as EquipmentDefinition
		if sdef == null or cnt < 2:
			continue
		var bonus_parts: Array[String] = []
		if cnt >= 2 and sdef.set_2_crit > 0.0:
			set_crit_bonus += sdef.set_2_crit
			bonus_parts.append("+%d%% CRIT" % int(round(sdef.set_2_crit * 100.0)))
		if cnt >= 3 and sdef.set_3_hp_pct > 0.0:
			set_hp_pct += sdef.set_3_hp_pct
			bonus_parts.append("+%d%% HP" % int(round(sdef.set_3_hp_pct * 100.0)))
		if cnt >= 4 and sdef.set_4_atk_pct > 0.0:
			set_atk_pct += sdef.set_4_atk_pct
			bonus_parts.append("+%d%% ATK" % int(round(sdef.set_4_atk_pct * 100.0)))
		if not bonus_parts.is_empty():
			set_notes.append("%s (%d/4): %s" % [sdef.set_name, cnt, ", ".join(bonus_parts)])

	var rune_hp_pct: float = float(rune_def.get("hp_pct", 0.0))
	var rune_atk_pct: float = float(rune_def.get("atk_pct", 0.0))
	var rune_def_pct: float = float(rune_def.get("def_pct", 0.0))
	var rune_spd_flat: int = int(rune_def.get("spd_flat", 0))
	var rune_crit: float = float(rune_def.get("crit_bonus", 0.0))
	var rune_crit_dmg: float = float(rune_def.get("crit_dmg_bonus", 0.0))
	var rune_lifesteal: float = float(rune_def.get("lifesteal_pct", 0.0))
	var rune_start_shield: float = float(rune_def.get("start_shield_pct", 0.0))

	var bond_hp_pct: float = float(bond_bonuses.get("hp_pct", 0.0))
	var bond_atk_pct: float = float(bond_bonuses.get("atk_pct", 0.0))
	var bond_def_pct: float = float(bond_bonuses.get("def_pct", 0.0))
	var bond_crit: float = float(bond_bonuses.get("crit_bonus", 0.0))

	var raw_hp: float = float(hero_def.base_hp + hero_def.hp_growth * lv_offset) * s_mult
	var raw_atk: float = float(hero_def.base_atk + hero_def.atk_growth * lv_offset) * s_mult
	var raw_def: float = float(hero_def.base_def + hero_def.def_growth * lv_offset) * s_mult

	stats.max_hp = int(floor((raw_hp + float(eq_hp)) * (1.0 + hero_def.passive_hp_pct + set_hp_pct + rune_hp_pct + bond_hp_pct)))
	stats.atk = int(floor((raw_atk + float(eq_atk)) * (1.0 + hero_def.passive_atk_pct + set_atk_pct + rune_atk_pct + bond_atk_pct)))
	stats.def = int(floor((raw_def + float(eq_def)) * (1.0 + hero_def.passive_def_pct + rune_def_pct + bond_def_pct)))
	stats.spd = hero_def.base_spd + hero_def.passive_spd_flat + rune_spd_flat + int(floor(0.5 * float(lv_offset))) + 3 * maxi(0, hero_inst.star - 1) + eq_spd
	stats.crit_rate = clampf(hero_def.base_crit + hero_def.passive_crit_bonus + eq_crit + set_crit_bonus + rune_crit + bond_crit, 0.05, 0.85)
	stats.crit_dmg = 1.50 + hero_def.passive_crit_dmg_bonus + eq_crit_dmg + rune_crit_dmg
	stats.lifesteal_pct = maxf(0.0, rune_lifesteal)
	stats.start_shield_pct = maxf(0.0, rune_start_shield)
	stats.active_set_summary = " | ".join(set_notes)
	stats.power = compute_power(stats)
	return stats


static func compute_preview_stats(hero_def: HeroDefinition, level: int = 1, star: int = -1) -> HeroStats:
	var temp_inst: HeroInstance = HeroInstance.new()
	temp_inst.hero_id = hero_def.id
	temp_inst.level = maxi(1, level)
	temp_inst.star = star if star > 0 else GameEnums.rarity_base_star(hero_def.rarity)
	return compute_stats(hero_def, temp_inst)


static func compute_power(stats: HeroStats) -> int:
	var raw: float = (
		float(stats.max_hp) * 0.15
		+ float(stats.atk) * 2.2
		+ float(stats.def) * 1.8
		+ float(stats.spd) * 4.0
		+ (stats.crit_rate * 100.0) * 12.0
	)
	return maxi(1, int(floor(raw)))


static func level_up_gold_cost(current_level: int) -> int:
	return int(floor(100.0 * pow(float(maxi(1, current_level)), 1.35)))


static func level_up_exp_cost(current_level: int) -> int:
	return int(floor(50.0 * pow(float(maxi(1, current_level)), 1.28)))


static func star_up_dupe_cost(current_star: int) -> int:
	match current_star:
		1:
			return 1
		2:
			return 1
		3:
			return 2
		4:
			return 2
		5:
			return 3
		_:
			return -1


static func compute_damage(
	atk_eff: float,
	def_eff: float,
	skill_mult: float,
	attacker_element: GameEnums.Element,
	defender_element: GameEnums.Element,
	crit_rate: float,
	crit_dmg: float,
	bonus_crit: float,
	rng: RandomNumberGenerator
) -> Dictionary:
	var mitigation: float = 300.0 / (300.0 + maxf(0.0, def_eff))
	var elem_mult: float = GameEnums.element_multiplier(attacker_element, defender_element)
	var elem_crit: float = GameEnums.element_crit_bonus(attacker_element, defender_element)
	var final_crit_rate: float = clampf(crit_rate + bonus_crit + elem_crit, 0.05, 0.95)
	var is_crit: bool = rng.randf() < final_crit_rate
	var crit_mult: float = crit_dmg if is_crit else 1.0
	var variance: float = rng.randf_range(0.95, 1.05)

	var raw_dmg: float = atk_eff * skill_mult * mitigation * elem_mult * crit_mult * variance
	var amount: int = maxi(1, int(floor(raw_dmg)))
	return {
		"amount": amount,
		"is_crit": is_crit,
		"elem_advantage": GameEnums.element_advantage(attacker_element, defender_element),
	}


static func compute_heal(
	atk_eff: float,
	heal_mult: float,
	rng: RandomNumberGenerator
) -> int:
	var variance: float = rng.randf_range(0.95, 1.05)
	return maxi(1, int(floor(atk_eff * heal_mult * variance)))
