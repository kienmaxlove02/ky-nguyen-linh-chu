extends Node

signal idle_claimed(reward_summary: Dictionary)
signal auto_advance_progressed(result: Dictionary)

const MAX_IDLE_SECONDS: int = 12 * 3600 # Tối đa 12 giờ
const EQUIP_ROLL_INTERVAL_SEC: int = 1800 # Mỗi 30 phút 1 lượt cuộn rơi trang bị
const OFFLINE_STAGE_STEP_SEC: int = 300 # Mỗi 5 phút offline mô phỏng tối đa 1 ải tự vượt
const MAX_OFFLINE_AUTO_STAGES: int = 10

var debug_time_offset_sec: int = 0
var _offline_checked_this_session: bool = false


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


func set_auto_advance_enabled(enabled: bool) -> Dictionary:
	if enabled and not GameState.is_feature_unlocked("auto_advance"):
		return {"ok": false, "message": GameState.get_feature_lock_hint("auto_advance")}
	GameState.auto_advance_enabled = enabled
	GameState.campaign_progress_changed.emit()
	SaveManager.save_game()
	return {
		"ok": true,
		"message": "Đã BẬT Tự Đánh & Tự Vượt Ải!" if enabled else "Đã TẮT Tự Vượt Ải.",
	}


func try_auto_advance_once(save_now: bool = true) -> Dictionary:
	if not GameState.auto_advance_enabled or not GameState.is_feature_unlocked("auto_advance"):
		return {"advanced": false, "reason": "disabled"}
	var total_stages: int = GameState.get_total_stages()
	if GameState.highest_stage_id >= total_stages:
		return {"advanced": false, "reason": "max_stage"}
	var next_id: int = GameState.highest_stage_id + 1
	var st_def: StageDefinition = GameState.get_stage_definition(next_id)
	if st_def == null:
		return {"advanced": false, "reason": "invalid_stage"}

	var p_units: Array[BattleUnit] = BattleEngine.build_player_units_from_state()
	var e_units: Array[BattleUnit] = BattleEngine.build_enemy_units_from_stage(st_def)
	if p_units.is_empty() or e_units.is_empty():
		return {"advanced": false, "reason": "empty_units"}

	var engine: BattleEngine = BattleEngine.new()
	var res: Dictionary = engine.run_battle(p_units, e_units, next_id * 7919 + GameState.get_formation_power())
	if int(res.get("winner_team", 1)) != 0:
		return {"advanced": false, "reason": "need_more_power", "target_stage": next_id, "stage_code": st_def.code}

	var reward: Dictionary = GameState.record_campaign_victory(next_id)
	if not save_now:
		# record_campaign_victory đã tự save; giữ đồng nhất
		pass
	var out: Dictionary = {
		"advanced": true,
		"stage_id": next_id,
		"stage_code": st_def.code,
		"stage_name": st_def.name,
		"gold": int(reward.get("gold", 0)),
		"exp_stone": int(reward.get("exp_stone", 0)),
		"gems": int(reward.get("gems", 0)),
		"tickets": int(reward.get("tickets", 0)),
	}
	auto_advance_progressed.emit(out)
	return out


func process_offline_progress(force: bool = false) -> Dictionary:
	if _offline_checked_this_session and not force:
		return GameState.pending_offline_report
	_offline_checked_this_session = true

	var elapsed_sec: int = get_elapsed_seconds()
	if elapsed_sec < OFFLINE_STAGE_STEP_SEC:
		return {}

	var start_stage: int = GameState.highest_stage_id
	var stages_cleared: Array[String] = []
	var bonus_gold: int = 0
	var bonus_exp: int = 0
	var bonus_gems: int = 0
	var bonus_tickets: int = 0

	if GameState.auto_advance_enabled and GameState.is_feature_unlocked("auto_advance"):
		var max_steps: int = mini(MAX_OFFLINE_AUTO_STAGES, int(floor(float(elapsed_sec) / float(OFFLINE_STAGE_STEP_SEC))))
		for _i: int in range(max_steps):
			var step_res: Dictionary = try_auto_advance_once(false)
			if not bool(step_res.get("advanced", false)):
				break
			stages_cleared.append(str(step_res.get("stage_code", "")))
			bonus_gold += int(step_res.get("gold", 0))
			bonus_exp += int(step_res.get("exp_stone", 0))
			bonus_gems += int(step_res.get("gems", 0))
			bonus_tickets += int(step_res.get("tickets", 0))

	if stages_cleared.is_empty() and elapsed_sec < 1800:
		return {}

	var idle_prev: Dictionary = preview_rewards()
	var report: Dictionary = {
		"elapsed_sec": elapsed_sec,
		"start_stage": start_stage,
		"end_stage": GameState.highest_stage_id,
		"stages_cleared": stages_cleared,
		"bonus_gold": bonus_gold,
		"bonus_exp": bonus_exp,
		"bonus_gems": bonus_gems,
		"bonus_tickets": bonus_tickets,
		"idle_gold": int(idle_prev.get("gold", 0)),
		"idle_exp": int(idle_prev.get("exp_stone", 0)),
		"idle_equip_rolls": int(idle_prev.get("equip_rolls", 0)),
	}
	GameState.pending_offline_report = report
	return report
