extends Control

signal prebattle_confirmed
signal prebattle_cancelled

var _is_prebattle: bool = false
var _selected_slot: int = 0
var _active_team_slot: int = 0
var _element_filter: int = -1
var _enemy_preview_units: Array[BattleUnit] = []
var _enemy_preview_title: String = ""

@onready var backdrop: FantasyBackdrop = $Backdrop
@onready var header_panel: PanelContainer = $VBox/HeaderPanel
@onready var back_btn: Button = $VBox/HeaderPanel/Row/BackBtn
@onready var title_label: Label = $VBox/HeaderPanel/Row/TitleLabel
@onready var power_vs_label: Label = $VBox/HeaderPanel/Row/PowerVsLabel

@onready var preset_23_btn: Button = $VBox/ArenaRow/LeftPresetRail/ShapeRow/Preset23Btn
@onready var preset_32_btn: Button = $VBox/ArenaRow/LeftPresetRail/ShapeRow/Preset32Btn
@onready var team1_btn: Button = $VBox/ArenaRow/LeftPresetRail/TeamSlotRow/Team1Btn
@onready var team2_btn: Button = $VBox/ArenaRow/LeftPresetRail/TeamSlotRow/Team2Btn
@onready var team3_btn: Button = $VBox/ArenaRow/LeftPresetRail/TeamSlotRow/Team3Btn
@onready var save_team_btn: Button = $VBox/ArenaRow/LeftPresetRail/SaveTeamBtn
@onready var auto_fill_btn: Button = $VBox/ArenaRow/LeftPresetRail/AutoFillBtn
@onready var clear_btn: Button = $VBox/ArenaRow/LeftPresetRail/ClearBtn

@onready var player_side: PanelContainer = $VBox/ArenaRow/PlayerSide
@onready var player_back_col: VBoxContainer = $VBox/ArenaRow/PlayerSide/Columns/PlayerBackCol
@onready var player_front_col: VBoxContainer = $VBox/ArenaRow/PlayerSide/Columns/PlayerFrontCol
@onready var matchup_panel: PanelContainer = $VBox/ArenaRow/CenterCol/MatchupPanel
@onready var matchup_label: Label = $VBox/ArenaRow/CenterCol/MatchupPanel/MatchupLabel
@onready var aura_panel: PanelContainer = $VBox/ArenaRow/CenterCol/AuraPanel
@onready var aura_label: Label = $VBox/ArenaRow/CenterCol/AuraPanel/AuraLabel
@onready var start_battle_btn: Button = $VBox/ArenaRow/CenterCol/StartBattleBtn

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
	UiThemeHelper.apply_dark_hud_panel(player_side, 8)
	UiThemeHelper.apply_dark_hud_panel(enemy_side, 8)
	UiThemeHelper.apply_dark_hud_panel(matchup_panel, 8)
	UiThemeHelper.apply_dark_hud_panel(aura_panel, 8)
	UiThemeHelper.apply_dark_hud_panel(tray_panel, 8)

	UiThemeHelper.apply_heading_font(title_label, 26)
	back_btn.icon = AssetContract.get_svg_icon("ic_back")
	back_btn.expand_icon = true
	start_battle_btn.icon = AssetContract.get_svg_icon("ic_campaign")
	start_battle_btn.expand_icon = true

	UiThemeHelper.apply_bronze_button(back_btn)
	UiThemeHelper.apply_bronze_button(save_team_btn)
	UiThemeHelper.apply_bronze_button(auto_fill_btn)
	UiThemeHelper.apply_danger_button(clear_btn)
	UiThemeHelper.apply_teal_cta(start_battle_btn)

	filter_fire_btn.icon = GameState.get_element_icon(GameEnums.Element.FIRE)
	filter_wind_btn.icon = GameState.get_element_icon(GameEnums.Element.WIND)
	filter_earth_btn.icon = GameState.get_element_icon(GameEnums.Element.EARTH)
	filter_water_btn.icon = GameState.get_element_icon(GameEnums.Element.WATER)
	for fb: Button in [filter_all_btn, filter_fire_btn, filter_wind_btn, filter_earth_btn, filter_water_btn]:
		fb.expand_icon = true
		UiThemeHelper.apply_bronze_button(fb)

	back_btn.pressed.connect(func() -> void: prebattle_cancelled.emit())
	preset_23_btn.pressed.connect(func() -> void: GameState.set_formation_preset("2-3"))
	preset_32_btn.pressed.connect(func() -> void: GameState.set_formation_preset("3-2"))
	team1_btn.pressed.connect(func() -> void: _select_team_preset(0))
	team2_btn.pressed.connect(func() -> void: _select_team_preset(1))
	team3_btn.pressed.connect(func() -> void: _select_team_preset(2))
	save_team_btn.pressed.connect(_on_save_team_pressed)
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
	var next_id: int = GameState.get_next_campaign_stage_id()
	var st_def: StageDefinition = GameState.get_stage_definition(next_id)
	if st_def != null:
		_enemy_preview_units = BattleEngine.build_enemy_units_from_stage(st_def)
		_enemy_preview_title = "Ải %s" % st_def.code
	else:
		_enemy_preview_title = "Địch"
	back_btn.visible = false
	start_battle_btn.visible = false
	enemy_side.visible = not _enemy_preview_units.is_empty()
	title_label.text = "ĐỘI HÌNH XUẤT TRẬN"
	refresh_ui()


