class_name BattleResultController
extends RefCounted

## Quản lý màn kết quả trận đấu (Thắng/Thua, hoạt ảnh ô phần thưởng, chẩn đoán điểm yếu khi thua
## và bảng biểu đồ thống kê Sát thương / Hồi máu cuối trận).

var host: Control = null
var result_overlay: Control = null
var result_panel: PanelContainer = null
var result_title: Label = null
var result_detail: Label = null
var reward_label: Label = null
var reward_cards_row: HBoxContainer = null
var defeat_shortcut_row: HBoxContainer = null
var damage_stats_panel: PanelContainer = null
var damage_stats_vbox: VBoxContainer = null
var stats_toggle_btn: Button = null
var next_btn: Button = null
var retry_btn: Button = null
var home_btn: Button = null
var go_heroes_btn: Button = null
var go_formation_btn: Button = null

var _result_tweens: Array[Tween] = []


func bind(owner_ctrl: Control, nodes: Dictionary) -> void:
	host = owner_ctrl
	result_overlay = nodes.get("result_overlay", null) as Control
	result_panel = nodes.get("result_panel", null) as PanelContainer
	result_title = nodes.get("result_title", null) as Label
	result_detail = nodes.get("result_detail", null) as Label
	reward_label = nodes.get("reward_label", null) as Label
	reward_cards_row = nodes.get("reward_cards_row", null) as HBoxContainer
	defeat_shortcut_row = nodes.get("defeat_shortcut_row", null) as HBoxContainer
	damage_stats_panel = nodes.get("damage_stats_panel", null) as PanelContainer
	damage_stats_vbox = nodes.get("damage_stats_vbox", null) as VBoxContainer
	stats_toggle_btn = nodes.get("stats_toggle_btn", null) as Button
	next_btn = nodes.get("next_btn", null) as Button
	retry_btn = nodes.get("retry_btn", null) as Button
	home_btn = nodes.get("home_btn", null) as Button
	go_heroes_btn = nodes.get("go_heroes_btn", null) as Button
	go_formation_btn = nodes.get("go_formation_btn", null) as Button


func kill_tweens() -> void:
	for rtw: Tween in _result_tweens:
		if rtw != null and rtw.is_valid():
			rtw.kill()
	_result_tweens.clear()


func toggle_stats() -> void:
	if damage_stats_panel == null or stats_toggle_btn == null:
		return
	damage_stats_panel.visible = not damage_stats_panel.visible
	stats_toggle_btn.text = TranslationServer.translate("BATTLE_HIDE_STATS") if damage_stats_panel.visible else TranslationServer.translate("BATTLE_SHOW_STATS")


func lock_buttons() -> void:
	if result_overlay != null:
		result_overlay.visible = false
	for b: Button in [next_btn, retry_btn, home_btn, go_heroes_btn, go_formation_btn]:
		if b != null:
			b.disabled = true


func reset_buttons() -> void:
	if result_overlay != null:
		result_overlay.visible = false
	for b: Button in [next_btn, retry_btn, home_btn, go_heroes_btn, go_formation_btn]:
		if b != null:
			b.disabled = false


static func build_defeat_diagnosis() -> String:
	var filled_slots: int = 0
	for hid: String in GameState.formation:
		if not hid.is_empty() and GameState.has_hero(hid):
			filled_slots += 1
	if filled_slots < mini(5, GameState.owned_heroes.size()):
		return "Gợi ý điểm yếu: Đội hình mới xếp %d/5 tướng! Bấm 'Đội Hình' để điền đủ 5 tướng." % filled_slots
	if GameState.has_better_unequipped_gear():
		return "Gợi ý điểm yếu: Trong Kho Đồ đang có trang bị mạnh hơn chưa mặc! Bấm 'Kho Đồ' hoặc 'Nâng Tướng' để lắp ngay."
	if GameState.has_any_hero_actionable_upgrade():
		return "Gợi ý điểm yếu: Tướng chủ lực đủ tài nguyên Lên cấp / Nâng sao! Bấm 'Nâng Tướng' để tăng Lực Chiến."
	if GameState.summon_tickets >= 1 or GameState.gems >= GachaSystem.get_single_gem_cost():
		return "Gợi ý điểm yếu: Hãy thử 'Triệu Hồi' thêm tướng SR/SSR hoặc đổi bố cục 2-3 / 3-2 khắc chế hệ địch."
	return "Gợi ý: Hãy nhận Rương Treo Máy / Nhiệm Vụ để nâng cấp tướng, hoặc sắp lại hàng trước/sau!"


