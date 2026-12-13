class_name TracingGhostController
extends Node3D

## 2.5D Tracing Ghost ("Калька-Призрак") recorder & kinematic playback controller ([T]).
## Records HeroBall's XY trajectory, Z rotation, and mass, then spawns a translucent
## GhostBall carrying the recorded mass onto PressureGates while the real HeroBall
## can change mass and pass through.

signal recording_started()
signal recording_stopped(sample_count: int)
signal playback_started()
signal playback_stopped()
signal ghost_cleared()

enum State {
	IDLE,
	RECORDING,
	PLAYING,
}

const MIN_SAMPLE_INTERVAL: float = 0.01
const MIN_EFFECTIVE_DURATION: float = 0.05

const GHOST_BALL_SCENE_PATH: String = "res://scenes/prefabs/ghost_ball.tscn"

@export var max_duration: float = 10.0
@export var sample_interval: float = 0.05
@export var loop_playback: bool = true
@export var ghost_scene: PackedScene = null
@export var hero_path: NodePath = NodePath("../HeroBall")

var _state: State = State.IDLE
var _samples: Array[Dictionary] = []
var _record_time: float = 0.0
var _sample_accum: float = 0.0
var _playback_time: float = 0.0
var _recorded_duration: float = 0.0
var _recorded_mass: float = PhysicsLaws.DEFAULT_HERO_MASS

var _hero: Node3D = null
var _ghost_node: RigidBody3D = null


func _exit_tree() -> void:
	_despawn_ghost(true)


func _physics_process(delta: float) -> void:
	if _state == State.RECORDING:
		if _hero == null or not is_instance_valid(_hero):
			stop_recording_and_play(true)
			return
		var step_dt: float = maxf(0.0, delta)
		_record_time += step_dt
		_sample_accum += step_dt
		if _record_time >= max_duration:
			_record_time = max_duration
			stop_recording_and_play(true)
			return
		var interval: float = maxf(MIN_SAMPLE_INTERVAL, sample_interval)
		while _sample_accum >= interval:
			_sample_accum -= interval
			_append_sample(_record_time)
	elif _state == State.PLAYING:
		if _ghost_node == null or not is_instance_valid(_ghost_node) or _samples.is_empty():
			clear_ghost()
			return
		var step_dt: float = maxf(0.0, delta)
		_playback_time += step_dt
		var effective_dur: float = maxf(MIN_EFFECTIVE_DURATION, _recorded_duration)
		if _playback_time >= effective_dur:
			if loop_playback:
				_playback_time = fposmod(_playback_time, effective_dur)
			else:
				_playback_time = effective_dur
				_apply_sample_at(_playback_time)
				_state = State.IDLE
				playback_stopped.emit()
				return
		_apply_sample_at(_playback_time)


## Returns true while recording HeroBall samples.
func is_recording() -> bool:
	return _state == State.RECORDING


## Returns true while GhostBall is actively replaying the recorded path.
func is_playing() -> bool:
	return _state == State.PLAYING


## Returns true when at least one recorded sample is buffered.
func has_recording() -> bool:
	return not _samples.is_empty()


## Returns the number of captured trajectory samples.
func get_sample_count() -> int:
	return _samples.size()


## Returns total recorded duration in seconds.
func get_recorded_duration() -> float:
	return _recorded_duration


## Returns the active GhostBall RigidBody3D instance, or null if none is spawned.
func get_ghost_node() -> RigidBody3D:
	if _ghost_node != null and is_instance_valid(_ghost_node):
		return _ghost_node
	return null


## Returns the mass captured for the recorded ghost trajectory.
func get_recorded_mass() -> float:
	return _recorded_mass


## Clears any prior ghost/recording and begins sampling HeroBall's transform and mass.
func start_recording() -> bool:
	var hero: Node3D = _resolve_hero()
	if hero == null or not is_instance_valid(hero):
		return false

	var was_playing: bool = (_state == State.PLAYING)
	_despawn_ghost()
	_samples.clear()
	_record_time = 0.0
	_sample_accum = 0.0
	_playback_time = 0.0
	_recorded_duration = 0.0

	if was_playing:
		playback_stopped.emit()

	_hero = hero
	var start_mass: float = _read_hero_mass(_hero)
	_recorded_mass = start_mass
	_samples.append({
		"time": 0.0,
		"pos": _hero.global_position,
		"rot": _hero.global_rotation,
		"mass": start_mass,
	})
	_state = State.RECORDING
	_play_feedback(_hero.global_position, 0.85)
	recording_started.emit()
	return true