func setup_prebattle_mode(
	stage_title: String,
	enemy_power: int,
	enemy_hint: String,
	enemy_units: Array[BattleUnit] = []
) -> void:
	_is_prebattle = true
	_enemy_preview_units = enemy_units.duplicate()
	_enemy_preview_title = stage_title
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


func _select_team_preset(idx: int) -> void:
	_active_team_slot = idx
	if GameState.apply_formation_preset(idx):
		UiKit.show_toast(self, "Đã nạp Đội mẫu %d!" % (idx + 1), Color(0.50, 0.96, 0.72, 1.0))
	else:
		UiKit.show_toast(self, "Đội mẫu %d đang trống — bấm 'Lưu Đội %d' để lưu." % [idx + 1, idx + 1], UiThemeHelper.COL_PARCHMENT_BG)
	refresh_ui()


func _on_save_team_pressed() -> void:
	GameState.save_formation_preset(_active_team_slot)
	UiKit.show_toast(self, "Đã lưu đội hình vào Đội %d!" % (_active_team_slot + 1), UiThemeHelper.COL_GOLD_BORDER)
	refresh_ui()


func refresh_ui() -> void:
	GameState.ensure_saved_formations()
	var my_power: int = GameState.get_formation_power()
	if _is_prebattle:
		var ep: int = int(power_vs_label.get_meta("enemy_power", 0))
		power_vs_label.text = "Ta: %s LC  VS  Địch: %s LC" % [UiFormat.compact_number(my_power), UiFormat.compact_number(ep)]
	else:
		power_vs_label.text = "Lực Chiến: %s  •  Địch xem trước: %s" % [UiFormat.compact_number(my_power), _enemy_preview_title]

	var preset: String = GameState.formation_preset
	preset_23_btn.disabled = preset == "2-3"
	preset_32_btn.disabled = preset == "3-2"
	if preset == "2-3":
		UiThemeHelper.apply_teal_cta(preset_23_btn)
		UiThemeHelper.apply_bronze_button(preset_32_btn)
	else:
		UiThemeHelper.apply_bronze_button(preset_23_btn)
		UiThemeHelper.apply_teal_cta(preset_32_btn)

	var t_btns: Array[Button] = [team1_btn, team2_btn, team3_btn]
	for i: int in range(t_btns.size()):
		if i == _active_team_slot:
			UiThemeHelper.apply_teal_cta(t_btns[i])
		else:
			UiThemeHelper.apply_bronze_button(t_btns[i])
	save_team_btn.text = "Lưu Đội %d" % (_active_team_slot + 1)

	var aura: Dictionary = GameState.get_formation_aura()
	var aura_col: Color = Color(0.55, 0.98, 0.72, 1.0) if bool(aura["active"]) else UiThemeHelper.COL_PARCHMENT_BG
	aura_label.text = "CỘNG HƯỞNG HỆ\n%s\n%s" % [str(aura["name"]), str(aura["summary"])]
	aura_label.add_theme_color_override("font_color", aura_col)

	_update_matchup_label()
	_rebuild_player_slots(preset)
	if enemy_side.visible:
		_rebuild_enemy_preview()
	_rebuild_roster_tray()
	start_battle_btn.disabled = my_power <= 0