func show_result(
	battle_result: Dictionary,
	unit_meta: Dictionary,
	reward_text: String,
	reward_items: Array[Dictionary],
	can_next: bool,
	can_retry: bool,
	max_rounds: int
) -> void:
	kill_tweens()
	result_title.scale = Vector2.ONE
	result_title.modulate.a = 1.0
	var won: bool = int(battle_result.get("winner_team", 1)) == 0
	var rounds: int = int(battle_result.get("rounds", 0))

	for child: Node in reward_cards_row.get_children():
		reward_cards_row.remove_child(child)
		child.queue_free()
	reward_cards_row.visible = false
	defeat_shortcut_row.visible = not won

	if won:
		result_title.text = TranslationServer.translate("BATTLE_VICTORY")
		result_title.add_theme_color_override("font_color", Color(0.76, 0.48, 0.06, 1.0))
		AudioManager.play_sfx("sfx_victory", 0.0, 1.0)
	else:
		result_title.text = TranslationServer.translate("BATTLE_DEFEAT")
		result_title.add_theme_color_override("font_color", Color(0.76, 0.18, 0.16, 1.0))
		AudioManager.play_sfx("sfx_defeat", 0.0, 0.0)

	result_detail.text = "Kết thúc sau %d / %d hiệp." % [rounds, maxi(1, max_rounds)]
	reward_label.text = reward_text
	next_btn.visible = can_next
	retry_btn.visible = can_retry

	populate_damage_stats(battle_result, unit_meta)
	damage_stats_panel.visible = false
	stats_toggle_btn.text = TranslationServer.translate("BATTLE_SHOW_STATS")
	UiThemeHelper.pop_in_popup(result_overlay, result_panel)

	if won and host != null and host.is_inside_tree():
		var title_sz: Vector2 = result_title.size
		if title_sz.x <= 1.0 or title_sz.y <= 1.0:
			title_sz = result_title.get_combined_minimum_size()
		result_title.pivot_offset = title_sz * 0.5
		result_title.scale = Vector2(2.05, 2.05)
		result_title.modulate.a = 0.0
		var slam_tw: Tween = host.create_tween()
		if slam_tw != null:
			_result_tweens.append(slam_tw)
			slam_tw.set_parallel(true)
			slam_tw.tween_property(result_title, "modulate:a", 1.0, 0.14)
			slam_tw.tween_property(result_title, "scale", Vector2(0.94, 0.94), 0.18).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
			slam_tw.chain().tween_property(result_title, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	if not reward_items.is_empty():
		reward_cards_row.visible = true
		for idx: int in range(reward_items.size()):
			var item: Dictionary = reward_items[idx]
			var tile: PanelContainer = _make_reward_tile(item)
			reward_cards_row.add_child(tile)
			if host != null and host.is_inside_tree():
				tile.modulate.a = 0.0
				tile.scale = Vector2(0.6, 0.6)
				tile.pivot_offset = Vector2(60.0, 44.0)
				var t_tw: Tween = host.create_tween()
				if t_tw != null:
					_result_tweens.append(t_tw)
					t_tw.tween_interval(0.18 + float(idx) * 0.09)
					t_tw.set_parallel(true)
					t_tw.tween_property(tile, "modulate:a", 1.0, 0.16)
					t_tw.tween_property(tile, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func populate_damage_stats(battle_result: Dictionary, unit_meta: Dictionary) -> void:
	for c: Node in damage_stats_vbox.get_children():
		damage_stats_vbox.remove_child(c)
		c.queue_free()

	var dmg_by_uid: Dictionary = {}
	var heal_by_uid: Dictionary = {}
	for uid_v: Variant in unit_meta.keys():
		var uid: String = str(uid_v)
		if int((unit_meta[uid] as Dictionary).get("team", 1)) == 0:
			dmg_by_uid[uid] = 0
			heal_by_uid[uid] = 0

	for raw_ev: Variant in battle_result.get("events", []):
		var ev: BattleEvent = raw_ev as BattleEvent
		if ev == null:
			continue
		if (ev.type == BattleEvent.Type.DAMAGE or ev.type == BattleEvent.Type.BURN_TICK) and dmg_by_uid.has(ev.actor_id):
			dmg_by_uid[ev.actor_id] = int(dmg_by_uid[ev.actor_id]) + ev.amount
		elif ev.type == BattleEvent.Type.HEAL and heal_by_uid.has(ev.actor_id):
			heal_by_uid[ev.actor_id] = int(heal_by_uid[ev.actor_id]) + ev.amount

	var max_dmg: int = 1
	var uids: Array[String] = []
	for u_v: Variant in dmg_by_uid.keys():
		var uid: String = str(u_v)
		uids.append(uid)
		max_dmg = maxi(max_dmg, int(dmg_by_uid[uid]))
	uids.sort_custom(func(a: String, b: String) -> bool: return int(dmg_by_uid[a]) > int(dmg_by_uid[b]))

	var bar_bg: StyleBoxFlat = StyleBoxFlat.new()
	bar_bg.bg_color = Color(0.06, 0.08, 0.14, 1.0)
	bar_bg.set_corner_radius_all(4)
	var bar_fill: StyleBoxFlat = StyleBoxFlat.new()
	bar_fill.bg_color = UiThemeHelper.COL_GOLD_BORDER
	bar_fill.set_corner_radius_all(4)

	for uid: String in uids:
		var meta: Dictionary = unit_meta[uid] as Dictionary
		var d_val: int = int(dmg_by_uid[uid])
		var h_val: int = int(heal_by_uid[uid])
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)

		var ic: TextureRect = TextureRect.new()
		ic.custom_minimum_size = Vector2(36.0, 36.0)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.texture = GameState.get_hero_portrait_texture(str(meta.get("hero_id", "")))
		row.add_child(ic)

		var nm: Label = Label.new()
		nm.custom_minimum_size = Vector2(140.0, 0.0)
		nm.text = str(meta.get("name", uid))
		nm.clip_text = true
		nm.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		nm.add_theme_font_size_override("font_size", 17)
		nm.add_theme_color_override("font_color", UiThemeHelper.COL_PARCHMENT_BG)
		row.add_child(nm)

		var bar: ProgressBar = ProgressBar.new()
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bar.custom_minimum_size = Vector2(140.0, 14.0)
		bar.max_value = float(max_dmg)
		bar.value = float(d_val)
		bar.show_percentage = false
		bar.add_theme_stylebox_override("background", bar_bg)
		bar.add_theme_stylebox_override("fill", bar_fill)
		row.add_child(bar)

		var val_l: Label = Label.new()
		val_l.custom_minimum_size = Vector2(145.0, 0.0)
		val_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		var h_str: String = "  +%s HP" % UiFormat.compact_short(h_val) if h_val > 0 else ""
		val_l.text = "%s ST%s" % [UiFormat.compact_number(d_val), h_str]
		val_l.add_theme_font_size_override("font_size", 16)
		val_l.add_theme_color_override("font_color", UiThemeHelper.COL_GOLD_BORDER)
		row.add_child(val_l)

		damage_stats_vbox.add_child(row)


func _make_reward_tile(item: Dictionary) -> PanelContainer:
	var tile: PanelContainer = PanelContainer.new()
	tile.custom_minimum_size = Vector2(124.0, 88.0)
	tile.add_theme_stylebox_override(
		"panel",
		UiThemeHelper.make_panel_style(Color(0.16, 0.13, 0.10, 0.96), item["col"] as Color, 10, 2, 8)
	)
	var vb: VBoxContainer = VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 3)
	tile.add_child(vb)

	var ic: TextureRect = TextureRect.new()
	ic.custom_minimum_size = Vector2(34.0, 34.0)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.texture = GameState.get_ui_icon(str(item["icon"]))
	vb.add_child(ic)

	var amt: Label = Label.new()
	amt.text = str(item["amount"])
	amt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	amt.add_theme_font_size_override("font_size", 18)
	amt.add_theme_color_override("font_color", item["col"] as Color)
	vb.add_child(amt)

	var nm: Label = Label.new()
	nm.text = str(item["name"])
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nm.add_theme_font_size_override("font_size", 13)
	nm.add_theme_color_override("font_color", Color(0.92, 0.88, 0.80, 1.0))
	vb.add_child(nm)
	return tile
