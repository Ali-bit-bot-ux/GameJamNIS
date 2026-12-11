class_name GameHUD
extends Control

## Adaptive textbook margins HUD ("Формулы на полях"): live law sliders, presets,
## margin notes, timer, sandbox spawn toolbar, and responsive mobile touch controls.

signal menu_requested()
signal restart_requested()
signal vectors_toggled(enabled: bool)

const NARROW_VIEWPORT_WIDTH: float = 960.0
const OOB_TOAST_DURATION: float = 1.8

const LAW_SPECS: Array[Dictionary] = [
	{
		"name": "gravity",
		"hotkey": "1",
		"title": "Тяготение (g)",
		"min": -15.0,
		"max": 25.0,
		"step": 0.5,
		"presets": [
			{"label": "Анти", "value": -10.0},
			{"label": "Луна", "value": 1.6},
			{"label": "Земля", "value": 9.8},
		],
	},
	{
		"name": "elasticity",
		"hotkey": "2",
		"title": "Упругость (e)",
		"min": 0.0,
		"max": 0.98,
		"step": 0.02,
		"presets": [
			{"label": "Мяч", "value": 0.90},
			{"label": "Глухо", "value": 0.05},
		],
	},
	{
		"name": "friction",
		"hotkey": "3",
		"title": "Трение (μ)",
		"min": 0.0,
		"max": 1.0,
		"step": 0.02,
		"presets": [
			{"label": "Лёд", "value": 0.05},
			{"label": "Наждак", "value": 0.95},
		],
	},
	{
		"name": "hero_mass",
		"hotkey": "4",
		"title": "Масса (m)",
		"min": 0.5,
		"max": 10.0,
		"step": 0.25,
		"presets": [
			{"label": "Лёгкий", "value": 0.75},
			{"label": "Ядро", "value": 8.0},
		],
	},
	{
		"name": "magnetic_field",
		"hotkey": "5",
		"title": "Магнит (B)",
		"min": -1.0,
		"max": 1.0,
		"step": 0.05,
		"presets": [
			{"label": "Отталк", "value": -1.0},
			{"label": "0", "value": 0.0},
			{"label": "Притяж", "value": 1.0},
		],
	},
	{
		"name": "fluid_density",
		"hotkey": "6",
		"title": "Плотность (ρ)",
		"min": 0.0,
		"max": 4.0,
		"step": 0.1,
		"presets": [
			{"label": "Эфир", "value": 0.2},
			{"label": "Вода", "value": 1.0},
			{"label": "Ртуть", "value": 3.5},
		],
	},
	{
		"name": "mirror_angle",
		"hotkey": "7",
		"title": "Зеркала (θ)",
		"min": -60.0,
		"max": 60.0,
		"step": 1.0,
		"presets": [
			{"label": "-35°", "value": -35.0},
			{"label": "0°", "value": 0.0},
			{"label": "+35°", "value": 35.0},
		],
	},
	{
		"name": "wind_power",
		"hotkey": "8",
		"title": "Поток (W)",
		"min": -20.0,
		"max": 20.0,
		"step": 1.0,
		"presets": [
			{"label": "Вниз -12", "value": -12.0},
			{"label": "0", "value": 0.0},
			{"label": "Вверх +16", "value": 16.0},
		],
	},
	{
		"name": "time_scale",
		"hotkey": "9",
		"title": "Время (dt)",
		"min": 0.25,
		"max": 2.0,
		"step": 0.05,
		"presets": [
			{"label": "0.25x", "value": 0.25},
			{"label": "1.0x", "value": 1.0},
			{"label": "1.8x", "value": 1.8},
		],
	},
]

const SANDBOX_LABELS: Dictionary = {
	"steel_ball": "Стальной шар",
	"destructible_block": "Блок",
	"domino_tile": "Домино",
	"bouncy_eraser": "Батут",
	"magnet_coil": "Магнит",
	"pendulum": "Маятник",
	"ruler_catapult": "Катапульта",
	"fluid_tank": "Резервуар",
	"buoyant_raft": "Плот",
	"laser_emitter": "Лазер",
	"optic_mirror": "Зеркало",
	"thermal_vent": "Поток",
	"timed_gate": "Шлюз",
}

@onready var _top_bar_panel: PanelContainer = $TopBarPanel
@onready var _menu_btn: Button = $TopBarPanel/TopBarFlow/MenuButton
@onready var _chapter_title_label: Label = $TopBarPanel/TopBarFlow/ChapterTitleLabel
@onready var _timer_label: Label = $TopBarPanel/TopBarFlow/TimerLabel
@onready var _vectors_btn: Button = $TopBarPanel/TopBarFlow/VectorsButton
@onready var _mute_btn: Button = $TopBarPanel/TopBarFlow/MuteButton
@onready var _reset_laws_btn: Button = $TopBarPanel/TopBarFlow/ResetLawsButton
@onready var _restart_btn: Button = $TopBarPanel/TopBarFlow/RestartButton
@onready var _collapse_btn: Button = $TopBarPanel/TopBarFlow/CollapseButton

@onready var _margin_card: PanelContainer = $MarginCard
@onready var _margin_header_label: Label = $MarginCard/MarginHBox/ContentVBox/MarginHeaderLabel
@onready var _laws_scroll: ScrollContainer = $MarginCard/MarginHBox/ContentVBox/LawsScroll
@onready var _laws_container: VBoxContainer = $MarginCard/MarginHBox/ContentVBox/LawsScroll/LawsContainer
@onready var _red_margin_line: ColorRect = $MarginCard/MarginHBox/RedMarginLine

