extends Control

signal prebattle_confirmed
signal prebattle_cancelled

var _is_prebattle: bool = false
var _selected_slot: int = 0
var _element_filter: int = -1

@onready var header_panel: PanelContainer = $VBox/HeaderPanel
@onready var back_btn: Button = $VBox/HeaderPanel/Row/BackBtn
@onready var title_label: Label = $VBox/HeaderPanel/Row/TitleBox/TitleLabel
@onready var power_vs_label: Label = $VBox/HeaderPanel/Row/TitleBox/PowerVsLabel

@onready var aura_panel: PanelContainer = $VBox/AuraPanel
@onready var aura_label: Label = $VBox/AuraPanel/Row/AuraLabel
@onready var preset_23_btn: Button = $VBox/AuraPanel/Row/Preset23Btn
@onready var preset_32_btn: Button = $VBox/AuraPanel/Row/Preset32Btn

@onready var board_panel: PanelContainer = $VBox/BoardPanel
@onready var front_label: Label = $VBox/BoardPanel/VBox/FrontLabel
@onready var front_row: HBoxContainer = $VBox/BoardPanel/VBox/FrontRow
@onready var back_label: Label = $VBox/BoardPanel/VBox/BackLabel
@onready var back_row: HBoxContainer = $VBox/BoardPanel/VBox/BackRow

@onready var action_row: HBoxContainer = $VBox/ActionRow
@onready var auto_fill_btn: Button = $VBox/ActionRow/AutoFillBtn
@onready var clear_btn: Button = $VBox/ActionRow/ClearBtn
@onready var start_battle_btn: Button = $VBox/ActionRow/StartBattleBtn

@onready var roster_panel: PanelContainer = $VBox/RosterPanel
@onready var filter_all_btn: Button = $VBox/RosterPanel/VBox/FilterRow/FilterAllBtn
@onready var filter_fire_btn: Button = $VBox/RosterPanel/VBox/FilterRow/FilterFireBtn
@onready var filter_wind_btn: Button = $VBox/RosterPanel/VBox/FilterRow/FilterWindBtn
@onready var filter_earth_btn: Button = $VBox/RosterPanel/VBox/FilterRow/FilterEarthBtn
@onready var filter_water_btn: Button = $VBox/RosterPanel/VBox/FilterRow/FilterWaterBtn
@onready var roster_grid: GridContainer = $VBox/RosterPanel/VBox/Scroll/RosterGrid


func _ready() -> void:
	UiThemeHelper.apply_dark_hud_panel(header_panel, 10)
	UiThemeHelper.apply_dark_hud_panel(aura_panel, 8)
	UiThemeHelper.apply_dark_hud_panel(board_panel, 10)
	UiThemeHelper.apply_parchment_panel(roster_panel, 10)
	UiThemeHelper.apply_bronze_button(auto_fill_btn)
	UiThemeHelper.apply_bronze_button(clear_btn)
	UiThemeHelper.apply_teal_cta(start_battle_btn)
	UiThemeHelper.apply_bronze_button(back_btn)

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
	back_btn.visible = false
	start_battle_btn.visible = false
	title_label.text = "ĐỘI HÌNH XUẤT TRẬN (5 TƯỚNG • 2 HÀNG)"
	refresh_ui()


func setup_prebattle_mode(stage_title: String, enemy_power: int, enemy_hint: String) -> void:
	_is_prebattle = true
	back_btn.visible = true
	start_battle_btn.visible = true
	title_label.text = "CHUẨN BỊ RA TRẬN • %s" % stage_title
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
		power_vs_label.text = "Đội Ta: %d LC   VS   Đội Địch: %d LC  (%s)" % [my_power, ep, eh]
	else:
		power_vs_label.text = "Tổng Lực Chiến: %d  •  Bấm ô đội hình rồi chọn tướng bên dưới" % my_power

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
	var aura_col: Color = Color(0.55, 0.96, 0.72, 1.0) if bool(aura["active"]) else Color(0.86, 0.80, 0.68, 1.0)
	aura_label.text = "Cộng hưởng: %s\n%s" % [str(aura["name"]), str(aura["summary"])]
	aura_label.add_theme_color_override("font_color", aura_col)

	_rebuild_board_slots(preset)
	_rebuild_roster_grid()
	start_battle_btn.disabled = my_power <= 0


func _rebuild_board_slots(preset: String) -> void:
	for c: Node in front_row.get_children():
		c.queue_free()
	for c: Node in back_row.get_children():
		c.queue_free()

	var f_slots: Array[int] = FormationSynergy.get_front_slots(preset)
	var b_slots: Array[int] = FormationSynergy.get_back_slots(preset)
	front_label.text = "HÀNG TRƯỚC (%d ô • Chịu đòn chính • +15%% HP)" % f_slots.size()
	back_label.text = "HÀNG SAU (%d ô • Chủ lực & Hỗ trợ • +10%% ATK)" % b_slots.size()

	for s: int in f_slots:
		front_row.add_child(_create_slot_button(s, true))
	for s: int in b_slots:
		back_row.add_child(_create_slot_button(s, false))


