extends Control

## Màn Chi Tiết & Nâng Cấp Tướng 2 cột chuẩn Hệ thống Thiết kế Giai đoạn 2:
## Trái (~54%): Thanh tiêu đề + Chuyển tướng + Bệ trưng bày (4 ô Trang bị) + Thanh Nâng Cấp nổi bật (84px)
## Phải (~46%): Bảng 4 Tab gọn gàng (Chỉ Số • Kỹ Năng • Cổ Ngữ • Nâng Sao), không dùng emoji, cỡ chữ >= 20px.
var current_hero_id: String = ""
var _hero_cycle_list: Array[String] = []
var _pulse_tween: Tween = null
var _active_tab: String = "stats"
var _tab_bar_ctx: Dictionary = {}
var _stat_value_labels: Dictionary = {}
var _hold_lvl_active: bool = false
var _hold_lvl_timer: float = 0.0
var _hold_did_repeat: bool = false
var _rune_picker_overlay: Control = null
var _rune_picker_panel: PanelContainer = null
var _rune_picker_list: VBoxContainer = null

@onready var elem_backdrop: FantasyBackdrop = $ElemBackdrop
@onready var root_hbox: HBoxContainer = $RootHBox
@onready var back_btn: Button = $RootHBox/StageCol/HeaderRow/CloseButton
@onready var name_label: Label = $RootHBox/StageCol/HeaderRow/NameBox/TitleLabel
@onready var star_box: HBoxContainer = $RootHBox/StageCol/HeaderRow/NameBox/MetaRow/StarBox
@onready var sub_meta_label: Label = $RootHBox/StageCol/HeaderRow/NameBox/MetaRow/SubMetaLabel
@onready var prev_hero_btn: Button = $RootHBox/StageCol/HeaderRow/PrevHeroBtn
@onready var next_hero_btn: Button = $RootHBox/StageCol/HeaderRow/NextHeroBtn

@onready var weapon_btn: Button = $RootHBox/StageCol/ShowcaseRow/LeftGearCol/WeaponBtn
@onready var armor_btn: Button = $RootHBox/StageCol/ShowcaseRow/LeftGearCol/ArmorBtn
@onready var showcase_sil: HeroSilhouette = $RootHBox/StageCol/ShowcaseRow/HeroPedestal/ShowcaseSilhouette
@onready var helm_btn: Button = $RootHBox/StageCol/ShowcaseRow/RightGearCol/HelmBtn
@onready var boots_btn: Button = $RootHBox/StageCol/ShowcaseRow/RightGearCol/BootsBtn

@onready var upgrade_bar: VBoxContainer = $RootHBox/StageCol/UpgradeBar
@onready var level_cost_label: Label = $RootHBox/StageCol/UpgradeBar/LevelCostLabel
@onready var level_up_btn: Button = $RootHBox/StageCol/UpgradeBar/BtnRow/LevelUpBtn
@onready var level_up5_btn: Button = $RootHBox/StageCol/UpgradeBar/BtnRow/LevelUp5Btn
@onready var auto_equip_btn: Button = $RootHBox/StageCol/UpgradeBar/BtnRow/AutoEquipBtn
@onready var unequip_all_btn: Button = $RootHBox/StageCol/UpgradeBar/BtnRow/UnequipAllBtn
@onready var feedback_label: Label = $RootHBox/StageCol/FeedbackLabel

@onready var info_panel: PanelContainer = $RootHBox/InfoPanel
@onready var tab_bar_host: VBoxContainer = $RootHBox/InfoPanel/VBox/TabBarHost
@onready var tab_stats: ScrollContainer = $RootHBox/InfoPanel/VBox/TabContent/TabStats
@onready var tab_skills: ScrollContainer = $RootHBox/InfoPanel/VBox/TabContent/TabSkills
@onready var tab_gear: ScrollContainer = $RootHBox/InfoPanel/VBox/TabContent/TabGear
@onready var gear_vbox: VBoxContainer = $RootHBox/InfoPanel/VBox/TabContent/TabGear/GearVBox
@onready var tab_rune: VBoxContainer = $RootHBox/InfoPanel/VBox/TabContent/TabRune
@onready var tab_star: VBoxContainer = $RootHBox/InfoPanel/VBox/TabContent/TabStar

@onready var power_card: PanelContainer = $RootHBox/InfoPanel/VBox/TabContent/TabStats/StatsVBox/PowerCard
@onready var power_value_label: Label = $RootHBox/InfoPanel/VBox/TabContent/TabStats/StatsVBox/PowerCard/Row/PowerValue
@onready var stat_grid: GridContainer = $RootHBox/InfoPanel/VBox/TabContent/TabStats/StatsVBox/StatGrid
@onready var set_card: PanelContainer = $RootHBox/InfoPanel/VBox/TabContent/TabStats/StatsVBox/SetCard
@onready var set_info_label: Label = $RootHBox/InfoPanel/VBox/TabContent/TabStats/StatsVBox/SetCard/VBox/SetInfoLabel
@onready var lore_card: PanelContainer = $RootHBox/InfoPanel/VBox/TabContent/TabStats/StatsVBox/LoreCard
@onready var lore_label: Label = $RootHBox/InfoPanel/VBox/TabContent/TabStats/StatsVBox/LoreCard/LoreLabel