@onready var _note_banner: PanelContainer = $MarginNoteBanner
@onready var _note_label: Label = $MarginNoteBanner/MarginNoteLabel

@onready var _oob_toast: PanelContainer = $OobToast
@onready var _oob_label: Label = $OobToast/OobLabel

@onready var _sandbox_bar: PanelContainer = $SandboxBar
@onready var _sandbox_items_row: HFlowContainer = $SandboxBar/SandboxFlow
@onready var _pause_btn: Button = $SandboxBar/SandboxFlow/PauseButton
@onready var _clear_btn: Button = $SandboxBar/SandboxFlow/ClearButton
@onready var _preset_btn: Button = get_node_or_null("SandboxBar/SandboxFlow/PresetButton") as Button
@onready var _save_bp_btn: Button = get_node_or_null("SandboxBar/SandboxFlow/SaveBlueprintButton") as Button
@onready var _load_bp_btn: Button = get_node_or_null("SandboxBar/SandboxFlow/LoadBlueprintButton") as Button
@onready var _counter_label: Label = $SandboxBar/SandboxFlow/CounterLabel

@onready var _touch_controls: Control = $TouchControls
@onready var _touch_left_btn: Button = $TouchControls/LeftPad/TouchLeftBtn
@onready var _touch_right_btn: Button = $TouchControls/LeftPad/TouchRightBtn
@onready var _touch_jump_btn: Button = $TouchControls/RightPad/TouchJumpBtn

var _chapter: ChapterController = null
var _sandbox: SandboxController = null
var _hero: HeroBall = null

var _law_rows: Dictionary = {}
var _law_sliders: Dictionary = {}
var _law_formula_labels: Dictionary = {}
var _catalog_buttons: Dictionary = {}

var _syncing_ui: bool = false
var _formulas_collapsed: bool = false
var _user_toggled_collapse: bool = false
var _oob_timer: float = 0.0
var _left_held: bool = false
var _right_held: bool = false
var _controls_hint: PanelContainer = null
var _preset_cycle_idx: int = 0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_apply_styles()
	_build_law_rows()
	_build_sandbox_buttons()
	_build_controls_hint()
	_wire_top_bar()
	_wire_sandbox_bar()
	_wire_touch_controls()

	if not PhysicsLaws.laws_changed.is_connected(_on_physics_laws_changed):
		PhysicsLaws.laws_changed.connect(_on_physics_laws_changed)
	if not PhysicsLaws.active_laws_changed.is_connected(_on_active_laws_changed):
		PhysicsLaws.active_laws_changed.connect(_on_active_laws_changed)

	var save_mgr: Node = _get_save_manager()
	if save_mgr != null and save_mgr.has_signal("settings_changed"):
		if not save_mgr.is_connected("settings_changed", _on_save_settings_changed):
			save_mgr.connect("settings_changed", _on_save_settings_changed)

	resized.connect(_on_resized)
	_refresh_settings_buttons()
	_sync_sliders_from_laws()
	_refresh_visible_laws()
	update_responsive_layout(_get_effective_layout_size())


func _exit_tree() -> void:
	_unbind_chapter_signals()
	if PhysicsLaws.laws_changed.is_connected(_on_physics_laws_changed):
		PhysicsLaws.laws_changed.disconnect(_on_physics_laws_changed)
	if PhysicsLaws.active_laws_changed.is_connected(_on_active_laws_changed):
		PhysicsLaws.active_laws_changed.disconnect(_on_active_laws_changed)
	var save_mgr: Node = _get_save_manager()
	if save_mgr != null and save_mgr.has_signal("settings_changed"):
		if save_mgr.is_connected("settings_changed", _on_save_settings_changed):
			save_mgr.disconnect("settings_changed", _on_save_settings_changed)


func _process(delta: float) -> void:
	if _chapter != null and is_instance_valid(_chapter) and _timer_label != null:
		_timer_label.text = TextbookTheme.format_time_mm_ss(_chapter.get_elapsed_time())

	if _oob_timer > 0.0:
		_oob_timer = maxf(0.0, _oob_timer - delta)
		if _oob_timer <= 0.0 and _oob_toast != null:
			_oob_toast.visible = false


func _unhandled_input(event: InputEvent) -> void:
	if not visible or _sandbox == null or not is_instance_valid(_sandbox):
		return

	var pointer_pos: Vector2 = Vector2.ZERO
	var is_spawn_tap: bool = false
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.device == InputEvent.DEVICE_ID_EMULATION:
			return
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			pointer_pos = mb.position
			is_spawn_tap = true
	elif event is InputEventScreenTouch:
		var st: InputEventScreenTouch = event as InputEventScreenTouch
		if st.pressed:
			pointer_pos = st.position
			is_spawn_tap = true

	if not is_spawn_tap:
		return

	if _is_point_over_blocking_ui(pointer_pos):
		return

	var world_pos: Vector3 = _sandbox.screen_to_play_plane(pointer_pos)
	_sandbox.spawn_at_world_pos(world_pos)
	get_viewport().set_input_as_handled()


