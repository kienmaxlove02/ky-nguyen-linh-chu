extends Node

signal idle_claimed(reward_summary: Dictionary)

const MAX_IDLE_SECONDS: int = 12 * 3600 # Tối đa 12 giờ
const EQUIP_ROLL_INTERVAL_SEC: int = 1800 # Mỗi 30 phút 1 lượt cuộn rơi trang bị

var debug_time_offset_sec: int = 0


func get_now_unix() -> int:
	var base_now: int = GameState.get_trusted_now_unix()
	if OS.is_debug_build():
		return base_now + debug_time_offset_sec
	return base_now


func add_debug_time_seconds(seconds: int) -> void:
	if not OS.is_debug_build():
		return
	debug_time_offset_sec += maxi(0, seconds)


func get_effective_stage() -> int:
	return maxi(1, GameState.highest_stage_id)


func get_elapsed_seconds() -> int:
	if GameState.last_idle_claim_unix <= 0:
		return 0
	var raw_elapsed: int = get_now_unix() - GameState.last_idle_claim_unix
	return clampi(raw_elapsed, 0, MAX_IDLE_SECONDS)


func get_rates_per_minute(stage_id: int) -> Dictionary:
	var s: int = maxi(1, stage_id)
	var gold_per_min: int = int(floor(18.0 + 6.0 * float(s) + 0.35 * float(s * s)))
	var exp_per_min: int = int(floor(10.0 + 3.5 * float(s) + 0.20 * float(s * s)))
	return {
		"gold_per_min": gold_per_min,
		"exp_per_min": exp_per_min,
	}


func preview_rewards() -> Dictionary:
	var elapsed_sec: int = get_elapsed_seconds()
	var stage_id: int = get_effective_stage()
	var rates: Dictionary = get_rates_per_minute(stage_id)
	var minutes: float = float(elapsed_sec) / 60.0

	var gold_amount: int = int(floor(float(rates["gold_per_min"]) * minutes))
	var exp_amount: int = int(floor(float(rates["exp_per_min"]) * minutes))
	var total_equip_sec: int = elapsed_sec + GameState.idle_equip_remainder_sec
	var equip_rolls: int = int(floor(float(total_equip_sec) / float(EQUIP_ROLL_INTERVAL_SEC)))
	var equip_rem_sec: int = total_equip_sec % EQUIP_ROLL_INTERVAL_SEC

	return {
		"stage_id": stage_id,
		"elapsed_sec": elapsed_sec,
		"max_sec": MAX_IDLE_SECONDS,
		"gold": gold_amount,
		"exp_stone": exp_amount,
		"equip_rolls": equip_rolls,
		"equip_remainder_sec": equip_rem_sec,
		"gold_per_min": int(rates["gold_per_min"]),
		"exp_per_min": int(rates["exp_per_min"]),
	}


func claim_rewards() -> Dictionary:
	var summary: Dictionary = preview_rewards()
	var elapsed_sec: int = int(summary["elapsed_sec"])
	var gold_gain: int = int(summary["gold"])
	var exp_gain: int = int(summary["exp_stone"])
	var rolls: int = int(summary["equip_rolls"])
	var next_rem: int = int(summary["equip_remainder_sec"])
	var stage_id: int = int(summary["stage_id"])

	if elapsed_sec <= 0 or (gold_gain <= 0 and exp_gain <= 0 and rolls <= 0):
		summary["dropped_items"] = []
		return summary

	var dropped_items: Array[String] = []
	if rolls > 0:
		var rng: RandomNumberGenerator = RandomNumberGenerator.new()
		rng.randomize()
		for _i: int in range(rolls):
			if rng.randf() < 0.65:
				var item: EquipmentInstance = GameState.roll_equipment_for_stage(stage_id, rng)
				if item != null:
					dropped_items.append("%s (%s)" % [item.name, GameEnums.rarity_to_string(item.rarity)])

	if gold_gain > 0 or exp_gain > 0:
		GameState.add_resources(gold_gain, exp_gain, 0, 0)
	if not dropped_items.is_empty():
		GameState.inventory_changed.emit()

	summary["dropped_items"] = dropped_items
	# Giữ lại phần dư < 30 phút cho lần nhận sau & lưu mốc thời gian tin cậy
	GameState.idle_equip_remainder_sec = clampi(next_rem, 0, EQUIP_ROLL_INTERVAL_SEC - 1)
	debug_time_offset_sec = 0
	GameState.last_idle_claim_unix = GameState.get_trusted_now_unix()
	QuestSystem.record_event("q_idle", 1)
	SaveManager.save_game()
	idle_claimed.emit(summary)
	return summary


static func format_duration(total_seconds: int) -> String:
	var clamped: int = maxi(0, total_seconds)
	var hours: int = int(floor(float(clamped) / 3600.0))
	var minutes: int = int(floor(float(clamped % 3600) / 60.0))
	var secs: int = clamped % 60
	return "%02d:%02d:%02d" % [hours, minutes, secs]
