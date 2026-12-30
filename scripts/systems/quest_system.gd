class_name QuestSystem
extends RefCounted


static func ensure_daily_reset() -> void:
	var today: String = GameState.get_trusted_today_date()
	if GameState.daily_quest_date != today:
		GameState.daily_quest_date = today
		GameState.daily_quest_progress.clear()
		GameState.daily_quest_claimed.clear()
		GameState.daily_milestone_claimed.clear()
		GameState.call_deferred("emit_signal", "quests_changed")


static func record_event(quest_id: String, amount: int = 1) -> void:
	ensure_daily_reset()
	if amount <= 0:
		return
	var cur: int = int(GameState.daily_quest_progress.get(quest_id, 0))
	GameState.daily_quest_progress[quest_id] = cur + amount
	GameState.quests_changed.emit()


static func get_progress(quest_id: String) -> int:
	ensure_daily_reset()
	return int(GameState.daily_quest_progress.get(quest_id, 0))


static func is_quest_claimed(quest_id: String) -> bool:
	ensure_daily_reset()
	return bool(GameState.daily_quest_claimed.get(quest_id, false))


static func get_activity_points() -> int:
	ensure_daily_reset()
	var total: int = 0
	for q: Dictionary in GameState.daily_quests:
		var qid: String = str(q.get("id", ""))
		if is_quest_claimed(qid):
			total += int(q.get("points", 20))
	return total


static func is_milestone_claimed(points_req: int) -> bool:
	ensure_daily_reset()
	return GameState.daily_milestone_claimed.has(points_req)


static func has_claimable_anything() -> bool:
	ensure_daily_reset()
	for q: Dictionary in GameState.daily_quests:
		var qid: String = str(q.get("id", ""))
		var target: int = maxi(1, int(q.get("target", 1)))
		if not is_quest_claimed(qid) and get_progress(qid) >= target:
			return true
	var pts: int = get_activity_points()
	for m: Dictionary in GameState.daily_milestones:
		var req: int = int(m.get("points", 999))
		if pts >= req and not is_milestone_claimed(req):
			return true
	return false


static func claim_quest(quest_id: String, save_now: bool = true) -> Dictionary:
	ensure_daily_reset()
	var found: Dictionary = {}
	for q: Dictionary in GameState.daily_quests:
		if str(q.get("id", "")) == quest_id:
			found = q
			break
	if found.is_empty():
		return {"ok": false, "message": "Nhiệm vụ không tồn tại."}
	if is_quest_claimed(quest_id):
		return {"ok": false, "message": "Đã nhận thưởng nhiệm vụ này."}

	var target: int = maxi(1, int(found.get("target", 1)))
	if get_progress(quest_id) < target:
		return {"ok": false, "message": "Chưa hoàn thành tiến độ (%d/%d)." % [get_progress(quest_id), target]}

	GameState.daily_quest_claimed[quest_id] = true
	var g: int = int(found.get("gold", 0))
	var e: int = int(found.get("exp_stone", 0))
	var gm: int = int(found.get("gems", 0))
	var tk: int = int(found.get("tickets", 0))
	GameState.add_resources(g, e, gm, tk)
	GameState.quests_changed.emit()
	if save_now:
		SaveManager.save_game()
	return {
		"ok": true,
		"message": "Nhận thưởng [%s]: +%d Vàng, +%d EXP, +%d Ngọc (+%d điểm)!" % [
			str(found.get("title", "")), g, e, gm, int(found.get("points", 20))
		],
	}


static func claim_milestone(points_req: int, save_now: bool = true) -> Dictionary:
	ensure_daily_reset()
	var found: Dictionary = {}
	for m: Dictionary in GameState.daily_milestones:
		if int(m.get("points", 0)) == points_req:
			found = m
			break
	if found.is_empty():
		return {"ok": false, "message": "Mốc rương không hợp lệ."}
	if is_milestone_claimed(points_req):
		return {"ok": false, "message": "Rương mốc này đã được nhận."}
	if get_activity_points() < points_req:
		return {"ok": false, "message": "Cần đạt %d điểm năng động!" % points_req}

	GameState.daily_milestone_claimed.append(points_req)
	var g: int = int(found.get("gold", 0))
	var e: int = int(found.get("exp_stone", 0))
	var gm: int = int(found.get("gems", 0))
	var tk: int = int(found.get("tickets", 0))
	GameState.add_resources(g, e, gm, tk)

	var eq_txt: String = ""
	var eq_id: String = str(found.get("equip_id", ""))
	if not eq_id.is_empty():
		var created: EquipmentInstance = GameState.create_and_add_equipment(eq_id, true)
		if created != null:
			eq_txt = " | +1 %s" % created.name

	GameState.quests_changed.emit()
	if save_now:
		SaveManager.save_game()
	return {
		"ok": true,
		"message": "Mở %s: +%d Vàng | +%d EXP | +%d Ngọc%s%s!" % [
			str(found.get("title", "Rương")),
			g, e, gm,
			(" | +%d Vé" % tk if tk > 0 else ""),
			eq_txt,
		],
	}


static func claim_all_available() -> Dictionary:
	ensure_daily_reset()
	var count: int = 0
	for q: Dictionary in GameState.daily_quests:
		var qid: String = str(q.get("id", ""))
		var target: int = maxi(1, int(q.get("target", 1)))
		if not is_quest_claimed(qid) and get_progress(qid) >= target:
			var r: Dictionary = claim_quest(qid, false)
			if bool(r["ok"]):
				count += 1
	var pts: int = get_activity_points()
	for m: Dictionary in GameState.daily_milestones:
		var req: int = int(m.get("points", 999))
		if pts >= req and not is_milestone_claimed(req):
			var rm: Dictionary = claim_milestone(req, false)
			if bool(rm["ok"]):
				count += 1
	if count > 0:
		SaveManager.save_game()
		return {"ok": true, "count": count, "message": "Đã nhận nhanh %d phần thưởng nhiệm vụ & rương!" % count}
	return {"ok": false, "count": 0, "message": "Chưa có nhiệm vụ hoặc rương nào đủ điều kiện nhận."}
