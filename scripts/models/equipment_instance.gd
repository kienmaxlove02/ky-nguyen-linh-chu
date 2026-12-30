class_name EquipmentInstance
extends RefCounted

var uid: String = ""
var template_id: String = ""
var name: String = ""
var slot: GameEnums.EquipSlot = GameEnums.EquipSlot.WEAPON
var rarity: GameEnums.Rarity = GameEnums.Rarity.R
var tier: int = 1

var bonus_hp: int = 0
var bonus_atk: int = 0
var bonus_def: int = 0
var bonus_spd: int = 0
var bonus_crit: float = 0.0
var bonus_crit_dmg: float = 0.0
var equipped_hero_id: String = ""
var locked: bool = false


func to_dict() -> Dictionary:
	return {
		"uid": uid,
		"template_id": template_id,
		"name": name,
		"slot": GameEnums.slot_to_string(slot),
		"rarity": GameEnums.rarity_to_string(rarity),
		"tier": tier,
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
	item.bonus_hp = int(data.get("bonus_hp", 0))
	item.bonus_atk = int(data.get("bonus_atk", 0))
	item.bonus_def = int(data.get("bonus_def", 0))
	item.bonus_spd = int(data.get("bonus_spd", 0))
	item.bonus_crit = float(data.get("bonus_crit", 0.0))
	item.bonus_crit_dmg = float(data.get("bonus_crit_dmg", 0.0))
	item.equipped_hero_id = str(data.get("equipped_hero_id", ""))
	item.locked = bool(data.get("locked", false))
	return item
