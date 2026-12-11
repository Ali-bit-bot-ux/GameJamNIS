class_name BuoyantRaft
extends RigidBody3D

## 2.5D wooden/brass buoyant raft constrained to the XY plane with soft roll stabilization.

@export var buoyancy_volume: float = 3.2
@export var tilt_stabilize_stiffness: float = 18.0
@export var tilt_damping: float = 4.5


func _ready() -> void:
	axis_lock_linear_z = true
	axis_lock_angular_x = true
	axis_lock_angular_y = true
	if not PhysicsLaws.laws_changed.is_connected(_on_laws_changed):
		PhysicsLaws.laws_changed.connect(_on_laws_changed)


func _exit_tree() -> void:
	if PhysicsLaws.laws_changed.is_connected(_on_laws_changed):
		PhysicsLaws.laws_changed.disconnect(_on_laws_changed)


func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	if absf(state.transform.origin.z) > 0.0001:
		state.transform.origin.z = 0.0

	var current_rot_z: float = state.transform.basis.get_euler().z
	var angle_z: float = wrapf(current_rot_z, -PI, PI)
	var torque_z: float = -angle_z * tilt_stabilize_stiffness - state.angular_velocity.z * tilt_damping
	state.apply_torque(Vector3(0.0, 0.0, torque_z))

	state.linear_velocity = PhysicsLaws.clamp_linear_velocity(state.linear_velocity)


func _on_laws_changed() -> void:
	sleeping = false
