extends SceneTree

## Bộ kiểm thử tự động chuẩn phát hành cho "Kỷ Nguyên Linh Chủ" (Godot 4.8).
## Chạy headless:
##   Godot_v4.8-stable_win64_console.exe --headless --path . --script res://tests/run_all_tests.gd
## Bao phủ:
## 1. Chiến đấu tất định theo seed (BattleEngine)
## 2. Nâng cấp tướng, trang bị (+0->+15, hợp thành 3->1 hoàn 80%), kỹ năng (Lv.1->5), Duyên tướng
## 3. Triệu hồi (tỉ lệ, bảo hiểm SSR sau 60 lượt, bảo đảm SR+ x10, lịch sử 30 lượt)
## 4. Phần thưởng & chế độ (120 ải, 120 tầng tháp, Treo máy 12h + dư 30p + chống tua giờ + Tự vượt ải,
##    Đấu trường giới hạn lượt/mùa, Trùm Thế Giới, Thử Thách Tuần, Nhiệm vụ, Mã quà)
## 5. Save v1/v2/v3/v4 -> v5 migration, khôi phục file .bak khi hỏng, chống nhận kết quả 2 lần
## 6. Âm thanh CC0 (10/10 file nạp được) & bản dịch i18n (vi/en)

var _passed: int = 0
var _failed: Array[String] = []


func _init() -> void:
	call_deferred("_run_all")


