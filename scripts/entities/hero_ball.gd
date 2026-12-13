class_name HeroBall
extends RigidBody3D

## Player-controlled 2.5D gyroball that reacts live to PhysicsLaws parameters.

signal impacted(strength: float, pos: Vector3)
signal jumped()
signal out_of_bounds_triggered(pos: Vector3)
signal respawned(pos: Vector3)

const COYOTE_TIME: float = 0.12
const GROUND_RAY_LENGTH: float = 0.58
const GROUND_NORMAL_MIN_Y: float = 0.45
const IMPACT_SIGNAL_MIN_SPEED: float = 2.0
const IMPACT_COOLDOWN_MS: int = 80
const HORIZONTAL_CONTROL_GAIN: float = 5.0

@export var move_max_speed: float = 6.2
@export var move_acceleration: float = 28.0
@export var air_control_factor: float = 0.6
@export var jump_velocity: float = 5.4
@export var out_of_bounds_y: float = -10.0
@export var affect_by_magnet: bool = true

var previous_linear_velocity: Vector3 = Vector3.ZERO
var pre_contact_velocity: Vector3 = Vector3.ZERO
var _last_integrate_tick: int = -1
var current_buoyancy_force: Vector3 = Vector3.ZERO
var current_wind_force: Vector3 = Vector3.ZERO

var _touch_move_axis: float = 0.0
var _touch_jump_queued: bool = false
var _input_jump_queued: bool = false
var _coyote_timer: float = 0.0
var _grounded: bool = false
var _checkpoint_pos: Vector3 = Vector3.ZERO
var _pending_teleport: bool = false
var _teleport_target: Vector3 = Vector3.ZERO
var _last_impact_ms: int = 0
var _squash_tween: Tween = null
var _accent_material: StandardMaterial3D = null

@onready var _accent_ring: MeshInstance3D = get_node_or_null("AccentRing") as MeshInstance3D
@onready var _core_sphere: MeshInstance3D = get_node_or_null("CoreSphere") as MeshInstance3D


func _ready() -> void:
	add_to_group("hero")
	axis_lock_linear_z = true
	axis_lock_angular_x = true
	axis_lock_angular_y = true
	continuous_cd = true
	contact_monitor = true
	max_contacts_reported = maxi(max_contacts_reported, 8)

	_ensure_unique_physics_material()
	_ensure_unique_accent_material()
	_checkpoint_pos = Vector3(global_position.x, global_position.y, 0.0)

	if not PhysicsLaws.laws_changed.is_connected(_on_laws_changed):
		PhysicsLaws.laws_changed.connect(_on_laws_changed)
	_sync_from_laws(true)


func _exit_tree() -> void:
	if PhysicsLaws.laws_changed.is_connected(_on_laws_changed):
		PhysicsLaws.laws_changed.disconnect(_on_laws_changed)


func _process(_delta: float) -> void:
	if InputMap.has_action("jump") and Input.is_action_just_pressed("jump"):
		_input_jump_queued = true


func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	_last_integrate_tick = Engine.get_physics_frames()
	pre_contact_velocity = previous_linear_velocity
	if _pending_teleport:
		state.transform.origin = Vector3(_teleport_target.x, _teleport_target.y, 0.0)
		state.linear_velocity = Vector3.ZERO
		state.angular_velocity = Vector3.ZERO
		previous_linear_velocity = Vector3.ZERO
		current_buoyancy_force = Vector3.ZERO
		current_wind_force = Vector3.ZERO
		_pending_teleport = false
		_coyote_timer = 0.0
		_grounded = false
		_touch_jump_queued = false
		_input_jump_queued = false
		return

	if absf(state.transform.origin.z) > 0.0001:
		state.transform.origin.z = 0.0

	gravity_scale = PhysicsLaws.get_effective_hero_gravity_scale(state.linear_velocity.x)

	_grounded = _detect_grounded(state)
	if _grounded:
		_coyote_timer = COYOTE_TIME
	else:
		_coyote_timer = maxf(0.0, _coyote_timer - state.step)

	_check_impact_feedback(state)
	_check_bouncy_eraser_contacts(state)
	_apply_horizontal_control(state)
	_try_jump(state)

	state.linear_velocity = PhysicsLaws.clamp_linear_velocity(state.linear_velocity)
	previous_linear_velocity = state.linear_velocity

	if state.transform.origin.y < out_of_bounds_y:
		var oob_pos: Vector3 = state.transform.origin
		out_of_bounds_triggered.emit(oob_pos)
		state.transform.origin = _checkpoint_pos
		state.linear_velocity = Vector3.ZERO
		state.angular_velocity = Vector3.ZERO
		previous_linear_velocity = Vector3.ZERO
		current_buoyancy_force = Vector3.ZERO
		current_wind_force = Vector3.ZERO
		_coyote_timer = 0.0
		_grounded = false
		respawned.emit(_checkpoint_pos)


