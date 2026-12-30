extends Control

const HERO_CARD_SCENE: PackedScene = preload("res://scenes/components/hero_card.tscn")

var _show_only_owned: bool = false
var _element_filter: int = -1
var _sort_mode: int = 0 # 0 = LC, 1 = Cấp, 2 = Bậc
var _visible_hero_ids: Array[String] = []

@onready var root_hbox: HBoxContainer = $RootHBox
@onready var main_panel: PanelContainer = $RootHBox/MainParchment
@onready var owned_btn: Button = $RootHBox/LeftRibbon/OwnedBtn
@onready var all_btn: Button = $RootHBox/LeftRibbon/AllBtn
@onready var count_label: Label = $RootHBox/MainParchment/VBox/TopHeader/CountLabel
@onready var sort_btn: Button = $RootHBox/MainParchment/VBox/TopHeader/SortBtn
@onready var hero_grid: GridContainer = $RootHBox/MainParchment/VBox/Scroll/HeroGrid
@onready var filter_all_btn: Button = $RootHBox/MainParchment/VBox/FilterRow/FilterAllBtn
@onready var filter_fire_btn: Button = $RootHBox/MainParchment/VBox/FilterRow/FilterFireBtn
@onready var filter_wind_btn: Button = $RootHBox/MainParchment/VBox/FilterRow/FilterWindBtn
@onready var filter_earth_btn: Button = $RootHBox/MainParchment/VBox/FilterRow/FilterEarthBtn
@onready var filter_water_btn: Button = $RootHBox/MainParchment/VBox/FilterRow/FilterWaterBtn
@onready var detail_popup: Control = $HeroDetailPopup


func _ready() -> void:
	UiThemeHelper.apply_parchment_panel(main_panel, 12)
	UiThemeHelper.apply_bronze_button(sort_btn)
	count_label.add_theme_color_override("font_color", UiThemeHelper.COL_INK_DARK)

	owned_btn.pressed.connect(func() -> void: _set_mode(true))
	all_btn.pressed.connect(func() -> void: _set_mode(false))
	sort_btn.pressed.connect(_cycle_sort)

	filter_all_btn.pressed.connect(func() -> void: _set_element_filter(-1))
	filter_fire_btn.pressed.connect(func() -> void: _set_element_filter(GameEnums.Element.FIRE))
	filter_wind_btn.pressed.connect(func() -> void: _set_element_filter(GameEnums.Element.WIND))
	filter_earth_btn.pressed.connect(func() -> void: _set_element_filter(GameEnums.Element.EARTH))
	filter_water_btn.pressed.connect(func() -> void: _set_element_filter(GameEnums.Element.WATER))

	GameState.heroes_changed.connect(refresh_list)
	GameState.resources_changed.connect(refresh_list)
	GameState.state_loaded.connect(refresh_list)
	detail_popup.z_index = 50
	detail_popup.visibility_changed.connect(_on_detail_visibility_changed)
	refresh_list()


func _on_detail_visibility_changed() -> void:
	if root_hbox != null and detail_popup != null:
		root_hbox.visible = not detail_popup.visible


func _set_mode(only_owned: bool) -> void:
	_show_only_owned = only_owned
	refresh_list()


func _set_element_filter(element_value: int) -> void:
	_element_filter = element_value
	refresh_list()


func _cycle_sort() -> void:
	_sort_mode = (_sort_mode + 1) % 3
	refresh_list()


func refresh_list() -> void:
	owned_btn.text = "Sở Hữu\n(%d)" % GameState.owned_heroes.size()
	all_btn.text = "Từ Điển\n(%d)" % GameState.hero_defs.size()
	sort_btn.text = "Xếp: Lực Chiến" if _sort_mode == 0 else ("Xếp: Cấp Độ" if _sort_mode == 1 else "Xếp: Bậc Hiếm")

	owned_btn.disabled = _show_only_owned
	all_btn.disabled = not _show_only_owned
	if _show_only_owned:
		UiThemeHelper.apply_teal_cta(owned_btn)
		UiThemeHelper.apply_bronze_button(all_btn)
	else:
		UiThemeHelper.apply_bronze_button(owned_btn)
		UiThemeHelper.apply_teal_cta(all_btn)

	filter_all_btn.disabled = _element_filter == -1
	filter_fire_btn.disabled = _element_filter == GameEnums.Element.FIRE
	filter_wind_btn.disabled = _element_filter == GameEnums.Element.WIND
	filter_earth_btn.disabled = _element_filter == GameEnums.Element.EARTH
	filter_water_btn.disabled = _element_filter == GameEnums.Element.WATER

	for child: Node in hero_grid.get_children():
		child.queue_free()

	var filtered: Array[HeroDefinition] = []
	for def: HeroDefinition in GameState.get_all_hero_definitions():
		var inst: HeroInstance = GameState.get_hero_instance(def.id)
		if _show_only_owned and inst == null:
			continue
		if _element_filter != -1 and int(def.element) != _element_filter:
			continue
		filtered.append(def)

	filtered.sort_custom(func(a: HeroDefinition, b: HeroDefinition) -> bool:
		var ia: HeroInstance = GameState.get_hero_instance(a.id)
		var ib: HeroInstance = GameState.get_hero_instance(b.id)
		var own_a: int = 1 if ia != null else 0
		var own_b: int = 1 if ib != null else 0
		if own_a != own_b:
			return own_a > own_b
		if _sort_mode == 1:
			var la: int = ia.level if ia != null else 0
			var lb: int = ib.level if ib != null else 0
			if la != lb:
				return la > lb
		elif _sort_mode == 2:
			if int(a.rarity) != int(b.rarity):
				return int(a.rarity) > int(b.rarity)
		return GameState.get_hero_stats(a.id).power > GameState.get_hero_stats(b.id).power
	)

	_visible_hero_ids.clear()
	for def: HeroDefinition in filtered:
		_visible_hero_ids.append(def.id)
		var inst: HeroInstance = GameState.get_hero_instance(def.id)
		var card: PanelContainer = HERO_CARD_SCENE.instantiate() as PanelContainer
		hero_grid.add_child(card)
		var stats: StatCalculator.HeroStats = GameState.get_hero_stats(def.id)
		card.call("setup", def, inst, stats)
		card.connect("card_pressed", _on_hero_card_pressed)

	count_label.text = "LINH TƯỚNG (%d/%d)  •  Hiển thị %d tướng (Bấm thẻ để Nâng cấp / Nâng sao / Lắp trang bị)" % [
		GameState.owned_heroes.size(),
		GameState.hero_defs.size(),
		filtered.size(),
	]


func _on_hero_card_pressed(hero_id: String) -> void:
	detail_popup.call("show_hero_in_list", hero_id, _visible_hero_ids)


func open_hero_detail(hero_id: String) -> void:
	var ids: Array[String] = _visible_hero_ids.duplicate()
	if not ids.has(hero_id):
		ids.insert(0, hero_id)
	detail_popup.call("show_hero_in_list", hero_id, ids)