## Finishes recording, preserves the recorded mass, and optionally spawns & replays GhostBall.
func stop_recording_and_play(auto_play: bool = true) -> bool:
	if _state != State.RECORDING:
		return false

	if _hero != null and is_instance_valid(_hero):
		var last_time: float = float(_samples[-1]["time"]) if not _samples.is_empty() else -1.0
		if _samples.is_empty() or _record_time > last_time + 0.0001:
			_append_sample(_record_time)
		else:
			var end_mass: float = _read_hero_mass(_hero)
			_recorded_mass = maxf(_recorded_mass, end_mass)
			_samples[-1] = {
				"time": _record_time,
				"pos": _hero.global_position,
				"rot": _hero.global_rotation,
				"mass": end_mass,
			}

	_recorded_duration = maxf(0.0, _record_time)
	_state = State.IDLE
	recording_stopped.emit(_samples.size())

	if auto_play:
		return _start_playback()
	if _hero != null and is_instance_valid(_hero):
		_play_feedback(_hero.global_position, 0.65)
	return true


## Removes the spawned GhostBall, clears buffered samples, and resets state to IDLE.
func clear_ghost() -> void:
	var was_playing: bool = (_state == State.PLAYING)
	var had_anything: bool = was_playing or (_state == State.RECORDING) or not _samples.is_empty() or (_ghost_node != null and is_instance_valid(_ghost_node))
	_despawn_ghost()
	_samples.clear()
	_record_time = 0.0
	_sample_accum = 0.0
	_playback_time = 0.0
	_recorded_duration = 0.0
	_recorded_mass = PhysicsLaws.DEFAULT_HERO_MASS
	_state = State.IDLE
	if was_playing:
		playback_stopped.emit()
	if had_anything:
		ghost_cleared.emit()


## Cycles Tracing Ghost states: IDLE -> RECORDING -> PLAYING -> IDLE (cleared).
func toggle_ghost() -> String:
	if _state == State.RECORDING:
		stop_recording_and_play(true)
		return "playing"
	if _state == State.PLAYING:
		clear_ghost()
		return "cleared"
	if has_recording():
		if _start_playback():
			return "playing"
	if start_recording():
		return "recording"
	return "idle"


func _start_playback() -> bool:
	if _samples.is_empty():
		return false
	if not _spawn_ghost():
		return false
	_playback_time = 0.0
	_state = State.PLAYING
	_apply_sample_at(0.0)
	_play_feedback(_ghost_node.global_position, 1.0)
	playback_started.emit()
	return true


func _append_sample(t_sec: float) -> void:
	if _hero == null or not is_instance_valid(_hero):
		return
	var m: float = _read_hero_mass(_hero)
	_recorded_mass = maxf(_recorded_mass, m)
	_samples.append({
		"time": t_sec,
		"pos": _hero.global_position,
		"rot": _hero.global_rotation,
		"mass": m,
	})


func _read_hero_mass(hero: Node3D) -> float:
	if hero is RigidBody3D:
		return maxf(0.1, (hero as RigidBody3D).mass)
	return PhysicsLaws.get_effective_hero_mass()


func _spawn_ghost() -> bool:
	_despawn_ghost()
	if ghost_scene == null and ResourceLoader.exists(GHOST_BALL_SCENE_PATH):
		ghost_scene = load(GHOST_BALL_SCENE_PATH) as PackedScene
	if ghost_scene == null:
		return false
	var raw: Node = ghost_scene.instantiate()
	var rb: RigidBody3D = raw as RigidBody3D
	if rb == null:
		if raw != null:
			raw.queue_free()
		return false

	rb.name = "GhostBall"
	rb.freeze = true
	rb.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	rb.gravity_scale = 0.0
	rb.axis_lock_linear_z = true
	rb.axis_lock_angular_x = true
	rb.axis_lock_angular_y = true
	rb.mass = maxf(0.1, _recorded_mass)

	var host: Node = get_parent() if get_parent() != null else self
	host.add_child(rb)
	_ghost_node = rb

	var hero: Node3D = _resolve_hero()
	if hero != null and is_instance_valid(hero):
		_ghost_node.add_collision_exception_with(hero)
		if hero is PhysicsBody3D:
			(hero as PhysicsBody3D).add_collision_exception_with(_ghost_node)

	return true


func _despawn_ghost(from_exit_tree: bool = false) -> void:
	if _ghost_node != null and is_instance_valid(_ghost_node):
		if _hero != null and is_instance_valid(_hero) and _hero is PhysicsBody3D:
			(_hero as PhysicsBody3D).remove_collision_exception_with(_ghost_node)
		_ghost_node.collision_layer = 0
		_ghost_node.collision_mask = 0
		var col: CollisionShape3D = _ghost_node.get_node_or_null("CollisionShape3D") as CollisionShape3D
		if col != null:
			col.disabled = true
		if not from_exit_tree and _ghost_node.get_parent() != null:
			_ghost_node.get_parent().remove_child(_ghost_node)
		_ghost_node.queue_free()
	_ghost_node = null


