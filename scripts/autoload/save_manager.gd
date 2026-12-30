extends Node

const SAVE_PATH: String = "user://save_data.json"
const BACKUP_SAVE_PATH: String = "user://save_data.bak"
const TEMP_SAVE_PATH: String = "user://save_data.tmp"
const SCHEMA_VERSION: int = 5

var last_save_timestamp: int = 0
var has_loaded_existing_save: bool = false
var last_load_recovered_from_backup: bool = false


func _ready() -> void:
	load_or_initialize()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED:
		save_game()


func get_save_absolute_path() -> String:
	return ProjectSettings.globalize_path(SAVE_PATH)


func has_save_file() -> bool:
	return FileAccess.file_exists(SAVE_PATH)


func has_backup_file() -> bool:
	return FileAccess.file_exists(BACKUP_SAVE_PATH)


func load_or_initialize() -> void:
	last_load_recovered_from_backup = false
	if has_save_file():
		if _load_from_path(SAVE_PATH, true):
			has_loaded_existing_save = true
			return
		# File chính bị hỏng: KHÔNG ghi đè ngay! Thử khôi phục từ .bak trước.
		if has_backup_file() and _load_from_path(BACKUP_SAVE_PATH, true):
			_quarantine_corrupt_save()
			save_game()
			has_loaded_existing_save = true
			last_load_recovered_from_backup = true
			GameState.save_feedback.emit("File lưu chính bị lỗi — đã tự khôi phục từ bản sao lưu (.bak)!", true)
			return
		# Cả hai đều hỏng (hoặc chưa có .bak): tách file lỗi sang .corrupt để không mất dấu vết.
		_quarantine_corrupt_save()
		has_loaded_existing_save = false
		GameState.init_new_game()
		save_game()
		GameState.save_feedback.emit("File lưu bị hỏng (đã tách bản sao lỗi), đã tạo dữ liệu mới.", false)
		return

	# Chưa có file chính, nhưng nếu còn .bak hợp lệ thì khôi phục luôn
	if has_backup_file() and _load_from_path(BACKUP_SAVE_PATH, true):
		save_game()
		has_loaded_existing_save = true
		last_load_recovered_from_backup = true
		return

	has_loaded_existing_save = false
	GameState.init_new_game()
	save_game()


func _quarantine_corrupt_save() -> void:
	if not has_save_file():
		return
	var abs_save: String = ProjectSettings.globalize_path(SAVE_PATH)
	var corrupt_path: String = "user://save_data.corrupt.%d.json" % int(Time.get_unix_time_from_system())
	var abs_corrupt: String = ProjectSettings.globalize_path(corrupt_path)
	var err: Error = DirAccess.rename_absolute(abs_save, abs_corrupt)
	if err != OK:
		var rf: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.READ)
		if rf != null:
			var raw_txt: String = rf.get_as_text()
			rf.close()
			var wf: FileAccess = FileAccess.open(corrupt_path, FileAccess.WRITE)
			if wf != null:
				wf.store_string(raw_txt)
				wf.flush()
				wf.close()
		DirAccess.remove_absolute(abs_save)


