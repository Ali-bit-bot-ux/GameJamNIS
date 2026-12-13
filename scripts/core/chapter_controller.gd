class_name ChapterController
extends Node3D

## Shared base controller for textbook chapters: wires physics laws, hero/goal/prop
## signals, smooth 2.5D camera tracking with trauma shake, timer/stars, and margin notes.

signal chapter_completed(chapter_id: String, elapsed_time: float, stars: int)
signal margin_note_changed(note_text: String)
signal out_of_bounds_notice()
signal camera_shake_requested(intensity: float)
signal red_pen_requested(localization_key: String)

const CAMERA_SMOOTH_SPEED: float = 6.5
const CAMERA_MIN_Y: float = 4.8
const CAMERA_MAX_Y: float = 6.2
const SHAKE_DECAY_RATE: float = 2.2
const SHAKE_MAX_OFFSET: float = 0.45
const STRONG_IMPACT_THRESHOLD: float = 16.0

@export var chapter_id: String = "chapter_1"
@export var chapter_title: String = ""
@export var margin_notes: PackedStringArray = PackedStringArray()
@export var note_thresholds_x: PackedFloat32Array = PackedFloat32Array()
@export var hints: PackedStringArray = PackedStringArray()
@export var hint_laws: PackedStringArray = PackedStringArray()
@export var star_time_3: float = 25.0
@export var star_time_2: float = 55.0
@export var par_time: float = 0.0
@export var camera_min_x: float = -8.5
@export var camera_max_x: float = 8.5
@export var camera_y_offset: float = 1.6
@export var camera_z: float = 18.6

const PANEL_ZOOM: float = 0.45
const PANEL_SHIFT: float = 0.35

var _hero: HeroBall = null
var _goal: GoalFlag = null
var _camera: Camera3D = null
var _checkpoints: Array[CheckpointPin] = []
var _blocks: Array[DestructibleBlock] = []
var _erasers: Array[BouncyEraser] = []
var _hazards: Array[HazardStrip] = []

var _elapsed_time: float = 0.0
var _completed: bool = false
var _active_note_index: int = -1
var _active_margin_note: String = ""
var _camera_base_pos: Vector3 = Vector3.ZERO
var _trauma: float = 0.0
var _hero_start_pos: Vector3 = Vector3.ZERO
var _vfx: VFXManager = null
var _last_magnetic_field: float = 0.0
var _law_switches_count: int = 0
var _hazard_deaths_count: int = 0
var _last_laws_snapshot: PackedFloat32Array = PackedFloat32Array()
var _last_switched_law_idx: int = -1
var _last_switch_ms: int = -1000
var _was_antigrav: bool = false
var _was_heavy_mass: bool = false
var _was_fast_chrono: bool = false
var _prev_hack_count: int = 0
var _fold_ctrl_ref: Node = null
var _ghost_ctrl_ref: Node = null
var _modal_blocking: bool = false
var _side_panel_fraction: float = 0.0


func _ready() -> void:
	DestructibleBlock.clear_all_debris()
	PhysicsLaws.reset_to_defaults()
	PhysicsLaws.configure_for_chapter(chapter_id)
	PhysicsLaws.apply_to_world(get_world_3d())
	_last_magnetic_field = PhysicsLaws.magnetic_field
	_last_laws_snapshot = _capture_laws_snapshot()
	_last_switched_law_idx = -1
	_last_switch_ms = -1000

	_vfx = VFXManager.new()
	_vfx.name = "VFXManager"
	add_child(_vfx)

	_discover_scene_nodes(self)
	StudioLighting.apply_to_scene(self, false)
	_wire_scene_signals()

	if not PhysicsLaws.laws_changed.is_connected(_on_laws_changed_audio):
		PhysicsLaws.laws_changed.connect(_on_laws_changed_audio)
	var loc: Node = _get_localization()
	if loc != null and loc.has_signal("language_changed"):
		if not loc.is_connected("language_changed", _on_language_changed):
			loc.connect("language_changed", _on_language_changed)

	_law_switches_count = 0
	_hazard_deaths_count = 0
	_last_laws_snapshot = _capture_laws_snapshot()
	_last_switched_law_idx = -1
	_last_switch_ms = -1000
	_reset_red_pen_law_states()

	if _hero != null:
		_hero_start_pos = Vector3(_hero.global_position.x, _hero.global_position.y, 0.0)
	if _camera != null:
		if _hero != null:
			var start_x: float = clampf(_hero.global_position.x, camera_min_x, camera_max_x)
			var start_y: float = clampf(_hero.global_position.y + camera_y_offset, CAMERA_MIN_Y, CAMERA_MAX_Y)
			_camera_base_pos = Vector3(start_x, start_y, camera_z)
			_camera.global_position = _camera_base_pos
		else:
			_camera_base_pos = _camera.global_position
		if DisplayServer.get_name() != "headless":
			_vfx.call_deferred("prewarm", Vector3(_camera_base_pos.x, _camera_base_pos.y, 0.0))

	_update_margin_note(true)


