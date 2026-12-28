extends Control

var current_hero_id: String = ""
var _hero_cycle_list: Array[String] = []

@onready var prev_hero_btn: Button = $CenterContainer/Panel/VBox/Header/PrevHeroBtn
@onready var title_label: Label = $CenterContainer/Panel/VBox/Header/TitleLabel
@onready var next_hero_btn: Button = $CenterContainer/Panel/VBox/Header/NextHeroBtn
@onready var close_button: Button = $CenterContainer/Panel/VBox/Header/CloseButton
@onready var banner_rect: ColorRect = $CenterContainer/Panel/VBox/Scroll/Content/Banner
@onready var portrait_tex: TextureRect = $CenterContainer/Panel/VBox/Scroll/Content/Banner/BannerRow/PortraitTex
@onready var banner_label: Label = $CenterContainer/Panel/VBox/Scroll/Content/Banner/BannerRow/BannerLabel
@onready var lore_label: Label = $CenterContainer/Panel/VBox/Scroll/Content/LoreLabel
@onready var stats_label: Label = $CenterContainer/Panel/VBox/Scroll/Content/StatsPanel/StatsLabel
@onready var skill_label: Label = $CenterContainer/Panel/VBox/Scroll/Content/SkillPanel/SkillLabel

@onready var upgrade_section: VBoxContainer = $CenterContainer/Panel/VBox/Scroll/Content/UpgradeSection
@onready var level_cost_label: Label = $CenterContainer/Panel/VBox/Scroll/Content/UpgradeSection/LevelPanel/VBox/LevelCostLabel
@onready var level_up_btn: Button = $CenterContainer/Panel/VBox/Scroll/Content/UpgradeSection/LevelPanel/VBox/LevelBtnRow/LevelUpBtn
@onready var level_up5_btn: Button = $CenterContainer/Panel/VBox/Scroll/Content/UpgradeSection/LevelPanel/VBox/LevelBtnRow/LevelUp5Btn

@onready var star_cost_label: Label = $CenterContainer/Panel/VBox/Scroll/Content/UpgradeSection/StarPanel/VBox/StarCostLabel
@onready var star_up_btn: Button = $CenterContainer/Panel/VBox/Scroll/Content/UpgradeSection/StarPanel/VBox/StarUpBtn

@onready var weapon_btn: Button = $CenterContainer/Panel/VBox/Scroll/Content/UpgradeSection/EquipPanel/VBox/EquipGrid/WeaponBtn
@onready var armor_btn: Button = $CenterContainer/Panel/VBox/Scroll/Content/UpgradeSection/EquipPanel/VBox/EquipGrid/ArmorBtn
@onready var helm_btn: Button = $CenterContainer/Panel/VBox/Scroll/Content/UpgradeSection/EquipPanel/VBox/EquipGrid/HelmBtn
@onready var boots_btn: Button = $CenterContainer/Panel/VBox/Scroll/Content/UpgradeSection/EquipPanel/VBox/EquipGrid/BootsBtn
@onready var auto_equip_btn: Button = $CenterContainer/Panel/VBox/Scroll/Content/UpgradeSection/EquipPanel/VBox/AutoEquipBtn

@onready var feedback_label: Label = $CenterContainer/Panel/VBox/FeedbackLabel
@onready var equip_picker: Control = $EquipPickerPopup


func _ready() -> void:
	visible = false
	UiThemeHelper.apply_teal_cta(level_up_btn)
	UiThemeHelper.apply_teal_cta(level_up5_btn)
	UiThemeHelper.apply_teal_cta(star_up_btn)
	UiThemeHelper.apply_bronze_button(auto_equip_btn)
	prev_hero_btn.pressed.connect(func() -> void: _step_hero(-1))
	next_hero_btn.pressed.connect(func() -> void: _step_hero(1))
	close_button.pressed.connect(_on_close_pressed)
	level_up_btn.pressed.connect(func() -> void: _on_level_up(1))
	level_up5_btn.pressed.connect(func() -> void: _on_level_up(5))
	star_up_btn.pressed.connect(_on_star_up)
	weapon_btn.pressed.connect(func() -> void: _open_equip_picker(GameEnums.EquipSlot.WEAPON))
	armor_btn.pressed.connect(func() -> void: _open_equip_picker(GameEnums.EquipSlot.ARMOR))
	helm_btn.pressed.connect(func() -> void: _open_equip_picker(GameEnums.EquipSlot.HELM))
	boots_btn.pressed.connect(func() -> void: _open_equip_picker(GameEnums.EquipSlot.BOOTS))
	auto_equip_btn.pressed.connect(_on_auto_equip)
	equip_picker.connect("equipment_changed", _on_equipment_changed)


func show_hero(hero_id: String) -> void:
	_hero_cycle_list = [hero_id]
	current_hero_id = hero_id
	feedback_label.text = ""
	visible = true
	refresh()


func show_hero_in_list(hero_id: String, id_list: Array[String]) -> void:
	_hero_cycle_list = id_list.duplicate()
	if _hero_cycle_list.is_empty():
		_hero_cycle_list = [hero_id]
	current_hero_id = hero_id
	feedback_label.text = ""
	visible = true
	refresh()