@onready var ult_card: PanelContainer = $RootHBox/InfoPanel/VBox/TabContent/TabSkills/SkillsVBox/UltCard
@onready var ult_title_label: Label = $RootHBox/InfoPanel/VBox/TabContent/TabSkills/SkillsVBox/UltCard/VBox/UltTitle
@onready var ult_desc_label: Label = $RootHBox/InfoPanel/VBox/TabContent/TabSkills/SkillsVBox/UltCard/VBox/UltDesc
@onready var passive_card: PanelContainer = $RootHBox/InfoPanel/VBox/TabContent/TabSkills/SkillsVBox/PassiveCard
@onready var passive_desc_label: Label = $RootHBox/InfoPanel/VBox/TabContent/TabSkills/SkillsVBox/PassiveCard/VBox/PassiveDesc

@onready var rune_card: PanelContainer = $RootHBox/InfoPanel/VBox/TabContent/TabRune/RuneCard
@onready var rune_icon: TextureRect = $RootHBox/InfoPanel/VBox/TabContent/TabRune/RuneCard/VBox/RuneRow/RuneIcon
@onready var rune_label: Label = $RootHBox/InfoPanel/VBox/TabContent/TabRune/RuneCard/VBox/RuneRow/RuneLabel
@onready var rune_cycle_btn: Button = $RootHBox/InfoPanel/VBox/TabContent/TabRune/RuneCycleBtn

@onready var star_panel: PanelContainer = $RootHBox/InfoPanel/VBox/TabContent/TabStar/StarPanel
@onready var star_title_label: Label = $RootHBox/InfoPanel/VBox/TabContent/TabStar/StarPanel/VBox/StarTitle
@onready var star_visual_row: HBoxContainer = $RootHBox/InfoPanel/VBox/TabContent/TabStar/StarPanel/VBox/StarVisualRow
@onready var star_cost_label: Label = $RootHBox/InfoPanel/VBox/TabContent/TabStar/StarPanel/VBox/StarCostLabel
@onready var star_up_btn: Button = $RootHBox/InfoPanel/VBox/TabContent/TabStar/StarUpBtn

@onready var equip_picker: Control = $EquipPickerPopup


func _ready() -> void:
	visible = false
	UiThemeHelper.apply_heading_font(name_label, 32)
	UiThemeHelper.apply_heading_font(power_value_label, 32)
	UiThemeHelper.apply_heading_font(star_title_label, 30)

	back_btn.icon = AssetContract.get_svg_icon("ic_back")
	back_btn.expand_icon = true
	UiThemeHelper.apply_bronze_button(back_btn)
	UiThemeHelper.apply_bronze_button(prev_hero_btn)
	UiThemeHelper.apply_bronze_button(next_hero_btn)
	UiThemeHelper.apply_bronze_button(unequip_all_btn)
	UiThemeHelper.apply_teal_cta(level_up_btn)
	UiThemeHelper.apply_bronze_button(level_up5_btn)
	UiThemeHelper.apply_bronze_button(auto_equip_btn)
	UiThemeHelper.apply_teal_cta(star_up_btn)
	UiThemeHelper.apply_teal_cta(rune_cycle_btn)

	for gbtn: Button in [weapon_btn, armor_btn, helm_btn, boots_btn]:
		gbtn.custom_minimum_size = Vector2(114.0, 96.0)
		gbtn.clip_text = true
		gbtn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		gbtn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		gbtn.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		gbtn.expand_icon = true
		UiThemeHelper.apply_bronze_button(gbtn)

	UiThemeHelper.apply_dark_hud_panel(info_panel, 12)
	var sub_style: StyleBoxFlat = UiThemeHelper.make_panel_style(Color(0.06, 0.086, 0.145, 0.90), Color(0.851, 0.643, 0.255, 0.55), 10, 1, 10)
	for card_p: PanelContainer in [power_card, set_card, lore_card, ult_card, passive_card, rune_card]:
		card_p.add_theme_stylebox_override("panel", sub_style)
	UiThemeHelper.apply_parchment_panel(star_panel, 14)
	star_title_label.add_theme_color_override("font_color", UiThemeHelper.COL_INK_DARK)
	star_cost_label.add_theme_color_override("font_color", UiThemeHelper.COL_INK_MUTED)

	equip_picker.z_as_relative = false
	equip_picker.z_index = 90

	_build_stat_grid()
	_build_tabs()
	_build_rune_picker_dialog()

	back_btn.pressed.connect(_on_close_pressed)
	prev_hero_btn.pressed.connect(func() -> void: _step_hero(-1))
	next_hero_btn.pressed.connect(func() -> void: _step_hero(1))
	unequip_all_btn.pressed.connect(_on_unequip_all)
	level_up_btn.pressed.connect(_on_level_up_btn_pressed)
	level_up_btn.button_down.connect(_on_level_up_hold_start)
	level_up_btn.button_up.connect(_stop_level_up_hold)
	level_up_btn.mouse_exited.connect(_stop_level_up_hold)
	level_up5_btn.pressed.connect(func() -> void: _on_level_up(5))
	star_up_btn.pressed.connect(_on_star_up)
	weapon_btn.pressed.connect(func() -> void: _open_equip_picker(GameEnums.EquipSlot.WEAPON))
	armor_btn.pressed.connect(func() -> void: _open_equip_picker(GameEnums.EquipSlot.ARMOR))
	helm_btn.pressed.connect(func() -> void: _open_equip_picker(GameEnums.EquipSlot.HELM))
	boots_btn.pressed.connect(func() -> void: _open_equip_picker(GameEnums.EquipSlot.BOOTS))
	auto_equip_btn.pressed.connect(_on_auto_equip)
	rune_cycle_btn.pressed.connect(_open_rune_picker)
	equip_picker.connect("equipment_changed", _on_equipment_changed)
	GameState.resources_changed.connect(_on_external_state_changed)
	GameState.heroes_changed.connect(_on_external_state_changed)