func _exit_tree() -> void:
	if PhysicsLaws.laws_changed.is_connected(_on_laws_changed_audio):
		PhysicsLaws.laws_changed.disconnect(_on_laws_changed_audio)
	var loc: Node = _get_localization()
	if loc != null and loc.has_signal("language_changed"):
		if loc.is_connected("language_changed", _on_language_changed):
			loc.disconnect("language_changed", _on_language_changed)
	_unwire_special_mechanics()


func _process(delta: float) -> void:
	if not _completed and not _is_timer_paused():
		_elapsed_time += delta

	_update_camera(delta)
	_update_margin_note(false)

	if not _modal_blocking:
		if InputMap.has_action("reset_laws") and Input.is_action_just_pressed("reset_laws"):
			PhysicsLaws.reset_to_defaults()
			PhysicsLaws.configure_for_chapter(chapter_id)
		if InputMap.has_action("restart_level") and Input.is_action_just_pressed("restart_level"):
			if get_tree() != null and get_tree().current_scene == self:
				restart_chapter()


## Virtual restart hook: reloads current scene when running standalone, or resets state in-place.
func restart_chapter() -> void:
	if is_inside_tree() and get_tree() != null and not scene_file_path.is_empty():
		if get_tree().current_scene == self:
			get_tree().reload_current_scene()
			return

	DestructibleBlock.clear_all_debris()
	PhysicsLaws.reset_to_defaults()
	PhysicsLaws.configure_for_chapter(chapter_id)
	PhysicsLaws.apply_to_world(get_world_3d())
	_last_magnetic_field = PhysicsLaws.magnetic_field
	_last_laws_snapshot = _capture_laws_snapshot()
	_last_switched_law_idx = -1
	_last_switch_ms = -1000

	_elapsed_time = 0.0
	_completed = false
	_trauma = 0.0
	_law_switches_count = 0
	_hazard_deaths_count = 0
	_last_laws_snapshot = _capture_laws_snapshot()
	_last_switched_law_idx = -1
	_last_switch_ms = -1000
	_reset_red_pen_law_states()
	if _goal != null:
		_goal.reached = false
	for cp: CheckpointPin in _checkpoints:
		if is_instance_valid(cp):
			cp.activated = false
	var ghost_ctrl: Node = find_child("TracingGhostController", true, false)
	if ghost_ctrl == null:
		ghost_ctrl = _find_node_by_method(self, "clear_ghost")
	if ghost_ctrl != null and is_instance_valid(ghost_ctrl) and ghost_ctrl.has_method("clear_ghost"):
		ghost_ctrl.call("clear_ghost")
	var fold_ctrl: Node = find_child("PaperFoldController", true, false)
	if fold_ctrl == null:
		fold_ctrl = _find_node_by_method(self, "set_folded")
	if fold_ctrl != null and is_instance_valid(fold_ctrl) and fold_ctrl.has_method("set_folded"):
		fold_ctrl.call("set_folded", false, true)
	var pen_ctrl: Node = find_child("TeacherRedPen", true, false)
	if pen_ctrl == null:
		pen_ctrl = _find_node_by_method(self, "reset_pen")
	if pen_ctrl != null and is_instance_valid(pen_ctrl) and pen_ctrl.has_method("reset_pen"):
		pen_ctrl.call("reset_pen")
	if _hero != null:
		_hero.set_checkpoint(_hero_start_pos)
		_hero.respawn_at_checkpoint()
	_update_margin_note(true)


