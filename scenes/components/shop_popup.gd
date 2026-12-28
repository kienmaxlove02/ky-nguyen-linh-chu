extends Control

## Cửa Hàng & Nạp Quà (Offline):
## - Quà Nạp Đầu (tặng SSR Viêm Long + Ngọc + Vé + Vàng), Gói Tân Thủ, Thẻ Tháng, Gói Nạp Ngọc (mô phỏng offline)
## - Cửa hàng đổi Ngọc Linh lấy Vé Triệu Hồi, Vàng, Đá EXP, Rương Trang Bị SR/SSR
## Lưu dấu vết gói 1 lần qua GameState.redeemed_codes ("SHOP_ONCE_*") để không thay đổi định dạng file save.

const FIRST_RECHARGE_KEY: String = "SHOP_ONCE_FIRST_RECHARGE"

var _tab_mode: String = "recharge" # "recharge" | "exchange"

@onready var popup_panel: PanelContainer = $Center/Panel
@onready var title_label: Label = $Center/Panel/VBox/HeaderRow/TitleLabel
@onready var balance_label: Label = $Center/Panel/VBox/HeaderRow/BalanceLabel
@onready var close_btn: Button = $Center/Panel/VBox/HeaderRow/CloseBtn
@onready var recharge_tab_btn: Button = $Center/Panel/VBox/TabRow/RechargeTabBtn
@onready var exchange_tab_btn: Button = $Center/Panel/VBox/TabRow/ExchangeTabBtn
@onready var notice_label: Label = $Center/Panel/VBox/NoticeLabel
@onready var items_grid: GridContainer = $Center/Panel/VBox/Scroll/ItemsGrid
@onready var feedback_label: Label = $Center/Panel/VBox/FeedbackLabel


func _ready() -> void:
	visible = false
	z_index = 115
	UiThemeHelper.apply_parchment_panel(popup_panel, 14)
	UiThemeHelper.apply_bronze_button(close_btn)
	title_label.add_theme_color_override("font_color", UiThemeHelper.COL_INK_DARK)
	balance_label.add_theme_color_override("font_color", UiThemeHelper.COL_INK_DARK)
	notice_label.add_theme_color_override("font_color", UiThemeHelper.COL_INK_MUTED)

	close_btn.pressed.connect(func() -> void: visible = false)
	recharge_tab_btn.pressed.connect(func() -> void:
		_tab_mode = "recharge"
		refresh()
	)
	exchange_tab_btn.pressed.connect(func() -> void:
		_tab_mode = "exchange"
		refresh()
	)
	GameState.resources_changed.connect(_refresh_balance)


static func has_unclaimed_first_recharge() -> bool:
	return not GameState.redeemed_codes.has(FIRST_RECHARGE_KEY)


func open_popup() -> void:
	feedback_label.text = ""
	refresh()
	UiThemeHelper.pop_in_popup(self, popup_panel)


func _refresh_balance() -> void:
	if balance_label != null:
		balance_label.text = "Ngọc: %d  |  Vé: %d  |  Vàng: %d" % [GameState.gems, GameState.summon_tickets, GameState.gold]


func refresh() -> void:
	_refresh_balance()
	recharge_tab_btn.disabled = _tab_mode == "recharge"
	exchange_tab_btn.disabled = _tab_mode == "exchange"
	if _tab_mode == "recharge":
		UiThemeHelper.apply_teal_cta(recharge_tab_btn)
		UiThemeHelper.apply_bronze_button(exchange_tab_btn)
		notice_label.text = "Chế độ offline: các gói nạp là mô phỏng nhận quà ngay (không thu tiền thật) để bạn trải nghiệm đầy đủ tính năng."
	else:
		UiThemeHelper.apply_bronze_button(recharge_tab_btn)
		UiThemeHelper.apply_teal_cta(exchange_tab_btn)
		notice_label.text = "Dùng Ngọc Linh trong game để đổi Vé Triệu Hồi, Vàng, Đá EXP và Rương Trang Bị."

	for child: Node in items_grid.get_children():
		child.queue_free()

	var catalog: Array[Dictionary] = _get_recharge_catalog() if _tab_mode == "recharge" else _get_exchange_catalog()
	for entry: Dictionary in catalog:
		items_grid.add_child(_build_offer_card(entry))


