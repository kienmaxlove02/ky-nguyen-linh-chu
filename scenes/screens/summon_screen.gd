extends Control

signal inspect_hero_requested(hero_id: String)
signal deploy_hero_requested(hero_id: String)

const VFX_ADD_SHADER: Shader = preload("res://shaders/vfx_additive.gdshader")

@onready var altar_panel: PanelContainer = $RootHBox/LeftCol/AltarPanel
@onready var pity_bar: ProgressBar = $RootHBox/LeftCol/AltarPanel/VBox/PityBar
@onready var pity_label: Label = $RootHBox/LeftCol/AltarPanel/VBox/PityLabel
@onready var rate_panel: PanelContainer = $RootHBox/RightCol/RatePanel
@onready var rate_label: Label = $RootHBox/RightCol/RatePanel/RateLabel
@onready var balance_label: Label = $RootHBox/LeftCol/BalanceLabel
@onready var pull1_btn: Button = $RootHBox/LeftCol/PullRow/Pull1Btn
@onready var pull10_btn: Button = $RootHBox/LeftCol/PullRow/Pull10Btn
@onready var feedback_label: Label = $RootHBox/LeftCol/FeedbackLabel
@onready var pool_scroll_vbox: VBoxContainer = $RootHBox/RightCol/PoolPanel/VBox/Scroll/PoolVBox

@onready var result_overlay: Control = $ResultOverlay
@onready var result_panel: PanelContainer = $ResultOverlay/Center/Panel
@onready var result_header: Label = $ResultOverlay/Center/Panel/VBox/ResultHeader
@onready var result_grid: GridContainer = $ResultOverlay/Center/Panel/VBox/Scroll/ResultGrid
@onready var skip_flip_btn: Button = $ResultOverlay/Center/Panel/VBox/BtnRow/SkipFlipBtn
@onready var again_btn: Button = $ResultOverlay/Center/Panel/VBox/BtnRow/AgainBtn
@onready var close_result_btn: Button = $ResultOverlay/Center/Panel/VBox/BtnRow/CloseResultBtn

@onready var summon_anim_overlay: Control = $SummonAnimOverlay
@onready var light_pillar: TextureRect = $SummonAnimOverlay/CenterWrap/CircleStage/LightPillar
@onready var magic_ring: TextureRect = $SummonAnimOverlay/CenterWrap/CircleStage/MagicRing
@onready var magic_orb: TextureRect = $SummonAnimOverlay/CenterWrap/CircleStage/MagicOrb
@onready var rarity_flash: ColorRect = $SummonAnimOverlay/RarityFlash
@onready var reveal_label: Label = $SummonAnimOverlay/RevealLabel
@onready var skip_anim_btn: Button = $SummonAnimOverlay/SkipAnimBtn

var _last_pull_count: int = 1
var _summon_token: int = 0
var _is_summoning: bool = false
var _pending_result: Dictionary = {}
var _anim_tweens: Array[Tween] = []
var _card_entries: Array[Dictionary] = [] # [{card, front, back, rarity}]
var _ring_mat: ShaderMaterial = null
var _orb_mat: ShaderMaterial = null
var _pillar_mat: ShaderMaterial = null
var _history_overlay: Control = null
var _history_panel: PanelContainer = null
var _history_list: VBoxContainer = null