func _step_hero(delta_idx: int) -> void:
	if _hero_cycle_list.size() <= 1:
		return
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
	var el_color: Color = GameEnums.element_color(def.element)

	title_label.text = "%s (%s)" % [def.name, GameEnums.rarity_to_string(def.rarity)]
	banner_rect.color = Color(el_color.r * 0.45, el_color.g * 0.45, el_color.b * 0.45, 1.0)

	var tex: Texture2D = GameState.get_hero_portrait_texture(current_hero_id)
	portrait_tex.visible = tex != null
	portrait_tex.texture = tex

	var own_status: String = ""
	if inst != null:
		own_status = "%s | Lv.%d/%d | Bản sao trùng: %d" % [
			"★".repeat(inst.star),
			inst.level,
			inst.get_max_level(),
			inst.dupes,
		]
	else:
		own_status = "Chưa sở hữu (Xem trước Lv.1 • %s)" % "★".repeat(GameEnums.rarity_base_star(def.rarity))

	banner_label.text = "%s • %s • %s\n%s" % [
		def.title,
		GameEnums.element_to_vi(def.element),
		GameEnums.class_to_vi(def.hero_class),
		own_status,
	]
	lore_label.text = def.lore

	var set_line: String = ""
	if not stats.active_set_summary.is_empty():
		set_line = "\nKích hoạt Bộ: %s" % stats.active_set_summary

	stats_label.text = (
		"CHỈ SỐ THỰC CHIẾN (Lực chiến: %d)\n"
		+ "HP: %d   |   ATK: %d   |   DEF: %d\n"
		+ "SPD: %d   |   Chí mạng: %d%%   |   ST Chí mạng: %d%%%s"
	) % [
		stats.power,
		stats.max_hp,
		stats.atk,
		stats.def,
		stats.spd,
		int(round(stats.crit_rate * 100.0)),
		int(round(stats.crit_dmg * 100.0)),
		set_line,
	]

	var passive_block: String = ""
	if not def.passive_notes.is_empty():
		passive_block = "\n" + "\n".join(def.passive_notes)

	if skill != null:
		skill_label.text = "TUYỆT KỸ (100 Nộ): %s\n%s%s" % [skill.name, skill.description, passive_block]
	else:
		skill_label.text = "TUYỆT KỸ: Đang cập nhật%s" % passive_block

	upgrade_section.visible = inst != null
	if inst != null:
		_refresh_upgrade_controls(inst)


func _refresh_upgrade_controls(inst: HeroInstance) -> void:
	var lv_check: Dictionary = UpgradeSystem.can_level_up(current_hero_id)
	if inst.level >= inst.get_max_level():
		level_cost_label.text = "Đã đạt giới hạn cấp Lv.%d/%d — hãy Nâng Sao để mở rộng!" % [inst.level, inst.get_max_level()]
		level_up_btn.disabled = true
		level_up5_btn.disabled = true
	else:
		level_cost_label.text = "Lên Lv.%d cần: %d Vàng | %d Đá EXP" % [
			inst.level + 1,
			int(lv_check["gold_cost"]),
			int(lv_check["exp_cost"]),
		]
		level_up_btn.disabled = not bool(lv_check["ok"])
		level_up5_btn.disabled = not bool(lv_check["ok"])

	var st_check: Dictionary = UpgradeSystem.can_star_up(current_hero_id)
	if inst.star >= HeroInstance.MAX_STAR:
		star_cost_label.text = "Đã đạt tối đa 6★!"
		star_up_btn.text = "ĐÃ TỐI ĐA 6★"
		star_up_btn.disabled = true
	else:
		star_cost_label.text = "Nâng lên %d★ cần: %d bản sao trùng (đang có %d) + %d Vàng" % [
			inst.star + 1,
			int(st_check["dupe_cost"]),
			inst.dupes,
			int(st_check["gold_cost"]),
		]
		star_up_btn.text = "Nâng Sao (%d★ → %d★)" % [inst.star, inst.star + 1]
		star_up_btn.disabled = not bool(st_check["ok"])

	weapon_btn.text = _format_slot_button(inst, GameEnums.EquipSlot.WEAPON)
	armor_btn.text = _format_slot_button(inst, GameEnums.EquipSlot.ARMOR)
	helm_btn.text = _format_slot_button(inst, GameEnums.EquipSlot.HELM)
	boots_btn.text = _format_slot_button(inst, GameEnums.EquipSlot.BOOTS)


func _format_slot_button(inst: HeroInstance, slot: GameEnums.EquipSlot) -> String:
	var slot_name: String = GameEnums.slot_to_vi(slot)
	var uid: String = inst.get_equipped_uid(slot)
	if uid.is_empty() or not GameState.equipments.has(uid):
		return "%s:\n[Trống]" % slot_name
	var eq: EquipmentInstance = GameState.equipments[uid] as EquipmentInstance
	if eq == null:
		return "%s:\n[Trống]" % slot_name
	return "%s (%s):\n%s" % [slot_name, GameEnums.rarity_to_string(eq.rarity), eq.name]


func _on_level_up(times: int) -> void:
	var res: Dictionary = UpgradeSystem.level_up_hero(current_hero_id, times)
	_set_feedback(str(res["message"]), bool(res["ok"]))
	refresh()


func _on_star_up() -> void:
	var res: Dictionary = UpgradeSystem.star_up_hero(current_hero_id)
	_set_feedback(str(res["message"]), bool(res["ok"]))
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
	var col: Color = Color(0.45, 0.96, 0.62, 1.0) if ok else Color(0.98, 0.50, 0.45, 1.0)
	feedback_label.add_theme_color_override("font_color", col)


func _on_close_pressed() -> void:
	visible = false
