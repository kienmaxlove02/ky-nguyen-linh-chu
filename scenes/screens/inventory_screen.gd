extends Control

signal inspect_hero_requested(hero_id: String)

var _slot_filter: int = -1 # -1 = Tất cả, hoặc GameEnums.EquipSlot
var _rarity_filter: int = -1
var _rarity_filter_btn: Button = null
var _fuse_open_btn: Button = null
var _bulk_sell_btn: Button = null
var _fusion_overlay: Control = null
var _fusion_panel: PanelContainer = null
var _fusion_list: VBoxContainer = null
var _fusion_feedback: Label = null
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
	UiThemeHelper.apply_dark_hud_panel(right_parchment, 12)
	UiThemeHelper.apply_heading_font(count_label, 22)
	count_label.add_theme_color_override("font_color", UiThemeHelper.COL_GOLD_BORDER)
	left_col.add_theme_constant_override("separation", 5)
	resource_label.add_theme_font_size_override("font_size", 15)
	resource_label.add_theme_color_override("font_color", UiThemeHelper.COL_PARCHMENT_BG)
	filter_weapon_btn.icon = AssetContract.get_svg_icon("ic_atk")
	filter_armor_btn.icon = AssetContract.get_svg_icon("ic_def")
	filter_helm_btn.icon = AssetContract.get_svg_icon("ic_star")
	filter_boots_btn.icon = AssetContract.get_svg_icon("ic_spd")
	for fb: Button in [filter_all_btn, filter_weapon_btn, filter_armor_btn, filter_helm_btn, filter_boots_btn]:
		fb.custom_minimum_size.y = 38.0
		fb.expand_icon = true
		fb.add_theme_font_size_override("font_size", 16)
		UiThemeHelper.apply_bronze_button(fb)
	filter_all_btn.pressed.connect(func() -> void: _set_filter(-1))
	filter_weapon_btn.pressed.connect(func() -> void: _set_filter(GameEnums.EquipSlot.WEAPON))
	filter_armor_btn.pressed.connect(func() -> void: _set_filter(GameEnums.EquipSlot.ARMOR))
	filter_helm_btn.pressed.connect(func() -> void: _set_filter(GameEnums.EquipSlot.HELM))
	filter_boots_btn.pressed.connect(func() -> void: _set_filter(GameEnums.EquipSlot.BOOTS))

	_rarity_filter_btn = Button.new()
	_rarity_filter_btn.name = "RarityFilterBtn"
	_rarity_filter_btn.custom_minimum_size = Vector2(0, 38)
	_rarity_filter_btn.text = "Bậc: Tất cả"
	_rarity_filter_btn.add_theme_font_size_override("font_size", 16)
	UiThemeHelper.apply_bronze_button(_rarity_filter_btn)
	_rarity_filter_btn.pressed.connect(_cycle_rarity_filter)
	left_col.add_child(_rarity_filter_btn)
	left_col.move_child(_rarity_filter_btn, left_col.get_child_count() - 2)

	_fuse_open_btn = Button.new()
	_fuse_open_btn.name = "OpenFusionBtn"
	_fuse_open_btn.custom_minimum_size = Vector2(0, 42)
	_fuse_open_btn.text = "Hợp Thành (3→1)"
	_fuse_open_btn.icon = AssetContract.get_svg_icon("ic_star")
	_fuse_open_btn.expand_icon = true
	_fuse_open_btn.add_theme_font_size_override("font_size", 16)
	UiThemeHelper.apply_teal_cta(_fuse_open_btn)
	_fuse_open_btn.pressed.connect(_open_fusion_dialog)
	left_col.add_child(_fuse_open_btn)
	left_col.move_child(_fuse_open_btn, left_col.get_child_count() - 2)

	_bulk_sell_btn = Button.new()
	_bulk_sell_btn.name = "BulkSellRBtn"
	_bulk_sell_btn.custom_minimum_size = Vector2(0, 42)
	_bulk_sell_btn.text = "Bán Nhanh Đồ R"
	_bulk_sell_btn.add_theme_font_size_override("font_size", 16)
	UiThemeHelper.apply_danger_button(_bulk_sell_btn)
	_bulk_sell_btn.pressed.connect(_on_bulk_sell_r_pressed)
	left_col.add_child(_bulk_sell_btn)
	left_col.move_child(_bulk_sell_btn, left_col.get_child_count() - 2)

	_build_confirm_dialog()
	_build_hero_picker_dialog()
	_build_fusion_dialog()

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


