class_name PhotoSensorGate
extends Node3D

## 2.5D optical sensor gate that slides open while struck by a LaserEmitter beam.

signal gate_state_changed(opened: bool)

const HIT_HOLD_DURATION: float = 0.15

@export var latch_open: bool = false
@export var gate_offset: Vector3 = Vector3(2.2, 1.7, 0.0)
@export var gate_open_height: float = 3.6
@export var gate_size: Vector3 = Vector3(0.55, 3.4, 1.4)

var _is_open: bool = false
var _hit_timer: float = 0.0
var _lamp_material: StandardMaterial3D = null

@onready var _sensor_lens: StaticBody3D = get_node_or_null("SensorLens") as StaticBody3D
@onready var _status_lamp: MeshInstance3D = get_node_or_null("StatusLamp") as MeshInstance3D
@onready var _gate_door: StaticBody3D = get_node_or_null("GateDoor") as StaticBody3D
@onready var _door_mesh: MeshInstance3D = get_node_or_null("GateDoor/DoorMesh") as MeshInstance3D
@onready var _door_trim_top: MeshInstance3D = get_node_or_null("GateDoor/DoorTrimTop") as MeshInstance3D
@onready var _door_trim_bottom: MeshInstance3D = get_node_or_null("GateDoor/DoorTrimBottom") as MeshInstance3D
@onready var _door_collision: CollisionShape3D = get_node_or_null("GateDoor/CollisionShape3D") as CollisionShape3D


func _ready() -> void:
	if _sensor_lens != null:
		_sensor_lens.add_to_group("photo_sensor")
		_sensor_lens.set_meta("photo_sensor_gate", self)
	_sync_gate_geometry()
	_ensure_unique_lamp_material()
	_update_lamp_visual()


func _physics_process(delta: float) -> void:
	if _hit_timer > 0.0:
		_hit_timer = maxf(0.0, _hit_timer - delta)

	if _is_open and not latch_open and _hit_timer <= 0.0:
		_is_open = false
		_update_lamp_visual()
		gate_state_changed.emit(false)

	if _gate_door != null:
		var blend: float = minf(1.0, maxf(0.0, delta) * 8.0)
		var target_door_y: float = (gate_offset.y + gate_open_height) if _is_open else gate_offset.y
		_gate_door.position.y = lerpf(_gate_door.position.y, target_door_y, blend)


## Called each physics frame by LaserEmitter when its beam hits SensorLens.
func register_laser_hit() -> void:
	_hit_timer = HIT_HOLD_DURATION
	if not _is_open:
		_is_open = true
		_update_lamp_visual()
		_play_gate_open_sfx()
		gate_state_changed.emit(true)


## Returns true while the optical gate is open.
func is_gate_open() -> bool:
	return _is_open


## Immediately closes and resets the gate door to its initial offset.
func reset_gate() -> void:
	_is_open = false
	_hit_timer = 0.0
	if _gate_door != null:
		_gate_door.position = gate_offset
	_update_lamp_visual()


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
