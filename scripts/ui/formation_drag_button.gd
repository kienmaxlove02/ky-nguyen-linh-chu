class_name FormationDragButton
extends Button

## Nút hỗ trợ kéo-thả giữa các ô đội hình và danh sách tướng bên dưới.
signal dropped_payload(target_slot: int, payload: Dictionary)

var drag_kind: String = "slot" # "slot" hoặc "roster"
var slot_index: int = -1
var hero_id: String = ""
var allow_drop: bool = false


func _get_drag_data(_at_position: Vector2) -> Variant:
	if hero_id.is_empty():
		return null
	var preview: PanelContainer = PanelContainer.new()
	preview.add_theme_stylebox_override(
		"panel",
		UiThemeHelper.make_panel_style(Color(0.078, 0.11, 0.18, 0.92), UiThemeHelper.COL_GOLD_BORDER, 10, 2, 6)
	)
	var ic: TextureRect = TextureRect.new()
	ic.custom_minimum_size = Vector2(64.0, 64.0)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.texture = GameState.get_hero_portrait_texture(hero_id)
	preview.add_child(ic)
	set_drag_preview(preview)
	return {
		"kind": drag_kind,
		"slot": slot_index,
		"hero_id": hero_id,
	}


func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	if not allow_drop or not (data is Dictionary):
		return false
	var d: Dictionary = data as Dictionary
	return not str(d.get("hero_id", "")).is_empty()


func _drop_data(_at_position: Vector2, data: Variant) -> void:
	if data is Dictionary:
		dropped_payload.emit(slot_index, data as Dictionary)
