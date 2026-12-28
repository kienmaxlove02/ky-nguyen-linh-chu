extends Control

## Màn Chi Tiết & Nâng Cấp Tướng 16:9 3 cột (Trái: Chỉ số/Kỹ năng • Giữa: Tướng + 4 ô Trang bị + Lên cấp • Phải: Nâng Sao)
var current_hero_id: String = ""
var _hero_cycle_list: Array[String] = []
var _pulse_tween: Tween = null

@onready var elem_backdrop: FantasyBackdrop = $ElemBackdrop
@onready var back_btn: Button = $RootHBox/LeftCol/TopRow/CloseButton
@onready var name_label: Label = $RootHBox/LeftCol/TopRow/TitleLabel
@onready var sub_meta_label: Label = $RootHBox/LeftCol/SubMetaLabel
@onready var stats_label: Label = $RootHBox/LeftCol/StatsPanel/StatsLabel
@onready var skill_label: Label = $RootHBox/LeftCol/SkillPanel/Scroll/SkillLabel

@onready var prev_hero_btn: Button = $RootHBox/CenterCol/StageRow/PrevHeroBtn
@onready var weapon_btn: Button = $RootHBox/CenterCol/StageRow/LeftGearCol/WeaponBtn
@onready var armor_btn: Button = $RootHBox/CenterCol/StageRow/LeftGearCol/ArmorBtn
@onready var showcase_sil: HeroSilhouette = $RootHBox/CenterCol/StageRow/HeroPedestal/ShowcaseSilhouette
@onready var lore_label: Label = $RootHBox/CenterCol/StageRow/HeroPedestal/LoreLabel
@onready var helm_btn: Button = $RootHBox/CenterCol/StageRow/RightGearCol/HelmBtn
@onready var boots_btn: Button = $RootHBox/CenterCol/StageRow/RightGearCol/BootsBtn
@onready var next_hero_btn: Button = $RootHBox/CenterCol/StageRow/NextHeroBtn

@onready var upgrade_bar: VBoxContainer = $RootHBox/CenterCol/UpgradeBar
@onready var level_cost_label: Label = $RootHBox/CenterCol/UpgradeBar/LevelCostLabel
@onready var unequip_all_btn: Button = $RootHBox/CenterCol/UpgradeBar/BtnRow/UnequipAllBtn
@onready var level_up_btn: Button = $RootHBox/CenterCol/UpgradeBar/BtnRow/LevelUpBtn
@onready var level_up5_btn: Button = $RootHBox/CenterCol/UpgradeBar/BtnRow/LevelUp5Btn
@onready var auto_equip_btn: Button = $RootHBox/CenterCol/UpgradeBar/BtnRow/AutoEquipBtn
@onready var feedback_label: Label = $RootHBox/CenterCol/FeedbackLabel

@onready var star_panel: PanelContainer = $RootHBox/RightCol/StarPanel
@onready var star_title_label: Label = $RootHBox/RightCol/StarPanel/VBox/StarTitle
@onready var star_cost_label: Label = $RootHBox/RightCol/StarPanel/VBox/StarCostLabel
@onready var star_up_btn: Button = $RootHBox/RightCol/StarPanel/VBox/StarUpBtn
@onready var set_info_label: Label = $RootHBox/RightCol/SetPanel/VBox/SetInfoLabel
@onready var rune_panel: PanelContainer = $RootHBox/RightCol/RunePanel
@onready var rune_icon: TextureRect = $RootHBox/RightCol/RunePanel/VBox/RuneRow/RuneIcon
@onready var rune_label: Label = $RootHBox/RightCol/RunePanel/VBox/RuneRow/RuneLabel
@onready var rune_cycle_btn: Button = $RootHBox/RightCol/RunePanel/VBox/RuneCycleBtn

@onready var equip_picker: Control = $EquipPickerPopup


