class_name StageDefinition
extends Resource

@export var id: int = 1
@export var code: String = "1-1"
@export var chapter: int = 1
@export var chapter_name: String = ""
@export var name: String = ""
@export var is_boss: bool = false

# Array of Dictionary: { "slot": int, "hero_id": String, "level": int, "star": int, "scale": float, "is_boss": bool }
var enemies: Array[Dictionary] = []

@export var first_clear_gold: int = 300
@export var first_clear_exp: int = 150
@export var first_clear_gems: int = 50
@export var first_clear_tickets: int = 0

@export var repeat_gold: int = 80
@export var repeat_exp: int = 40


static func from_dict(data: Dictionary) -> StageDefinition:
	var stage: StageDefinition = StageDefinition.new()
	stage.id = int(data.get("id", 1))
	stage.code = str(data.get("code", "1-1"))
	stage.chapter = int(data.get("chapter", 1))
	stage.chapter_name = str(data.get("chapter_name", ""))
	stage.name = str(data.get("name", ""))
	stage.is_boss = bool(data.get("is_boss", false))

	stage.enemies.clear()
	var raw_enemies: Variant = data.get("enemies", [])
	if raw_enemies is Array:
		for raw_e: Variant in raw_enemies:
			if raw_e is Dictionary:
				stage.enemies.append((raw_e as Dictionary).duplicate(true))

	stage.first_clear_gold = int(data.get("first_clear_gold", 300))
	stage.first_clear_exp = int(data.get("first_clear_exp", 150))
	stage.first_clear_gems = int(data.get("first_clear_gems", 50))
	stage.first_clear_tickets = int(data.get("first_clear_tickets", 0))
	stage.repeat_gold = int(data.get("repeat_gold", 80))
	stage.repeat_exp = int(data.get("repeat_exp", 40))
	return stage