func _cycle_rarity_filter() -> void:
	var order: Array[int] = [-1, GameEnums.Rarity.SSR, GameEnums.Rarity.SR, GameEnums.Rarity.R]
	var idx: int = order.find(_rarity_filter)
	_rarity_filter = order[(idx + 1) % order.size()]
	refresh_ui()


func has_open_popup() -> bool:
	return (
		(_confirm_overlay != null and _confirm_overlay.visible)
		or (_hero_picker_overlay != null and _hero_picker_overlay.visible)
		or (_fusion_overlay != null and _fusion_overlay.visible)
	)


func close_top_popup() -> bool:
	if _confirm_overlay != null and _confirm_overlay.visible:
		_confirm_overlay.visible = false
		return true
	if _fusion_overlay != null and _fusion_overlay.visible:
		_fusion_overlay.visible = false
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
		+ "Vàng: %s  •  EXP: %s\n"
		+ "Ngọc: %s  •  Vé: %s\n"
		+ "Mảnh 6 Sao: %s  •  Cổ Ngữ: %d"
	) % [
		UiFormat.compact_number(GameState.gold),
		UiFormat.compact_number(GameState.exp_stone),
		UiFormat.compact_number(GameState.gems),
		UiFormat.compact_number(GameState.summon_tickets),
		UiFormat.compact_number(GameState.hero_shards),
		total_runes,
	]

	if _rarity_filter_btn != null:
		_rarity_filter_btn.text = "Bậc: Tất cả" if _rarity_filter == -1 else "Bậc: %s" % GameEnums.rarity_to_string(_rarity_filter as GameEnums.Rarity)

	var slot_btns: Dictionary = {
		-1: filter_all_btn,
		GameEnums.EquipSlot.WEAPON: filter_weapon_btn,
		GameEnums.EquipSlot.ARMOR: filter_armor_btn,
		GameEnums.EquipSlot.HELM: filter_helm_btn,
		GameEnums.EquipSlot.BOOTS: filter_boots_btn,
	}
	for sk: Variant in slot_btns.keys():
		var sb: Button = slot_btns[sk] as Button
		var active: bool = int(sk) == _slot_filter
		sb.disabled = active
		if active:
			UiThemeHelper.apply_teal_cta(sb)
		else:
			UiThemeHelper.apply_bronze_button(sb)

	for child: Node in item_list.get_children():
		item_list.remove_child(child)
		child.queue_free()

	var all_items: Array[EquipmentInstance] = GameState.get_all_equipments()
	var shown: int = 0
	for eq: EquipmentInstance in all_items:
		if _slot_filter != -1 and int(eq.slot) != _slot_filter:
			continue
		if _rarity_filter != -1 and int(eq.rarity) != _rarity_filter:
			continue
		item_list.add_child(_build_item_row(eq))
		shown += 1

	# Hiển thị thêm danh sách Cổ Ngữ đang sở hữu khi xem 'Tất cả'
	if _slot_filter == -1 and total_runes > 0:
		var r_hdr: Label = Label.new()
		r_hdr.text = "CỔ NGỮ ĐANG SỞ HỮU (%d)" % total_runes
		r_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		UiThemeHelper.apply_heading_font(r_hdr, 22)
		r_hdr.add_theme_color_override("font_color", UiThemeHelper.COL_GOLD_BORDER)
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
	panel.add_theme_stylebox_override(
		"panel",
		UiThemeHelper.make_panel_style(Color(0.06, 0.086, 0.145, 0.92), rar_col, 10, 2, 8)
	)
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
	ttl.add_theme_color_override("font_color", rar_col)
	ttl.add_theme_font_size_override("font_size", 18)
	vb.add_child(ttl)

	var dl: Label = Label.new()
	dl.text = str(rdef.get("desc", ""))
	dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dl.add_theme_color_override("font_color", UiThemeHelper.COL_PARCHMENT_BG)
	dl.add_theme_font_size_override("font_size", 15)
	vb.add_child(dl)
	return panel


