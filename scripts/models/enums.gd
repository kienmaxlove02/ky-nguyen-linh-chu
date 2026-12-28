class_name GameEnums
extends RefCounted

enum Element {
	FIRE,
	WIND,
	EARTH,
	WATER,
}

enum HeroClass {
	WARRIOR,
	ASSASSIN,
	ARCHER,
	MAGE,
	PRIEST,
}

enum Rarity {
	R,
	SR,
	SSR,
}

enum EquipSlot {
	WEAPON,
	ARMOR,
	HELM,
	BOOTS,
}

enum SkillTarget {
	FRONT_SINGLE,
	BACK_LOWEST_HP,
	LOWEST_HP_ENEMY,
	HIGHEST_ATK_ENEMY,
	FRONT_ROW,
	BACK_ROW,
	ALL_ENEMIES,
	RANDOM_TWO_ENEMIES,
	RANDOM_THREE_ENEMIES,
	RANDOM_FOUR_ENEMIES,
	LOWEST_HP_ALLIES,
	ALL_ALLIES,
}

enum SkillEffectType {
	DAMAGE,
	HEAL,
}

enum StatusType {
	NONE,
	SHIELD,
	ATK_UP,
	DEF_UP,
	ATK_DOWN,
	DEF_DOWN,
	SPD_DOWN,
	BURN,
	POISON,
	STUN,
}


static func element_from_string(value: String) -> Element:
	match value.to_upper():
		"FIRE":
			return Element.FIRE
		"WIND":
			return Element.WIND
		"EARTH":
			return Element.EARTH
		"WATER":
			return Element.WATER
		_:
			return Element.FIRE


static func element_to_string(el: Element) -> String:
	match el:
		Element.FIRE:
			return "FIRE"
		Element.WIND:
			return "WIND"
		Element.EARTH:
			return "EARTH"
		Element.WATER:
			return "WATER"
		_:
			return "FIRE"


static func element_to_vi(el: Element) -> String:
	match el:
		Element.FIRE:
			return "Hỏa"
		Element.WIND:
			return "Phong"
		Element.EARTH:
			return "Địa"
		Element.WATER:
			return "Thủy"
		_:
			return "Hỏa"


static func element_color(el: Element) -> Color:
	match el:
		Element.FIRE:
			return Color(0.88, 0.30, 0.24, 1.0)
		Element.WIND:
			return Color(0.24, 0.74, 0.48, 1.0)
		Element.EARTH:
			return Color(0.76, 0.56, 0.24, 1.0)
		Element.WATER:
			return Color(0.24, 0.56, 0.90, 1.0)
		_:
			return Color.WHITE


static func element_advantage(attacker: Element, defender: Element) -> int:
	# Hỏa > Phong > Địa > Thủy > Hỏa
	if (
		(attacker == Element.FIRE and defender == Element.WIND)
		or (attacker == Element.WIND and defender == Element.EARTH)
		or (attacker == Element.EARTH and defender == Element.WATER)
		or (attacker == Element.WATER and defender == Element.FIRE)
	):
		return 1
	if (
		(defender == Element.FIRE and attacker == Element.WIND)
		or (defender == Element.WIND and attacker == Element.EARTH)
		or (defender == Element.EARTH and attacker == Element.WATER)
		or (defender == Element.WATER and attacker == Element.FIRE)
	):
		return -1
	return 0


static func element_multiplier(attacker: Element, defender: Element) -> float:
	var adv: int = element_advantage(attacker, defender)
	if adv > 0:
		return 1.25
	if adv < 0:
		return 0.85
	return 1.0


static func element_crit_bonus(attacker: Element, defender: Element) -> float:
	if element_advantage(attacker, defender) > 0:
		return 0.10
	return 0.0


static func class_from_string(value: String) -> HeroClass:
	match value.to_upper():
		"WARRIOR":
			return HeroClass.WARRIOR
		"ASSASSIN":
			return HeroClass.ASSASSIN
		"ARCHER":
			return HeroClass.ARCHER
		"MAGE":
			return HeroClass.MAGE
		"PRIEST":
			return HeroClass.PRIEST
		_:
			return HeroClass.WARRIOR


static func class_to_vi(hc: HeroClass) -> String:
	match hc:
		HeroClass.WARRIOR:
			return "Chiến Binh"
		HeroClass.ASSASSIN:
			return "Sát Thủ"
		HeroClass.ARCHER:
			return "Cung Thủ"
		HeroClass.MAGE:
			return "Pháp Sư"
		HeroClass.PRIEST:
			return "Mục Sư"
		_:
			return "Chiến Binh"


