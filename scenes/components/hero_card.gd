extends PanelContainer

signal card_pressed(hero_id: String)

var hero_id: String = ""

@onready var element_bar: ColorRect = $VBox/ElementBar
@onready var rarity_label: Label = $VBox/HeaderRow/RarityLabel
@onready var element_label: Label = $VBox/HeaderRow/ElementLabel
@onready var avatar_box: ColorRect = $VBox/AvatarBox
@onready var avatar_tex: TextureRect = $VBox/AvatarBox/AvatarTex
@onready var avatar_text: Label = $VBox/AvatarBox/AvatarText
@onready var name_label: Label = $VBox/NameLabel
@onready var class_label: Label = $VBox/ClassLabel
@onready var status_label: Label = $VBox/StatusLabel
@onready var power_label: Label = $VBox/PowerLabel
@onready var select_button: Button = $VBox/SelectButton


func _ready() -> void:
	select_button.pressed.connect(_on_select_pressed)


func setup(hero_def: HeroDefinition, hero_inst: HeroInstance, stats: StatCalculator.HeroStats) -> void:
	hero_id = hero_def.id
	var el_color: Color = GameEnums.element_color(hero_def.element)
	var rar_color: Color = GameEnums.rarity_color(hero_def.rarity)

	element_bar.color = el_color
	avatar_box.color = Color(el_color.r * 0.35, el_color.g * 0.35, el_color.b * 0.35, 1.0)
	var portrait: Texture2D = GameState.get_hero_portrait_texture(hero_def.id)
	avatar_tex.visible = portrait != null
	avatar_tex.texture = portrait
	avatar_text.visible = portrait == null
	avatar_text.text = "%s\n%s" % [GameEnums.class_badge(hero_def.hero_class), GameEnums.element_to_vi(hero_def.element)]

	rarity_label.text = GameEnums.rarity_to_string(hero_def.rarity)
	rarity_label.add_theme_color_override("font_color", rar_color)
	element_label.text = GameEnums.element_to_vi(hero_def.element)
	element_label.add_theme_color_override("font_color", el_color)

	name_label.text = hero_def.name
	class_label.text = "%s • %s" % [GameEnums.class_to_vi(hero_def.hero_class), hero_def.title]

	if hero_inst != null:
		var stars: String = "★".repeat(hero_inst.star)
		var dupe_txt: String = " | Trùng: %d" % hero_inst.dupes if hero_inst.dupes > 0 else ""
		status_label.text = "%s  Lv.%d%s" % [stars, hero_inst.level, dupe_txt]
		status_label.add_theme_color_override("font_color", Color(0.98, 0.85, 0.38, 1.0))
	else:
		var base_star: int = GameEnums.rarity_base_star(hero_def.rarity)
		status_label.text = "%s  (Chưa sở hữu)" % "★".repeat(base_star)
		status_label.add_theme_color_override("font_color", Color(0.62, 0.66, 0.74, 1.0))

	power_label.text = "Lực chiến: %d" % stats.power


func _on_select_pressed() -> void:
	if not hero_id.is_empty():
		card_pressed.emit(hero_id)
