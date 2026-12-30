class_name UpgradeSystem
extends RefCounted


static func can_level_up(hero_id: String) -> Dictionary:
	var inst: HeroInstance = GameState.get_hero_instance(hero_id)
	if inst == null:
		return {"ok": false, "reason": "Chưa sở hữu tướng này.", "gold_cost": 0, "exp_cost": 0}
	if inst.level >= inst.get_max_level():
		return {
			"ok": false,
			"reason": "Đã đạt cấp tối đa (%d) cho %d★. Hãy Nâng Sao!" % [inst.get_max_level(), inst.star],
			"gold_cost": 0,
			"exp_cost": 0,
		}
	var gold_cost: int = StatCalculator.level_up_gold_cost(inst.level)
	var exp_cost: int = StatCalculator.level_up_exp_cost(inst.level)
	if GameState.gold < gold_cost:
		return {"ok": false, "reason": "Thiếu Vàng (cần %d)." % gold_cost, "shortage": "gold", "gold_cost": gold_cost, "exp_cost": exp_cost}
	if GameState.exp_stone < exp_cost:
		return {"ok": false, "reason": "Thiếu Đá EXP (cần %d)." % exp_cost, "shortage": "exp", "gold_cost": gold_cost, "exp_cost": exp_cost}
	return {"ok": true, "reason": "", "shortage": "", "gold_cost": gold_cost, "exp_cost": exp_cost}


static func level_up_hero(hero_id: String, times: int = 1) -> Dictionary:
	var inst: HeroInstance = GameState.get_hero_instance(hero_id)
	if inst == null:
		return {"ok": false, "levels_gained": 0, "message": "Chưa sở hữu tướng này."}

	var gained: int = 0
	var last_reason: String = ""
	for _i: int in range(maxi(1, times)):
		var check: Dictionary = can_level_up(hero_id)
		if not bool(check["ok"]):
			last_reason = str(check["reason"])
			break
		GameState.gold -= int(check["gold_cost"])
		GameState.exp_stone -= int(check["exp_cost"])
		inst.level += 1
		gained += 1

	if gained > 0:
		QuestSystem.record_event("q_upgrade", 1)
		GameState.resources_changed.emit()
		GameState.heroes_changed.emit()
		SaveManager.save_game()
		return {
			"ok": true,
			"levels_gained": gained,
			"message": "Đã tăng +%d cấp (hiện Lv.%d)!" % [gained, inst.level],
		}

	return {"ok": false, "levels_gained": 0, "message": last_reason}


static func star_up_gold_cost(current_star: int) -> int:
	if GameState.evolve_rules.has(current_star):
		var rule: Dictionary = GameState.evolve_rules[current_star] as Dictionary
		return int(rule.get("gold_cost", 500 * maxi(1, current_star)))
	return 500 * maxi(1, current_star)


static func star_up_dupe_cost(current_star: int) -> int:
	if GameState.evolve_rules.has(current_star):
		var rule: Dictionary = GameState.evolve_rules[current_star] as Dictionary
		return int(rule.get("dupe_cost", StatCalculator.star_up_dupe_cost(current_star)))
	return StatCalculator.star_up_dupe_cost(current_star)


static func can_star_up(hero_id: String) -> Dictionary:
	var inst: HeroInstance = GameState.get_hero_instance(hero_id)
	if inst == null:
		return {"ok": false, "reason": "Chưa sở hữu tướng này.", "dupe_cost": 0, "gold_cost": 0}
	if inst.star >= HeroInstance.MAX_STAR:
		return {"ok": false, "reason": "Đã đạt tối đa 6★!", "dupe_cost": 0, "gold_cost": 0}

	var dupe_cost: int = star_up_dupe_cost(inst.star)
	var gold_cost: int = star_up_gold_cost(inst.star)
	if inst.dupes < dupe_cost:
		return {
			"ok": false,
			"reason": "Cần %d bản sao trùng (đang có %d)." % [dupe_cost, inst.dupes],
			"shortage": "dupes",
			"dupe_cost": dupe_cost,
			"gold_cost": gold_cost,
		}
	if GameState.gold < gold_cost:
		return {
			"ok": false,
			"reason": "Thiếu Vàng (cần %d)." % gold_cost,
			"shortage": "gold",
			"dupe_cost": dupe_cost,
			"gold_cost": gold_cost,
		}
	return {"ok": true, "reason": "", "shortage": "", "dupe_cost": dupe_cost, "gold_cost": gold_cost}


