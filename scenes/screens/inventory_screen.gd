extends Control

signal inspect_hero_requested(hero_id: String)

var _slot_filter: int = -1 # -1 = Tất cả, hoặc GameEnums.EquipSlot
var _bulk_sell_btn: Button = null
var _confirm_overlay: Control = null
var _confirm_panel: PanelContainer = null
var _confirm_msg: Label = null
var _confirm_ok_btn: Button = null
var _pending_confirm_cb: Callable = Callable()
var _hero_picker_overlay: Control = null
var _hero_picker_panel: PanelContainer = null
var _hero_picker_title: Label = null
var _hero_picker_list: VBoxContainer = null

@onready var right_parchment: PanelContainer = $RootHBox/RightParchment
@onready var left_col: VBoxContainer = $RootHBox/LeftCol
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

	_bulk_sell_btn = Button.new()
	_bulk_sell_btn.name = "BulkSellRBtn"
	_bulk_sell_btn.custom_minimum_size = Vector2(0, 44)
	_bulk_sell_btn.text = "Bán Nhanh Toàn Bộ R"
	_bulk_sell_btn.add_theme_font_size_override("font_size", 14)
	UiThemeHelper.apply_bronze_button(_bulk_sell_btn)
	_bulk_sell_btn.pressed.connect(_on_bulk_sell_r_pressed)
	left_col.add_child(_bulk_sell_btn)
	left_col.move_child(_bulk_sell_btn, left_col.get_child_count() - 2)

	_build_confirm_dialog()
	_build_hero_picker_dialog()

	GameState.resources_changed.connect(refresh_ui)
	GameState.inventory_changed.connect(refresh_ui)
	GameState.heroes_changed.connect(refresh_ui)
	GameState.state_loaded.connect(refresh_ui)

	GameState.has_unseen_inventory = false
	feedback_label.text = ""
	refresh_ui()


func _set_filter(slot_val: int) -> void:
	_slot_filter = slot_val
	refresh_ui()


func has_open_popup() -> bool:
	return (_confirm_overlay != null and _confirm_overlay.visible) or (_hero_picker_overlay != null and _hero_picker_overlay.visible)


func close_top_popup() -> bool:
	if _confirm_overlay != null and _confirm_overlay.visible:
		_confirm_overlay.visible = false
		return true
	if _hero_picker_overlay != null and _hero_picker_overlay.visible:
		_hero_picker_overlay.visible = false
		return true
	return false


func refresh_ui() -> void:
	GameState.has_unseen_inventory = false
	var total_runes: int = 0
	for rk: Variant in GameState.owned_runes.keys():
		total_runes += int(GameState.owned_runes[rk])
	resource_label.text = (
		"TÀI NGUYÊN HIỆN CÓ\n"
		+ "Vàng: %d   |   Đá EXP: %d\n"
		+ "Ngọc: %d   |   Vé: %d\n"
		+ "Mảnh 6★: %d   |   Cổ Ngữ: %d"
	) % [GameState.gold, GameState.exp_stone, GameState.gems, GameState.summon_tickets, GameState.hero_shards, total_runes]

	filter_all_btn.disabled = _slot_filter == -1
	filter_weapon_btn.disabled = _slot_filter == GameEnums.EquipSlot.WEAPON
	filter_armor_btn.disabled = _slot_filter == GameEnums.EquipSlot.ARMOR
	filter_helm_btn.disabled = _slot_filter == GameEnums.EquipSlot.HELM
	filter_boots_btn.disabled = _slot_filter == GameEnums.EquipSlot.BOOTS

	for child: Node in item_list.get_children():
		item_list.remove_child(child)
		child.queue_free()

	var all_items: Array[EquipmentInstance] = GameState.get_all_equipments()
	var shown: int = 0
	for eq: EquipmentInstance in all_items:
		if _slot_filter != -1 and int(eq.slot) != _slot_filter:
			continue
		item_list.add_child(_build_item_row(eq))
		shown += 1

	# Hiển thị thêm danh sách Cổ Ngữ đang sở hữu khi xem 'Tất cả'
	if _slot_filter == -1 and total_runes > 0:
		var r_hdr: Label = Label.new()
		r_hdr.text = "— CỔ NGỮ ĐANG SỞ HỮU (%d) —" % total_runes
		r_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		r_hdr.add_theme_font_size_override("font_size", 17)
		r_hdr.add_theme_color_override("font_color", UiThemeHelper.COL_INK_DARK)
		item_list.add_child(r_hdr)
		for rid: String in GameState.rune_order:
			var own_c: int = GameState.get_rune_owned_count(rid)
			if own_c <= 0:
				continue
			item_list.add_child(_build_rune_row(rid, own_c))

	count_label.text = "Kho trang bị: %d / %d món (Hiển thị: %d) • Khóa để chống bán nhầm SR/SSR" % [
		all_items.size(),
		GameState.MAX_EQUIPMENTS,
		shown,
	]


