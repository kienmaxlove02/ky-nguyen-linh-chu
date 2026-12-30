class_name EquipmentInstance
extends RefCounted

const MAX_ENHANCE_LEVEL: int = 15

var uid: String = ""
var template_id: String = ""
var name: String = ""
var slot: GameEnums.EquipSlot = GameEnums.EquipSlot.WEAPON
var rarity: GameEnums.Rarity = GameEnums.Rarity.R
var tier: int = 1
var enhance_level: int = 0

var bonus_hp: int = 0
var bonus_atk: int = 0
var bonus_def: int = 0
var bonus_spd: int = 0
var bonus_crit: float = 0.0
var bonus_crit_dmg: float = 0.0
var equipped_hero_id: String = ""
var locked: bool = false


func get_enhance_multiplier() -> float:
	return 1.0 + 0.08 * float(clampi(enhance_level, 0, MAX_ENHANCE_LEVEL))


func get_display_name() -> String:
	return "%s +%d" % [name, enhance_level] if enhance_level > 0 else name


func get_stat_summary() -> String:
	return EquipmentDefinition.format_item_stats(self)


func get_effective_hp() -> int:
	return int(round(float(bonus_hp) * get_enhance_multiplier()))


func get_effective_atk() -> int:
	return int(round(float(bonus_atk) * get_enhance_multiplier()))


func get_effective_def() -> int:
	return int(round(float(bonus_def) * get_enhance_multiplier()))


func get_effective_spd() -> int:
	return bonus_spd + int(floor(float(enhance_level) / 3.0)) if bonus_spd > 0 else 0


func get_effective_crit() -> float:
	if bonus_crit <= 0.0:
		return 0.0
	return bonus_crit * (1.0 + 0.04 * float(clampi(enhance_level, 0, MAX_ENHANCE_LEVEL)))


func get_effective_crit_dmg() -> float:
	if bonus_crit_dmg <= 0.0:
		return 0.0
	return bonus_crit_dmg * (1.0 + 0.05 * float(clampi(enhance_level, 0, MAX_ENHANCE_LEVEL)))


func to_dict() -> Dictionary:
	return {
		"uid": uid,
		"template_id": template_id,
		"name": name,
		"slot": GameEnums.slot_to_string(slot),
		"rarity": GameEnums.rarity_to_string(rarity),
		"tier": tier,
		"enhance_level": enhance_level,
		"bonus_hp": bonus_hp,
		"bonus_atk": bonus_atk,
		"bonus_def": bonus_def,
		"bonus_spd": bonus_spd,
		"bonus_crit": bonus_crit,
		"bonus_crit_dmg": bonus_crit_dmg,
		"equipped_hero_id": equipped_hero_id,
		"locked": locked,
	}


static func from_dict(data: Dictionary) -> EquipmentInstance:
	var item: EquipmentInstance = EquipmentInstance.new()
	item.uid = str(data.get("uid", ""))
	item.template_id = str(data.get("template_id", ""))
	item.name = str(data.get("name", ""))
	item.slot = GameEnums.slot_from_string(str(data.get("slot", "WEAPON")))
	item.rarity = GameEnums.rarity_from_string(str(data.get("rarity", "R")))
	item.tier = int(data.get("tier", 1))
	item.enhance_level = clampi(int(data.get("enhance_level", 0)), 0, MAX_ENHANCE_LEVEL)
	item.bonus_hp = int(data.get("bonus_hp", 0))
	item.bonus_atk = int(data.get("bonus_atk", 0))
	item.bonus_def = int(data.get("bonus_def", 0))
	item.bonus_spd = int(data.get("bonus_spd", 0))
	item.bonus_crit = float(data.get("bonus_crit", 0.0))
	item.bonus_crit_dmg = float(data.get("bonus_crit_dmg", 0.0))
	item.equipped_hero_id = str(data.get("equipped_hero_id", ""))
	item.locked = bool(data.get("locked", false))
	return item