func _build_stat_grid() -> void:
	var defs: Array[Dictionary] = [
		{"key": "hp", "label": "HP", "icon": "ic_hp"},
		{"key": "atk", "label": "ATK", "icon": "ic_atk"},
		{"key": "def", "label": "DEF", "icon": "ic_def"},
		{"key": "spd", "label": "SPD", "icon": "ic_spd"},
		{"key": "crit_rate", "label": "Chí mạng", "icon": "ic_crit"},
		{"key": "crit_dmg", "label": "STCM", "icon": "ic_star"},
	]
	for d: Dictionary in defs:
		var cell: PanelContainer = PanelContainer.new()
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell.add_theme_stylebox_override(
			"panel",
			UiThemeHelper.make_panel_style(Color(0.06, 0.086, 0.145, 0.88), Color(0.851, 0.643, 0.255, 0.38), 10, 1, 8)
		)
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		cell.add_child(row)

		var ic: TextureRect = TextureRect.new()
		ic.custom_minimum_size = Vector2(24.0, 24.0)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.texture = AssetContract.get_svg_icon(str(d["icon"]))
		row.add_child(ic)

		var nm: Label = Label.new()
		nm.text = str(d["label"])
		nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nm.add_theme_font_size_override("font_size", 20)
		nm.add_theme_color_override("font_color", Color(0.82, 0.84, 0.88, 1.0))
		row.add_child(nm)

		var val_l: Label = Label.new()
		val_l.text = "0"
		val_l.add_theme_font_size_override("font_size", 20)
		val_l.add_theme_color_override("font_color", UiThemeHelper.COL_PARCHMENT_BG)
		row.add_child(val_l)

		stat_grid.add_child(cell)
		_stat_value_labels[str(d["key"])] = val_l


var _skill_up_lbl: Label = null
var _skill_up_btn: Button = null
var _bonds_btn: Button = null
var _bonds_popup: Control = null


func _build_tabs() -> void:
	var tabs: Array[Dictionary] = [
		{"key": "stats", "label": "Chỉ Số"},
		{"key": "skills", "label": "Kỹ Năng"},
		{"key": "gear", "label": "Trang Bị"},
		{"key": "rune", "label": "Cổ Ngữ"},
		{"key": "star", "label": "Nâng Sao"},
	]
	_tab_bar_ctx = UiKit.make_tab_bar(tabs, _select_tab)
	for b_v: Variant in (_tab_bar_ctx.get("buttons", {}) as Dictionary).values():
		(b_v as Button).add_theme_font_size_override("font_size", 18)
	tab_bar_host.add_child(_tab_bar_ctx["row"] as Control)
	_setup_stage4_skill_and_bonds_ui()
	_select_tab("stats")


func _setup_stage4_skill_and_bonds_ui() -> void:
	# Nút Duyên Tướng trong Tab Chỉ Số
	_bonds_btn = Button.new()
	_bonds_btn.custom_minimum_size = Vector2(0.0, 50.0)
	_bonds_btn.add_theme_font_size_override("font_size", 18)
	_bonds_btn.icon = AssetContract.get_svg_icon("ic_star")
	_bonds_btn.expand_icon = true
	UiThemeHelper.apply_bronze_button(_bonds_btn)
	_bonds_btn.pressed.connect(_on_open_bonds_pressed)
	tab_stats.add_child(_bonds_btn)

	# Khu vực Nâng Cấp Kỹ Năng trong Tab Kỹ Năng
	var sk_box: PanelContainer = PanelContainer.new()
	sk_box.add_theme_stylebox_override(
		"panel",
		UiThemeHelper.make_panel_style(Color(0.06, 0.086, 0.145, 0.90), UiThemeHelper.COL_GOLD_BORDER, 10, 2, 10)
	)
	var svb: VBoxContainer = VBoxContainer.new()
	svb.add_theme_constant_override("separation", 8)
	sk_box.add_child(svb)

	_skill_up_lbl = Label.new()
	_skill_up_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_skill_up_lbl.add_theme_font_size_override("font_size", 17)
	_skill_up_lbl.add_theme_color_override("font_color", UiThemeHelper.COL_PARCHMENT_BG)
	svb.add_child(_skill_up_lbl)

	_skill_up_btn = Button.new()
	_skill_up_btn.custom_minimum_size = Vector2(0.0, 58.0)
	_skill_up_btn.add_theme_font_size_override("font_size", 19)
	UiThemeHelper.apply_teal_cta(_skill_up_btn)
	_skill_up_btn.pressed.connect(_on_skill_upgrade_pressed)
	svb.add_child(_skill_up_btn)
	tab_skills.add_child(sk_box)