## Updates the respawn checkpoint position in the 2.5D XY plane.
func set_checkpoint(pos: Vector3) -> void:
	_checkpoint_pos = Vector3(pos.x, pos.y, 0.0)


## Immediately returns the hero to the stored checkpoint with zeroed velocity.
func respawn_at_checkpoint() -> void:
	global_position = _checkpoint_pos
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	previous_linear_velocity = Vector3.ZERO
	current_buoyancy_force = Vector3.ZERO
	current_wind_force = Vector3.ZERO
	_touch_move_axis = 0.0
	_touch_jump_queued = false
	_teleport_target = _checkpoint_pos
	_pending_teleport = true
	sleeping = false
	respawned.emit(_checkpoint_pos)


## Sets the virtual touch horizontal movement axis in [-1.0, 1.0].
func set_touch_move(axis: float) -> void:
	_touch_move_axis = clampf(axis, -1.0, 1.0)


## Queues a jump trigger from the mobile touch HUD for the next physics step.
func trigger_touch_jump() -> void:
	_touch_jump_queued = true


## Returns true if the hero is currently resting on a supporting surface.
func is_grounded() -> bool:
	return _grounded


func _on_laws_changed() -> void:
	_sync_from_laws(true)


func _sync_from_laws(wake_body: bool) -> void:
	mass = PhysicsLaws.get_effective_hero_mass()
	if physics_material_override != null:
		PhysicsLaws.apply_to_physics_material(physics_material_override)
		physics_material_override.friction = PhysicsLaws.get_effective_friction()
	gravity_scale = PhysicsLaws.get_effective_hero_gravity_scale(linear_velocity.x)
	if is_inside_tree():
		PhysicsLaws.apply_to_world(get_world_3d())
	if wake_body:
		sleeping = false
	_update_visuals_from_laws()


func _ensure_unique_physics_material() -> void:
	if physics_material_override == null:
		physics_material_override = PhysicsMaterial.new()
	else:
		physics_material_override = physics_material_override.duplicate() as PhysicsMaterial


func _ensure_unique_accent_material() -> void:
	if _accent_ring == null:
		return
	var mat: Material = _accent_ring.get_surface_override_material(0)
	if mat is StandardMaterial3D:
		_accent_material = (mat as StandardMaterial3D).duplicate() as StandardMaterial3D
		_accent_ring.set_surface_override_material(0, _accent_material)


func _update_visuals_from_laws() -> void:
	var eff_mass: float = PhysicsLaws.get_effective_hero_mass()
	if _accent_ring != null:
		var mass_scale: float = 1.0 + clampf((eff_mass - PhysicsLaws.DEFAULT_HERO_MASS) * 0.025, -0.04, 0.22)
		_accent_ring.scale = Vector3(mass_scale, mass_scale, mass_scale)

	if _accent_material != null:
		var b_val: float = PhysicsLaws.magnetic_field
		var has_hack: bool = PhysicsLaws.formula_hack_enabled and (not PhysicsLaws.struck_vars.is_empty() or not PhysicsLaws.swapped_vars.is_empty())
		var has_alchemy: bool = PhysicsLaws.formula_constructor_enabled and PhysicsLaws.has_custom_formula_slots()
		if absf(b_val) >= PhysicsLaws.MAGNETIC_EPSILON:
			if b_val > 0.0:
				_accent_material.emission = Color(0.25, 0.82, 1.0, 1.0)
			else:
				_accent_material.emission = Color(1.0, 0.34, 0.38, 1.0)
			_accent_material.emission_energy_multiplier = 0.75 + absf(b_val) * 0.9
		elif has_alchemy:
			_accent_material.emission = Color(0.62, 0.44, 1.0, 1.0)
			_accent_material.emission_energy_multiplier = 0.95
		elif has_hack:
			_accent_material.emission = Color(0.95, 0.26, 0.24, 1.0)
			_accent_material.emission_energy_multiplier = 0.9
		elif PhysicsLaws.get_effective_elasticity() > 0.65:
			_accent_material.emission = Color(0.45, 0.95, 0.55, 1.0)
			_accent_material.emission_energy_multiplier = 0.75
		else:
			_accent_material.emission = Color(1.0, 0.78, 0.25, 1.0)
			_accent_material.emission_energy_multiplier = 0.55