func _ready() -> void:
	UiThemeHelper.apply_dark_hud_panel(altar_panel, 14)
	UiThemeHelper.apply_parchment_panel(rate_panel, 12)
	UiThemeHelper.apply_bronze_button(pull1_btn)
	UiThemeHelper.apply_teal_cta(pull10_btn)
	UiThemeHelper.apply_parchment_panel(result_panel, 14)
	UiThemeHelper.apply_bronze_button(skip_flip_btn)
	UiThemeHelper.apply_teal_cta(again_btn)
	UiThemeHelper.apply_bronze_button(close_result_btn)
	UiThemeHelper.apply_bronze_button(skip_anim_btn)

	rate_label.add_theme_color_override("font_color", UiThemeHelper.COL_INK_DARK)
	rate_label.add_theme_font_size_override("font_size", 18)
	result_header.add_theme_color_override("font_color", UiThemeHelper.COL_INK_DARK)
	UiThemeHelper.apply_heading_font(result_header, 28)
	UiThemeHelper.apply_heading_font(reveal_label, 30)
	pity_label.add_theme_font_size_override("font_size", 20)
	balance_label.add_theme_font_size_override("font_size", 20)
	pull1_btn.custom_minimum_size.y = 84.0
	pull10_btn.custom_minimum_size.y = 84.0
	_build_history_dialog()
	var left_col: VBoxContainer = $RootHBox/LeftCol as VBoxContainer
	if left_col != null and left_col.get_node_or_null("HistoryBtn") == null:
		var h_btn: Button = UiKit.make_button("Lịch Sử Quay (30 lượt)", "secondary", "ic_quest", Vector2(0.0, 56.0))
		h_btn.name = "HistoryBtn"
		h_btn.pressed.connect(_open_history_dialog)
		left_col.add_child(h_btn)

	var pity_bg: StyleBoxFlat = StyleBoxFlat.new()
	pity_bg.bg_color = Color(0.10, 0.08, 0.06, 1.0)
	pity_bg.set_corner_radius_all(6)
	var pity_fill: StyleBoxFlat = StyleBoxFlat.new()
	pity_fill.bg_color = Color(0.95, 0.74, 0.22, 1.0)
	pity_fill.set_corner_radius_all(6)
	pity_bar.add_theme_stylebox_override("background", pity_bg)
	pity_bar.add_theme_stylebox_override("fill", pity_fill)

	_setup_summon_vfx_materials()

	pull1_btn.pressed.connect(func() -> void: _do_summon(1))
	pull10_btn.pressed.connect(func() -> void: _do_summon(10))
	again_btn.pressed.connect(func() -> void: _do_summon(_last_pull_count))
	close_result_btn.pressed.connect(_on_close_result)
	skip_anim_btn.pressed.connect(_on_skip_summon_anim)
	skip_flip_btn.pressed.connect(_on_skip_card_flips)

	GameState.resources_changed.connect(refresh_ui)
	GameState.state_loaded.connect(refresh_ui)

	result_overlay.visible = false
	summon_anim_overlay.visible = false
	summon_anim_overlay.z_index = 40
	feedback_label.text = ""
	_populate_ssr_preview()
	refresh_ui()


func _setup_summon_vfx_materials() -> void:
	magic_ring.texture = AssetContract.get_vfx_texture("ring")
	magic_orb.texture = AssetContract.get_vfx_texture("orb")
	light_pillar.texture = AssetContract.get_vfx_texture("beam")
	light_pillar.rotation = PI * 0.5

	_ring_mat = ShaderMaterial.new()
	_ring_mat.shader = VFX_ADD_SHADER
	_ring_mat.set_shader_parameter("tint_color", Color(0.95, 0.85, 0.55, 1.0))
	_ring_mat.set_shader_parameter("intensity", 1.75)
	_ring_mat.set_shader_parameter("alpha_mult", 1.0)
	magic_ring.material = _ring_mat

	_orb_mat = ShaderMaterial.new()
	_orb_mat.shader = VFX_ADD_SHADER
	_orb_mat.set_shader_parameter("tint_color", Color(1.0, 0.96, 0.80, 1.0))
	_orb_mat.set_shader_parameter("intensity", 1.9)
	_orb_mat.set_shader_parameter("alpha_mult", 1.0)
	magic_orb.material = _orb_mat

	_pillar_mat = ShaderMaterial.new()
	_pillar_mat.shader = VFX_ADD_SHADER
	_pillar_mat.set_shader_parameter("tint_color", Color(1.0, 0.84, 0.28, 1.0))
	_pillar_mat.set_shader_parameter("intensity", 2.0)
	_pillar_mat.set_shader_parameter("alpha_mult", 1.0)
	light_pillar.material = _pillar_mat


func _kill_anim_tweens() -> void:
	for tw: Tween in _anim_tweens:
		if tw != null and tw.is_valid():
			tw.kill()
	_anim_tweens.clear()