func _build_rune_row(rune_id: String, own_count: int) -> PanelContainer:
	var rdef: Dictionary = GameState.rune_defs.get(rune_id, {}) as Dictionary
	var rar_str: String = str(rdef.get("rarity", "SR"))
	var rar_col: Color = GameEnums.rarity_color(GameEnums.rarity_from_string(rar_str))
	var panel: PanelContainer = PanelContainer.new()
	UiThemeHelper.apply_parchment_card(panel, 8)
	var hbox: HBoxContainer = HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 10)
	panel.add_child(hbox)

	var ic: TextureRect = TextureRect.new()
	ic.custom_minimum_size = Vector2(46, 46)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.texture = GameState.get_rune_icon(rune_id)
	hbox.add_child(ic)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox.add_child(vb)

	var eq_c: int = GameState.get_rune_equipped_count(rune_id)
	var free_c: int = maxi(0, own_count - eq_c)
	var ttl: Label = Label.new()
	ttl.text = "[%s] %s  •  Sẵn: %d / Tổng: %d" % [rar_str, str(rdef.get("name", rune_id)), free_c, own_count]
	ttl.add_theme_color_override("font_color", rar_col.darkened(0.20) if rar_str == "SSR" else UiThemeHelper.COL_INK_DARK)
	ttl.add_theme_font_size_override("font_size", 16)
	vb.add_child(ttl)

	var dl: Label = Label.new()
	dl.text = str(rdef.get("desc", ""))
	dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dl.add_theme_color_override("font_color", UiThemeHelper.COL_INK_MUTED)
	dl.add_theme_font_size_override("font_size", 14)
	vb.add_child(dl)
	return panel