func _ready() -> void:
	visible = false
	UiThemeHelper.apply_bronze_button(back_btn)
	UiThemeHelper.apply_bronze_button(prev_hero_btn)
	UiThemeHelper.apply_bronze_button(next_hero_btn)
	UiThemeHelper.apply_bronze_button(unequip_all_btn)
	UiThemeHelper.apply_teal_cta(level_up_btn)
	UiThemeHelper.apply_teal_cta(level_up5_btn)
	UiThemeHelper.apply_bronze_button(auto_equip_btn)
	UiThemeHelper.apply_teal_cta(star_up_btn)
	UiThemeHelper.apply_bronze_button(rune_cycle_btn)
	for gbtn: Button in [weapon_btn, armor_btn, helm_btn, boots_btn]:
		gbtn.custom_minimum_size = Vector2(108.0, 82.0)
		gbtn.clip_text = true
		gbtn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		gbtn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		gbtn.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		UiThemeHelper.apply_bronze_button(gbtn)
	UiThemeHelper.apply_parchment_panel(star_panel, 8)
	UiThemeHelper.apply_dark_hud_panel($RootHBox/RightCol/SetPanel, 8)
	UiThemeHelper.apply_dark_hud_panel(rune_panel, 8)
	UiThemeHelper.apply_dark_hud_panel($RootHBox/LeftCol/StatsPanel, 10)
	UiThemeHelper.apply_dark_hud_panel($RootHBox/LeftCol/SkillPanel, 10)
	equip_picker.z_as_relative = false
	equip_picker.z_index = 90
	star_title_label.add_theme_color_override("font_color", UiThemeHelper.COL_INK_DARK)
	star_cost_label.add_theme_color_override("font_color", UiThemeHelper.COL_INK_MUTED)

	back_btn.pressed.connect(_on_close_pressed)
	prev_hero_btn.pressed.connect(func() -> void: _step_hero(-1))
	next_hero_btn.pressed.connect(func() -> void: _step_hero(1))
	unequip_all_btn.pressed.connect(_on_unequip_all)
	level_up_btn.pressed.connect(func() -> void: _on_level_up(1))
	level_up5_btn.pressed.connect(func() -> void: _on_level_up(5))
	star_up_btn.pressed.connect(_on_star_up)
	weapon_btn.pressed.connect(func() -> void: _open_equip_picker(GameEnums.EquipSlot.WEAPON))
	armor_btn.pressed.connect(func() -> void: _open_equip_picker(GameEnums.EquipSlot.ARMOR))
	helm_btn.pressed.connect(func() -> void: _open_equip_picker(GameEnums.EquipSlot.HELM))
	boots_btn.pressed.connect(func() -> void: _open_equip_picker(GameEnums.EquipSlot.BOOTS))
	auto_equip_btn.pressed.connect(_on_auto_equip)
	rune_cycle_btn.pressed.connect(_on_cycle_rune)
	equip_picker.connect("equipment_changed", _on_equipment_changed)
	GameState.resources_changed.connect(_on_external_state_changed)
	GameState.heroes_changed.connect(_on_external_state_changed)


func _on_close_pressed() -> void:
	if _pulse_tween != null and _pulse_tween.is_valid():
		_pulse_tween.kill()
		_pulse_tween = null
	showcase_sil.set_idle_animation(false)
	visible = false


func _on_external_state_changed() -> void:
	if visible and not current_hero_id.is_empty():
		refresh()


func show_hero(hero_id: String) -> void:
	show_hero_in_list(hero_id, [hero_id])


func show_hero_in_list(hero_id: String, id_list: Array[String]) -> void:
	_hero_cycle_list = id_list.duplicate()
	if _hero_cycle_list.is_empty():
		_hero_cycle_list = [hero_id]
	current_hero_id = hero_id
	feedback_label.text = ""
	refresh()
	UiThemeHelper.pop_in_popup(self, $RootHBox)