func refresh_ui() -> void:
	var pity_limit: int = GachaSystem.get_pity_limit()
	var pity_now: int = GameState.pity_counter
	var remain: int = maxi(1, pity_limit - pity_now)
	pity_bar.max_value = float(pity_limit)
	pity_bar.value = float(pity_now)
	pity_label.text = "Bảo hiểm SSR: %d / %d  (Còn %d lượt chắc chắn nhận SSR!)" % [pity_now, pity_limit, remain]

	var rates: Dictionary = GachaSystem.get_rates_display()
	var ssr_cnt: int = 0
	var sr_cnt: int = 0
	var r_cnt: int = 0
	for def: HeroDefinition in GameState.get_all_hero_definitions():
		match def.rarity:
			GameEnums.Rarity.SSR:
				ssr_cnt += 1
			GameEnums.Rarity.SR:
				sr_cnt += 1
			_:
				r_cnt += 1

	rate_label.text = (
		"BẢNG TỈ LỆ TRIỆU HỒI (CHỈ DÙNG TIỀN TRONG GAME)\n"
		+ "SSR: %d%% (%d tướng)   |   SR: %d%% (%d tướng)   |   R: %d%% (%d tướng)\n"
		+ "• Quay x10 giảm 10%% Ngọc và đảm bảo ít nhất 1 SR trở lên.\n"
		+ "• Bảo hiểm cứng: Tối đa %d lượt chắc chắn ra SSR (tự reset khi trúng SSR)."
	) % [
		int(round(float(rates["SSR"]) * 100.0)), ssr_cnt,
		int(round(float(rates["SR"]) * 100.0)), sr_cnt,
		int(round(float(rates["R"]) * 100.0)), r_cnt,
		pity_limit,
	]

	balance_label.text = "Đang có: %s Vé Triệu Hồi  •  %s Ngọc Linh" % [
		UiFormat.compact_number(GameState.summon_tickets),
		UiFormat.compact_number(GameState.gems),
	]

	var single_gem: int = GachaSystem.get_single_gem_cost()
	var ten_gem: int = GachaSystem.get_ten_gem_cost()
	if GameState.summon_tickets >= 1:
		pull1_btn.icon = GameState.get_ui_icon("currency_ticket")
		pull1_btn.text = "TRIỆU HỒI x1\n(1 Vé Triệu Hồi)"
	else:
		pull1_btn.icon = GameState.get_ui_icon("currency_gem")
		pull1_btn.text = "TRIỆU HỒI x1\n(%s Ngọc Linh)" % UiFormat.compact_number(single_gem)
	pull1_btn.expand_icon = true

	if GameState.summon_tickets >= 10:
		pull10_btn.icon = GameState.get_ui_icon("currency_ticket")
		pull10_btn.text = "TRIỆU HỒI x10\n(10 Vé Triệu Hồi)"
	else:
		pull10_btn.icon = GameState.get_ui_icon("currency_gem")
		pull10_btn.text = "TRIỆU HỒI x10\n(%s Ngọc Linh)" % UiFormat.compact_number(ten_gem)
	pull10_btn.expand_icon = true


func _populate_ssr_preview() -> void:
	for child: Node in pool_scroll_vbox.get_children():
		child.queue_free()
	var ssr_names: Array[String] = []
	for def: HeroDefinition in GameState.get_all_hero_definitions():
		if def.rarity == GameEnums.Rarity.SSR:
			ssr_names.append("%s [%s • %s]" % [def.name, GameEnums.element_to_vi(def.element), GameEnums.class_to_vi(def.hero_class)])
	var lbl: Label = Label.new()
	lbl.text = "Danh sách %d Linh Tướng SSR có thể triệu hồi:\n" % ssr_names.size() + "  •  ".join(ssr_names)
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.add_theme_font_size_override("font_size", 18)
	lbl.add_theme_color_override("font_color", UiThemeHelper.COL_PARCHMENT_BG)
	pool_scroll_vbox.add_child(lbl)


func _build_history_dialog() -> void:
	var pop: Dictionary = UiKit.make_popup("LỊCH SỬ TRIỆU HỒI", Vector2(680.0, 480.0), 92)
	_history_overlay = pop["overlay"] as Control
	_history_overlay.name = "SummonHistoryOverlay"
	_history_panel = pop["panel"] as PanelContainer
	add_child(_history_overlay)

	var body: VBoxContainer = pop["body"] as VBoxContainer
	var sc: ScrollContainer = ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(sc)

	_history_list = VBoxContainer.new()
	_history_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_history_list.add_theme_constant_override("separation", 6)
	sc.add_child(_history_list)