func _read_valid_payload(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var text: String = file.get_as_text()
	file.close()
	var json: JSON = JSON.new()
	if json.parse(text) != OK:
		return {}
	var parsed: Variant = json.data
	if not (parsed is Dictionary):
		return {}
	var payload: Dictionary = parsed
	if not (payload.get("state", null) is Dictionary):
		return {}
	return payload


func _migrate_payload(payload: Dictionary) -> Dictionary:
	var ver: int = int(payload.get("schema_version", 1))
	var state_raw: Variant = payload.get("state", {})
	var state_data: Dictionary = (state_raw as Dictionary).duplicate(true) if state_raw is Dictionary else {}
	var saved_unix: int = int(payload.get("saved_at_unix", int(Time.get_unix_time_from_system())))

	if ver < 2:
		# Migration từ v1 (1.3.0 / 1.3.1) -> v2: giữ nguyên toàn bộ tướng, đồ, tài nguyên, ải
		if not state_data.has("idle_equip_remainder_sec"):
			state_data["idle_equip_remainder_sec"] = 0
		if not state_data.has("max_seen_unix"):
			state_data["max_seen_unix"] = maxi(saved_unix, int(state_data.get("last_idle_claim_unix", saved_unix)))
		var q_date: String = str(state_data.get("daily_quest_date", Time.get_date_string_from_system()))
		if not state_data.has("max_seen_date"):
			state_data["max_seen_date"] = q_date
		if not state_data.has("arena_daily_date"):
			state_data["arena_daily_date"] = q_date
		if not state_data.has("arena_attempts_used"):
			state_data["arena_attempts_used"] = 0
		if not state_data.has("arena_defeated_ids"):
			state_data["arena_defeated_ids"] = []
		if not state_data.has("arena_highest_rank_index"):
			var pts: int = int(state_data.get("arena_points", 1000))
			state_data["arena_highest_rank_index"] = int(ArenaSystem.get_rank_info(pts).get("index", 0))
		payload["schema_version"] = 2
		ver = 2

	if ver < 3:
		# Migration từ v2 -> v3: chuyển Cổ Ngữ đang gắn thành vật phẩm sở hữu, quy đổi bản sao thừa của tướng 6★ sang Mảnh Linh Hồn, thêm mùa giải Đấu Trường
		if not state_data.has("hero_shards"):
			state_data["hero_shards"] = 0
		var owned_runes_map: Dictionary = {}
		if state_data.get("owned_runes", null) is Dictionary:
			owned_runes_map = (state_data["owned_runes"] as Dictionary).duplicate(true)
		var saved_h: Variant = state_data.get("owned_heroes", [])
		if saved_h is Array:
			for raw_h: Variant in saved_h:
				if not (raw_h is Dictionary):
					continue
				var hd: Dictionary = raw_h
				var rid: String = str(hd.get("rune_id", ""))
				if not rid.is_empty():
					owned_runes_map[rid] = int(owned_runes_map.get(rid, 0)) + 1
				var st: int = int(hd.get("star", 1))
				var dupes: int = int(hd.get("dupes", 0))
				if st >= HeroInstance.MAX_STAR and dupes > 0:
					var hdef: HeroDefinition = GameState.get_hero_definition(str(hd.get("hero_id", "")))
					var rar: GameEnums.Rarity = hdef.rarity if hdef != null else GameEnums.Rarity.R
					state_data["hero_shards"] = int(state_data["hero_shards"]) + dupes * GameState.shards_for_6star_dupe(rar)
					hd["dupes"] = 0
		if owned_runes_map.is_empty():
			owned_runes_map["rune_fire_atk"] = 1
			owned_runes_map["rune_water_hp"] = 1
		state_data["owned_runes"] = owned_runes_map
		var m_date: String = str(state_data.get("max_seen_date", Time.get_date_string_from_system()))
		if not state_data.has("arena_season_id"):
			state_data["arena_season_id"] = ArenaSystem.compute_season_id_from_date(m_date)
		if not state_data.has("arena_season_claimed_id"):
			state_data["arena_season_claimed_id"] = ""
		if not state_data.has("arena_season_matches"):
			state_data["arena_season_matches"] = 0
		payload["schema_version"] = 3
		ver = 3

	if ver < 4:
		# Migration từ v3 -> v4: thêm 3 đội mẫu (saved_formations) và lịch sử triệu hồi (summon_history)
		if not state_data.has("saved_formations"):
			var cur_form: Array = state_data.get("formation", ["", "", "", "", ""]) as Array if state_data.get("formation", null) is Array else ["", "", "", "", ""]
			var cur_preset: String = str(state_data.get("formation_preset", "2-3"))
			state_data["saved_formations"] = [
				{"name": "Đội 1", "preset": cur_preset, "slots": cur_form.duplicate()},
				{"name": "Đội 2", "preset": "2-3", "slots": ["", "", "", "", ""]},
				{"name": "Đội 3", "preset": "3-2", "slots": ["", "", "", "", ""]},
			]
		if not state_data.has("summon_history"):
			state_data["summon_history"] = []
		payload["schema_version"] = 4
		ver = 4

	if ver < 5:
		# Migration từ v4 -> v5: thêm cường hóa trang bị, cấp kỹ năng tướng, Tự Vượt Ải, Boss Thế Giới, Thử Thách Tuần, Hướng dẫn tân thủ
		var m_date5: String = str(state_data.get("max_seen_date", Time.get_date_string_from_system()))
		if not state_data.has("auto_advance_enabled"):
			state_data["auto_advance_enabled"] = false
		if not state_data.has("world_boss_date"):
			state_data["world_boss_date"] = m_date5
		if not state_data.has("world_boss_attempts"):
			state_data["world_boss_attempts"] = 0
		if not state_data.has("world_boss_daily_best"):
			state_data["world_boss_daily_best"] = 0
		if not state_data.has("world_boss_all_time_best"):
			state_data["world_boss_all_time_best"] = 0
		if not state_data.has("world_boss_claimed_milestones"):
			state_data["world_boss_claimed_milestones"] = []
		if not state_data.has("weekly_trial_week_id"):
			state_data["weekly_trial_week_id"] = ArenaSystem.compute_season_id_from_date(m_date5)
		if not state_data.has("weekly_trial_cleared_stage"):
			state_data["weekly_trial_cleared_stage"] = 0
		if not state_data.has("weekly_trial_claimed_stages"):
			state_data["weekly_trial_claimed_stages"] = []
		if not state_data.has("arena_season_wins"):
			state_data["arena_season_wins"] = 0
		if not state_data.has("arena_season_claimed_milestones"):
			state_data["arena_season_claimed_milestones"] = []
		var cur_stage: int = int(state_data.get("highest_stage_id", 0))
		if not state_data.has("tutorial_done"):
			state_data["tutorial_done"] = cur_stage >= 3
		if not state_data.has("tutorial_step"):
			state_data["tutorial_step"] = 6 if cur_stage >= 3 else 0
		if not state_data.has("tutorial_claimed_steps"):
			state_data["tutorial_claimed_steps"] = []
		payload["schema_version"] = 5

	payload["state"] = state_data
	return payload


func save_game() -> bool:
	var now_u: int = GameState.get_trusted_now_unix()
	var payload: Dictionary = {
		"schema_version": SCHEMA_VERSION,
		"saved_at_unix": now_u,
		"state": GameState.to_save_dict(),
	}
	var json_text: String = JSON.stringify(payload, "\t")

	var tmp_file: FileAccess = FileAccess.open(TEMP_SAVE_PATH, FileAccess.WRITE)
	if tmp_file == null:
		GameState.save_feedback.emit("Lỗi mở file tạm để lưu!", false)
		return false
	tmp_file.store_string(json_text)
	tmp_file.flush()
	tmp_file.close()

	# Xoay vòng file lưu hợp lệ hiện tại sang .bak trước khi thay thế
	if has_save_file() and not _read_valid_payload(SAVE_PATH).is_empty():
		var rf: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.READ)
		if rf != null:
			var prev_txt: String = rf.get_as_text()
			rf.close()
			var bf: FileAccess = FileAccess.open(BACKUP_SAVE_PATH, FileAccess.WRITE)
			if bf != null:
				bf.store_string(prev_txt)
				bf.flush()
				bf.close()

	var abs_tmp: String = ProjectSettings.globalize_path(TEMP_SAVE_PATH)
	var abs_save: String = ProjectSettings.globalize_path(SAVE_PATH)
	var rename_err: Error = DirAccess.rename_absolute(abs_tmp, abs_save)
	if rename_err != OK:
		# Trên Windows rename đè có thể thất bại nếu đích tồn tại -> ghi trực tiếp rồi xóa .tmp
		var direct_file: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
		if direct_file == null:
			GameState.save_feedback.emit("Không thể ghi file lưu game!", false)
			return false
		direct_file.store_string(json_text)
		direct_file.flush()
		direct_file.close()
		if FileAccess.file_exists(TEMP_SAVE_PATH):
			DirAccess.remove_absolute(abs_tmp)

	last_save_timestamp = now_u
	GameState.save_feedback.emit("Đã lưu game thành công.", true)
	return true


func load_game() -> bool:
	return _load_from_path(SAVE_PATH, false)


func _load_from_path(path: String, silent_fail: bool) -> bool:
	if not FileAccess.file_exists(path):
		if not silent_fail:
			GameState.save_feedback.emit("Chưa có file lưu game.", false)
		return false

	var payload: Dictionary = _read_valid_payload(path)
	if payload.is_empty():
		if not silent_fail:
			GameState.save_feedback.emit("File lưu bị hỏng (JSON không hợp lệ).", false)
		return false

	var migrated: Dictionary = _migrate_payload(payload)
	var state_data: Dictionary = migrated["state"] as Dictionary
	last_save_timestamp = int(migrated.get("saved_at_unix", 0))
	GameState.load_from_save_dict(state_data)
	GameState.save_feedback.emit("Đã nạp dữ liệu lưu thành công.", true)
	return true


func reset_save() -> void:
	IdleManager.debug_time_offset_sec = 0
	for p: String in [SAVE_PATH, BACKUP_SAVE_PATH, TEMP_SAVE_PATH]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	GameState.init_new_game()
	save_game()
	GameState.save_feedback.emit("Đã đặt lại toàn bộ dữ liệu mới.", true)
