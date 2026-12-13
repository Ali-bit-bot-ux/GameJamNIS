class_name FormulaConstructorPanel
extends PanelContainer

## Interactive Baba-Is-You style drag-and-drop & click-to-place formula workbench inside GameHUD.

const FormulaTileScript := preload("res://scripts/ui/formula_tile.gd")
const FormulaSlotScript := preload("res://scripts/ui/formula_slot.gd")

const PANEL_ACCENT: Color = Color(0.36, 0.25, 0.62, 1.0)

var _built: bool = false
var _selected_tile_id: String = ""
var _header_label: Label = null
var _hint_label: Label = null
var _status_label: Label = null
var _reset_btn: Button = null
var _tile_buttons: Dictionary = {}
var _slot_buttons: Dictionary = {}
var _op_labels: Array[Label] = []


func _ready() -> void:
	name = "FormulaConstructorPanel"
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_STOP
	_ensure_built()
	refresh_localized_texts()
	refresh_from_laws()


## Builds the workbench UI nodes synchronously on first access.
func ensure_built() -> void:
	_ensure_built()


## Returns the FormulaTile button for tile_id ("m", "g", "v", "B", "0", "e").
func get_tile_button(tile_id: String) -> FormulaTileScript:
	_ensure_built()
	return _tile_buttons.get(tile_id, null) as FormulaTileScript


## Returns the FormulaSlot button for slot_id ("gravity_lhs", "gravity_rhs", "impulse_lhs", "bounce_src").
func get_slot_button(slot_id: String) -> FormulaSlotScript:
	_ensure_built()
	return _slot_buttons.get(slot_id, null) as FormulaSlotScript


## Returns the constructor reset [C] button.
func get_reset_button() -> Button:
	_ensure_built()
	return _reset_btn


## Returns the currently selected tray tile symbol for click-to-place, or "".
func get_selected_tile_id() -> String:
	return _selected_tile_id


## Syncs slot symbols, reset availability, and active effect readout from PhysicsLaws.
func refresh_from_laws() -> void:
	if not visible and not PhysicsLaws.formula_constructor_enabled:
		return
	_ensure_built()
	for slot_id: String in _slot_buttons.keys():
		var slot_btn: FormulaSlotScript = _slot_buttons[slot_id] as FormulaSlotScript
		if slot_btn != null:
			slot_btn.set_current_tile(PhysicsLaws.get_formula_slot(slot_id))
	var modified: bool = PhysicsLaws.has_custom_formula_slots()
	if _reset_btn != null:
		_reset_btn.disabled = not modified
	if _status_label != null:
		if not PhysicsLaws.formula_constructor_enabled or not modified:
			_status_label.text = _tr("constructor.status_default", "Законы стандартные")
			TextbookTheme.style_label(_status_label, 12, TextbookTheme.COLOR_INK_MUTED)
		else:
			var g_lhs: String = PhysicsLaws.get_formula_slot("gravity_lhs")
			var g_rhs: String = PhysicsLaws.get_formula_slot("gravity_rhs")
			var p_lhs: String = PhysicsLaws.get_formula_slot("impulse_lhs")
			var e_src: String = PhysicsLaws.get_formula_slot("bounce_src")
			var parts: Array[String] = []
			if g_lhs != "m" or g_rhs != "g":
				parts.append("F_g=%s*%s" % [g_lhs, g_rhs])
			if p_lhs != "m":
				parts.append("p=%s*v" % p_lhs)
			if e_src == "v":
				parts.append("e=v (|v|/6)")
			elif e_src != "e":
				parts.append("e=%s (%.2f)" % [e_src, PhysicsLaws.get_effective_elasticity()])
			_status_label.text = ", ".join(parts)
			TextbookTheme.style_label(_status_label, 12, PANEL_ACCENT)