static func star_up_hero(hero_id: String) -> Dictionary:
	var check: Dictionary = can_star_up(hero_id)
	if not bool(check["ok"]):
		return {"ok": false, "message": str(check["reason"])}

	var inst: HeroInstance = GameState.get_hero_instance(hero_id)
	inst.dupes -= int(check["dupe_cost"])
	GameState.gold -= int(check["gold_cost"])
	inst.star += 1

	QuestSystem.record_event("q_upgrade", 1)
	GameState.resources_changed.emit()
	GameState.heroes_changed.emit()
	SaveManager.save_game()
	return {
		"ok": true,
		"message": "Nâng sao thành công lên %d★! Cấp tối đa mới: Lv.%d." % [inst.star, inst.get_max_level()],
	}


static func equip_item(hero_id: String, item_uid: String, save_now: bool = true) -> Dictionary:
	var inst: HeroInstance = GameState.get_hero_instance(hero_id)
	if inst == null:
		return {"ok": false, "message": "Chưa sở hữu tướng."}
	if not GameState.equipments.has(item_uid):
		return {"ok": false, "message": "Trang bị không tồn tại."}

	var item: EquipmentInstance = GameState.equipments[item_uid] as EquipmentInstance
	if item == null:
		return {"ok": false, "message": "Trang bị không hợp lệ."}

	# Gỡ món hiện tại ở ô đó của tướng này (nếu có)
	var prev_uid: String = inst.get_equipped_uid(item.slot)
	if not prev_uid.is_empty() and GameState.equipments.has(prev_uid):
		var prev_item: EquipmentInstance = GameState.equipments[prev_uid] as EquipmentInstance
		if prev_item != null:
			prev_item.equipped_hero_id = ""

	# Nếu món mới đang mặc trên tướng khác -> gỡ khỏi tướng kia
	if not item.equipped_hero_id.is_empty() and item.equipped_hero_id != hero_id:
		var other_hero: HeroInstance = GameState.get_hero_instance(item.equipped_hero_id)
		if other_hero != null and other_hero.get_equipped_uid(item.slot) == item.uid:
			other_hero.set_equipped_uid(item.slot, "")

	inst.set_equipped_uid(item.slot, item.uid)
	item.equipped_hero_id = hero_id

	GameState.heroes_changed.emit()
	GameState.inventory_changed.emit()
	if save_now:
		SaveManager.save_game()
	return {"ok": true, "message": "Đã lắp %s!" % item.name}


static func unequip_slot(hero_id: String, slot: GameEnums.EquipSlot) -> Dictionary:
	var inst: HeroInstance = GameState.get_hero_instance(hero_id)
	if inst == null:
		return {"ok": false, "message": "Chưa sở hữu tướng."}
	var prev_uid: String = inst.get_equipped_uid(slot)
	if prev_uid.is_empty():
		return {"ok": false, "message": "Ô trang bị đang trống."}

	if GameState.equipments.has(prev_uid):
		var prev_item: EquipmentInstance = GameState.equipments[prev_uid] as EquipmentInstance
		if prev_item != null:
			prev_item.equipped_hero_id = ""
	inst.set_equipped_uid(slot, "")

	GameState.heroes_changed.emit()
	GameState.inventory_changed.emit()
	SaveManager.save_game()
	return {"ok": true, "message": "Đã gỡ trang bị ô %s." % GameEnums.slot_to_vi(slot)}