## Sets whether an overlay modal (e.g. ResultsModal) blocks chapter-level hotkeys.
func set_modal_blocking(blocked: bool) -> void:
	_modal_blocking = blocked


## Returns true while chapter-level hotkeys are blocked by an open modal.
func is_modal_blocking() -> bool:
	return _modal_blocking


func _find_node_by_method(root: Node, method_name: String) -> Node:
	for child: Node in root.get_children():
		if child.has_method(method_name):
			return child
		var nested: Node = _find_node_by_method(child, method_name)
		if nested != null:
			return nested
	return null


## Returns the discovered HeroBall instance in this chapter.
func get_hero() -> HeroBall:
	return _hero


## Returns the discovered GoalFlag instance in this chapter.
func get_goal() -> GoalFlag:
	return _goal


## Returns the discovered Camera3D instance in this chapter.
func get_camera() -> Camera3D:
	return _camera


## Returns the VFXManager child managing CPUParticles3D bursts for this chapter.
func get_vfx_manager() -> VFXManager:
	return _vfx


## Connects audio and VFX signals on dynamically spawned entities (e.g. from SandboxController).
func wire_dynamic_entity(node: Node) -> void:
	if node == null:
		return
	if node is DestructibleBlock:
		var block: DestructibleBlock = node as DestructibleBlock
		if not block.shattered.is_connected(_on_block_shattered):
			block.shattered.connect(_on_block_shattered)
	elif node is BouncyEraser:
		var eraser: BouncyEraser = node as BouncyEraser
		if not eraser.bounced.is_connected(_on_eraser_bounced):
			eraser.bounced.connect(_on_eraser_bounced)
	elif node is CheckpointPin:
		var cp: CheckpointPin = node as CheckpointPin
		if not cp.checkpoint_reached.is_connected(_on_checkpoint_reached):
			cp.checkpoint_reached.connect(_on_checkpoint_reached)
	elif node is HazardStrip:
		var hazard: HazardStrip = node as HazardStrip
		if not hazard.hazard_touched.is_connected(_on_hazard_touched):
			hazard.hazard_touched.connect(_on_hazard_touched)
	for child: Node in node.get_children():
		wire_dynamic_entity(child)


## Returns elapsed gameplay time in seconds for the current attempt.
func get_elapsed_time() -> float:
	return _elapsed_time


## Returns the currently active contextual margin note text.
func get_active_margin_note() -> String:
	return _active_margin_note


## Returns the contextual hint {"text": ..., "law": ...} for the current active zone.
func get_active_hint() -> Dictionary:
	var idx: int = _active_note_index if _active_note_index >= 0 else 0
	var text: String = ""
	if not hints.is_empty():
		var text_idx: int = clampi(idx, 0, hints.size() - 1)
		text = hints[text_idx]
		var loc: Node = _get_localization()
		if loc != null and loc.has_method("get_language") and str(loc.call("get_language")) != "ru":
			var key: String = "%s.hint_%d" % [chapter_id, text_idx]
			if loc.has_method("has_key") and bool(loc.call("has_key", key)):
				text = str(loc.call("tr_key", key, text))
	var law: String = ""
	if not hint_laws.is_empty():
		var law_idx: int = clampi(idx, 0, hint_laws.size() - 1)
		law = hint_laws[law_idx]
	return {
		"text": text,
		"law": law,
	}


## Adds camera shake trauma in [0.0, 1.0].
func add_camera_shake(amount: float) -> void:
	if amount <= 0.0 or is_nan(amount):
		return
	_trauma = clampf(_trauma + amount, 0.0, 1.0)


## Returns true once the chapter GoalFlag has been reached.
func is_completed() -> bool:
	return _completed


## Returns the number of active physics law changes during the current attempt.
func get_law_switches() -> int:
	return _law_switches_count


