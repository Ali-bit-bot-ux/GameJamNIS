class_name FluidTank
extends Area3D

## 2.5D Archimedes fluid tank applying buoyancy force and fluid drag to submerged RigidBody3D bodies.

const HERO_DEFAULT_RADIUS: float = 0.45
const SPLASH_COOLDOWN_SEC: float = 0.35

@export var hero_buoyancy_volume: float = 1.8
@export var default_body_volume: float = 1.2
@export var fluid_drag: float = 2.6

var _tracked_bodies: Array[RigidBody3D] = []
var _water_material: StandardMaterial3D = null
var _last_splash_sec: float = -999.0

@onready var _water_mesh: MeshInstance3D = get_node_or_null("WaterMesh") as MeshInstance3D
@onready var _collision_shape: CollisionShape3D = get_node_or_null("CollisionShape3D") as CollisionShape3D


func _ready() -> void:
	monitoring = true
	_ensure_unique_water_material()
	_update_water_visual()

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
			_clear_hero_buoyancy(body)
	_tracked_bodies.clear()


func _physics_process(_delta: float) -> void:
	_sync_overlapping_bodies()
	var tank_bounds: Vector2 = _get_tank_vertical_bounds()
	var tank_bottom: float = tank_bounds.x
	var tank_top: float = tank_bounds.y

	for body: RigidBody3D in _tracked_bodies:
		if not is_instance_valid(body):
			continue
		var submerged: float = _compute_submerged_fraction(body, tank_bottom, tank_top)
		if submerged <= 0.0:
			_clear_hero_buoyancy(body)
			continue

		var volume: float = _get_body_volume(body)
		var buoyancy: Vector3 = PhysicsLaws.compute_buoyancy_force(volume, submerged)
		if buoyancy.length_squared() > 0.0001:
			body.sleeping = false
		body.apply_central_force(buoyancy)

		var vel_xy := Vector3(body.linear_velocity.x, body.linear_velocity.y, 0.0)
		var drag_force: Vector3 = -vel_xy * (fluid_drag * submerged)
		body.apply_central_force(drag_force)

		if body is HeroBall:
			(body as HeroBall).current_buoyancy_force = buoyancy


func _on_body_entered(body: Node3D) -> void:
	if body is RigidBody3D:
		var rb: RigidBody3D = body as RigidBody3D
		var newly_entered: bool = not _tracked_bodies.has(rb)
		if newly_entered:
			_tracked_bodies.append(rb)
		rb.sleeping = false
		if newly_entered and (rb is HeroBall or rb is BuoyantRaft):
			_trigger_water_splash(rb.global_position)


func _on_body_exited(body: Node3D) -> void:
	if body is RigidBody3D:
		var rb: RigidBody3D = body as RigidBody3D
		_tracked_bodies.erase(rb)
		_clear_hero_buoyancy(rb)


func _on_laws_changed() -> void:
	_update_water_visual()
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
			_clear_hero_buoyancy(prev)

	_tracked_bodies = active


func _clear_hero_buoyancy(body: RigidBody3D) -> void:
	if body is HeroBall:
		(body as HeroBall).current_buoyancy_force = Vector3.ZERO


func _trigger_water_splash(world_pos: Vector3) -> void:
	var now_sec: float = float(Time.get_ticks_msec()) * 0.001
	if now_sec - _last_splash_sec < SPLASH_COOLDOWN_SEC:
		return
	_last_splash_sec = now_sec

	var vfx_mgr: Node = _find_vfx_manager()
	if vfx_mgr != null and vfx_mgr.has_method("spawn_water_splash"):
		vfx_mgr.call("spawn_water_splash", world_pos)

	if is_inside_tree() and get_tree() != null:
		var audio_mgr: Node = get_tree().root.get_node_or_null("AudioManager")
		if audio_mgr != null and audio_mgr.has_method("play_sfx"):
			audio_mgr.call("play_sfx", "water_splash")


func _find_vfx_manager() -> Node:
	var node: Node = get_parent()
	while node != null:
		if node.has_method("get_vfx_manager"):
			var vfx: Variant = node.call("get_vfx_manager")
			if vfx is Node and is_instance_valid(vfx):
				return vfx as Node
		node = node.get_parent()
	return null


func _get_tank_vertical_bounds() -> Vector2:
	if _collision_shape != null and _collision_shape.shape is BoxShape3D:
		var box: BoxShape3D = _collision_shape.shape as BoxShape3D
		var scale_y: float = _collision_shape.global_transform.basis.y.length()
		var half_h: float = box.size.y * 0.5 * scale_y
		var center_y: float = _collision_shape.global_position.y
		return Vector2(center_y - half_h, center_y + half_h)
	return Vector2(global_position.y - 2.0, global_position.y + 2.0)


func _compute_submerged_fraction(body: RigidBody3D, tank_bottom: float, tank_top: float) -> float:
	var half_h: float = _get_body_half_height(body)
	var center_y: float = body.global_position.y
	var body_bottom: float = center_y - half_h
	var body_top: float = center_y + half_h
	var overlap_bottom: float = maxf(tank_bottom, body_bottom)
	var overlap_top: float = minf(tank_top, body_top)
	var overlap_h: float = maxf(0.0, overlap_top - overlap_bottom)
	return clampf(overlap_h / maxf(0.05, half_h * 2.0), 0.0, 1.0)


func _get_body_half_height(body: RigidBody3D) -> float:
	if body is HeroBall:
		return HERO_DEFAULT_RADIUS
	var col: CollisionShape3D = body.get_node_or_null("CollisionShape3D") as CollisionShape3D
	if col != null and col.shape != null:
		if col.shape is SphereShape3D:
			return (col.shape as SphereShape3D).radius
		if col.shape is BoxShape3D:
			return (col.shape as BoxShape3D).size.y * 0.5
		if col.shape is CapsuleShape3D:
			return (col.shape as CapsuleShape3D).height * 0.5
		if col.shape is CylinderShape3D:
			return (col.shape as CylinderShape3D).height * 0.5
	return HERO_DEFAULT_RADIUS


func _get_body_volume(body: RigidBody3D) -> float:
	if body is HeroBall or body.is_in_group("hero"):
		return hero_buoyancy_volume
	var custom_vol: Variant = body.get("buoyancy_volume")
	if custom_vol is float or custom_vol is int:
		return float(custom_vol)
	return default_body_volume


func _ensure_unique_water_material() -> void:
	if _water_mesh == null:
		return
	var mat: Material = _water_mesh.get_surface_override_material(0)
	if mat is StandardMaterial3D:
		_water_material = (mat as StandardMaterial3D).duplicate() as StandardMaterial3D
		_water_mesh.set_surface_override_material(0, _water_material)


func _update_water_visual() -> void:
	if _water_material == null:
		return
	var rho: float = PhysicsLaws.fluid_density
	if rho <= 1.0:
		var t: float = clampf(rho / 1.0, 0.0, 1.0)
		_water_material.albedo_color = Color(0.66, 0.90, 0.96, 0.20).lerp(Color(0.32, 0.72, 0.88, 0.48), t)
		_water_material.metallic = 0.0
		_water_material.roughness = lerpf(0.08, 0.14, t)
	else:
		var t_dense: float = clampf((rho - 1.0) / 3.0, 0.0, 1.0)
		_water_material.albedo_color = Color(0.32, 0.72, 0.88, 0.48).lerp(Color(0.58, 0.68, 0.78, 0.82), t_dense)
		_water_material.metallic = lerpf(0.0, 0.42, t_dense)
		_water_material.roughness = lerpf(0.14, 0.10, t_dense)
