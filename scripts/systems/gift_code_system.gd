class_name GiftCodeSystem
extends RefCounted


static func redeem_code(raw_code: String) -> Dictionary:
	var code: String = raw_code.strip_edges().to_upper()
	if code.is_empty():
		return {"ok": false, "message": "Vui lòng nhập mã phần thưởng."}

	if not GameState.gift_codes.has(code):
		return {"ok": false, "message": "Mã '%s' không tồn tại hoặc không hợp lệ." % code}

	if GameState.redeemed_codes.has(code):
		return {"ok": false, "message": "Mã '%s' đã được sử dụng trước đó!" % code}

	var entry: Dictionary = GameState.gift_codes[code] as Dictionary
	var g_gold: int = int(entry.get("gold", 0))
	var g_exp: int = int(entry.get("exp_stone", 0))
	var g_gems: int = int(entry.get("gems", 0))
	var g_tickets: int = int(entry.get("summon_tickets", 0))

	if g_gold > 0 or g_exp > 0 or g_gems > 0 or g_tickets > 0:
		GameState.add_resources(g_gold, g_exp, g_gems, g_tickets)

	var reward_parts: Array[String] = []
	if g_gold > 0:
		reward_parts.append("+%d Vàng" % g_gold)
	if g_exp > 0:
		reward_parts.append("+%d Đá EXP" % g_exp)
	if g_gems > 0:
		reward_parts.append("+%d Ngọc Linh" % g_gems)
	if g_tickets > 0:
		reward_parts.append("+%d Vé Triệu Hồi" % g_tickets)

	var raw_eqs: Variant = entry.get("equipments", [])
	if raw_eqs is Array:
		for raw_tid: Variant in raw_eqs:
			var tid: String = str(raw_tid)
			var created: EquipmentInstance = GameState.create_and_add_equipment(tid, false)
			if created != null:
				reward_parts.append("+1 %s (%s)" % [created.name, GameEnums.rarity_to_string(created.rarity)])

	var raw_dupes: Variant = entry.get("hero_dupes", {})
	var added_hero_changes: bool = false
	if raw_dupes is Dictionary:
		var dupe_dict: Dictionary = raw_dupes
		for hid_key: Variant in dupe_dict.keys():
			var hid: String = str(hid_key)
			var count: int = maxi(1, int(dupe_dict[hid_key]))
			var hdef: HeroDefinition = GameState.get_hero_definition(hid)
			if hdef == null:
				continue
			for _i: int in range(count):
				GameState.add_or_dupe_hero(hid, false)
			added_hero_changes = true
			reward_parts.append("+%d Bản sao %s" % [count, hdef.name])

	GameState.redeemed_codes.append(code)
	if added_hero_changes:
		GameState.heroes_changed.emit()
	GameState.inventory_changed.emit()
	SaveManager.save_game()

	var title_txt: String = str(entry.get("title", code))
	return {
		"ok": true,
		"message": "Nhận thành công [%s]:\n%s" % [title_txt, " | ".join(reward_parts)],
	}
