class_name BattleDirector
extends RefCounted

## Đạo diễn diễn hoạt trận đấu (chỉ đọc luồng BattleEvent từ BattleEngine, không thay đổi logic/kết quả trận).
## Gom các sự kiện từ một UNIT_ACTION hoặc SUMMONER_SKILL đến trước UNIT_ACTION/ROUND_START/SUMMONER_SKILL/BATTLE_END
## kế tiếp thành MỘT chuỗi diễn (ActionGroup) để AoE đánh đồng thời và đồng bộ va chạm chính xác.


class ActionGroup extends RefCounted:
	enum Kind {
		BATTLE_START,
		ROUND_START,
		UNIT_TURN,
		SUMMONER_TURN,
		BATTLE_END,
	}

	var kind: Kind = Kind.BATTLE_START
	var lead_event: BattleEvent = null
	var damage_events: Array[BattleEvent] = []
	var heal_events: Array[BattleEvent] = []
	var status_events: Array[BattleEvent] = []
	var action_die_events: Array[BattleEvent] = []
	var burn_events: Array[BattleEvent] = []
	var burn_die_events: Array[BattleEvent] = []
	var expire_events: Array[BattleEvent] = []
	var target_ids: Array[String] = []


	func add_target_unique(tid: String) -> void:
		if not tid.is_empty() and not target_ids.has(tid):
			target_ids.append(tid)


	func is_stun_skip() -> bool:
		if kind != Kind.UNIT_TURN or lead_event == null:
			return false
		return (
			not lead_event.is_skill
			and lead_event.target_id.is_empty()
			and damage_events.is_empty()
			and heal_events.is_empty()
		)


	func has_crit_damage() -> bool:
		for ev: BattleEvent in damage_events:
			if ev.is_crit:
				return true
		return false


	func get_primary_target_id() -> String:
		if lead_event != null and not lead_event.target_id.is_empty():
			return lead_event.target_id
		if not damage_events.is_empty():
			return damage_events[0].target_id
		if not heal_events.is_empty():
			return heal_events[0].target_id
		if not target_ids.is_empty():
			return target_ids[0]
		return ""


	func collect_logs() -> Array[String]:
		var logs: Array[String] = []
		if lead_event != null and not lead_event.log_text.is_empty():
			logs.append(lead_event.log_text)
		for ev: BattleEvent in damage_events:
			if not ev.log_text.is_empty():
				logs.append(ev.log_text)
		for ev: BattleEvent in heal_events:
			if not ev.log_text.is_empty():
				logs.append(ev.log_text)
		for ev: BattleEvent in action_die_events:
			if not ev.log_text.is_empty():
				logs.append(ev.log_text)
		return logs


static func build_groups(events: Array) -> Array[ActionGroup]:
	var groups: Array[ActionGroup] = []
	var current: ActionGroup = null

	for raw_ev: Variant in events:
		var ev: BattleEvent = raw_ev as BattleEvent
		if ev == null:
			continue

		match ev.type:
			BattleEvent.Type.BATTLE_START:
				current = null
				var g_start: ActionGroup = ActionGroup.new()
				g_start.kind = ActionGroup.Kind.BATTLE_START
				g_start.lead_event = ev
				groups.append(g_start)

			BattleEvent.Type.ROUND_START:
				current = null
				var g_round: ActionGroup = ActionGroup.new()
				g_round.kind = ActionGroup.Kind.ROUND_START
				g_round.lead_event = ev
				groups.append(g_round)

			BattleEvent.Type.UNIT_ACTION:
				current = ActionGroup.new()
				current.kind = ActionGroup.Kind.UNIT_TURN
				current.lead_event = ev
				if not ev.target_id.is_empty():
					current.add_target_unique(ev.target_id)
				groups.append(current)

			BattleEvent.Type.SUMMONER_SKILL:
				current = ActionGroup.new()
				current.kind = ActionGroup.Kind.SUMMONER_TURN
				current.lead_event = ev
				groups.append(current)

			BattleEvent.Type.BATTLE_END:
				current = null
				var g_end: ActionGroup = ActionGroup.new()
				g_end.kind = ActionGroup.Kind.BATTLE_END
				g_end.lead_event = ev
				groups.append(g_end)

			BattleEvent.Type.DAMAGE:
				if current != null:
					current.damage_events.append(ev)
					current.add_target_unique(ev.target_id)

			BattleEvent.Type.HEAL:
				if current != null:
					current.heal_events.append(ev)
					current.add_target_unique(ev.target_id)

			BattleEvent.Type.STATUS_APPLY:
				if current != null:
					current.status_events.append(ev)
					if current.damage_events.is_empty() and current.heal_events.is_empty():
						current.add_target_unique(ev.target_id)

			BattleEvent.Type.STATUS_EXPIRE:
				if current != null:
					current.expire_events.append(ev)

			BattleEvent.Type.BURN_TICK:
				if current != null:
					current.burn_events.append(ev)

			BattleEvent.Type.UNIT_DIE:
				if current != null:
					if not current.burn_events.is_empty() and current.burn_events[current.burn_events.size() - 1].target_id == ev.target_id:
						current.burn_die_events.append(ev)
					else:
						current.action_die_events.append(ev)

	return groups