func _create_slot_button(slot_idx: int, is_front: bool) -> Button:
	var btn: Button = Button.new()
	btn.custom_minimum_size = Vector2(190, 96)
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.add_theme_font_size_override("font_size", 15)

	var hid: String = GameState.formation[slot_idx]
	var selected: bool = slot_idx == _selected_slot
	var border_col: Color = Color(0.24, 0.94, 0.88, 1.0) if selected else (
		Color(0.88, 0.52, 0.34, 1.0) if is_front else Color(0.46, 0.74, 0.96, 1.0)
	)
	var bg_col: Color = Color(0.20, 0.16, 0.12, 1.0)

	if not hid.is_empty() and GameState.has_hero(hid):
		var def: HeroDefinition = GameState.get_hero_definition(hid)
		var inst: HeroInstance = GameState.get_hero_instance(hid)
		var stats: StatCalculator.HeroStats = GameState.get_hero_stats(hid)
		var el_col: Color = GameEnums.element_color(def.element)
		bg_col = Color(el_col.r * 0.28, el_col.g * 0.28, el_col.b * 0.28, 1.0)
		btn.text = "Ô %d • %s\n[%s %s] Lv.%d\nLC: %d" % [
			slot_idx + 1,
			def.name,
			GameEnums.element_to_vi(def.element),
			GameEnums.class_badge(def.hero_class),
			inst.level,
			stats.power,
		]
	else:
		btn.text = "Ô %d (%s)\n[ + Chọn tướng ]" % [slot_idx + 1, "Trước" if is_front else "Sau"]

	var st_box: StyleBoxFlat = UiThemeHelper.make_panel_style(bg_col, border_col, 10, 3 if selected else 2, 6)
	btn.add_theme_stylebox_override("normal", st_box)
	btn.add_theme_stylebox_override("hover", UiThemeHelper.make_panel_style(bg_col.lightened(0.08), border_col, 10, 3, 6))
	btn.add_theme_stylebox_override("pressed", st_box)

	var idx_copy: int = slot_idx
	btn.pressed.connect(func() -> void: _on_slot_clicked(idx_copy))
	return btn


func _rebuild_roster_grid() -> void:
	filter_all_btn.disabled = _element_filter == -1
	filter_fire_btn.disabled = _element_filter == GameEnums.Element.FIRE
	filter_wind_btn.disabled = _element_filter == GameEnums.Element.WIND
	filter_earth_btn.disabled = _element_filter == GameEnums.Element.EARTH
	filter_water_btn.disabled = _element_filter == GameEnums.Element.WATER

	for c: Node in roster_grid.get_children():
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
		btn.custom_minimum_size = Vector2(200, 96)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.add_theme_font_size_override("font_size", 14)

		var mark: String = "  ✓ Ô %d" % (in_slot + 1) if in_slot != -1 else ""
		btn.text = "[%s] %s%s\n%s %s • Lv.%d\n%s • LC:%d" % [
			GameEnums.rarity_to_string(def.rarity),
			GameEnums.element_to_vi(def.element),
			mark,
			def.name,
			GameEnums.class_badge(def.hero_class),
			inst.level,
			"★".repeat(inst.star),
			stats.power,
		]

		var rar_col: Color = GameEnums.rarity_color(def.rarity)
		var bg_c: Color = Color(0.14, 0.36, 0.34, 1.0) if in_slot != -1 else Color(0.22, 0.17, 0.13, 1.0)
		var border_c: Color = Color(0.24, 0.90, 0.84, 1.0) if in_slot != -1 else rar_col
		var sbox: StyleBoxFlat = UiThemeHelper.make_panel_style(bg_c, border_c, 8, 2, 6)
		btn.add_theme_stylebox_override("normal", sbox)
		btn.add_theme_stylebox_override("hover", UiThemeHelper.make_panel_style(bg_c.lightened(0.1), border_c, 8, 2, 6))
		btn.add_theme_stylebox_override("pressed", sbox)

		var hid_copy: String = def.id
		btn.pressed.connect(func() -> void: _on_hero_picked(hid_copy))
		roster_grid.add_child(btn)


func _on_slot_clicked(slot_idx: int) -> void:
	if _selected_slot == slot_idx and not GameState.formation[slot_idx].is_empty():
		# Bấm lại ô đang chọn -> gỡ tướng khỏi ô đó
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
		# Tự chuyển con trỏ sang ô trống kế tiếp cho tiện xếp nhanh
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
