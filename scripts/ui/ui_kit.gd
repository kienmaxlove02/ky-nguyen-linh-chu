class_name UiKit
extends RefCounted

## Bộ thành phần UI dùng chung (Button, Panel, Popup, TabBar, Toast, ItemSlot, CurrencyChip, RewardTile).
## Tuân thủ tuyệt đối bảng màu Tiên Hiệp (#141C2E, #0F7C78, #D9A441, #F2E3C2, #C23B32),
## cỡ chữ logic >= 20px, vùng chạm >= 80-88px và không dùng emoji.


static func make_button(
	text_label: String,
	variant: String = "secondary",
	svg_icon_name: String = "",
	min_size: Vector2 = Vector2.ZERO
) -> Button:
	var btn: Button = Button.new()
	btn.text = text_label
	btn.clip_text = true
	btn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS

	match variant:
		"primary":
			btn.custom_minimum_size = Vector2(maxf(min_size.x, 180.0), maxf(min_size.y, UiThemeHelper.TOUCH_PRIMARY_H))
			btn.add_theme_font_size_override("font_size", 24)
			UiThemeHelper.apply_teal_cta(btn)
		"danger":
			btn.custom_minimum_size = Vector2(maxf(min_size.x, 140.0), maxf(min_size.y, 80.0))
			btn.add_theme_font_size_override("font_size", 21)
			UiThemeHelper.apply_danger_button(btn)
		"icon":
			btn.custom_minimum_size = Vector2(maxf(min_size.x, 80.0), maxf(min_size.y, 80.0))
			btn.add_theme_font_size_override("font_size", 20)
			btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
			UiThemeHelper.apply_bronze_button(btn)
		_:
			btn.custom_minimum_size = Vector2(maxf(min_size.x, 120.0), maxf(min_size.y, 80.0))
			btn.add_theme_font_size_override("font_size", 20)
			UiThemeHelper.apply_bronze_button(btn)

	if not svg_icon_name.is_empty():
		var ic: Texture2D = AssetContract.get_svg_icon(svg_icon_name)
		if ic != null:
			btn.icon = ic
			btn.expand_icon = true
	return btn


static func make_panel(variant: String = "dark", pad: int = 14) -> PanelContainer:
	var panel: PanelContainer = PanelContainer.new()
	match variant:
		"parchment":
			UiThemeHelper.apply_parchment_panel(panel, pad)
		"card":
			UiThemeHelper.apply_parchment_card(panel, pad)
		_:
			UiThemeHelper.apply_dark_hud_panel(panel, pad)
	return panel


static func make_popup(title_text: String, panel_min_size: Vector2 = Vector2(620.0, 0.0), z_val: int = 110) -> Dictionary:
	var overlay: Control = Control.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.visible = false
	overlay.z_index = z_val

	var dim: ColorRect = ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.05, 0.07, 0.12, 0.80)
	overlay.add_child(dim)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)

	var panel: PanelContainer = make_panel("parchment", 16)
	panel.custom_minimum_size = panel_min_size
	center.add_child(panel)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	panel.add_child(vbox)

	var hdr: HBoxContainer = HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 10)
	vbox.add_child(hdr)

	var ttl: Label = Label.new()
	ttl.text = title_text
	ttl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiThemeHelper.apply_heading_font(ttl, 32)
	ttl.add_theme_color_override("font_color", UiThemeHelper.COL_INK_DARK)
	hdr.add_child(ttl)

	var close_btn: Button = make_button("Đóng", "secondary", "ic_back", Vector2(116.0, 64.0))
	close_btn.pressed.connect(func() -> void: overlay.visible = false)
	hdr.add_child(close_btn)

	return {
		"overlay": overlay,
		"panel": panel,
		"body": vbox,
		"title_label": ttl,
		"close_btn": close_btn,
	}


