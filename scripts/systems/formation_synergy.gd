class_name FormationSynergy
extends RefCounted

# Preset đội hình giống game tham khảo:
# "2-3": Hàng trước 2 ô (0, 1) nhận +15% HP; Hàng sau 3 ô (2, 3, 4) nhận +10% ATK
# "3-2": Hàng trước 3 ô (0, 1, 2) nhận +15% HP; Hàng sau 2 ô (3, 4) nhận +10% ATK


static func is_front_slot(slot_index: int, preset: String) -> bool:
	if preset == "3-2":
		return slot_index < 3
	return slot_index < 2


static func get_front_slots(preset: String) -> Array[int]:
	if preset == "3-2":
		var out3: Array[int] = [0, 1, 2]
		return out3
	var out2: Array[int] = [0, 1]
	return out2


static func get_back_slots(preset: String) -> Array[int]:
	if preset == "3-2":
		var out2: Array[int] = [3, 4]
		return out2
	var out3: Array[int] = [2, 3, 4]
	return out3


static func compute_aura(hero_ids: Array[String], hero_defs_map: Dictionary) -> Dictionary:
	var elem_counts: Dictionary = {
		GameEnums.Element.FIRE: 0,
		GameEnums.Element.WIND: 0,
		GameEnums.Element.EARTH: 0,
		GameEnums.Element.WATER: 0,
	}
	var valid_count: int = 0
	for hid: String in hero_ids:
		if hid.is_empty() or not hero_defs_map.has(hid):
			continue
		var def: HeroDefinition = hero_defs_map[hid] as HeroDefinition
		if def == null:
			continue
		elem_counts[def.element] = int(elem_counts[def.element]) + 1
		valid_count += 1

	var max_same: int = 0
	var distinct_elems: int = 0
	var dominant_elem: GameEnums.Element = GameEnums.Element.FIRE
	for el: Variant in elem_counts.keys():
		var c: int = int(elem_counts[el])
		if c > 0:
			distinct_elems += 1
		if c > max_same:
			max_same = c
			dominant_elem = int(el) as GameEnums.Element

	if max_same >= 5:
		return {
			"active": true,
			"name": "Ngũ Linh Thuần %s" % GameEnums.element_to_vi(dominant_elem),
			"hp_pct": 0.18,
			"atk_pct": 0.18,
			"crit_bonus": 0.05,
			"summary": "HP +18% | ATK +18% | CRIT +5%",
		}
	if distinct_elems >= 4 and valid_count >= 4:
		return {
			"active": true,
			"name": "Tứ Nguyên Cộng Hưởng",
			"hp_pct": 0.12,
			"atk_pct": 0.12,
			"crit_bonus": 0.05,
			"summary": "HP +12% | ATK +12% | CRIT +5%",
		}
	if max_same >= 3:
		return {
			"active": true,
			"name": "Tam Linh %s" % GameEnums.element_to_vi(dominant_elem),
			"hp_pct": 0.10,
			"atk_pct": 0.10,
			"crit_bonus": 0.0,
			"summary": "HP +10% | ATK +10%",
		}
	return {
		"active": false,
		"name": "Chưa kích hoạt cộng hưởng",
		"hp_pct": 0.0,
		"atk_pct": 0.0,
		"crit_bonus": 0.0,
		"summary": "Xếp ≥3 tướng cùng hệ hoặc đủ 4 hệ để kích hoạt Aura!",
	}