func _build_item_row(eq: EquipmentInstance) -> PanelContainer:
	var panel: PanelContainer = PanelContainer.new()
	panel.add_theme_stylebox_override(
		"panel",
		UiThemeHelper.make_panel_style(Color(0.06, 0.086, 0.145, 0.92), GameEnums.rarity_color(eq.rarity), 10, 2, 8)
	)
	var hbox: HBoxContainer = HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 10)
	panel.add_child(hbox)

	var slot_preview: Button = UiKit.make_item_slot(
		GameState.get_equipment_icon(eq.template_id),
		eq.rarity,
		GameEnums.rarity_to_string(eq.rarity),
		eq.locked,
		72.0
	)
	slot_preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_child(slot_preview)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.custom_minimum_size = Vector2(200.0, 0.0)
	hbox.add_child(vbox)

	var def_for_set: EquipmentDefinition = GameState.get_equipment_definition(eq.template_id)
	var set_tag: String = " • %s" % def_for_set.set_name if (def_for_set != null and not def_for_set.set_name.is_empty()) else ""
	var lock_prefix: String = "[KHÓA] " if eq.locked else ""
	var header: Label = Label.new()
	header.text = "%s[%s] %s (%s%s)" % [
		lock_prefix,
		GameEnums.rarity_to_string(eq.rarity),
		eq.get_display_name(),
		GameEnums.slot_to_vi(eq.slot),
		set_tag,
	]
	header.clip_text = true
	header.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	header.add_theme_color_override("font_color", GameEnums.rarity_color(eq.rarity))
	header.add_theme_font_size_override("font_size", 19)
	vbox.add_child(header)

	var stats_lbl: Label = Label.new()
	stats_lbl.text = EquipmentDefinition.format_item_stats(eq)
	stats_lbl.clip_text = true
	stats_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	stats_lbl.add_theme_color_override("font_color", UiThemeHelper.COL_PARCHMENT_BG)
	stats_lbl.add_theme_font_size_override("font_size", 17)
	vbox.add_child(stats_lbl)

	var status_lbl: Label = Label.new()
	status_lbl.clip_text = true
	status_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	if eq.equipped_hero_id.is_empty():
		status_lbl.text = "Chưa mặc"
		status_lbl.add_theme_color_override("font_color", Color(0.68, 0.74, 0.84, 1.0))
	else:
		var hdef: HeroDefinition = GameState.get_hero_definition(eq.equipped_hero_id)
		var hname: String = hdef.name if hdef != null else eq.equipped_hero_id
		status_lbl.text = "Đang mặc: %s" % hname
		status_lbl.add_theme_color_override("font_color", Color(0.55, 0.92, 0.68, 1.0))
	status_lbl.add_theme_font_size_override("font_size", 16)
	vbox.add_child(status_lbl)

	var uid_copy: String = eq.uid

	var lock_btn: Button = Button.new()
	lock_btn.custom_minimum_size = Vector2(54, 54)
	lock_btn.icon = AssetContract.get_svg_icon("ic_lock" if eq.locked else "ic_unlock")
	lock_btn.expand_icon = true
	lock_btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lock_btn.tooltip_text = "Mở khóa" if eq.locked else "Khóa trang bị"
	UiThemeHelper.apply_bronze_button(lock_btn)
	lock_btn.pressed.connect(func() -> void: _on_toggle_lock(uid_copy))
	hbox.add_child(lock_btn)

	var enh_btn: Button = Button.new()
	enh_btn.custom_minimum_size = Vector2(112, 54)
	enh_btn.add_theme_font_size_override("font_size", 15)
	var enh_chk: Dictionary = UpgradeSystem.can_enhance_equipment(uid_copy)
	if eq.enhance_level >= EquipmentInstance.MAX_ENHANCE_LEVEL:
		enh_btn.text = "MAX +15"
		enh_btn.disabled = true
		UiThemeHelper.apply_bronze_button(enh_btn)
	else:
		var e_cost: int = UpgradeSystem.enhance_gold_cost(eq)
		enh_btn.text = "+%d (%sV)" % [eq.enhance_level + 1, UiFormat.compact_short(e_cost)]
		if bool(enh_chk["ok"]):
			UiThemeHelper.apply_teal_cta(enh_btn)
		else:
			UiThemeHelper.apply_bronze_button(enh_btn)
		enh_btn.pressed.connect(func() -> void: _on_enhance_pressed(uid_copy))
	hbox.add_child(enh_btn)

	var equip_btn: Button = Button.new()
	equip_btn.custom_minimum_size = Vector2(96, 54)
	equip_btn.add_theme_font_size_override("font_size", 16)
	equip_btn.text = "Đổi / So" if not eq.equipped_hero_id.is_empty() else "Lắp / So"
	UiThemeHelper.apply_teal_cta(equip_btn)
	equip_btn.pressed.connect(func() -> void: _open_hero_picker_for_item(uid_copy))
	hbox.add_child(equip_btn)

	var def: EquipmentDefinition = GameState.get_equipment_definition(eq.template_id)
	var price: int = def.sell_gold if def != null else 100
	var sell_btn: Button = Button.new()
	sell_btn.custom_minimum_size = Vector2(104, 54)
	sell_btn.add_theme_font_size_override("font_size", 16)
	if not eq.equipped_hero_id.is_empty():
		sell_btn.text = "Đang mặc"
		sell_btn.disabled = true
		UiThemeHelper.apply_bronze_button(sell_btn)
	elif eq.locked:
		sell_btn.text = "Đã khóa"
		sell_btn.disabled = true
		UiThemeHelper.apply_bronze_button(sell_btn)
	else:
		sell_btn.text = "Bán +%sV" % UiFormat.compact_short(price)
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
			"Xác nhận bán trang bị bậc [%s]?\n%s (+%s Vàng)\nMẹo: Bạn có thể bấm nút Khóa để tránh bán nhầm trang bị quý." % [
				GameEnums.rarity_to_string(item.rarity), item.name, UiFormat.compact_number(price)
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
		var cur_eq: EquipmentInstance = GameState.equipments.get(cur_uid, null) as EquipmentInstance if not cur_uid.is_empty() else null
		var cur_txt: String = "Ô %s: Trống" % GameEnums.slot_to_vi(eq.slot)
		var cmp_parts: Array[String] = []
		var d_hp: int = eq.get_effective_hp() - (cur_eq.get_effective_hp() if cur_eq != null else 0)
		var d_atk: int = eq.get_effective_atk() - (cur_eq.get_effective_atk() if cur_eq != null else 0)
		var d_def: int = eq.get_effective_def() - (cur_eq.get_effective_def() if cur_eq != null else 0)
		var d_spd: int = eq.get_effective_spd() - (cur_eq.get_effective_spd() if cur_eq != null else 0)
		if d_hp != 0:
			cmp_parts.append("%s HP" % UiFormat.compact_signed(d_hp))
		if d_atk != 0:
			cmp_parts.append("%s ATK" % UiFormat.compact_signed(d_atk))
		if d_def != 0:
			cmp_parts.append("%s DEF" % UiFormat.compact_signed(d_def))
		if d_spd != 0:
			cmp_parts.append("%s SPD" % UiFormat.compact_signed(d_spd))
		if cur_eq != null:
			cur_txt = "Đang mặc: [%s] %s" % [GameEnums.rarity_to_string(cur_eq.rarity), cur_eq.name]
		var cmp_str: String = "  |  So sánh: " + ", ".join(cmp_parts) if not cmp_parts.is_empty() else "  |  Chỉ số tương đương"
		var form_tag: String = " [Đội hình]" if GameState.formation.has(hid) else ""
		var lbl: Label = Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.text = "%s (Lv.%d • LC %s)%s\n%s%s" % [
			hdef.name, hinst.level, UiFormat.compact_number(GameState.get_hero_stats(hid).power), form_tag, cur_txt, cmp_str
		]
		lbl.add_theme_font_size_override("font_size", 17)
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


func _on_enhance_pressed(item_uid: String) -> void:
	var chk: Dictionary = UpgradeSystem.can_enhance_equipment(item_uid)
	if not bool(chk["ok"]):
		var shortage: String = str(chk.get("shortage", ""))
		if not shortage.is_empty():
			GameState.resource_shortage_requested.emit(shortage, str(chk["reason"]))
		_set_feedback(str(chk["reason"]), false)
		return
	var res: Dictionary = UpgradeSystem.enhance_equipment(item_uid, 1)
	_set_feedback(str(res["message"]), bool(res["ok"]))


func _build_fusion_dialog() -> void:
	_fusion_overlay = Control.new()
	_fusion_overlay.name = "FusionOverlay"
	_fusion_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fusion_overlay.visible = false
	_fusion_overlay.z_index = 92
	add_child(_fusion_overlay)

	var dim: ColorRect = ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.02, 0.04, 0.80)
	_fusion_overlay.add_child(dim)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fusion_overlay.add_child(center)

	_fusion_panel = PanelContainer.new()
	_fusion_panel.custom_minimum_size = Vector2(720.0, 500.0)
	UiThemeHelper.apply_dark_hud_panel(_fusion_panel, 14)
	center.add_child(_fusion_panel)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	_fusion_panel.add_child(vb)

	var hdr: HBoxContainer = HBoxContainer.new()
	vb.add_child(hdr)

	var ttl: Label = Label.new()
	ttl.text = "HỢP THÀNH TRANG BỊ (3 MÓN CÙNG BẬC → 1 BẬC CAO HƠN)"
	ttl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiThemeHelper.apply_heading_font(ttl, 22)
	ttl.add_theme_color_override("font_color", UiThemeHelper.COL_GOLD_BORDER)
	hdr.add_child(ttl)

	var close_b: Button = UiKit.make_button("Đóng", "secondary", "ic_back", Vector2(110.0, 48.0))
	close_b.pressed.connect(func() -> void: _fusion_overlay.visible = false)
	hdr.add_child(close_b)

	var tip: Label = Label.new()
	tip.text = "Chỉ dùng trang bị chưa mặc & chưa khóa. Hoàn lại 80% Vàng cường hóa của món nguyên liệu."
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip.add_theme_font_size_override("font_size", 16)
	tip.add_theme_color_override("font_color", UiThemeHelper.COL_PARCHMENT_BG)
	vb.add_child(tip)

	var sc: ScrollContainer = ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(sc)

	_fusion_list = VBoxContainer.new()
	_fusion_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_fusion_list.add_theme_constant_override("separation", 8)
	sc.add_child(_fusion_list)

	_fusion_feedback = Label.new()
	_fusion_feedback.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_fusion_feedback.add_theme_font_size_override("font_size", 17)
	_fusion_feedback.text = ""
	vb.add_child(_fusion_feedback)


