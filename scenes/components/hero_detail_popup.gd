extends Control

## Màn Chi Tiết & Nâng Cấp Tướng 16:9 3 cột (Trái: Chỉ số/Kỹ năng • Giữa: Tướng + 4 ô Trang bị + Lên cấp • Phải: Nâng Sao)
var current_hero_id: String = ""
var _hero_cycle_list: Array[String] = []
var _pulse_tween: Tween = null
var _rune_picker_overlay: Control = null
var _rune_picker_panel: PanelContainer = null
var _rune_picker_list: VBoxContainer = null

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
	rune_cycle_btn.text = "Chọn Cổ Ngữ (Kho)"
	rune_cycle_btn.pressed.connect(_open_rune_picker)
	_build_rune_picker_dialog()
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
		# Cho phép bấm ngay cả khi thiếu tài nguyên để mở hộp thoại gợi ý nơi kiếm tài nguyên
		level_up_btn.disabled = false
		level_up5_btn.disabled = false
		if bool(lv_check["ok"]):
			UiThemeHelper.apply_teal_cta(level_up_btn)
			UiThemeHelper.apply_teal_cta(level_up5_btn)
		else:
			UiThemeHelper.apply_bronze_button(level_up_btn)
			UiThemeHelper.apply_bronze_button(level_up5_btn)
	UiThemeHelper.set_red_dot(level_up_btn, bool(lv_check["ok"]), 14.0, -3.0, 3.0)

	var st_check: Dictionary = UpgradeSystem.can_star_up(current_hero_id)
	if inst.star >= HeroInstance.MAX_STAR:
		star_cost_label.text = "Đã đạt tối đa 6★! (Bản sao trùng tự đổi sang Mảnh Linh Hồn)"
		star_up_btn.text = "ĐÃ MAX 6★"
		star_up_btn.disabled = true
	else:
		star_cost_label.text = "Hiện tại: %s\nBản sao: %d / %d\nPhí Vàng: %d" % [
			"★".repeat(inst.star), inst.dupes, int(st_check["dupe_cost"]), int(st_check["gold_cost"])
		]
		star_up_btn.text = "Nâng %d★ → %d★" % [inst.star, inst.star + 1]
		star_up_btn.disabled = false
		if bool(st_check["ok"]):
			UiThemeHelper.apply_teal_cta(star_up_btn)
		else:
			UiThemeHelper.apply_bronze_button(star_up_btn)
	UiThemeHelper.set_red_dot(star_up_btn, bool(st_check["ok"]), 15.0, -4.0, 3.0)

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
		rune_label.text = "Chưa gắn Cổ Ngữ\n(Bấm để chọn Cổ Ngữ đang sở hữu)"
	else:
		var rdef: Dictionary = GameState.rune_defs[inst.rune_id] as Dictionary
		rune_icon.texture = GameState.get_rune_icon(inst.rune_id)
		rune_label.text = "[%s] %s\n%s" % [str(rdef.get("rarity", "SR")), str(rdef.get("name", "")), str(rdef.get("desc", ""))]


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


func _build_rune_picker_dialog() -> void:
	_rune_picker_overlay = Control.new()
	_rune_picker_overlay.name = "RunePickerOverlay"
	_rune_picker_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rune_picker_overlay.visible = false
	_rune_picker_overlay.z_as_relative = false
	_rune_picker_overlay.z_index = 92
	add_child(_rune_picker_overlay)

	var dim: ColorRect = ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.02, 0.04, 0.78)
	_rune_picker_overlay.add_child(dim)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rune_picker_overlay.add_child(center)

	_rune_picker_panel = PanelContainer.new()
	_rune_picker_panel.custom_minimum_size = Vector2(660.0, 460.0)
	UiThemeHelper.apply_parchment_panel(_rune_picker_panel, 14)
	center.add_child(_rune_picker_panel)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	_rune_picker_panel.add_child(vb)

	var hdr: HBoxContainer = HBoxContainer.new()
	vb.add_child(hdr)

	var ttl: Label = Label.new()
	ttl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ttl.text = "CHỌN CỔ NGỮ ĐANG SỞ HỮU (Rơi ở Tháp / Mùa Đấu Trường / Shop)"
	ttl.add_theme_font_size_override("font_size", 18)
	ttl.add_theme_color_override("font_color", UiThemeHelper.COL_INK_DARK)
	hdr.add_child(ttl)

	var close_b: Button = Button.new()
	close_b.custom_minimum_size = Vector2(88, 42)
	close_b.text = "Đóng"
	UiThemeHelper.apply_bronze_button(close_b)
	close_b.pressed.connect(func() -> void: _rune_picker_overlay.visible = false)
	hdr.add_child(close_b)

	var sc: ScrollContainer = ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(sc)

	_rune_picker_list = VBoxContainer.new()
	_rune_picker_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rune_picker_list.add_theme_constant_override("separation", 8)
	sc.add_child(_rune_picker_list)