func _build_item_row(eq: EquipmentInstance) -> PanelContainer:
	var panel: PanelContainer = PanelContainer.new()
	var hbox: HBoxContainer = HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 8)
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
	var lock_prefix: String = "🔒 " if eq.locked else ""
	var header: Label = Label.new()
	header.text = "%s[%s] %s (%s%s)" % [
		lock_prefix,
		GameEnums.rarity_to_string(eq.rarity),
		eq.name,
		GameEnums.slot_to_vi(eq.slot),
		set_tag,
	]
	header.add_theme_color_override("font_color", GameEnums.rarity_color(eq.rarity))
	header.add_theme_font_size_override("font_size", 18)
	vbox.add_child(header)

	var stats_lbl: Label = Label.new()
	stats_lbl.text = EquipmentDefinition.format_item_stats(eq)
	stats_lbl.add_theme_font_size_override("font_size", 15)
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
	status_lbl.add_theme_font_size_override("font_size", 14)
	vbox.add_child(status_lbl)

	var uid_copy: String = eq.uid

	var lock_btn: Button = Button.new()
	lock_btn.custom_minimum_size = Vector2(52, 48)
	lock_btn.text = "🔒" if eq.locked else "🔓"
	lock_btn.tooltip_text = "Mở khóa" if eq.locked else "Khóa trang bị"
	UiThemeHelper.apply_bronze_button(lock_btn)
	lock_btn.pressed.connect(func() -> void: _on_toggle_lock(uid_copy))
	hbox.add_child(lock_btn)

	var equip_btn: Button = Button.new()
	equip_btn.custom_minimum_size = Vector2(96, 48)
	equip_btn.add_theme_font_size_override("font_size", 14)
	equip_btn.text = "Đổi Tướng" if not eq.equipped_hero_id.is_empty() else "Lắp Tướng"
	UiThemeHelper.apply_teal_cta(equip_btn)
	equip_btn.pressed.connect(func() -> void: _open_hero_picker_for_item(uid_copy))
	hbox.add_child(equip_btn)

	var def: EquipmentDefinition = GameState.get_equipment_definition(eq.template_id)
	var price: int = def.sell_gold if def != null else 100
	var sell_btn: Button = Button.new()
	sell_btn.custom_minimum_size = Vector2(114, 48)
	sell_btn.add_theme_font_size_override("font_size", 14)
	if not eq.equipped_hero_id.is_empty():
		sell_btn.text = "Đang mặc"
		sell_btn.disabled = true
		UiThemeHelper.apply_bronze_button(sell_btn)
	elif eq.locked:
		sell_btn.text = "Đã khóa"
		sell_btn.disabled = true
		UiThemeHelper.apply_bronze_button(sell_btn)
	else:
		sell_btn.text = "Bán +%dV" % price
		UiThemeHelper.apply_bronze_button(sell_btn)
		sell_btn.pressed.connect(func() -> void: _on_sell_pressed(uid_copy))
	hbox.add_child(sell_btn)

	return panel


func _on_toggle_lock(item_uid: String) -> void:
	var res: Dictionary = UpgradeSystem.toggle_equipment_lock(item_uid)
	_set_feedback(str(res["message"]), bool(res["ok"]))


func _on_sell_pressed(item_uid: String) -> void:
	var item: EquipmentInstance = GameState.equipments.get(item_uid, null) as EquipmentInstance
	if item == null:
		return
	if item.rarity == GameEnums.Rarity.SSR or item.rarity == GameEnums.Rarity.SR:
		var def: EquipmentDefinition = GameState.get_equipment_definition(item.template_id)
		var price: int = def.sell_gold if def != null else 100
		_open_confirm(
			"Xác nhận bán trang bị bậc [%s]?\n%s (+%d Vàng)\nMẹo: Bạn có thể bấm nút 🔒 để khóa trang bị quý." % [
				GameEnums.rarity_to_string(item.rarity), item.name, price
			],
			func() -> void:
				var r: Dictionary = UpgradeSystem.sell_equipment(item_uid)
				_set_feedback(str(r["message"]), bool(r["ok"]))
		)
		return
	var res: Dictionary = UpgradeSystem.sell_equipment(item_uid)
	_set_feedback(str(res["message"]), bool(res["ok"]))


func _on_bulk_sell_r_pressed() -> void:
	var count_r: int = 0
	var est_gold: int = 0
	for eq: EquipmentInstance in GameState.get_all_equipments():
		if not eq.locked and eq.equipped_hero_id.is_empty() and eq.rarity == GameEnums.Rarity.R:
			count_r += 1
			var d: EquipmentDefinition = GameState.get_equipment_definition(eq.template_id)
			est_gold += d.sell_gold if d != null else 100
	if count_r <= 0:
		_set_feedback("Không có trang bị bậc R chưa mặc & chưa khóa để bán.", false)
		return
	_open_confirm(
		"Bán nhanh toàn bộ %d trang bị bậc R (chưa mặc, chưa khóa) để nhận +%d Vàng?" % [count_r, est_gold],
		func() -> void:
			var r: Dictionary = UpgradeSystem.bulk_sell_unequipped_by_rarity(GameEnums.Rarity.R)
			_set_feedback(str(r["message"]), bool(r["ok"]))
	)


