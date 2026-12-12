class_name LaserEmitter
extends StaticBody3D

## 2.5D ruby laser emitter tracing reflections off OpticMirror nodes onto PhotoSensorGate sensors.

const LASER_MAT_PATH: String = "res://resources/materials/mat_laser_ruby.tres"
const RAY_COLLISION_MASK: int = 13 # 1 (World) | 4 (DynamicProps) | 8 (Destructible); ignores Hero (Layer 2)
const SPARK_COOLDOWN_SEC: float = 0.40
const OpticMirrorScript := preload("res://scripts/entities/optic_mirror.gd")
const PhotoSensorGateScript := preload("res://scripts/entities/photo_sensor_gate.gd")

@export var max_bounces: int = 6
@export var max_ray_distance: float = 48.0
@export var beam_direction: Vector2 = Vector2(1.0, 0.0)
@export var enabled: bool = true
@export var beam_thickness: float = 0.06

var _beam_points: PackedVector3Array = PackedVector3Array()
var _beam_segments: Array[MeshInstance3D] = []
var _shared_beam_mesh: BoxMesh = null
var _laser_material: Material = null
var _last_spark_sec: float = -999.0
var _cached_vfx_manager: Node = null
var _vfx_lookup_done: bool = false

@onready var _beam_container: Node3D = get_node_or_null("BeamContainer") as Node3D


func _ready() -> void:
	if ResourceLoader.exists(LASER_MAT_PATH):
		_laser_material = load(LASER_MAT_PATH) as Material


func _physics_process(_delta: float) -> void:
	_trace_beam()
	_sync_beam_meshes()


## Returns the latest traced beam polyline points in world space.
func get_beam_points() -> PackedVector3Array:
	return _beam_points.duplicate()


func _trace_beam() -> void:
	if not enabled or not is_inside_tree():
		_beam_points = PackedVector3Array()
		return

	var world: World3D = get_world_3d()
	if world == null:
		_beam_points = PackedVector3Array()
		return
	var space_state: PhysicsDirectSpaceState3D = world.direct_space_state
	if space_state == null:
		_beam_points = PackedVector3Array()
		return

	var start_pos: Vector3 = _beam_container.global_position if _beam_container != null else global_position
	start_pos.z = 0.0

	var dir_2d: Vector2 = beam_direction.normalized() if beam_direction.length_squared() > 0.0001 else Vector2.RIGHT
	var points := PackedVector3Array([start_pos])
	var spark_positions: Array[Vector3] = []
	var remaining_dist: float = maxf(0.1, max_ray_distance)
	var exclude_rids: Array[RID] = [get_rid()]

	for _bounce: int in range(maxi(0, max_bounces) + 1):
		if remaining_dist <= 0.01:
			break
		var ray_to: Vector3 = start_pos + Vector3(dir_2d.x, dir_2d.y, 0.0) * remaining_dist
		var query := PhysicsRayQueryParameters3D.create(start_pos, ray_to, RAY_COLLISION_MASK, exclude_rids)
		var hit: Dictionary = space_state.intersect_ray(query)
		if hit.is_empty():
			points.append(ray_to)
			break

		var hit_pos: Vector3 = hit.get("position", ray_to)
		hit_pos.z = 0.0
		points.append(hit_pos)
		remaining_dist -= start_pos.distance_to(hit_pos)

		var collider: Object = hit.get("collider", null)
		if collider is Node:
			var col_node: Node = collider as Node
			if col_node.is_in_group("optic_mirror"):
				var mirror: OpticMirrorScript = _resolve_optic_mirror(col_node)
				if mirror != null:
					var mirror_normal: Vector2 = mirror.get_mirror_normal_2d()
					# Only reflect when striking the front reflective face; wooden backing absorbs the beam.
					if dir_2d.dot(mirror_normal) >= -0.001:
						break
					var reflected: Vector2 = PhysicsLaws.compute_reflected_ray(dir_2d, mirror_normal)
					if reflected.length_squared() < 0.0001:
						break
					spark_positions.append(hit_pos)
					var hit_normal_3d: Vector3 = hit.get("normal", Vector3(-dir_2d.x, -dir_2d.y, 0.0))
					var hit_normal_2d := Vector2(hit_normal_3d.x, hit_normal_3d.y)
					if hit_normal_2d.length_squared() > 0.0001:
						hit_normal_2d = hit_normal_2d.normalized()
					else:
						hit_normal_2d = -dir_2d
					start_pos = hit_pos + Vector3(hit_normal_2d.x, hit_normal_2d.y, 0.0) * 0.03
					dir_2d = reflected
					exclude_rids = [get_rid()]
					if hit.has("rid"):
						exclude_rids.append(hit["rid"] as RID)
					continue
			elif col_node.is_in_group("photo_sensor"):
				var gate: PhotoSensorGateScript = _resolve_photo_sensor_gate(col_node)
				if gate != null:
					gate.register_laser_hit()
				spark_positions.append(hit_pos)
				break

		break

	_beam_points = points
	if not spark_positions.is_empty():
		_emit_laser_sparks(spark_positions)


