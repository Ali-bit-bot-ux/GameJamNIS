class_name MetalBody
extends RigidBody3D

## Magnetic-responsive steel/iron rigid body constrained to the 2.5D XY plane.

@export var polarity_sign: float = 1.0

var previous_linear_velocity: Vector3 = Vector3.ZERO


func _ready() -> void:
	add_to_group("magnetic_metal")
	axis_lock_linear_z = true
	axis_lock_angular_x = true
	axis_lock_angular_y = true
	_ensure_unique_physics_material()
	if not PhysicsLaws.laws_changed.is_connected(_on_laws_changed):
		PhysicsLaws.laws_changed.connect(_on_laws_changed)
	_sync_from_laws()


func _exit_tree() -> void:
	if PhysicsLaws.laws_changed.is_connected(_on_laws_changed):
		PhysicsLaws.laws_changed.disconnect(_on_laws_changed)


func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	if absf(state.transform.origin.z) > 0.0001:
		state.transform.origin.z = 0.0
	state.linear_velocity = PhysicsLaws.clamp_linear_velocity(state.linear_velocity)
	previous_linear_velocity = state.linear_velocity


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
		PhysicsLaws.apply_to_physics_material(physics_material_override)
