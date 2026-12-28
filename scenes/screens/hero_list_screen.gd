extends Control

const HERO_CARD_SCENE: PackedScene = preload("res://scenes/components/hero_card.tscn")

var _show_only_owned: bool = false
var _element_filter: int = -1 # -1 = tất cả, hoặc giá trị GameEnums.Element
var _sort_mode: int = 0 # 0 = Lực chiến, 1 = Cấp độ, 2 = Phẩm chất
var _visible_hero_ids: Array[String] = []

@onready var owned_btn: Button = $VBox/ModeRow/OwnedBtn
@onready var all_btn: Button = $VBox/ModeRow/AllBtn
@onready var sort_btn: Button = $VBox/ModeRow/SortBtn
@onready var filter_all_btn: Button = $VBox/FilterRow/FilterAllBtn
@onready var filter_fire_btn: Button = $VBox/FilterRow/FilterFireBtn
@onready var filter_wind_btn: Button = $VBox/FilterRow/FilterWindBtn
@onready var filter_earth_btn: Button = $VBox/FilterRow/FilterEarthBtn
@onready var filter_water_btn: Button = $VBox/FilterRow/FilterWaterBtn
@onready var count_label: Label = $VBox/CountLabel
@onready var hero_grid: GridContainer = $VBox/Scroll/HeroGrid
@onready var detail_popup: Control = $HeroDetailPopup


func _ready() -> void:
	owned_btn.pressed.connect(func() -> void: _set_mode(true))
	all_btn.pressed.connect(func() -> void: _set_mode(false))
	sort_btn.pressed.connect(_cycle_sort)

	filter_all_btn.pressed.connect(func() -> void: _set_element_filter(-1))
	filter_fire_btn.pressed.connect(func() -> void: _set_element_filter(GameEnums.Element.FIRE))
	filter_wind_btn.pressed.connect(func() -> void: _set_element_filter(GameEnums.Element.WIND))
	filter_earth_btn.pressed.connect(func() -> void: _set_element_filter(GameEnums.Element.EARTH))
	filter_water_btn.pressed.connect(func() -> void: _set_element_filter(GameEnums.Element.WATER))

	GameState.heroes_changed.connect(refresh_list)
	GameState.state_loaded.connect(refresh_list)

	refresh_list()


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
	owned_btn.text = "Sở hữu (%d)" % GameState.owned_heroes.size()
	all_btn.text = "Từ điển (%d)" % GameState.hero_defs.size()
	sort_btn.text = "Xếp: LC" if _sort_mode == 0 else ("Xếp: Cấp" if _sort_mode == 1 else "Xếp: Bậc")

	owned_btn.disabled = _show_only_owned
	all_btn.disabled = not _show_only_owned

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

	count_label.text = "Hiển thị %d Linh Tướng (bấm 'Xem chi tiết' để nâng cấp, nâng sao & lắp đồ)" % filtered.size()


func _on_hero_card_pressed(hero_id: String) -> void:
	detail_popup.call("show_hero_in_list", hero_id, _visible_hero_ids)