func _get_recharge_catalog() -> Array[Dictionary]:
	return [
		{
			"id": FIRST_RECHARGE_KEY,
			"once": true,
			"title": "★ QUÀ NẠP ĐẦU ĐỘC QUYỀN",
			"desc": "Tặng ngay SSR Viêm Long\n+1.200 Ngọc • +10 Vé • +50.000 Vàng",
			"price_label": "Nạp đầu (25.000đ • Demo)",
			"icon_type": "hero",
			"icon_key": "hero_viem_long",
			"accent": Color(0.98, 0.78, 0.24, 1.0),
			"hero_id": "hero_viem_long",
			"gems": 1200,
			"tickets": 10,
			"gold": 50000,
		},
		{
			"id": "SHOP_ONCE_STARTER_PACK",
			"once": true,
			"title": "GÓI TÂN THỦ LINH CHỦ",
			"desc": "+600 Ngọc Linh • +5 Vé Triệu Hồi\n+20.000 Đá EXP • +1 Trang bị SR",
			"price_label": "Gói Ưu Đãi (49.000đ • Demo)",
			"icon_type": "ui",
			"icon_key": "currency_ticket",
			"accent": Color(0.76, 0.48, 0.96, 1.0),
			"gems": 600,
			"tickets": 5,
			"exp": 20000,
			"equip_rarity": GameEnums.Rarity.SR,
		},
		{
			"id": "SHOP_ONCE_MONTHLY_CARD",
			"once": true,
			"title": "THẺ THÁNG LINH CHỦ",
			"desc": "+3.000 Ngọc Linh • +15 Vé Triệu Hồi\n+100.000 Vàng tích lũy",
			"price_label": "Thẻ Tháng (129.000đ • Demo)",
			"icon_type": "ui",
			"icon_key": "currency_gem",
			"accent": Color(0.28, 0.84, 0.78, 1.0),
			"gems": 3000,
			"tickets": 15,
			"gold": 100000,
		},
		{
			"id": "PACK_GEMS_680",
			"once": false,
			"title": "TÚI 680 NGỌC LINH",
			"desc": "Nhận ngay +680 Ngọc Linh\n(Nạp mô phỏng không giới hạn)",
			"price_label": "29.000đ (Demo)",
			"icon_type": "ui",
			"icon_key": "currency_gem",
			"accent": Color(0.54, 0.74, 0.96, 1.0),
			"gems": 680,
		},
		{
			"id": "PACK_GEMS_3960",
			"once": false,
			"title": "RƯƠNG 3.280 NGỌC (+680)",
			"desc": "Nhận ngay +3.960 Ngọc Linh\n(Kèm thưởng nạp +20%)",
			"price_label": "149.000đ (Demo)",
			"icon_type": "ui",
			"icon_key": "currency_gem",
			"accent": Color(0.76, 0.56, 0.98, 1.0),
			"gems": 3960,
		},
		{
			"id": "PACK_GEMS_8000",
			"once": false,
			"title": "KHO BÁU 6.480 NGỌC (+1.520)",
			"desc": "Nhận ngay +8.000 Ngọc Linh\n(Đủ quay 30+ lượt triệu hồi)",
			"price_label": "299.000đ (Demo)",
			"icon_type": "ui",
			"icon_key": "currency_gem",
			"accent": Color(0.98, 0.78, 0.24, 1.0),
			"gems": 8000,
		},
	]


