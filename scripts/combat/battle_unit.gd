class_name BattleUnit
extends RefCounted

const MAX_RAGE: int = 100

var unit_id: String = ""
var team: int = 0 # 0 = Player, 1 = Enemy
var slot: int = 0 # 0..4
var front_row: bool = true

var hero_id: String = ""
var name: String = ""
var element: GameEnums.Element = GameEnums.Element.FIRE
var hero_class: GameEnums.HeroClass = GameEnums.HeroClass.WARRIOR
var rarity: GameEnums.Rarity = GameEnums.Rarity.R
var level: int = 1
var star: int = 1
var skill_level: int = 1
var is_boss: bool = false
var immortal: bool = false

var max_hp: int = 1
var hp: int = 1
var shield: int = 0

var base_atk: int = 1
var base_def: int = 0
var base_spd: int = 1
var crit_rate: float = 0.10
var crit_dmg: float = 1.50
var lifesteal_pct: float = 0.0
var start_shield_pct: float = 0.0
var rage: int = 50

var skill: SkillDefinition = null
# Each entry: { "type": GameEnums.StatusType, "duration": int, "value": float, "source_atk": float }
var statuses: Array[Dictionary] = []


static func create_from_definition(
	p_unit_id: String,
	p_team: int,
	p_slot: int,
	hero_def: HeroDefinition,
	stats: StatCalculator.HeroStats,
	p_level: int,
	p_star: int,
	p_skill: SkillDefinition,
	p_is_boss: bool = false,
	stat_scale: float = 1.0,
	p_front_row: bool = true,
	hp_bonus_pct: float = 0.0,
	atk_bonus_pct: float = 0.0,
	crit_bonus_add: float = 0.0
) -> BattleUnit:
	var u: BattleUnit = BattleUnit.new()
	u.unit_id = p_unit_id
	u.team = p_team
	u.slot = p_slot
	u.front_row = p_front_row
	u.hero_id = hero_def.id
	u.name = hero_def.name
	u.element = hero_def.element
	u.hero_class = hero_def.hero_class
	u.rarity = hero_def.rarity
	u.level = p_level
	u.star = p_star
	u.is_boss = p_is_boss
	u.skill = p_skill

	u.max_hp = maxi(1, int(round(float(stats.max_hp) * stat_scale * (1.0 + hp_bonus_pct))))
	u.hp = u.max_hp
	u.shield = 0
	u.base_atk = maxi(1, int(round(float(stats.atk) * stat_scale * (1.0 + atk_bonus_pct))))
	u.base_def = maxi(0, int(round(float(stats.def) * stat_scale)))
	u.base_spd = maxi(1, stats.spd)
	u.crit_rate = clampf(stats.crit_rate + crit_bonus_add, 0.05, 0.90)
	u.crit_dmg = stats.crit_dmg
	u.lifesteal_pct = maxf(0.0, stats.lifesteal_pct)
	u.start_shield_pct = maxf(0.0, stats.start_shield_pct)
	u.rage = 50
	if u.start_shield_pct > 0.0:
		u.apply_status(GameEnums.StatusType.SHIELD, 2, u.start_shield_pct)
	return u


func is_alive() -> bool:
	return hp > 0


func is_front_row() -> bool:
	return front_row


func get_hp_ratio() -> float:
	if max_hp <= 0:
		return 0.0
	return float(hp) / float(max_hp)


func get_effective_atk() -> float:
	var mod: float = 0.0
	for st: Dictionary in statuses:
		if int(st["type"]) == GameEnums.StatusType.ATK_UP:
			mod += float(st["value"])
		elif int(st["type"]) == GameEnums.StatusType.ATK_DOWN:
			mod -= float(st["value"])
	return maxf(1.0, float(base_atk) * maxf(0.35, 1.0 + mod))


func get_effective_def() -> float:
	var mod: float = 0.0
	for st: Dictionary in statuses:
		if int(st["type"]) == GameEnums.StatusType.DEF_UP:
			mod += float(st["value"])
		elif int(st["type"]) == GameEnums.StatusType.DEF_DOWN:
			mod -= float(st["value"])
	return maxf(0.0, float(base_def) * maxf(0.25, 1.0 + mod))


func get_effective_spd() -> int:
	var penalty: float = 0.0
	for st: Dictionary in statuses:
		if int(st["type"]) == GameEnums.StatusType.SPD_DOWN:
			penalty += float(st["value"])
	return maxi(1, int(round(float(base_spd) * maxf(0.35, 1.0 - penalty))))


func has_status(st_type: GameEnums.StatusType) -> bool:
	for st: Dictionary in statuses:
		if int(st["type"]) == st_type and int(st["duration"]) > 0:
			return true
	return false


func add_rage(amount: int) -> void:
	if not is_alive():
		return
	rage = clampi(rage + amount, 0, MAX_RAGE)