func _detect_grounded(state: PhysicsDirectBodyState3D) -> bool:
	var gravity_sign: float = 1.0 if PhysicsLaws.gravity >= 0.0 else -1.0
	for i: int in range(state.get_contact_count()):
		var normal: Vector3 = state.get_contact_local_normal(i)
		if normal.y * gravity_sign > GROUND_NORMAL_MIN_Y:
			return true

	var space_state: PhysicsDirectSpaceState3D = state.get_space_state()
	if space_state != null:
		var origin: Vector3 = state.transform.origin
		var ray_end: Vector3 = origin + Vector3(0.0, -GROUND_RAY_LENGTH * gravity_sign, 0.0)
		var query := PhysicsRayQueryParameters3D.create(origin, ray_end, collision_mask & ~32, [get_rid()])
		var hit: Dictionary = space_state.intersect_ray(query)
		if not hit.is_empty():
			var hit_normal: Vector3 = hit.get("normal", Vector3.ZERO)
			if hit_normal.y * gravity_sign > GROUND_NORMAL_MIN_Y:
				return true

	return false


func _apply_horizontal_control(state: PhysicsDirectBodyState3D) -> void:
	var kb_axis: float = 0.0
	if InputMap.has_action("move_left") and InputMap.has_action("move_right"):
		kb_axis = Input.get_axis("move_left", "move_right")
	var move_axis: float = clampf(kb_axis + _touch_move_axis, -1.0, 1.0)
	if absf(move_axis) <= 0.01:
		return

	var target_vx: float = move_axis * move_max_speed
	var eff_friction: float = PhysicsLaws.get_effective_friction()
	var friction_scale: float = lerpf(0.24, 1.18, clampf(eff_friction, 0.0, 1.0)) if _grounded else air_control_factor
	var control_limit: float = move_acceleration * friction_scale
	var dv_x: float = target_vx - state.linear_velocity.x
	if signf(move_axis) != signf(state.linear_velocity.x) or absf(state.linear_velocity.x) < absf(target_vx):
		var gain_scale: float = friction_scale if _grounded else 1.0
		var accel_x: float = clampf(dv_x * HORIZONTAL_CONTROL_GAIN * gain_scale, -control_limit, control_limit)
		state.apply_central_force(Vector3(accel_x * mass, 0.0, 0.0))
	state.apply_torque(Vector3(0.0, 0.0, -move_axis * mass * 6.0))


func _try_jump(state: PhysicsDirectBodyState3D) -> void:
	var wants_jump: bool = _touch_jump_queued or _input_jump_queued
	_touch_jump_queued = false
	_input_jump_queued = false

	if not wants_jump or _coyote_timer <= 0.0:
		return

	var jump_dir: float = 1.0 if PhysicsLaws.gravity >= 0.0 else -1.0
	state.linear_velocity.y = jump_dir * jump_velocity
	_coyote_timer = 0.0
	_grounded = false
	_play_squash_stretch(Vector3(0.86, 1.18, 0.86))
	jumped.emit()


func _check_bouncy_eraser_contacts(state: PhysicsDirectBodyState3D) -> void:
	for i: int in range(state.get_contact_count()):
		var collider: Object = state.get_contact_collider_object(i)
		if collider is BouncyEraser:
			var normal: Vector3 = state.get_contact_local_normal(i)
			if normal.y > 0.25:
				var bounce_vy: float = (collider as BouncyEraser).trigger_bounce(self, previous_linear_velocity.y)
				if bounce_vy > 0.0:
					state.linear_velocity.y = maxf(state.linear_velocity.y, bounce_vy)
					_play_squash_stretch(Vector3(0.84, 1.22, 0.84))
					break


func _check_impact_feedback(state: PhysicsDirectBodyState3D) -> void:
	if state.get_contact_count() == 0:
		return

	var expected_vel: Vector3 = previous_linear_velocity + Vector3(0.0, -PhysicsLaws.gravity * state.step, 0.0)
	var delta_speed: float = (state.linear_velocity - expected_vel).length()
	if delta_speed < IMPACT_SIGNAL_MIN_SPEED:
		return

	var now_ms: int = Time.get_ticks_msec()
	if now_ms - _last_impact_ms < IMPACT_COOLDOWN_MS:
		return
	_last_impact_ms = now_ms

	var contact_pos: Vector3 = state.transform.origin + state.get_contact_local_position(0)
	var strength: float = PhysicsLaws.compute_impact_impulse(mass, delta_speed)
	if PhysicsLaws.get_effective_elasticity() > 0.45:
		_play_squash_stretch(Vector3(1.16, 0.84, 1.08))
	impacted.emit(strength, contact_pos)


func _play_squash_stretch(target_scale: Vector3) -> void:
	if _core_sphere == null or not is_inside_tree():
		return
	if _squash_tween != null and _squash_tween.is_valid():
		_squash_tween.kill()
	_core_sphere.scale = target_scale
	_squash_tween = create_tween()
	_squash_tween.tween_property(_core_sphere, "scale", Vector3.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