func _open_history_dialog() -> void:
	for c: Node in _history_list.get_children():
		_history_list.remove_child(c)
		c.queue_free()
	if GameState.summon_history.is_empty():
		var empty_l: Label = Label.new()
		empty_l.text = "Chưa có lịch sử triệu hồi nào."
		empty_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty_l.add_theme_font_size_override("font_size", 20)
		empty_l.add_theme_color_override("font_color", UiThemeHelper.COL_INK_MUTED)
		_history_list.add_child(empty_l)
	else:
		for i: int in range(GameState.summon_history.size()):
			var entry: Dictionary = GameState.summon_history[i]
			var hid: String = str(entry.get("hero_id", ""))
			var hdef: HeroDefinition = GameState.get_hero_definition(hid)
			var hname: String = hdef.name if hdef != null else hid
			var rar_str: String = str(entry.get("rarity", "R"))
			var rar_enum: GameEnums.Rarity = GameEnums.rarity_from_string(rar_str)
			var card: PanelContainer = UiKit.make_panel("card", 8)
			var row: HBoxContainer = HBoxContainer.new()
			row.add_theme_constant_override("separation", 10)
			card.add_child(row)

			var ic: TextureRect = TextureRect.new()
			ic.custom_minimum_size = Vector2(44.0, 44.0)
			ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			ic.texture = GameState.get_hero_portrait_texture(hid)
			row.add_child(ic)

			var nm: Label = Label.new()
			nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var tag: String = "Bản sao" if bool(entry.get("is_dupe", false)) else "Tướng mới"
			nm.text = "#%d  [%s] %s  •  %s" % [i + 1, rar_str, hname, tag]
			nm.add_theme_font_size_override("font_size", 18)
			nm.add_theme_color_override("font_color", GameEnums.rarity_color(rar_enum).darkened(0.25) if rar_enum == GameEnums.Rarity.SSR else UiThemeHelper.COL_INK_DARK)
			row.add_child(nm)

			_history_list.add_child(card)
	UiThemeHelper.pop_in_popup(_history_overlay, _history_panel)


func close_top_popup() -> bool:
	if _history_overlay != null and _history_overlay.visible:
		_history_overlay.visible = false
		return true
	return false


func _set_pull_buttons_locked(locked: bool) -> void:
	_is_summoning = locked
	pull1_btn.disabled = locked
	pull10_btn.disabled = locked
	again_btn.disabled = locked


func _do_summon(count: int) -> void:
	if _is_summoning:
		return
	_last_pull_count = count
	var res: Dictionary = GachaSystem.perform_summon(count, true)
	if not bool(res["ok"]):
		var err_msg: String = str(res["message"])
		feedback_label.text = err_msg
		feedback_label.add_theme_color_override("font_color", Color(1.0, 0.48, 0.45, 1.0))
		if result_overlay.visible:
			result_header.text = err_msg
			result_header.add_theme_color_override("font_color", Color(0.76, 0.18, 0.16, 1.0))
		GameState.resource_shortage_requested.emit("gems", err_msg)
		return

	feedback_label.text = str(res["message"])
	feedback_label.add_theme_color_override("font_color", Color(0.48, 0.96, 0.64, 1.0))
	refresh_ui()
	_play_summon_sequence(res)


func _highest_rarity_in_results(results: Array) -> GameEnums.Rarity:
	var best: GameEnums.Rarity = GameEnums.Rarity.R
	for raw_item: Variant in results:
		if raw_item is Dictionary:
			var r: GameEnums.Rarity = int((raw_item as Dictionary)["rarity"]) as GameEnums.Rarity
			if int(r) > int(best):
				best = r
	return best


