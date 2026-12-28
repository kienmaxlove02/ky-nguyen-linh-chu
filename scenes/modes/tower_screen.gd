extends Control

signal tower_closed
signal tower_battle_requested(floor_num: int)

@onready var header_panel: PanelContainer = $VBox/HeaderPanel
@onready var back_btn: Button = $VBox/HeaderPanel/Row/BackBtn
@onready var progress_label: Label = $VBox/HeaderPanel/Row/TitleBox/ProgressLabel
@onready var floors_panel: PanelContainer = $VBox/BodyRow/FloorsPanel
@onready var floors_vbox: VBoxContainer = $VBox/BodyRow/FloorsPanel/VBox/FloorsVBox
@onready var info_panel: PanelContainer = $VBox/BodyRow/InfoPanel
@onready var floor_title_label: Label = $VBox/BodyRow/InfoPanel/VBox/FloorTitleLabel
@onready var enemy_power_label: Label = $VBox/BodyRow/InfoPanel/VBox/EnemyPowerLabel
@onready var enemy_team_label: Label = $VBox/BodyRow/InfoPanel/VBox/EnemyTeamLabel
@onready var reward_label: Label = $VBox/BodyRow/InfoPanel/VBox/RewardLabel
@onready var battle_btn: Button = $VBox/BodyRow/InfoPanel/VBox/BattleBtn


func _ready() -> void:
	UiThemeHelper.apply_dark_hud_panel(header_panel, 10)
	UiThemeHelper.apply_dark_hud_panel(floors_panel, 10)
	UiThemeHelper.apply_parchment_panel(info_panel, 14)
	UiThemeHelper.apply_bronze_button(back_btn)
	UiThemeHelper.apply_teal_cta(battle_btn)

	floor_title_label.add_theme_color_override("font_color", UiThemeHelper.COL_INK_DARK)
	enemy_power_label.add_theme_color_override("font_color", Color(0.68, 0.22, 0.16, 1.0))
	enemy_team_label.add_theme_color_override("font_color", UiThemeHelper.COL_INK_DARK)
	reward_label.add_theme_color_override("font_color", UiThemeHelper.COL_INK_MUTED)

	back_btn.pressed.connect(func() -> void: tower_closed.emit())
	battle_btn.pressed.connect(_on_battle_pressed)
	GameState.modes_progress_changed.connect(refresh_ui)
	GameState.formation_changed.connect(refresh_ui)
	GameState.heroes_changed.connect(refresh_ui)
	GameState.state_loaded.connect(refresh_ui)

	refresh_ui()


