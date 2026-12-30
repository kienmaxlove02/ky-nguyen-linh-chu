class_name BattleEvent
extends RefCounted

enum Type {
	BATTLE_START,
	ROUND_START,
	UNIT_ACTION,
	SUMMONER_SKILL,
	DAMAGE,
	HEAL,
	STATUS_APPLY,
	STATUS_EXPIRE,
	BURN_TICK,
	UNIT_DIE,
	BATTLE_END,
}

var type: Type = Type.BATTLE_START
var round_num: int = 0
var actor_id: String = ""
var target_id: String = ""
var skill_name: String = ""
var is_skill: bool = false

var amount: int = 0
var shield_absorbed: int = 0
var is_crit: bool = false
var elem_advantage: int = 0
var status_type: GameEnums.StatusType = GameEnums.StatusType.NONE

var actor_rage: int = 0
var summoner_rage: int = 0
var target_hp: int = 0
var target_max_hp: int = 0
var target_shield: int = 0
var target_rage: int = 0
var target_status_tags: Array[String] = []

var winner_team: int = -1
var log_text: String = ""