func _on_open_bonds_pressed() -> void:
	if not GameState.is_feature_unlocked("bonds"):
		feedback_label.text = GameState.get_feature_lock_hint("bonds")
		feedback_label.add_theme_color_override("font_color", UiThemeHelper.COL_DANGER.lightened(0.25))
		return
	if _bonds_popup == null:
		var packed: PackedScene = load("res://scenes/components/bonds_popup.tscn") as PackedScene
		if packed != null:
			_bonds_popup = packed.instantiate() as Control
			add_child(_bonds_popup)
	if _bonds_popup != null and _bonds_popup.has_method("open_popup"):
		_bonds_popup.call("open_popup")


func _on_skill_upgrade_pressed() -> void:
	var chk: Dictionary = UpgradeSystem.can_upgrade_hero_skill(current_hero_id)
	if not bool(chk["ok"]):
		var shortage: String = str(chk.get("shortage", ""))
		if not shortage.is_empty():
			GameState.resource_shortage_requested.emit(shortage, str(chk["reason"]))
		feedback_label.text = str(chk["reason"])
		feedback_label.add_theme_color_override("font_color", UiThemeHelper.COL_DANGER.lightened(0.25))
		return
	var res: Dictionary = UpgradeSystem.upgrade_hero_skill(current_hero_id)
	feedback_label.text = str(res["message"])
	feedback_label.add_theme_color_override("font_color", Color(0.46, 0.96, 0.64, 1.0) if bool(res["ok"]) else UiThemeHelper.COL_DANGER.lightened(0.25))
	refresh()


func _select_tab(tab_key: String) -> void:
	_active_tab = tab_key
	if _tab_bar_ctx.has("set_active"):
		(_tab_bar_ctx["set_active"] as Callable).call(tab_key)
	tab_stats.visible = tab_key == "stats"
	tab_skills.visible = tab_key == "skills"
	tab_gear.visible = tab_key == "gear"
	tab_rune.visible = tab_key == "rune"
	tab_star.visible = tab_key == "star"


func _process(delta: float) -> void:
	if not _hold_lvl_active:
		return
	if not visible or level_up_btn.disabled:
		_stop_level_up_hold()
		return
	_hold_lvl_timer -= delta
	if _hold_lvl_timer <= 0.0:
		var chk: Dictionary = UpgradeSystem.can_level_up(current_hero_id)
		if not bool(chk.get("ok", false)):
			_stop_level_up_hold()
			return
		_hold_did_repeat = true
		_hold_lvl_timer = 0.12
		_on_level_up(1)


func _on_level_up_hold_start() -> void:
	_hold_lvl_active = true
	_hold_lvl_timer = 0.36
	_hold_did_repeat = false


func _stop_level_up_hold() -> void:
	_hold_lvl_active = false


func _on_level_up_btn_pressed() -> void:
	if _hold_did_repeat:
		_hold_did_repeat = false
		return
	_on_level_up(1)


func _populate_stars(container: HBoxContainer, count: int, icon_sz: float = 20.0) -> void:
	for c: Node in container.get_children():
		container.remove_child(c)
		c.queue_free()
	var tex: Texture2D = AssetContract.get_svg_icon("ic_star")
	for _i: int in range(maxi(0, count)):
		var ic: TextureRect = TextureRect.new()
		ic.custom_minimum_size = Vector2(icon_sz, icon_sz)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.texture = tex
		container.add_child(ic)


