extends Control

const HERO_CARD_SCENE: PackedScene = preload("res://scenes/components/hero_card.tscn")

var _show_only_owned: bool = false
var _element_filter: int = -1
var _class_filter: int = -1
var _rarity_filter: int = -1
var _sort_mode: int = 0 # 0 = LC, 1 = Cấp, 2 = Bậc
var _visible_hero_ids: Array[String] = []
var _card_pool: Dictionary = {} # hero_id -> PanelContainer (tái sử dụng node, không queue_free toàn lưới)

@onready var root_hbox: HBoxContainer = $RootHBox
@onready var main_panel: PanelContainer = $RootHBox/MainParchment
@onready var owned_btn: Button = $RootHBox/LeftRibbon/OwnedBtn
@onready var all_btn: Button = $RootHBox/LeftRibbon/AllBtn
@onready var coll_panel: PanelContainer = $RootHBox/LeftRibbon/CollectionPanel
@onready var coll_title: Label = $RootHBox/LeftRibbon/CollectionPanel/VBox/CollTitle
@onready var coll_pct_label: Label = $RootHBox/LeftRibbon/CollectionPanel/VBox/CollPctLabel
@onready var coll_bar: ProgressBar = $RootHBox/LeftRibbon/CollectionPanel/VBox/CollBar
@onready var count_label: Label = $RootHBox/MainParchment/VBox/TopHeader/CountLabel
@onready var class_filter_btn: Button = $RootHBox/MainParchment/VBox/TopHeader/ClassFilterBtn
@onready var rarity_filter_btn: Button = $RootHBox/MainParchment/VBox/TopHeader/RarityFilterBtn
@onready var sort_btn: Button = $RootHBox/MainParchment/VBox/TopHeader/SortBtn
@onready var hero_grid: GridContainer = $RootHBox/MainParchment/VBox/Scroll/HeroGrid
@onready var filter_all_btn: Button = $RootHBox/MainParchment/VBox/FilterRow/FilterAllBtn
@onready var filter_fire_btn: Button = $RootHBox/MainParchment/VBox/FilterRow/FilterFireBtn
@onready var filter_wind_btn: Button = $RootHBox/MainParchment/VBox/FilterRow/FilterWindBtn
@onready var filter_earth_btn: Button = $RootHBox/MainParchment/VBox/FilterRow/FilterEarthBtn
@onready var filter_water_btn: Button = $RootHBox/MainParchment/VBox/FilterRow/FilterWaterBtn
@onready var detail_popup: Control = $HeroDetailPopup


func _ready() -> void:
	UiThemeHelper.apply_dark_hud_panel(main_panel, 12)
	UiThemeHelper.apply_dark_hud_panel(coll_panel, 10)
	UiThemeHelper.apply_bronze_button(class_filter_btn)
	UiThemeHelper.apply_bronze_button(rarity_filter_btn)
	UiThemeHelper.apply_bronze_button(sort_btn)
	UiThemeHelper.apply_heading_font(count_label, 24)
	count_label.add_theme_color_override("font_color", UiThemeHelper.COL_GOLD_BORDER)
	coll_title.add_theme_color_override("font_color", UiThemeHelper.COL_GOLD_BORDER)
	UiThemeHelper.apply_heading_font(coll_pct_label, 26)
	coll_pct_label.add_theme_color_override("font_color", UiThemeHelper.COL_PARCHMENT_BG)

	var bar_bg: StyleBoxFlat = StyleBoxFlat.new()
	bar_bg.bg_color = Color(0.05, 0.08, 0.13, 0.92)
	bar_bg.set_corner_radius_all(6)
	bar_bg.border_color = UiThemeHelper.COL_GOLD_BORDER
	bar_bg.set_border_width_all(1)
	var bar_fill: StyleBoxFlat = StyleBoxFlat.new()
	bar_fill.bg_color = UiThemeHelper.COL_TEAL_TOP
	bar_fill.set_corner_radius_all(5)
	coll_bar.add_theme_stylebox_override("background", bar_bg)
	coll_bar.add_theme_stylebox_override("fill", bar_fill)

	# Gắn icon hệ thật lên 4 nút lọc hệ
	filter_fire_btn.icon = GameState.get_element_icon(GameEnums.Element.FIRE)
	filter_wind_btn.icon = GameState.get_element_icon(GameEnums.Element.WIND)
	filter_earth_btn.icon = GameState.get_element_icon(GameEnums.Element.EARTH)
	filter_water_btn.icon = GameState.get_element_icon(GameEnums.Element.WATER)
	for fb: Button in [filter_all_btn, filter_fire_btn, filter_wind_btn, filter_earth_btn, filter_water_btn]:
		fb.expand_icon = true
		UiThemeHelper.apply_bronze_button(fb)

	owned_btn.pressed.connect(func() -> void: _set_mode(true))
	all_btn.pressed.connect(func() -> void: _set_mode(false))
	class_filter_btn.pressed.connect(_cycle_class_filter)
	rarity_filter_btn.pressed.connect(_cycle_rarity_filter)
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


