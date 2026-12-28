extends Control

signal equipment_changed

var _hero_id: String = ""
var _slot: GameEnums.EquipSlot = GameEnums.EquipSlot.WEAPON

@onready var popup_panel: PanelContainer = $Center/Panel
@onready var title_label: Label = $Center/Panel/VBox/Header/TitleLabel
@onready var close_btn: Button = $Center/Panel/VBox/Header/CloseBtn
@onready var unequip_btn: Button = $Center/Panel/VBox/UnequipBtn
@onready var list_vbox: VBoxContainer = $Center/Panel/VBox/Scroll/ListVBox
@onready var empty_label: Label = $Center/Panel/VBox/EmptyLabel


func _ready() -> void:
	visible = false
	UiThemeHelper.apply_bronze_button(close_btn)
	UiThemeHelper.apply_bronze_button(unequip_btn)
	close_btn.pressed.connect(func() -> void: visible = false)
	unequip_btn.pressed.connect(_on_unequip_pressed)


func open_for(hero_id: String, slot: GameEnums.EquipSlot) -> void:
	_hero_id = hero_id
	_slot = slot
	_refresh()
	UiThemeHelper.pop_in_popup(self, popup_panel)


func _refresh() -> void:
	title_label.text = "Chọn Trang Bị: %s" % GameEnums.slot_to_vi(_slot)
	var hero_inst: HeroInstance = GameState.get_hero_instance(_hero_id)
	var current_uid: String = hero_inst.get_equipped_uid(_slot) if hero_inst != null else ""
	unequip_btn.visible = not current_uid.is_empty()

	for child: Node in list_vbox.get_children():
		child.queue_free()

	var matching: Array[EquipmentInstance] = []
	for eq: EquipmentInstance in GameState.get_all_equipments():
		if eq.slot == _slot:
			matching.append(eq)

	empty_label.visible = matching.is_empty()
	for eq: EquipmentInstance in matching:
		var row_panel: PanelContainer = PanelContainer.new()
		var hbox: HBoxContainer = HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 10)
		row_panel.add_child(hbox)

		var icon_rect: TextureRect = TextureRect.new()
		icon_rect.custom_minimum_size = Vector2(52, 52)
		icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon_rect.texture = GameState.get_equipment_icon(eq.template_id)
		hbox.add_child(icon_rect)

		var info_vbox: VBoxContainer = VBoxContainer.new()
		info_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hbox.add_child(info_vbox)

		var name_lbl: Label = Label.new()
		name_lbl.text = "[%s] %s" % [GameEnums.rarity_to_string(eq.rarity), eq.name]
		name_lbl.add_theme_color_override("font_color", GameEnums.rarity_color(eq.rarity))
		name_lbl.add_theme_font_size_override("font_size", 19)
		info_vbox.add_child(name_lbl)

		var stat_lbl: Label = Label.new()
		var owner_txt: String = ""
		if eq.equipped_hero_id == _hero_id:
			owner_txt = "  •  [Đang mặc]"
		elif not eq.equipped_hero_id.is_empty():
			var odef: HeroDefinition = GameState.get_hero_definition(eq.equipped_hero_id)
			if odef != null:
				owner_txt = "  •  (Đang trên %s)" % odef.name
		stat_lbl.text = EquipmentDefinition.format_item_stats(eq) + owner_txt
		stat_lbl.add_theme_font_size_override("font_size", 16)
		stat_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info_vbox.add_child(stat_lbl)

		var action_btn: Button = Button.new()
		action_btn.custom_minimum_size = Vector2(104, 48)
		action_btn.add_theme_font_size_override("font_size", 17)
		if eq.equipped_hero_id == _hero_id:
			action_btn.text = "Đang mặc"
			action_btn.disabled = true
		else:
			action_btn.text = "Lắp"
			var uid_copy: String = eq.uid
			action_btn.pressed.connect(func() -> void: _on_pick_item(uid_copy))
		hbox.add_child(action_btn)

		list_vbox.add_child(row_panel)


func _on_pick_item(item_uid: String) -> void:
	UpgradeSystem.equip_item(_hero_id, item_uid)
	equipment_changed.emit()
	visible = false


func _on_unequip_pressed() -> void:
	UpgradeSystem.unequip_slot(_hero_id, _slot)
	equipment_changed.emit()
	visible = false