func _unhandled_key_input(event: InputEvent) -> void:
	if not visible or not (event is InputEventKey):
		return
	var key_event: InputEventKey = event as InputEventKey
	if not key_event.pressed or key_event.echo:
		return
	if key_event.ctrl_pressed or key_event.alt_pressed or key_event.meta_pressed:
		return

	var vp: Viewport = get_viewport()
	if vp != null:
		var focus_owner: Control = vp.gui_get_focus_owner()
		if focus_owner is LineEdit or focus_owner is TextEdit:
			return

	var handled: bool = false
	match key_event.keycode:
		KEY_1, KEY_KP_1:
			if PhysicsLaws.is_law_active("gravity"):
				PhysicsLaws.gravity = 9.8 if PhysicsLaws.gravity < 0.0 else -10.0
				handled = true
		KEY_2, KEY_KP_2:
			if PhysicsLaws.is_law_active("elasticity"):
				PhysicsLaws.elasticity = 0.05 if PhysicsLaws.elasticity >= 0.5 else 0.90
				handled = true
		KEY_3, KEY_KP_3:
			if PhysicsLaws.is_law_active("friction"):
				PhysicsLaws.friction = 0.95 if PhysicsLaws.friction <= 0.4 else 0.05
				handled = true
		KEY_4, KEY_KP_4:
			if PhysicsLaws.is_law_active("hero_mass"):
				PhysicsLaws.hero_mass = 1.0 if PhysicsLaws.hero_mass >= 5.0 else 9.0
				handled = true
		KEY_5, KEY_KP_5:
			if PhysicsLaws.is_law_active("magnetic_field"):
				if PhysicsLaws.magnetic_field > 0.2:
					PhysicsLaws.magnetic_field = -1.0
				elif PhysicsLaws.magnetic_field < -0.2:
					PhysicsLaws.magnetic_field = 0.0
				else:
					PhysicsLaws.magnetic_field = 1.0
				handled = true
		KEY_6, KEY_KP_6:
			if PhysicsLaws.is_law_active("fluid_density"):
				if PhysicsLaws.fluid_density < 0.6:
					PhysicsLaws.fluid_density = 1.0
				elif PhysicsLaws.fluid_density < 2.2:
					PhysicsLaws.fluid_density = 3.5
				else:
					PhysicsLaws.fluid_density = 0.2
				handled = true
		KEY_7, KEY_KP_7:
			if PhysicsLaws.is_law_active("mirror_angle"):
				if PhysicsLaws.mirror_angle < -15.0:
					PhysicsLaws.mirror_angle = 0.0
				elif PhysicsLaws.mirror_angle < 15.0:
					PhysicsLaws.mirror_angle = 35.0
				else:
					PhysicsLaws.mirror_angle = -35.0
				handled = true
		KEY_8, KEY_KP_8:
			if PhysicsLaws.is_law_active("wind_power"):
				if PhysicsLaws.wind_power > 4.0:
					PhysicsLaws.wind_power = -12.0
				elif PhysicsLaws.wind_power < -4.0:
					PhysicsLaws.wind_power = 0.0
				else:
					PhysicsLaws.wind_power = 16.0
				handled = true
		KEY_9, KEY_KP_9:
			if PhysicsLaws.is_law_active("time_scale"):
				if PhysicsLaws.time_scale < 0.6:
					PhysicsLaws.time_scale = 1.0
				elif PhysicsLaws.time_scale < 1.4:
					PhysicsLaws.time_scale = 1.8
				else:
					PhysicsLaws.time_scale = 0.25
				handled = true

	if handled:
		_play_ui_click()
		if vp != null:
			vp.set_input_as_handled()


## Binds the HUD to a ChapterController or SandboxController (or null to clear).
func bind_chapter(controller: ChapterController) -> void:
	_unbind_chapter_signals()
	_chapter = controller
	_sandbox = controller as SandboxController if controller is SandboxController else null
	_hero = controller.get_hero() if controller != null and is_instance_valid(controller) else null
	_left_held = false
	_right_held = false
	_push_touch_move()

	if _oob_toast != null:
		_oob_toast.visible = false
	_oob_timer = 0.0

	if _chapter != null and is_instance_valid(_chapter):
		if _chapter_title_label != null:
			_chapter_title_label.text = _chapter.chapter_title if not _chapter.chapter_title.is_empty() else _chapter.chapter_id
		if _timer_label != null:
			_timer_label.visible = (_sandbox == null)
			_timer_label.text = TextbookTheme.format_time_mm_ss(_chapter.get_elapsed_time())
		_update_margin_note_text(_chapter.get_active_margin_note())

		if not _chapter.margin_note_changed.is_connected(_on_margin_note_changed):
			_chapter.margin_note_changed.connect(_on_margin_note_changed)
		if not _chapter.out_of_bounds_notice.is_connected(_on_out_of_bounds_notice):
			_chapter.out_of_bounds_notice.connect(_on_out_of_bounds_notice)

	if _sandbox != null:
		if not _sandbox.object_spawned.is_connected(_on_sandbox_object_spawned):
			_sandbox.object_spawned.connect(_on_sandbox_object_spawned)
		if not _sandbox.sheet_cleared.is_connected(_on_sandbox_sheet_cleared):
			_sandbox.sheet_cleared.connect(_on_sandbox_sheet_cleared)
		if not _sandbox.simulation_pause_changed.is_connected(_on_sandbox_pause_changed):
			_sandbox.simulation_pause_changed.connect(_on_sandbox_pause_changed)
		if not _sandbox.selected_item_changed.is_connected(_on_sandbox_item_changed):
			_sandbox.selected_item_changed.connect(_on_sandbox_item_changed)

	if _sandbox_bar != null:
		_sandbox_bar.visible = (_sandbox != null)
	if _sandbox != null:
		_refresh_sandbox_state()

	_sync_sliders_from_laws()
	_refresh_visible_laws()
	_refresh_settings_buttons()
	update_responsive_layout(_get_effective_layout_size())


