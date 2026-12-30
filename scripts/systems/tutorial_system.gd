class_name TutorialSystem
extends RefCounted

const STEPS: Array[Dictionary] = [
	{
		"step": 0,
		"title": "Bước 1/6: Xuất Trận Đầu Tiên",
		"description": "Bấm nút [Chiến Dịch] để vượt Ải 1-1 và mở đường khai phá Linh Giới.",
		"action_target": "campaign",
		"action_label": "Vào Ải 1-1",
		"gold": 4000,
		"exp_stone": 2000,
		"gems": 150,
		"tickets": 1,
	},
	{
		"step": 1,
		"title": "Bước 2/6: Bồi Dưỡng Linh Tướng",
		"description": "Mở danh sách [Tướng], chọn một tướng bất kỳ và nâng lên ít nhất Lv.3.",
		"action_target": "heroes",
		"action_label": "Đi tới Tướng",
		"gold": 5000,
		"exp_stone": 2500,
		"gems": 150,
		"tickets": 1,
	},
	{
		"step": 2,
		"title": "Bước 3/6: Triệu Hồi Đồng Hành",
		"description": "Vượt Ải 1-2 để mở [Triệu Hồi] và thực hiện ít nhất 1 lượt gọi tướng.",
		"action_target": "summon",
		"action_label": "Đi tới Triệu Hồi",
		"gold": 6000,
		"exp_stone": 3000,
		"gems": 200,
		"tickets": 2,
	},
	{
		"step": 3,
		"title": "Bước 4/6: Trang Bị & Cường Hóa",
		"description": "Vào [Túi Đồ], lắp trang bị cho tướng hoặc Cường Hóa một món lên +1.",
		"action_target": "inventory",
		"action_label": "Đi tới Túi Đồ",
		"gold": 8000,
		"exp_stone": 4000,
		"gems": 200,
		"tickets": 0,
	},
	{
		"step": 4,
		"title": "Bước 5/6: Mở Khóa Tự Vượt Ải",
		"description": "Vượt Ải 1-4 rồi bật chế độ [Tự Vượt Ải] ngay tại Sảnh để đội tự leo ải!",
		"action_target": "campaign",
		"action_label": "Đánh Chiến Dịch",
		"gold": 12000,
		"exp_stone": 6000,
		"gems": 300,
		"tickets": 1,
	},
	{
		"step": 5,
		"title": "Bước 6/6: Thu Hoạch Rương Treo Máy",
		"description": "Mở Rương Treo Máy tại Sảnh (hoặc nhận thưởng nhiệm vụ) để hoàn tất khóa Tân Thủ!",
		"action_target": "idle",
		"action_label": "Mở Rương Treo Máy",
		"gold": 15000,
		"exp_stone": 8000,
		"gems": 400,
		"tickets": 2,
	},
]


static func is_active() -> bool:
	return not GameState.tutorial_done and GameState.tutorial_step < STEPS.size()


static func is_step_completed(step_idx: int) -> bool:
	match step_idx:
		0:
			return GameState.highest_stage_id >= 1
		1:
			for hid_v: Variant in GameState.owned_heroes.keys():
				var inst: HeroInstance = GameState.owned_heroes[hid_v] as HeroInstance
				if inst != null and inst.level >= 3:
					return true
			return false
		2:
			return not GameState.summon_history.is_empty() or int(GameState.daily_quest_progress.get("q_summon", 0)) > 0
		3:
			for uid_v: Variant in GameState.equipments.keys():
				var eq: EquipmentInstance = GameState.equipments[uid_v] as EquipmentInstance
				if eq != null and (not eq.equipped_hero_id.is_empty() or eq.enhance_level >= 1):
					return true
			return false
		4:
			return GameState.highest_stage_id >= 4 and GameState.auto_advance_enabled
		5:
			return int(GameState.daily_quest_progress.get("q_idle", 0)) >= 1 or GameState.highest_stage_id >= 6
		_:
			return true


static func get_current_step_info() -> Dictionary:
	if not is_active():
		return {}
	var idx: int = clampi(GameState.tutorial_step, 0, STEPS.size() - 1)
	var data: Dictionary = (STEPS[idx] as Dictionary).duplicate(true)
	data["completed"] = is_step_completed(idx)
	data["claimed"] = GameState.tutorial_claimed_steps.has(idx)
	data["total_steps"] = STEPS.size()
	return data


static func claim_current_step() -> Dictionary:
	if not is_active():
		return {"ok": false, "message": "Hướng dẫn tân thủ đã hoàn tất."}
	var idx: int = clampi(GameState.tutorial_step, 0, STEPS.size() - 1)
	if not is_step_completed(idx):
		return {"ok": false, "message": "Hãy hoàn thành mục tiêu của bước này trước!"}

	var step_def: Dictionary = STEPS[idx]
	if not GameState.tutorial_claimed_steps.has(idx):
		GameState.tutorial_claimed_steps.append(idx)
		GameState.add_resources(
			int(step_def.get("gold", 0)),
			int(step_def.get("exp_stone", 0)),
			int(step_def.get("gems", 0)),
			int(step_def.get("tickets", 0))
		)

	GameState.tutorial_step = idx + 1
	if GameState.tutorial_step >= STEPS.size():
		GameState.tutorial_done = true
	GameState.modes_progress_changed.emit()
	SaveManager.save_game()
	return {
		"ok": true,
		"finished": GameState.tutorial_done,
		"message": "Hoàn thành %s! (+%s Vàng, +%d Ngọc%s)" % [
			str(step_def["title"]),
			UiFormat.compact_number(int(step_def["gold"])),
			int(step_def["gems"]),
			", +%d Vé" % int(step_def["tickets"]) if int(step_def["tickets"]) > 0 else "",
		],
	}


static func skip_tutorial() -> void:
	GameState.tutorial_done = true
	GameState.tutorial_step = STEPS.size()
	GameState.modes_progress_changed.emit()
	SaveManager.save_game()