static func auto_equip_best(hero_id: String) -> Dictionary:
	var inst: HeroInstance = GameState.get_hero_instance(hero_id)
	if inst == null:
		return {"ok": false, "changed": 0, "message": "Chưa sở hữu tướng."}

	var changed: int = 0
	var all_slots: Array[GameEnums.EquipSlot] = [
		GameEnums.EquipSlot.WEAPON,
		GameEnums.EquipSlot.ARMOR,
		GameEnums.EquipSlot.HELM,
		GameEnums.EquipSlot.BOOTS,
	]
	for slot: GameEnums.EquipSlot in all_slots:
		var current_uid: String = inst.get_equipped_uid(slot)
		var current_score: int = -1
		if not current_uid.is_empty() and GameState.equipments.has(current_uid):
			var cur_eq: EquipmentInstance = GameState.equipments[current_uid] as EquipmentInstance
			if cur_eq != null:
				current_score = EquipmentDefinition.compute_item_score(cur_eq)

		var best_item: EquipmentInstance = null
		var best_score: int = current_score
		for eq: EquipmentInstance in GameState.get_unequipped_for_slot(slot):
			var sc: int = EquipmentDefinition.compute_item_score(eq)
			if sc > best_score:
				best_score = sc
				best_item = eq

		if best_item != null:
			equip_item(hero_id, best_item.uid, false)
			changed += 1

	if changed > 0:
		SaveManager.save_game()
		return {"ok": true, "changed": changed, "message": "Đã lắp nhanh %d trang bị tốt hơn!" % changed}
	return {"ok": false, "changed": 0, "message": "Không có trang bị chưa mặc nào mạnh hơn hiện tại."}


static func toggle_equipment_lock(item_uid: String) -> Dictionary:
	if not GameState.equipments.has(item_uid):
		return {"ok": false, "locked": false, "message": "Trang bị không tồn tại."}
	var item: EquipmentInstance = GameState.equipments[item_uid] as EquipmentInstance
	if item == null:
		return {"ok": false, "locked": false, "message": "Trang bị không hợp lệ."}
	item.locked = not item.locked
	GameState.inventory_changed.emit()
	SaveManager.save_game()
	return {
		"ok": true,
		"locked": item.locked,
		"message": "Đã khóa %s." % item.name if item.locked else "Đã mở khóa %s." % item.name,
	}


static func sell_equipment(item_uid: String) -> Dictionary:
	if not GameState.equipments.has(item_uid):
		return {"ok": false, "gold": 0, "message": "Trang bị không tồn tại."}
	var item: EquipmentInstance = GameState.equipments[item_uid] as EquipmentInstance
	if item == null:
		return {"ok": false, "gold": 0, "message": "Trang bị không hợp lệ."}
	if item.locked:
		return {"ok": false, "gold": 0, "message": "Trang bị đang bị khóa! Hãy mở khóa trước khi bán."}
	if not item.equipped_hero_id.is_empty():
		return {"ok": false, "gold": 0, "message": "Hãy gỡ trang bị khỏi tướng trước khi bán."}

	var def: EquipmentDefinition = GameState.get_equipment_definition(item.template_id)
	var price: int = def.sell_gold if def != null else 100
	var item_name: String = item.name

	GameState.equipments.erase(item_uid)
	GameState.add_resources(price, 0, 0, 0)
	GameState.inventory_changed.emit()
	SaveManager.save_game()
	return {"ok": true, "gold": price, "message": "Đã bán %s nhận +%d Vàng." % [item_name, price]}


static func bulk_sell_unequipped_by_rarity(max_rarity: GameEnums.Rarity) -> Dictionary:
	var to_sell: Array[String] = []
	var total_gold: int = 0
	for uid_v: Variant in GameState.equipments.keys():
		var uid: String = str(uid_v)
		var item: EquipmentInstance = GameState.equipments[uid] as EquipmentInstance
		if item == null or item.locked or not item.equipped_hero_id.is_empty():
			continue
		if int(item.rarity) <= int(max_rarity):
			to_sell.append(uid)
			var def: EquipmentDefinition = GameState.get_equipment_definition(item.template_id)
			total_gold += def.sell_gold if def != null else 100
	if to_sell.is_empty():
		return {"ok": false, "count": 0, "gold": 0, "message": "Không có trang bị bậc %s trở xuống chưa mặc & chưa khóa." % GameEnums.rarity_to_string(max_rarity)}
	for uid: String in to_sell:
		GameState.equipments.erase(uid)
	GameState.add_resources(total_gold, 0, 0, 0)
	GameState.inventory_changed.emit()
	SaveManager.save_game()
	return {
		"ok": true,
		"count": to_sell.size(),
		"gold": total_gold,
		"message": "Đã bán nhanh %d trang bị nhận +%d Vàng!" % [to_sell.size(), total_gold],
	}