func _update_matchup_label() -> void:
	var base_cycle: String = "Khắc hệ (+25% ST):\nHỏa > Phong > Địa > Thủy > Hỏa"
	if _enemy_preview_units.is_empty():
		matchup_label.text = base_cycle
		matchup_label.add_theme_color_override("font_color", UiThemeHelper.COL_PARCHMENT_BG)
		return
	var adv: int = 0
	var disadv: int = 0
	for hid: String in GameState.formation:
		if hid.is_empty():
			continue
		var def: HeroDefinition = GameState.get_hero_definition(hid)
		if def == null:
			continue
		for eu: BattleUnit in _enemy_preview_units:
			var mult: float = GameEnums.element_multiplier(def.element, eu.element)
			if mult > 1.05:
				adv += 1
			elif mult < 0.95:
				disadv += 1
	if adv > disadv:
		matchup_label.text = "%s\nLợi thế: Khắc chế đội địch!" % base_cycle
		matchup_label.add_theme_color_override("font_color", Color(0.48, 0.96, 0.68, 1.0))
	elif disadv > adv:
		matchup_label.text = "%s\nCảnh báo: Bị địch khắc hệ!" % base_cycle
		matchup_label.add_theme_color_override("font_color", Color(1.0, 0.54, 0.48, 1.0))
	else:
		matchup_label.text = "%s\nTương quan hệ: Cân bằng" % base_cycle
		matchup_label.add_theme_color_override("font_color", UiThemeHelper.COL_PARCHMENT_BG)


func _rebuild_player_slots(preset: String) -> void:
	for c: Node in player_back_col.get_children():
		c.queue_free()
	for c: Node in player_front_col.get_children():
		c.queue_free()

	var b_hdr: Label = Label.new()
	b_hdr.text = "SAU (+10% ATK)"
	b_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b_hdr.add_theme_color_override("font_color", Color(0.62, 0.88, 1.0, 1.0))
	b_hdr.add_theme_font_size_override("font_size", 16)
	player_back_col.add_child(b_hdr)

	var f_hdr: Label = Label.new()
	f_hdr.text = "TRƯỚC (+15% HP)"
	f_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	f_hdr.add_theme_color_override("font_color", UiThemeHelper.COL_GOLD_BORDER)
	f_hdr.add_theme_font_size_override("font_size", 16)
	player_front_col.add_child(f_hdr)

	for s: int in FormationSynergy.get_back_slots(preset):
		player_back_col.add_child(_create_player_slot_btn(s, false))
	for s: int in FormationSynergy.get_front_slots(preset):
		player_front_col.add_child(_create_player_slot_btn(s, true))