## Returns the number of hazard/out-of-bounds resets during the current attempt.
func get_hazard_deaths() -> int:
	return _hazard_deaths_count


## Returns true when the current attempt has zero hazard/out-of-bounds resets.
func is_flawless_run() -> bool:
	return _hazard_deaths_count == 0


## Returns the Time Trial par time in seconds for this chapter.
func get_par_time() -> float:
	return par_time if par_time > 0.0 else star_time_3


## Virtual hook allowing subclasses (e.g. sandbox) to pause the chapter timer.
func _is_timer_paused() -> bool:
	return false


func _discover_scene_nodes(node: Node) -> void:
	if _hero == null and node is HeroBall:
		_hero = node as HeroBall
	if _goal == null and node is GoalFlag:
		_goal = node as GoalFlag
	if _camera == null and node is Camera3D:
		_camera = node as Camera3D
	if node is DirectionalLight3D:
		var dir_light: DirectionalLight3D = node as DirectionalLight3D
		dir_light.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
		dir_light.directional_shadow_max_distance = 45.0
	if node is CheckpointPin:
		_checkpoints.append(node as CheckpointPin)
	if node is DestructibleBlock:
		_blocks.append(node as DestructibleBlock)
	if node is BouncyEraser:
		_erasers.append(node as BouncyEraser)
	if node is HazardStrip:
		_hazards.append(node as HazardStrip)

	for child: Node in node.get_children():
		_discover_scene_nodes(child)


func _wire_scene_signals() -> void:
	if _goal != null and not _goal.goal_reached.is_connected(_on_goal_reached):
		_goal.goal_reached.connect(_on_goal_reached)

	if _hero != null:
		if not _hero.out_of_bounds_triggered.is_connected(_on_hero_out_of_bounds):
			_hero.out_of_bounds_triggered.connect(_on_hero_out_of_bounds)
		if not _hero.impacted.is_connected(_on_hero_impacted):
			_hero.impacted.connect(_on_hero_impacted)
		if not _hero.jumped.is_connected(_on_hero_jumped):
			_hero.jumped.connect(_on_hero_jumped)

	for block: DestructibleBlock in _blocks:
		if not block.shattered.is_connected(_on_block_shattered):
			block.shattered.connect(_on_block_shattered)

	for eraser: BouncyEraser in _erasers:
		if not eraser.bounced.is_connected(_on_eraser_bounced):
			eraser.bounced.connect(_on_eraser_bounced)

	for cp: CheckpointPin in _checkpoints:
		if not cp.checkpoint_reached.is_connected(_on_checkpoint_reached):
			cp.checkpoint_reached.connect(_on_checkpoint_reached)

	for hazard: HazardStrip in _hazards:
		if not hazard.hazard_touched.is_connected(_on_hazard_touched):
			hazard.hazard_touched.connect(_on_hazard_touched)

	_wire_special_mechanics()


func _update_camera(delta: float) -> void:
	if _camera == null:
		return

	if _hero != null:
		var target_x: float = clampf(_hero.global_position.x, camera_min_x, camera_max_x)
		var target_y: float = clampf(_hero.global_position.y + camera_y_offset, CAMERA_MIN_Y, CAMERA_MAX_Y)
		var target_pos: Vector3 = Vector3(target_x, target_y, camera_z)
		var blend: float = 1.0 - exp(-CAMERA_SMOOTH_SPEED * maxf(0.0, delta))
		_camera_base_pos = _camera_base_pos.lerp(target_pos, blend)

	_trauma = maxf(0.0, _trauma - maxf(0.0, delta) * SHAKE_DECAY_RATE)
	var shake_offset: Vector3 = Vector3.ZERO
	if _trauma > 0.001:
		var mag: float = _trauma * _trauma * SHAKE_MAX_OFFSET
		shake_offset = Vector3(
			randf_range(-mag, mag),
			randf_range(-mag, mag),
			0.0
		)

	# An open formula panel covers the right side: zoom out a little and shift the view.
	var zoom: float = 1.0 + _side_panel_fraction * PANEL_ZOOM
	var framed_pos := Vector3(_camera_base_pos.x, _camera_base_pos.y, _camera_base_pos.z * zoom)
	_camera.global_position = framed_pos + shake_offset
	_camera.h_offset = _side_panel_fraction * PANEL_SHIFT * _visible_width(framed_pos.z)