## Refreshes localized RU/EN strings inside the workbench panel.
func refresh_localized_texts() -> void:
	_ensure_built()
	if _header_label != null:
		_header_label.text = _tr("constructor.title", "Алхимия формул [Drag / Клик]")
	if _reset_btn != null:
		_reset_btn.text = _tr("constructor.reset", "Сброс [C]")
	if _hint_label != null:
		_hint_label.text = _tr("constructor.hint", "Перетащи плитку в слот [...] или кликни: плитка -> слот")
	refresh_from_laws()


## Clears any currently selected tray tile highlight (e.g. after [C] reset).
func clear_selection() -> void:
	_clear_tile_selection()


## Re-applies font sizes and textbook styles after Large Font or theme changes.
func apply_responsive_styles() -> void:
	_ensure_built()
	if _header_label != null:
		TextbookTheme.style_label(_header_label, 13, PANEL_ACCENT)
	if _reset_btn != null:
		TextbookTheme.style_paper_button(_reset_btn, 11, 8, 3)
	if _hint_label != null:
		TextbookTheme.style_label(_hint_label, 11, TextbookTheme.COLOR_INK_MUTED)
	for op_lbl: Label in _op_labels:
		if op_lbl != null:
			TextbookTheme.style_label(op_lbl, 13, TextbookTheme.COLOR_INK_TEXT)
	for tile: Variant in _tile_buttons.values():
		if tile is FormulaTileScript:
			(tile as FormulaTileScript).refresh_style()
	refresh_from_laws()


func _ensure_built() -> void:
	if _built:
		return
	_built = true

	var style := TextbookTheme.make_paper_panel_style(Color(0.96, 0.94, 0.99, 0.96), PANEL_ACCENT, 2, 6, 8, 6)
	add_theme_stylebox_override("panel", style)

	var vbox := VBoxContainer.new()
	vbox.name = "ConstructorVBox"
	vbox.add_theme_constant_override("separation", 6)
	vbox.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(vbox)

	var top_row := HBoxContainer.new()
	top_row.name = "HeaderRow"
	top_row.add_theme_constant_override("separation", 6)
	vbox.add_child(top_row)

	var header := Label.new()
	header.name = "ConstructorTitleLabel"
	header.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	TextbookTheme.style_label(header, 13, PANEL_ACCENT)
	top_row.add_child(header)
	_header_label = header

	var reset_btn := Button.new()
	reset_btn.name = "ResetConstructorButton"
	reset_btn.focus_mode = Control.FOCUS_NONE
	TextbookTheme.style_paper_button(reset_btn, 11, 8, 3)
	reset_btn.pressed.connect(_on_reset_pressed)
	top_row.add_child(reset_btn)
	_reset_btn = reset_btn

	var hint_lbl := Label.new()
	hint_lbl.name = "ConstructorHintLabel"
	hint_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	TextbookTheme.style_label(hint_lbl, 11, TextbookTheme.COLOR_INK_MUTED)
	vbox.add_child(hint_lbl)
	_hint_label = hint_lbl

	var tray := HFlowContainer.new()
	tray.name = "TilesTray"
	tray.add_theme_constant_override("h_separation", 5)
	tray.add_theme_constant_override("v_separation", 4)
	vbox.add_child(tray)

	for tid: String in PhysicsLaws.CONSTRUCTOR_TILES:
		var tile: FormulaTileScript = FormulaTileScript.new()
		tile.set_tile_id(tid)
		tile.tile_selected.connect(_on_tile_selected)
		tray.add_child(tile)
		_tile_buttons[tid] = tile

	# Row 1: F_g = [gravity_lhs] * [gravity_rhs]
	var row_fg := _make_eq_row("RowGravityEq", "F_g = ")
	vbox.add_child(row_fg)
	_add_slot(row_fg, "gravity_lhs", "m")
	_add_op_label(row_fg, " * ")
	_add_slot(row_fg, "gravity_rhs", "g")

	# Row 2: p = [impulse_lhs] * v
	var row_p := _make_eq_row("RowImpulseEq", "p = ")
	vbox.add_child(row_p)
	_add_slot(row_p, "impulse_lhs", "m")
	_add_op_label(row_p, " * v")

	# Row 3: e = [bounce_src]
	var row_e := _make_eq_row("RowBounceEq", "e = ")
	vbox.add_child(row_e)
	_add_slot(row_e, "bounce_src", "e")

	var status_lbl := Label.new()
	status_lbl.name = "EffectStatusLabel"
	status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(status_lbl)
	_status_label = status_lbl


