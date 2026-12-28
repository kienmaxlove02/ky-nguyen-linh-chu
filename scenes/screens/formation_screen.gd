extends Control

signal prebattle_confirmed
signal prebattle_cancelled

var _is_prebattle: bool = false
var _selected_slot: int = 0
var _element_filter: int = -1
var _enemy_preview_units: Array[BattleUnit] = []

@onready var backdrop: FantasyBackdrop = $Backdrop
@onready var header_panel: PanelContainer = $VBox/HeaderPanel
@onready var back_btn: Button = $VBox/HeaderPanel/Row/BackBtn
@onready var title_label: Label = $VBox/HeaderPanel/Row/TitleLabel
@onready var power_vs_label: Label = $VBox/HeaderPanel/Row/PowerVsLabel

@onready var preset_23_btn: Button = $VBox/ArenaRow/LeftPresetRail/Preset23Btn
@onready var preset_32_btn: Button = $VBox/ArenaRow/LeftPresetRail/Preset32Btn
@onready var auto_fill_btn: Button = $VBox/ArenaRow/LeftPresetRail/AutoFillBtn
@onready var clear_btn: Button = $VBox/ArenaRow/LeftPresetRail/ClearBtn

@onready var player_back_col: VBoxContainer = $VBox/ArenaRow/PlayerSide/Columns/PlayerBackCol
@onready var player_front_col: VBoxContainer = $VBox/ArenaRow/PlayerSide/Columns/PlayerFrontCol
@onready var start_battle_btn: Button = $VBox/ArenaRow/CenterCol/StartBattleBtn
@onready var aura_label: Label = $VBox/ArenaRow/CenterCol/AuraPanel/AuraLabel

@onready var enemy_side: PanelContainer = $VBox/ArenaRow/EnemySide
@onready var enemy_front_col: VBoxContainer = $VBox/ArenaRow/EnemySide/Columns/EnemyFrontCol
@onready var enemy_back_col: VBoxContainer = $VBox/ArenaRow/EnemySide/Columns/EnemyBackCol

@onready var tray_panel: PanelContainer = $VBox/TrayPanel
@onready var filter_all_btn: Button = $VBox/TrayPanel/VBox/FilterRow/FilterAllBtn
@onready var filter_fire_btn: Button = $VBox/TrayPanel/VBox/FilterRow/FilterFireBtn
@onready var filter_wind_btn: Button = $VBox/TrayPanel/VBox/FilterRow/FilterWindBtn
@onready var filter_earth_btn: Button = $VBox/TrayPanel/VBox/FilterRow/FilterEarthBtn
@onready var filter_water_btn: Button = $VBox/TrayPanel/VBox/FilterRow/FilterWaterBtn
@onready var roster_hbox: HBoxContainer = $VBox/TrayPanel/VBox/Scroll/RosterHBox


func _ready() -> void:
	backdrop.set_backdrop("battle", "battle_arena")
	UiThemeHelper.apply_dark_hud_panel(header_panel, 8)
	UiThemeHelper.apply_parchment_panel(tray_panel, 8)
	UiThemeHelper.apply_bronze_button(back_btn)
	UiThemeHelper.apply_bronze_button(auto_fill_btn)
	UiThemeHelper.apply_bronze_button(clear_btn)
	UiThemeHelper.apply_teal_cta(start_battle_btn)

	back_btn.pressed.connect(func() -> void: prebattle_cancelled.emit())
	preset_23_btn.pressed.connect(func() -> void: GameState.set_formation_preset("2-3"))
	preset_32_btn.pressed.connect(func() -> void: GameState.set_formation_preset("3-2"))
	auto_fill_btn.pressed.connect(func() -> void: GameState.auto_fill_best_formation())
	clear_btn.pressed.connect(_on_clear_pressed)
	start_battle_btn.pressed.connect(_on_start_battle_pressed)

	filter_all_btn.pressed.connect(func() -> void: _set_filter(-1))
	filter_fire_btn.pressed.connect(func() -> void: _set_filter(GameEnums.Element.FIRE))
	filter_wind_btn.pressed.connect(func() -> void: _set_filter(GameEnums.Element.WIND))
	filter_earth_btn.pressed.connect(func() -> void: _set_filter(GameEnums.Element.EARTH))
	filter_water_btn.pressed.connect(func() -> void: _set_filter(GameEnums.Element.WATER))

	GameState.formation_changed.connect(refresh_ui)
	GameState.heroes_changed.connect(refresh_ui)
	GameState.state_loaded.connect(refresh_ui)

	setup_edit_mode()


