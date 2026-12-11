class_name PressureGate
extends Node3D

## 2.5D spring-scale pressure plate connected to a sliding wooden/brass barrier door.

signal gate_opened()
signal gate_closed()
signal plate_mass_changed(current_mass: float)

const PLATE_REST_Y: float = 0.14
const PLATE_DEPRESSED_Y: float = 0.09

@export var required_mass: float = 6.5
@export var latch_open: bool = true
@export var gate_offset: Vector3 = Vector3(2.2, 1.7, 0.0)
@export var gate_open_height: float = 3.6
@export var gate_size: Vector3 = Vector3(0.55, 3.4, 1.4)

var _is_open: bool = false
var _current_mass: float = 0.0
var _lamp_material: StandardMaterial3D = null

@onready var _scale_plate: MeshInstance3D = get_node_or_null("ScalePlate") as MeshInstance3D
@onready var _status_lamp: MeshInstance3D = get_node_or_null("StatusLamp") as MeshInstance3D
@onready var _plate_area: Area3D = get_node_or_null("PlateArea") as Area3D
@onready var _gate_door: StaticBody3D = get_node_or_null("GateDoor") as StaticBody3D
@onready var _door_mesh: MeshInstance3D = get_node_or_null("GateDoor/DoorMesh") as MeshInstance3D
@onready var _door_trim_top: MeshInstance3D = get_node_or_null("GateDoor/DoorTrimTop") as MeshInstance3D
@onready var _door_trim_bottom: MeshInstance3D = get_node_or_null("GateDoor/DoorTrimBottom") as MeshInstance3D
@onready var _door_collision: CollisionShape3D = get_node_or_null("GateDoor/CollisionShape3D") as CollisionShape3D


func _ready() -> void:
	_sync_gate_geometry()
	_ensure_unique_lamp_material()
	_update_lamp_visual()


func _physics_process(delta: float) -> void:
	var total_mass: float = _measure_plate_mass()
	if absf(total_mass - _current_mass) > 0.001:
		_current_mass = total_mass
		plate_mass_changed.emit(_current_mass)

	if not _is_open and _current_mass >= required_mass:
		_is_open = true
		_update_lamp_visual()
		_play_gate_open_sfx()
		gate_opened.emit()
	elif _is_open and not latch_open and _current_mass < required_mass:
		_is_open = false
		_update_lamp_visual()
		gate_closed.emit()

	var blend: float = minf(1.0, maxf(0.0, delta) * 8.0)
	if _scale_plate != null:
		var mass_ratio: float = clampf(_current_mass / maxf(0.1, required_mass), 0.0, 1.0)
		var target_plate_y: float = lerpf(PLATE_REST_Y, PLATE_DEPRESSED_Y, mass_ratio)
		_scale_plate.position.y = lerpf(_scale_plate.position.y, target_plate_y, minf(1.0, maxf(0.0, delta) * 12.0))

	if _gate_door != null:
		var target_door_y: float = (gate_offset.y + gate_open_height) if _is_open else gate_offset.y
		_gate_door.position.y = lerpf(_gate_door.position.y, target_door_y, blend)


## Returns true while the pressure gate is open.
func is_gate_open() -> bool:
	return _is_open


## Immediately resets the gate to its closed state and resting plate position.
func reset_gate() -> void:
	_is_open = false
	_current_mass = 0.0
	if _scale_plate != null:
		_scale_plate.position.y = PLATE_REST_Y
	if _gate_door != null:
		_gate_door.position = gate_offset
	_update_lamp_visual()


## Returns the total RigidBody3D mass currently resting on the scale plate.
func get_current_plate_mass() -> float:
	return _current_mass


func _measure_plate_mass() -> float:
	if _plate_area == null:
		return 0.0
	var total: float = 0.0
	for body: Node3D in _plate_area.get_overlapping_bodies():
		if is_instance_valid(body) and body is RigidBody3D:
			total += (body as RigidBody3D).mass
	return total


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
		_lamp_material.albedo_color = Color(0.45, 0.95, 0.42, 1.0)
		_lamp_material.emission = Color(0.40, 0.96, 0.46, 1.0)
		_lamp_material.emission_energy_multiplier = 0.95
	else:
		_lamp_material.albedo_color = Color(1.0, 0.30, 0.25, 1.0)
		_lamp_material.emission = Color(0.95, 0.20, 0.16, 1.0)
		_lamp_material.emission_energy_multiplier = 0.55


func _play_gate_open_sfx() -> void:
	if not is_inside_tree() or get_tree() == null:
		return
	var audio_mgr: Node = get_tree().root.get_node_or_null("AudioManager")
	if audio_mgr != null and audio_mgr.has_method("play_sfx"):
		audio_mgr.call("play_sfx", "checkpoint")