## Returns the Control row for the given law name ("gravity", "elasticity", "friction", "hero_mass", "magnetic_field", "fluid_density", "mirror_angle").
func get_law_row(law_name: String) -> Control:
	return _law_rows.get(law_name, null) as Control


## Returns the TouchControls container node.
func get_touch_controls() -> Control:
	return _touch_controls


## Returns the SandboxBar container node.
func get_sandbox_bar() -> Control:
	return _sandbox_bar


## Adjusts layout, panel sizing, and touch controls visibility based on viewport dimensions and SaveManager settings.
func update_responsive_layout(viewport_size: Vector2) -> void:
	var width: float = viewport_size.x if viewport_size.x > 1.0 else 1280.0
	var height: float = viewport_size.y if viewport_size.y > 1.0 else 720.0
	var effective_width: float = width
	if DisplayServer.get_name() != "headless":
		var win_w: float = float(DisplayServer.window_get_size().x)
		if win_w > 1.0:
			effective_width = minf(width, win_w)
	var is_narrow: bool = effective_width < NARROW_VIEWPORT_WIDTH

	if not _user_toggled_collapse:
		_set_formulas_collapsed_state(is_narrow, false)

	var touch_mode: String = "auto"
	var save_mgr: Node = _get_save_manager()
	if save_mgr != null and save_mgr.has_method("get_setting"):
		touch_mode = str(save_mgr.call("get_setting", "touch_mode", "auto"))

	if _touch_controls != null:
		var has_touch: bool = OS.has_feature("mobile") or DisplayServer.is_touchscreen_available()
		var show_touch: bool = (touch_mode == "on") or (touch_mode != "off" and (is_narrow or has_touch))
		_touch_controls.visible = show_touch

	if _sandbox_bar != null:
		var bar_width: float = maxf(240.0, width - 24.0)
		var bar_height: float = _compute_sandbox_bar_height(bar_width)
		var bottom_offset: float = -96.0 if (_touch_controls != null and _touch_controls.visible) else -10.0
		_sandbox_bar.offset_bottom = bottom_offset
		_sandbox_bar.offset_top = bottom_offset - bar_height

	if _margin_card != null:
		var card_width: float = 252.0 if is_narrow else 330.0
		_margin_card.offset_left = -card_width - 12.0
		_margin_card.offset_right = -12.0
		var top_offset: float = 84.0 if is_narrow else 60.0
		_margin_card.offset_top = top_offset
		if _formulas_collapsed:
			_margin_card.offset_bottom = top_offset + 44.0
		else:
			var bottom_reserve: float = 104.0 if (_touch_controls != null and _touch_controls.visible) else 24.0
			if _sandbox_bar != null and _sandbox_bar.visible:
				bottom_reserve = absf(_sandbox_bar.offset_top) + 10.0
			var max_card_h: float = clampf(height - top_offset - bottom_reserve, 120.0, maxf(120.0, height - top_offset - 8.0))
			var active_count: int = maxi(1, PhysicsLaws.active_laws.size())
			var ideal_card_h: float = 54.0 + float(active_count) * 116.0
			var card_h: float = minf(ideal_card_h, max_card_h)
			_margin_card.offset_bottom = top_offset + card_h

	if _controls_hint != null:
		var touch_visible: bool = _touch_controls != null and _touch_controls.visible
		var sandbox_visible: bool = _sandbox_bar != null and _sandbox_bar.visible
		_controls_hint.visible = (not touch_visible) and (not sandbox_visible) and (not is_narrow)

	if _note_banner != null:
		var note_right: float = -276.0 if is_narrow else -356.0
		_note_banner.offset_top = 84.0 if is_narrow else 60.0
		_note_banner.offset_right = note_right


