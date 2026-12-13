class_name GameHUD
extends Control

## Adaptive textbook margins HUD ("Формулы на полях"): live law sliders, presets,
## margin notes, timer, sandbox spawn toolbar, and responsive mobile touch controls.

signal menu_requested()
signal restart_requested()
signal vectors_toggled(enabled: bool)
signal red_pen_note_shown(key: String)

const PaperFoldControllerScript := preload("res://scripts/entities/paper_fold_controller.gd")
const TracingGhostControllerScript := preload("res://scripts/entities/tracing_ghost_controller.gd")
const TeacherRedPenScript := preload("res://scripts/entities/teacher_red_pen.gd")
const FormulaConstructorPanelScript := preload("res://scripts/ui/formula_constructor_panel.gd")

const NARROW_VIEWPORT_WIDTH: float = 960.0
const OOB_TOAST_DURATION: float = 1.8
const HINT_HIGHLIGHT_DURATION: float = 6.0
const RED_PEN_TOAST_DURATION: float = 4.0
const RED_PEN_COOLDOWN: float = 5.0
const ACHIEVEMENT_TOAST_DURATION: float = 3.6

const LAW_SPECS: Array[Dictionary] = [
	{
		"name": "gravity",
		"hotkey": "1",
		"title": "Тяготение (g)",
		"min": -15.0,
		"max": 25.0,
		"step": 0.5,
		"presets": [
			{"label": "Анти", "loc_key": "preset.anti", "value": -10.0},
			{"label": "Луна", "loc_key": "preset.moon", "value": 1.6},
			{"label": "Земля", "loc_key": "preset.earth", "value": 9.8},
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
			{"label": "Мяч", "loc_key": "preset.ball", "value": 0.90},
			{"label": "Глухо", "loc_key": "preset.dull", "value": 0.05},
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
			{"label": "Лёд", "loc_key": "preset.ice", "value": 0.05},
			{"label": "Наждак", "loc_key": "preset.sandpaper", "value": 0.95},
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
			{"label": "Лёгкий", "loc_key": "preset.light", "value": 0.75},
			{"label": "Ядро", "loc_key": "preset.heavy", "value": 8.0},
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
			{"label": "Отталк", "loc_key": "preset.repel", "value": -1.0},
			{"label": "0", "loc_key": "preset.zero", "value": 0.0},
			{"label": "Притяж", "loc_key": "preset.attract", "value": 1.0},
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
			{"label": "Эфир", "loc_key": "preset.ether", "value": 0.2},
			{"label": "Вода", "loc_key": "preset.water", "value": 1.0},
			{"label": "Ртуть", "loc_key": "preset.mercury", "value": 3.5},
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
			{"label": "Вниз -12", "loc_key": "preset.wind_down", "value": -12.0},
			{"label": "0", "loc_key": "preset.zero", "value": 0.0},
			{"label": "Вверх +16", "loc_key": "preset.wind_up", "value": 16.0},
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

const FORMULA_HACK_SPECS: Array[Dictionary] = [
	{"key": "mass_in_gravity", "type": "strike", "loc_key": "hack.mass_in_gravity", "fallback": "[X m] F_g без массы"},
	{"key": "gravity_uses_speed", "type": "swap", "loc_key": "hack.gravity_uses_speed", "fallback": "F_g = v · g"},
	{"key": "mass_uses_magnet", "type": "swap", "loc_key": "hack.mass_uses_magnet", "fallback": "m = |B|"},
	{"key": "friction_mu", "type": "strike", "loc_key": "hack.friction_mu", "fallback": "[X μ] Лёд везде"},
]

@onready var _top_bar_panel: PanelContainer = $TopBarPanel
@onready var _top_bar_flow: HFlowContainer = $TopBarPanel/TopBarFlow
@onready var _menu_btn: Button = $TopBarPanel/TopBarFlow/MenuButton
@onready var _chapter_title_label: Label = $TopBarPanel/TopBarFlow/ChapterTitleLabel
@onready var _timer_label: Label = $TopBarPanel/TopBarFlow/TimerLabel
@onready var _vectors_btn: Button = $TopBarPanel/TopBarFlow/VectorsButton
@onready var _mute_btn: Button = $TopBarPanel/TopBarFlow/MuteButton
@onready var _reset_laws_btn: Button = $TopBarPanel/TopBarFlow/ResetLawsButton
@onready var _restart_btn: Button = $TopBarPanel/TopBarFlow/RestartButton
@onready var _hint_btn: Button = get_node_or_null("TopBarPanel/TopBarFlow/HintButton") as Button
@onready var _fold_btn: Button = get_node_or_null("TopBarPanel/TopBarFlow/FoldButton") as Button
@onready var _ghost_btn: Button = get_node_or_null("TopBarPanel/TopBarFlow/GhostButton") as Button
@onready var _minus_btn: Button = get_node_or_null("TopBarPanel/TopBarFlow/MinusButton") as Button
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
@onready var _red_pen_toast: PanelContainer = get_node_or_null("RedPenToast") as PanelContainer
@onready var _red_pen_label: Label = get_node_or_null("RedPenToast/RedPenLabel") as Label
@onready var _achievement_toast: PanelContainer = get_node_or_null("AchievementToast") as PanelContainer
@onready var _achievement_label: Label = get_node_or_null("AchievementToast/AchievementLabel") as Label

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
var _fold_controller: PaperFoldControllerScript = null
var _ghost_controller: TracingGhostControllerScript = null
var _teacher_pen: TeacherRedPenScript = null

var _law_rows: Dictionary = {}
var _law_title_labels: Dictionary = {}
var _law_sliders: Dictionary = {}
var _law_formula_labels: Dictionary = {}
var _law_preset_buttons: Dictionary = {}
var _catalog_buttons: Dictionary = {}
var _formula_hack_section: PanelContainer = null
var _hack_header_label: Label = null
var _hack_buttons: Dictionary = {}
var _constructor_panel: FormulaConstructorPanelScript = null

var _syncing_ui: bool = false
var _formulas_collapsed: bool = false
var _user_toggled_collapse: bool = false
var _oob_timer: float = 0.0
var _red_pen_timer: float = 0.0
var _red_pen_cooldown: float = 0.0
var _last_red_pen_key: String = ""
var _achievement_timer: float = 0.0
var _last_achievement_id: String = ""
var _highlighted_law: String = ""
var _hint_active: bool = false
var _hint_timer: float = 0.0
var _left_held: bool = false
var _right_held: bool = false
var _controls_hint: PanelContainer = null
var _controls_hint_label: Label = null
var _preset_cycle_idx: int = 0
var _selected_gamepad_law: String = ""
var _gamepad_preset_indices: Dictionary = {}
var _hack_cycle_idx: int = 0
var _trigger_nudge_cooldown: float = 0.0
var _updating_layout: bool = false
var _last_layout_size: Vector2 = Vector2.ZERO
var _modal_blocking: bool = false
var _last_timer_second: int = -1
var _hack_section_style: StyleBoxFlat = null
var _hack_btn_active_styles: Dictionary = {}
var _hack_btn_inactive_styles: Dictionary = {}
var _hack_btn_last_active: Dictionary = {}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sync_large_font_from_save()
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
	if save_mgr != null and save_mgr.has_signal("achievement_unlocked"):
		if not save_mgr.is_connected("achievement_unlocked", _on_achievement_unlocked):
			save_mgr.connect("achievement_unlocked", _on_achievement_unlocked)

	var loc: Node = _get_localization()
	if loc != null and loc.has_signal("language_changed"):
		if not loc.is_connected("language_changed", _on_language_changed):
			loc.connect("language_changed", _on_language_changed)

	resized.connect(_on_resized)
	if _top_bar_panel != null and not _top_bar_panel.resized.is_connected(_on_top_bar_resized):
		_top_bar_panel.resized.connect(_on_top_bar_resized)
	_refresh_localized_texts()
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
	if save_mgr != null and save_mgr.has_signal("achievement_unlocked"):
		if save_mgr.is_connected("achievement_unlocked", _on_achievement_unlocked):
			save_mgr.disconnect("achievement_unlocked", _on_achievement_unlocked)
	var loc: Node = _get_localization()
	if loc != null and loc.has_signal("language_changed"):
		if loc.is_connected("language_changed", _on_language_changed):
			loc.disconnect("language_changed", _on_language_changed)


func _process(delta: float) -> void:
	if _chapter != null and is_instance_valid(_chapter) and _timer_label != null:
		var elapsed: float = _chapter.get_elapsed_time()
		var whole_sec: int = int(floorf(maxf(0.0, elapsed)))
		if whole_sec != _last_timer_second:
			_last_timer_second = whole_sec
			_timer_label.text = TextbookTheme.format_time_mm_ss(elapsed)

	if _oob_timer > 0.0:
		_oob_timer = maxf(0.0, _oob_timer - delta)
		if _oob_timer <= 0.0 and _oob_toast != null:
			_oob_toast.visible = false

	if _red_pen_cooldown > 0.0:
		_red_pen_cooldown = maxf(0.0, _red_pen_cooldown - delta)
	if _red_pen_timer > 0.0:
		_red_pen_timer = maxf(0.0, _red_pen_timer - delta)
		if _red_pen_timer <= 0.0 and _red_pen_toast != null:
			_red_pen_toast.visible = false

	if _achievement_timer > 0.0:
		_achievement_timer = maxf(0.0, _achievement_timer - delta)
		if _achievement_timer <= 0.0 and _achievement_toast != null:
			_achievement_toast.visible = false

	if _hint_active and _hint_timer > 0.0:
		_hint_timer = maxf(0.0, _hint_timer - delta)
		if _hint_timer <= 0.0:
			_clear_hint_highlight(true)

	if visible and _chapter != null and is_instance_valid(_chapter):
		_process_gamepad_triggers(delta)


func _input(event: InputEvent) -> void:
	if not visible or is_gameplay_hotkeys_blocked() or not (event is InputEventKey):
		return
	var key_event: InputEventKey = event as InputEventKey
	if not key_event.pressed or key_event.echo:
		return
	if key_event.ctrl_pressed or key_event.alt_pressed or key_event.meta_pressed:
		return
	if _effective_keycode(key_event) != KEY_TAB or not has_fold_controller():
		return

	var vp: Viewport = get_viewport()
	if vp != null:
		var focus_owner: Control = vp.gui_get_focus_owner()
		if focus_owner is LineEdit or focus_owner is TextEdit:
			return

	_fold_controller.toggle_fold()
	_play_ui_click()
	if vp != null:
		vp.set_input_as_handled()


## Layout-independent key code: physical key when available (works with RU layout), else logical keycode.
func _effective_keycode(key_event: InputEventKey) -> Key:
	if key_event.physical_keycode != KEY_NONE:
		return key_event.physical_keycode
	return key_event.keycode


func _unhandled_input(event: InputEvent) -> void:
	if not visible or is_gameplay_hotkeys_blocked():
		return

	if _handle_gamepad_input(event):
		var vp: Viewport = get_viewport()
		if vp != null:
			vp.set_input_as_handled()
		return

	if _sandbox == null or not is_instance_valid(_sandbox):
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
	if not visible or is_gameplay_hotkeys_blocked() or not (event is InputEventKey):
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
	match _effective_keycode(key_event):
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
		KEY_H:
			trigger_hint()
			handled = true
		KEY_X:
			if PhysicsLaws.formula_hack_enabled:
				PhysicsLaws.toggle_strike_var("mass_in_gravity")
				handled = true
		KEY_TAB:
			if _fold_controller != null and is_instance_valid(_fold_controller):
				_fold_controller.toggle_fold()
				handled = true
		KEY_T:
			if _ghost_controller != null and is_instance_valid(_ghost_controller):
				_ghost_controller.toggle_ghost()
				handled = true
		KEY_E:
			if _teacher_pen != null and is_instance_valid(_teacher_pen):
				if not _teacher_pen.use_stolen_minus().is_empty():
					handled = true
				_refresh_minus_button()
		KEY_C:
			if PhysicsLaws.formula_constructor_enabled and PhysicsLaws.has_custom_formula_slots():
				PhysicsLaws.reset_formula_slots()
				if _constructor_panel != null and is_instance_valid(_constructor_panel):
					_constructor_panel.clear_selection()
				handled = true

	if handled:
		_play_ui_click()
		if vp != null:
			vp.set_input_as_handled()


## Binds the HUD to a ChapterController or SandboxController (or null to clear).
func bind_chapter(controller: ChapterController) -> void:
	if controller == null:
		_modal_blocking = false
	_unbind_chapter_signals()
	_chapter = controller
	_sandbox = controller as SandboxController if controller is SandboxController else null
	_hero = controller.get_hero() if controller != null and is_instance_valid(controller) else null
	_left_held = false
	_right_held = false
	_selected_gamepad_law = ""
	_gamepad_preset_indices.clear()
	_hack_cycle_idx = 0
	_trigger_nudge_cooldown = 0.0
	_push_touch_move()

	if _oob_toast != null:
		_oob_toast.visible = false
	_oob_timer = 0.0
	if _red_pen_toast != null:
		_red_pen_toast.visible = false
	_red_pen_timer = 0.0
	_red_pen_cooldown = 0.0
	_last_red_pen_key = ""
	if _achievement_toast != null:
		_achievement_toast.visible = false
	_achievement_timer = 0.0
	_last_timer_second = -1
	_clear_hint_highlight(false)

	if _chapter != null and is_instance_valid(_chapter):
		if _chapter_title_label != null:
			var fallback_title: String = _chapter.chapter_title if not _chapter.chapter_title.is_empty() else _chapter.chapter_id
			_chapter_title_label.text = _resolve_chapter_title(_chapter.chapter_id, fallback_title)
		if _timer_label != null:
			_timer_label.visible = (_sandbox == null)
			var elapsed: float = _chapter.get_elapsed_time()
			_last_timer_second = int(floorf(maxf(0.0, elapsed)))
			_timer_label.text = TextbookTheme.format_time_mm_ss(elapsed)
		_update_margin_note_text(_chapter.get_active_margin_note())

		if not _chapter.margin_note_changed.is_connected(_on_margin_note_changed):
			_chapter.margin_note_changed.connect(_on_margin_note_changed)
		if not _chapter.out_of_bounds_notice.is_connected(_on_out_of_bounds_notice):
			_chapter.out_of_bounds_notice.connect(_on_out_of_bounds_notice)
		if _chapter.has_signal("red_pen_requested") and not _chapter.is_connected("red_pen_requested", _on_chapter_red_pen_requested):
			_chapter.connect("red_pen_requested", _on_chapter_red_pen_requested)

		_fold_controller = _find_paper_fold_controller(_chapter)
		if _fold_controller != null:
			if not _fold_controller.fold_state_changed.is_connected(_on_fold_state_changed):
				_fold_controller.fold_state_changed.connect(_on_fold_state_changed)
			if not _fold_controller.fold_blocked.is_connected(_on_fold_blocked):
				_fold_controller.fold_blocked.connect(_on_fold_blocked)

		_ghost_controller = _find_tracing_ghost_controller(_chapter)
		if _ghost_controller != null:
			if not _ghost_controller.recording_started.is_connected(_on_ghost_recording_started):
				_ghost_controller.recording_started.connect(_on_ghost_recording_started)
			if not _ghost_controller.recording_stopped.is_connected(_on_ghost_recording_stopped):
				_ghost_controller.recording_stopped.connect(_on_ghost_recording_stopped)
			if not _ghost_controller.playback_started.is_connected(_on_ghost_playback_started):
				_ghost_controller.playback_started.connect(_on_ghost_playback_started)
			if not _ghost_controller.playback_stopped.is_connected(_on_ghost_playback_stopped):
				_ghost_controller.playback_stopped.connect(_on_ghost_playback_stopped)
			if not _ghost_controller.ghost_cleared.is_connected(_on_ghost_cleared):
				_ghost_controller.ghost_cleared.connect(_on_ghost_cleared)

		_teacher_pen = _find_teacher_pen(_chapter)
		if _teacher_pen != null:
			if not _teacher_pen.minus_stolen.is_connected(_on_pen_minus_changed):
				_teacher_pen.minus_stolen.connect(_on_pen_minus_changed)
			if not _teacher_pen.minus_injected.is_connected(_on_pen_minus_injected):
				_teacher_pen.minus_injected.connect(_on_pen_minus_injected)
			if not _teacher_pen.teacher_comment.is_connected(_on_pen_teacher_comment):
				_teacher_pen.teacher_comment.connect(_on_pen_teacher_comment)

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
	_refresh_localized_texts()
	_refresh_settings_buttons()
	_refresh_fold_button()
	_refresh_ghost_button()
	_refresh_minus_button()
	update_responsive_layout(_get_effective_layout_size())


## Returns true when the currently bound chapter contains a TeacherRedPen node.
func has_teacher_pen() -> bool:
	return _teacher_pen != null and is_instance_valid(_teacher_pen)


## Returns true when the currently bound chapter includes a PaperFoldController.
func has_fold_controller() -> bool:
	return _fold_controller != null and is_instance_valid(_fold_controller)


## Sets whether an overlay modal (such as ResultsModal) blocks HUD gameplay hotkeys.
func set_modal_blocking(blocked: bool) -> void:
	_modal_blocking = blocked


## Returns true while HUD gameplay hotkeys (1-9, H, X, Tab, T) are blocked by a modal.
func is_gameplay_hotkeys_blocked() -> bool:
	return _modal_blocking


## Returns true when the currently bound chapter includes a TracingGhostController.
func has_ghost_controller() -> bool:
	return _ghost_controller != null and is_instance_valid(_ghost_controller)


## Returns the Control row for the given law name ("gravity", "elasticity", "friction", "hero_mass", "magnetic_field", "fluid_density", "mirror_angle").
func get_law_row(law_name: String) -> Control:
	return _law_rows.get(law_name, null) as Control


## Returns the currently highlighted law key from Hint (H), or "" if none.
func get_highlighted_law() -> String:
	return _highlighted_law


## Toggles the contextual hint banner and highlights the target law row in MarginCard.
func trigger_hint() -> void:
	if _hint_active:
		_clear_hint_highlight(true)
		return

	var hint_text: String = ""
	var hint_law: String = ""
	if _chapter != null and is_instance_valid(_chapter) and _chapter.has_method("get_active_hint"):
		var hint: Dictionary = _chapter.call("get_active_hint")
		hint_text = str(hint.get("text", ""))
		hint_law = str(hint.get("law", ""))

	if hint_text.is_empty():
		hint_text = _tr("hud.no_hints", "Подсказок нет")

	_hint_active = true
	_hint_timer = HINT_HIGHLIGHT_DURATION
	_highlighted_law = hint_law if (not hint_law.is_empty() and _law_rows.has(hint_law)) else ""
	_update_margin_note_text(hint_text)
	_refresh_law_row_highlights()
	update_responsive_layout(_get_effective_layout_size())


## Alias for trigger_hint(), toggling the contextual hint banner and law highlight.
func toggle_hint() -> void:
	trigger_hint()


## Selects an active law for gamepad preset cycling and trigger nudging.
func select_gamepad_law(law_id: String) -> bool:
	if law_id.is_empty() or not PhysicsLaws.is_law_active(law_id):
		return false
	_selected_gamepad_law = law_id
	return true


## Returns the currently targeted active law ID for gamepad preset/slider control.
func get_selected_gamepad_law() -> String:
	return _resolve_gamepad_law_id()


## Cycles presets of the selected (or first) active law forward or backward and plays slider_tick.
func cycle_active_law_preset(direction: int = 1) -> bool:
	var law_id: String = _resolve_gamepad_law_id()
	var spec: Dictionary = _find_law_spec(law_id)
	if spec.is_empty():
		return false
	var presets: Array = spec.get("presets", []) as Array
	if presets.is_empty():
		return false

	var cur_val: float = float(PhysicsLaws.get(law_id))
	var step_tol: float = maxf(0.05, float(spec.get("step", 0.1)) * 0.6)
	var step_dir: int = 1 if direction >= 0 else -1
	var matched_preset: bool = false
	var cur_idx: int = -1 if step_dir > 0 else 0
	for i: int in range(presets.size()):
		var pdict: Dictionary = presets[i] as Dictionary
		if absf(float(pdict.get("value", 0.0)) - cur_val) <= step_tol:
			cur_idx = i
			matched_preset = true
			break
	if not matched_preset and _gamepad_preset_indices.has(law_id):
		cur_idx = int(_gamepad_preset_indices[law_id])

	var next_idx: int = posmod(cur_idx + step_dir, presets.size())
	var next_val: float = float((presets[next_idx] as Dictionary).get("value", cur_val))
	_selected_gamepad_law = law_id
	_gamepad_preset_indices[law_id] = next_idx
	PhysicsLaws.set(law_id, next_val)
	_play_slider_tick()
	return true


## Nudges an active physics law slider value by delta (clamped to spec bounds) and plays slider_tick.
func nudge_law_value(law_id: String, delta: float) -> bool:
	var target_law: String = law_id if not law_id.is_empty() else _resolve_gamepad_law_id()
	if target_law.is_empty() or not PhysicsLaws.is_law_active(target_law):
		return false
	var spec: Dictionary = _find_law_spec(target_law)
	if spec.is_empty():
		return false
	var min_v: float = float(spec.get("min", 0.0))
	var max_v: float = float(spec.get("max", 1.0))
	var cur_v: float = float(PhysicsLaws.get(target_law))
	var next_v: float = clampf(cur_v + delta, min_v, max_v)
	_selected_gamepad_law = target_law
	PhysicsLaws.set(target_law, next_v)
	_play_slider_tick()
	return true


## Triggers the bound chapter's special mechanic (PaperFold / TracingGhost / Sandbox focus / FormulaHack).
func trigger_chapter_special_action() -> String:
	if _fold_controller != null and is_instance_valid(_fold_controller):
		_fold_controller.toggle_fold()
		_play_ui_click()
		return "paper_fold"
	if _ghost_controller != null and is_instance_valid(_ghost_controller):
		_ghost_controller.toggle_ghost()
		_play_ui_click()
		return "tracing_ghost"
	if _teacher_pen != null and is_instance_valid(_teacher_pen):
		_teacher_pen.use_stolen_minus()
		_refresh_minus_button()
		_play_ui_click()
		return "teacher_red_pen"
	if _sandbox != null and is_instance_valid(_sandbox):
		var target_btn: Button = _catalog_buttons.get(_sandbox.selected_item_id, null) as Button
		if target_btn == null and not _catalog_buttons.is_empty():
			target_btn = _catalog_buttons.values()[0] as Button
		if target_btn != null and target_btn.visible:
			target_btn.grab_focus()
		_play_ui_click()
		return "sandbox_focus"
	if PhysicsLaws.formula_hack_enabled and not FORMULA_HACK_SPECS.is_empty():
		var spec: Dictionary = FORMULA_HACK_SPECS[_hack_cycle_idx % FORMULA_HACK_SPECS.size()]
		_hack_cycle_idx = (_hack_cycle_idx + 1) % FORMULA_HACK_SPECS.size()
		var hkey: String = str(spec["key"])
		var htype: String = str(spec["type"])
		if htype == "strike":
			PhysicsLaws.toggle_strike_var(hkey)
		else:
			PhysicsLaws.toggle_swap_var(hkey)
		_play_ui_click()
		return "formula_hack"
	return ""


## Returns the TouchControls container node.
func get_touch_controls() -> Control:
	return _touch_controls


## Returns the SandboxBar container node.
func get_sandbox_bar() -> Control:
	return _sandbox_bar


## Returns the FormulaHackSection panel inside MarginCard.
func get_formula_hack_section() -> Control:
	return _formula_hack_section


## Returns the clickable Formula Hack tile button for the given key.
func get_formula_hack_button(hack_key: String) -> Button:
	return _hack_buttons.get(hack_key, null) as Button


## Returns the FormulaConstructorPanel widget inside MarginCard.
func get_formula_constructor_panel() -> Control:
	return _constructor_panel


## Returns true when the current chapter enables the drag-and-drop formula constructor.
func has_formula_constructor() -> bool:
	return PhysicsLaws.formula_constructor_enabled and _constructor_panel != null and is_instance_valid(_constructor_panel)


## Displays a non-interactive teacher's red-pen margin toast with cooldown gating unless force=true.
func show_red_pen_note(localization_key: String, force: bool = false) -> bool:
	if localization_key.is_empty():
		return false
	if not force and _red_pen_cooldown > 0.0:
		return false
	_last_red_pen_key = localization_key
	_red_pen_cooldown = RED_PEN_COOLDOWN
	_red_pen_timer = RED_PEN_TOAST_DURATION
	if _red_pen_label != null:
		_red_pen_label.text = _tr(localization_key, localization_key)
	if _red_pen_toast != null:
		_red_pen_toast.visible = true
	red_pen_note_shown.emit(localization_key)
	return true


## Returns the localization key of the most recently shown teacher's red-pen note.
func get_last_red_pen_key() -> String:
	return _last_red_pen_key


## Displays an achievement stamp unlocked toast for ach_id.
func show_achievement_toast(ach_id: String) -> void:
	if ach_id.is_empty():
		return
	_last_achievement_id = ach_id
	_achievement_timer = ACHIEVEMENT_TOAST_DURATION
	if _achievement_label != null:
		var title: String = _tr("ach.%s.title" % ach_id, ach_id)
		var tmpl: String = _tr("hud.achievement_unlocked", "Печать получена: %s")
		_achievement_label.text = tmpl % title
	if _achievement_toast != null:
		_achievement_toast.visible = true


## Adjusts layout, panel sizing, and touch controls visibility based on viewport dimensions and SaveManager settings.
func update_responsive_layout(viewport_size: Vector2) -> void:
	var was_updating: bool = _updating_layout
	_updating_layout = true
	var width: float = viewport_size.x if viewport_size.x > 1.0 else 1280.0
	var height: float = viewport_size.y if viewport_size.y > 1.0 else 720.0
	_last_layout_size = Vector2(width, height)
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

	var top_bar_h: float = 44.0
	if _top_bar_panel != null:
		var bar_w: float = maxf(220.0, width - 20.0)
		var est_top_h: float = _compute_flow_container_height(_top_bar_flow, bar_w, 44.0, 16.0)
		var min_top_h: float = _top_bar_panel.get_combined_minimum_size().y
		var actual_top_h: float = _top_bar_panel.size.y if absf(_top_bar_panel.size.x - bar_w) <= 2.0 else 0.0
		top_bar_h = maxf(44.0, maxf(est_top_h, maxf(min_top_h, actual_top_h)))
		_top_bar_panel.offset_left = 10.0
		_top_bar_panel.offset_right = -10.0
		_top_bar_panel.offset_top = 8.0
		_top_bar_panel.offset_bottom = 8.0 + top_bar_h

	var top_offset: float = 8.0 + top_bar_h + 8.0

	if _sandbox_bar != null:
		var bar_width: float = maxf(240.0, width - 24.0)
		var bar_height: float = _compute_sandbox_bar_height(bar_width)
		var bottom_offset: float = -96.0 if (_touch_controls != null and _touch_controls.visible) else -10.0
		_sandbox_bar.offset_bottom = bottom_offset
		_sandbox_bar.offset_top = bottom_offset - bar_height

	var card_width: float = 252.0 if is_narrow else 330.0
	if _margin_card != null:
		_margin_card.offset_left = -card_width - 12.0
		_margin_card.offset_right = -12.0
		_margin_card.offset_top = top_offset
		if _formulas_collapsed:
			var collapsed_h: float = maxf(44.0, _margin_card.get_combined_minimum_size().y)
			_margin_card.offset_bottom = minf(height - 8.0, top_offset + collapsed_h)
		else:
			var bottom_reserve: float = 104.0 if (_touch_controls != null and _touch_controls.visible) else 24.0
			if _sandbox_bar != null and _sandbox_bar.visible:
				bottom_reserve = absf(_sandbox_bar.offset_top) + 10.0
			var max_card_h: float = clampf(height - top_offset - bottom_reserve, 96.0, maxf(96.0, height - top_offset - 8.0))
			var active_count: int = maxi(1, PhysicsLaws.active_laws.size())
			var hack_extra_h: float = 112.0 if PhysicsLaws.formula_hack_enabled else 0.0
			var constructor_extra_h: float = 248.0 if PhysicsLaws.formula_constructor_enabled else 0.0
			var ideal_card_h: float = 54.0 + float(active_count) * (132.0 if TextbookTheme.is_large_font() else 116.0) + hack_extra_h + constructor_extra_h
			var card_h: float = minf(ideal_card_h, max_card_h)
			_margin_card.offset_bottom = minf(height - 8.0, top_offset + card_h)

	if _controls_hint != null:
		var touch_visible: bool = _touch_controls != null and _touch_controls.visible
		var sandbox_visible: bool = _sandbox_bar != null and _sandbox_bar.visible
		_controls_hint.visible = (not touch_visible) and (not sandbox_visible) and (not is_narrow)

	if _red_pen_toast != null:
		var bottom_base: float = -10.0
		if _sandbox_bar != null and _sandbox_bar.visible:
			bottom_base = _sandbox_bar.offset_top - 8.0
		elif _touch_controls != null and _touch_controls.visible:
			bottom_base = -96.0
		elif _controls_hint != null and _controls_hint.visible:
			bottom_base = -52.0
		var max_toast_w: float = maxf(220.0, width - (24.0 if _formulas_collapsed else (card_width + 36.0)))
		var toast_w: float = minf(460.0, max_toast_w)
		_red_pen_toast.offset_left = 12.0
		_red_pen_toast.offset_right = 12.0 + toast_w
		_red_pen_toast.offset_bottom = bottom_base
		_red_pen_toast.offset_top = bottom_base - 52.0

	if _note_banner != null:
		var note_right: float = -card_width - 24.0
		_note_banner.offset_top = top_offset
		_note_banner.offset_right = note_right
		var note_h: float = maxf(40.0, _note_banner.get_combined_minimum_size().y)
		_note_banner.offset_bottom = minf(height - 12.0, top_offset + note_h)
		call_deferred("_refit_note_banner")
	_updating_layout = was_updating


func _apply_styles() -> void:
	_hack_section_style = null
	_hack_btn_active_styles.clear()
	_hack_btn_inactive_styles.clear()
	_hack_btn_last_active.clear()
	if _top_bar_panel != null:
		TextbookTheme.style_panel(_top_bar_panel, false, 10, 6)
	if _chapter_title_label != null:
		TextbookTheme.style_label(_chapter_title_label, 15, TextbookTheme.COLOR_INK_TEXT)
	if _timer_label != null:
		TextbookTheme.style_label(_timer_label, 16, TextbookTheme.COLOR_RED_RULE)

	for btn: Button in [_menu_btn, _vectors_btn, _mute_btn, _reset_laws_btn, _restart_btn, _hint_btn, _fold_btn, _ghost_btn, _minus_btn, _collapse_btn]:
		if btn != null:
			TextbookTheme.style_paper_button(btn, 13, 10, 5)
	if _reset_laws_btn != null:
		TextbookTheme.style_button(_reset_laws_btn, 13, TextbookTheme.COLOR_BRASS_BTN, TextbookTheme.COLOR_INK_TEXT, 10, 5)
	if _hint_btn != null:
		TextbookTheme.style_button(_hint_btn, 13, TextbookTheme.COLOR_PAPER_CREAM, TextbookTheme.COLOR_RED_RULE, 10, 5)
	if _fold_btn != null:
		TextbookTheme.style_button(_fold_btn, 13, TextbookTheme.COLOR_BRASS_BTN, TextbookTheme.COLOR_INK_TEXT, 10, 5)
	_refresh_ghost_button()
	_refresh_minus_button()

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

	if _red_pen_toast != null:
		_red_pen_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var red_style := TextbookTheme.make_paper_panel_style(
			Color(0.99, 0.94, 0.91, 0.96),
			TextbookTheme.COLOR_RED_RULE,
			2,
			8,
			14,
			8
		)
		_red_pen_toast.add_theme_stylebox_override("panel", red_style)
	if _red_pen_label != null:
		_red_pen_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		TextbookTheme.style_label(_red_pen_label, 14, TextbookTheme.COLOR_RED_RULE)

	if _achievement_toast != null:
		_achievement_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var ach_style := TextbookTheme.make_paper_panel_style(
			Color(0.99, 0.96, 0.86, 0.97),
			TextbookTheme.COLOR_BRASS_BTN,
			3,
			8,
			16,
			8
		)
		_achievement_toast.add_theme_stylebox_override("panel", ach_style)
	if _achievement_label != null:
		_achievement_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		TextbookTheme.style_label(_achievement_label, 14, TextbookTheme.COLOR_INK_TEXT)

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
	if _controls_hint_label != null:
		TextbookTheme.style_label(_controls_hint_label, 12, TextbookTheme.COLOR_INK_MUTED)


func _build_law_rows() -> void:
	if _laws_container == null:
		return

	for child: Node in _laws_container.get_children():
		child.queue_free()
	_law_rows.clear()
	_law_title_labels.clear()
	_law_sliders.clear()
	_law_formula_labels.clear()
	_law_preset_buttons.clear()
	_hack_buttons.clear()
	_hack_btn_last_active.clear()
	_formula_hack_section = null
	_hack_header_label = null
	_constructor_panel = null

	for spec: Dictionary in LAW_SPECS:
		var law_name: String = str(spec["name"])

		var row_panel := PanelContainer.new()
		row_panel.name = "Row_%s" % law_name
		row_panel.mouse_filter = Control.MOUSE_FILTER_STOP

		var row := VBoxContainer.new()
		row.name = "RowVBox"
		row.add_theme_constant_override("separation", 4)
		row.mouse_filter = Control.MOUSE_FILTER_STOP
		row_panel.add_child(row)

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
		_wire_mouse_focus_release(slider)
		row.add_child(slider)

		var presets_row := HBoxContainer.new()
		presets_row.name = "PresetsRow"
		presets_row.add_theme_constant_override("separation", 6)
		var presets: Array = spec.get("presets", []) as Array
		var preset_entries: Array[Dictionary] = []
		for preset: Variant in presets:
			if preset is Dictionary:
				var pdict: Dictionary = preset as Dictionary
				var pbtn := Button.new()
				pbtn.text = str(pdict["label"])
				pbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				TextbookTheme.style_paper_button(pbtn, 12, 6, 3)
				pbtn.pressed.connect(_on_preset_pressed.bind(law_name, float(pdict["value"])))
				_wire_mouse_focus_release(pbtn)
				presets_row.add_child(pbtn)
				preset_entries.append({
					"btn": pbtn,
					"loc_key": str(pdict.get("loc_key", "")),
					"fallback": str(pdict["label"]),
				})
		row.add_child(presets_row)

		var sep := HSeparator.new()
		row.add_child(sep)

		_laws_container.add_child(row_panel)
		_law_rows[law_name] = row_panel
		_law_title_labels[law_name] = title_lbl
		_law_sliders[law_name] = slider
		_law_formula_labels[law_name] = formula_lbl
		_law_preset_buttons[law_name] = preset_entries

	_build_formula_hack_section()
	_build_formula_constructor_panel()
	_refresh_law_row_highlights()
	_refresh_formula_hack_ui()
	if _constructor_panel != null and is_instance_valid(_constructor_panel):
		_constructor_panel.apply_responsive_styles()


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
		_wire_mouse_focus_release(btn)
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
	if _hint_btn != null and not _hint_btn.pressed.is_connected(_on_hint_pressed):
		_hint_btn.pressed.connect(_on_hint_pressed)
	if _fold_btn != null and not _fold_btn.pressed.is_connected(_on_fold_pressed):
		_fold_btn.pressed.connect(_on_fold_pressed)
	if _ghost_btn != null and not _ghost_btn.pressed.is_connected(_on_ghost_pressed):
		_ghost_btn.pressed.connect(_on_ghost_pressed)
	if _minus_btn != null and not _minus_btn.pressed.is_connected(_on_minus_pressed):
		_minus_btn.pressed.connect(_on_minus_pressed)
	if _collapse_btn != null and not _collapse_btn.pressed.is_connected(_on_collapse_pressed):
		_collapse_btn.pressed.connect(_on_collapse_pressed)
	for btn: Button in [_menu_btn, _vectors_btn, _mute_btn, _reset_laws_btn, _restart_btn, _hint_btn, _fold_btn, _ghost_btn, _minus_btn, _collapse_btn]:
		_wire_mouse_focus_release(btn)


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
	for btn: Button in [_pause_btn, _clear_btn, _preset_btn, _save_bp_btn, _load_bp_btn]:
		_wire_mouse_focus_release(btn)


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
	_refresh_formula_hack_ui()
	if _constructor_panel != null and is_instance_valid(_constructor_panel):
		_constructor_panel.visible = PhysicsLaws.formula_constructor_enabled
		_constructor_panel.refresh_from_laws()
	_syncing_ui = false


func _refresh_visible_laws() -> void:
	for spec: Dictionary in LAW_SPECS:
		var law_name: String = str(spec["name"])
		var row: Control = _law_rows.get(law_name, null) as Control
		if row != null:
			row.visible = PhysicsLaws.is_law_active(law_name)
	_refresh_formula_hack_ui()
	if _constructor_panel != null and is_instance_valid(_constructor_panel):
		_constructor_panel.visible = PhysicsLaws.formula_constructor_enabled
		_constructor_panel.refresh_from_laws()
	update_responsive_layout(_get_effective_layout_size())


func _compute_sandbox_bar_height(panel_width: float) -> float:
	return _compute_flow_container_height(_sandbox_items_row, panel_width, 54.0, 22.0)


func _compute_flow_container_height(flow: HFlowContainer, panel_width: float, min_height: float, pad_v: float) -> float:
	if flow == null:
		return min_height
	var h_sep: float = float(flow.get_theme_constant("h_separation"))
	var v_sep: float = float(flow.get_theme_constant("v_separation"))
	var inner_w: float = maxf(200.0, panel_width - 24.0)
	var row_w: float = 0.0
	var row_h: float = 0.0
	var total_h: float = 0.0

	for child: Node in flow.get_children():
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

	var flow_min_y: float = flow.get_combined_minimum_size().y
	return maxf(min_height, maxf(total_h, flow_min_y) + pad_v)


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
	lbl.text = _tr("hud.controls_hint", "A/D — движение  |  Space — прыжок  |  1-9 — законы  |  H — подсказка  |  F — норма  |  R — заново")
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	TextbookTheme.style_label(lbl, 12, TextbookTheme.COLOR_INK_MUTED)
	panel.add_child(lbl)
	add_child(panel)
	_controls_hint = panel
	_controls_hint_label = lbl


func _refresh_settings_buttons() -> void:
	var save_mgr: Node = _get_save_manager()
	var show_vectors: bool = true
	var muted: bool = false
	if save_mgr != null and save_mgr.has_method("get_setting"):
		show_vectors = bool(save_mgr.call("get_setting", "show_vectors", true))
		muted = bool(save_mgr.call("get_setting", "muted", false))

	if _vectors_btn != null:
		_vectors_btn.text = _tr("hud.vectors_on", "Векторы (V): Вкл") if show_vectors else _tr("hud.vectors_off", "Векторы (V): Выкл")
	if _mute_btn != null:
		_mute_btn.text = _tr("hud.sound_off", "Звук: Выкл") if muted else _tr("hud.sound_on", "Звук: Вкл")


func _refresh_sandbox_state() -> void:
	if _sandbox == null or not is_instance_valid(_sandbox):
		return
	if _pause_btn != null:
		_pause_btn.text = _tr("sandbox.start", "Старт") if _sandbox.simulation_paused else _tr("sandbox.pause", "Пауза")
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
		call_deferred("_refit_note_banner")


func _refit_note_banner() -> void:
	if _note_banner == null or not is_instance_valid(_note_banner):
		return
	_note_banner.offset_bottom = _note_banner.offset_top + 40.0
	if is_inside_tree():
		await get_tree().process_frame
		if _note_banner == null or not is_instance_valid(_note_banner):
			return
	var vh: float = _last_layout_size.y if _last_layout_size.y > 1.0 else 720.0
	var note_h: float = maxf(40.0, _note_banner.get_combined_minimum_size().y)
	_note_banner.offset_bottom = minf(vh - 12.0, _note_banner.offset_top + note_h)


func _unbind_chapter_signals() -> void:
	if _chapter != null and is_instance_valid(_chapter):
		if _chapter.margin_note_changed.is_connected(_on_margin_note_changed):
			_chapter.margin_note_changed.disconnect(_on_margin_note_changed)
		if _chapter.out_of_bounds_notice.is_connected(_on_out_of_bounds_notice):
			_chapter.out_of_bounds_notice.disconnect(_on_out_of_bounds_notice)
		if _chapter.has_signal("red_pen_requested") and _chapter.is_connected("red_pen_requested", _on_chapter_red_pen_requested):
			_chapter.disconnect("red_pen_requested", _on_chapter_red_pen_requested)
	if _sandbox != null and is_instance_valid(_sandbox):
		if _sandbox.object_spawned.is_connected(_on_sandbox_object_spawned):
			_sandbox.object_spawned.disconnect(_on_sandbox_object_spawned)
		if _sandbox.sheet_cleared.is_connected(_on_sandbox_sheet_cleared):
			_sandbox.sheet_cleared.disconnect(_on_sandbox_sheet_cleared)
		if _sandbox.simulation_pause_changed.is_connected(_on_sandbox_pause_changed):
			_sandbox.simulation_pause_changed.disconnect(_on_sandbox_pause_changed)
		if _sandbox.selected_item_changed.is_connected(_on_sandbox_item_changed):
			_sandbox.selected_item_changed.disconnect(_on_sandbox_item_changed)
	if _fold_controller != null and is_instance_valid(_fold_controller):
		if _fold_controller.fold_state_changed.is_connected(_on_fold_state_changed):
			_fold_controller.fold_state_changed.disconnect(_on_fold_state_changed)
		if _fold_controller.fold_blocked.is_connected(_on_fold_blocked):
			_fold_controller.fold_blocked.disconnect(_on_fold_blocked)
	if _ghost_controller != null and is_instance_valid(_ghost_controller):
		if _ghost_controller.recording_started.is_connected(_on_ghost_recording_started):
			_ghost_controller.recording_started.disconnect(_on_ghost_recording_started)
		if _ghost_controller.recording_stopped.is_connected(_on_ghost_recording_stopped):
			_ghost_controller.recording_stopped.disconnect(_on_ghost_recording_stopped)
		if _ghost_controller.playback_started.is_connected(_on_ghost_playback_started):
			_ghost_controller.playback_started.disconnect(_on_ghost_playback_started)
		if _ghost_controller.playback_stopped.is_connected(_on_ghost_playback_stopped):
			_ghost_controller.playback_stopped.disconnect(_on_ghost_playback_stopped)
		if _ghost_controller.ghost_cleared.is_connected(_on_ghost_cleared):
			_ghost_controller.ghost_cleared.disconnect(_on_ghost_cleared)
	if _teacher_pen != null and is_instance_valid(_teacher_pen):
		if _teacher_pen.minus_stolen.is_connected(_on_pen_minus_changed):
			_teacher_pen.minus_stolen.disconnect(_on_pen_minus_changed)
		if _teacher_pen.minus_injected.is_connected(_on_pen_minus_injected):
			_teacher_pen.minus_injected.disconnect(_on_pen_minus_injected)
		if _teacher_pen.teacher_comment.is_connected(_on_pen_teacher_comment):
			_teacher_pen.teacher_comment.disconnect(_on_pen_teacher_comment)
	_teacher_pen = null
	_chapter = null
	_sandbox = null
	_hero = null
	_fold_controller = null
	_ghost_controller = null
	_refresh_fold_button()
	_refresh_ghost_button()
	_refresh_minus_button()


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
	_selected_gamepad_law = law_name
	_play_slider_tick()
	PhysicsLaws.set(law_name, new_val)
	var lbl: Label = _law_formula_labels.get(law_name, null) as Label
	if lbl != null:
		var readout: Dictionary = PhysicsLaws.get_formula_readout(law_name)
		lbl.text = str(readout.get("formula", ""))


func _on_preset_pressed(law_name: String, val: float) -> void:
	_selected_gamepad_law = law_name
	_play_slider_tick()
	PhysicsLaws.set(law_name, val)


func _on_physics_laws_changed() -> void:
	_sync_sliders_from_laws()


func _on_active_laws_changed(_active: PackedStringArray) -> void:
	_refresh_visible_laws()


func _on_margin_note_changed(note_text: String) -> void:
	_clear_hint_highlight(false)
	_update_margin_note_text(note_text)


func _on_out_of_bounds_notice() -> void:
	if _oob_label != null:
		_oob_label.text = _tr("hud.oob_toast", "Выход за поля! Возврат к закладке...")
	if _oob_toast != null:
		_oob_toast.visible = true
		_oob_timer = OOB_TOAST_DURATION
	show_red_pen_note("pen.fall_oob")


func _on_chapter_red_pen_requested(localization_key: String) -> void:
	show_red_pen_note(localization_key)


func _on_achievement_unlocked(ach_id: String) -> void:
	show_achievement_toast(ach_id)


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
	if _chapter != null and is_instance_valid(_chapter):
		PhysicsLaws.configure_for_chapter(_chapter.chapter_id)


func _on_restart_pressed() -> void:
	_play_ui_click()
	restart_requested.emit()


func _on_hint_pressed() -> void:
	_play_ui_click()
	trigger_hint()


func _on_fold_pressed() -> void:
	_play_ui_click()
	if _fold_controller != null and is_instance_valid(_fold_controller):
		_fold_controller.toggle_fold()


func _on_fold_state_changed(_folded: bool) -> void:
	_refresh_fold_button()
	update_responsive_layout(_get_effective_layout_size())


func _on_fold_blocked(_reason: String) -> void:
	if _oob_label != null:
		_oob_label.text = _tr("hud.fold_blocked", "Выйди из зоны сгиба!")
	if _oob_toast != null:
		_oob_toast.visible = true
		_oob_timer = OOB_TOAST_DURATION


func _refresh_fold_button() -> void:
	if _fold_btn == null:
		return
	var active: bool = has_fold_controller()
	_fold_btn.visible = active
	if active:
		if _fold_controller.is_folded():
			_fold_btn.text = _tr("hud.unfold", "Развернуть (Tab)")
		else:
			_fold_btn.text = _tr("hud.fold", "Сгиб (Tab)")


func _find_paper_fold_controller(root: Node) -> PaperFoldControllerScript:
	if root == null or not is_instance_valid(root):
		return null
	if root is PaperFoldControllerScript:
		return root as PaperFoldControllerScript
	for child: Node in root.get_children():
		var found: PaperFoldControllerScript = _find_paper_fold_controller(child)
		if found != null:
			return found
	return null


func _on_ghost_pressed() -> void:
	_play_ui_click()
	if _ghost_controller != null and is_instance_valid(_ghost_controller):
		_ghost_controller.toggle_ghost()


func _on_ghost_recording_started() -> void:
	_refresh_ghost_button()
	_show_status_toast(_tr("hud.ghost_rec_status", "Запись кальки-призрака..."))
	update_responsive_layout(_get_effective_layout_size())


func _on_ghost_recording_stopped(_sample_count: int) -> void:
	_refresh_ghost_button()
	update_responsive_layout(_get_effective_layout_size())


func _on_ghost_playback_started() -> void:
	_refresh_ghost_button()
	_show_status_toast(_tr("hud.ghost_play_status", "Призрак воспроизводит маршрут"))
	update_responsive_layout(_get_effective_layout_size())


func _on_ghost_playback_stopped() -> void:
	_refresh_ghost_button()
	update_responsive_layout(_get_effective_layout_size())


func _on_ghost_cleared() -> void:
	_refresh_ghost_button()
	update_responsive_layout(_get_effective_layout_size())


func _show_status_toast(text: String) -> void:
	if _oob_label != null:
		_oob_label.text = text
	if _oob_toast != null:
		_oob_toast.visible = true
		_oob_timer = OOB_TOAST_DURATION


func _refresh_ghost_button() -> void:
	if _ghost_btn == null:
		return
	var active: bool = has_ghost_controller()
	_ghost_btn.visible = active
	if not active:
		return
	if _ghost_controller.is_recording():
		_ghost_btn.text = _tr("hud.ghost_stop", "Стоп [T]")
		TextbookTheme.style_button(_ghost_btn, 13, TextbookTheme.COLOR_RED_RULE, TextbookTheme.COLOR_PAPER_CREAM, 10, 5)
	elif _ghost_controller.is_playing():
		_ghost_btn.text = _tr("hud.ghost_clear", "Стереть [T]")
		TextbookTheme.style_button(_ghost_btn, 13, Color("4a78a8"), TextbookTheme.COLOR_PAPER_CREAM, 10, 5)
	else:
		_ghost_btn.text = _tr("hud.ghost_record", "Запись [T]")
		TextbookTheme.style_button(_ghost_btn, 13, TextbookTheme.COLOR_BRASS_BTN, TextbookTheme.COLOR_INK_TEXT, 10, 5)


func _find_tracing_ghost_controller(root: Node) -> TracingGhostControllerScript:
	if root == null or not is_instance_valid(root):
		return null
	if root is TracingGhostControllerScript:
		return root as TracingGhostControllerScript
	for child: Node in root.get_children():
		var found: TracingGhostControllerScript = _find_tracing_ghost_controller(child)
		if found != null:
			return found
	return null


func _find_teacher_pen(root: Node) -> TeacherRedPenScript:
	if root == null or not is_instance_valid(root):
		return null
	if root is TeacherRedPenScript:
		return root as TeacherRedPenScript
	for child: Node in root.get_children():
		var found: TeacherRedPenScript = _find_teacher_pen(child)
		if found != null:
			return found
	return null


func _on_minus_pressed() -> void:
	_play_ui_click()
	if _teacher_pen != null and is_instance_valid(_teacher_pen):
		_teacher_pen.use_stolen_minus()
	_refresh_minus_button()


func _on_pen_minus_changed(_charges: int) -> void:
	_refresh_minus_button()
	update_responsive_layout(_get_effective_layout_size())


func _on_pen_minus_injected(_effect: String) -> void:
	_refresh_minus_button()
	update_responsive_layout(_get_effective_layout_size())


func _on_pen_teacher_comment(loc_key: String) -> void:
	show_red_pen_note(loc_key, true)


func _refresh_minus_button() -> void:
	if _minus_btn == null:
		return
	var active: bool = has_teacher_pen()
	_minus_btn.visible = active
	if not active:
		return
	var charges: int = _teacher_pen.get_minus_charges()
	if charges > 0:
		_minus_btn.text = _tr("hud.minus_use", "Минус [E] (%d)") % charges
		_minus_btn.disabled = false
		TextbookTheme.style_button(_minus_btn, 13, TextbookTheme.COLOR_RED_RULE, TextbookTheme.COLOR_PAPER_CREAM, 10, 5)
	else:
		_minus_btn.text = _tr("hud.minus_empty", "Минус [0]")
		_minus_btn.disabled = true
		TextbookTheme.style_paper_button(_minus_btn, 13, 10, 5)


func _on_collapse_pressed() -> void:
	_play_ui_click()
	_user_toggled_collapse = true
	_set_formulas_collapsed_state(not _formulas_collapsed, true)


func _set_formulas_collapsed_state(collapsed: bool, relayout: bool) -> void:
	_formulas_collapsed = collapsed
	if _laws_scroll != null:
		_laws_scroll.visible = not _formulas_collapsed
	if _collapse_btn != null:
		_collapse_btn.text = _tr("hud.formulas_show", "Формулы [+]") if _formulas_collapsed else _tr("hud.formulas_hide", "Формулы [-]")
	if relayout:
		update_responsive_layout(_get_effective_layout_size())


func _on_save_settings_changed(key: String, _value: Variant) -> void:
	if key == "large_font":
		_sync_large_font_from_save()
		_reapply_all_styles()
	_refresh_settings_buttons()
	update_responsive_layout(_get_effective_layout_size())


func _on_language_changed(_lang: String) -> void:
	_refresh_localized_texts()
	_refresh_settings_buttons()
	_sync_sliders_from_laws()
	update_responsive_layout(_get_effective_layout_size())


func _clear_hint_highlight(restore_note: bool) -> void:
	_hint_active = false
	_hint_timer = 0.0
	_highlighted_law = ""
	_refresh_law_row_highlights()
	if restore_note and _chapter != null and is_instance_valid(_chapter):
		_update_margin_note_text(_chapter.get_active_margin_note())


func _refresh_law_row_highlights() -> void:
	for law_name: String in _law_rows.keys():
		var panel: PanelContainer = _law_rows[law_name] as PanelContainer
		if panel == null:
			continue
		if law_name == _highlighted_law and not _highlighted_law.is_empty():
			var hl_box := StyleBoxFlat.new()
			hl_box.bg_color = Color(1.0, 0.94, 0.72, 0.55)
			hl_box.border_color = TextbookTheme.COLOR_RED_RULE
			hl_box.set_border_width_all(3)
			hl_box.set_corner_radius_all(6)
			hl_box.content_margin_left = 6
			hl_box.content_margin_right = 6
			hl_box.content_margin_top = 4
			hl_box.content_margin_bottom = 4
			panel.add_theme_stylebox_override("panel", hl_box)
		else:
			var empty_box := StyleBoxEmpty.new()
			panel.add_theme_stylebox_override("panel", empty_box)


func _reapply_all_styles() -> void:
	_apply_styles()
	for spec: Dictionary in LAW_SPECS:
		var law_name: String = str(spec["name"])
		var title_lbl: Label = _law_title_labels.get(law_name, null) as Label
		if title_lbl != null:
			TextbookTheme.style_label(title_lbl, 14, TextbookTheme.COLOR_INK_TEXT)
		var formula_lbl: Label = _law_formula_labels.get(law_name, null) as Label
		if formula_lbl != null:
			TextbookTheme.style_label(formula_lbl, 13, TextbookTheme.COLOR_INK_MUTED)
		var presets: Array = _law_preset_buttons.get(law_name, []) as Array
		for pentry: Variant in presets:
			if pentry is Dictionary:
				var pbtn: Button = (pentry as Dictionary).get("btn", null) as Button
				if pbtn != null:
					TextbookTheme.style_paper_button(pbtn, 12, 6, 3)
	if _sandbox != null and is_instance_valid(_sandbox):
		_highlight_selected_catalog(_sandbox.selected_item_id)
	else:
		_highlight_selected_catalog("")
	_refresh_law_row_highlights()
	_refresh_formula_hack_ui()
	if _constructor_panel != null and is_instance_valid(_constructor_panel):
		_constructor_panel.apply_responsive_styles()


func _refresh_localized_texts() -> void:
	if _menu_btn != null:
		_menu_btn.text = _tr("hud.menu", "Оглавление")
	if _reset_laws_btn != null:
		_reset_laws_btn.text = _tr("hud.norm", "Норма (F)")
	if _restart_btn != null:
		_restart_btn.text = _tr("hud.restart", "Заново (R)")
	if _hint_btn != null:
		_hint_btn.text = _tr("hud.hint", "Подсказка (H)")
	if _collapse_btn != null:
		_collapse_btn.text = _tr("hud.formulas_show", "Формулы [+]") if _formulas_collapsed else _tr("hud.formulas_hide", "Формулы [-]")
	if _margin_header_label != null:
		_margin_header_label.text = _tr("hud.margins_header", "Формулы на полях")
	if _oob_label != null:
		_oob_label.text = _tr("hud.oob_toast", "Выход за поля! Возврат к закладке...")
	if _red_pen_label != null and not _last_red_pen_key.is_empty():
		_red_pen_label.text = _tr(_last_red_pen_key, _last_red_pen_key)
	if _achievement_label != null and not _last_achievement_id.is_empty():
		var title: String = _tr("ach.%s.title" % _last_achievement_id, _last_achievement_id)
		var tmpl: String = _tr("hud.achievement_unlocked", "Печать получена: %s")
		_achievement_label.text = tmpl % title
	if _touch_jump_btn != null:
		_touch_jump_btn.text = _tr("hud.touch_jump", "^ Прыжок")
	if _controls_hint_label != null:
		_controls_hint_label.text = _tr("hud.controls_hint", "A/D — движение  |  Space — прыжок  |  1-9 — законы  |  H — подсказка  |  F — норма  |  R — заново")

	if _chapter != null and is_instance_valid(_chapter) and _chapter_title_label != null:
		var fallback_title: String = _chapter.chapter_title if not _chapter.chapter_title.is_empty() else _chapter.chapter_id
		_chapter_title_label.text = _resolve_chapter_title(_chapter.chapter_id, fallback_title)

	for spec: Dictionary in LAW_SPECS:
		var law_name: String = str(spec["name"])
		var title_lbl: Label = _law_title_labels.get(law_name, null) as Label
		if title_lbl != null:
			var hotkey: String = str(spec.get("hotkey", ""))
			var localized_title: String = _tr("law.%s.title" % law_name, str(spec["title"]))
			title_lbl.text = "[%s] %s" % [hotkey, localized_title] if not hotkey.is_empty() else localized_title
		var presets: Array = _law_preset_buttons.get(law_name, []) as Array
		for pentry: Variant in presets:
			if pentry is Dictionary:
				var pdict: Dictionary = pentry as Dictionary
				var pbtn: Button = pdict.get("btn", null) as Button
				var lkey: String = str(pdict.get("loc_key", ""))
				var fb: String = str(pdict.get("fallback", ""))
				if pbtn != null:
					pbtn.text = _tr(lkey, fb) if not lkey.is_empty() else fb

	if _clear_btn != null:
		_clear_btn.text = _tr("sandbox.clear", "Очистить")
	if _preset_btn != null:
		_preset_btn.text = _tr("sandbox.preset", "Стенд")
	if _save_bp_btn != null:
		_save_bp_btn.text = _tr("sandbox.save_bp", "Сохр.")
	if _load_bp_btn != null:
		_load_bp_btn.text = _tr("sandbox.load_bp", "Загр.")
	for item_id: String in _catalog_buttons.keys():
		var cbtn: Button = _catalog_buttons[item_id] as Button
		if cbtn != null:
			cbtn.text = _tr("sandbox.item.%s" % item_id, str(SANDBOX_LABELS.get(item_id, item_id)))
	_refresh_sandbox_state()
	_refresh_fold_button()
	_refresh_ghost_button()
	_refresh_minus_button()
	_refresh_formula_hack_texts()
	_refresh_formula_hack_ui()
	if _constructor_panel != null and is_instance_valid(_constructor_panel):
		_constructor_panel.refresh_localized_texts()


func _build_formula_hack_section() -> void:
	if _laws_container == null:
		return
	var section := PanelContainer.new()
	section.name = "FormulaHackSection"
	section.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	section.mouse_filter = Control.MOUSE_FILTER_STOP
	section.visible = PhysicsLaws.formula_hack_enabled

	var vbox := VBoxContainer.new()
	vbox.name = "HackVBox"
	vbox.add_theme_constant_override("separation", 6)
	vbox.mouse_filter = Control.MOUSE_FILTER_STOP
	section.add_child(vbox)

	var header := Label.new()
	header.name = "HackHeaderLabel"
	header.text = _tr("hack.header", "Взлом формул [X]")
	header.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	TextbookTheme.style_label(header, 13, TextbookTheme.COLOR_RED_RULE)
	vbox.add_child(header)

	var grid := GridContainer.new()
	grid.name = "HackButtonsGrid"
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	vbox.add_child(grid)

	for spec: Dictionary in FORMULA_HACK_SPECS:
		var hkey: String = str(spec["key"])
		var htype: String = str(spec["type"])
		var btn := Button.new()
		btn.name = "HackBtn_%s" % hkey
		btn.text = _tr(str(spec["loc_key"]), str(spec["fallback"]))
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		btn.custom_minimum_size = Vector2(0.0, 30.0)
		btn.pressed.connect(_on_hack_button_pressed.bind(hkey, htype))
		_wire_mouse_focus_release(btn)
		grid.add_child(btn)
		_hack_buttons[hkey] = btn

	_laws_container.add_child(section)
	_laws_container.move_child(section, 0)
	_formula_hack_section = section
	_hack_header_label = header


func _build_formula_constructor_panel() -> void:
	if _laws_container == null:
		return
	var panel := FormulaConstructorPanelScript.new()
	panel.visible = PhysicsLaws.formula_constructor_enabled
	_laws_container.add_child(panel)
	var target_idx: int = 1 if (_formula_hack_section != null and is_instance_valid(_formula_hack_section)) else 0
	_laws_container.move_child(panel, target_idx)
	_constructor_panel = panel
	for tid: String in PhysicsLaws.CONSTRUCTOR_TILES:
		_wire_mouse_focus_release(panel.get_tile_button(tid))
	for sid: String in PhysicsLaws.DEFAULT_CONSTRUCTOR_SLOTS.keys():
		_wire_mouse_focus_release(panel.get_slot_button(sid))
	_wire_mouse_focus_release(panel.get_reset_button())


func _on_hack_button_pressed(hack_key: String, hack_type: String) -> void:
	_play_ui_click()
	if not PhysicsLaws.formula_hack_enabled:
		return
	if hack_type == "strike":
		PhysicsLaws.toggle_strike_var(hack_key)
	else:
		PhysicsLaws.toggle_swap_var(hack_key)


func _refresh_formula_hack_texts() -> void:
	if _hack_header_label != null:
		_hack_header_label.text = _tr("hack.header", "Взлом формул [X]")
	for spec: Dictionary in FORMULA_HACK_SPECS:
		var hkey: String = str(spec["key"])
		var btn: Button = _hack_buttons.get(hkey, null) as Button
		if btn != null:
			btn.text = _tr(str(spec["loc_key"]), str(spec["fallback"]))


func _ensure_formula_hack_style_cache() -> void:
	if _hack_section_style == null:
		_hack_section_style = TextbookTheme.make_paper_panel_style(
			Color(0.99, 0.94, 0.91, 0.95),
			TextbookTheme.COLOR_RED_RULE,
			2,
			6,
			8,
			6
		)
	if _hack_btn_active_styles.is_empty():
		_hack_btn_active_styles = {
			"normal": TextbookTheme.make_button_style(TextbookTheme.COLOR_RED_RULE, TextbookTheme.COLOR_BRASS_BTN, 6, 6, 4),
			"hover": TextbookTheme.make_button_style(TextbookTheme.COLOR_RED_RULE.lightened(0.08), TextbookTheme.COLOR_BRASS_BTN, 6, 6, 4),
			"pressed": TextbookTheme.make_button_style(TextbookTheme.COLOR_RED_RULE.darkened(0.1), TextbookTheme.COLOR_BRASS_BTN, 6, 6, 4),
			"focus": TextbookTheme.make_button_style(TextbookTheme.COLOR_RED_RULE.lightened(0.08), TextbookTheme.COLOR_INK_BORDER, 6, 6, 4),
		}
	if _hack_btn_inactive_styles.is_empty():
		_hack_btn_inactive_styles = {
			"normal": TextbookTheme.make_button_style(TextbookTheme.COLOR_PAPER_CREAM, TextbookTheme.COLOR_INK_BORDER, 6, 6, 4),
			"hover": TextbookTheme.make_button_style(TextbookTheme.COLOR_PAPER_HOVER, TextbookTheme.COLOR_INK_BORDER, 6, 6, 4),
			"pressed": TextbookTheme.make_button_style(TextbookTheme.COLOR_PAPER_PRESSED, TextbookTheme.COLOR_INK_BORDER, 6, 6, 4),
			"focus": TextbookTheme.make_button_style(TextbookTheme.COLOR_PAPER_HOVER, TextbookTheme.COLOR_RED_RULE, 6, 6, 4),
		}


func _refresh_formula_hack_ui() -> void:
	_ensure_formula_hack_style_cache()
	if _formula_hack_section != null:
		_formula_hack_section.visible = PhysicsLaws.formula_hack_enabled
		if _hack_section_style != null and _formula_hack_section.get_theme_stylebox("panel") != _hack_section_style:
			_formula_hack_section.add_theme_stylebox_override("panel", _hack_section_style)
			if _hack_header_label != null:
				TextbookTheme.style_label(_hack_header_label, 13, TextbookTheme.COLOR_RED_RULE)
	for spec: Dictionary in FORMULA_HACK_SPECS:
		var hkey: String = str(spec["key"])
		var htype: String = str(spec["type"])
		var btn: Button = _hack_buttons.get(hkey, null) as Button
		if btn == null:
			continue
		var is_active: bool = PhysicsLaws.is_var_struck(hkey) if htype == "strike" else PhysicsLaws.is_var_swapped(hkey)
		if _hack_btn_last_active.has(hkey) and bool(_hack_btn_last_active[hkey]) == is_active:
			continue
		_hack_btn_last_active[hkey] = is_active
		var style_map: Dictionary = _hack_btn_active_styles if is_active else _hack_btn_inactive_styles
		var txt_col: Color = TextbookTheme.COLOR_PAPER_CREAM if is_active else TextbookTheme.COLOR_INK_TEXT
		btn.add_theme_stylebox_override("normal", style_map["normal"] as StyleBox)
		btn.add_theme_stylebox_override("hover", style_map["hover"] as StyleBox)
		btn.add_theme_stylebox_override("pressed", style_map["pressed"] as StyleBox)
		btn.add_theme_stylebox_override("focus", style_map["focus"] as StyleBox)
		btn.add_theme_color_override("font_color", txt_col)
		btn.add_theme_color_override("font_hover_color", txt_col)
		btn.add_theme_color_override("font_pressed_color", txt_col)
		btn.add_theme_color_override("font_focus_color", txt_col)
		btn.add_theme_font_size_override("font_size", TextbookTheme.scaled_font(11))


func _resolve_chapter_title(chapter_id: String, fallback: String) -> String:
	var loc: Node = _get_localization()
	if loc != null and loc.has_method("get_language") and str(loc.call("get_language")) != "ru":
		var key: String = "%s.title" % chapter_id
		if loc.has_method("has_key") and bool(loc.call("has_key", key)):
			return str(loc.call("tr_key", key, fallback))
	return fallback


func _sync_large_font_from_save() -> void:
	var save_mgr: Node = _get_save_manager()
	if save_mgr != null and save_mgr.has_method("get_setting"):
		TextbookTheme.set_large_font(bool(save_mgr.call("get_setting", "large_font", false)))


func _tr(key: String, fallback: String) -> String:
	var loc: Node = _get_localization()
	if loc != null and loc.has_method("tr_key"):
		return str(loc.call("tr_key", key, fallback))
	return fallback


func _get_localization() -> Node:
	if not is_inside_tree() or get_tree() == null:
		return null
	return get_tree().root.get_node_or_null("Localization")


func _on_resized() -> void:
	if _updating_layout:
		return
	update_responsive_layout(_get_effective_layout_size())


func _on_top_bar_resized() -> void:
	if _updating_layout or not is_inside_tree():
		return
	var target_size: Vector2 = _last_layout_size if _last_layout_size.x > 1.0 else _get_effective_layout_size()
	update_responsive_layout(target_size)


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


func _play_slider_tick() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var audio_mgr: Node = _get_audio_manager()
	if audio_mgr != null and audio_mgr.has_method("play_sfx"):
		audio_mgr.call("play_sfx", "slider_tick")


func _resolve_gamepad_law_id() -> String:
	if not _selected_gamepad_law.is_empty() and PhysicsLaws.is_law_active(_selected_gamepad_law):
		return _selected_gamepad_law
	if not _highlighted_law.is_empty() and PhysicsLaws.is_law_active(_highlighted_law):
		return _highlighted_law
	if PhysicsLaws.active_laws.is_empty():
		return ""
	return str(PhysicsLaws.active_laws[0])


func _find_law_spec(law_id: String) -> Dictionary:
	if law_id.is_empty():
		return {}
	for spec: Dictionary in LAW_SPECS:
		if str(spec.get("name", "")) == law_id:
			return spec
	return {}


func _handle_gamepad_input(event: InputEvent) -> bool:
	if event == null or not event.is_pressed() or event.is_echo():
		return false
	if InputMap.has_action("gamepad_next_preset") and event.is_action_pressed("gamepad_next_preset"):
		return cycle_active_law_preset(1)
	if InputMap.has_action("gamepad_prev_preset") and event.is_action_pressed("gamepad_prev_preset"):
		return cycle_active_law_preset(-1)
	if InputMap.has_action("gamepad_action") and event.is_action_pressed("gamepad_action"):
		return not trigger_chapter_special_action().is_empty()
	if InputMap.has_action("gamepad_hint") and event.is_action_pressed("gamepad_hint"):
		toggle_hint()
		_play_ui_click()
		return true
	return false


func _process_gamepad_triggers(delta: float) -> void:
	if _trigger_nudge_cooldown > 0.0:
		_trigger_nudge_cooldown = maxf(0.0, _trigger_nudge_cooldown - delta)
	var pads: Array[int] = Input.get_connected_joypads()
	if pads.is_empty():
		return
	var net_trigger: float = 0.0
	for pad_id: int in pads:
		var rt: float = Input.get_joy_axis(pad_id, JOY_AXIS_TRIGGER_RIGHT)
		var lt: float = Input.get_joy_axis(pad_id, JOY_AXIS_TRIGGER_LEFT)
		if absf(rt - lt) > absf(net_trigger):
			net_trigger = rt - lt
	if absf(net_trigger) <= 0.25 or _trigger_nudge_cooldown > 0.0:
		return
	var law_id: String = _resolve_gamepad_law_id()
	var spec: Dictionary = _find_law_spec(law_id)
	if spec.is_empty():
		return
	var step_val: float = maxf(0.02, float(spec.get("step", 0.1)))
	nudge_law_value(law_id, signf(net_trigger) * step_val)
	_trigger_nudge_cooldown = 0.07


func _wire_mouse_focus_release(ctrl: Control) -> void:
	if ctrl == null:
		return
	var cb: Callable = _on_hud_control_gui_input.bind(ctrl)
	if not ctrl.gui_input.is_connected(cb):
		ctrl.gui_input.connect(cb)


func _on_hud_control_gui_input(event: InputEvent, ctrl: Control) -> void:
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if not mb.pressed and ctrl != null and is_instance_valid(ctrl) and ctrl.has_focus():
			# Must be deferred: releasing focus inside gui_input cancels BaseButton's
			# pending press (FOCUS_EXIT) so `pressed` would never fire.
			ctrl.call_deferred("release_focus")
