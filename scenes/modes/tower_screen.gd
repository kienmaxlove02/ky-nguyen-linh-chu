extends Control

signal tower_closed
signal tower_battle_requested(floor_num: int)

var _enemy_portraits_row: HBoxContainer = null
var _reward_tiles_row: HBoxContainer = null
var _tower_progress_bar: ProgressBar = null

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
	UiThemeHelper.apply_dark_hud_panel(info_panel, 14)

	back_btn.text = "Quay lại"
	back_btn.icon = AssetContract.get_svg_icon("ic_back")
	back_btn.expand_icon = true
	back_btn.custom_minimum_size = Vector2(120.0, 56.0)
	UiThemeHelper.apply_bronze_button(back_btn)

	battle_btn.icon = AssetContract.get_svg_icon("ic_tower")
	battle_btn.expand_icon = true
	battle_btn.custom_minimum_size.y = 84.0
	battle_btn.add_theme_font_size_override("font_size", 22)
	UiThemeHelper.apply_teal_cta(battle_btn)

	UiThemeHelper.apply_heading_font(floor_title_label, 30)
	floor_title_label.add_theme_color_override("font_color", UiThemeHelper.COL_GOLD_BORDER)
	enemy_power_label.add_theme_font_size_override("font_size", 20)
	enemy_power_label.add_theme_color_override("font_color", UiThemeHelper.COL_PARCHMENT_BG)
	enemy_team_label.add_theme_font_size_override("font_size", 18)
	enemy_team_label.add_theme_color_override("font_color", Color(0.84, 0.86, 0.92, 1.0))
	reward_label.add_theme_font_size_override("font_size", 18)
	reward_label.add_theme_color_override("font_color", UiThemeHelper.COL_GOLD_BORDER)
	progress_label.add_theme_font_size_override("font_size", 18)

	# Thanh tiến độ leo Tháp trên Header
	var title_box: VBoxContainer = $VBox/HeaderPanel/Row/TitleBox as VBoxContainer
	if title_box != null:
		_tower_progress_bar = ProgressBar.new()
		_tower_progress_bar.custom_minimum_size = Vector2(0.0, 12.0)
		_tower_progress_bar.show_percentage = false
		var pbg: StyleBoxFlat = StyleBoxFlat.new()
		pbg.bg_color = Color(0.05, 0.08, 0.13, 1.0)
		pbg.set_corner_radius_all(5)
		var pfill: StyleBoxFlat = StyleBoxFlat.new()
		pfill.bg_color = UiThemeHelper.COL_TEAL_TOP
		pfill.set_corner_radius_all(5)
		_tower_progress_bar.add_theme_stylebox_override("background", pbg)
		_tower_progress_bar.add_theme_stylebox_override("fill", pfill)
		title_box.add_child(_tower_progress_bar)

	# Hàng chân dung địch & hàng ô thưởng trực quan trong InfoPanel
	var info_vb: VBoxContainer = $VBox/BodyRow/InfoPanel/VBox as VBoxContainer
	if info_vb != null:
		_enemy_portraits_row = HBoxContainer.new()
		_enemy_portraits_row.add_theme_constant_override("separation", 10)
		_enemy_portraits_row.alignment = BoxContainer.ALIGNMENT_CENTER
		info_vb.add_child(_enemy_portraits_row)
		info_vb.move_child(_enemy_portraits_row, enemy_team_label.get_index() + 1)

		_reward_tiles_row = HBoxContainer.new()
		_reward_tiles_row.add_theme_constant_override("separation", 10)
		_reward_tiles_row.alignment = BoxContainer.ALIGNMENT_CENTER
		info_vb.add_child(_reward_tiles_row)
		info_vb.move_child(_reward_tiles_row, reward_label.get_index() + 1)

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

	progress_label.text = "Tiến độ Tháp: %d / %d tầng  •  Boss rơi Cổ Ngữ mỗi 5 tầng" % [cleared_count, max_f]
	if _tower_progress_bar != null:
		_tower_progress_bar.max_value = float(maxi(1, max_f))
		_tower_progress_bar.value = float(cleared_count)

	_rebuild_floor_stack(cur_f, max_f, all_done)

	var fdata: Dictionary = TowerSystem.get_floor_data(cur_f)
	if fdata.is_empty():
		floor_title_label.text = "Không có dữ liệu tầng Tháp."
		battle_btn.disabled = true
		return

	floor_title_label.text = str(fdata.get("name", "Tầng %d" % cur_f))
	var e_power: int = TowerSystem.compute_enemy_power(cur_f)
	enemy_power_label.text = "LC Địch: %s   •   LC Đội Ta: %s" % [
		UiFormat.compact_number(e_power),
		UiFormat.compact_number(GameState.get_formation_power()),
	]
	enemy_team_label.text = "ĐỘI HÌNH ĐỊCH TẦNG %d:" % cur_f

	# Vẽ chân dung địch thay cho đoạn chữ dài
	if _enemy_portraits_row != null:
		for c: Node in _enemy_portraits_row.get_children():
			_enemy_portraits_row.remove_child(c)
			c.queue_free()
		var raw_enemies: Variant = fdata.get("enemies", [])
		if raw_enemies is Array:
			for raw_e: Variant in raw_enemies:
				if not (raw_e is Dictionary):
					continue
				var ed: Dictionary = raw_e
				var hid: String = str(ed.get("hero_id", ""))
				var edef: HeroDefinition = GameState.get_hero_definition(hid)
				if edef == null:
					continue
				var is_b: bool = bool(ed.get("is_boss", false))
				var ecard: PanelContainer = PanelContainer.new()
				ecard.custom_minimum_size = Vector2(104.0, 114.0)
				var bcol: Color = UiThemeHelper.COL_GOLD_BORDER if is_b else GameEnums.element_color(edef.element)
				ecard.add_theme_stylebox_override("panel", UiThemeHelper.make_panel_style(Color(0.06, 0.086, 0.145, 0.94), bcol, 10, 3 if is_b else 2, 6))
				var evb: VBoxContainer = VBoxContainer.new()
				evb.alignment = BoxContainer.ALIGNMENT_CENTER
				evb.add_theme_constant_override("separation", 3)
				ecard.add_child(evb)

				var pic: TextureRect = TextureRect.new()
				pic.custom_minimum_size = Vector2(56.0, 56.0)
				pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				pic.texture = GameState.get_hero_portrait_texture(hid)
				evb.add_child(pic)

				var nl: Label = Label.new()
				nl.text = edef.name
				nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				nl.clip_text = true
				nl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
				nl.add_theme_font_size_override("font_size", 14)
				nl.add_theme_color_override("font_color", UiThemeHelper.COL_GOLD_BORDER if is_b else UiThemeHelper.COL_PARCHMENT_BG)
				evb.add_child(nl)

				var ll: Label = Label.new()
				ll.text = "%sLv.%d" % ["BOSS • " if is_b else "", int(ed.get("level", 1))]
				ll.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				ll.add_theme_font_size_override("font_size", 13)
				ll.add_theme_color_override("font_color", GameEnums.element_color(edef.element).lightened(0.25))
				evb.add_child(ll)

				_enemy_portraits_row.add_child(ecard)

	# Vẽ ô phần thưởng trực quan bằng UiKit.make_reward_tile
	if _reward_tiles_row != null:
		for c: Node in _reward_tiles_row.get_children():
			_reward_tiles_row.remove_child(c)
			c.queue_free()
		var g_amt: int = int(fdata.get("reward_gold", 0))
		var e_amt: int = int(fdata.get("reward_exp", 0))
		var gem_amt: int = int(fdata.get("reward_gems", 0))
		var tk_amt: int = int(fdata.get("reward_tickets", 0))
		if g_amt > 0:
			_reward_tiles_row.add_child(UiKit.make_reward_tile(GameState.get_ui_icon("currency_gold"), "+%s" % UiFormat.compact_short(g_amt), "Vàng", UiThemeHelper.COL_GOLD_BORDER))
		if e_amt > 0:
			_reward_tiles_row.add_child(UiKit.make_reward_tile(GameState.get_ui_icon("currency_exp"), "+%s" % UiFormat.compact_short(e_amt), "Đá EXP", Color(0.48, 0.94, 0.70, 1.0)))
		if gem_amt > 0:
			_reward_tiles_row.add_child(UiKit.make_reward_tile(GameState.get_ui_icon("currency_gem"), "+%s" % UiFormat.compact_short(gem_amt), "Ngọc Linh", Color(0.76, 0.64, 1.0, 1.0)))
		if tk_amt > 0:
			_reward_tiles_row.add_child(UiKit.make_reward_tile(GameState.get_ui_icon("currency_ticket"), "+%d" % tk_amt, "Vé Quay", Color(0.98, 0.74, 0.44, 1.0)))
		var eq_id: String = str(fdata.get("reward_equip", ""))
		if not eq_id.is_empty():
			var eq_def: EquipmentDefinition = GameState.get_equipment_definition(eq_id)
			if eq_def != null:
				_reward_tiles_row.add_child(UiKit.make_reward_tile(GameState.get_equipment_icon(eq_id), GameEnums.rarity_to_string(eq_def.rarity), eq_def.name, GameEnums.rarity_color(eq_def.rarity)))

	if all_done:
		reward_label.text = "ĐÃ CHINH PHỤC TOÀN BỘ %d TẦNG THÁP (Có thể luyện tập lại Tầng %d)" % [max_f, cur_f]
		battle_btn.text = "ĐÁNH LẠI TẦNG %d" % cur_f
	else:
		reward_label.text = "PHẦN THƯỞNG VƯỢT TẦNG %d%s:" % [cur_f, " (+1 Cổ Ngữ Boss!)" if bool(fdata.get("is_boss", false)) else ""]
		battle_btn.text = "KHIÊU CHIẾN TẦNG %d" % cur_f
	battle_btn.disabled = GameState.get_formation_power() <= 0