## Share of the screen width covered by the HUD side panel, in [0.0, 0.4].
func set_side_panel_fraction(fraction: float) -> void:
	_side_panel_fraction = clampf(fraction, 0.0, 0.4) if is_finite(fraction) else 0.0


func _visible_width(distance: float) -> float:
	var view: Vector2 = get_viewport().get_visible_rect().size
	var aspect: float = view.x / view.y if view.y > 1.0 else 16.0 / 9.0
	return 2.0 * distance * tan(deg_to_rad(_camera.fov) * 0.5) * aspect


func _update_margin_note(force_emit: bool) -> void:
	if margin_notes.is_empty():
		return

	var hero_x: float = _hero.global_position.x if _hero != null else -1000.0
	var next_index: int = 0
	for threshold: float in note_thresholds_x:
		if hero_x >= threshold:
			next_index += 1
	next_index = clampi(next_index, 0, margin_notes.size() - 1)

	if force_emit or next_index != _active_note_index:
		_active_note_index = next_index
		_active_margin_note = _resolve_localized_note(next_index)
		margin_note_changed.emit(_active_margin_note)


func _resolve_localized_note(idx: int) -> String:
	var fallback: String = margin_notes[idx] if idx >= 0 and idx < margin_notes.size() else ""
	var loc: Node = _get_localization()
	if loc != null and loc.has_method("get_language") and str(loc.call("get_language")) != "ru":
		var key: String = "%s.note_%d" % [chapter_id, idx]
		if loc.has_method("has_key") and bool(loc.call("has_key", key)):
			return str(loc.call("tr_key", key, fallback))
	return fallback


func _on_language_changed(_lang: String) -> void:
	_update_margin_note(true)


func _compute_stars(elapsed: float) -> int:
	if elapsed <= star_time_3:
		return 3
	if elapsed <= star_time_2:
		return 2
	return 1


func _on_goal_reached() -> void:
	if _completed:
		return
	_completed = true
	var audio_mgr: Node = _get_audio_manager()
	if audio_mgr != null and audio_mgr.has_method("play_sfx"):
		audio_mgr.call("play_sfx", "victory")
	if _vfx != null and is_instance_valid(_vfx):
		var goal_pos: Vector3 = _goal.global_position if _goal != null else (_hero.global_position if _hero != null else Vector3.ZERO)
		_vfx.spawn_victory_confetti(goal_pos + Vector3(0.0, 0.8, 0.0))
	var stars: int = _compute_stars(_elapsed_time)
	chapter_completed.emit(chapter_id, _elapsed_time, stars)


func _on_block_shattered(pos: Vector3, impulse: float) -> void:
	var audio_mgr: Node = _get_audio_manager()
	if audio_mgr != null and audio_mgr.has_method("play_shatter"):
		audio_mgr.call("play_shatter", impulse)
	if _vfx != null and is_instance_valid(_vfx):
		_vfx.spawn_shatter_burst(pos, impulse)
	var intensity: float = minf(0.65, maxf(0.0, impulse) * 0.015)
	add_camera_shake(intensity)
	camera_shake_requested.emit(intensity)


func _on_hero_out_of_bounds(_pos: Vector3) -> void:
	if not _completed:
		_hazard_deaths_count += 1
	var audio_mgr: Node = _get_audio_manager()
	if audio_mgr != null and audio_mgr.has_method("play_sfx"):
		audio_mgr.call("play_sfx", "out_of_bounds")
	out_of_bounds_notice.emit()
	red_pen_requested.emit("pen.fall_oob")