func _build_confirm_dialog() -> void:
	_confirm_overlay = Control.new()
	_confirm_overlay.name = "SellConfirmOverlay"
	_confirm_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_confirm_overlay.visible = false
	_confirm_overlay.z_index = 95
	add_child(_confirm_overlay)

	var dim: ColorRect = ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.02, 0.04, 0.78)
	_confirm_overlay.add_child(dim)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_confirm_overlay.add_child(center)

	_confirm_panel = PanelContainer.new()
	_confirm_panel.custom_minimum_size = Vector2(480.0, 0.0)
	UiThemeHelper.apply_parchment_panel(_confirm_panel, 16)
	center.add_child(_confirm_panel)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	_confirm_panel.add_child(vb)

	var ttl: Label = Label.new()
	ttl.text = "XÁC NHẬN BÁN TRANG BỊ"
	ttl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ttl.add_theme_font_size_override("font_size", 20)
	ttl.add_theme_color_override("font_color", Color(0.76, 0.18, 0.16, 1.0))
	vb.add_child(ttl)

	_confirm_msg = Label.new()
	_confirm_msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_confirm_msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_confirm_msg.add_theme_font_size_override("font_size", 16)
	_confirm_msg.add_theme_color_override("font_color", UiThemeHelper.COL_INK_DARK)
	vb.add_child(_confirm_msg)

	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	vb.add_child(row)

	var cancel_b: Button = Button.new()
	cancel_b.custom_minimum_size = Vector2(0, 46)
	cancel_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cancel_b.text = "Hủy"
	UiThemeHelper.apply_bronze_button(cancel_b)
	cancel_b.pressed.connect(func() -> void: _confirm_overlay.visible = false)
	row.add_child(cancel_b)

	_confirm_ok_btn = Button.new()
	_confirm_ok_btn.custom_minimum_size = Vector2(0, 46)
	_confirm_ok_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_confirm_ok_btn.text = "Xác Nhận Bán"
	UiThemeHelper.apply_teal_cta(_confirm_ok_btn)
	_confirm_ok_btn.pressed.connect(func() -> void:
		_confirm_overlay.visible = false
		if _pending_confirm_cb.is_valid():
			_pending_confirm_cb.call()
	)
	row.add_child(_confirm_ok_btn)


func _open_confirm(msg: String, on_ok: Callable) -> void:
	_confirm_msg.text = msg
	_pending_confirm_cb = on_ok
	UiThemeHelper.pop_in_popup(_confirm_overlay, _confirm_panel)


func _build_hero_picker_dialog() -> void:
	_hero_picker_overlay = Control.new()
	_hero_picker_overlay.name = "HeroEquipPickerOverlay"
	_hero_picker_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hero_picker_overlay.visible = false
	_hero_picker_overlay.z_index = 90
	add_child(_hero_picker_overlay)

	var dim: ColorRect = ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.02, 0.04, 0.78)
	_hero_picker_overlay.add_child(dim)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hero_picker_overlay.add_child(center)

	_hero_picker_panel = PanelContainer.new()
	_hero_picker_panel.custom_minimum_size = Vector2(640.0, 440.0)
	UiThemeHelper.apply_parchment_panel(_hero_picker_panel, 14)
	center.add_child(_hero_picker_panel)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	_hero_picker_panel.add_child(vb)

	var hdr: HBoxContainer = HBoxContainer.new()
	vb.add_child(hdr)

	_hero_picker_title = Label.new()
	_hero_picker_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hero_picker_title.add_theme_font_size_override("font_size", 20)
	_hero_picker_title.add_theme_color_override("font_color", UiThemeHelper.COL_INK_DARK)
	hdr.add_child(_hero_picker_title)

	var close_b: Button = Button.new()
	close_b.custom_minimum_size = Vector2(88, 42)
	close_b.text = "Đóng"
	UiThemeHelper.apply_bronze_button(close_b)
	close_b.pressed.connect(func() -> void: _hero_picker_overlay.visible = false)
	hdr.add_child(close_b)

	var sc: ScrollContainer = ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(sc)

	_hero_picker_list = VBoxContainer.new()
	_hero_picker_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hero_picker_list.add_theme_constant_override("separation", 8)
	sc.add_child(_hero_picker_list)


