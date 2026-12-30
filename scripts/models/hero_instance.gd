class_name HeroInstance
extends RefCounted

const MAX_STAR: int = 6
const MAX_SKILL_LEVEL: int = 5

var hero_id: String = ""
var level: int = 1
var star: int = 1
var dupes: int = 0
var skill_level: int = 1
var rune_id: String = ""
# Key: slot string ("WEAPON", "ARMOR", "HELM", "BOOTS"), Value: equipment uid string
var equipment_uids: Dictionary = {
	"WEAPON": "",
	"ARMOR": "",
	"HELM": "",
	"BOOTS": "",
}


func get_max_level() -> int:
	return 20 + 20 * star


func get_equipped_uid(slot: GameEnums.EquipSlot) -> String:
	var key: String = GameEnums.slot_to_string(slot)
	return str(equipment_uids.get(key, ""))


func set_equipped_uid(slot: GameEnums.EquipSlot, uid: String) -> void:
	var key: String = GameEnums.slot_to_string(slot)
	equipment_uids[key] = uid


func to_dict() -> Dictionary:
	return {
		"hero_id": hero_id,
		"level": level,
		"star": star,
		"dupes": dupes,
		"skill_level": skill_level,
		"rune_id": rune_id,
		"equipment_uids": equipment_uids.duplicate(true),
	}


static func from_dict(data: Dictionary) -> HeroInstance:
	var inst: HeroInstance = HeroInstance.new()
	inst.hero_id = str(data.get("hero_id", ""))
	inst.level = maxi(1, int(data.get("level", 1)))
	inst.star = clampi(int(data.get("star", 1)), 1, MAX_STAR)
	inst.dupes = maxi(0, int(data.get("dupes", 0)))
	inst.skill_level = clampi(int(data.get("skill_level", 1)), 1, MAX_SKILL_LEVEL)
	inst.rune_id = str(data.get("rune_id", ""))
	var saved_eq: Variant = data.get("equipment_uids", {})
	if saved_eq is Dictionary:
		var eq_dict: Dictionary = saved_eq
		for slot_key: String in ["WEAPON", "ARMOR", "HELM", "BOOTS"]:
			inst.equipment_uids[slot_key] = str(eq_dict.get(slot_key, ""))
	return inst
