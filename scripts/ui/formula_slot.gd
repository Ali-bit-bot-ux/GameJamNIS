class_name FormulaSlot
extends Button

## Drop target and clickable variable slot in a rewritable physics formula equation.

signal slot_clicked(slot_id: String)
signal slot_dropped(slot_id: String, tile_id: String)

@export var slot_id: String = ""
@export var default_tile_id: String = "m"

var current_tile_id: String = "m"
var _last_styled_tile: String = ""
var _last_font_scale: float = -1.0


func _ready() -> void:
	name = "Slot_%s" % slot_id if not slot_id.is_empty() else "Slot_unknown"
	custom_minimum_size = Vector2(44.0, 28.0)
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_NONE
	if not pressed.is_connected(_on_pressed):
		pressed.connect(_on_pressed)
	set_current_tile(default_tile_id)


## Configures slot identifiers and initial default tile symbol.
func configure_slot(id: String, default_tile: String) -> void:
	slot_id = id
	default_tile_id = default_tile
	name = "Slot_%s" % slot_id
	set_current_tile(PhysicsLaws.get_formula_slot(slot_id))


## Updates the displayed tile symbol and highlights modified slots.
func set_current_tile(tile_id: String) -> void:
	var resolved: String = tile_id if not tile_id.is_empty() else default_tile_id
	var cur_scale: float = TextbookTheme.get_font_scale()
	if current_tile_id == resolved and _last_styled_tile == resolved and is_equal_approx(_last_font_scale, cur_scale):
		return
	current_tile_id = resolved
	text = "[%s]" % current_tile_id
	_last_styled_tile = current_tile_id
	_last_font_scale = cur_scale
	_apply_visual_style()


func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	if not (data is Dictionary):
		return false
	var payload: Dictionary = data as Dictionary
	return str(payload.get("type", "")) == "formula_tile" and PhysicsLaws.CONSTRUCTOR_TILES.has(str(payload.get("tile_id", "")))


func _drop_data(_at_position: Vector2, data: Variant) -> void:
	if not (data is Dictionary):
		return
	var tile_id: String = str((data as Dictionary).get("tile_id", ""))
	if tile_id.is_empty():
		return
	if PhysicsLaws.set_formula_slot(slot_id, tile_id):
		set_current_tile(PhysicsLaws.get_formula_slot(slot_id))
		slot_dropped.emit(slot_id, tile_id)


func _on_pressed() -> void:
	slot_clicked.emit(slot_id)


func _apply_visual_style() -> void:
	var modified: bool = current_tile_id != default_tile_id
	var bg: Color = Color(0.95, 0.87, 0.99, 1.0) if modified else TextbookTheme.COLOR_PAPER_CREAM
	var border: Color = Color(0.36, 0.25, 0.62, 1.0) if modified else TextbookTheme.COLOR_INK_BORDER
	var txt_col: Color = Color(0.28, 0.16, 0.52, 1.0) if modified else TextbookTheme.COLOR_INK_TEXT
	add_theme_stylebox_override("normal", TextbookTheme.make_button_style(bg, border, 6, 8, 3))
	add_theme_stylebox_override("hover", TextbookTheme.make_button_style(bg.lightened(0.05), TextbookTheme.COLOR_RED_RULE, 6, 8, 3))
	add_theme_stylebox_override("pressed", TextbookTheme.make_button_style(bg.darkened(0.06), border, 6, 8, 3))
	add_theme_stylebox_override("focus", TextbookTheme.make_button_style(bg.lightened(0.05), TextbookTheme.COLOR_RED_RULE, 6, 8, 3))
	add_theme_color_override("font_color", txt_col)
	add_theme_color_override("font_hover_color", txt_col)
	add_theme_color_override("font_pressed_color", txt_col)
	add_theme_color_override("font_focus_color", txt_col)
	add_theme_font_size_override("font_size", TextbookTheme.scaled_font(13))