func _open_rune_picker() -> void:
	var inst: HeroInstance = GameState.get_hero_instance(current_hero_id)
	if inst == null:
		return
	for c: Node in _rune_picker_list.get_children():
		_rune_picker_list.remove_child(c)
		c.queue_free()

	if not inst.rune_id.is_empty():
		var un_btn: Button = Button.new()
		un_btn.custom_minimum_size = Vector2(0, 44)
		un_btn.text = "Gỡ Cổ Ngữ Đang Gắn"
		UiThemeHelper.apply_bronze_button(un_btn)
		un_btn.pressed.connect(func() -> void:
			GameState.set_hero_rune(current_hero_id, "")
			_set_feedback("Đã gỡ Cổ Ngữ khỏi tướng.", true)
			_rune_picker_overlay.visible = false
			refresh()
		)
		_rune_picker_list.add_child(un_btn)

	var any_owned: bool = false
	for rid: String in GameState.rune_order:
		var own_c: int = GameState.get_rune_owned_count(rid)
		if own_c <= 0:
			continue
		any_owned = true
		var free_c: int = GameState.get_rune_free_count(rid)
		var is_cur: bool = inst.rune_id == rid
		var rdef: Dictionary = GameState.rune_defs.get(rid, {}) as Dictionary
		var rar_str: String = str(rdef.get("rarity", "SR"))

		var card: PanelContainer = PanelContainer.new()
		UiThemeHelper.apply_parchment_card(card, 8)
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		card.add_child(row)

		var ic: TextureRect = TextureRect.new()
		ic.custom_minimum_size = Vector2(48, 48)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.texture = GameState.get_rune_icon(rid)
		row.add_child(ic)

		var info: VBoxContainer = VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(info)

		var nm: Label = Label.new()
		nm.text = "[%s] %s  (Sẵn: %d / Tổng: %d)" % [rar_str, str(rdef.get("name", rid)), free_c, own_c]
		nm.add_theme_font_size_override("font_size", 16)
		nm.add_theme_color_override("font_color", UiThemeHelper.COL_INK_DARK)
		info.add_child(nm)

		var ds: Label = Label.new()
		ds.text = str(rdef.get("desc", ""))
		ds.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ds.add_theme_font_size_override("font_size", 14)
		ds.add_theme_color_override("font_color", UiThemeHelper.COL_INK_MUTED)
		info.add_child(ds)

		var act: Button = Button.new()
		act.custom_minimum_size = Vector2(96, 44)
		if is_cur:
			act.text = "Đang gắn"
			act.disabled = true
			UiThemeHelper.apply_bronze_button(act)
		elif free_c <= 0:
			act.text = "Đã dùng hết"
			act.disabled = true
			UiThemeHelper.apply_bronze_button(act)
		else:
			act.text = "Gắn"
			UiThemeHelper.apply_teal_cta(act)
			var rid_copy: String = rid
			act.pressed.connect(func() -> void:
				if GameState.set_hero_rune(current_hero_id, rid_copy):
					_set_feedback("Đã gắn %s!" % str(rdef.get("name", rid_copy)), true)
					_rune_picker_overlay.visible = false
					refresh()
			)
		row.add_child(act)
		_rune_picker_list.add_child(card)

	if not any_owned:
		var empty_l: Label = Label.new()
		empty_l.text = "Chưa sở hữu Cổ Ngữ nào. Hãy leo Tháp Linh Giới hoặc đổi tại Cửa Hàng!"
		empty_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty_l.add_theme_color_override("font_color", UiThemeHelper.COL_INK_MUTED)
		_rune_picker_list.add_child(empty_l)

	UiThemeHelper.pop_in_popup(_rune_picker_overlay, _rune_picker_panel)


func _on_level_up(times: int) -> void:
	var chk: Dictionary = UpgradeSystem.can_level_up(current_hero_id)
	if not bool(chk["ok"]):
		var reason: String = str(chk["reason"])
		_set_feedback(reason, false)
		var short_key: String = str(chk.get("shortage", ""))
		if not short_key.is_empty():
			GameState.resource_shortage_requested.emit(short_key, reason)
		return
	var res: Dictionary = UpgradeSystem.level_up_hero(current_hero_id, times)
	_set_feedback(str(res["message"]), bool(res["ok"]))
	refresh()
	if bool(res["ok"]):
		_play_upgrade_pulse()


func _on_star_up() -> void:
	var chk: Dictionary = UpgradeSystem.can_star_up(current_hero_id)
	if not bool(chk["ok"]):
		var reason: String = str(chk["reason"])
		_set_feedback(reason, false)
		var short_key: String = str(chk.get("shortage", ""))
		if not short_key.is_empty():
			GameState.resource_shortage_requested.emit(short_key, reason)
		return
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