func _on_close_pressed() -> void:
	_stop_level_up_hold()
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
	_select_tab("stats")
	refresh()
	UiThemeHelper.pop_in_popup(self, root_hbox)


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

	prev_hero_btn.visible = _hero_cycle_list.size() > 1
	next_hero_btn.visible = _hero_cycle_list.size() > 1

	if inst != null:
		_populate_stars(star_box, inst.star, 20.0)
		sub_meta_label.text = "%s • %s • Lv.%d/%d" % [
			GameEnums.element_to_vi(def.element),
			GameEnums.class_to_vi(def.hero_class),
			inst.level,
			inst.get_max_level(),
		]
	else:
		_populate_stars(star_box, GameEnums.rarity_base_star(def.rarity), 20.0)
		sub_meta_label.text = "%s • %s • Chưa sở hữu" % [
			GameEnums.element_to_vi(def.element),
			GameEnums.class_to_vi(def.hero_class),
		]

	# Tab 1: Chỉ Số
	power_value_label.text = UiFormat.compact_number(stats.power)
	(_stat_value_labels["hp"] as Label).text = UiFormat.compact_number(stats.max_hp)
	(_stat_value_labels["atk"] as Label).text = UiFormat.compact_number(stats.atk)
	(_stat_value_labels["def"] as Label).text = UiFormat.compact_number(stats.def)
	(_stat_value_labels["spd"] as Label).text = str(stats.spd)
	(_stat_value_labels["crit_rate"] as Label).text = "%d%%" % int(round(stats.crit_rate * 100.0))
	(_stat_value_labels["crit_dmg"] as Label).text = "%d%%" % int(round(stats.crit_dmg * 100.0))

	set_info_label.text = stats.active_set_summary if not stats.active_set_summary.is_empty() else "Mặc 2/3/4 món cùng bộ để kích hoạt Set Bonus (+CRIT%, +HP%, +ATK%)."
	lore_label.text = "%s — %s" % [def.title, def.lore]

	# Tab 2: Kỹ Năng
	var sk_lv: int = inst.skill_level if inst != null else 1
	var sk_bonus_pct: int = (sk_lv - 1) * 10
	if skill != null:
		ult_title_label.text = "TUYỆT KỸ Lv.%d/%d: %s%s" % [
			sk_lv,
			HeroInstance.MAX_SKILL_LEVEL,
			skill.name,
			" (+%d%%)" % sk_bonus_pct if sk_bonus_pct > 0 else "",
		]
		ult_desc_label.text = skill.description
	else:
		ult_title_label.text = "TUYỆT KỸ (100 Nộ)"
		ult_desc_label.text = "Đang cập nhật."
	passive_desc_label.text = "\n".join(def.passive_notes) if not def.passive_notes.is_empty() else "Không có nội tại bổ sung."

	if _bonds_btn != null:
		var b_info: Dictionary = GameState.compute_active_bond_bonuses()
		_bonds_btn.text = "Duyên Tướng (%d/%d kích hoạt) — Xem & Cộng Toàn Đội" % [
			int(b_info.get("active_count", 0)),
			GameState.bond_defs.size(),
		] if GameState.is_feature_unlocked("bonds") else "Duyên Tướng (Khóa — Vượt Ải 1-8)"

	if _skill_up_lbl != null and _skill_up_btn != null:
		if inst == null:
			_skill_up_lbl.text = "Sở hữu tướng này để nâng cấp Tuyệt Kỹ (tối đa Lv.5 = +40% sát thương/hồi máu)."
			_skill_up_btn.text = "Chưa Sở Hữu"
			_skill_up_btn.disabled = true
			UiThemeHelper.apply_bronze_button(_skill_up_btn)
		elif not GameState.is_feature_unlocked("skill_upgrade"):
			_skill_up_lbl.text = GameState.get_feature_lock_hint("skill_upgrade")
			_skill_up_btn.text = "Khóa (Vượt Ải 1-8)"
			_skill_up_btn.disabled = true
			UiThemeHelper.apply_bronze_button(_skill_up_btn)
		elif inst.skill_level >= HeroInstance.MAX_SKILL_LEVEL:
			_skill_up_lbl.text = "Tuyệt kỹ đã đạt tối đa Lv.%d (+40%% hiệu lực, +6%% tỉ lệ hiệu ứng phụ)!" % HeroInstance.MAX_SKILL_LEVEL
			_skill_up_btn.text = "ĐÃ ĐẠT CẤP TỐI ĐA"
			_skill_up_btn.disabled = true
			UiThemeHelper.apply_bronze_button(_skill_up_btn)
		else:
			var s_chk: Dictionary = UpgradeSystem.can_upgrade_hero_skill(current_hero_id)
			var sh_req: int = int(s_chk.get("shards", 0))
			var sh_txt: String = " • %d Mảnh" % sh_req if sh_req > 0 else ""
			_skill_up_lbl.text = "Nâng lên Lv.%d (+%d%% hiệu lực): %s Vàng • %s EXP%s" % [
				inst.skill_level + 1,
				inst.skill_level * 10,
				UiFormat.compact_number(int(s_chk.get("gold", 0))),
				UiFormat.compact_number(int(s_chk.get("exp", 0))),
				sh_txt,
			]
			_skill_up_btn.text = "NÂNG TUYỆT KỸ Lv.%d → Lv.%d" % [inst.skill_level, inst.skill_level + 1]
			_skill_up_btn.disabled = false
			if bool(s_chk["ok"]):
				UiThemeHelper.apply_teal_cta(_skill_up_btn)
			else:
				UiThemeHelper.apply_bronze_button(_skill_up_btn)

	var owned: bool = inst != null
	upgrade_bar.visible = owned
	weapon_btn.disabled = not owned
	armor_btn.disabled = not owned
	helm_btn.disabled = not owned
	boots_btn.disabled = not owned
	rune_cycle_btn.disabled = not owned
	_refresh_gear_tab(inst, stats)

	var tab_btns: Dictionary = _tab_bar_ctx.get("buttons", {}) as Dictionary
	if owned:
		_refresh_upgrade_controls(inst)
	else:
		for gbtn: Button in [weapon_btn, armor_btn, helm_btn, boots_btn]:
			gbtn.icon = null
			UiThemeHelper.apply_rarity_frame(gbtn, GameEnums.Rarity.R, 0.0)
			var frame_n: Node = gbtn.get_node_or_null(UiThemeHelper.RARITY_FRAME_NODE_NAME)
			if frame_n != null:
				(frame_n as CanvasItem).visible = false
		weapon_btn.text = "Vũ Khí\nKhóa"
		armor_btn.text = "Giáp\nKhóa"
		helm_btn.text = "Mão Linh\nKhóa"
		boots_btn.text = "Giày\nKhóa"
		rune_icon.texture = null
		rune_label.text = "Cần sở hữu tướng để gắn Cổ Ngữ."
		_populate_stars(star_visual_row, GameEnums.rarity_base_star(def.rarity), 28.0)
		star_cost_label.text = "Triệu hồi tướng này để mở khóa Tiến Hóa Sao."
		star_up_btn.text = "Chưa Sở Hữu"
		star_up_btn.disabled = true
		if tab_btns.has("star"):
			UiThemeHelper.set_red_dot(tab_btns["star"] as Control, false)