# === GIAI ĐOẠN 4: CƯỜNG HÓA TRANG BỊ (+0 -> +15) ===

static func enhance_gold_cost(item: EquipmentInstance) -> int:
	if item == null or item.enhance_level >= EquipmentInstance.MAX_ENHANCE_LEVEL:
		return 0
	var next_lv: int = item.enhance_level + 1
	var base: float = 600.0
	match item.rarity:
		GameEnums.Rarity.SR:
			base = 1200.0
		GameEnums.Rarity.SSR:
			base = 2500.0
		_:
			base = 600.0
	return int(round(base * pow(float(next_lv), 1.5)))


static func total_enhance_gold_spent(item: EquipmentInstance) -> int:
	if item == null or item.enhance_level <= 0:
		return 0
	var base: float = 600.0
	match item.rarity:
		GameEnums.Rarity.SR:
			base = 1200.0
		GameEnums.Rarity.SSR:
			base = 2500.0
		_:
			base = 600.0
	var sum_g: int = 0
	for lv: int in range(1, item.enhance_level + 1):
		sum_g += int(round(base * pow(float(lv), 1.5)))
	return sum_g


static func can_enhance_equipment(item_uid: String) -> Dictionary:
	if not GameState.is_feature_unlocked("enhance"):
		return {"ok": false, "reason": GameState.get_feature_lock_hint("enhance"), "gold_cost": 0}
	if not GameState.equipments.has(item_uid):
		return {"ok": false, "reason": "Trang bị không tồn tại.", "gold_cost": 0}
	var item: EquipmentInstance = GameState.equipments[item_uid] as EquipmentInstance
	if item == null:
		return {"ok": false, "reason": "Trang bị không hợp lệ.", "gold_cost": 0}
	if item.enhance_level >= EquipmentInstance.MAX_ENHANCE_LEVEL:
		return {"ok": false, "reason": "Trang bị đã đạt cường hóa tối đa +%d!" % EquipmentInstance.MAX_ENHANCE_LEVEL, "gold_cost": 0}
	var cost: int = enhance_gold_cost(item)
	if GameState.gold < cost:
		return {"ok": false, "reason": "Thiếu Vàng (cần %s)." % UiFormat.compact_number(cost), "shortage": "gold", "gold_cost": cost}
	return {"ok": true, "reason": "", "shortage": "", "gold_cost": cost}


static func enhance_equipment(item_uid: String, times: int = 1) -> Dictionary:
	var gained: int = 0
	var total_cost: int = 0
	var last_reason: String = ""
	for _i: int in range(maxi(1, times)):
		var chk: Dictionary = can_enhance_equipment(item_uid)
		if not bool(chk["ok"]):
			last_reason = str(chk["reason"])
			break
		var cost: int = int(chk["gold_cost"])
		var item: EquipmentInstance = GameState.equipments[item_uid] as EquipmentInstance
		GameState.gold -= cost
		item.enhance_level += 1
		total_cost += cost
		gained += 1

	if gained > 0:
		var item_after: EquipmentInstance = GameState.equipments[item_uid] as EquipmentInstance
		QuestSystem.record_event("q_upgrade", 1)
		GameState.resources_changed.emit()
		GameState.inventory_changed.emit()
		if not item_after.equipped_hero_id.is_empty():
			GameState.heroes_changed.emit()
		SaveManager.save_game()
		return {
			"ok": true,
			"gained": gained,
			"gold_spent": total_cost,
			"message": "Cường hóa thành công %s (-%s Vàng)!" % [item_after.get_display_name(), UiFormat.compact_number(total_cost)],
		}
	return {"ok": false, "gained": 0, "gold_spent": 0, "message": last_reason}