func _step_hero(delta_idx: int) -> void:
	if _hero_cycle_list.size() <= 1:
		return
	if _pulse_tween != null and _pulse_tween.is_valid():
		_pulse_tween.kill()
		_pulse_tween = null
	showcase_sil.scale = Vector2.ONE
	var cur: int = _hero_cycle_list.find(current_hero_id)
	if cur == -1:
		cur = 0
	var next_i: int = (cur + delta_idx + _hero_cycle_list.size()) % _hero_cycle_list.size()
	current_hero_id = _hero_cycle_list[next_i]
	feedback_label.text = ""
	refresh()


func refresh() -> void:
	var def: HeroDefinition = GameState.get_hero_definition(current_hero_id)
	if def == null:
		return

	var inst: HeroInstance = GameState.get_hero_instance(current_hero_id)
	var stats: StatCalculator.HeroStats = GameState.get_hero_stats(current_hero_id)
	var skill: SkillDefinition = GameState.get_skill_definition(def.skill_id)
	var el_col: Color = GameEnums.element_color(def.element)
	var bg_key: String = "elem_%s" % GameEnums.element_to_string(def.element).to_lower()
	elem_backdrop.set_backdrop("element", bg_key, el_col)

	showcase_sil.setup(def.id, def.element, def.hero_class, def.rarity, false)
	showcase_sil.set_idle_animation(true)
	name_label.text = "%s (%s)" % [def.name, GameEnums.rarity_to_string(def.rarity)]
	name_label.add_theme_color_override("font_color", GameEnums.rarity_color(def.rarity))

	if inst != null:
		sub_meta_label.text = "%s • %s • %s\n%s  |  Lv.%d / %d" % [
			def.title, GameEnums.element_to_vi(def.element), GameEnums.class_to_vi(def.hero_class),
			"★".repeat(inst.star), inst.level, inst.get_max_level()
		]
	else:
		sub_meta_label.text = "%s • %s • %s\n(Chưa sở hữu • Xem trước Lv.1)" % [
			def.title, GameEnums.element_to_vi(def.element), GameEnums.class_to_vi(def.hero_class)
		]

	lore_label.text = def.lore
	stats_label.text = (
		"⚔ LỰC CHIẾN: %d\n"
		+ "♥ HP: %d    ⚔ ATK: %d\n"
		+ "🛡 DEF: %d    ⚡ SPD: %d\n"
		+ "★ Chí mạng: %d%%    STCM: %d%%"
	) % [
		stats.power, stats.max_hp, stats.atk, stats.def, stats.spd,
		int(round(stats.crit_rate * 100.0)), int(round(stats.crit_dmg * 100.0))
	]

	var passive_block: String = "\n" + "\n".join(def.passive_notes) if not def.passive_notes.is_empty() else ""
	if skill != null:
		skill_label.text = "TUYỆT KỸ (100 Nộ): %s\n%s%s" % [skill.name, skill.description, passive_block]
	else:
		skill_label.text = "TUYỆT KỸ: Đang cập nhật%s" % passive_block

	set_info_label.text = stats.active_set_summary if not stats.active_set_summary.is_empty() else "Mặc 2/3/4 món trang bị cùng bộ để kích hoạt Set Bonus (+CRIT%, +HP%, +ATK%)!"

	var owned: bool = inst != null
	upgrade_bar.visible = owned
	star_panel.visible = owned
	rune_panel.visible = owned
	weapon_btn.disabled = not owned
	armor_btn.disabled = not owned
	helm_btn.disabled = not owned
	boots_btn.disabled = not owned

	if owned:
		_refresh_upgrade_controls(inst)
	else:
		weapon_btn.icon = null
		armor_btn.icon = null
		helm_btn.icon = null
		boots_btn.icon = null
		weapon_btn.text = "Vũ Khí\n[Khóa]"
		armor_btn.text = "Giáp\n[Khóa]"
		helm_btn.text = "Mão Linh\n[Khóa]"
		boots_btn.text = "Giày\n[Khóa]"


