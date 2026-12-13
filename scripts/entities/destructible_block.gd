class_name DestructibleBlock
extends RigidBody3D

## Breakable wooden crate block that shatters when impact impulse exceeds threshold.

signal shattered(pos: Vector3, impulse: float)

const MAX_DEBRIS_COUNT: int = 24
const DEBRIS_COLLISION_MASK: int = 1
const DEBRIS_LIFETIME: float = 3.5
const CRATE_MAT_PATH: String = "res://resources/materials/mat_crate_wood.tres"

static var _active_debris: Array[RigidBody3D] = []
static var _cached_crate_mat: Material = null
static var _cached_debris_shape: BoxShape3D = null
static var _cached_debris_mesh: BoxMesh = null

@export var break_impulse_threshold: float = 14.0
@export var debris_count: int = 4

var _previous_velocity: Vector3 = Vector3.ZERO
var _shattered: bool = false


## Returns the current number of active pooled debris bodies across the scene.
static func get_active_debris_count() -> int:
	_prune_debris_pool()
	return _active_debris.size()


## Immediately removes and frees all pooled debris bodies.
static func clear_all_debris() -> void:
	while not _active_debris.is_empty():
		var debris: RigidBody3D = _active_debris.pop_back()
		if is_instance_valid(debris):
			if debris.get_parent() != null:
				debris.get_parent().remove_child(debris)
			debris.queue_free()


static func _prune_debris_pool() -> void:
	var valid_list: Array[RigidBody3D] = []
	for debris: RigidBody3D in _active_debris:
		if is_instance_valid(debris) and not debris.is_queued_for_deletion():
			valid_list.append(debris)
	_active_debris = valid_list


func _ready() -> void:
	axis_lock_linear_z = true
	axis_lock_angular_x = true
	axis_lock_angular_y = true
	contact_monitor = true
	max_contacts_reported = maxi(max_contacts_reported, 6)
	_ensure_unique_physics_material()
	if not PhysicsLaws.laws_changed.is_connected(_on_laws_changed):
		PhysicsLaws.laws_changed.connect(_on_laws_changed)
	_sync_from_laws()


func _exit_tree() -> void:
	if PhysicsLaws.laws_changed.is_connected(_on_laws_changed):
		PhysicsLaws.laws_changed.disconnect(_on_laws_changed)


func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	if _shattered:
		return

	if absf(state.transform.origin.z) > 0.0001:
		state.transform.origin.z = 0.0

	var max_impulse: float = 0.0
	for i: int in range(state.get_contact_count()):
		var impulse: float = _measure_contact_impulse(state, i)
		if impulse > max_impulse:
			max_impulse = impulse

	state.linear_velocity = PhysicsLaws.clamp_linear_velocity(state.linear_velocity)
	_previous_velocity = state.linear_velocity

	if max_impulse >= break_impulse_threshold:
		_shatter(max_impulse)


func _measure_contact_impulse(state: PhysicsDirectBodyState3D, contact_idx: int) -> float:
	var solver_impulse: float = state.get_contact_impulse(contact_idx).length()
	var collider: Object = state.get_contact_collider_object(contact_idx)
	var normal: Vector3 = state.get_contact_local_normal(contact_idx)

	var other_vel: Vector3 = state.get_contact_collider_velocity_at_position(contact_idx)
	var impactor_mass: float = mass
	if collider is RigidBody3D:
		var other_rb: RigidBody3D = collider as RigidBody3D
		impactor_mass = other_rb.mass
		var tick_v: Variant = other_rb.get("_last_integrate_tick")
		var prev_v: Variant = other_rb.get("pre_contact_velocity") if (tick_v != null and int(tick_v) == Engine.get_physics_frames()) else other_rb.get("previous_linear_velocity")
		if prev_v is Vector3:
			other_vel = prev_v as Vector3

	var rel_vel: Vector3 = other_vel - _previous_velocity
	var approach_speed: float = absf(rel_vel.dot(normal)) if normal.length_squared() > 0.5 else rel_vel.length()
	var computed_impulse: float = PhysicsLaws.compute_impact_impulse(impactor_mass, approach_speed)
	return maxf(solver_impulse, computed_impulse)