func _make_eq_row(row_name: String, prefix_text: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.name = row_name
	row.add_theme_constant_override("separation", 4)
	_add_op_label(row, prefix_text)
	return row


func _add_op_label(parent_row: HBoxContainer, txt: String) -> void:
	var lbl := Label.new()
	lbl.text = txt
	TextbookTheme.style_label(lbl, 13, TextbookTheme.COLOR_INK_TEXT)
	parent_row.add_child(lbl)
	_op_labels.append(lbl)


func _add_slot(parent_row: HBoxContainer, slot_id: String, default_tile: String) -> void:
	var slot_btn: FormulaSlotScript = FormulaSlotScript.new()
	slot_btn.configure_slot(slot_id, default_tile)
	slot_btn.slot_clicked.connect(_on_slot_clicked)
	slot_btn.slot_dropped.connect(_on_slot_dropped)
	parent_row.add_child(slot_btn)
	_slot_buttons[slot_id] = slot_btn


func _on_tile_selected(tile_id: String) -> void:
	_selected_tile_id = "" if _selected_tile_id == tile_id else tile_id
	for tid: String in _tile_buttons.keys():
		var tbtn: FormulaTileScript = _tile_buttons[tid] as FormulaTileScript
		if tbtn != null:
			tbtn.set_tile_selected(tid == _selected_tile_id)
	_play_scratch()


func _on_slot_clicked(slot_id: String) -> void:
	if not _selected_tile_id.is_empty():
		PhysicsLaws.set_formula_slot(slot_id, _selected_tile_id)
		_clear_tile_selection()
	else:
		var curr: String = PhysicsLaws.get_formula_slot(slot_id)
		var idx: int = PhysicsLaws.CONSTRUCTOR_TILES.find(curr)
		var next_idx: int = (idx + 1) % PhysicsLaws.CONSTRUCTOR_TILES.size()
		PhysicsLaws.set_formula_slot(slot_id, PhysicsLaws.CONSTRUCTOR_TILES[next_idx])
	_play_scratch()
	refresh_from_laws()


func _on_slot_dropped(_slot_id: String, _tile_id: String) -> void:
	_clear_tile_selection()
	_play_scratch()
	refresh_from_laws()


func _on_reset_pressed() -> void:
	_clear_tile_selection()
	PhysicsLaws.reset_formula_slots()
	_play_scratch()
	refresh_from_laws()


func _clear_tile_selection() -> void:
	_selected_tile_id = ""
	for tid: String in _tile_buttons.keys():
		var tbtn: FormulaTileScript = _tile_buttons[tid] as FormulaTileScript
		if tbtn != null:
			tbtn.set_tile_selected(false)


func _play_scratch() -> void:
	if not is_inside_tree() or get_tree() == null or DisplayServer.get_name() == "headless":
		return
	var audio_mgr: Node = get_tree().root.get_node_or_null("AudioManager")
	if audio_mgr != null and audio_mgr.has_method("play_sfx"):
		audio_mgr.call("play_sfx", "pen_scratch")


func _tr(key: String, fallback: String) -> String:
	var tree: SceneTree = get_tree() if is_inside_tree() else Engine.get_main_loop() as SceneTree
	if tree != null and tree.root != null:
		var loc: Node = tree.root.get_node_or_null("Localization")
		if loc != null and loc.has_method("tr_key"):
			return str(loc.call("tr_key", key, fallback))
	return fallback