func _refresh_upgrade_controls(inst: HeroInstance) -> void:
	var lv_check: Dictionary = UpgradeSystem.can_level_up(current_hero_id)
	if inst.level >= inst.get_max_level():
		level_cost_label.text = "Đạt tối đa Lv.%d/%d — Hãy Nâng Sao bên phải!" % [inst.level, inst.get_max_level()]
		level_up_btn.disabled = true
		level_up5_btn.disabled = true
	else:
		level_cost_label.text = "Lên Lv.%d: %d Vàng  |  %d Đá EXP" % [inst.level + 1, int(lv_check["gold_cost"]), int(lv_check["exp_cost"])]
		level_up_btn.disabled = not bool(lv_check["ok"])
		level_up5_btn.disabled = not bool(lv_check["ok"])
	UiThemeHelper.set_red_dot(level_up_btn, not level_up_btn.disabled, 14.0, -3.0, 3.0)

	var st_check: Dictionary = UpgradeSystem.can_star_up(current_hero_id)
	if inst.star >= HeroInstance.MAX_STAR:
		star_cost_label.text = "Đã đạt tối đa 6★!"
		star_up_btn.text = "ĐÃ MAX 6★"
		star_up_btn.disabled = true
	else:
		star_cost_label.text = "Hiện tại: %s\nBản sao: %d / %d\nPhí Vàng: %d" % [
			"★".repeat(inst.star), inst.dupes, int(st_check["dupe_cost"]), int(st_check["gold_cost"])
		]
		star_up_btn.text = "Nâng %d★ → %d★" % [inst.star, inst.star + 1]
		star_up_btn.disabled = not bool(st_check["ok"])
	UiThemeHelper.set_red_dot(star_up_btn, not star_up_btn.disabled, 15.0, -4.0, 3.0)

	_apply_slot_button(weapon_btn, inst, GameEnums.EquipSlot.WEAPON)
	_apply_slot_button(armor_btn, inst, GameEnums.EquipSlot.ARMOR)
	_apply_slot_button(helm_btn, inst, GameEnums.EquipSlot.HELM)
	_apply_slot_button(boots_btn, inst, GameEnums.EquipSlot.BOOTS)

	var has_open_gear: bool = false
	for sl: GameEnums.EquipSlot in [GameEnums.EquipSlot.WEAPON, GameEnums.EquipSlot.ARMOR, GameEnums.EquipSlot.HELM, GameEnums.EquipSlot.BOOTS]:
		if inst.get_equipped_uid(sl).is_empty() and not GameState.get_unequipped_for_slot(sl).is_empty():
			has_open_gear = true
			break
	UiThemeHelper.set_red_dot(auto_equip_btn, has_open_gear, 14.0, -3.0, 3.0)

	# Cập nhật ô Cổ Ngữ (Rune)
	if inst.rune_id.is_empty() or not GameState.rune_defs.has(inst.rune_id):
		rune_icon.texture = null
		rune_label.text = "Chưa gắn Cổ Ngữ\n(Bấm đổi để gắn 1/8 Cổ Ngữ)"
	else:
		var rdef: Dictionary = GameState.rune_defs[inst.rune_id] as Dictionary
		rune_icon.texture = GameState.get_rune_icon(inst.rune_id)
		rune_label.text = "%s\n%s" % [str(rdef.get("name", "")), str(rdef.get("desc", ""))]


func _apply_slot_button(btn: Button, inst: HeroInstance, slot: GameEnums.EquipSlot) -> void:
	var slot_name: String = GameEnums.slot_to_vi(slot)
	var uid: String = inst.get_equipped_uid(slot)
	btn.expand_icon = true
	if uid.is_empty() or not GameState.equipments.has(uid):
		btn.icon = null
		var has_free: bool = not GameState.get_unequipped_for_slot(slot).is_empty()
		btn.text = "%s\n%s" % [slot_name, "[ + Lắp! ]" if has_free else "[Trống]"]
		return
	var eq: EquipmentInstance = GameState.equipments[uid] as EquipmentInstance
	if eq == null:
		btn.icon = null
		btn.text = "%s\n[Trống]" % slot_name
		return
	btn.icon = GameState.get_equipment_icon(eq.template_id)
	btn.text = "%s\n%s" % [GameEnums.rarity_to_string(eq.rarity), eq.name]


