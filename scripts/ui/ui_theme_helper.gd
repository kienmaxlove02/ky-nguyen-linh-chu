class_name UiThemeHelper
extends RefCounted

# Bảng màu chuẩn Tiên Hiệp Giai đoạn 2 (đồng bộ với default_theme.tres)
const COL_DARK_BG: Color = Color(0.078, 0.11, 0.18, 1.0)       # #141C2E
const COL_PARCHMENT_BG: Color = Color(0.949, 0.89, 0.761, 1.0) # #F2E3C2
const COL_PARCHMENT_SUB: Color = Color(0.906, 0.827, 0.667, 1.0)
const COL_INK_DARK: Color = Color(0.125, 0.094, 0.071, 1.0)
const COL_INK_MUTED: Color = Color(0.329, 0.263, 0.196, 1.0)
const COL_DARK_WOOD: Color = Color(0.078, 0.11, 0.18, 0.94)    # #141C2E @ 94%
const COL_DARK_PANEL: Color = Color(0.106, 0.145, 0.235, 0.94)
const COL_GOLD_BORDER: Color = Color(0.851, 0.643, 0.255, 1.0) # #D9A441
const COL_BRONZE_BORDER: Color = Color(0.62, 0.46, 0.22, 1.0)
const COL_TEAL_TOP: Color = Color(0.059, 0.486, 0.471, 1.0)    # #0F7C78
const COL_TEAL_HOVER: Color = Color(0.082, 0.604, 0.584, 1.0)
const COL_TEAL_PRESS: Color = Color(0.043, 0.369, 0.357, 1.0)
const COL_BRONZE_BTN: Color = Color(0.145, 0.192, 0.302, 0.96)
const COL_BRONZE_HOVER: Color = Color(0.196, 0.255, 0.388, 0.98)
const COL_DANGER: Color = Color(0.761, 0.231, 0.196, 1.0)      # #C23B32

const FONT_TITLE_LG: int = 36
const FONT_TITLE_MD: int = 32
const FONT_BODY: int = 22
const FONT_SUB: int = 20
const TOUCH_PRIMARY_H: float = 88.0
const TOUCH_SECONDARY_MIN: Vector2 = Vector2(80.0, 80.0)

const HEADING_FONT: Font = preload("res://assets/fonts/Alegreya-Bold.ttf")
const RED_DOT_NODE_NAME: String = "_ContractRedDot"
const RARITY_FRAME_NODE_NAME: String = "_ContractRarityFrame"


static func is_reduce_motion(node: Node) -> bool:
	if node == null or not node.is_inside_tree():
		return false
	var tree: SceneTree = node.get_tree()
	if tree == null:
		return false
	var am: Node = tree.root.get_node_or_null("AudioManager")
	if am != null:
		return bool(am.get("reduce_motion"))
	return false


static func apply_heading_font(lbl: Label, size_px: int = FONT_TITLE_MD) -> void:
	if lbl == null:
		return
	lbl.add_theme_font_override("font", HEADING_FONT)
	lbl.add_theme_font_size_override("font_size", size_px)


static func apply_danger_button(btn: Button) -> void:
	if btn == null:
		return
	btn.add_theme_stylebox_override("normal", make_panel_style(COL_DANGER, COL_GOLD_BORDER, 12, 2, 10))
	btn.add_theme_stylebox_override("hover", make_panel_style(COL_DANGER.lightened(0.12), Color(1.0, 0.90, 0.62, 1.0), 12, 2, 10))
	btn.add_theme_stylebox_override("pressed", make_panel_style(COL_DANGER.darkened(0.16), COL_GOLD_BORDER, 12, 2, 10))
	btn.add_theme_stylebox_override("focus", make_panel_style(COL_DANGER.lightened(0.10), COL_GOLD_BORDER, 12, 2, 10))
	btn.add_theme_stylebox_override("disabled", make_panel_style(Color(0.32, 0.22, 0.22, 0.78), Color(0.50, 0.44, 0.38, 0.75), 12, 2, 10))
	btn.add_theme_color_override("font_color", COL_PARCHMENT_BG)
	apply_press_bounce(btn)