func _emit_laser_sparks(positions: Array[Vector3]) -> void:
	var now_sec: float = float(Time.get_ticks_msec()) * 0.001
	if now_sec - _last_spark_sec < SPARK_COOLDOWN_SEC:
		return
	var vfx_mgr: Node = _find_vfx_manager()
	if vfx_mgr == null or not vfx_mgr.has_method("spawn_laser_spark"):
		return
	_last_spark_sec = now_sec
	for pos: Vector3 in positions:
		vfx_mgr.call("spawn_laser_spark", pos)


func _find_vfx_manager() -> Node:
	if _vfx_lookup_done:
		return _cached_vfx_manager if (_cached_vfx_manager != null and is_instance_valid(_cached_vfx_manager)) else null
	_vfx_lookup_done = true
	var node: Node = get_parent()
	while node != null:
		if node.has_method("get_vfx_manager"):
			var vfx: Variant = node.call("get_vfx_manager")
			if vfx is Node and is_instance_valid(vfx):
				_cached_vfx_manager = vfx as Node
				return _cached_vfx_manager
		node = node.get_parent()
	return null


func _resolve_optic_mirror(col_node: Node) -> OpticMirrorScript:
	if col_node.has_meta("optic_mirror"):
		var meta_val: Variant = col_node.get_meta("optic_mirror")
		if meta_val is OpticMirrorScript:
			return meta_val as OpticMirrorScript
	var parent: Node = col_node.get_parent()
	while parent != null:
		if parent is OpticMirrorScript:
			return parent as OpticMirrorScript
		parent = parent.get_parent()
	return null


func _resolve_photo_sensor_gate(col_node: Node) -> PhotoSensorGateScript:
	if col_node.has_meta("photo_sensor_gate"):
		var meta_val: Variant = col_node.get_meta("photo_sensor_gate")
		if meta_val is PhotoSensorGateScript:
			return meta_val as PhotoSensorGateScript
	var parent: Node = col_node.get_parent()
	while parent != null:
		if parent is PhotoSensorGateScript:
			return parent as PhotoSensorGateScript
		parent = parent.get_parent()
	return null


func _sync_beam_meshes() -> void:
	if _beam_container == null:
		return

	if _shared_beam_mesh == null:
		_shared_beam_mesh = BoxMesh.new()
		_shared_beam_mesh.size = Vector3(1.0, beam_thickness, beam_thickness)

	var seg_count: int = maxi(0, _beam_points.size() - 1)
	while _beam_segments.size() < seg_count:
		var seg := MeshInstance3D.new()
		seg.name = "BeamSeg_%d" % _beam_segments.size()
		seg.mesh = _shared_beam_mesh
		seg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if _laser_material != null:
			seg.material_override = _laser_material
		_beam_container.add_child(seg)
		_beam_segments.append(seg)

	for i: int in range(_beam_segments.size()):
		var seg: MeshInstance3D = _beam_segments[i]
		if i >= seg_count:
			seg.visible = false
			continue
		var lp0: Vector3 = _beam_container.to_local(_beam_points[i])
		var lp1: Vector3 = _beam_container.to_local(_beam_points[i + 1])
		var delta: Vector3 = lp1 - lp0
		var seg_len: float = delta.length()
		if seg_len < 0.002:
			seg.visible = false
			continue
		seg.visible = true
		seg.position = (lp0 + lp1) * 0.5
		seg.rotation = Vector3(0.0, 0.0, atan2(delta.y, delta.x))
		seg.scale = Vector3(seg_len, 1.0, 1.0)
