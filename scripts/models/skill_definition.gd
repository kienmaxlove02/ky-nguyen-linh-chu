class_name SkillDefinition
extends Resource

@export var id: String = ""
@export var name: String = ""
@export var description: String = ""
@export var target_type: GameEnums.SkillTarget = GameEnums.SkillTarget.FRONT_SINGLE
@export var effect_type: GameEnums.SkillEffectType = GameEnums.SkillEffectType.DAMAGE
@export var multiplier: float = 1.5
@export var bonus_crit: float = 0.0
@export var status_effect: GameEnums.StatusType = GameEnums.StatusType.NONE
@export var status_target_self: bool = false
@export var status_duration: int = 0
@export var status_value: float = 0.0
@export var status_chance: float = 1.0
@export var secondary_heal_mult: float = 0.0
@export var self_heal_mult: float = 0.0
@export var ally_rage_gain: int = 0


static func from_dict(data: Dictionary) -> SkillDefinition:
	var skill: SkillDefinition = SkillDefinition.new()
	skill.id = str(data.get("id", ""))
	skill.name = str(data.get("name", ""))
	skill.description = str(data.get("description", ""))
	skill.target_type = GameEnums.skill_target_from_string(str(data.get("target_type", "FRONT_SINGLE")))
	skill.effect_type = GameEnums.skill_effect_from_string(str(data.get("effect_type", "DAMAGE")))
	skill.multiplier = float(data.get("multiplier", 1.5))
	skill.bonus_crit = float(data.get("bonus_crit", 0.0))
	skill.status_effect = GameEnums.status_from_string(str(data.get("status_effect", "NONE")))
	skill.status_target_self = bool(data.get("status_target_self", false))
	skill.status_duration = int(data.get("status_duration", 0))
	skill.status_value = float(data.get("status_value", 0.0))
	skill.status_chance = clampf(float(data.get("status_chance", 1.0)), 0.0, 1.0)
	skill.secondary_heal_mult = maxf(0.0, float(data.get("secondary_heal_mult", 0.0)))
	skill.self_heal_mult = maxf(0.0, float(data.get("self_heal_mult", 0.0)))
	skill.ally_rage_gain = maxi(0, int(data.get("ally_rage_gain", 0)))
	return skill