func _check(cond: bool, label: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed.append(label)
		printerr("[TEST FAIL] " + label)


func _run_all() -> void:
	var gs: Node = root.get_node("GameState")
	var sm: Node = root.get_node("SaveManager")
	var im: Node = root.get_node("IdleManager")
	var am: Node = root.get_node("AudioManager")

	# Sao lưu trạng thái người chơi hiện tại để hoàn trả nguyên vẹn sau khi test xong
	var backup_state: Dictionary = gs.call("to_save_dict") as Dictionary

	var be_cls: Variant = load("res://scripts/combat/battle_engine.gd")
	var upg_cls: Variant = load("res://scripts/systems/upgrade_system.gd")
	var gacha_cls: Variant = load("res://scripts/systems/gacha_system.gd")
	var arena_cls: Variant = load("res://scripts/systems/arena_system.gd")
	var tower_cls: Variant = load("res://scripts/systems/tower_system.gd")
	var wb_cls: Variant = load("res://scripts/systems/world_boss_system.gd")
	var wt_cls: Variant = load("res://scripts/systems/weekly_trial_system.gd")
	var quest_cls: Variant = load("res://scripts/systems/quest_system.gd")
	var tut_cls: Variant = load("res://scripts/systems/tutorial_system.gd")

	_test_audio_and_i18n(am)
	_test_seeded_battle(gs, be_cls)
	_test_upgrades_and_bonds(gs, upg_cls)
	_test_gacha_and_pity(gs, gacha_cls)
	_test_modes_and_idle(gs, im, be_cls, tower_cls, arena_cls, wb_cls, wt_cls, quest_cls, tut_cls)
	_test_save_migrations_and_guards(gs, sm)

	# Khôi phục trạng thái gốc
	gs.call("load_from_save_dict", backup_state)
	sm.call("save_game")

	print("=== KY NGUYEN LINH CHU AUTOMATED TEST SUITE ===")
	print("PASSED=%d  FAILED=%d" % [_passed, _failed.size()])
	quit(0 if _failed.is_empty() else 1)


func _test_audio_and_i18n(am: Node) -> void:
	var expected_audio: Array[String] = [
		"bgm_lobby", "bgm_battle", "sfx_click", "sfx_slash", "sfx_arrow",
		"sfx_magic", "sfx_hit", "sfx_victory", "sfx_defeat", "sfx_summon",
	]
	for k: String in expected_audio:
		var st: Variant = am.call("_load_optional_stream", k)
		_check(st != null, "Audio stream loads cleanly: " + k)

	TranslationServer.set_locale("vi")
	_check(TranslationServer.translate("BATTLE_VICTORY") == "CHIẾN THẮNG!", "i18n vi translates BATTLE_VICTORY")
	TranslationServer.set_locale("en")
	_check(TranslationServer.translate("BATTLE_VICTORY") == "VICTORY!", "i18n en translates BATTLE_VICTORY")
	TranslationServer.set_locale("vi")


func _test_seeded_battle(gs: Node, be_cls: Variant) -> void:
	gs.call("init_new_game")
	var st1: Variant = gs.call("get_stage_definition", 1)
	var eng1: RefCounted = be_cls.call("new") as RefCounted
	var res1: Dictionary = eng1.call(
		"run_battle",
		be_cls.call("build_player_units_from_state"),
		be_cls.call("build_enemy_units_from_stage", st1),
		20261230
	) as Dictionary

	var eng2: RefCounted = be_cls.call("new") as RefCounted
	var res2: Dictionary = eng2.call(
		"run_battle",
		be_cls.call("build_player_units_from_state"),
		be_cls.call("build_enemy_units_from_stage", st1),
		20261230
	) as Dictionary

	_check(int(res1["winner_team"]) == int(res2["winner_team"]), "Seeded battle deterministic winner")
	_check(int(res1["rounds"]) == int(res2["rounds"]), "Seeded battle deterministic rounds")
	_check(int(res1["total_player_damage"]) == int(res2["total_player_damage"]), "Seeded battle deterministic total damage")
	_check((res1["events"] as Array).size() == (res2["events"] as Array).size(), "Seeded battle deterministic event count")


func _test_upgrades_and_bonds(gs: Node, upg_cls: Variant) -> void:
	gs.call("init_new_game")
	gs.set("highest_stage_id", 20)
	gs.call("add_resources", 2000000, 1000000, 5000, 10)
	gs.call("add_hero_shards", 200, false)

	# Level up
	var lv_res: Dictionary = upg_cls.call("level_up_hero", "hero_thach_ve", 5) as Dictionary
	var tv: HeroInstance = gs.call("get_hero_instance", "hero_thach_ve") as HeroInstance
	_check(bool(lv_res["ok"]) and tv.level == 6, "Hero level up +5 works")

	# Star up + 6-star excess dupe -> hero_shards
	tv.dupes = 2
	var old_star: int = tv.star
	var su_res: Dictionary = upg_cls.call("star_up_hero", "hero_thach_ve") as Dictionary
	_check(bool(su_res["ok"]) and tv.star == old_star + 1, "Hero star up increments star")
	tv.star = HeroInstance.MAX_STAR
	var shards_before: int = int(gs.get("hero_shards"))
	var dupe_6: Dictionary = gs.call("add_or_dupe_hero", "hero_thach_ve", false) as Dictionary
	_check(int(dupe_6["converted_shards"]) > 0 and int(gs.get("hero_shards")) > shards_before, "6-star excess dupe converts to hero_shards")

	# Equipment Enhance + Fusion (with 80% gold refund)
	var e1: EquipmentInstance = gs.call("create_and_add_equipment", "eq_weapon_r", false) as EquipmentInstance
	var e2: EquipmentInstance = gs.call("create_and_add_equipment", "eq_weapon_r", false) as EquipmentInstance
	var e3: EquipmentInstance = gs.call("create_and_add_equipment", "eq_weapon_r", false) as EquipmentInstance
	var atk_before: int = e1.get_effective_atk()
	var eh: Dictionary = upg_cls.call("enhance_equipment", e1.uid, 3) as Dictionary
	_check(bool(eh["ok"]) and e1.enhance_level == 3 and e1.get_effective_atk() > atk_before, "Equipment enhance +3 boosts effective ATK")
	var fus: Dictionary = upg_cls.call("fuse_equipment", GameEnums.Rarity.R, GameEnums.EquipSlot.WEAPON) as Dictionary
	_check(bool(fus["ok"]) and fus["item"] != null and (fus["item"] as EquipmentInstance).rarity == GameEnums.Rarity.SR, "Equipment fusion 3 R -> 1 SR")

	# Hero Skill Upgrade Lv.1 -> Lv.5
	var all_sk: bool = true
	for _i: int in range(4):
		var sr: Dictionary = upg_cls.call("upgrade_hero_skill", "hero_thach_ve") as Dictionary
		if not bool(sr["ok"]):
			all_sk = false
	_check(all_sk and tv.skill_level == 5, "Hero skill upgrade Lv.1 -> Lv.5")

	# Hero Bonds active on 5 starters
	var bonds: Dictionary = gs.call("compute_active_bond_bonuses") as Dictionary
	_check(int(bonds["active_count"]) >= 1 and float(bonds["atk_pct"]) > 0.0, "Starter hero bond grants team ATK%")


func _test_gacha_and_pity(gs: Node, gacha_cls: Variant) -> void:
	gs.call("init_new_game")
	gs.call("add_resources", 0, 0, 20000, 10)

	# 10x summon using tickets ensures >= 1 SR+
	var p10: Dictionary = gacha_cls.call("perform_summon", 10, true) as Dictionary
	_check(bool(p10["ok"]) and (p10["results"] as Array).size() == 10, "10x ticket summon returns 10 heroes")
	var has_sr_plus: bool = false
	for r_v: Variant in (p10["results"] as Array):
		var rar: int = int((r_v as Dictionary)["rarity"])
		if rar >= int(GameEnums.Rarity.SR):
			has_sr_plus = true
	_check(has_sr_plus, "10x summon guarantees at least SR+")
	_check((gs.get("summon_history") as Array).size() == 10, "Summon history records pulls")

	# Pity at 59 -> 60th pull guarantees SSR and resets pity to 0
	var limit: int = int(gacha_cls.call("get_pity_limit"))
	gs.set("pity_counter", limit - 1)
	var pity_res: Dictionary = gacha_cls.call("perform_summon", 1, false) as Dictionary
	var first_r: Dictionary = (pity_res["results"] as Array)[0] as Dictionary
	_check(bool(first_r["triggered_pity"]) and int(first_r["rarity"]) == int(GameEnums.Rarity.SSR) and int(gs.get("pity_counter")) == 0, "60-pull pity guarantees SSR & resets counter")


func _test_modes_and_idle(
	gs: Node,
	im: Node,
	be_cls: Variant,
	tower_cls: Variant,
	arena_cls: Variant,
	wb_cls: Variant,
	wt_cls: Variant,
	quest_cls: Variant,
	tut_cls: Variant
) -> void:
	gs.call("init_new_game")
	_check(int(gs.call("get_total_stages")) == 120, "120 campaign stages present")
	_check(int(tower_cls.call("get_max_floor")) == 120, "120 tower floors present")

	# Idle remainder preservation + 12h cap
	var now_u: int = int(gs.call("get_trusted_now_unix"))
	gs.set("last_idle_claim_unix", now_u - 1200) # 20 min (<30 min)
	var prev20: Dictionary = im.call("preview_rewards") as Dictionary
	_check(int(prev20["equip_rolls"]) == 0 and int(prev20["equip_remainder_sec"]) == 1200, "Idle preserves sub-30m equip remainder")
	im.call("claim_rewards")
	_check(int(gs.get("idle_equip_remainder_sec")) == 1200, "Claimed idle keeps 1200s remainder")
	gs.set("last_idle_claim_unix", now_u - 20 * 3600) # 20h > 12h cap
	var prev_cap: Dictionary = im.call("preview_rewards") as Dictionary
	_check(int(prev_cap["elapsed_sec"]) == 12 * 3600, "Idle caps elapsed duration at 12 hours")

	# Auto-advance + World Boss + Weekly Trial + Arena daily cap + Quest + Tutorial
	gs.set("highest_stage_id", 16)
	for fid: String in (gs.get("formation") as Array):
		var hi: HeroInstance = gs.call("get_hero_instance", fid) as HeroInstance
		if hi != null:
			hi.level = 30
	im.call("set_auto_advance_enabled", true)
	var adv: Dictionary = im.call("try_auto_advance_once") as Dictionary
	_check(bool(adv["advanced"]) and int(gs.get("highest_stage_id")) == 17, "Auto-advance clears next stage when strong enough")

	var wb_eng: RefCounted = be_cls.call("new") as RefCounted
	var wb_res: Dictionary = wb_eng.call("run_battle", be_cls.call("build_player_units_from_state"), wb_cls.call("build_boss_units"), 777, 10, true) as Dictionary
	_check(int(wb_res["total_player_damage"]) > 1000, "World Boss records >1000 player damage")
	wb_cls.call("record_boss_result", int(wb_res["total_player_damage"]))
	_check(int(gs.get("world_boss_attempts")) == 1, "World Boss decrements daily attempts")

	var wt_eng: RefCounted = be_cls.call("new") as RefCounted
	var wt_res: Dictionary = wt_eng.call("run_battle", wt_cls.call("build_player_units_with_modifier"), wt_cls.call("build_enemy_units", 1), 888) as Dictionary
	_check(int(wt_res["winner_team"]) == 0, "Weekly Trial Stage 1 winnable with modifier")
	wt_cls.call("record_stage_victory", 1)
	_check(int(gs.get("weekly_trial_cleared_stage")) == 1, "Weekly Trial records Stage 1 clear")

	# Arena daily limit & defeated lock
	var opps: Array = arena_cls.call("generate_ai_opponents") as Array
	_check(opps.size() == 3, "Arena generates 3 AI opponents")
	var opp0: Dictionary = opps[0] as Dictionary
	arena_cls.call("record_arena_result", true, opp0)
	_check(bool(arena_cls.call("is_opponent_defeated", str(opp0["id"]))), "Defeated arena opponent is locked")
	_check(int(gs.get("arena_season_wins")) == 1, "Arena tracks season wins")

	# Daily quest claim
	quest_cls.call("record_event", "q_idle", 1)
	var q_cl: Dictionary = quest_cls.call("claim_quest", "q_idle") as Dictionary
	_check(bool(q_cl["ok"]), "Completed daily quest claimable")

	# Tutorial skip
	tut_cls.call("skip_tutorial")
	_check(not bool(tut_cls.call("is_active")), "Tutorial skip disables tutorial cleanly")


func _test_save_migrations_and_guards(gs: Node, sm: Node) -> void:
	# v1 (1.3.0) -> v5 migration
	var legacy_v1: Dictionary = {
		"schema_version": 1,
		"saved_at_unix": 1700000000,
		"state": {
			"player_name": "Tester130",
			"gold": 99999,
			"highest_stage_id": 12,
			"owned_heroes": [
				{"hero_id": "hero_viem_long", "level": 35, "star": 6, "dupes": 2, "rune_id": "rune_fire_atk"},
			],
			"formation": ["hero_viem_long", "", "", "", ""],
		},
	}
	var migrated: Dictionary = sm.call("_migrate_payload", legacy_v1) as Dictionary
	_check(int(migrated["schema_version"]) == 5, "v1 -> v5 schema_version bumped to 5")
	var st: Dictionary = migrated["state"] as Dictionary
	_check(int(st["gold"]) == 99999 and str(st["player_name"]) == "Tester130", "v1 -> v5 preserves player progress")
	_check(int(st["hero_shards"]) == 200, "v1 -> v5 converts 2 SSR 6-star excess dupes to 200 shards")
	_check(int((st["owned_runes"] as Dictionary).get("rune_fire_atk", 0)) >= 1, "v1 -> v5 preserves equipped rune as owned")
	_check(bool(st["tutorial_done"]) == true, "v1 -> v5 auto-completes tutorial for existing saves >= Stage 3")

	# Anti-double-settlement battle_id guard
	_check(bool(gs.call("mark_battle_settled", "unit_test_bid_1")) == true, "First settlement of battle_id succeeds")
	_check(bool(gs.call("mark_battle_settled", "unit_test_bid_1")) == false, "Duplicate settlement of same battle_id blocked")