func refresh_ui() -> void:
	var max_f: int = TowerSystem.get_max_floor()
	var cleared_count: int = clampi(GameState.tower_floor - 1, 0, max_f)
	var cur_f: int = TowerSystem.get_current_floor()
	var all_done: bool = TowerSystem.is_all_cleared()

	progress_label.text = "Đã vượt: %d / %d tầng  •  Thưởng Boss mỗi 5 tầng!" % [cleared_count, max_f]
	_rebuild_floor_stack(cur_f, max_f, all_done)

	var fdata: Dictionary = TowerSystem.get_floor_data(cur_f)
	if fdata.is_empty():
		floor_title_label.text = "Không có dữ liệu tầng Tháp."
		battle_btn.disabled = true
		return

	floor_title_label.text = str(fdata.get("name", "Tầng %d" % cur_f))
	var e_power: int = TowerSystem.compute_enemy_power(cur_f)
	enemy_power_label.text = "Lực Chiến Địch: %d   |   Lực Chiến Đội Ta: %d" % [e_power, GameState.get_formation_power()]

	var e_names: Array[String] = []
	var raw_enemies: Variant = fdata.get("enemies", [])
	if raw_enemies is Array:
		for raw_e: Variant in raw_enemies:
			if raw_e is Dictionary:
				var edef: HeroDefinition = GameState.get_hero_definition(str(raw_e.get("hero_id", "")))
				if edef != null:
					var btag: String = "[BOSS] " if bool(raw_e.get("is_boss", false)) else ""
					e_names.append("%s%s (%s Lv.%d)" % [btag, edef.name, GameEnums.element_to_vi(edef.element), int(raw_e.get("level", 1))])
	enemy_team_label.text = "Đội hình địch:\n" + ", ".join(e_names)

	var rw_parts: Array[String] = [
		"+%d Vàng" % int(fdata.get("reward_gold", 0)),
		"+%d Đá EXP" % int(fdata.get("reward_exp", 0)),
		"+%d Ngọc" % int(fdata.get("reward_gems", 0)),
	]
	var tk: int = int(fdata.get("reward_tickets", 0))
	if tk > 0:
		rw_parts.append("+%d Vé Triệu Hồi" % tk)
	var eq_id: String = str(fdata.get("reward_equip", ""))
	if not eq_id.is_empty():
		var eq_def: EquipmentDefinition = GameState.get_equipment_definition(eq_id)
		if eq_def != null:
			rw_parts.append("+1 %s (%s)" % [eq_def.name, GameEnums.rarity_to_string(eq_def.rarity)])
	if all_done:
		reward_label.text = "ĐÃ NHẬN HẾT PHẦN THƯỞNG 30 TẦNG THÁP!\n(Có thể khiêu chiến lại Tầng %d để thử nghiệm đội hình)" % cur_f
		battle_btn.text = "ĐÃ CHINH PHỤC ĐỈNH THÁP (Đánh lại Tầng %d)" % cur_f
	else:
		reward_label.text = "PHẦN THƯỞNG VƯỢT TẦNG:\n" + "  |  ".join(rw_parts)
		battle_btn.text = "KHIÊU CHIẾN TẦNG %d (Xếp Đội Hình)" % cur_f
	battle_btn.disabled = GameState.get_formation_power() <= 0


func _rebuild_floor_stack(cur_f: int, max_f: int, all_done: bool) -> void:
	for c: Node in floors_vbox.get_children():
		c.queue_free()

	# Hiển thị 5 tầng xung quanh tầng hiện tại (tầng cao ở trên, tầng thấp ở dưới như tháp thật!)
	var start_f: int = clampi(cur_f - 1, 1, maxi(1, max_f - 4))
	var end_f: int = mini(max_f, start_f + 4)

	for f: int in range(end_f, start_f - 1, -1):
		var fdata: Dictionary = TowerSystem.get_floor_data(f)
		var is_boss: bool = bool(fdata.get("is_boss", false))
		var is_cur: bool = (f == cur_f and not all_done)
		var is_done: bool = f < GameState.tower_floor

		var row_panel: PanelContainer = PanelContainer.new()
		var bg: Color = Color(0.16, 0.44, 0.42, 1.0) if is_cur else (
			Color(0.20, 0.24, 0.16, 0.9) if is_done else Color(0.14, 0.12, 0.10, 0.9)
		)
		var border: Color = Color(1.0, 0.86, 0.34, 1.0) if is_cur else (
			Color(0.88, 0.56, 0.28, 1.0) if is_boss else Color(0.45, 0.36, 0.24, 1.0)
		)
		row_panel.add_theme_stylebox_override("panel", UiThemeHelper.make_panel_style(bg, border, 8, 3 if is_cur else 1, 8))

		var lbl: Label = Label.new()
		var tag: String = "  ◀ ĐANG CHINH PHỤC" if is_cur else ("  ✓ ĐÃ VƯỢT" if is_done else "  [Khóa]")
		var boss_mark: String = " ★BOSS★" if is_boss else ""
		lbl.text = "Tầng %02d%s%s" % [f, boss_mark, tag]
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 18 if is_cur else 16)
		lbl.add_theme_color_override("font_color", Color(1.0, 0.96, 0.80, 1.0) if is_cur else Color(0.84, 0.82, 0.76, 1.0))
		row_panel.add_child(lbl)
		floors_vbox.add_child(row_panel)


func _on_battle_pressed() -> void:
	tower_battle_requested.emit(TowerSystem.get_current_floor())
