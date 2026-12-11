class_name PendulumProp
extends Node3D

## Swinging brass pendulum prop whose motion responds to PhysicsLaws.gravity.

@export var sustain_swing: bool = true
@export var target_swing_speed: float = 3.2
@export var initial_kick: float = 2.8

@onready var _bob: RigidBody3D = get_node_or_null("PendulumBob") as RigidBody3D


func _ready() -> void:
	if not PhysicsLaws.laws_changed.is_connected(_on_laws_changed):
		PhysicsLaws.laws_changed.connect(_on_laws_changed)

	if _bob != null:
		_bob.axis_lock_linear_z = true
		_bob.axis_lock_angular_x = true
		_bob.axis_lock_angular_y = true
		if sustain_swing and absf(initial_kick) > 0.01:
			_bob.apply_central_impulse(Vector3(initial_kick * _bob.mass, 0.0, 0.0))


func _exit_tree() -> void:
	if PhysicsLaws.laws_changed.is_connected(_on_laws_changed):
		PhysicsLaws.laws_changed.disconnect(_on_laws_changed)


func _physics_process(_delta: float) -> void:
	if _bob == null or _bob.freeze:
		return
	if absf(_bob.position.z) > 0.0001:
		_bob.position.z = 0.0
	if not sustain_swing:
		return

	var time_scale_val: float = clampf(PhysicsLaws.time_scale, 0.25, 2.0)
	var grav_scale: float = absf(PhysicsLaws.gravity) / PhysicsLaws.DEFAULT_GRAVITY
	if grav_scale < 0.05:
		return

	var desired_speed: float = target_swing_speed * clampf(sqrt(grav_scale), 0.35, 1.8) * time_scale_val
	var cur_speed: float = _bob.linear_velocity.length()
	if absf(_bob.position.x) < 0.75 and cur_speed < desired_speed:
		var push_dir: float = signf(_bob.linear_velocity.x)
		if is_zero_approx(push_dir):
			push_dir = 1.0 if _bob.position.x <= 0.0 else -1.0
		_bob.sleeping = false
		_bob.apply_central_force(Vector3(push_dir * _bob.mass * 3.5 * grav_scale * time_scale_val, 0.0, 0.0))


func _on_laws_changed() -> void:
	if _bob != null:
		_bob.sleeping = false