func _play_summon_sequence(res: Dictionary) -> void:
	if not is_inside_tree():
		return
	var tree: SceneTree = get_tree()
	if tree == null:
		return

	_summon_token += 1
	var my_token: int = _summon_token
	_kill_anim_tweens()
	_set_pull_buttons_locked(true)
	_pending_result = res
	result_overlay.visible = false

	var results: Array = res.get("results", [])
	var best_rarity: GameEnums.Rarity = _highest_rarity_in_results(results)
	var rar_col: Color = GameEnums.rarity_color(best_rarity)

	summon_anim_overlay.visible = true
	summon_anim_overlay.modulate.a = 0.0
	rarity_flash.color = Color(rar_col.r, rar_col.g, rar_col.b, 0.0)
	reveal_label.text = "KÍCH HOẠT TRẬN PHÁP TRIỆU HỒI"
	reveal_label.add_theme_color_override("font_color", Color(1.0, 0.94, 0.68, 1.0))

	# Đợi 1 frame để kích thước layout được cập nhật trước khi tính pivot ở lần triệu hồi đầu tiên
	await tree.process_frame
	if my_token != _summon_token or not is_inside_tree():
		return
	tree = get_tree()
	if tree == null:
		return

	magic_ring.pivot_offset = magic_ring.size * 0.5
	magic_orb.pivot_offset = magic_orb.size * 0.5
	light_pillar.pivot_offset = light_pillar.size * 0.5
	magic_ring.scale = Vector2(0.35, 0.35)
	magic_ring.rotation = 0.0
	magic_orb.scale = Vector2(0.25, 0.25)
	light_pillar.scale = Vector2(0.2, 0.05)
	light_pillar.modulate.a = 0.0

	_ring_mat.set_shader_parameter("tint_color", Color(0.95, 0.88, 0.62, 1.0))
	_orb_mat.set_shader_parameter("tint_color", Color(1.0, 0.96, 0.85, 1.0))
	_pillar_mat.set_shader_parameter("tint_color", rar_col)

	# Giai đoạn 1 (0.50s): Trận pháp sáng & xoay tụ lực
	AudioManager.play_sfx("sfx_summon", 0.02, 1.0)
	var tw1: Tween = create_tween()
	if tw1 != null:
		_anim_tweens.append(tw1)
		tw1.set_parallel(true)
		tw1.tween_property(summon_anim_overlay, "modulate:a", 1.0, 0.14)
		tw1.tween_property(magic_ring, "scale", Vector2(1.12, 1.12), 0.48).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw1.tween_property(magic_ring, "rotation", 2.4, 0.50)
		tw1.tween_property(magic_orb, "scale", Vector2(1.05, 1.05), 0.48).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	await tree.create_timer(0.50).timeout
	if my_token != _summon_token or not is_inside_tree():
		return
	tree = get_tree()
	if tree == null:
		return

	# Giai đoạn 2 (0.45s): Đổi màu báo độ hiếm cao nhất + cột sáng bùng nổ
	AudioManager.play_sfx("sfx_magic", 0.04, 2.0 if best_rarity == GameEnums.Rarity.SSR else 0.0)
	_ring_mat.set_shader_parameter("tint_color", rar_col)
	_orb_mat.set_shader_parameter("tint_color", rar_col.lightened(0.25))
	reveal_label.add_theme_color_override("font_color", rar_col.lightened(0.25))
	match best_rarity:
		GameEnums.Rarity.SSR:
			reveal_label.text = "★★★ HẠO QUANG SSR BÙNG NỔ! ★★★"
		GameEnums.Rarity.SR:
			reveal_label.text = "★★ ÁNH TÍM SR XUẤT HIỆN! ★★"
		_:
			reveal_label.text = "★ LINH HỒN HƯỞNG ỨNG ★"

	var tw2: Tween = create_tween()
	if tw2 != null:
		_anim_tweens.append(tw2)
		tw2.set_parallel(true)
		tw2.tween_property(magic_ring, "rotation", 5.2, 0.44)
		tw2.tween_property(magic_orb, "scale", Vector2(1.65, 1.65), 0.36).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		tw2.tween_property(light_pillar, "modulate:a", 1.0, 0.14)
		tw2.tween_property(light_pillar, "scale", Vector2(1.4, 1.8), 0.32).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	var flash_tw: Tween = create_tween()
	if flash_tw != null:
		_anim_tweens.append(flash_tw)
		flash_tw.tween_property(rarity_flash, "color", Color(rar_col.r, rar_col.g, rar_col.b, 0.72 if best_rarity == GameEnums.Rarity.SSR else 0.46), 0.16)
		flash_tw.tween_property(rarity_flash, "color", Color(rar_col.r, rar_col.g, rar_col.b, 0.0), 0.24)

	await tree.create_timer(0.46).timeout
	if my_token != _summon_token or not is_inside_tree():
		return

	# Giai đoạn 3: Mở kết quả & lật từng thẻ
	summon_anim_overlay.visible = false
	_show_results(res, true, my_token)


func _on_skip_summon_anim() -> void:
	_summon_token += 1
	_kill_anim_tweens()
	summon_anim_overlay.visible = false
	if not _pending_result.is_empty():
		_show_results(_pending_result, false, _summon_token)
	else:
		_set_pull_buttons_locked(false)