func _refresh_upgrade_controls(inst: HeroInstance) -> void:
	var lv_check: Dictionary = UpgradeSystem.can_level_up(current_hero_id)
	if inst.level >= inst.get_max_level():
		level_cost_label.text = "Đạt tối đa Lv.%d/%d — Chuyển sang tab Nâng Sao!" % [inst.level, inst.get_max_level()]
		level_up_btn.disabled = true
		level_up5_btn.disabled = true
	else:
		var preview_str: String = _compute_next_level_delta_text(inst)
		level_cost_label.text = "Lv.%d: %s Vàng • %s EXP%s" % [
			inst.level + 1,
			UiFormat.compact_number(int(lv_check["gold_cost"])),
			UiFormat.compact_number(int(lv_check["exp_cost"])),
			preview_str,
		]
		level_up_btn.disabled = false
		level_up5_btn.disabled = false
		if bool(lv_check["ok"]):
			UiThemeHelper.apply_teal_cta(level_up_btn)
			UiThemeHelper.apply_teal_cta(level_up5_btn)
		else:
			UiThemeHelper.apply_bronze_button(level_up_btn)
			UiThemeHelper.apply_bronze_button(level_up5_btn)
	UiThemeHelper.set_red_dot(level_up_btn, bool(lv_check["ok"]), 14.0, -4.0, 4.0)

	# Tab 4: Nâng Sao
	_populate_stars(star_visual_row, inst.star, 28.0)
	var st_check: Dictionary = UpgradeSystem.can_star_up(current_hero_id)
	if inst.star >= HeroInstance.MAX_STAR:
		star_cost_label.text = "Đã đạt tối đa 6 Sao!\nBản sao trùng tự động chuyển thành Mảnh Linh Hồn."
		star_up_btn.text = "ĐÃ TỐI ĐA 6 SAO"
		star_up_btn.disabled = true
	else:
		star_cost_label.text = "Bản sao hiện có: %d / %d\nPhí Vàng: %s\nMở giới hạn cấp tối đa tiếp theo và tăng mạnh chỉ số." % [
			inst.dupes,
			int(st_check["dupe_cost"]),
			UiFormat.compact_number(int(st_check["gold_cost"])),
		]
		star_up_btn.text = "Nâng %d Sao → %d Sao" % [inst.star, inst.star + 1]
		star_up_btn.disabled = false
		if bool(st_check["ok"]):
			UiThemeHelper.apply_teal_cta(star_up_btn)
		else:
			UiThemeHelper.apply_bronze_button(star_up_btn)
	UiThemeHelper.set_red_dot(star_up_btn, bool(st_check["ok"]), 15.0, -4.0, 4.0)

	var tab_btns: Dictionary = _tab_bar_ctx.get("buttons", {}) as Dictionary
	if tab_btns.has("star"):
		UiThemeHelper.set_red_dot(tab_btns["star"] as Control, bool(st_check["ok"]), 12.0, -3.0, 3.0)

	_apply_slot_button(weapon_btn, inst, GameEnums.EquipSlot.WEAPON)
	_apply_slot_button(armor_btn, inst, GameEnums.EquipSlot.ARMOR)
	_apply_slot_button(helm_btn, inst, GameEnums.EquipSlot.HELM)
	_apply_slot_button(boots_btn, inst, GameEnums.EquipSlot.BOOTS)

	var has_open_gear: bool = false
	for sl: GameEnums.EquipSlot in [GameEnums.EquipSlot.WEAPON, GameEnums.EquipSlot.ARMOR, GameEnums.EquipSlot.HELM, GameEnums.EquipSlot.BOOTS]:
		if inst.get_equipped_uid(sl).is_empty() and not GameState.get_unequipped_for_slot(sl).is_empty():
			has_open_gear = true
			break
	UiThemeHelper.set_red_dot(auto_equip_btn, has_open_gear, 14.0, -4.0, 4.0)

	# Tab 3: Cổ Ngữ
	if inst.rune_id.is_empty() or not GameState.rune_defs.has(inst.rune_id):
		rune_icon.texture = null
		rune_label.text = "Chưa gắn Cổ Ngữ.\nNhấn nút bên dưới để chọn Cổ Ngữ đang sở hữu trong kho."
	else:
		var rdef: Dictionary = GameState.rune_defs[inst.rune_id] as Dictionary
		rune_icon.texture = GameState.get_rune_icon(inst.rune_id)
		rune_label.text = "[%s] %s\n%s" % [str(rdef.get("rarity", "SR")), str(rdef.get("name", "")), str(rdef.get("desc", ""))]