func _apply_styles() -> void:
	if _top_bar_panel != null:
		TextbookTheme.style_panel(_top_bar_panel, false, 10, 6)
	if _chapter_title_label != null:
		TextbookTheme.style_label(_chapter_title_label, 15, TextbookTheme.COLOR_INK_TEXT)
	if _timer_label != null:
		TextbookTheme.style_label(_timer_label, 16, TextbookTheme.COLOR_RED_RULE)

	for btn: Button in [_menu_btn, _vectors_btn, _mute_btn, _reset_laws_btn, _restart_btn, _collapse_btn]:
		if btn != null:
			TextbookTheme.style_paper_button(btn, 13, 10, 5)
	if _reset_laws_btn != null:
		TextbookTheme.style_button(_reset_laws_btn, 13, TextbookTheme.COLOR_BRASS_BTN, TextbookTheme.COLOR_INK_TEXT, 10, 5)

	if _margin_card != null:
		TextbookTheme.style_panel(_margin_card, true, 10, 10)
	if _margin_header_label != null:
		TextbookTheme.style_label(_margin_header_label, 16, TextbookTheme.COLOR_INK_TEXT)
	if _red_margin_line != null:
		_red_margin_line.color = TextbookTheme.COLOR_RED_RULE

	if _note_banner != null:
		TextbookTheme.style_panel(_note_banner, false, 12, 8)
	if _note_label != null:
		TextbookTheme.style_label(_note_label, 13, TextbookTheme.COLOR_INK_MUTED)

	if _oob_toast != null:
		TextbookTheme.style_panel(_oob_toast, false, 16, 10)
	if _oob_label != null:
		TextbookTheme.style_label(_oob_label, 15, TextbookTheme.COLOR_RED_RULE)

	if _sandbox_bar != null:
		TextbookTheme.style_panel(_sandbox_bar, false, 10, 8)
	if _pause_btn != null:
		TextbookTheme.style_button(_pause_btn, 13, TextbookTheme.COLOR_BRASS_BTN, TextbookTheme.COLOR_INK_TEXT, 9, 4)
	if _clear_btn != null:
		TextbookTheme.style_paper_button(_clear_btn, 13, 9, 4)
	for sbtn: Button in [_preset_btn, _save_bp_btn, _load_bp_btn]:
		if sbtn != null:
			TextbookTheme.style_paper_button(sbtn, 12, 8, 4)
	if _counter_label != null:
		TextbookTheme.style_label(_counter_label, 14, TextbookTheme.COLOR_INK_TEXT)

	if _touch_left_btn != null:
		TextbookTheme.style_touch_button(_touch_left_btn, 26)
	if _touch_right_btn != null:
		TextbookTheme.style_touch_button(_touch_right_btn, 26)
	if _touch_jump_btn != null:
		TextbookTheme.style_touch_button(_touch_jump_btn, 20)


func _build_law_rows() -> void:
	if _laws_container == null:
		return

	for child: Node in _laws_container.get_children():
		child.queue_free()
	_law_rows.clear()
	_law_sliders.clear()
	_law_formula_labels.clear()

	for spec: Dictionary in LAW_SPECS:
		var law_name: String = str(spec["name"])

		var row := VBoxContainer.new()
		row.name = "Row_%s" % law_name
		row.add_theme_constant_override("separation", 4)
		row.mouse_filter = Control.MOUSE_FILTER_STOP

		var title_lbl := Label.new()
		title_lbl.name = "TitleLabel"
		var hotkey: String = str(spec.get("hotkey", ""))
		title_lbl.text = "[%s] %s" % [hotkey, str(spec["title"])] if not hotkey.is_empty() else str(spec["title"])
		TextbookTheme.style_label(title_lbl, 14, TextbookTheme.COLOR_INK_TEXT)
		row.add_child(title_lbl)

		var formula_lbl := Label.new()
		formula_lbl.name = "FormulaLabel"
		formula_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		TextbookTheme.style_label(formula_lbl, 13, TextbookTheme.COLOR_INK_MUTED)
		row.add_child(formula_lbl)

		var slider := HSlider.new()
		slider.name = "Slider"
		slider.min_value = float(spec["min"])
		slider.max_value = float(spec["max"])
		slider.step = float(spec["step"])
		slider.scrollable = false
		slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		TextbookTheme.style_slider(slider)
		slider.value_changed.connect(_on_law_slider_changed.bind(law_name))
		row.add_child(slider)

		var presets_row := HBoxContainer.new()
		presets_row.name = "PresetsRow"
		presets_row.add_theme_constant_override("separation", 6)
		var presets: Array = spec.get("presets", []) as Array
		for preset: Variant in presets:
			if preset is Dictionary:
				var pdict: Dictionary = preset as Dictionary
				var pbtn := Button.new()
				pbtn.text = str(pdict["label"])
				pbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				TextbookTheme.style_paper_button(pbtn, 12, 6, 3)
				pbtn.pressed.connect(_on_preset_pressed.bind(law_name, float(pdict["value"])))
				presets_row.add_child(pbtn)
		row.add_child(presets_row)

		var sep := HSeparator.new()
		row.add_child(sep)

		_laws_container.add_child(row)
		_law_rows[law_name] = row
		_law_sliders[law_name] = slider
		_law_formula_labels[law_name] = formula_lbl


func _build_sandbox_buttons() -> void:
	if _sandbox_items_row == null:
		return

	var insert_idx: int = 0
	for item_id: String in SandboxController.CATALOG_ORDER:
		var btn_name: String = "CatalogBtn_%s" % item_id
		var existing: Button = _sandbox_items_row.get_node_or_null(btn_name) as Button
		var btn: Button = existing if existing != null else Button.new()
		btn.name = btn_name
		btn.text = str(SANDBOX_LABELS.get(item_id, item_id))
		TextbookTheme.style_paper_button(btn, 12, 8, 4)
		if not btn.pressed.is_connected(_on_catalog_btn_pressed):
			btn.pressed.connect(_on_catalog_btn_pressed.bind(item_id))
		if existing == null:
			_sandbox_items_row.add_child(btn)
			_sandbox_items_row.move_child(btn, insert_idx)
		insert_idx += 1
		_catalog_buttons[item_id] = btn