func _on_skip_card_flips() -> void:
	_summon_token += 1
	_kill_anim_tweens()
	_reveal_all_cards_immediately()
	_set_pull_buttons_locked(false)


func _on_close_result() -> void:
	_summon_token += 1
	_kill_anim_tweens()
	_set_pull_buttons_locked(false)
	result_overlay.visible = false
	summon_anim_overlay.visible = false


func _reveal_all_cards_immediately() -> void:
	skip_flip_btn.visible = false
	for item: Dictionary in _card_entries:
		var card: PanelContainer = item["card"] as PanelContainer
		var front: Control = item["front"] as Control
		var back: Control = item["back"] as Control
		if is_instance_valid(card):
			card.scale = Vector2.ONE
		if is_instance_valid(front):
			front.visible = true
		if is_instance_valid(back):
			back.visible = false


func _show_results(res: Dictionary, animate_flip: bool, token: int) -> void:
	var results: Array = res.get("results", [])
	result_header.add_theme_color_override("font_color", UiThemeHelper.COL_INK_DARK)
	result_header.text = "KẾT QUẢ TRIỆU HỒI %dx  (Bảo hiểm SSR: %d/%d)" % [
		results.size(),
		int(res["pity_counter"]),
		int(res["pity_limit"]),
	]
	again_btn.text = "Quay Tiếp %dx" % _last_pull_count
	var is_single: bool = results.size() <= 1
	result_grid.columns = 1 if is_single else 5

	for child: Node in result_grid.get_children():
		result_grid.remove_child(child)
		child.queue_free()
	_card_entries.clear()

	for raw_item: Variant in results:
		if not (raw_item is Dictionary):
			continue
		var entry: Dictionary = raw_item
		var r: GameEnums.Rarity = int(entry["rarity"]) as GameEnums.Rarity
		var el: GameEnums.Element = int(entry["element"]) as GameEnums.Element
		var hc: GameEnums.HeroClass = int(entry["hero_class"]) as GameEnums.HeroClass
		var rar_col: Color = GameEnums.rarity_color(r)

		var card: PanelContainer = PanelContainer.new()
		if is_single:
			card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			card.custom_minimum_size = Vector2(246.0, 248.0)
		else:
			card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			card.custom_minimum_size = Vector2(180.0, 224.0)
		var bg_c: Color = Color(0.26, 0.20, 0.08, 1.0) if r == GameEnums.Rarity.SSR else (
			Color(0.20, 0.14, 0.28, 1.0) if r == GameEnums.Rarity.SR else Color(0.15, 0.19, 0.26, 1.0)
		)
		card.add_theme_stylebox_override("panel", UiThemeHelper.make_panel_style(bg_c, rar_col, 10, 3 if r == GameEnums.Rarity.SSR else 2, 8))

		var holder: Control = Control.new()
		holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
		card.add_child(holder)

		# Mặt trước thẻ tướng
		var vb: VBoxContainer = VBoxContainer.new()
		vb.set_anchors_preset(Control.PRESET_FULL_RECT)
		vb.add_theme_constant_override("separation", 4)
		holder.add_child(vb)

		var top_lbl: Label = Label.new()
		var pity_tag: String = " ★BẢO HIỂM!" if bool(entry["triggered_pity"]) else ""
		top_lbl.text = "[%s] %s%s" % [GameEnums.rarity_to_string(r), GameEnums.element_to_vi(el), pity_tag]
		top_lbl.add_theme_color_override("font_color", rar_col)
		top_lbl.add_theme_font_size_override("font_size", 14)
		top_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		top_lbl.clip_text = true
		top_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		vb.add_child(top_lbl)

		var p_tex: TextureRect = TextureRect.new()
		p_tex.custom_minimum_size = Vector2(0, 88)
		p_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		p_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		p_tex.texture = GameState.get_hero_portrait_texture(str(entry["hero_id"]))
		vb.add_child(p_tex)

		var name_lbl: Label = Label.new()
		name_lbl.text = str(entry["name"])
		name_lbl.add_theme_color_override("font_color", Color(1.0, 0.98, 0.92, 1.0))
		name_lbl.add_theme_font_size_override("font_size", 16)
		name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_lbl.clip_text = true
		name_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		vb.add_child(name_lbl)

		var sub_lbl: Label = Label.new()
		var conv_shards: int = int(entry.get("converted_shards", 0))
		var own_tag: String = "MỚI!" if bool(entry["is_new"]) else ("+%d Mảnh 6★" % conv_shards if conv_shards > 0 else "+1 Bản sao")
		sub_lbl.text = "%s • %s" % [GameEnums.class_to_vi(hc), own_tag]
		sub_lbl.add_theme_color_override("font_color", Color(0.48, 0.96, 0.64, 1.0) if bool(entry["is_new"]) else Color(0.95, 0.84, 0.56, 1.0))
		sub_lbl.add_theme_font_size_override("font_size", 12)
		sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sub_lbl.clip_text = true
		sub_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		vb.add_child(sub_lbl)

		# Nút tắt từ kết quả triệu hồi -> Xem chi tiết hoặc Cho vào đội ngay
		var act_row: HBoxContainer = HBoxContainer.new()
		act_row.add_theme_constant_override("separation", 4)
		vb.add_child(act_row)
		var hid_copy: String = str(entry["hero_id"])
		var btn_view: Button = Button.new()
		btn_view.custom_minimum_size = Vector2(0, 28)
		btn_view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn_view.text = "Xem"
		btn_view.add_theme_font_size_override("font_size", 11)
		UiThemeHelper.apply_bronze_button(btn_view)
		btn_view.pressed.connect(func() -> void:
			_on_close_result()
			inspect_hero_requested.emit(hid_copy)
		)
		act_row.add_child(btn_view)

		var btn_team: Button = Button.new()
		btn_team.custom_minimum_size = Vector2(0, 28)
		btn_team.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn_team.text = "Đội"
		btn_team.add_theme_font_size_override("font_size", 11)
		UiThemeHelper.apply_teal_cta(btn_team)
		btn_team.pressed.connect(func() -> void:
			_on_close_result()
			deploy_hero_requested.emit(hid_copy)
		)
		act_row.add_child(btn_team)

		# Khung hiếm theo hợp đồng asset
		UiThemeHelper.apply_rarity_frame(holder, r, 8.0)

		# Mặt úp thẻ trước khi lật
		var back_lbl: Label = Label.new()
		back_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
		back_lbl.text = "✦\n%s\n✦" % GameEnums.rarity_to_string(r)
		back_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		back_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		back_lbl.add_theme_font_size_override("font_size", 28)
		back_lbl.add_theme_color_override("font_color", rar_col.lightened(0.20))
		holder.add_child(back_lbl)

		vb.visible = not animate_flip
		back_lbl.visible = animate_flip

		result_grid.add_child(card)
		_card_entries.append({
			"card": card,
			"front": vb,
			"back": back_lbl,
			"rarity": r,
		})

	skip_flip_btn.visible = animate_flip
	UiThemeHelper.pop_in_popup(result_overlay, result_panel)

	if animate_flip:
		_flip_cards_async(token)
	else:
		_set_pull_buttons_locked(false)