static func class_badge(hc: HeroClass) -> String:
	match hc:
		HeroClass.WARRIOR:
			return "[CB]"
		HeroClass.ASSASSIN:
			return "[ST]"
		HeroClass.ARCHER:
			return "[CT]"
		HeroClass.MAGE:
			return "[PS]"
		HeroClass.PRIEST:
			return "[MS]"
		_:
			return "[CB]"


static func rarity_from_string(value: String) -> Rarity:
	match value.to_upper():
		"R":
			return Rarity.R
		"SR":
			return Rarity.SR
		"SSR":
			return Rarity.SSR
		_:
			return Rarity.R


static func rarity_to_string(r: Rarity) -> String:
	match r:
		Rarity.R:
			return "R"
		Rarity.SR:
			return "SR"
		Rarity.SSR:
			return "SSR"
		_:
			return "R"


static func rarity_color(r: Rarity) -> Color:
	match r:
		Rarity.R:
			return Color(0.55, 0.72, 0.92, 1.0)
		Rarity.SR:
			return Color(0.76, 0.44, 0.96, 1.0)
		Rarity.SSR:
			return Color(0.98, 0.78, 0.24, 1.0)
		_:
			return Color.WHITE


static func rarity_base_star(r: Rarity) -> int:
	match r:
		Rarity.R:
			return 1
		Rarity.SR:
			return 2
		Rarity.SSR:
			return 3
		_:
			return 1


static func slot_from_string(value: String) -> EquipSlot:
	match value.to_upper():
		"WEAPON":
			return EquipSlot.WEAPON
		"ARMOR":
			return EquipSlot.ARMOR
		"HELM":
			return EquipSlot.HELM
		"BOOTS":
			return EquipSlot.BOOTS
		_:
			return EquipSlot.WEAPON


static func slot_to_string(s: EquipSlot) -> String:
	match s:
		EquipSlot.WEAPON:
			return "WEAPON"
		EquipSlot.ARMOR:
			return "ARMOR"
		EquipSlot.HELM:
			return "HELM"
		EquipSlot.BOOTS:
			return "BOOTS"
		_:
			return "WEAPON"


static func slot_to_vi(s: EquipSlot) -> String:
	match s:
		EquipSlot.WEAPON:
			return "Vũ Khí"
		EquipSlot.ARMOR:
			return "Giáp"
		EquipSlot.HELM:
			return "Mão Linh"
		EquipSlot.BOOTS:
			return "Giày"
		_:
			return "Vũ Khí"


static func skill_target_from_string(value: String) -> SkillTarget:
	match value.to_upper():
		"FRONT_SINGLE":
			return SkillTarget.FRONT_SINGLE
		"BACK_LOWEST_HP":
			return SkillTarget.BACK_LOWEST_HP
		"LOWEST_HP_ENEMY":
			return SkillTarget.LOWEST_HP_ENEMY
		"HIGHEST_ATK_ENEMY":
			return SkillTarget.HIGHEST_ATK_ENEMY
		"FRONT_ROW":
			return SkillTarget.FRONT_ROW
		"BACK_ROW":
			return SkillTarget.BACK_ROW
		"ALL_ENEMIES":
			return SkillTarget.ALL_ENEMIES
		"RANDOM_TWO_ENEMIES":
			return SkillTarget.RANDOM_TWO_ENEMIES
		"RANDOM_THREE_ENEMIES":
			return SkillTarget.RANDOM_THREE_ENEMIES
		"RANDOM_FOUR_ENEMIES":
			return SkillTarget.RANDOM_FOUR_ENEMIES
		"LOWEST_HP_ALLIES":
			return SkillTarget.LOWEST_HP_ALLIES
		"ALL_ALLIES":
			return SkillTarget.ALL_ALLIES
		_:
			return SkillTarget.FRONT_SINGLE


static func skill_effect_from_string(value: String) -> SkillEffectType:
	match value.to_upper():
		"HEAL":
			return SkillEffectType.HEAL
		_:
			return SkillEffectType.DAMAGE


static func status_from_string(value: String) -> StatusType:
	match value.to_upper():
		"SHIELD":
			return StatusType.SHIELD
		"ATK_UP":
			return StatusType.ATK_UP
		"DEF_UP":
			return StatusType.DEF_UP
		"ATK_DOWN":
			return StatusType.ATK_DOWN
		"DEF_DOWN":
			return StatusType.DEF_DOWN
		"SPD_DOWN":
			return StatusType.SPD_DOWN
		"BURN":
			return StatusType.BURN
		"POISON":
			return StatusType.POISON
		"STUN":
			return StatusType.STUN
		_:
			return StatusType.NONE