func _create_player_slot_btn(slot_idx: int, is_front: bool) -> FormationDragButton:
	var btn: FormationDragButton = FormationDragButton.new()
	btn.drag_kind = "slot"
	btn.slot_index = slot_idx
	btn.allow_drop = true
	btn.custom_minimum_size = Vector2(156, 76)
	btn.size_flags_vertical = Control.SIZE_EXPAND_FILL
	btn.clip_text = true
	btn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	btn.add_theme_font_size_override("font_size", 15)

	var hid: String = GameState.formation[slot_idx]
	btn.hero_id = hid
	var selected: bool = slot_idx == _selected_slot
	var border_col: Color = Color(0.24, 0.96, 0.90, 1.0) if selected else (
		UiThemeHelper.COL_GOLD_BORDER if is_front else Color(0.46, 0.78, 0.98, 1.0)
	)
	var bg_col: Color = Color(0.078, 0.11, 0.18, 0.92)

	if not hid.is_empty() and GameState.has_hero(hid):
		var def: HeroDefinition = GameState.get_hero_definition(hid)
		var inst: HeroInstance = GameState.get_hero_instance(hid)
		var stats: StatCalculator.HeroStats = GameState.get_hero_stats(hid)
		var el_col: Color = GameEnums.element_color(def.element)
		bg_col = Color(0.078, 0.11, 0.18, 0.95).lerp(el_col, 0.20)
		btn.icon = GameState.get_hero_portrait_texture(hid)
		btn.expand_icon = true
		btn.text = "%s\n%s • Lv.%d\nLC %s" % [
			def.name, GameEnums.element_to_vi(def.element), inst.level, UiFormat.compact_short(stats.power)
		]
	else:
		btn.text = "Ô %d (%s)\n+ Chọn / Kéo thả" % [slot_idx + 1, "Trước" if is_front else "Sau"]

	var st_box: StyleBoxFlat = UiThemeHelper.make_panel_style(bg_col, border_col, 10, 3 if selected else 2, 6)
	btn.add_theme_stylebox_override("normal", st_box)
	btn.add_theme_stylebox_override("hover", UiThemeHelper.make_panel_style(bg_col.lightened(0.1), border_col, 10, 3, 6))
	btn.add_theme_stylebox_override("pressed", st_box)
	btn.add_theme_color_override("font_color", UiThemeHelper.COL_PARCHMENT_BG)

	var idx_copy: int = slot_idx
	btn.pressed.connect(func() -> void: _on_slot_clicked(idx_copy))
	btn.dropped_payload.connect(_on_slot_dropped)
	return btn


func _on_slot_dropped(target_slot: int, payload: Dictionary) -> void:
	var kind: String = str(payload.get("kind", ""))
	var drag_hero: String = str(payload.get("hero_id", ""))
	if drag_hero.is_empty():
		return
	if kind == "slot":
		var src_slot: int = int(payload.get("slot", -1))
		if src_slot >= 0 and src_slot < GameState.FORMATION_SIZE and src_slot != target_slot:
			var tmp: String = GameState.formation[target_slot]
			GameState.formation[target_slot] = GameState.formation[src_slot]
			GameState.formation[src_slot] = tmp
			_selected_slot = target_slot
			SaveManager.save_game()
			GameState.formation_changed.emit()
	else:
		GameState.set_formation_slot(target_slot, drag_hero)
		_selected_slot = target_slot
		SaveManager.save_game()