func _flip_cards_async(token: int) -> void:
	if not is_inside_tree():
		_set_pull_buttons_locked(false)
		return
	var tree: SceneTree = get_tree()
	if tree == null:
		_set_pull_buttons_locked(false)
		return
	await tree.process_frame
	if token != _summon_token or not is_inside_tree():
		return

	for idx: int in range(_card_entries.size()):
		if token != _summon_token or not is_inside_tree():
			return
		var item: Dictionary = _card_entries[idx]
		var card: PanelContainer = item["card"] as PanelContainer
		var front: Control = item["front"] as Control
		var back: Control = item["back"] as Control
		if not is_instance_valid(card):
			continue
		card.pivot_offset = card.size * 0.5

		var tw: Tween = create_tween()
		if tw != null:
			_anim_tweens.append(tw)
			tw.tween_property(card, "scale:x", 0.04, 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tw.tween_callback(func() -> void:
				if is_instance_valid(back):
					back.visible = false
				if is_instance_valid(front):
					front.visible = true
			)
			tw.tween_property(card, "scale:x", 1.0, 0.13).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

		if idx < _card_entries.size() - 1:
			tree = get_tree()
			if tree == null or not is_inside_tree():
				return
			await tree.create_timer(0.09).timeout

	tree = get_tree()
	if tree == null or not is_inside_tree():
		return
	await tree.create_timer(0.22).timeout
	if token == _summon_token and is_inside_tree():
		skip_flip_btn.visible = false
		_set_pull_buttons_locked(false)