static func make_panel_style(bg: Color, border: Color, radius: int = 12, border_w: int = 2, pad: int = 12) -> StyleBoxFlat:
	var s: StyleBoxFlat = StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(border_w)
	s.set_corner_radius_all(radius)
	s.shadow_color = Color(0.0, 0.0, 0.0, 0.35)
	s.shadow_size = 5
	s.shadow_offset = Vector2(0.0, 3.0)
	s.content_margin_left = float(pad)
	s.content_margin_right = float(pad)
	s.content_margin_top = float(pad)
	s.content_margin_bottom = float(pad)
	return s


static func make_9slice_style(tex: Texture2D, margin_h: float, margin_v: float, pad_h: float, pad_v: float, tint: Color = Color.WHITE) -> StyleBoxTexture:
	var s: StyleBoxTexture = StyleBoxTexture.new()
	s.texture = tex
	s.texture_margin_left = margin_h
	s.texture_margin_right = margin_h
	s.texture_margin_top = margin_v
	s.texture_margin_bottom = margin_v
	s.content_margin_left = pad_h
	s.content_margin_right = pad_h
	s.content_margin_top = pad_v
	s.content_margin_bottom = pad_v
	s.modulate_color = tint
	s.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	s.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	return s


static func apply_press_bounce(btn: BaseButton) -> void:
	if btn == null or btn.has_meta("_press_bounce_wired"):
		return
	btn.set_meta("_press_bounce_wired", true)
	btn.button_down.connect(func() -> void:
		if not is_instance_valid(btn) or btn.disabled or not btn.is_inside_tree():
			return
		var tree: SceneTree = btn.get_tree()
		if tree != null:
			var am: Node = tree.root.get_node_or_null("AudioManager")
			if am != null and am.has_method("play_click"):
				am.call("play_click")
		if is_reduce_motion(btn):
			return
		btn.set_meta("_press_active", true)
		btn.pivot_offset = btn.size * 0.5
		if btn.has_meta("_press_tw"):
			var prev: Tween = btn.get_meta("_press_tw") as Tween
			if prev != null and prev.is_valid():
				prev.kill()
		var tw: Tween = btn.create_tween()
		if tw == null:
			return
		btn.set_meta("_press_tw", tw)
		tw.tween_property(btn, "scale", Vector2(0.94, 0.94), 0.06).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	)
	var release_fn: Callable = func() -> void:
		if not is_instance_valid(btn) or not btn.is_inside_tree():
			return
		var was_pressed: bool = btn.has_meta("_press_active") and bool(btn.get_meta("_press_active"))
		if not was_pressed and btn.scale.is_equal_approx(Vector2.ONE):
			return
		btn.set_meta("_press_active", false)
		btn.pivot_offset = btn.size * 0.5
		if btn.has_meta("_press_tw"):
			var prev: Tween = btn.get_meta("_press_tw") as Tween
			if prev != null and prev.is_valid():
				prev.kill()
		var tw: Tween = btn.create_tween()
		if tw == null:
			btn.scale = Vector2.ONE
			return
		btn.set_meta("_press_tw", tw)
		tw.tween_property(btn, "scale", Vector2.ONE, 0.11).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	btn.button_up.connect(release_fn)
	btn.mouse_exited.connect(release_fn)