func _rebuild_enemy_preview() -> void:
	for c: Node in enemy_front_col.get_children():
		c.queue_free()
	for c: Node in enemy_back_col.get_children():
		c.queue_free()

	var f_hdr: Label = Label.new()
	f_hdr.text = "ĐỊCH • TRƯỚC"
	f_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	f_hdr.add_theme_color_override("font_color", Color(1.0, 0.56, 0.50, 1.0))
	f_hdr.add_theme_font_size_override("font_size", 16)
	enemy_front_col.add_child(f_hdr)

	var b_hdr: Label = Label.new()
	b_hdr.text = "ĐỊCH • SAU"
	b_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b_hdr.add_theme_color_override("font_color", Color(1.0, 0.56, 0.50, 1.0))
	b_hdr.add_theme_font_size_override("font_size", 16)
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
	panel.custom_minimum_size = Vector2(148, 74)
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL

	if unit != null:
		var el_col: Color = GameEnums.element_color(unit.element)
		var border: Color = UiThemeHelper.COL_GOLD_BORDER if unit.is_boss else el_col
		panel.add_theme_stylebox_override("panel", UiThemeHelper.make_panel_style(Color(0.16, 0.08, 0.11, 0.94), border, 10, 3 if unit.is_boss else 2, 6))
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		panel.add_child(row)

		var port: TextureRect = TextureRect.new()
		port.custom_minimum_size = Vector2(54.0, 54.0)
		port.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		port.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		port.texture = GameState.get_hero_portrait_texture(unit.hero_id)
		row.add_child(port)

		var lbl: Label = Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl.clip_text = true
		lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		lbl.add_theme_font_size_override("font_size", 14)
		lbl.add_theme_color_override("font_color", UiThemeHelper.COL_PARCHMENT_BG)
		var b_tag: String = "[BOSS] " if unit.is_boss else ""
		lbl.text = "%s%s\n%s • Lv.%d" % [b_tag, unit.name, GameEnums.element_to_vi(unit.element), unit.level]
		row.add_child(lbl)
	else:
		panel.add_theme_stylebox_override("panel", UiThemeHelper.make_panel_style(Color(0.08, 0.09, 0.14, 0.45), Color(0.32, 0.34, 0.42, 0.5), 10, 1, 6))
		var lbl: Label = Label.new()
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 15)
		lbl.text = "Ô %d (Trống)" % (slot_idx + 1)
		lbl.add_theme_color_override("font_color", Color(0.6, 0.62, 0.68, 0.7))
		panel.add_child(lbl)

	return panel


func _rebuild_roster_tray() -> void:
	var elem_btns: Dictionary = {
		-1: filter_all_btn,
		GameEnums.Element.FIRE: filter_fire_btn,
		GameEnums.Element.WIND: filter_wind_btn,
		GameEnums.Element.EARTH: filter_earth_btn,
		GameEnums.Element.WATER: filter_water_btn,
	}
	for ek: Variant in elem_btns.keys():
		var b: Button = elem_btns[ek] as Button
		var active: bool = int(ek) == _element_filter
		b.disabled = active
		if active:
			UiThemeHelper.apply_teal_cta(b)
		else:
			UiThemeHelper.apply_bronze_button(b)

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

		var btn: FormationDragButton = FormationDragButton.new()
		btn.drag_kind = "roster"
		btn.hero_id = def.id
		btn.allow_drop = false
		btn.custom_minimum_size = Vector2(204, 98)
		btn.clip_text = true
		btn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		btn.icon = GameState.get_hero_portrait_texture(def.id)
		btn.expand_icon = true
		btn.add_theme_font_size_override("font_size", 14)
		var mark: String = " [Ô%d]" % (in_slot + 1) if in_slot != -1 else ""
		btn.text = "%s%s\n%s • %s\nLv.%d • LC %s" % [
			def.name,
			mark,
			GameEnums.rarity_to_string(def.rarity),
			GameEnums.element_to_vi(def.element),
			inst.level,
			UiFormat.compact_short(stats.power),
		]
		var rar_col: Color = GameEnums.rarity_color(def.rarity)
		var bg_c: Color = Color(0.059, 0.34, 0.33, 0.96) if in_slot != -1 else Color(0.078, 0.11, 0.18, 0.96)
		var border_c: Color = Color(0.24, 0.94, 0.88, 1.0) if in_slot != -1 else rar_col
		var sbox: StyleBoxFlat = UiThemeHelper.make_panel_style(bg_c, border_c, 10, 2, 6)
		btn.add_theme_stylebox_override("normal", sbox)
		btn.add_theme_stylebox_override("hover", UiThemeHelper.make_panel_style(bg_c.lightened(0.1), border_c, 10, 2, 6))
		btn.add_theme_stylebox_override("pressed", sbox)
		btn.add_theme_color_override("font_color", UiThemeHelper.COL_PARCHMENT_BG)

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
