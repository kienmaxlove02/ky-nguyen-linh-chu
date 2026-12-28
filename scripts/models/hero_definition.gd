class_name HeroDefinition
extends Resource

@export var id: String = ""
@export var name: String = ""
@export var title: String = ""
@export var lore: String = ""
@export var element: GameEnums.Element = GameEnums.Element.FIRE
@export var hero_class: GameEnums.HeroClass = GameEnums.HeroClass.WARRIOR
@export var rarity: GameEnums.Rarity = GameEnums.Rarity.R

@export var base_hp: int = 1000
@export var hp_growth: int = 80
@export var base_atk: int = 120
@export var atk_growth: int = 10
@export var base_def: int = 70
@export var def_growth: int = 6
@export var base_spd: int = 100
@export var base_crit: float = 0.10
@export var skill_id: String = ""
@export var passive_hp_pct: float = 0.0
@export var passive_atk_pct: float = 0.0
@export var passive_def_pct: float = 0.0
@export var passive_spd_flat: int = 0
@export var passive_crit_bonus: float = 0.0
@export var passive_crit_dmg_bonus: float = 0.0
var passive_notes: Array[String] = []


static func from_dict(data: Dictionary) -> HeroDefinition:
	var hero: HeroDefinition = HeroDefinition.new()
	hero.id = str(data.get("id", ""))
	hero.name = str(data.get("name", ""))
	hero.title = str(data.get("title", ""))
	hero.lore = str(data.get("lore", ""))
	hero.element = GameEnums.element_from_string(str(data.get("element", "FIRE")))
	hero.hero_class = GameEnums.class_from_string(str(data.get("hero_class", "WARRIOR")))
	hero.rarity = GameEnums.rarity_from_string(str(data.get("rarity", "R")))
	hero.base_hp = int(data.get("base_hp", 1000))
	hero.hp_growth = int(data.get("hp_growth", 80))
	hero.base_atk = int(data.get("base_atk", 120))
	hero.atk_growth = int(data.get("atk_growth", 10))
	hero.base_def = int(data.get("base_def", 70))
	hero.def_growth = int(data.get("def_growth", 6))
	hero.base_spd = int(data.get("base_spd", 100))
	hero.base_crit = float(data.get("base_crit", 0.10))
	hero.skill_id = str(data.get("skill_id", ""))
	hero.passive_hp_pct = float(data.get("passive_hp_pct", 0.0))
	hero.passive_atk_pct = float(data.get("passive_atk_pct", 0.0))
	hero.passive_def_pct = float(data.get("passive_def_pct", 0.0))
	hero.passive_spd_flat = int(data.get("passive_spd_flat", 0))
	hero.passive_crit_bonus = float(data.get("passive_crit_bonus", 0.0))
	hero.passive_crit_dmg_bonus = float(data.get("passive_crit_dmg_bonus", 0.0))
	hero.passive_notes.clear()
	var raw_notes: Variant = data.get("passive_notes", [])
	if raw_notes is Array:
		for n: Variant in raw_notes:
			var s: String = str(n).strip_edges()
			if not s.is_empty():
				hero.passive_notes.append(s)
	return hero
