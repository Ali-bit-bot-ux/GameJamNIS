class_name ChapterController
extends Node3D

## Shared base controller for textbook chapters: wires physics laws, hero/goal/prop
## signals, smooth 2.5D camera tracking with trauma shake, timer/stars, and margin notes.

signal chapter_completed(chapter_id: String, elapsed_time: float, stars: int)
signal margin_note_changed(note_text: String)
signal out_of_bounds_notice()
signal camera_shake_requested(intensity: float)

const CAMERA_SMOOTH_SPEED: float = 6.5
const CAMERA_MIN_Y: float = 3.4
const CAMERA_MAX_Y: float = 9.5
const SHAKE_DECAY_RATE: float = 2.2
const SHAKE_MAX_OFFSET: float = 0.45
const STRONG_IMPACT_THRESHOLD: float = 16.0

@export var chapter_id: String = "chapter_1"
@export var chapter_title: String = ""
@export var margin_notes: PackedStringArray = PackedStringArray()
@export var note_thresholds_x: PackedFloat32Array = PackedFloat32Array()
@export var star_time_3: float = 25.0
@export var star_time_2: float = 55.0
@export var camera_min_x: float = -11.5
@export var camera_max_x: float = 11.5
@export var camera_y_offset: float = 3.6
@export var camera_z: float = 15.5

var _hero: HeroBall = null
var _goal: GoalFlag = null
var _camera: Camera3D = null
var _checkpoints: Array[CheckpointPin] = []
var _blocks: Array[DestructibleBlock] = []
var _erasers: Array[BouncyEraser] = []

var _elapsed_time: float = 0.0
var _completed: bool = false
var _active_note_index: int = -1
var _active_margin_note: String = ""
var _camera_base_pos: Vector3 = Vector3.ZERO
var _trauma: float = 0.0
var _hero_start_pos: Vector3 = Vector3.ZERO


func _ready() -> void:
	DestructibleBlock.clear_all_debris()
	PhysicsLaws.reset_to_defaults()
	PhysicsLaws.configure_for_chapter(chapter_id)
	PhysicsLaws.apply_to_world(get_world_3d())

	_discover_scene_nodes(self)
	_wire_scene_signals()

	if _camera != null:
		_camera_base_pos = _camera.global_position
	if _hero != null:
		_hero_start_pos = Vector3(_hero.global_position.x, _hero.global_position.y, 0.0)

	_update_margin_note(true)


func _process(delta: float) -> void:
	if not _completed and not _is_timer_paused():
		_elapsed_time += delta

	_update_camera(delta)
	_update_margin_note(false)

	if InputMap.has_action("reset_laws") and Input.is_action_just_pressed("reset_laws"):
		PhysicsLaws.reset_to_defaults()
	if InputMap.has_action("restart_level") and Input.is_action_just_pressed("restart_level"):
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

	_elapsed_time = 0.0
	_completed = false
	_trauma = 0.0
	if _goal != null:
		_goal.reached = false
	for cp: CheckpointPin in _checkpoints:
		if is_instance_valid(cp):
			cp.activated = false
	if _hero != null:
		_hero.set_checkpoint(_hero_start_pos)
		_hero.respawn_at_checkpoint()
	_update_margin_note(true)


## Returns the discovered HeroBall instance in this chapter.
func get_hero() -> HeroBall:
	return _hero


## Returns the discovered GoalFlag instance in this chapter.
func get_goal() -> GoalFlag:
	return _goal


## Returns the discovered Camera3D instance in this chapter.
func get_camera() -> Camera3D:
	return _camera


## Returns elapsed gameplay time in seconds for the current attempt.
func get_elapsed_time() -> float:
	return _elapsed_time


## Returns the currently active contextual margin note text.
func get_active_margin_note() -> String:
	return _active_margin_note


## Adds camera shake trauma in [0.0, 1.0].
func add_camera_shake(amount: float) -> void:
	if amount <= 0.0 or is_nan(amount):
		return
	_trauma = clampf(_trauma + amount, 0.0, 1.0)


## Returns true once the chapter GoalFlag has been reached.
func is_completed() -> bool:
	return _completed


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
	if node is CheckpointPin:
		_checkpoints.append(node as CheckpointPin)
	if node is DestructibleBlock:
		_blocks.append(node as DestructibleBlock)
	if node is BouncyEraser:
		_erasers.append(node as BouncyEraser)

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

	for block: DestructibleBlock in _blocks:
		if not block.shattered.is_connected(_on_block_shattered):
			block.shattered.connect(_on_block_shattered)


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

	_camera.global_position = _camera_base_pos + shake_offset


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
		_active_margin_note = margin_notes[next_index]
		margin_note_changed.emit(_active_margin_note)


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
	var stars: int = _compute_stars(_elapsed_time)
	chapter_completed.emit(chapter_id, _elapsed_time, stars)


func _on_block_shattered(_pos: Vector3, impulse: float) -> void:
	var intensity: float = minf(0.65, maxf(0.0, impulse) * 0.015)
	add_camera_shake(intensity)
	camera_shake_requested.emit(intensity)


func _on_hero_out_of_bounds(_pos: Vector3) -> void:
	out_of_bounds_notice.emit()


func _on_hero_impacted(strength: float, _pos: Vector3) -> void:
	if strength > STRONG_IMPACT_THRESHOLD:
		var intensity: float = clampf((strength - STRONG_IMPACT_THRESHOLD) * 0.018, 0.08, 0.35)
		add_camera_shake(intensity)
		camera_shake_requested.emit(intensity)