func _on_cycle_rune() -> void:
	var inst: HeroInstance = GameState.get_hero_instance(current_hero_id)
	if inst == null or GameState.rune_order.is_empty():
		return
	var idx: int = GameState.rune_order.find(inst.rune_id)
	var next_id: String = ""
	if idx == -1:
		next_id = GameState.rune_order[0]
	elif idx + 1 < GameState.rune_order.size():
		next_id = GameState.rune_order[idx + 1]
	else:
		next_id = ""
	GameState.set_hero_rune(current_hero_id, next_id)
	if next_id.is_empty():
		_set_feedback("Đã gỡ Cổ Ngữ khỏi tướng.", true)
	else:
		var rdef: Dictionary = GameState.rune_defs[next_id] as Dictionary
		_set_feedback("Đã gắn %s!" % str(rdef.get("name", next_id)), true)
	refresh()


func _on_level_up(times: int) -> void:
	var res: Dictionary = UpgradeSystem.level_up_hero(current_hero_id, times)
	_set_feedback(str(res["message"]), bool(res["ok"]))
	refresh()
	if bool(res["ok"]):
		_play_upgrade_pulse()


func _on_star_up() -> void:
	var res: Dictionary = UpgradeSystem.star_up_hero(current_hero_id)
	_set_feedback(str(res["message"]), bool(res["ok"]))
	refresh()
	if bool(res["ok"]):
		_play_upgrade_pulse()


func _play_upgrade_pulse() -> void:
	if not is_inside_tree():
		return
	if _pulse_tween != null and _pulse_tween.is_valid():
		_pulse_tween.kill()
	var def: HeroDefinition = GameState.get_hero_definition(current_hero_id)
	var el_col: Color = GameEnums.element_color(def.element) if def != null else Color(1.0, 0.85, 0.35, 1.0)
	showcase_sil.pivot_offset = showcase_sil.size * 0.5
	showcase_sil.set_skill_glow(1.0, el_col)
	_pulse_tween = create_tween()
	if _pulse_tween == null:
		return
	_pulse_tween.set_parallel(true)
	_pulse_tween.tween_property(showcase_sil, "scale", Vector2(1.12, 1.12), 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_pulse_tween.chain().set_parallel(true)
	_pulse_tween.tween_property(showcase_sil, "scale", Vector2.ONE, 0.18)
	_pulse_tween.tween_method(func(v: float) -> void:
		showcase_sil.set_skill_glow(v, el_col)
	, 1.0, 0.0, 0.36)


func _on_unequip_all() -> void:
	var removed: int = 0
	for slot: GameEnums.EquipSlot in [GameEnums.EquipSlot.WEAPON, GameEnums.EquipSlot.ARMOR, GameEnums.EquipSlot.HELM, GameEnums.EquipSlot.BOOTS]:
		var r: Dictionary = UpgradeSystem.unequip_slot(current_hero_id, slot)
		if bool(r["ok"]):
			removed += 1
	_set_feedback("Đã gỡ %d trang bị." % removed if removed > 0 else "Chưa mặc trang bị nào.", removed > 0)
	refresh()


func _open_equip_picker(slot: GameEnums.EquipSlot) -> void:
	equip_picker.call("open_for", current_hero_id, slot)


func _on_auto_equip() -> void:
	var res: Dictionary = UpgradeSystem.auto_equip_best(current_hero_id)
	_set_feedback(str(res["message"]), bool(res["ok"]))
	refresh()


func _on_equipment_changed() -> void:
	_set_feedback("Đã cập nhật trang bị!", true)
	refresh()


func _set_feedback(msg: String, ok: bool) -> void:
	feedback_label.text = msg
	feedback_label.add_theme_color_override("font_color", Color(0.45, 0.96, 0.64, 1.0) if ok else Color(1.0, 0.50, 0.45, 1.0))
