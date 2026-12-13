class_name FormulaTile
extends Button

## Draggable and clickable physics variable tile used in FormulaConstructorPanel.

signal tile_selected(tile_id: String)

const TILE_ACCENTS: Dictionary = {
	"m": Color(0.76, 0.54, 0.16, 1.0),
	"g": Color(0.788, 0.251, 0.22, 1.0),
	"v": Color(0.18, 0.52, 0.78, 1.0),
	"B": Color(0.36, 0.25, 0.62, 1.0),
	"0": Color(0.35, 0.35, 0.38, 1.0),
	"e": Color(0.18, 0.58, 0.34, 1.0),
}

@export var tile_id: String = "m"

var _selected: bool = false


func _ready() -> void:
	name = "Tile_%s" % tile_id
	text = tile_id
	custom_minimum_size = Vector2(36.0, 28.0)
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_NONE
	if not pressed.is_connected(_on_pressed):
		pressed.connect(_on_pressed)
	_apply_visual_style()


## Updates the tile variable symbol and refreshes button styling.
func set_tile_id(next_id: String) -> void:
	tile_id = next_id
	text = tile_id
	_apply_visual_style()


## Marks this tray tile as currently selected for click-to-place mode.
func set_tile_selected(selected: bool) -> void:
	if _selected == selected:
		return
	_selected = selected
	_apply_visual_style()


## Returns true if this tile is currently selected in click-to-place mode.
func is_tile_selected() -> bool:
	return _selected


## Refreshes button style metrics cleanly after font scale changes.
func refresh_style() -> void:
	_apply_visual_style()


func _get_drag_data(_at_position: Vector2) -> Variant:
	if is_inside_tree() and (DisplayServer.get_name() != "headless" or (get_viewport() != null and get_viewport().gui_is_dragging())):
		var preview := PanelContainer.new()
		preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var accent: Color = TILE_ACCENTS.get(tile_id, TextbookTheme.COLOR_INK_BORDER) as Color
		var pstyle := TextbookTheme.make_paper_panel_style(Color(0.99, 0.96, 0.88, 0.95), accent, 2, 6, 10, 4)
		preview.add_theme_stylebox_override("panel", pstyle)
		var lbl := Label.new()
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lbl.text = tile_id
		TextbookTheme.style_label(lbl, 14, accent)
		preview.add_child(lbl)
		set_drag_preview(preview)
	return {"type": "formula_tile", "tile_id": tile_id}


func _on_pressed() -> void:
	tile_selected.emit(tile_id)


func _apply_visual_style() -> void:
	var accent: Color = TILE_ACCENTS.get(tile_id, TextbookTheme.COLOR_INK_BORDER) as Color
	var bg: Color = TextbookTheme.COLOR_BRASS_BTN if _selected else TextbookTheme.COLOR_PAPER_CREAM
	var border: Color = TextbookTheme.COLOR_RED_RULE if _selected else accent
	var txt_col: Color = TextbookTheme.COLOR_INK_TEXT if _selected else accent
	add_theme_stylebox_override("normal", TextbookTheme.make_button_style(bg, border, 6, 8, 3))
	add_theme_stylebox_override("hover", TextbookTheme.make_button_style(bg.lightened(0.06), border, 6, 8, 3))
	add_theme_stylebox_override("pressed", TextbookTheme.make_button_style(bg.darkened(0.08), border, 6, 8, 3))
	add_theme_stylebox_override("focus", TextbookTheme.make_button_style(bg.lightened(0.06), TextbookTheme.COLOR_RED_RULE, 6, 8, 3))
	add_theme_color_override("font_color", txt_col)
	add_theme_color_override("font_hover_color", txt_col)
	add_theme_color_override("font_pressed_color", txt_col)
	add_theme_color_override("font_focus_color", txt_col)
	add_theme_font_size_override("font_size", TextbookTheme.scaled_font(13))

