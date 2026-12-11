class_name TimedGate
extends Node3D

## 2.5D periodic clockwork gate whose cycle speed scales with PhysicsLaws.time_scale.

signal gate_state_changed(opened: bool)

@export var cycle_period: float = 3.2
@export var open_duration: float = 0.6
@export var phase_offset: float = 0.0
@export var gate_offset: Vector3 = Vector3(1.6, 1.7, 0.0)
@export var gate_open_height: float = 3.6
@export var gate_size: Vector3 = Vector3(0.55, 3.4, 1.4)

var _cycle_time: float = 0.0
var _is_open: bool = false
var _lamp_material: StandardMaterial3D = null

@onready var _clock_hand: MeshInstance3D = get_node_or_null("ClockHand") as MeshInstance3D
@onready var _status_lamp: MeshInstance3D = get_node_or_null("StatusLamp") as MeshInstance3D
@onready var _gate_door: StaticBody3D = get_node_or_null("GateDoor") as StaticBody3D
@onready var _door_mesh: MeshInstance3D = get_node_or_null("GateDoor/DoorMesh") as MeshInstance3D
@onready var _door_trim_top: MeshInstance3D = get_node_or_null("GateDoor/DoorTrimTop") as MeshInstance3D
@onready var _door_trim_bottom: MeshInstance3D = get_node_or_null("GateDoor/DoorTrimBottom") as MeshInstance3D
@onready var _door_collision: CollisionShape3D = get_node_or_null("GateDoor/CollisionShape3D") as CollisionShape3D


func _ready() -> void:
	_sync_gate_geometry()
	_ensure_unique_lamp_material()
	reset_gate()


func _physics_process(delta: float) -> void:
	var safe_period: float = maxf(0.1, cycle_period)
	var safe_open: float = clampf(open_duration, 0.0, safe_period)
	var ts: float = clampf(PhysicsLaws.time_scale, PhysicsLaws.MIN_TIME_SCALE, PhysicsLaws.MAX_TIME_SCALE)

	_cycle_time += maxf(0.0, delta) * ts
	var pos_in_cycle: float = fposmod(_cycle_time + phase_offset, safe_period)
	var should_open: bool = pos_in_cycle < safe_open

	if should_open != _is_open:
		_is_open = should_open
		_update_lamp_visual()
		if _is_open:
			_play_gate_open_sfx()
		gate_state_changed.emit(_is_open)

	_update_clock_hand(pos_in_cycle / safe_period)

	if _gate_door != null:
		var blend: float = minf(1.0, maxf(0.0, delta) * (10.0 * maxf(0.5, ts)))
		var target_door_y: float = (gate_offset.y + gate_open_height) if _is_open else gate_offset.y
		_gate_door.position.y = lerpf(_gate_door.position.y, target_door_y, blend)


## Returns true while the timed gate is in its open phase.
func is_gate_open() -> bool:
	return _is_open


## Returns normalized cycle progress in [0.0, 1.0).
func get_cycle_progress() -> float:
	var safe_period: float = maxf(0.1, cycle_period)
	var pos_in_cycle: float = fposmod(_cycle_time + phase_offset, safe_period)
	return pos_in_cycle / safe_period


## Resets the cycle timer and snaps the door and hand to initial phase state.
func reset_gate() -> void:
	_cycle_time = 0.0
	var safe_period: float = maxf(0.1, cycle_period)
	var safe_open: float = clampf(open_duration, 0.0, safe_period)
	var pos_in_cycle: float = fposmod(phase_offset, safe_period)
	_is_open = pos_in_cycle < safe_open
	if _gate_door != null:
		_gate_door.position = Vector3(
			gate_offset.x,
			(gate_offset.y + gate_open_height) if _is_open else gate_offset.y,
			gate_offset.z
		)
	_update_clock_hand(pos_in_cycle / safe_period)
	_update_lamp_visual()


func _update_clock_hand(progress: float) -> void:
	if _clock_hand != null:
		_clock_hand.rotation.z = -TAU * progress


func _sync_gate_geometry() -> void:
	if _gate_door != null:
		_gate_door.position = gate_offset

	if _door_mesh != null and _door_mesh.mesh is BoxMesh:
		var box_mesh: BoxMesh = (_door_mesh.mesh as BoxMesh).duplicate() as BoxMesh
		box_mesh.size = gate_size
		_door_mesh.mesh = box_mesh

	if _door_collision != null and _door_collision.shape is BoxShape3D:
		var box_shape: BoxShape3D = (_door_collision.shape as BoxShape3D).duplicate() as BoxShape3D
		box_shape.size = gate_size
		_door_collision.shape = box_shape

	var trim_size := Vector3(gate_size.x + 0.06, 0.14, gate_size.z + 0.06)
	var half_h: float = maxf(0.14, gate_size.y * 0.5 - 0.07)
	for trim: MeshInstance3D in [_door_trim_top, _door_trim_bottom]:
		if trim != null and trim.mesh is BoxMesh:
			var tm: BoxMesh = (trim.mesh as BoxMesh).duplicate() as BoxMesh
			tm.size = trim_size
			trim.mesh = tm
	if _door_trim_top != null:
		_door_trim_top.position = Vector3(0.0, half_h, 0.0)
	if _door_trim_bottom != null:
		_door_trim_bottom.position = Vector3(0.0, -half_h, 0.0)


func _ensure_unique_lamp_material() -> void:
	if _status_lamp == null:
		return
	var mat: Material = _status_lamp.get_surface_override_material(0)
	if mat is StandardMaterial3D:
		_lamp_material = (mat as StandardMaterial3D).duplicate() as StandardMaterial3D
		_status_lamp.set_surface_override_material(0, _lamp_material)


func _update_lamp_visual() -> void:
	if _lamp_material == null:
		return
	_lamp_material.emission_enabled = true
	if _is_open:
		_lamp_material.albedo_color = Color(0.42, 0.96, 0.44, 1.0)
		_lamp_material.emission = Color(0.36, 0.98, 0.46, 1.0)
		_lamp_material.emission_energy_multiplier = 1.15
	else:
		_lamp_material.albedo_color = Color(1.0, 0.28, 0.24, 1.0)
		_lamp_material.emission = Color(0.95, 0.18, 0.16, 1.0)
		_lamp_material.emission_energy_multiplier = 0.6


func _play_gate_open_sfx() -> void:
	if not is_inside_tree() or get_tree() == null:
		return
	var audio_mgr: Node = get_tree().root.get_node_or_null("AudioManager")
	if audio_mgr != null and audio_mgr.has_method("play_sfx"):
		audio_mgr.call("play_sfx", "checkpoint")