func _wire_top_bar() -> void:
	if _menu_btn != null and not _menu_btn.pressed.is_connected(_on_menu_pressed):
		_menu_btn.pressed.connect(_on_menu_pressed)
	if _vectors_btn != null and not _vectors_btn.pressed.is_connected(_on_vectors_pressed):
		_vectors_btn.pressed.connect(_on_vectors_pressed)
	if _mute_btn != null and not _mute_btn.pressed.is_connected(_on_mute_pressed):
		_mute_btn.pressed.connect(_on_mute_pressed)
	if _reset_laws_btn != null and not _reset_laws_btn.pressed.is_connected(_on_reset_laws_pressed):
		_reset_laws_btn.pressed.connect(_on_reset_laws_pressed)
	if _restart_btn != null and not _restart_btn.pressed.is_connected(_on_restart_pressed):
		_restart_btn.pressed.connect(_on_restart_pressed)
	if _collapse_btn != null and not _collapse_btn.pressed.is_connected(_on_collapse_pressed):
		_collapse_btn.pressed.connect(_on_collapse_pressed)


func _wire_sandbox_bar() -> void:
	if _pause_btn != null and not _pause_btn.pressed.is_connected(_on_pause_pressed):
		_pause_btn.pressed.connect(_on_pause_pressed)
	if _clear_btn != null and not _clear_btn.pressed.is_connected(_on_clear_pressed):
		_clear_btn.pressed.connect(_on_clear_pressed)
	if _preset_btn != null and not _preset_btn.pressed.is_connected(_on_sandbox_preset_pressed):
		_preset_btn.pressed.connect(_on_sandbox_preset_pressed)
	if _save_bp_btn != null and not _save_bp_btn.pressed.is_connected(_on_save_blueprint_pressed):
		_save_bp_btn.pressed.connect(_on_save_blueprint_pressed)
	if _load_bp_btn != null and not _load_bp_btn.pressed.is_connected(_on_load_blueprint_pressed):
		_load_bp_btn.pressed.connect(_on_load_blueprint_pressed)


func _wire_touch_controls() -> void:
	if _touch_left_btn != null:
		if not _touch_left_btn.button_down.is_connected(_on_touch_left_down):
			_touch_left_btn.button_down.connect(_on_touch_left_down)
		if not _touch_left_btn.button_up.is_connected(_on_touch_left_up):
			_touch_left_btn.button_up.connect(_on_touch_left_up)
		if not _touch_left_btn.mouse_exited.is_connected(_on_touch_left_up):
			_touch_left_btn.mouse_exited.connect(_on_touch_left_up)

	if _touch_right_btn != null:
		if not _touch_right_btn.button_down.is_connected(_on_touch_right_down):
			_touch_right_btn.button_down.connect(_on_touch_right_down)
		if not _touch_right_btn.button_up.is_connected(_on_touch_right_up):
			_touch_right_btn.button_up.connect(_on_touch_right_up)
		if not _touch_right_btn.mouse_exited.is_connected(_on_touch_right_up):
			_touch_right_btn.mouse_exited.connect(_on_touch_right_up)

	if _touch_jump_btn != null:
		if not _touch_jump_btn.button_down.is_connected(_on_touch_jump_down):
			_touch_jump_btn.button_down.connect(_on_touch_jump_down)


func _sync_sliders_from_laws() -> void:
	_syncing_ui = true
	for spec: Dictionary in LAW_SPECS:
		var law_name: String = str(spec["name"])
		var val: float = float(PhysicsLaws.get(law_name))
		var slider: HSlider = _law_sliders.get(law_name, null) as HSlider
		if slider != null:
			slider.set_value_no_signal(val)
		var lbl: Label = _law_formula_labels.get(law_name, null) as Label
		if lbl != null:
			var readout: Dictionary = PhysicsLaws.get_formula_readout(law_name)
			lbl.text = str(readout.get("formula", ""))
	_syncing_ui = false


func _refresh_visible_laws() -> void:
	for spec: Dictionary in LAW_SPECS:
		var law_name: String = str(spec["name"])
		var row: Control = _law_rows.get(law_name, null) as Control
		if row != null:
			row.visible = PhysicsLaws.is_law_active(law_name)
	update_responsive_layout(_get_effective_layout_size())


func _compute_sandbox_bar_height(panel_width: float) -> float:
	if _sandbox_items_row == null:
		return 84.0
	var h_sep: float = float(_sandbox_items_row.get_theme_constant("h_separation"))
	var v_sep: float = float(_sandbox_items_row.get_theme_constant("v_separation"))
	var inner_w: float = maxf(200.0, panel_width - 24.0)
	var row_w: float = 0.0
	var row_h: float = 0.0
	var total_h: float = 0.0

	for child: Node in _sandbox_items_row.get_children():
		if not (child is Control):
			continue
		var ctrl: Control = child as Control
		if not ctrl.visible:
			continue
		var cmin: Vector2 = ctrl.get_combined_minimum_size()
		if row_w > 0.0 and row_w + h_sep + cmin.x > inner_w:
			total_h += row_h + v_sep
			row_w = cmin.x
			row_h = cmin.y
		else:
			row_w = cmin.x if row_w <= 0.0 else row_w + h_sep + cmin.x
			row_h = maxf(row_h, cmin.y)
	total_h += row_h

	var flow_min_y: float = _sandbox_items_row.get_combined_minimum_size().y
	return maxf(54.0, maxf(total_h, flow_min_y) + 22.0)