func _open_fusion_dialog() -> void:
	if not GameState.is_feature_unlocked("fusion"):
		_set_feedback(GameState.get_feature_lock_hint("fusion"), false)
		return
	_fusion_feedback.text = ""
	_refresh_fusion_list()
	UiThemeHelper.pop_in_popup(_fusion_overlay, _fusion_panel)


func _refresh_fusion_list() -> void:
	if _fusion_list == null:
		return
	for c: Node in _fusion_list.get_children():
		c.queue_free()
	var pairs: Array[Dictionary] = [
		{"src": GameEnums.Rarity.R, "dst": GameEnums.Rarity.SR, "label": "R → SR"},
		{"src": GameEnums.Rarity.SR, "dst": GameEnums.Rarity.SSR, "label": "SR → SSR"},
	]
	var slots: Array[GameEnums.EquipSlot] = [
		GameEnums.EquipSlot.WEAPON,
		GameEnums.EquipSlot.ARMOR,
		GameEnums.EquipSlot.HELM,
		GameEnums.EquipSlot.BOOTS,
	]
	for p: Dictionary in pairs:
		var src_r: GameEnums.Rarity = p["src"] as GameEnums.Rarity
		var cost: int = UpgradeSystem.fusion_gold_cost(src_r)
		for sl: GameEnums.EquipSlot in slots:
			var chk: Dictionary = UpgradeSystem.can_fuse_equipment(src_r, sl)
			var cnt: int = int(chk["count"])
			var row_p: PanelContainer = PanelContainer.new()
			row_p.add_theme_stylebox_override("panel", UiThemeHelper.make_panel_style(Color(0.06, 0.086, 0.145, 0.94), GameEnums.rarity_color(p["dst"] as GameEnums.Rarity), 10, 2, 8))
			var hb: HBoxContainer = HBoxContainer.new()
			hb.add_theme_constant_override("separation", 10)
			row_p.add_child(hb)

			var lbl: Label = Label.new()
			lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			lbl.text = "[%s] %s  •  Nguyên liệu: %d / 3  •  Phí: %s Vàng" % [
				str(p["label"]), GameEnums.slot_to_vi(sl), cnt, UiFormat.compact_short(cost)
			]
			lbl.add_theme_font_size_override("font_size", 18)
			lbl.add_theme_color_override("font_color", UiThemeHelper.COL_PARCHMENT_BG)
			hb.add_child(lbl)

			var b: Button = Button.new()
			b.custom_minimum_size = Vector2(140.0, 50.0)
			b.text = "HỢP THÀNH"
			b.disabled = not bool(chk["ok"])
			if bool(chk["ok"]):
				UiThemeHelper.apply_teal_cta(b)
			else:
				UiThemeHelper.apply_bronze_button(b)
			var sr_copy: GameEnums.Rarity = src_r
			var sl_copy: GameEnums.EquipSlot = sl
			b.pressed.connect(func() -> void:
				var res: Dictionary = UpgradeSystem.fuse_equipment(sr_copy, sl_copy)
				_fusion_feedback.text = str(res["message"])
				_fusion_feedback.add_theme_color_override("font_color", Color(0.46, 0.96, 0.64, 1.0) if bool(res["ok"]) else UiThemeHelper.COL_DANGER.lightened(0.25))
				_refresh_fusion_list()
			)
			hb.add_child(b)
			_fusion_list.add_child(row_p)