func setup_edit_mode() -> void:
	_is_prebattle = false
	_enemy_preview_units.clear()
	back_btn.visible = false
	start_battle_btn.visible = false
	enemy_side.visible = false
	title_label.text = "ĐỘI HÌNH XUẤT TRẬN (5 TƯỚNG • 2 HÀNG)"
	refresh_ui()


func setup_prebattle_mode(
	stage_title: String,
	enemy_power: int,
	enemy_hint: String,
	enemy_units: Array[BattleUnit] = []
) -> void:
	_is_prebattle = true
	_enemy_preview_units = enemy_units.duplicate()
	back_btn.visible = true
	start_battle_btn.visible = true
	enemy_side.visible = true
	title_label.text = stage_title
	power_vs_label.set_meta("enemy_power", enemy_power)
	power_vs_label.set_meta("enemy_hint", enemy_hint)
	refresh_ui()


func _set_filter(el_val: int) -> void:
	_element_filter = el_val
	refresh_ui()


func refresh_ui() -> void:
	var my_power: int = GameState.get_formation_power()
	if _is_prebattle:
		var ep: int = int(power_vs_label.get_meta("enemy_power", 0))
		var eh: String = str(power_vs_label.get_meta("enemy_hint", ""))
		power_vs_label.text = "Đội Ta: %d LC   ⚔ VS ⚔   Đội Địch: %d LC (%s)" % [my_power, ep, eh]
	else:
		power_vs_label.text = "Tổng Lực Chiến: %d  •  Chọn ô rồi bấm tướng bên dưới" % my_power

	var preset: String = GameState.formation_preset
	preset_23_btn.disabled = preset == "2-3"
	preset_32_btn.disabled = preset == "3-2"
	if preset == "2-3":
		UiThemeHelper.apply_teal_cta(preset_23_btn)
		UiThemeHelper.apply_bronze_button(preset_32_btn)
	else:
		UiThemeHelper.apply_bronze_button(preset_23_btn)
		UiThemeHelper.apply_teal_cta(preset_32_btn)

	var aura: Dictionary = GameState.get_formation_aura()
	var aura_col: Color = Color(0.55, 0.98, 0.72, 1.0) if bool(aura["active"]) else Color(0.88, 0.82, 0.70, 1.0)
	aura_label.text = "AURA HỆ\n%s\n%s" % [str(aura["name"]), str(aura["summary"])]
	aura_label.add_theme_color_override("font_color", aura_col)

	_rebuild_player_slots(preset)
	if _is_prebattle:
		_rebuild_enemy_preview()
	_rebuild_roster_tray()
	start_battle_btn.disabled = my_power <= 0


func _rebuild_player_slots(preset: String) -> void:
	for c: Node in player_back_col.get_children():
		c.queue_free()
	for c: Node in player_front_col.get_children():
		c.queue_free()

	var b_hdr: Label = Label.new()
	b_hdr.text = "HÀNG SAU (+10% ATK)"
	b_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b_hdr.add_theme_color_override("font_color", Color(0.62, 0.88, 1.0, 1.0))
	b_hdr.add_theme_font_size_override("font_size", 14)
	player_back_col.add_child(b_hdr)

	var f_hdr: Label = Label.new()
	f_hdr.text = "HÀNG TRƯỚC (+15% HP)"
	f_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	f_hdr.add_theme_color_override("font_color", Color(1.0, 0.72, 0.50, 1.0))
	f_hdr.add_theme_font_size_override("font_size", 14)
	player_front_col.add_child(f_hdr)

	for s: int in FormationSynergy.get_back_slots(preset):
		player_back_col.add_child(_create_player_slot_btn(s, false))
	for s: int in FormationSynergy.get_front_slots(preset):
		player_front_col.add_child(_create_player_slot_btn(s, true))