func _compute_next_level_delta_text(inst: HeroInstance) -> String:
	var def: HeroDefinition = GameState.get_hero_definition(current_hero_id)
	if def == null or inst == null or inst.level >= inst.get_max_level():
		return ""
	var eq_items: Array[EquipmentInstance] = []
	for sl: GameEnums.EquipSlot in [GameEnums.EquipSlot.WEAPON, GameEnums.EquipSlot.ARMOR, GameEnums.EquipSlot.HELM, GameEnums.EquipSlot.BOOTS]:
		var uid: String = inst.get_equipped_uid(sl)
		if not uid.is_empty() and GameState.equipments.has(uid):
			eq_items.append(GameState.equipments[uid] as EquipmentInstance)
	var rdef: Dictionary = GameState.rune_defs.get(inst.rune_id, {}) as Dictionary
	var cur_st: StatCalculator.HeroStats = StatCalculator.compute_stats(def, inst, eq_items, GameState.equip_defs, rdef)
	var nxt_inst: HeroInstance = HeroInstance.from_dict(inst.to_dict())
	nxt_inst.level = inst.level + 1
	var nxt_st: StatCalculator.HeroStats = StatCalculator.compute_stats(def, nxt_inst, eq_items, GameState.equip_defs, rdef)
	var d_hp: int = nxt_st.max_hp - cur_st.max_hp
	var d_atk: int = nxt_st.atk - cur_st.atk
	var d_def: int = nxt_st.def - cur_st.def
	return "  (+%d HP, +%d ATK, +%d DEF)" % [d_hp, d_atk, d_def]


func _refresh_gear_tab(inst: HeroInstance, stats: StatCalculator.HeroStats) -> void:
	for c: Node in gear_vbox.get_children():
		gear_vbox.remove_child(c)
		c.queue_free()
	var slots: Array[GameEnums.EquipSlot] = [
		GameEnums.EquipSlot.WEAPON,
		GameEnums.EquipSlot.ARMOR,
		GameEnums.EquipSlot.HELM,
		GameEnums.EquipSlot.BOOTS,
	]
	for sl: GameEnums.EquipSlot in slots:
		var card: PanelContainer = PanelContainer.new()
		card.add_theme_stylebox_override(
			"panel",
			UiThemeHelper.make_panel_style(Color(0.06, 0.086, 0.145, 0.90), Color(0.851, 0.643, 0.255, 0.50), 10, 1, 8)
		)
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		card.add_child(row)

		var uid: String = inst.get_equipped_uid(sl) if inst != null else ""
		var eq: EquipmentInstance = GameState.equipments.get(uid, null) as EquipmentInstance if not uid.is_empty() else null

		var ic: TextureRect = TextureRect.new()
		ic.custom_minimum_size = Vector2(52.0, 52.0)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		if eq != null:
			ic.texture = GameState.get_equipment_icon(eq.template_id)
		row.add_child(ic)

		var info: VBoxContainer = VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(info)

		var nm: Label = Label.new()
		nm.add_theme_font_size_override("font_size", 19)
		if eq != null:
			nm.text = "%s: [%s] %s" % [GameEnums.slot_to_vi(sl), GameEnums.rarity_to_string(eq.rarity), eq.get_display_name()]
			nm.add_theme_color_override("font_color", GameEnums.rarity_color(eq.rarity))
		else:
			nm.text = "%s: Chưa trang bị" % GameEnums.slot_to_vi(sl)
			nm.add_theme_color_override("font_color", Color(0.75, 0.78, 0.84, 1.0))
		info.add_child(nm)

		var st_l: Label = Label.new()
		st_l.add_theme_font_size_override("font_size", 17)
		st_l.add_theme_color_override("font_color", UiThemeHelper.COL_PARCHMENT_BG)
		st_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if eq != null:
			st_l.text = eq.get_stat_summary()
		else:
			var free_cnt: int = GameState.get_unequipped_for_slot(sl).size()
			st_l.text = "Có %d món sẵn trong Kho." % free_cnt if free_cnt > 0 else "Chưa có món trống trong Kho."
		info.add_child(st_l)

		var act: Button = Button.new()
		act.custom_minimum_size = Vector2(92.0, 56.0)
		act.add_theme_font_size_override("font_size", 18)
		act.text = "Đổi" if eq != null else "Lắp"
		act.disabled = inst == null
		if eq != null:
			UiThemeHelper.apply_bronze_button(act)
		else:
			UiThemeHelper.apply_teal_cta(act)
		var sl_copy: GameEnums.EquipSlot = sl
		act.pressed.connect(func() -> void: _open_equip_picker(sl_copy))
		row.add_child(act)

		gear_vbox.add_child(card)

	var set_lbl: Label = Label.new()
	set_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	set_lbl.add_theme_font_size_override("font_size", 18)
	set_lbl.add_theme_color_override("font_color", Color(0.55, 0.96, 0.72, 1.0))
	set_lbl.text = "Set Bonus: %s" % (stats.active_set_summary if not stats.active_set_summary.is_empty() else "Chưa kích hoạt (cần 2/3/4 món cùng bộ).")
	gear_vbox.add_child(set_lbl)