func _build_controls_hint() -> void:
	if _controls_hint != null:
		return
	var panel := PanelContainer.new()
	panel.name = "ControlsHint"
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	panel.offset_left = 12.0
	panel.offset_top = -44.0
	panel.offset_right = 580.0
	panel.offset_bottom = -10.0
	TextbookTheme.style_panel(panel, false, 12, 5)
	var lbl := Label.new()
	lbl.text = "A/D — движение  |  Space — прыжок  |  1-9 — законы  |  F — норма  |  R — заново"
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	TextbookTheme.style_label(lbl, 12, TextbookTheme.COLOR_INK_MUTED)
	panel.add_child(lbl)
	add_child(panel)
	_controls_hint = panel


func _refresh_settings_buttons() -> void:
	var save_mgr: Node = _get_save_manager()
	var show_vectors: bool = true
	var muted: bool = false
	if save_mgr != null and save_mgr.has_method("get_setting"):
		show_vectors = bool(save_mgr.call("get_setting", "show_vectors", true))
		muted = bool(save_mgr.call("get_setting", "muted", false))

	if _vectors_btn != null:
		_vectors_btn.text = "Векторы (V): Вкл" if show_vectors else "Векторы (V): Выкл"
	if _mute_btn != null:
		_mute_btn.text = "Звук: Выкл" if muted else "Звук: Вкл"


func _refresh_sandbox_state() -> void:
	if _sandbox == null or not is_instance_valid(_sandbox):
		return
	if _pause_btn != null:
		_pause_btn.text = "Старт" if _sandbox.simulation_paused else "Пауза"
	if _counter_label != null:
		_counter_label.text = "%d / %d" % [_sandbox.get_spawned_count(), SandboxController.MAX_SPAWNED_OBJECTS]
	_highlight_selected_catalog(_sandbox.selected_item_id)


func _highlight_selected_catalog(selected_id: String) -> void:
	for item_id: String in _catalog_buttons.keys():
		var btn: Button = _catalog_buttons[item_id] as Button
		if btn == null:
			continue
		if item_id == selected_id:
			TextbookTheme.style_button(btn, 12, TextbookTheme.COLOR_BRASS_BTN, TextbookTheme.COLOR_INK_TEXT, 8, 4)
		else:
			TextbookTheme.style_paper_button(btn, 12, 8, 4)


func _update_margin_note_text(note_text: String) -> void:
	if _note_label != null:
		_note_label.text = note_text
	if _note_banner != null:
		_note_banner.visible = not note_text.is_empty()


func _unbind_chapter_signals() -> void:
	if _chapter != null and is_instance_valid(_chapter):
		if _chapter.margin_note_changed.is_connected(_on_margin_note_changed):
			_chapter.margin_note_changed.disconnect(_on_margin_note_changed)
		if _chapter.out_of_bounds_notice.is_connected(_on_out_of_bounds_notice):
			_chapter.out_of_bounds_notice.disconnect(_on_out_of_bounds_notice)
	if _sandbox != null and is_instance_valid(_sandbox):
		if _sandbox.object_spawned.is_connected(_on_sandbox_object_spawned):
			_sandbox.object_spawned.disconnect(_on_sandbox_object_spawned)
		if _sandbox.sheet_cleared.is_connected(_on_sandbox_sheet_cleared):
			_sandbox.sheet_cleared.disconnect(_on_sandbox_sheet_cleared)
		if _sandbox.simulation_pause_changed.is_connected(_on_sandbox_pause_changed):
			_sandbox.simulation_pause_changed.disconnect(_on_sandbox_pause_changed)
		if _sandbox.selected_item_changed.is_connected(_on_sandbox_item_changed):
			_sandbox.selected_item_changed.disconnect(_on_sandbox_item_changed)
	_chapter = null
	_sandbox = null
	_hero = null


func _is_point_over_blocking_ui(screen_pos: Vector2) -> bool:
	var panels: Array[Control] = [_top_bar_panel, _margin_card, _note_banner, _sandbox_bar, _controls_hint]
	for panel: Control in panels:
		if panel != null and panel.visible and panel.get_global_rect().has_point(screen_pos):
			return true
	if _touch_controls != null and _touch_controls.visible:
		for btn: Button in [_touch_left_btn, _touch_right_btn, _touch_jump_btn]:
			if btn != null and btn.visible and btn.get_global_rect().has_point(screen_pos):
				return true
	return false


func _on_law_slider_changed(new_val: float, law_name: String) -> void:
	if _syncing_ui:
		return
	PhysicsLaws.set(law_name, new_val)
	var lbl: Label = _law_formula_labels.get(law_name, null) as Label
	if lbl != null:
		var readout: Dictionary = PhysicsLaws.get_formula_readout(law_name)
		lbl.text = str(readout.get("formula", ""))


func _on_preset_pressed(law_name: String, val: float) -> void:
	_play_ui_click()
	PhysicsLaws.set(law_name, val)


func _on_physics_laws_changed() -> void:
	_sync_sliders_from_laws()


func _on_active_laws_changed(_active: PackedStringArray) -> void:
	_refresh_visible_laws()


func _on_margin_note_changed(note_text: String) -> void:
	_update_margin_note_text(note_text)


func _on_out_of_bounds_notice() -> void:
	if _oob_toast != null:
		_oob_toast.visible = true
		_oob_timer = OOB_TOAST_DURATION


func _on_sandbox_object_spawned(_node: Node3D, _total_count: int) -> void:
	_refresh_sandbox_state()


