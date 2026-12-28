extends Node

const SAVE_PATH: String = "user://save_data.json"
const TEMP_SAVE_PATH: String = "user://save_data.tmp"
const SCHEMA_VERSION: int = 1

var last_save_timestamp: int = 0
var has_loaded_existing_save: bool = false


func _ready() -> void:
	load_or_initialize()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED:
		save_game()


func get_save_absolute_path() -> String:
	return ProjectSettings.globalize_path(SAVE_PATH)


func has_save_file() -> bool:
	return FileAccess.file_exists(SAVE_PATH)


func load_or_initialize() -> void:
	if has_save_file():
		var ok: bool = load_game()
		if ok:
			has_loaded_existing_save = true
			return
	has_loaded_existing_save = false
	GameState.init_new_game()
	save_game()


func save_game() -> bool:
	var payload: Dictionary = {
		"schema_version": SCHEMA_VERSION,
		"saved_at_unix": int(Time.get_unix_time_from_system()),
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

	var abs_tmp: String = ProjectSettings.globalize_path(TEMP_SAVE_PATH)
	var abs_save: String = ProjectSettings.globalize_path(SAVE_PATH)
	var rename_err: Error = DirAccess.rename_absolute(abs_tmp, abs_save)
	if rename_err != OK:
		# Fallback ghi trực tiếp nếu hệ thống không cho rename đè
		var direct_file: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
		if direct_file == null:
			GameState.save_feedback.emit("Không thể ghi file lưu game!", false)
			return false
		direct_file.store_string(json_text)
		direct_file.flush()
		direct_file.close()

	last_save_timestamp = int(payload["saved_at_unix"])
	GameState.save_feedback.emit("Đã lưu game thành công.", true)
	return true


func load_game() -> bool:
	if not has_save_file():
		GameState.save_feedback.emit("Chưa có file lưu game.", false)
		return false

	var file: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		GameState.save_feedback.emit("Không đọc được file lưu game!", false)
		return false
	var text: String = file.get_as_text()
	file.close()

	var parsed: Variant = JSON.parse_string(text)
	if not (parsed is Dictionary):
		GameState.save_feedback.emit("File lưu bị hỏng (JSON không hợp lệ).", false)
		return false

	var payload: Dictionary = parsed
	var state_data: Variant = payload.get("state", {})
	if not (state_data is Dictionary):
		GameState.save_feedback.emit("File lưu thiếu trường 'state'.", false)
		return false

	last_save_timestamp = int(payload.get("saved_at_unix", 0))
	GameState.load_from_save_dict(state_data)
	GameState.save_feedback.emit("Đã nạp dữ liệu lưu thành công.", true)
	return true


func reset_save() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	if FileAccess.file_exists(TEMP_SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEMP_SAVE_PATH))
	GameState.init_new_game()
	save_game()
	GameState.save_feedback.emit("Đã đặt lại toàn bộ dữ liệu mới.", true)