func _rebuild_floor_stack(cur_f: int, max_f: int, all_done: bool) -> void:
	for c: Node in floors_vbox.get_children():
		c.queue_free()

	var start_f: int = clampi(cur_f - 1, 1, maxi(1, max_f - 4))
	var end_f: int = mini(max_f, start_f + 4)

	for f: int in range(end_f, start_f - 1, -1):
		var fdata: Dictionary = TowerSystem.get_floor_data(f)
		var is_boss: bool = bool(fdata.get("is_boss", false))
		var is_cur: bool = (f == cur_f and not all_done)
		var is_done: bool = f < GameState.tower_floor

		var row_panel: PanelContainer = PanelContainer.new()
		var bg: Color = Color(0.059, 0.42, 0.40, 0.96) if is_cur else (
			Color(0.11, 0.19, 0.17, 0.92) if is_done else Color(0.078, 0.11, 0.18, 0.92)
		)
		var border: Color = UiThemeHelper.COL_GOLD_BORDER if is_cur else (
			UiThemeHelper.COL_DANGER if is_boss else Color(0.45, 0.48, 0.56, 0.7)
		)
		row_panel.add_theme_stylebox_override("panel", UiThemeHelper.make_panel_style(bg, border, 10, 3 if is_cur else 1, 10))

		var lbl: Label = Label.new()
		var tag: String = "  • ĐANG CHINH PHỤC" if is_cur else ("  • ĐÃ VƯỢT" if is_done else "  • Khóa")
		var boss_mark: String = " [BOSS]" if is_boss else ""
		lbl.text = "Tầng %02d%s%s" % [f, boss_mark, tag]
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 20 if is_cur else 18)
		lbl.add_theme_color_override("font_color", UiThemeHelper.COL_PARCHMENT_BG if is_cur else Color(0.78, 0.80, 0.86, 1.0))
		row_panel.add_child(lbl)
		floors_vbox.add_child(row_panel)


func _on_battle_pressed() -> void:
	tower_battle_requested.emit(TowerSystem.get_current_floor())
