extends Control

var _slot_filter: int = -1 # -1 = Tất cả, hoặc GameEnums.EquipSlot

@onready var right_parchment: PanelContainer = $RootHBox/RightParchment
@onready var resource_label: Label = $RootHBox/LeftCol/ResourcePanel/ResourceLabel
@onready var filter_all_btn: Button = $RootHBox/LeftCol/FilterAllBtn
@onready var filter_weapon_btn: Button = $RootHBox/LeftCol/FilterWeaponBtn
@onready var filter_armor_btn: Button = $RootHBox/LeftCol/FilterArmorBtn
@onready var filter_helm_btn: Button = $RootHBox/LeftCol/FilterHelmBtn
@onready var filter_boots_btn: Button = $RootHBox/LeftCol/FilterBootsBtn
@onready var feedback_label: Label = $RootHBox/LeftCol/FeedbackLabel
@onready var count_label: Label = $RootHBox/RightParchment/VBox/CountLabel
@onready var item_list: VBoxContainer = $RootHBox/RightParchment/VBox/Scroll/ItemList


func _ready() -> void:
	UiThemeHelper.apply_parchment_panel(right_parchment, 12)
	count_label.add_theme_color_override("font_color", UiThemeHelper.COL_INK_DARK)
	filter_all_btn.pressed.connect(func() -> void: _set_filter(-1))
	filter_weapon_btn.pressed.connect(func() -> void: _set_filter(GameEnums.EquipSlot.WEAPON))
	filter_armor_btn.pressed.connect(func() -> void: _set_filter(GameEnums.EquipSlot.ARMOR))
	filter_helm_btn.pressed.connect(func() -> void: _set_filter(GameEnums.EquipSlot.HELM))
	filter_boots_btn.pressed.connect(func() -> void: _set_filter(GameEnums.EquipSlot.BOOTS))

	GameState.resources_changed.connect(refresh_ui)
	GameState.inventory_changed.connect(refresh_ui)
	GameState.state_loaded.connect(refresh_ui)

	feedback_label.text = ""
	refresh_ui()


func _set_filter(slot_val: int) -> void:
	_slot_filter = slot_val
	refresh_ui()


func refresh_ui() -> void:
	resource_label.text = (
		"TÀI NGUYÊN HIỆN CÓ\n"
		+ "Vàng: %d   |   Đá EXP: %d\n"
		+ "Ngọc Linh: %d   |   Vé Triệu Hồi: %d"
	) % [GameState.gold, GameState.exp_stone, GameState.gems, GameState.summon_tickets]

	filter_all_btn.disabled = _slot_filter == -1
	filter_weapon_btn.disabled = _slot_filter == GameEnums.EquipSlot.WEAPON
	filter_armor_btn.disabled = _slot_filter == GameEnums.EquipSlot.ARMOR
	filter_helm_btn.disabled = _slot_filter == GameEnums.EquipSlot.HELM
	filter_boots_btn.disabled = _slot_filter == GameEnums.EquipSlot.BOOTS

	for child: Node in item_list.get_children():
		child.queue_free()

	var all_items: Array[EquipmentInstance] = GameState.get_all_equipments()
	var shown: int = 0
	for eq: EquipmentInstance in all_items:
		if _slot_filter != -1 and int(eq.slot) != _slot_filter:
			continue
		item_list.add_child(_build_item_row(eq))
		shown += 1

	count_label.text = "Trang bị trong túi: %d món (Lắp trang bị tại mục Tướng → Xem chi tiết)" % shown


func _build_item_row(eq: EquipmentInstance) -> PanelContainer:
	var panel: PanelContainer = PanelContainer.new()
	var hbox: HBoxContainer = HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 10)
	panel.add_child(hbox)

	var icon_rect: TextureRect = TextureRect.new()
	icon_rect.custom_minimum_size = Vector2(54, 54)
	icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon_rect.texture = GameState.get_equipment_icon(eq.template_id)
	hbox.add_child(icon_rect)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox.add_child(vbox)

	var def_for_set: EquipmentDefinition = GameState.get_equipment_definition(eq.template_id)
	var set_tag: String = " • %s" % def_for_set.set_name if (def_for_set != null and not def_for_set.set_name.is_empty()) else ""
	var header: Label = Label.new()
	header.text = "[%s] %s (%s%s)" % [
		GameEnums.rarity_to_string(eq.rarity),
		eq.name,
		GameEnums.slot_to_vi(eq.slot),
		set_tag,
	]
	header.add_theme_color_override("font_color", GameEnums.rarity_color(eq.rarity))
	header.add_theme_font_size_override("font_size", 19)
	vbox.add_child(header)

	var stats_lbl: Label = Label.new()
	stats_lbl.text = EquipmentDefinition.format_item_stats(eq)
	stats_lbl.add_theme_font_size_override("font_size", 16)
	stats_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(stats_lbl)

	var status_lbl: Label = Label.new()
	if eq.equipped_hero_id.is_empty():
		status_lbl.text = "Trạng thái: Chưa mặc"
		status_lbl.add_theme_color_override("font_color", Color(0.68, 0.74, 0.84, 1.0))
	else:
		var hdef: HeroDefinition = GameState.get_hero_definition(eq.equipped_hero_id)
		var hname: String = hdef.name if hdef != null else eq.equipped_hero_id
		status_lbl.text = "Đang mặc trên: %s" % hname
		status_lbl.add_theme_color_override("font_color", Color(0.55, 0.92, 0.68, 1.0))
	status_lbl.add_theme_font_size_override("font_size", 15)
	vbox.add_child(status_lbl)

	var def: EquipmentDefinition = GameState.get_equipment_definition(eq.template_id)
	var price: int = def.sell_gold if def != null else 100
	var sell_btn: Button = Button.new()
	sell_btn.custom_minimum_size = Vector2(138, 52)
	sell_btn.add_theme_font_size_override("font_size", 16)
	if eq.equipped_hero_id.is_empty():
		sell_btn.text = "Bán (+%d V)" % price
		var uid_copy: String = eq.uid
		sell_btn.pressed.connect(func() -> void: _on_sell_pressed(uid_copy))
	else:
		sell_btn.text = "Đang mặc"
		sell_btn.disabled = true
	hbox.add_child(sell_btn)

	return panel


func _on_sell_pressed(item_uid: String) -> void:
	var res: Dictionary = UpgradeSystem.sell_equipment(item_uid)
	feedback_label.text = str(res["message"])
	var col: Color = Color(0.48, 0.96, 0.64, 1.0) if bool(res["ok"]) else Color(0.98, 0.45, 0.45, 1.0)
	feedback_label.add_theme_color_override("font_color", col)