func _apply_slot_button(btn: Button, inst: HeroInstance, slot: GameEnums.EquipSlot) -> void:
	var slot_name: String = GameEnums.slot_to_vi(slot)
	var uid: String = inst.get_equipped_uid(slot)
	btn.expand_icon = true
	if uid.is_empty() or not GameState.equipments.has(uid):
		btn.icon = null
		var frame_n: Node = btn.get_node_or_null(UiThemeHelper.RARITY_FRAME_NODE_NAME)
		if frame_n != null:
			(frame_n as CanvasItem).visible = false
		var has_free: bool = not GameState.get_unequipped_for_slot(slot).is_empty()
		btn.text = "%s\n%s" % [slot_name, "+ Lắp" if has_free else "Trống"]
		UiThemeHelper.set_red_dot(btn, has_free, 12.0, -4.0, 4.0)
		return
	var eq: EquipmentInstance = GameState.equipments[uid] as EquipmentInstance
	if eq == null:
		btn.icon = null
		btn.text = "%s\nTrống" % slot_name
		UiThemeHelper.set_red_dot(btn, false)
		return
	btn.icon = GameState.get_equipment_icon(eq.template_id)
	btn.text = "%s" % GameEnums.rarity_to_string(eq.rarity)
	btn.tooltip_text = eq.name
	UiThemeHelper.apply_rarity_frame(btn, eq.rarity, 0.0)
	UiThemeHelper.set_red_dot(btn, false)


func _build_rune_picker_dialog() -> void:
	var pop: Dictionary = UiKit.make_popup("CHỌN CỔ NGỮ (KHO)", Vector2(680.0, 480.0), 92)
	_rune_picker_overlay = pop["overlay"] as Control
	_rune_picker_overlay.name = "RunePickerOverlay"
	_rune_picker_overlay.z_as_relative = false
	_rune_picker_panel = pop["panel"] as PanelContainer
	add_child(_rune_picker_overlay)

	var body: VBoxContainer = pop["body"] as VBoxContainer
	var sub_l: Label = Label.new()
	sub_l.text = "Rơi tại Boss Tháp Linh Giới, thưởng mùa Đấu Trường hoặc đổi ở Cửa Hàng."
	sub_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub_l.add_theme_font_size_override("font_size", 20)
	sub_l.add_theme_color_override("font_color", UiThemeHelper.COL_INK_MUTED)
	body.add_child(sub_l)

	var sc: ScrollContainer = ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(sc)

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
		var un_btn: Button = UiKit.make_button("Gỡ Cổ Ngữ Đang Gắn", "secondary", "", Vector2(0.0, 64.0))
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

		var card: PanelContainer = UiKit.make_panel("card", 10)
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		card.add_child(row)

		var ic: TextureRect = TextureRect.new()
		ic.custom_minimum_size = Vector2(56.0, 56.0)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.texture = GameState.get_rune_icon(rid)
		row.add_child(ic)

		var info: VBoxContainer = VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(info)

		var nm: Label = Label.new()
		nm.text = "[%s] %s (Sẵn: %d/%d)" % [rar_str, str(rdef.get("name", rid)), free_c, own_c]
		nm.add_theme_font_size_override("font_size", 20)
		nm.add_theme_color_override("font_color", UiThemeHelper.COL_INK_DARK)
		info.add_child(nm)

		var ds: Label = Label.new()
		ds.text = str(rdef.get("desc", ""))
		ds.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ds.add_theme_font_size_override("font_size", 18)
		ds.add_theme_color_override("font_color", UiThemeHelper.COL_INK_MUTED)
		info.add_child(ds)

		var act: Button = Button.new()
		act.custom_minimum_size = Vector2(116.0, 64.0)
		act.add_theme_font_size_override("font_size", 20)
		if is_cur:
			act.text = "Đang gắn"
			act.disabled = true
			UiThemeHelper.apply_bronze_button(act)
		elif free_c <= 0:
			act.text = "Hết sẵn"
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
		empty_l.add_theme_font_size_override("font_size", 20)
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
	if not is_inside_tree() or UiThemeHelper.is_reduce_motion(self):
		return
	if _pulse_tween != null and _pulse_tween.is_valid():
		_pulse_tween.kill()
	var def: HeroDefinition = GameState.get_hero_definition(current_hero_id)
	var el_col: Color = GameEnums.element_color(def.element) if def != null else UiThemeHelper.COL_GOLD_BORDER
	showcase_sil.pivot_offset = showcase_sil.size * 0.5
	showcase_sil.set_skill_glow(1.0, el_col)
	_pulse_tween = create_tween()
	if _pulse_tween == null:
		return
	_pulse_tween.set_parallel(true)
	_pulse_tween.tween_property(showcase_sil, "scale", Vector2(1.10, 1.10), 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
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
	feedback_label.add_theme_color_override("font_color", Color(0.45, 0.96, 0.64, 1.0) if ok else UiThemeHelper.COL_DANGER.lightened(0.25))
