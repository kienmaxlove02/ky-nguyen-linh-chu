class_name GachaSystem
extends RefCounted


static func get_config() -> Dictionary:
	return GameState.gacha_config


static func get_pity_limit() -> int:
	return maxi(1, int(GameState.gacha_config.get("pity_ssr_limit", 60)))


static func get_single_gem_cost() -> int:
	return int(GameState.gacha_config.get("single_gem_cost", 200))


static func get_ten_gem_cost() -> int:
	return int(GameState.gacha_config.get("ten_gem_cost", 1800))


static func get_rates_display() -> Dictionary:
	var raw_rates: Variant = GameState.gacha_config.get("rates", {})
	var rates: Dictionary = raw_rates if raw_rates is Dictionary else {}
	return {
		"R": float(rates.get("R", 0.75)),
		"SR": float(rates.get("SR", 0.21)),
		"SSR": float(rates.get("SSR", 0.04)),
	}


static func can_pull(count: int, use_tickets: bool) -> Dictionary:
	var pulls: int = 10 if count >= 10 else 1
	if use_tickets:
		var need_t: int = pulls
		if GameState.summon_tickets < need_t:
			return {"ok": false, "reason": "Cần %d Vé Triệu Hồi (đang có %d)." % [need_t, GameState.summon_tickets]}
		return {"ok": true, "cost_type": "TICKET", "cost": need_t}
	var need_g: int = get_ten_gem_cost() if pulls == 10 else get_single_gem_cost()
	if GameState.gems < need_g:
		return {"ok": false, "reason": "Cần %d Ngọc Linh (đang có %d)." % [need_g, GameState.gems]}
	return {"ok": true, "cost_type": "GEM", "cost": need_g}


static func perform_summon(count: int, prefer_tickets: bool = true) -> Dictionary:
	var pulls: int = 10 if count >= 10 else 1
	if GameState.hero_order.is_empty():
		return {"ok": false, "message": "Dữ liệu tướng chưa sẵn sàng.", "results": []}
	var paid_with: String = ""
	var cost_amount: int = 0

	if prefer_tickets and GameState.summon_tickets >= pulls:
		GameState.summon_tickets -= pulls
		paid_with = "Vé Triệu Hồi"
		cost_amount = pulls
	else:
		var gem_cost: int = get_ten_gem_cost() if pulls == 10 else get_single_gem_cost()
		if GameState.gems < gem_cost:
			return {
				"ok": false,
				"message": "Không đủ tài nguyên! Cần %d Vé hoặc %d Ngọc Linh." % [pulls, gem_cost],
				"results": [],
			}
		GameState.gems -= gem_cost
		paid_with = "Ngọc Linh"
		cost_amount = gem_cost

	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.randomize()

	var rates: Dictionary = get_rates_display()
	var ssr_rate: float = float(rates["SSR"])
	var sr_rate: float = float(rates["SR"])
	var pity_limit: int = get_pity_limit()

	var pools: Dictionary = _build_rarity_pools()
	var results: Array[Dictionary] = []
	var has_sr_or_higher: bool = false

	for i: int in range(pulls):
		GameState.pity_counter += 1
		var rarity: GameEnums.Rarity = GameEnums.Rarity.R
		var triggered_pity: bool = false

		if GameState.pity_counter >= pity_limit:
			rarity = GameEnums.Rarity.SSR
			triggered_pity = true
		else:
			var roll: float = rng.randf()
			if roll < ssr_rate:
				rarity = GameEnums.Rarity.SSR
			elif roll < ssr_rate + sr_rate:
				rarity = GameEnums.Rarity.SR
			else:
				rarity = GameEnums.Rarity.R

		# Đảm bảo lượt thứ 10 trong quay x10 ít nhất là SR trở lên
		if pulls == 10 and i == 9 and not has_sr_or_higher and rarity == GameEnums.Rarity.R:
			rarity = GameEnums.Rarity.SR

		if rarity == GameEnums.Rarity.SSR:
			GameState.pity_counter = 0
			has_sr_or_higher = true
		elif rarity == GameEnums.Rarity.SR:
			has_sr_or_higher = true

		var picked_id: String = _pick_from_pool(pools, rarity, rng)
		var add_res: Dictionary = GameState.add_or_dupe_hero(picked_id, false)
		var hdef: HeroDefinition = GameState.get_hero_definition(picked_id)
		GameState.record_summon_history(picked_id, rarity, not bool(add_res["is_new"]), GameState.pity_counter)
		results.append({
			"hero_id": picked_id,
			"name": hdef.name if hdef != null else picked_id,
			"rarity": rarity,
			"element": hdef.element if hdef != null else GameEnums.Element.FIRE,
			"hero_class": hdef.hero_class if hdef != null else GameEnums.HeroClass.WARRIOR,
			"is_new": bool(add_res["is_new"]),
			"converted_shards": int(add_res.get("converted_shards", 0)),
			"triggered_pity": triggered_pity,
		})

	QuestSystem.record_event("q_summon", 1)
	GameState.resources_changed.emit()
	GameState.heroes_changed.emit()
	SaveManager.save_game()

	return {
		"ok": true,
		"paid_with": paid_with,
		"cost": cost_amount,
		"pity_counter": GameState.pity_counter,
		"pity_limit": pity_limit,
		"results": results,
		"message": "Triệu hồi %dx thành công (-%d %s)!" % [pulls, cost_amount, paid_with],
	}


static func _build_rarity_pools() -> Dictionary:
	var r_pool: Array[String] = []
	var sr_pool: Array[String] = []
	var ssr_pool: Array[String] = []
	for hid: String in GameState.hero_order:
		var def: HeroDefinition = GameState.get_hero_definition(hid)
		if def == null:
			continue
		match def.rarity:
			GameEnums.Rarity.SSR:
				ssr_pool.append(hid)
			GameEnums.Rarity.SR:
				sr_pool.append(hid)
			_:
				r_pool.append(hid)
	return {
		GameEnums.Rarity.R: r_pool,
		GameEnums.Rarity.SR: sr_pool,
		GameEnums.Rarity.SSR: ssr_pool,
	}


static func _pick_from_pool(pools: Dictionary, rarity: GameEnums.Rarity, rng: RandomNumberGenerator) -> String:
	var pool: Array = pools.get(rarity, [])
	if pool.is_empty():
		pool = GameState.hero_order
	if pool.is_empty():
		return ""
	return str(pool[rng.randi_range(0, pool.size() - 1)])