# === GIAI ĐOẠN 4: HỢP THÀNH TRANG BỊ (3 cùng bậc & ô -> 1 bậc cao hơn) ===

static func fusion_gold_cost(source_rarity: GameEnums.Rarity) -> int:
	if source_rarity == GameEnums.Rarity.R:
		return 15000
	if source_rarity == GameEnums.Rarity.SR:
		return 80000
	return 0


static func get_fusion_candidates(source_rarity: GameEnums.Rarity, slot: GameEnums.EquipSlot) -> Array[EquipmentInstance]:
	var list: Array[EquipmentInstance] = []
	for eq: EquipmentInstance in GameState.get_all_equipments():
		if eq.rarity == source_rarity and eq.slot == slot and eq.equipped_hero_id.is_empty() and not eq.locked:
			list.append(eq)
	# Ưu tiên tiêu thụ món cường hóa thấp trước
	list.sort_custom(func(a: EquipmentInstance, b: EquipmentInstance) -> bool:
		if a.enhance_level != b.enhance_level:
			return a.enhance_level < b.enhance_level
		return EquipmentDefinition.compute_item_score(a) < EquipmentDefinition.compute_item_score(b)
	)
	return list


static func can_fuse_equipment(source_rarity: GameEnums.Rarity, slot: GameEnums.EquipSlot) -> Dictionary:
	if not GameState.is_feature_unlocked("fusion"):
		return {"ok": false, "reason": GameState.get_feature_lock_hint("fusion"), "gold_cost": 0, "count": 0}
	if source_rarity != GameEnums.Rarity.R and source_rarity != GameEnums.Rarity.SR:
		return {"ok": false, "reason": "Chỉ hỗ trợ hợp thành từ R → SR và SR → SSR.", "gold_cost": 0, "count": 0}
	var cands: Array[EquipmentInstance] = get_fusion_candidates(source_rarity, slot)
	var cost: int = fusion_gold_cost(source_rarity)
	if cands.size() < 3:
		return {"ok": false, "reason": "Cần 3 món %s [%s] chưa mặc & chưa khóa (đang có %d)." % [GameEnums.rarity_to_string(source_rarity), GameEnums.slot_to_vi(slot), cands.size()], "gold_cost": cost, "count": cands.size()}
	if GameState.gold < cost:
		return {"ok": false, "reason": "Thiếu Vàng (cần %s)." % UiFormat.compact_number(cost), "shortage": "gold", "gold_cost": cost, "count": cands.size()}
	return {"ok": true, "reason": "", "gold_cost": cost, "count": cands.size()}


static func fuse_equipment(source_rarity: GameEnums.Rarity, slot: GameEnums.EquipSlot) -> Dictionary:
	var chk: Dictionary = can_fuse_equipment(source_rarity, slot)
	if not bool(chk["ok"]):
		return {"ok": false, "item": null, "refund_gold": 0, "message": str(chk["reason"])}

	var target_rarity: GameEnums.Rarity = GameEnums.Rarity.SR if source_rarity == GameEnums.Rarity.R else GameEnums.Rarity.SSR
	var target_pool: Array[String] = []
	for tid: String in GameState.equip_order:
		var def: EquipmentDefinition = GameState.get_equipment_definition(tid)
		if def != null and def.rarity == target_rarity and def.slot == slot:
			target_pool.append(tid)
	if target_pool.is_empty():
		return {"ok": false, "item": null, "refund_gold": 0, "message": "Không có mẫu trang bị đích để hợp thành."}

	var cands: Array[EquipmentInstance] = get_fusion_candidates(source_rarity, slot)
	var cost: int = int(chk["gold_cost"])
	var refund_gold: int = 0
	for i: int in range(3):
		var fodder: EquipmentInstance = cands[i]
		refund_gold += int(round(float(total_enhance_gold_spent(fodder)) * 0.80))
		GameState.equipments.erase(fodder.uid)

	GameState.gold = maxi(0, GameState.gold - cost + refund_gold)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.randomize()
	var picked_tid: String = target_pool[rng.randi_range(0, target_pool.size() - 1)]
	var new_item: EquipmentInstance = GameState.create_and_add_equipment(picked_tid, false)

	GameState.resources_changed.emit()
	GameState.inventory_changed.emit()
	SaveManager.save_game()
	var ref_txt: String = " (hoàn +%s Vàng cường hóa)" % UiFormat.compact_number(refund_gold) if refund_gold > 0 else ""
	return {
		"ok": true,
		"item": new_item,
		"refund_gold": refund_gold,
		"message": "Hợp thành thành công: %s (%s)!%s" % [
			new_item.name if new_item != null else "Trang bị mới",
			GameEnums.rarity_to_string(target_rarity),
			ref_txt,
		],
	}