func _get_exchange_catalog() -> Array[Dictionary]:
	return [
		{
			"id": "EX_TICKET_1",
			"once": false,
			"title": "1 VÉ TRIỆU HỒI (-10%)",
			"desc": "Ưu đãi hơn quay trực tiếp\n(Quay trực tiếp tốn 200 Ngọc)",
			"gem_cost": 180,
			"price_label": "Đổi 180 Ngọc",
			"icon_type": "ui",
			"icon_key": "currency_ticket",
			"accent": Color(0.96, 0.74, 0.36, 1.0),
			"tickets": 1,
		},
		{
			"id": "EX_TICKET_10",
			"once": false,
			"title": "10 VÉ TRIỆU HỒI (-20%)",
			"desc": "Tiết kiệm 200 Ngọc so với quay x10\nĐủ quay x10 đảm bảo SR+",
			"gem_cost": 1600,
			"price_label": "Đổi 1.600 Ngọc",
			"icon_type": "ui",
			"icon_key": "currency_ticket",
			"accent": Color(0.98, 0.78, 0.24, 1.0),
			"tickets": 10,
		},
		{
			"id": "EX_GOLD_50K",
			"once": false,
			"title": "TÚI 50.000 VÀNG",
			"desc": "Vàng dùng nâng cấp tướng\nvà tiến hóa sao",
			"gem_cost": 300,
			"price_label": "Đổi 300 Ngọc",
			"icon_type": "ui",
			"icon_key": "currency_gold",
			"accent": Color(0.96, 0.82, 0.30, 1.0),
			"gold": 50000,
		},
		{
			"id": "EX_EXP_15K",
			"once": false,
			"title": "TÚI 15.000 ĐÁ EXP",
			"desc": "Tăng nhanh cấp độ đội hình\nđể vượt ải chiến dịch",
			"gem_cost": 300,
			"price_label": "Đổi 300 Ngọc",
			"icon_type": "ui",
			"icon_key": "currency_exp",
			"accent": Color(0.42, 0.90, 0.66, 1.0),
			"exp": 15000,
		},
		{
			"id": "EX_EQUIP_SR",
			"once": false,
			"title": "RƯƠNG TRANG BỊ SR/SSR",
			"desc": "Mở ngay 1 món trang bị\nbậc SR hoặc SSR ngẫu nhiên",
			"gem_cost": 600,
			"price_label": "Đổi 600 Ngọc",
			"icon_type": "ui",
			"icon_key": "idle_chest_open",
			"accent": Color(0.78, 0.48, 0.96, 1.0),
			"equip_rarity": GameEnums.Rarity.SR,
			"equip_ssr_chance": 0.25,
		},
	]


func _build_offer_card(entry: Dictionary) -> PanelContainer:
	var card: PanelContainer = PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size = Vector2(280.0, 184.0)
	var accent: Color = entry["accent"] as Color
	card.add_theme_stylebox_override(
		"panel",
		UiThemeHelper.make_panel_style(Color(0.16, 0.13, 0.11, 0.96), accent, 12, 2, 10)
	)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	card.add_child(vb)

	var top_row: HBoxContainer = HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 10)
	vb.add_child(top_row)

	var icon_rect: TextureRect = TextureRect.new()
	icon_rect.custom_minimum_size = Vector2(54.0, 54.0)
	icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	if str(entry["icon_type"]) == "hero":
		icon_rect.texture = GameState.get_hero_portrait_texture(str(entry["icon_key"]))
	else:
		icon_rect.texture = GameState.get_ui_icon(str(entry["icon_key"]))
	top_row.add_child(icon_rect)

	var t_lbl: Label = Label.new()
	t_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t_lbl.text = str(entry["title"])
	t_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t_lbl.add_theme_font_size_override("font_size", 15)
	t_lbl.add_theme_color_override("font_color", accent.lightened(0.20))
	top_row.add_child(t_lbl)

	var d_lbl: Label = Label.new()
	d_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	d_lbl.text = str(entry["desc"])
	d_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d_lbl.add_theme_font_size_override("font_size", 13)
	d_lbl.add_theme_color_override("font_color", Color(0.92, 0.89, 0.82, 1.0))
	vb.add_child(d_lbl)

	var btn: Button = Button.new()
	btn.custom_minimum_size = Vector2(0, 44)
	btn.add_theme_font_size_override("font_size", 15)

	var is_once: bool = bool(entry.get("once", false))
	var already_claimed: bool = is_once and GameState.redeemed_codes.has(str(entry["id"]))
	if already_claimed:
		btn.text = "✓ Đã Nhận"
		btn.disabled = true
		UiThemeHelper.apply_bronze_button(btn)
	else:
		btn.text = str(entry["price_label"])
		UiThemeHelper.apply_teal_cta(btn)
		var copy_entry: Dictionary = entry.duplicate(true)
		btn.pressed.connect(func() -> void: _purchase_offer(copy_entry))
	vb.add_child(btn)
	return card