func _on_hero_impacted(strength: float, pos: Vector3) -> void:
	var audio_mgr: Node = _get_audio_manager()
	if audio_mgr != null and audio_mgr.has_method("play_impact"):
		audio_mgr.call("play_impact", strength)
	if _vfx != null and is_instance_valid(_vfx) and strength >= 4.0:
		_vfx.spawn_dust_puff(pos, clampf(strength * 0.06, 0.65, 1.5))
	if strength > STRONG_IMPACT_THRESHOLD:
		var intensity: float = clampf((strength - STRONG_IMPACT_THRESHOLD) * 0.018, 0.08, 0.35)
		add_camera_shake(intensity)
		camera_shake_requested.emit(intensity)


func _on_hero_jumped() -> void:
	var audio_mgr: Node = _get_audio_manager()
	if audio_mgr != null and audio_mgr.has_method("play_sfx"):
		audio_mgr.call("play_sfx", "jump", -3.0, randf_range(0.96, 1.06))
	if _vfx != null and is_instance_valid(_vfx) and _hero != null:
		_vfx.spawn_dust_puff(_hero.global_position + Vector3(0.0, -0.35, 0.0), 0.75)


func _on_eraser_bounced(strength: float, pos: Vector3) -> void:
	var audio_mgr: Node = _get_audio_manager()
	if audio_mgr != null and audio_mgr.has_method("play_bounce"):
		audio_mgr.call("play_bounce", PhysicsLaws.get_effective_elasticity())
	if _vfx != null and is_instance_valid(_vfx):
		_vfx.spawn_bounce_burst(pos, strength)


func _on_checkpoint_reached(pos: Vector3) -> void:
	var audio_mgr: Node = _get_audio_manager()
	if audio_mgr != null and audio_mgr.has_method("play_sfx"):
		audio_mgr.call("play_sfx", "checkpoint")
	if _vfx != null and is_instance_valid(_vfx):
		_vfx.spawn_checkpoint_sparkle(pos)


func _on_hazard_touched(pos: Vector3) -> void:
	# HazardStrip already emits hero.out_of_bounds_triggered; avoid double-counting deaths here.
	if _vfx != null and is_instance_valid(_vfx):
		_vfx.spawn_dust_puff(pos, 0.95)


func _on_laws_changed_audio() -> void:
	if not _completed and not _is_timer_paused():
		_record_law_switch_gesture()
	var next_b: float = PhysicsLaws.magnetic_field
	if absf(next_b - _last_magnetic_field) >= 0.04:
		_last_magnetic_field = next_b
		if absf(next_b) >= PhysicsLaws.MAGNETIC_EPSILON:
			var audio_mgr: Node = _get_audio_manager()
			if audio_mgr != null and audio_mgr.has_method("play_magnet"):
				audio_mgr.call("play_magnet", next_b)
	_evaluate_law_triggers()


func _reset_red_pen_law_states() -> void:
	_was_antigrav = PhysicsLaws.gravity < -0.5
	_was_heavy_mass = PhysicsLaws.hero_mass >= 8.0
	_was_fast_chrono = PhysicsLaws.time_scale >= 1.5
	_prev_hack_count = PhysicsLaws.struck_vars.size() + PhysicsLaws.swapped_vars.size()


func _evaluate_law_triggers() -> void:
	var is_antigrav: bool = PhysicsLaws.gravity < -0.5
	if is_antigrav and not _was_antigrav:
		_unlock_save_achievement("gravity_tamer")
		red_pen_requested.emit("pen.antigrav")
	_was_antigrav = is_antigrav

	var is_heavy: bool = PhysicsLaws.hero_mass >= 8.0
	if is_heavy and not _was_heavy_mass:
		red_pen_requested.emit("pen.heavy_mass")
	_was_heavy_mass = is_heavy

	var is_fast: bool = PhysicsLaws.time_scale >= 1.5
	if is_fast and not _was_fast_chrono:
		red_pen_requested.emit("pen.fast_chrono")
	_was_fast_chrono = is_fast

	var hack_count: int = PhysicsLaws.struck_vars.size() + PhysicsLaws.swapped_vars.size()
	if PhysicsLaws.formula_hack_enabled and hack_count > _prev_hack_count:
		_unlock_save_achievement("formula_hacker")
		red_pen_requested.emit("pen.formula_hack")
	_prev_hack_count = hack_count


