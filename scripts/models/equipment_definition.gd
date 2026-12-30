class_name EquipmentDefinition
extends Resource

@export var id: String = ""
@export var name: String = ""
@export var slot: GameEnums.EquipSlot = GameEnums.EquipSlot.WEAPON
@export var rarity: GameEnums.Rarity = GameEnums.Rarity.R
@export var tier: int = 1
@export var min_stage: int = 1
@export var set_id: String = ""
@export var set_name: String = ""
@export var set_2_crit: float = 0.0
@export var set_3_hp_pct: float = 0.0
@export var set_4_atk_pct: float = 0.0

@export var bonus_hp: int = 0
@export var bonus_atk: int = 0
@export var bonus_def: int = 0
@export var bonus_spd: int = 0
@export var bonus_crit: float = 0.0
@export var bonus_crit_dmg: float = 0.0
@export var sell_gold: int = 100


static func from_dict(data: Dictionary) -> EquipmentDefinition:
	var def: EquipmentDefinition = EquipmentDefinition.new()
	def.id = str(data.get("id", ""))
	def.name = str(data.get("name", ""))
	def.slot = GameEnums.slot_from_string(str(data.get("slot", "WEAPON")))
	def.rarity = GameEnums.rarity_from_string(str(data.get("rarity", "R")))
	def.tier = maxi(1, int(data.get("tier", 1)))
	def.min_stage = maxi(1, int(data.get("min_stage", 1)))
	def.set_id = str(data.get("set_id", ""))
	def.set_name = str(data.get("set_name", ""))
	def.set_2_crit = float(data.get("set_2_crit", 0.0))
	def.set_3_hp_pct = float(data.get("set_3_hp_pct", 0.0))
	def.set_4_atk_pct = float(data.get("set_4_atk_pct", 0.0))
	def.bonus_hp = int(data.get("bonus_hp", 0))
	def.bonus_atk = int(data.get("bonus_atk", 0))
	def.bonus_def = int(data.get("bonus_def", 0))
	def.bonus_spd = int(data.get("bonus_spd", 0))
	def.bonus_crit = float(data.get("bonus_crit", 0.0))
	def.bonus_crit_dmg = float(data.get("bonus_crit_dmg", 0.0))
	def.sell_gold = maxi(10, int(data.get("sell_gold", 100)))
	return def


func create_instance(uid: String) -> EquipmentInstance:
	var item: EquipmentInstance = EquipmentInstance.new()
	item.uid = uid
	item.template_id = id
	item.name = name
	item.slot = slot
	item.rarity = rarity
	item.tier = tier
	item.bonus_hp = bonus_hp
	item.bonus_atk = bonus_atk
	item.bonus_def = bonus_def
	item.bonus_spd = bonus_spd
	item.bonus_crit = bonus_crit
	item.bonus_crit_dmg = bonus_crit_dmg
	item.equipped_hero_id = ""
	return item


static func format_item_stats(item: EquipmentInstance) -> String:
	var parts: Array[String] = []
	var hp_v: int = item.get_effective_hp()
	var atk_v: int = item.get_effective_atk()
	var def_v: int = item.get_effective_def()
	var spd_v: int = item.get_effective_spd()
	var crit_v: float = item.get_effective_crit()
	var cdmg_v: float = item.get_effective_crit_dmg()
	if hp_v > 0:
		parts.append("HP +%d" % hp_v)
	if atk_v > 0:
		parts.append("ATK +%d" % atk_v)
	if def_v > 0:
		parts.append("DEF +%d" % def_v)
	if spd_v > 0:
		parts.append("SPD +%d" % spd_v)
	if crit_v > 0.001:
		parts.append("CRIT +%d%%" % int(round(crit_v * 100.0)))
	if cdmg_v > 0.001:
		parts.append("STCM +%d%%" % int(round(cdmg_v * 100.0)))
	return " | ".join(parts)


static func compute_item_score(item: EquipmentInstance) -> int:
	return int(floor(
		float(item.get_effective_hp()) * 0.15
		+ float(item.get_effective_atk()) * 2.2
		+ float(item.get_effective_def()) * 1.8
		+ float(item.get_effective_spd()) * 4.0
		+ (item.get_effective_crit() * 100.0) * 12.0
		+ (item.get_effective_crit_dmg() * 100.0) * 4.0
	))