func _on_sandbox_sheet_cleared() -> void:
	_refresh_sandbox_state()


func _on_sandbox_pause_changed(_paused: bool) -> void:
	_refresh_sandbox_state()


func _on_sandbox_item_changed(_item_id: String) -> void:
	_refresh_sandbox_state()


func _on_catalog_btn_pressed(item_id: String) -> void:
	_play_ui_click()
	if _sandbox != null and is_instance_valid(_sandbox):
		_sandbox.select_item(item_id)


func _on_pause_pressed() -> void:
	_play_ui_click()
	if _sandbox != null and is_instance_valid(_sandbox):
		_sandbox.toggle_simulation_paused()


func _on_clear_pressed() -> void:
	_play_ui_click()
	if _sandbox != null and is_instance_valid(_sandbox):
		_sandbox.clear_sheet()


func _on_sandbox_preset_pressed() -> void:
	_play_ui_click()
	if _sandbox == null or not is_instance_valid(_sandbox):
		return
	var presets: PackedStringArray = _sandbox.get_preset_ids()
	if presets.is_empty():
		return
	var preset_id: String = presets[_preset_cycle_idx % presets.size()]
	_preset_cycle_idx = (_preset_cycle_idx + 1) % presets.size()
	_sandbox.load_preset(preset_id)
	_refresh_sandbox_state()


func _on_save_blueprint_pressed() -> void:
	_play_ui_click()
	if _sandbox != null and is_instance_valid(_sandbox):
		_sandbox.save_blueprint()


func _on_load_blueprint_pressed() -> void:
	_play_ui_click()
	if _sandbox != null and is_instance_valid(_sandbox):
		_sandbox.load_blueprint()
		_refresh_sandbox_state()


func _on_menu_pressed() -> void:
	_play_ui_click()
	menu_requested.emit()


func _on_vectors_pressed() -> void:
	_play_ui_click()
	var save_mgr: Node = _get_save_manager()
	var next_val: bool = true
	if save_mgr != null and save_mgr.has_method("get_setting"):
		next_val = not bool(save_mgr.call("get_setting", "show_vectors", true))
		save_mgr.call("set_setting", "show_vectors", next_val)
	_refresh_settings_buttons()
	vectors_toggled.emit(next_val)


func _on_mute_pressed() -> void:
	var audio_mgr: Node = _get_audio_manager()
	if audio_mgr != null and audio_mgr.has_method("is_muted") and audio_mgr.has_method("set_muted"):
		var next_muted: bool = not bool(audio_mgr.call("is_muted"))
		audio_mgr.call("set_muted", next_muted)
	else:
		var save_mgr: Node = _get_save_manager()
		if save_mgr != null and save_mgr.has_method("get_setting"):
			var current: bool = bool(save_mgr.call("get_setting", "muted", false))
			save_mgr.call("set_setting", "muted", not current)
	_play_ui_click()
	_refresh_settings_buttons()


func _on_reset_laws_pressed() -> void:
	_play_ui_click()
	PhysicsLaws.reset_to_defaults()


func _on_restart_pressed() -> void:
	_play_ui_click()
	restart_requested.emit()


func _on_collapse_pressed() -> void:
	_play_ui_click()
	_user_toggled_collapse = true
	_set_formulas_collapsed_state(not _formulas_collapsed, true)


func _set_formulas_collapsed_state(collapsed: bool, relayout: bool) -> void:
	_formulas_collapsed = collapsed
	if _laws_scroll != null:
		_laws_scroll.visible = not _formulas_collapsed
	if _collapse_btn != null:
		_collapse_btn.text = "Формулы [+]" if _formulas_collapsed else "Формулы [-]"
	if relayout:
		update_responsive_layout(_get_effective_layout_size())


func _on_save_settings_changed(_key: String, _value: Variant) -> void:
	_refresh_settings_buttons()
	update_responsive_layout(_get_effective_layout_size())


func _on_resized() -> void:
	update_responsive_layout(_get_effective_layout_size())


func _get_effective_layout_size() -> Vector2:
	if size.x > 1.0 and size.y > 1.0:
		return size
	return get_viewport_rect().size


func _on_touch_left_down() -> void:
	_left_held = true
	_push_touch_move()


func _on_touch_left_up() -> void:
	_left_held = false
	_push_touch_move()


func _on_touch_right_down() -> void:
	_right_held = true
	_push_touch_move()


func _on_touch_right_up() -> void:
	_right_held = false
	_push_touch_move()


func _push_touch_move() -> void:
	if _hero == null or not is_instance_valid(_hero):
		return
	var axis: float = 0.0
	if _left_held:
		axis -= 1.0
	if _right_held:
		axis += 1.0
	_hero.set_touch_move(axis)


func _on_touch_jump_down() -> void:
	if _hero != null and is_instance_valid(_hero):
		_hero.trigger_touch_jump()


func _get_save_manager() -> Node:
	if not is_inside_tree() or get_tree() == null:
		return null
	return get_tree().root.get_node_or_null("SaveManager")


func _get_audio_manager() -> Node:
	if not is_inside_tree() or get_tree() == null:
		return null
	return get_tree().root.get_node_or_null("AudioManager")


func _play_ui_click() -> void:
	var audio_mgr: Node = _get_audio_manager()
	if audio_mgr != null and audio_mgr.has_method("play_sfx"):
		audio_mgr.call("play_sfx", "ui_click")