func _create_player_slot_btn(slot_idx: int, is_front: bool) -> Button:
	var btn: Button = Button.new()
	btn.custom_minimum_size = Vector2(158, 72)
	btn.size_flags_vertical = Control.SIZE_EXPAND_FILL
	btn.clip_text = true
	btn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	btn.add_theme_font_size_override("font_size", 13)

	var hid: String = GameState.formation[slot_idx]
	var selected: bool = slot_idx == _selected_slot
	var border_col: Color = Color(0.24, 0.96, 0.90, 1.0) if selected else (
		Color(0.92, 0.54, 0.34, 1.0) if is_front else Color(0.46, 0.78, 0.98, 1.0)
	)
	var bg_col: Color = Color(0.18, 0.14, 0.11, 0.92)

	if not hid.is_empty() and GameState.has_hero(hid):
		var def: HeroDefinition = GameState.get_hero_definition(hid)
		var inst: HeroInstance = GameState.get_hero_instance(hid)
		var stats: StatCalculator.HeroStats = GameState.get_hero_stats(hid)
		var el_col: Color = GameEnums.element_color(def.element)
		bg_col = Color(el_col.r * 0.30, el_col.g * 0.30, el_col.b * 0.30, 0.95)
		btn.icon = GameState.get_hero_portrait_texture(hid)
		btn.expand_icon = true
		btn.text = "Ô %d • %s\n[%s] Lv.%d\nLC: %d" % [
			slot_idx + 1, def.name, GameEnums.element_to_vi(def.element), inst.level, stats.power
		]
	else:
		btn.text = "Ô %d (%s)\n[ + Chọn Tướng ]" % [slot_idx + 1, "Trước" if is_front else "Sau"]

	var st_box: StyleBoxFlat = UiThemeHelper.make_panel_style(bg_col, border_col, 10, 3 if selected else 2, 6)
	btn.add_theme_stylebox_override("normal", st_box)
	btn.add_theme_stylebox_override("hover", UiThemeHelper.make_panel_style(bg_col.lightened(0.1), border_col, 10, 3, 6))
	btn.add_theme_stylebox_override("pressed", st_box)

	var idx_copy: int = slot_idx
	btn.pressed.connect(func() -> void: _on_slot_clicked(idx_copy))
	return btn


func _rebuild_enemy_preview() -> void:
	for c: Node in enemy_front_col.get_children():
		c.queue_free()
	for c: Node in enemy_back_col.get_children():
		c.queue_free()

	var f_hdr: Label = Label.new()
	f_hdr.text = "ĐỊCH • TRƯỚC"
	f_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	f_hdr.add_theme_color_override("font_color", Color(1.0, 0.56, 0.50, 1.0))
	f_hdr.add_theme_font_size_override("font_size", 14)
	enemy_front_col.add_child(f_hdr)

	var b_hdr: Label = Label.new()
	b_hdr.text = "ĐỊCH • SAU"
	b_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b_hdr.add_theme_color_override("font_color", Color(1.0, 0.56, 0.50, 1.0))
	b_hdr.add_theme_font_size_override("font_size", 14)
	enemy_back_col.add_child(b_hdr)

	var by_slot: Dictionary = {}
	for eu: BattleUnit in _enemy_preview_units:
		by_slot[eu.slot] = eu

	for s: int in [0, 1]:
		enemy_front_col.add_child(_create_enemy_slot_card(by_slot.get(s, null) as BattleUnit, s))
	for s: int in [2, 3, 4]:
		enemy_back_col.add_child(_create_enemy_slot_card(by_slot.get(s, null) as BattleUnit, s))


func _create_enemy_slot_card(unit: BattleUnit, slot_idx: int) -> PanelContainer:
	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = Vector2(148, 72)
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var lbl: Label = Label.new()
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.add_theme_font_size_override("font_size", 13)

	if unit != null:
		var el_col: Color = GameEnums.element_color(unit.element)
		var border: Color = Color(1.0, 0.84, 0.28, 1.0) if unit.is_boss else el_col
		panel.add_theme_stylebox_override("panel", UiThemeHelper.make_panel_style(Color(0.24, 0.13, 0.14, 0.94), border, 10, 3 if unit.is_boss else 2, 6))
		var b_tag: String = "★BOSS " if unit.is_boss else ""
		lbl.text = "%s%s\n[%s %s] Lv.%d" % [b_tag, unit.name, GameEnums.element_to_vi(unit.element), GameEnums.class_badge(unit.hero_class), unit.level]
	else:
		panel.add_theme_stylebox_override("panel", UiThemeHelper.make_panel_style(Color(0.14, 0.11, 0.11, 0.45), Color(0.35, 0.28, 0.28, 0.5), 10, 1, 6))
		lbl.text = "Ô %d (Trống)" % (slot_idx + 1)
		lbl.add_theme_color_override("font_color", Color(0.6, 0.56, 0.56, 0.7))

	panel.add_child(lbl)
	return panel