static func make_tab_bar(tabs: Array[Dictionary], on_select: Callable) -> Dictionary:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	var btns: Dictionary = {}

	var set_active: Callable = func(active_key: String) -> void:
		for k: Variant in btns.keys():
			var b: Button = btns[k] as Button
			var is_act: bool = str(k) == active_key
			b.disabled = is_act
			if is_act:
				UiThemeHelper.apply_teal_cta(b)
			else:
				UiThemeHelper.apply_bronze_button(b)

	for t: Dictionary in tabs:
		var key: String = str(t["key"])
		var btn: Button = Button.new()
		btn.custom_minimum_size = Vector2(0.0, 56.0)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.text = str(t["label"])
		btn.add_theme_font_size_override("font_size", 20)
		btn.clip_text = true
		btn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		var ic_name: String = str(t.get("icon", ""))
		if not ic_name.is_empty():
			var ic: Texture2D = AssetContract.get_svg_icon(ic_name)
			if ic != null:
				btn.icon = ic
				btn.expand_icon = true
		UiThemeHelper.apply_bronze_button(btn)
		var k_copy: String = key
		btn.pressed.connect(func() -> void:
			set_active.call(k_copy)
			if on_select.is_valid():
				on_select.call(k_copy)
		)
		row.add_child(btn)
		btns[key] = btn

	return {"row": row, "buttons": btns, "set_active": set_active}


