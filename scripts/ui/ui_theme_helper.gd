class_name UiThemeHelper
extends RefCounted

const COL_PARCHMENT_BG: Color = Color(0.95, 0.90, 0.79, 1.0)
const COL_PARCHMENT_SUB: Color = Color(0.89, 0.82, 0.68, 1.0)
const COL_INK_DARK: Color = Color(0.23, 0.16, 0.11, 1.0)
const COL_INK_MUTED: Color = Color(0.42, 0.32, 0.22, 1.0)
const COL_DARK_WOOD: Color = Color(0.14, 0.11, 0.09, 0.97)
const COL_DARK_PANEL: Color = Color(0.19, 0.15, 0.12, 0.96)
const COL_GOLD_BORDER: Color = Color(0.78, 0.60, 0.29, 1.0)
const COL_BRONZE_BORDER: Color = Color(0.46, 0.33, 0.20, 1.0)
const COL_TEAL_TOP: Color = Color(0.16, 0.65, 0.63, 1.0)
const COL_TEAL_HOVER: Color = Color(0.22, 0.74, 0.71, 1.0)
const COL_TEAL_PRESS: Color = Color(0.10, 0.48, 0.46, 1.0)
const COL_BRONZE_BTN: Color = Color(0.68, 0.50, 0.24, 1.0)
const COL_BRONZE_HOVER: Color = Color(0.78, 0.59, 0.30, 1.0)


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


static func apply_building_button(btn: Button, accent: Color) -> void:
	var bg_n: Color = Color(accent.r * 0.24 + 0.08, accent.g * 0.24 + 0.06, accent.b * 0.24 + 0.05, 0.94)
	var bg_h: Color = bg_n.lightened(0.14)
	btn.add_theme_stylebox_override("normal", make_panel_style(bg_n, Color(0.92, 0.74, 0.34, 1.0), 16, 3, 10))
	btn.add_theme_stylebox_override("hover", make_panel_style(bg_h, Color(1.0, 0.90, 0.48, 1.0), 16, 3, 10))
	btn.add_theme_stylebox_override("pressed", make_panel_style(bg_n.darkened(0.15), Color(1.0, 0.84, 0.36, 1.0), 16, 3, 10))
	btn.add_theme_stylebox_override("focus", make_panel_style(bg_h, Color(1.0, 0.90, 0.48, 1.0), 16, 3, 10))
	btn.add_theme_color_override("font_color", Color(1.0, 0.97, 0.88, 1.0))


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
	panel.add_theme_stylebox_override(
		"panel",
		make_panel_style(COL_DARK_WOOD, COL_GOLD_BORDER, 10, 2, pad)
	)


static func apply_teal_cta(btn: Button) -> void:
	btn.add_theme_stylebox_override("normal", make_panel_style(COL_TEAL_TOP, Color(0.95, 0.88, 0.66, 1.0), 10, 2, 10))
	btn.add_theme_stylebox_override("hover", make_panel_style(COL_TEAL_HOVER, Color(1.0, 0.94, 0.72, 1.0), 10, 2, 10))
	btn.add_theme_stylebox_override("pressed", make_panel_style(COL_TEAL_PRESS, Color(0.98, 0.86, 0.50, 1.0), 10, 2, 10))
	btn.add_theme_stylebox_override("focus", make_panel_style(COL_TEAL_HOVER, Color(1.0, 0.94, 0.72, 1.0), 10, 2, 10))
	btn.add_theme_color_override("font_color", Color(1.0, 0.99, 0.96, 1.0))
	btn.add_theme_color_override("font_hover_color", Color(1.0, 0.98, 0.85, 1.0))


static func apply_bronze_button(btn: Button) -> void:
	btn.add_theme_stylebox_override("normal", make_panel_style(COL_BRONZE_BTN, Color(0.92, 0.80, 0.54, 1.0), 10, 2, 8))
	btn.add_theme_stylebox_override("hover", make_panel_style(COL_BRONZE_HOVER, Color(1.0, 0.88, 0.60, 1.0), 10, 2, 8))
	btn.add_theme_stylebox_override("pressed", make_panel_style(Color(0.52, 0.37, 0.16, 1.0), Color(0.98, 0.86, 0.50, 1.0), 10, 2, 8))
	btn.add_theme_stylebox_override("focus", make_panel_style(COL_BRONZE_HOVER, Color(1.0, 0.88, 0.60, 1.0), 10, 2, 8))
	btn.add_theme_color_override("font_color", Color(1.0, 0.98, 0.92, 1.0))