func _wire_special_mechanics() -> void:
	_unwire_special_mechanics()
	_fold_ctrl_ref = _find_node_by_method(self, "is_folded")
	if _fold_ctrl_ref != null and _fold_ctrl_ref.has_signal("fold_state_changed"):
		if not _fold_ctrl_ref.is_connected("fold_state_changed", _on_fold_state_triggered):
			_fold_ctrl_ref.connect("fold_state_changed", _on_fold_state_triggered)

	_ghost_ctrl_ref = _find_node_by_method(self, "toggle_ghost")
	if _ghost_ctrl_ref != null and _ghost_ctrl_ref.has_signal("playback_started"):
		if not _ghost_ctrl_ref.is_connected("playback_started", _on_ghost_playback_triggered):
			_ghost_ctrl_ref.connect("playback_started", _on_ghost_playback_triggered)


func _unwire_special_mechanics() -> void:
	if _fold_ctrl_ref != null and is_instance_valid(_fold_ctrl_ref):
		if _fold_ctrl_ref.is_connected("fold_state_changed", _on_fold_state_triggered):
			_fold_ctrl_ref.disconnect("fold_state_changed", _on_fold_state_triggered)
	_fold_ctrl_ref = null
	if _ghost_ctrl_ref != null and is_instance_valid(_ghost_ctrl_ref):
		if _ghost_ctrl_ref.is_connected("playback_started", _on_ghost_playback_triggered):
			_ghost_ctrl_ref.disconnect("playback_started", _on_ghost_playback_triggered)
	_ghost_ctrl_ref = null


func _on_fold_state_triggered(folded: bool) -> void:
	if folded:
		_unlock_save_achievement("origami_master")
		red_pen_requested.emit("pen.paper_fold")


func _on_ghost_playback_triggered() -> void:
	_unlock_save_achievement("ghost_duo")
	red_pen_requested.emit("pen.ghost_play")


func _unlock_save_achievement(ach_id: String) -> void:
	if not is_inside_tree() or get_tree() == null:
		return
	var save_mgr: Node = get_tree().root.get_node_or_null("SaveManager")
	if save_mgr != null and save_mgr.has_method("unlock_achievement"):
		save_mgr.call("unlock_achievement", ach_id)


func _get_audio_manager() -> Node:
	if not is_inside_tree() or get_tree() == null:
		return null
	return get_tree().root.get_node_or_null("AudioManager")


func _get_localization() -> Node:
	if not is_inside_tree() or get_tree() == null:
		return null
	return get_tree().root.get_node_or_null("Localization")


func _capture_laws_snapshot() -> PackedFloat32Array:
	return PackedFloat32Array([
		PhysicsLaws.gravity,
		PhysicsLaws.elasticity,
		PhysicsLaws.friction,
		PhysicsLaws.hero_mass,
		PhysicsLaws.magnetic_field,
		PhysicsLaws.fluid_density,
		PhysicsLaws.mirror_angle,
		PhysicsLaws.wind_power,
		PhysicsLaws.time_scale,
	])


func _record_law_switch_gesture() -> void:
	var current: PackedFloat32Array = _capture_laws_snapshot()
	if _last_laws_snapshot.size() != current.size():
		_last_laws_snapshot = current
		_law_switches_count += 1
		_last_switched_law_idx = -1
		_last_switch_ms = Time.get_ticks_msec()
		return

	var changed_count: int = 0
	var single_idx: int = -1
	for i: int in range(current.size()):
		if absf(current[i] - _last_laws_snapshot[i]) > 0.0001:
			changed_count += 1
			single_idx = i
	_last_laws_snapshot = current

	if changed_count == 0:
		return

	var now_ms: int = Time.get_ticks_msec()
	# Debounce continuous slider drag updates on the same single law inside 350 ms.
	if changed_count == 1 and single_idx == _last_switched_law_idx and (now_ms - _last_switch_ms) < 350:
		_last_switch_ms = now_ms
		return

	_law_switches_count += 1
	_last_switched_law_idx = single_idx if changed_count == 1 else -1
	_last_switch_ms = now_ms