static func show_toast(host: Control, text_msg: String, col: Color = Color(0.95, 0.89, 0.76, 1.0), anchor_pos: Vector2 = Vector2(-1.0, -1.0)) -> void:
	if host == null or not host.is_inside_tree():
		return
	var panel: PanelContainer = PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.z_index = 140
	panel.add_theme_stylebox_override(
		"panel",
		UiThemeHelper.make_panel_style(Color(0.078, 0.11, 0.18, 0.94), UiThemeHelper.COL_GOLD_BORDER, 12, 2, 12)
	)
	var lbl: Label = Label.new()
	lbl.text = text_msg
	lbl.add_theme_font_size_override("font_size", 22)
	lbl.add_theme_color_override("font_color", col)
	panel.add_child(lbl)
	host.add_child(panel)

	var pos: Vector2 = anchor_pos
	if pos.x < 0.0:
		pos = Vector2(host.size.x * 0.5 - 150.0, 76.0)
	panel.position = pos

	var tw: Tween = host.create_tween()
	if tw == null:
		panel.queue_free()
		return
	if UiThemeHelper.is_reduce_motion(host):
		tw.tween_interval(1.1)
		tw.tween_callback(panel.queue_free)
	else:
		tw.set_parallel(true)
		tw.tween_property(panel, "position:y", pos.y - 24.0, 1.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(panel, "modulate:a", 0.0, 0.40).set_delay(0.65)
		tw.chain().tween_callback(panel.queue_free)


static func make_item_slot(
	icon_tex: Texture2D,
	rarity: GameEnums.Rarity,
	badge_text: String = "",
	is_locked: bool = false,
	slot_size: float = 84.0
) -> Button:
	var btn: Button = Button.new()
	btn.custom_minimum_size = Vector2(slot_size, slot_size)
	btn.add_theme_stylebox_override(
		"normal",
		UiThemeHelper.make_panel_style(Color(0.08, 0.11, 0.18, 0.92), GameEnums.rarity_color(rarity), 12, 2, 6)
	)
	btn.add_theme_stylebox_override(
		"hover",
		UiThemeHelper.make_panel_style(Color(0.12, 0.17, 0.27, 0.96), GameEnums.rarity_color(rarity).lightened(0.18), 12, 3, 6)
	)
	btn.add_theme_stylebox_override(
		"pressed",
		UiThemeHelper.make_panel_style(Color(0.06, 0.09, 0.15, 0.98), UiThemeHelper.COL_GOLD_BORDER, 12, 3, 6)
	)
	UiThemeHelper.apply_press_bounce(btn)

	if icon_tex != null:
		var ic: TextureRect = TextureRect.new()
		ic.set_anchors_preset(Control.PRESET_FULL_RECT)
		ic.offset_left = 8.0
		ic.offset_top = 8.0
		ic.offset_right = -8.0
		ic.offset_bottom = -8.0
		ic.texture = icon_tex
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(ic)

	UiThemeHelper.apply_rarity_frame(btn, rarity, 0.0)

	if is_locked:
		var lock_ic: TextureRect = TextureRect.new()
		lock_ic.texture = AssetContract.get_svg_icon("ic_lock")
		lock_ic.set_anchors_preset(Control.PRESET_TOP_LEFT)
		lock_ic.offset_left = 4.0
		lock_ic.offset_top = 4.0
		lock_ic.offset_right = 24.0
		lock_ic.offset_bottom = 24.0
		lock_ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		lock_ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		lock_ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(lock_ic)

	if not badge_text.is_empty():
		var b_lbl: Label = Label.new()
		b_lbl.text = badge_text
		b_lbl.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		b_lbl.offset_top = -24.0
		b_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b_lbl.add_theme_font_size_override("font_size", 16)
		b_lbl.add_theme_color_override("font_color", UiThemeHelper.COL_PARCHMENT_BG)
		b_lbl.add_theme_color_override("font_outline_color", UiThemeHelper.COL_DARK_BG)
		b_lbl.add_theme_constant_override("outline_size", 4)
		b_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(b_lbl)

	return btn


static func make_currency_chip(
	icon_tex: Texture2D,
	initial_val: int,
	show_plus: bool = false,
	on_plus: Callable = Callable()
) -> Dictionary:
	var panel: PanelContainer = PanelContainer.new()
	panel.add_theme_stylebox_override(
		"panel",
		UiThemeHelper.make_panel_style(Color(0.06, 0.09, 0.15, 0.90), Color(0.851, 0.643, 0.255, 0.65), 10, 1, 6)
	)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	panel.add_child(row)

	var ic: TextureRect = TextureRect.new()
	ic.custom_minimum_size = Vector2(28.0, 28.0)
	ic.texture = icon_tex
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(ic)

	var lbl: Label = Label.new()
	lbl.text = UiFormat.compact_number(initial_val)
	lbl.add_theme_font_size_override("font_size", 20)
	lbl.add_theme_color_override("font_color", UiThemeHelper.COL_PARCHMENT_BG)
	row.add_child(lbl)

	var plus_b: Button = null
	if show_plus:
		plus_b = Button.new()
		plus_b.custom_minimum_size = Vector2(28.0, 28.0)
		plus_b.icon = AssetContract.get_svg_icon("ic_plus")
		plus_b.expand_icon = true
		plus_b.flat = true
		UiThemeHelper.apply_press_bounce(plus_b)
		if on_plus.is_valid():
			plus_b.pressed.connect(on_plus)
		row.add_child(plus_b)

	return {
		"container": panel,
		"icon": ic,
		"label": lbl,
		"plus_btn": plus_b,
	}


static func make_reward_tile(icon_tex: Texture2D, amount_text: String, name_text: String, border_col: Color) -> PanelContainer:
	var tile: PanelContainer = PanelContainer.new()
	tile.custom_minimum_size = Vector2(132.0, 106.0)
	tile.add_theme_stylebox_override(
		"panel",
		UiThemeHelper.make_panel_style(Color(0.08, 0.11, 0.18, 0.96), border_col, 12, 2, 8)
	)
	var vb: VBoxContainer = VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 4)
	tile.add_child(vb)

	var ic: TextureRect = TextureRect.new()
	ic.custom_minimum_size = Vector2(38.0, 38.0)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.texture = icon_tex
	vb.add_child(ic)

	var amt: Label = Label.new()
	amt.text = amount_text
	amt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	amt.add_theme_font_size_override("font_size", 21)
	amt.add_theme_color_override("font_color", border_col)
	vb.add_child(amt)

	var nm: Label = Label.new()
	nm.text = name_text
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nm.add_theme_font_size_override("font_size", 16)
	nm.add_theme_color_override("font_color", UiThemeHelper.COL_PARCHMENT_BG)
	vb.add_child(nm)
	return tile