func apply_status(st_type: GameEnums.StatusType, duration: int, value: float, source_atk: float = 0.0) -> void:
	if not is_alive() or st_type == GameEnums.StatusType.NONE or duration <= 0:
		return

	if st_type == GameEnums.StatusType.SHIELD:
		var shield_amount: int = maxi(1, int(round(float(max_hp) * value)))
		shield = maxi(shield, shield_amount)

	# Refresh existing same status type
	for i: int in range(statuses.size()):
		if int(statuses[i]["type"]) == st_type:
			statuses[i]["duration"] = maxi(int(statuses[i]["duration"]), duration)
			statuses[i]["value"] = maxf(float(statuses[i]["value"]), value)
			if source_atk > 0.0:
				statuses[i]["source_atk"] = maxf(float(statuses[i]["source_atk"]), source_atk)
			return

	statuses.append({
		"type": st_type,
		"duration": duration,
		"value": value,
		"source_atk": source_atk,
	})


func take_damage(amount: int) -> Dictionary:
	var dmg: int = maxi(1, amount)
	var absorbed: int = 0
	if shield > 0:
		absorbed = mini(shield, dmg)
		shield -= absorbed
		dmg -= absorbed
		if shield <= 0:
			_remove_status(GameEnums.StatusType.SHIELD)

	var hp_lost: int = mini(hp, dmg)
	if immortal:
		hp_lost = dmg
		hp = maxi(1, max_hp - (dmg % maxi(1, max_hp / 5)))
		return {
			"shield_absorbed": absorbed,
			"hp_lost": hp_lost,
			"killed": false,
		}
	hp -= hp_lost
	var killed: bool = hp <= 0
	if killed:
		hp = 0
		shield = 0
		rage = 0
		statuses.clear()

	return {
		"shield_absorbed": absorbed,
		"hp_lost": hp_lost,
		"killed": killed,
	}


func heal(amount: int) -> int:
	if not is_alive():
		return 0
	var before: int = hp
	hp = mini(max_hp, hp + maxi(1, amount))
	return hp - before


func tick_turn_end_statuses() -> Dictionary:
	var burn_damage: int = 0
	var burn_killed: bool = false

	if is_alive():
		for st: Dictionary in statuses:
			var st_t: int = int(st["type"])
			if st_t == GameEnums.StatusType.BURN or st_t == GameEnums.StatusType.POISON:
				var dot: int = maxi(1, int(round(float(st["source_atk"]) * float(st["value"]))))
				var res: Dictionary = take_damage(dot)
				burn_damage += int(res["hp_lost"]) + int(res["shield_absorbed"])
				if bool(res["killed"]):
					burn_killed = true
					break

	var expired_types: Array[GameEnums.StatusType] = []
	if is_alive():
		var remaining: Array[Dictionary] = []
		var had_shield_status: bool = false
		for st: Dictionary in statuses:
			var next_dur: int = int(st["duration"]) - 1
			if next_dur > 0:
				st["duration"] = next_dur
				remaining.append(st)
				if int(st["type"]) == GameEnums.StatusType.SHIELD:
					had_shield_status = true
			else:
				expired_types.append(int(st["type"]) as GameEnums.StatusType)
		statuses = remaining
		if not had_shield_status and shield > 0:
			shield = 0
			if not expired_types.has(GameEnums.StatusType.SHIELD):
				expired_types.append(GameEnums.StatusType.SHIELD)

	return {
		"burn_damage": burn_damage,
		"burn_killed": burn_killed,
		"expired_types": expired_types,
	}


func _remove_status(st_type: GameEnums.StatusType) -> void:
	var remaining: Array[Dictionary] = []
	for st: Dictionary in statuses:
		if int(st["type"]) != st_type:
			remaining.append(st)
	statuses = remaining


func get_status_tags() -> Array[String]:
	var tags: Array[String] = []
	if shield > 0:
		tags.append("Khiên")
	for st: Dictionary in statuses:
		match int(st["type"]):
			GameEnums.StatusType.ATK_UP:
				tags.append("ATK+")
			GameEnums.StatusType.DEF_UP:
				tags.append("DEF+")
			GameEnums.StatusType.ATK_DOWN:
				tags.append("ATK-")
			GameEnums.StatusType.DEF_DOWN:
				tags.append("DEF-")
			GameEnums.StatusType.SPD_DOWN:
				tags.append("Chậm")
			GameEnums.StatusType.BURN:
				tags.append("Đốt")
			GameEnums.StatusType.POISON:
				tags.append("Độc")
			GameEnums.StatusType.STUN:
				tags.append("Choáng")
	return tags


func to_snapshot() -> Dictionary:
	return {
		"unit_id": unit_id,
		"team": team,
		"slot": slot,
		"front_row": front_row,
		"hero_id": hero_id,
		"name": name,
		"element": element,
		"hero_class": hero_class,
		"rarity": rarity,
		"level": level,
		"star": star,
		"is_boss": is_boss,
		"max_hp": max_hp,
		"hp": hp,
		"shield": shield,
		"rage": rage,
		"spd": get_effective_spd(),
		"status_tags": get_status_tags(),
	}