func _open_hero_picker_for_item(item_uid: String) -> void:
	var eq: EquipmentInstance = GameState.equipments.get(item_uid, null) as EquipmentInstance
	if eq == null:
		return
	_hero_picker_title.text = "Chọn tướng lắp [%s] %s" % [GameEnums.rarity_to_string(eq.rarity), eq.name]
	for c: Node in _hero_picker_list.get_children():
		_hero_picker_list.remove_child(c)
		c.queue_free()

	var heroes: Array[String] = []
	for hid_v: Variant in GameState.owned_heroes.keys():
		heroes.append(str(hid_v))
	heroes.sort_custom(func(a: String, b: String) -> bool:
		var in_a: int = 1 if GameState.formation.has(a) else 0
		var in_b: int = 1 if GameState.formation.has(b) else 0
		if in_a != in_b:
			return in_a > in_b
		return GameState.get_hero_stats(a).power > GameState.get_hero_stats(b).power
	)

	for hid: String in heroes:
		var hdef: HeroDefinition = GameState.get_hero_definition(hid)
		var hinst: HeroInstance = GameState.get_hero_instance(hid)
		if hdef == null or hinst == null:
			continue
		var card: PanelContainer = PanelContainer.new()
		UiThemeHelper.apply_parchment_card(card, 8)
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		card.add_child(row)

		var ptex: TextureRect = TextureRect.new()
		ptex.custom_minimum_size = Vector2(46, 46)
		ptex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ptex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ptex.texture = GameState.get_hero_portrait_texture(hid)
		row.add_child(ptex)

		var cur_uid: String = hinst.get_equipped_uid(eq.slot)
		var cur_txt: String = "Ô %s: Trống" % GameEnums.slot_to_vi(eq.slot)
		if not cur_uid.is_empty() and GameState.equipments.has(cur_uid):
			var cur_eq: EquipmentInstance = GameState.equipments[cur_uid] as EquipmentInstance
			if cur_eq != null:
				cur_txt = "Đang mặc: [%s] %s" % [GameEnums.rarity_to_string(cur_eq.rarity), cur_eq.name]
		var form_tag: String = " [Đội hình]" if GameState.formation.has(hid) else ""
		var lbl: Label = Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.text = "%s (Lv.%d • LC %d)%s\n%s" % [hdef.name, hinst.level, GameState.get_hero_stats(hid).power, form_tag, cur_txt]
		lbl.add_theme_font_size_override("font_size", 14)
		lbl.add_theme_color_override("font_color", UiThemeHelper.COL_INK_DARK)
		row.add_child(lbl)

		var hid_copy: String = hid
		var eq_b: Button = Button.new()
		eq_b.custom_minimum_size = Vector2(88, 44)
		eq_b.text = "Đang mặc" if eq.equipped_hero_id == hid else "Lắp"
		eq_b.disabled = eq.equipped_hero_id == hid
		UiThemeHelper.apply_teal_cta(eq_b)
		eq_b.pressed.connect(func() -> void:
			var r: Dictionary = UpgradeSystem.equip_item(hid_copy, item_uid)
			_set_feedback(str(r["message"]), bool(r["ok"]))
			_hero_picker_overlay.visible = false
		)
		row.add_child(eq_b)

		var view_b: Button = Button.new()
		view_b.custom_minimum_size = Vector2(74, 44)
		view_b.text = "Xem"
		UiThemeHelper.apply_bronze_button(view_b)
		view_b.pressed.connect(func() -> void:
			_hero_picker_overlay.visible = false
			inspect_hero_requested.emit(hid_copy)
		)
		row.add_child(view_b)

		_hero_picker_list.add_child(card)

	UiThemeHelper.pop_in_popup(_hero_picker_overlay, _hero_picker_panel)


func _set_feedback(msg: String, ok: bool) -> void:
	feedback_label.text = msg
	var col: Color = Color(0.48, 0.96, 0.64, 1.0) if ok else Color(0.98, 0.45, 0.45, 1.0)
	feedback_label.add_theme_color_override("font_color", col)