static func pop_in_popup(overlay: Control, content_panel: Control = null) -> void:
	if overlay == null:
		return
	overlay.visible = true
	if not overlay.is_inside_tree() or is_reduce_motion(overlay):
		overlay.modulate.a = 1.0
		if content_panel != null:
			content_panel.scale = Vector2.ONE
		return
	if overlay.has_meta("_pop_tw"):
		var prev_tw: Tween = overlay.get_meta("_pop_tw") as Tween
		if prev_tw != null and prev_tw.is_valid():
			prev_tw.kill()
	overlay.modulate.a = 0.0
	var tw: Tween = overlay.create_tween()
	if tw == null:
		overlay.modulate.a = 1.0
		if content_panel != null:
			content_panel.scale = Vector2.ONE
		return
	overlay.set_meta("_pop_tw", tw)
	tw.set_parallel(true)
	tw.tween_property(overlay, "modulate:a", 1.0, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if content_panel != null:
		var ref_sz: Vector2 = content_panel.size
		if ref_sz.x <= 1.0 or ref_sz.y <= 1.0:
			ref_sz = content_panel.get_combined_minimum_size()
		content_panel.pivot_offset = ref_sz * 0.5
		content_panel.scale = Vector2(0.88, 0.88)
		tw.tween_property(content_panel, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


static func apply_building_button(btn: Button, accent: Color) -> void:
	var bg_n: Color = Color(0.078, 0.11, 0.18, 0.84).lerp(accent, 0.16)
	var bg_h: Color = bg_n.lightened(0.12)
	btn.add_theme_stylebox_override("normal", make_panel_style(bg_n, COL_GOLD_BORDER, 14, 2, 10))
	btn.add_theme_stylebox_override("hover", make_panel_style(bg_h, Color(1.0, 0.90, 0.54, 1.0), 14, 3, 10))
	btn.add_theme_stylebox_override("pressed", make_panel_style(bg_n.darkened(0.15), COL_GOLD_BORDER, 14, 3, 10))
	btn.add_theme_stylebox_override("focus", make_panel_style(bg_h, COL_GOLD_BORDER, 14, 3, 10))
	btn.add_theme_color_override("font_color", COL_PARCHMENT_BG)
	apply_press_bounce(btn)


static func apply_parchment_panel(panel: PanelContainer, pad: int = 12) -> void:
	panel.add_theme_stylebox_override(
		"panel",
		make_panel_style(COL_PARCHMENT_BG, COL_BRONZE_BORDER, 14, 3, pad)
	)


static func apply_parchment_card(panel: PanelContainer, pad: int = 10) -> void:
	panel.add_theme_stylebox_override(
		"panel",
		make_panel_style(COL_PARCHMENT_SUB, COL_GOLD_BORDER, 10, 2, pad)
	)


static func apply_dark_hud_panel(panel: PanelContainer, pad: int = 10) -> void:
	var tex: Texture2D = AssetContract.get_ui_texture("panel_dark")
	if tex != null:
		panel.add_theme_stylebox_override(
			"panel",
			make_9slice_style(tex, 24.0, 16.0, float(pad + 6), float(pad), Color.WHITE)
		)
	else:
		panel.add_theme_stylebox_override(
			"panel",
			make_panel_style(COL_DARK_WOOD, COL_GOLD_BORDER, 10, 2, pad)
		)


static func apply_teal_cta(btn: Button) -> void:
	var tex: Texture2D = AssetContract.get_ui_texture("btn_primary")
	var compact: bool = btn.custom_minimum_size.x > 0.0 and btn.custom_minimum_size.x < 110.0
	var mh: float = 16.0 if compact else 28.0
	var mv: float = 14.0 if compact else 20.0
	var ph: float = 8.0 if compact else 14.0
	var pv: float = 6.0 if compact else 10.0
	if tex != null:
		btn.add_theme_stylebox_override("normal", make_9slice_style(tex, mh, mv, ph, pv, Color.WHITE))
		btn.add_theme_stylebox_override("hover", make_9slice_style(tex, mh, mv, ph, pv, Color(1.10, 1.10, 1.06, 1.0)))
		btn.add_theme_stylebox_override("pressed", make_9slice_style(tex, mh, mv, ph, pv, Color(0.84, 0.84, 0.84, 1.0)))
		btn.add_theme_stylebox_override("focus", make_9slice_style(tex, mh, mv, ph, pv, Color(1.06, 1.06, 1.02, 1.0)))
		btn.add_theme_stylebox_override("disabled", make_9slice_style(tex, mh, mv, ph, pv, Color(0.55, 0.55, 0.55, 0.78)))
	else:
		btn.add_theme_stylebox_override("normal", make_panel_style(COL_TEAL_TOP, Color(0.95, 0.88, 0.66, 1.0), 10, 2, int(pv)))
		btn.add_theme_stylebox_override("hover", make_panel_style(COL_TEAL_HOVER, Color(1.0, 0.94, 0.72, 1.0), 10, 2, int(pv)))
		btn.add_theme_stylebox_override("pressed", make_panel_style(COL_TEAL_PRESS, Color(0.98, 0.86, 0.50, 1.0), 10, 2, int(pv)))
		btn.add_theme_stylebox_override("focus", make_panel_style(COL_TEAL_HOVER, Color(1.0, 0.94, 0.72, 1.0), 10, 2, int(pv)))
		btn.add_theme_stylebox_override("disabled", make_panel_style(Color(0.24, 0.34, 0.34, 0.75), Color(0.58, 0.54, 0.45, 0.75), 10, 2, int(pv)))
	btn.add_theme_color_override("font_color", Color(1.0, 0.99, 0.96, 1.0))
	btn.add_theme_color_override("font_hover_color", Color(1.0, 0.98, 0.85, 1.0))
	btn.add_theme_color_override("font_disabled_color", Color(0.75, 0.75, 0.75, 0.82))
	apply_press_bounce(btn)


static func apply_bronze_button(btn: Button) -> void:
	var tex: Texture2D = AssetContract.get_ui_texture("btn_secondary")
	var compact: bool = btn.custom_minimum_size.x > 0.0 and btn.custom_minimum_size.x < 110.0
	var mh: float = 16.0 if compact else 28.0
	var mv: float = 14.0 if compact else 18.0
	var ph: float = 8.0 if compact else 12.0
	var pv: float = 6.0 if compact else 8.0
	if tex != null:
		btn.add_theme_stylebox_override("normal", make_9slice_style(tex, mh, mv, ph, pv, Color.WHITE))
		btn.add_theme_stylebox_override("hover", make_9slice_style(tex, mh, mv, ph, pv, Color(1.10, 1.08, 1.04, 1.0)))
		btn.add_theme_stylebox_override("pressed", make_9slice_style(tex, mh, mv, ph, pv, Color(0.84, 0.82, 0.80, 1.0)))
		btn.add_theme_stylebox_override("focus", make_9slice_style(tex, mh, mv, ph, pv, Color(1.06, 1.05, 1.02, 1.0)))
		btn.add_theme_stylebox_override("disabled", make_9slice_style(tex, mh, mv, ph, pv, Color(0.55, 0.55, 0.55, 0.78)))
	else:
		btn.add_theme_stylebox_override("normal", make_panel_style(COL_BRONZE_BTN, Color(0.92, 0.80, 0.54, 1.0), 10, 2, int(pv)))
		btn.add_theme_stylebox_override("hover", make_panel_style(COL_BRONZE_HOVER, Color(1.0, 0.88, 0.60, 1.0), 10, 2, int(pv)))
		btn.add_theme_stylebox_override("pressed", make_panel_style(Color(0.52, 0.37, 0.16, 1.0), Color(0.98, 0.86, 0.50, 1.0), 10, 2, int(pv)))
		btn.add_theme_stylebox_override("focus", make_panel_style(COL_BRONZE_HOVER, Color(1.0, 0.88, 0.60, 1.0), 10, 2, int(pv)))
		btn.add_theme_stylebox_override("disabled", make_panel_style(Color(0.36, 0.30, 0.22, 0.75), Color(0.55, 0.48, 0.38, 0.75), 10, 2, int(pv)))
	btn.add_theme_color_override("font_color", Color(1.0, 0.98, 0.92, 1.0))
	btn.add_theme_color_override("font_disabled_color", Color(0.75, 0.72, 0.68, 0.82))
	apply_press_bounce(btn)


static func set_red_dot(target: Control, show_dot: bool, dot_size: float = 16.0, offset_x: float = -3.0, offset_y: float = 3.0) -> void:
	if target == null:
		return
	var dot: TextureRect = target.get_node_or_null(RED_DOT_NODE_NAME) as TextureRect
	if not show_dot:
		if dot != null:
			dot.visible = false
		return
	if dot == null:
		dot = TextureRect.new()
		dot.name = RED_DOT_NODE_NAME
		dot.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		dot.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dot.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		target.add_child(dot)
	dot.texture = AssetContract.get_red_dot_texture()
	dot.offset_left = offset_x - dot_size
	dot.offset_right = offset_x
	dot.offset_top = offset_y
	dot.offset_bottom = offset_y + dot_size
	dot.visible = true


static func apply_rarity_frame(target: Control, rarity: GameEnums.Rarity, bleed: float = 0.0) -> void:
	if target == null:
		return
	var tex: Texture2D = AssetContract.get_rarity_frame(rarity)
	var frame: TextureRect = target.get_node_or_null(RARITY_FRAME_NODE_NAME) as TextureRect
	if tex == null:
		if frame != null:
			frame.visible = false
		return
	if frame == null:
		frame = TextureRect.new()
		frame.name = RARITY_FRAME_NODE_NAME
		frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		frame.stretch_mode = TextureRect.STRETCH_SCALE
		frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.set_anchors_preset(Control.PRESET_FULL_RECT)
		target.add_child(frame)
	frame.offset_left = -bleed
	frame.offset_right = bleed
	frame.offset_top = -bleed
	frame.offset_bottom = bleed
	frame.texture = tex
	frame.visible = true