func _shatter(impact_impulse: float) -> void:
	if _shattered:
		return
	_shattered = true
	visible = false
	collision_layer = 0
	collision_mask = 0
	var col_shape: CollisionShape3D = get_node_or_null("CollisionShape3D") as CollisionShape3D
	if col_shape != null:
		col_shape.set_deferred("disabled", true)

	_spawn_debris()
	shattered.emit(global_position, impact_impulse)
	queue_free()


func _spawn_debris() -> void:
	var parent_node: Node = get_parent()
	if parent_node == null:
		return

	var crate_mat: Material = _get_crate_material()
	if _cached_debris_shape == null:
		_cached_debris_shape = BoxShape3D.new()
		_cached_debris_shape.size = Vector3(0.28, 0.28, 0.28)
	if _cached_debris_mesh == null:
		_cached_debris_mesh = BoxMesh.new()
		_cached_debris_mesh.size = Vector3(0.28, 0.28, 0.28)
	var count: int = maxi(0, debris_count)
	var origin: Vector3 = Vector3(global_position.x, global_position.y, 0.0)

	for i: int in range(count):
		_enforce_debris_limit()

		var chunk := RigidBody3D.new()
		chunk.name = "CrateDebris_%d" % i
		chunk.collision_layer = 16
		chunk.collision_mask = DEBRIS_COLLISION_MASK
		chunk.mass = 0.22
		chunk.axis_lock_linear_z = true
		chunk.axis_lock_angular_x = true
		chunk.axis_lock_angular_y = true

		var col := CollisionShape3D.new()
		col.shape = _cached_debris_shape
		chunk.add_child(col)

		var mesh_inst := MeshInstance3D.new()
		mesh_inst.mesh = _cached_debris_mesh
		mesh_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if crate_mat != null:
			mesh_inst.material_override = crate_mat
		chunk.add_child(mesh_inst)

		var timer := Timer.new()
		timer.one_shot = true
		timer.wait_time = DEBRIS_LIFETIME
		timer.autostart = true
		timer.timeout.connect(chunk.queue_free)
		chunk.add_child(timer)

		chunk.tree_exited.connect(func() -> void:
			_active_debris.erase(chunk)
		)

		var angle: float = (TAU / float(maxi(1, count))) * float(i) + randf_range(-0.35, 0.35)
		var offset := Vector3(cos(angle) * 0.24, sin(angle) * 0.24, 0.0)
		parent_node.add_child(chunk)
		chunk.global_position = origin + offset
		chunk.linear_velocity = Vector3(cos(angle) * randf_range(2.5, 6.0), absf(sin(angle)) * randf_range(2.0, 5.5) + 1.5, 0.0)
		chunk.angular_velocity = Vector3(0.0, 0.0, randf_range(-9.0, 9.0))
		_active_debris.append(chunk)


func _enforce_debris_limit() -> void:
	_prune_debris_pool()
	while _active_debris.size() >= MAX_DEBRIS_COUNT:
		var oldest: RigidBody3D = _active_debris.pop_front()
		if is_instance_valid(oldest):
			if oldest.get_parent() != null:
				oldest.get_parent().remove_child(oldest)
			oldest.queue_free()


func _get_crate_material() -> Material:
	if _cached_crate_mat == null and ResourceLoader.exists(CRATE_MAT_PATH):
		_cached_crate_mat = load(CRATE_MAT_PATH) as Material
	return _cached_crate_mat


func _ensure_unique_physics_material() -> void:
	if physics_material_override == null:
		physics_material_override = PhysicsMaterial.new()
	else:
		physics_material_override = physics_material_override.duplicate() as PhysicsMaterial


func _on_laws_changed() -> void:
	_sync_from_laws()
	sleeping = false


func _sync_from_laws() -> void:
	if physics_material_override != null:
		physics_material_override.friction = PhysicsLaws.get_effective_friction()
		physics_material_override.bounce = PhysicsLaws.elasticity * 0.35