func _apply_sample_at(t_sec: float) -> void:
	if _ghost_node == null or not is_instance_valid(_ghost_node) or _samples.is_empty():
		return

	var count: int = _samples.size()
	var s0: Dictionary = _samples[0]
	var s1: Dictionary = _samples[count - 1]
	var alpha: float = 0.0

	if count == 1 or t_sec <= float(_samples[0]["time"]):
		s0 = _samples[0]
		s1 = _samples[0]
		alpha = 0.0
	elif t_sec >= float(_samples[count - 1]["time"]):
		s0 = _samples[count - 1]
		s1 = _samples[count - 1]
		alpha = 0.0
	else:
		for i: int in range(count - 1):
			var cur: Dictionary = _samples[i]
			var nxt: Dictionary = _samples[i + 1]
			var t0: float = float(cur["time"])
			var t1: float = float(nxt["time"])
			if t_sec >= t0 and t_sec <= t1:
				s0 = cur
				s1 = nxt
				var span: float = t1 - t0
				alpha = clampf((t_sec - t0) / span, 0.0, 1.0) if span > 0.00001 else 0.0
				break

	var p0: Vector3 = s0["pos"]
	var p1: Vector3 = s1["pos"]
	var interp_pos: Vector3 = p0.lerp(p1, alpha)

	var r0: Vector3 = s0["rot"]
	var r1: Vector3 = s1["rot"]
	var q0 := Quaternion.from_euler(r0)
	var q1 := Quaternion.from_euler(r1)
	var interp_rot: Vector3 = q0.slerp(q1, alpha).get_euler()

	var m0: float = float(s0.get("mass", _recorded_mass))
	var m1: float = float(s1.get("mass", _recorded_mass))
	var interp_mass: float = lerpf(m0, m1, alpha)

	_ghost_node.mass = maxf(0.1, interp_mass)
	_ghost_node.global_position = Vector3(interp_pos.x, interp_pos.y, 0.0)
	_ghost_node.global_rotation = interp_rot
	if _ghost_node.is_inside_tree() and _ghost_node.get_rid().is_valid():
		PhysicsServer3D.body_set_state(
			_ghost_node.get_rid(),
			PhysicsServer3D.BODY_STATE_TRANSFORM,
			_ghost_node.global_transform
		)


func _resolve_hero() -> Node3D:
	if _hero != null and is_instance_valid(_hero):
		return _hero
	if not hero_path.is_empty():
		var direct: Node3D = get_node_or_null(hero_path) as Node3D
		if direct != null and is_instance_valid(direct):
			_hero = direct
			return _hero

	var parent_node: Node = get_parent()
	while parent_node != null:
		if parent_node.has_method("get_hero"):
			var ch_hero: Variant = parent_node.call("get_hero")
			if ch_hero is Node3D and is_instance_valid(ch_hero):
				_hero = ch_hero as Node3D
				return _hero
		var local_hero: Node3D = _find_group_node_in_subtree(parent_node, "hero")
		if local_hero != null:
			_hero = local_hero
			return _hero
		parent_node = parent_node.get_parent()

	if is_inside_tree() and get_tree() != null:
		_hero = get_tree().get_first_node_in_group("hero") as Node3D
		return _hero
	return null


func _find_group_node_in_subtree(root: Node, group_name: String) -> Node3D:
	if root is Node3D and root.is_in_group(group_name):
		return root as Node3D
	for child: Node in root.get_children():
		var found: Node3D = _find_group_node_in_subtree(child, group_name)
		if found != null:
			return found
	return null


func _play_feedback(world_pos: Vector3, scale_factor: float) -> void:
	if not is_inside_tree() or get_tree() == null:
		return
	if DisplayServer.get_name() == "headless":
		return
	var audio_mgr: Node = get_tree().root.get_node_or_null("AudioManager")
	if audio_mgr != null and audio_mgr.has_method("play_sfx"):
		audio_mgr.call("play_sfx", "paper_fold")
	var vfx_mgr: Node = _find_vfx_manager()
	if vfx_mgr != null and vfx_mgr.has_method("spawn_dust_puff"):
		vfx_mgr.call("spawn_dust_puff", world_pos, scale_factor)


func _find_vfx_manager() -> Node:
	var node: Node = get_parent()
	while node != null:
		if node.has_method("get_vfx_manager"):
			var vfx: Variant = node.call("get_vfx_manager")
			if vfx is Node and is_instance_valid(vfx):
				return vfx as Node
		node = node.get_parent()
	return null