func _purchase_offer(entry: Dictionary) -> void:
	var oid: String = str(entry["id"])
	var is_once: bool = bool(entry.get("once", false))
	if is_once and GameState.redeemed_codes.has(oid):
		_set_feedback("Bạn đã nhận gói này rồi!", false)
		return

	var gem_cost: int = int(entry.get("gem_cost", 0))
	if gem_cost > 0:
		if GameState.gems < gem_cost:
			_set_feedback("Không đủ Ngọc Linh (cần %d Ngọc)." % gem_cost, false)
			return
		GameState.add_resources(0, 0, -gem_cost, 0)

	if is_once:
		GameState.redeemed_codes.append(oid)

	var granted_parts: Array[String] = []
	if entry.has("hero_id"):
		var hid: String = str(entry["hero_id"])
		var hres: Dictionary = GameState.add_or_dupe_hero(hid, true)
		var hdef: HeroDefinition = GameState.get_hero_definition(hid)
		var hname: String = hdef.name if hdef != null else hid
		granted_parts.append("%s (%s)" % [hname, "MỚI!" if bool(hres.get("is_new", false)) else "+1 Bản sao"])

	var add_g: int = int(entry.get("gold", 0))
	var add_e: int = int(entry.get("exp", 0))
	var add_gem: int = int(entry.get("gems", 0))
	var add_tk: int = int(entry.get("tickets", 0))
	if add_g > 0 or add_e > 0 or add_gem > 0 or add_tk > 0:
		GameState.add_resources(add_g, add_e, add_gem, add_tk)
		if add_gem > 0:
			granted_parts.append("+%d Ngọc" % add_gem)
		if add_tk > 0:
			granted_parts.append("+%d Vé" % add_tk)
		if add_g > 0:
			granted_parts.append("+%d Vàng" % add_g)
		if add_e > 0:
			granted_parts.append("+%d Đá EXP" % add_e)

	if entry.has("equip_rarity"):
		var target_rar: GameEnums.Rarity = int(entry["equip_rarity"]) as GameEnums.Rarity
		var ssr_ch: float = float(entry.get("equip_ssr_chance", 0.0))
		if ssr_ch > 0.0 and randf() < ssr_ch:
			target_rar = GameEnums.Rarity.SSR
		var eq_name: String = _grant_random_equipment_by_rarity(target_rar)
		if not eq_name.is_empty():
			granted_parts.append(eq_name)

	SaveManager.save_game()
	AudioManager.play_sfx("sfx_victory" if is_once else "sfx_summon", 0.03, 0.5)
	_set_feedback("Nhận thành công: %s!" % ", ".join(granted_parts), true)
	refresh()


func _grant_random_equipment_by_rarity(rar: GameEnums.Rarity) -> String:
	var pool: Array[String] = []
	for key: Variant in GameState.equip_defs.keys():
		var edef: EquipmentDefinition = GameState.equip_defs[key] as EquipmentDefinition
		if edef != null and edef.rarity == rar:
			pool.append(edef.id)
	if pool.is_empty():
		return ""
	var chosen_id: String = pool[randi() % pool.size()]
	var eq_inst: EquipmentInstance = GameState.create_and_add_equipment(chosen_id, true)
	return "[%s] %s" % [GameEnums.rarity_to_string(eq_inst.rarity), eq_inst.name] if eq_inst != null else ""


func _set_feedback(msg: String, ok: bool) -> void:
	feedback_label.text = msg
	feedback_label.add_theme_color_override("font_color", Color(0.14, 0.54, 0.24, 1.0) if ok else Color(0.78, 0.18, 0.16, 1.0))