func _rebuild_roster_tray() -> void:
	filter_all_btn.disabled = _element_filter == -1
	filter_fire_btn.disabled = _element_filter == GameEnums.Element.FIRE
	filter_wind_btn.disabled = _element_filter == GameEnums.Element.WIND
	filter_earth_btn.disabled = _element_filter == GameEnums.Element.EARTH
	filter_water_btn.disabled = _element_filter == GameEnums.Element.WATER

	for c: Node in roster_hbox.get_children():
		c.queue_free()

	var owned_list: Array[HeroDefinition] = []
	for def: HeroDefinition in GameState.get_all_hero_definitions():
		if not GameState.has_hero(def.id):
			continue
		if _element_filter != -1 and int(def.element) != _element_filter:
			continue
		owned_list.append(def)

	owned_list.sort_custom(func(a: HeroDefinition, b: HeroDefinition) -> bool:
		return GameState.get_hero_stats(a.id).power > GameState.get_hero_stats(b.id).power
	)

	for def: HeroDefinition in owned_list:
		var inst: HeroInstance = GameState.get_hero_instance(def.id)
		var stats: StatCalculator.HeroStats = GameState.get_hero_stats(def.id)
		var in_slot: int = GameState.formation.find(def.id)

		var btn: Button = Button.new()
		btn.custom_minimum_size = Vector2(174, 96)
		btn.clip_text = true
		btn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		btn.icon = GameState.get_hero_portrait_texture(def.id)
		btn.expand_icon = true
		btn.add_theme_font_size_override("font_size", 12)
		var mark: String = " ✓Ô%d" % (in_slot + 1) if in_slot != -1 else ""
		btn.text = "[%s] %s%s\n%s\n%s Lv.%d • LC:%d" % [
			GameEnums.rarity_to_string(def.rarity),
			GameEnums.element_to_vi(def.element),
			mark,
			def.name,
			"★".repeat(inst.star),
			inst.level,
			stats.power,
		]
		var rar_col: Color = GameEnums.rarity_color(def.rarity)
		var bg_c: Color = Color(0.14, 0.38, 0.36, 1.0) if in_slot != -1 else Color(0.22, 0.17, 0.13, 1.0)
		var border_c: Color = Color(0.24, 0.94, 0.88, 1.0) if in_slot != -1 else rar_col
		var sbox: StyleBoxFlat = UiThemeHelper.make_panel_style(bg_c, border_c, 8, 2, 6)
		btn.add_theme_stylebox_override("normal", sbox)
		btn.add_theme_stylebox_override("hover", UiThemeHelper.make_panel_style(bg_c.lightened(0.1), border_c, 8, 2, 6))
		btn.add_theme_stylebox_override("pressed", sbox)

		var hid_copy: String = def.id
		btn.pressed.connect(func() -> void: _on_hero_picked(hid_copy))
		roster_hbox.add_child(btn)


func _on_slot_clicked(slot_idx: int) -> void:
	if _selected_slot == slot_idx and not GameState.formation[slot_idx].is_empty():
		GameState.set_formation_slot(slot_idx, "")
		SaveManager.save_game()
	else:
		_selected_slot = slot_idx
		refresh_ui()


func _on_hero_picked(hero_id: String) -> void:
	var existing: int = GameState.formation.find(hero_id)
	if existing == _selected_slot:
		GameState.set_formation_slot(_selected_slot, "")
	else:
		GameState.set_formation_slot(_selected_slot, hero_id)
		var next_empty: int = GameState.formation.find("")
		if next_empty != -1:
			_selected_slot = next_empty
	SaveManager.save_game()


func _on_clear_pressed() -> void:
	GameState.formation = ["", "", "", "", ""]
	_selected_slot = 0
	GameState.formation_changed.emit()
	SaveManager.save_game()


func _on_start_battle_pressed() -> void:
	if GameState.get_formation_power() > 0:
		prebattle_confirmed.emit()
