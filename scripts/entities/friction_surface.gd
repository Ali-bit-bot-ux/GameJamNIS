class_name FrictionSurface
extends StaticBody3D

## Static surface whose physical friction and visual gloss/chalkiness update live from PhysicsLaws.

signal friction_updated(new_friction: float)

const ICY_ROUGHNESS: float = 0.08
const CHALKY_ROUGHNESS: float = 0.96
const ICY_METALLIC: float = 0.14
const CHALKY_METALLIC: float = 0.0
const ICY_SPECULAR: float = 0.85
const CHALKY_SPECULAR: float = 0.20
const ICY_TINT: Color = Color(0.74, 0.90, 1.0, 1.0)
const CHALKY_TINT: Color = Color(1.0, 0.93, 0.82, 1.0)
const WAKE_PADDING: float = 0.35

@export var surface_mesh_path: NodePath = NodePath("")

var _surface_mesh: MeshInstance3D = null
var _surface_material: StandardMaterial3D = null
var _base_albedo_texture: Texture2D = null
var _needs_wake_bodies: bool = false


func _ready() -> void:
	_ensure_unique_physics_material()
	_surface_mesh = _resolve_surface_mesh()
	_ensure_unique_surface_material()

	if not PhysicsLaws.laws_changed.is_connected(_on_laws_changed):
		PhysicsLaws.laws_changed.connect(_on_laws_changed)
	_sync_from_laws(false)


func _exit_tree() -> void:
	if PhysicsLaws.laws_changed.is_connected(_on_laws_changed):
		PhysicsLaws.laws_changed.disconnect(_on_laws_changed)


func _physics_process(_delta: float) -> void:
	if _needs_wake_bodies:
		_needs_wake_bodies = false
		_wake_nearby_rigid_bodies()


func _on_laws_changed() -> void:
	_sync_from_laws(true)


func _sync_from_laws(wake_bodies: bool) -> void:
	var mu: float = clampf(PhysicsLaws.get_effective_friction(), PhysicsLaws.MIN_FRICTION, PhysicsLaws.MAX_FRICTION)
	if physics_material_override != null:
		physics_material_override.friction = mu

	_update_visual_material(mu)

	if wake_bodies:
		_wake_hero_group()
		_needs_wake_bodies = true

	friction_updated.emit(mu)


func _ensure_unique_physics_material() -> void:
	if physics_material_override == null:
		physics_material_override = PhysicsMaterial.new()
	else:
		physics_material_override = physics_material_override.duplicate() as PhysicsMaterial


func _resolve_surface_mesh() -> MeshInstance3D:
	if not surface_mesh_path.is_empty():
		var explicit_node: Node = get_node_or_null(surface_mesh_path)
		if explicit_node is MeshInstance3D:
			return explicit_node as MeshInstance3D

	var named_node: Node = get_node_or_null("SurfaceMesh")
	if named_node is MeshInstance3D:
		return named_node as MeshInstance3D

	var default_node: Node = get_node_or_null("MeshInstance3D")
	if default_node is MeshInstance3D:
		return default_node as MeshInstance3D

	for child: Node in get_children():
		if child is MeshInstance3D:
			return child as MeshInstance3D
	return null


func _ensure_unique_surface_material() -> void:
	if _surface_mesh == null:
		return

	var source_mat: Material = _surface_mesh.get_surface_override_material(0)
	if source_mat == null:
		source_mat = _surface_mesh.material_override
	if source_mat == null and _surface_mesh.mesh != null and _surface_mesh.mesh.get_surface_count() > 0:
		source_mat = _surface_mesh.mesh.surface_get_material(0)

	if source_mat is StandardMaterial3D:
		_surface_material = (source_mat as StandardMaterial3D).duplicate() as StandardMaterial3D
		_base_albedo_texture = _surface_material.albedo_texture
		_surface_mesh.set_surface_override_material(0, _surface_material)


func _update_visual_material(mu: float) -> void:
	if _surface_material == null:
		return

	var t: float = clampf(mu, 0.0, 1.0)
	if _base_albedo_texture != null and _surface_material.albedo_texture != _base_albedo_texture:
		_surface_material.albedo_texture = _base_albedo_texture
	_surface_material.roughness = lerpf(ICY_ROUGHNESS, CHALKY_ROUGHNESS, t)
	_surface_material.metallic = lerpf(ICY_METALLIC, CHALKY_METALLIC, t)
	_surface_material.metallic_specular = lerpf(ICY_SPECULAR, CHALKY_SPECULAR, t)
	_surface_material.albedo_color = ICY_TINT.lerp(CHALKY_TINT, t)


func _wake_hero_group() -> void:
	if not is_inside_tree() or get_tree() == null:
		return
	for node: Node in get_tree().get_nodes_in_group("hero"):
		if node is RigidBody3D:
			(node as RigidBody3D).sleeping = false


func _wake_nearby_rigid_bodies() -> void:
	if not is_inside_tree():
		return
	var world: World3D = get_world_3d()
	if world == null:
		return
	var space_state: PhysicsDirectSpaceState3D = world.direct_space_state
	if space_state == null:
		return

	var col_shape: CollisionShape3D = get_node_or_null("CollisionShape3D") as CollisionShape3D
	if col_shape == null or col_shape.shape == null:
		return

	var query_shape: Shape3D = col_shape.shape.duplicate() as Shape3D
	if query_shape is BoxShape3D:
		var box: BoxShape3D = query_shape as BoxShape3D
		box.size += Vector3(WAKE_PADDING * 2.0, WAKE_PADDING * 2.0, WAKE_PADDING)

	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = query_shape
	query.transform = col_shape.global_transform
	query.collision_mask = 14
	query.exclude = [get_rid()]

	var hits: Array[Dictionary] = space_state.intersect_shape(query, 24)
	for hit: Dictionary in hits:
		var collider: Variant = hit.get("collider")
		if collider is RigidBody3D:
			(collider as RigidBody3D).sleeping = false