func _cycle_class_filter() -> void:
	var order: Array[int] = [
		-1,
		GameEnums.HeroClass.WARRIOR,
		GameEnums.HeroClass.ASSASSIN,
		GameEnums.HeroClass.ARCHER,
		GameEnums.HeroClass.MAGE,
		GameEnums.HeroClass.PRIEST,
	]
	var idx: int = order.find(_class_filter)
	_class_filter = order[(idx + 1) % order.size()]
	refresh_list()


func _cycle_rarity_filter() -> void:
	var order: Array[int] = [-1, GameEnums.Rarity.SSR, GameEnums.Rarity.SR, GameEnums.Rarity.R]
	var idx: int = order.find(_rarity_filter)
	_rarity_filter = order[(idx + 1) % order.size()]
	refresh_list()


func _cycle_sort() -> void:
	_sort_mode = (_sort_mode + 1) % 3
	refresh_list()


func refresh_list() -> void:
	var owned_c: int = GameState.owned_heroes.size()
	var total_c: int = maxi(1, GameState.hero_defs.size())
	owned_btn.text = "Sở Hữu\n(%d)" % owned_c
	all_btn.text = "Từ Điển\n(%d)" % total_c
	coll_pct_label.text = "%d/%d" % [owned_c, total_c]
	coll_bar.max_value = float(total_c)
	coll_bar.value = float(owned_c)

	class_filter_btn.text = "Nghề: Tất cả" if _class_filter == -1 else "Nghề: %s" % GameEnums.class_to_vi(_class_filter as GameEnums.HeroClass)
	rarity_filter_btn.text = "Bậc: Tất cả" if _rarity_filter == -1 else "Bậc: %s" % GameEnums.rarity_to_string(_rarity_filter as GameEnums.Rarity)
	sort_btn.text = "Xếp: Lực Chiến" if _sort_mode == 0 else ("Xếp: Cấp Độ" if _sort_mode == 1 else "Xếp: Bậc Hiếm")

	owned_btn.disabled = _show_only_owned
	all_btn.disabled = not _show_only_owned
	if _show_only_owned:
		UiThemeHelper.apply_teal_cta(owned_btn)
		UiThemeHelper.apply_bronze_button(all_btn)
	else:
		UiThemeHelper.apply_bronze_button(owned_btn)
		UiThemeHelper.apply_teal_cta(all_btn)

	var elem_btns: Dictionary = {
		-1: filter_all_btn,
		GameEnums.Element.FIRE: filter_fire_btn,
		GameEnums.Element.WIND: filter_wind_btn,
		GameEnums.Element.EARTH: filter_earth_btn,
		GameEnums.Element.WATER: filter_water_btn,
	}
	for ek: Variant in elem_btns.keys():
		var b: Button = elem_btns[ek] as Button
		var active: bool = int(ek) == _element_filter
		b.disabled = active
		if active:
			UiThemeHelper.apply_teal_cta(b)
		else:
			UiThemeHelper.apply_bronze_button(b)

	var filtered: Array[HeroDefinition] = []
	for def: HeroDefinition in GameState.get_all_hero_definitions():
		var inst: HeroInstance = GameState.get_hero_instance(def.id)
		if _show_only_owned and inst == null:
			continue
		if _element_filter != -1 and int(def.element) != _element_filter:
			continue
		if _class_filter != -1 and int(def.hero_class) != _class_filter:
			continue
		if _rarity_filter != -1 and int(def.rarity) != _rarity_filter:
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

	# Tái sử dụng HeroCard trong _card_pool để giữ 60 FPS khi nâng cấp liên tục hoặc lọc
	var visible_set: Dictionary = {}
	_visible_hero_ids.clear()
	var slot_order: int = 0
	for def: HeroDefinition in filtered:
		_visible_hero_ids.append(def.id)
		visible_set[def.id] = true
		var card: PanelContainer = _card_pool.get(def.id, null) as PanelContainer
		if card == null or not is_instance_valid(card):
			card = HERO_CARD_SCENE.instantiate() as PanelContainer
			hero_grid.add_child(card)
			card.connect("card_pressed", _on_hero_card_pressed)
			_card_pool[def.id] = card
		card.visible = true
		hero_grid.move_child(card, slot_order)
		slot_order += 1
		var inst: HeroInstance = GameState.get_hero_instance(def.id)
		var stats: StatCalculator.HeroStats = GameState.get_hero_stats(def.id)
		card.call("setup", def, inst, stats)

	for pooled_id_v: Variant in _card_pool.keys():
		var pid: String = str(pooled_id_v)
		if not visible_set.has(pid):
			var pc: PanelContainer = _card_pool[pid] as PanelContainer
			if pc != null and is_instance_valid(pc):
				pc.visible = false

	count_label.text = "LINH TƯỚNG (%d/%d)" % [filtered.size(), total_c]


func _on_hero_card_pressed(hero_id: String) -> void:
	detail_popup.call("show_hero_in_list", hero_id, _visible_hero_ids)


func open_hero_detail(hero_id: String) -> void:
	var ids: Array[String] = _visible_hero_ids.duplicate()
	if not ids.has(hero_id):
		ids.insert(0, hero_id)
	detail_popup.call("show_hero_in_list", hero_id, ids)