# === GIAI ĐOẠN 4: NÂNG CẤP KỸ NĂNG TƯỚNG (Lv.1 -> Lv.5) ===

static func skill_upgrade_cost(current_skill_level: int) -> Dictionary:
	match current_skill_level:
		1:
			return {"gold": 25000, "exp": 12000, "shards": 0}
		2:
			return {"gold": 75000, "exp": 35000, "shards": 0}
		3:
			return {"gold": 200000, "exp": 90000, "shards": 30}
		4:
			return {"gold": 500000, "exp": 220000, "shards": 80}
		_:
			return {"gold": 0, "exp": 0, "shards": 0}


static func can_upgrade_hero_skill(hero_id: String) -> Dictionary:
	if not GameState.is_feature_unlocked("skill_upgrade"):
		return {"ok": false, "reason": GameState.get_feature_lock_hint("skill_upgrade"), "gold": 0, "exp": 0, "shards": 0}
	var inst: HeroInstance = GameState.get_hero_instance(hero_id)
	if inst == null:
		return {"ok": false, "reason": "Chưa sở hữu tướng này.", "gold": 0, "exp": 0, "shards": 0}
	if inst.skill_level >= HeroInstance.MAX_SKILL_LEVEL:
		return {"ok": false, "reason": "Tuyệt kỹ đã đạt cấp tối đa Lv.%d!" % HeroInstance.MAX_SKILL_LEVEL, "gold": 0, "exp": 0, "shards": 0}
	var cost: Dictionary = skill_upgrade_cost(inst.skill_level)
	var g: int = int(cost["gold"])
	var e: int = int(cost["exp"])
	var sh: int = int(cost["shards"])
	if GameState.gold < g:
		return {"ok": false, "reason": "Thiếu Vàng (cần %s)." % UiFormat.compact_number(g), "shortage": "gold", "gold": g, "exp": e, "shards": sh}
	if GameState.exp_stone < e:
		return {"ok": false, "reason": "Thiếu Đá EXP (cần %s)." % UiFormat.compact_number(e), "shortage": "exp", "gold": g, "exp": e, "shards": sh}
	if GameState.hero_shards < sh:
		return {"ok": false, "reason": "Thiếu Mảnh Linh Tướng (cần %d, đang có %d)." % [sh, GameState.hero_shards], "shortage": "shards", "gold": g, "exp": e, "shards": sh}
	return {"ok": true, "reason": "", "shortage": "", "gold": g, "exp": e, "shards": sh}


static func upgrade_hero_skill(hero_id: String) -> Dictionary:
	var chk: Dictionary = can_upgrade_hero_skill(hero_id)
	if not bool(chk["ok"]):
		return {"ok": false, "message": str(chk["reason"])}
	var inst: HeroInstance = GameState.get_hero_instance(hero_id)
	GameState.gold -= int(chk["gold"])
	GameState.exp_stone -= int(chk["exp"])
	GameState.hero_shards -= int(chk["shards"])
	inst.skill_level += 1
	QuestSystem.record_event("q_upgrade", 1)
	GameState.resources_changed.emit()
	GameState.heroes_changed.emit()
	SaveManager.save_game()
	return {
		"ok": true,
		"skill_level": inst.skill_level,
		"message": "Nâng Tuyệt Kỹ lên Lv.%d! (+%d%% hiệu lực tuyệt kỹ)" % [inst.skill_level, (inst.skill_level - 1) * 10],
	}
