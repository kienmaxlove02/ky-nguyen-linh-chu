class_name BondSystem
extends RefCounted


static func format_bonus_dict(b: Dictionary) -> String:
	var parts: Array[String] = []
	var hp_p: float = float(b.get("hp_pct", 0.0))
	var atk_p: float = float(b.get("atk_pct", 0.0))
	var def_p: float = float(b.get("def_pct", 0.0))
	var crit_p: float = float(b.get("crit_bonus", 0.0))
	if hp_p > 0.001:
		parts.append("+%d%% HP" % int(round(hp_p * 100.0)))
	if atk_p > 0.001:
		parts.append("+%d%% ATK" % int(round(atk_p * 100.0)))
	if def_p > 0.001:
		parts.append("+%d%% DEF" % int(round(def_p * 100.0)))
	if crit_p > 0.001:
		parts.append("+%d%% CRIT" % int(round(crit_p * 100.0)))
	return ", ".join(parts)


static func get_all_bond_statuses() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for bdef: Dictionary in GameState.bond_defs:
		var raw_ids: Variant = bdef.get("hero_ids", [])
		var hids: Array[String] = []
		var owned_cnt: int = 0
		var star3_cnt: int = 0
		if raw_ids is Array:
			for r: Variant in (raw_ids as Array):
				var hid: String = str(r)
				if hid.is_empty():
					continue
				hids.append(hid)
				var inst: HeroInstance = GameState.get_hero_instance(hid)
				if inst != null:
					owned_cnt += 1
					if inst.star >= 3:
						star3_cnt += 1
		var total_cnt: int = hids.size()
		var t1_on: bool = total_cnt > 0 and owned_cnt >= total_cnt
		var t2_on: bool = total_cnt > 0 and star3_cnt >= total_cnt
		out.append({
			"id": str(bdef.get("id", "")),
			"name": str(bdef.get("name", "Duyên Tướng")),
			"description": str(bdef.get("description", "")),
			"hero_ids": hids,
			"owned_count": owned_cnt,
			"star3_count": star3_cnt,
			"total_count": total_cnt,
			"tier1_active": t1_on,
			"tier2_active": t2_on,
			"tier1_text": format_bonus_dict(bdef.get("tier1", {}) as Dictionary),
			"tier2_text": format_bonus_dict(bdef.get("tier2", {}) as Dictionary),
		})
	return out


static func get_total_summary_text() -> String:
	var b: Dictionary = GameState.compute_active_bond_bonuses()
	var active_c: int = int(b.get("active_count", 0))
	var total_c: int = GameState.bond_defs.size()
	var stat_txt: String = format_bonus_dict(b)
	if stat_txt.is_empty():
		return "Duyên kích hoạt: 0/%d (Thu thập đủ nhóm tướng để cộng chỉ số toàn đội)" % total_c
	return "Duyên kích hoạt: %d/%d  •  Toàn đội: %s" % [active_c, total_c, stat_txt]
