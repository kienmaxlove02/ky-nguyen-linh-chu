extends PanelContainer

signal card_pressed(hero_id: String)

var hero_id: String = ""

@onready var element_bar: ColorRect = $VBox/ElementBar
@onready var elem_icon: TextureRect = $VBox/HeaderRow/ElemIcon
@onready var rarity_label: Label = $VBox/HeaderRow/RarityLabel
@onready var lv_label: Label = $VBox/HeaderRow/LvLabel
@onready var silhouette: HeroSilhouette = $VBox/Silhouette
@onready var name_label: Label = $VBox/NameLabel
@onready var stars_label: Label = $VBox/StarsLabel
@onready var select_button: Button = $ClickOverlay


func _ready() -> void:
	select_button.pressed.connect(_on_select_pressed)


func setup(hero_def: HeroDefinition, hero_inst: HeroInstance, stats: StatCalculator.HeroStats) -> void:
	hero_id = hero_def.id
	var el_color: Color = GameEnums.element_color(hero_def.element)
	var rar_color: Color = GameEnums.rarity_color(hero_def.rarity)

	var bg_col: Color = Color(0.078, 0.11, 0.18, 0.96) if hero_inst != null else Color(0.09, 0.11, 0.16, 0.72)
	add_theme_stylebox_override("panel", UiThemeHelper.make_panel_style(bg_col, rar_color, 10, 3 if hero_def.rarity == GameEnums.Rarity.SSR else 2, 6))

	element_bar.color = el_color
	elem_icon.texture = GameState.get_element_icon(hero_def.element)
	rarity_label.text = "%s" % GameEnums.rarity_to_string(hero_def.rarity)
	rarity_label.add_theme_color_override("font_color", rar_color)
	rarity_label.add_theme_font_size_override("font_size", 16)
	lv_label.add_theme_font_size_override("font_size", 16)
	name_label.add_theme_font_size_override("font_size", 17)
	stars_label.add_theme_font_size_override("font_size", 15)

	silhouette.setup(hero_def.id, hero_def.element, hero_def.hero_class, hero_def.rarity, false)
	name_label.text = hero_def.name

	UiThemeHelper.apply_rarity_frame(select_button, hero_def.rarity, 0.0)

	if hero_inst != null:
		lv_label.text = "Lv.%d" % hero_inst.level
		lv_label.add_theme_color_override("font_color", UiThemeHelper.COL_PARCHMENT_BG)
		var dup: String = " +%d" % hero_inst.dupes if hero_inst.dupes > 0 else ""
		stars_label.text = "%d Sao • LC %s%s" % [hero_inst.star, UiFormat.compact_number(stats.power), dup]
		stars_label.add_theme_color_override("font_color", UiThemeHelper.COL_GOLD_BORDER)
		var star_ready: bool = bool(UpgradeSystem.can_star_up(hero_def.id).get("ok", false))
		UiThemeHelper.set_red_dot(select_button, star_ready, 16.0, -3.0, 3.0)
	else:
		lv_label.text = "Khóa"
		lv_label.add_theme_color_override("font_color", Color(0.62, 0.65, 0.72, 1.0))
		stars_label.text = "%d Sao • %s" % [GameEnums.rarity_base_star(hero_def.rarity), GameEnums.class_badge(hero_def.hero_class)]
		stars_label.add_theme_color_override("font_color", Color(0.70, 0.72, 0.78, 1.0))
		UiThemeHelper.set_red_dot(select_button, false)


func _on_select_pressed() -> void:
	if not hero_id.is_empty():
		card_pressed.emit(hero_id)
