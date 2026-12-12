class_name ThermalVent
extends Area3D

## 2.5D aerodynamic wind/thermal vent applying PhysicsLaws.compute_wind_force and
## velocity damping to RigidBody3D bodies inside its stream.

const GUST_INTERVAL_SEC: float = 0.55

@export var flow_direction: Vector2 = Vector2(0.0, 1.0)
@export var vent_area: float = 1.25
@export var wind_drag: float = 1.6

var _tracked_bodies: Array[RigidBody3D] = []
var _stream_material: StandardMaterial3D = null
var _gust_timer: float = 0.0
var _rng := RandomNumberGenerator.new()

@onready var _stream_mesh: MeshInstance3D = get_node_or_null("StreamMesh") as MeshInstance3D
@onready var _collision_shape: CollisionShape3D = get_node_or_null("CollisionShape3D") as CollisionShape3D


func _ready() -> void:
	_rng.seed = int(abs(global_position.x * 131.0 + global_position.y * 57.0)) + 17
	monitoring = true
	_ensure_unique_stream_material()
	_update_stream_visual()

	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)
	if not body_exited.is_connected(_on_body_exited):
		body_exited.connect(_on_body_exited)
	if not PhysicsLaws.laws_changed.is_connected(_on_laws_changed):
		PhysicsLaws.laws_changed.connect(_on_laws_changed)


func _exit_tree() -> void:
	if PhysicsLaws.laws_changed.is_connected(_on_laws_changed):
		PhysicsLaws.laws_changed.disconnect(_on_laws_changed)
	for body: RigidBody3D in _tracked_bodies:
		if is_instance_valid(body):
			_clear_hero_wind(body)
	_tracked_bodies.clear()


func _process(delta: float) -> void:
	var w_power: float = PhysicsLaws.wind_power
	if _stream_material != null and absf(w_power) > 0.05:
		var dir_y: float = flow_direction.y if absf(flow_direction.y) > 0.05 else 1.0
		_stream_material.uv1_offset.y -= signf(w_power * dir_y) * clampf(absf(w_power) / 12.0, 0.3, 1.8) * delta

	if DisplayServer.get_name() == "headless":
		return
	if absf(w_power) < 2.0:
		_gust_timer = 0.0
		return

	_gust_timer += delta
	if _gust_timer >= GUST_INTERVAL_SEC:
		_gust_timer = 0.0
		_spawn_ambient_wind_gust(w_power)


func _physics_process(_delta: float) -> void:
	_sync_overlapping_bodies()
	var wind_force: Vector3 = PhysicsLaws.compute_wind_force(vent_area, flow_direction)
	var has_wind: bool = wind_force.length_squared() > 0.0001
	var dir_n: Vector2 = flow_direction.normalized() if flow_direction.length_squared() > 0.0001 else Vector2(0.0, 1.0)
	var perp_n := Vector2(-dir_n.y, dir_n.x)

	for body: RigidBody3D in _tracked_bodies:
		if not is_instance_valid(body):
			continue
		if has_wind:
			body.sleeping = false
			body.apply_central_force(wind_force)
			var vel_2d := Vector2(body.linear_velocity.x, body.linear_velocity.y)
			var along_speed: float = vel_2d.dot(dir_n)
			var perp_speed: float = vel_2d.dot(perp_n)
			var damp_2d: Vector2 = -dir_n * (along_speed * wind_drag * 0.45) - perp_n * (perp_speed * wind_drag)
			body.apply_central_force(Vector3(damp_2d.x, damp_2d.y, 0.0))

		if body is HeroBall:
			(body as HeroBall).current_wind_force = wind_force


func _on_body_entered(body: Node3D) -> void:
	if body is RigidBody3D:
		var rb: RigidBody3D = body as RigidBody3D
		if not _tracked_bodies.has(rb):
			_tracked_bodies.append(rb)
		rb.sleeping = false


func _on_body_exited(body: Node3D) -> void:
	if body is RigidBody3D:
		var rb: RigidBody3D = body as RigidBody3D
		_tracked_bodies.erase(rb)
		_clear_hero_wind(rb)


func _on_laws_changed() -> void:
	_update_stream_visual()
	for body: RigidBody3D in _tracked_bodies:
		if is_instance_valid(body):
			body.sleeping = false


func _sync_overlapping_bodies() -> void:
	var overlapping: Array[Node3D] = get_overlapping_bodies()
	var active: Array[RigidBody3D] = []
	for node: Node3D in overlapping:
		if is_instance_valid(node) and node is RigidBody3D:
			active.append(node as RigidBody3D)

	for prev: RigidBody3D in _tracked_bodies:
		if is_instance_valid(prev) and not active.has(prev):
			_clear_hero_wind(prev)

	_tracked_bodies = active


func _clear_hero_wind(body: RigidBody3D) -> void:
	if body is HeroBall:
		(body as HeroBall).current_wind_force = Vector3.ZERO


func _ensure_unique_stream_material() -> void:
	if _stream_mesh == null:
		return
	var mat: Material = _stream_mesh.get_surface_override_material(0)
	if mat is StandardMaterial3D:
		_stream_material = (mat as StandardMaterial3D).duplicate() as StandardMaterial3D
		_stream_mesh.set_surface_override_material(0, _stream_material)


func _update_stream_visual() -> void:
	if _stream_material == null:
		return
	var w_power: float = PhysicsLaws.wind_power
	var mag_norm: float = clampf(absf(w_power) / PhysicsLaws.MAX_WIND_POWER, 0.0, 1.0)
	if absf(w_power) <= 0.05:
		_stream_material.albedo_color = Color(0.64, 0.78, 0.74, 0.06)
	elif w_power > 0.0:
		var alpha_up: float = lerpf(0.16, 0.56, mag_norm)
		_stream_material.albedo_color = Color(0.55, 0.88, 0.72, alpha_up).lerp(Color(0.38, 0.94, 0.62, alpha_up), mag_norm * 0.6)
	else:
		var alpha_dn: float = lerpf(0.16, 0.56, mag_norm)
		_stream_material.albedo_color = Color(0.45, 0.76, 0.92, alpha_dn).lerp(Color(0.28, 0.58, 0.96, alpha_dn), mag_norm * 0.6)


func _spawn_ambient_wind_gust(w_power: float) -> void:
	var vfx_mgr: Node = _find_vfx_manager()
	if vfx_mgr == null or not vfx_mgr.has_method("spawn_wind_gust"):
		return
	var half_w: float = 1.0
	var half_h: float = 2.0
	if _collision_shape != null and _collision_shape.shape is BoxShape3D:
		var box: BoxShape3D = _collision_shape.shape as BoxShape3D
		half_w = box.size.x * 0.38
		half_h = box.size.y * 0.35
	var dir_n: Vector2 = flow_direction.normalized() if flow_direction.length_squared() > 0.0001 else Vector2(0.0, 1.0)
	var effective_dir: Vector2 = dir_n * signf(w_power)
	var spawn_pos: Vector3 = global_position + Vector3(
		_rng.randf_range(-half_w, half_w),
		_rng.randf_range(-half_h, half_h) * 0.5 - effective_dir.y * half_h * 0.35,
		0.0
	)
	vfx_mgr.call("spawn_wind_gust", spawn_pos, effective_dir)


func _find_vfx_manager() -> Node:
	var node: Node = get_parent()
	while node != null:
		if node.has_method("get_vfx_manager"):
			var vfx: Variant = node.call("get_vfx_manager")
			if vfx is Node and is_instance_valid(vfx):
				return vfx as Node
		node = node.get_parent()
	return null
