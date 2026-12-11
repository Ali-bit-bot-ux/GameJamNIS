class_name PhysicsLawsScript
extends Node

## Central autoload singleton storing and computing the real-time physics laws
## ("Margins of Physics") for 2.5D textbook gameplay and unit testing.

signal laws_changed
signal active_laws_changed(active: PackedStringArray)

const MAX_LINEAR_SPEED: float = 32.0
const MAX_MAGNETIC_FORCE: float = 120.0
const MAGNETIC_EPSILON: float = 0.01
const DISTANCE_EPSILON: float = 0.001
const MAGNETIC_SOFTENING: float = 0.6
const CHANGE_EPSILON: float = 0.00001

const DEFAULT_GRAVITY: float = 9.8
const DEFAULT_ELASTICITY: float = 0.35
const DEFAULT_FRICTION: float = 0.55
const DEFAULT_HERO_MASS: float = 2.0
const DEFAULT_MAGNETIC_FIELD: float = 0.0

const MIN_GRAVITY: float = -15.0
const MAX_GRAVITY: float = 25.0
const MIN_ELASTICITY: float = 0.0
const MAX_ELASTICITY: float = 0.98
const MIN_FRICTION: float = 0.0
const MAX_FRICTION: float = 1.0
const MIN_HERO_MASS: float = 0.5
const MAX_HERO_MASS: float = 10.0
const MIN_MAGNETIC_FIELD: float = -1.0
const MAX_MAGNETIC_FIELD: float = 1.0

const CHAPTER_LAWS: Dictionary = {
	"chapter_1": ["gravity", "elasticity"],
	"chapter_2": ["friction", "hero_mass"],
	"chapter_3": ["magnetic_field", "gravity", "friction", "hero_mass"],
	"sandbox": ["gravity", "elasticity", "friction", "hero_mass", "magnetic_field"],
}

var _suppress_signal: bool = false

var gravity: float = DEFAULT_GRAVITY:
	set(value):
		var clamped: float = _clamp_finite(value, MIN_GRAVITY, MAX_GRAVITY, gravity)
		if absf(clamped - gravity) > CHANGE_EPSILON:
			gravity = clamped
			if not _suppress_signal:
				laws_changed.emit()

var elasticity: float = DEFAULT_ELASTICITY:
	set(value):
		var clamped: float = _clamp_finite(value, MIN_ELASTICITY, MAX_ELASTICITY, elasticity)
		if absf(clamped - elasticity) > CHANGE_EPSILON:
			elasticity = clamped
			if not _suppress_signal:
				laws_changed.emit()

var friction: float = DEFAULT_FRICTION:
	set(value):
		var clamped: float = _clamp_finite(value, MIN_FRICTION, MAX_FRICTION, friction)
		if absf(clamped - friction) > CHANGE_EPSILON:
			friction = clamped
			if not _suppress_signal:
				laws_changed.emit()

var hero_mass: float = DEFAULT_HERO_MASS:
	set(value):
		var clamped: float = _clamp_finite(value, MIN_HERO_MASS, MAX_HERO_MASS, hero_mass)
		if absf(clamped - hero_mass) > CHANGE_EPSILON:
			hero_mass = clamped
			if not _suppress_signal:
				laws_changed.emit()

var magnetic_field: float = DEFAULT_MAGNETIC_FIELD:
	set(value):
		var clamped: float = _clamp_finite(value, MIN_MAGNETIC_FIELD, MAX_MAGNETIC_FIELD, magnetic_field)
		if absf(clamped - magnetic_field) > CHANGE_EPSILON:
			magnetic_field = clamped
			if not _suppress_signal:
				laws_changed.emit()

var active_laws: PackedStringArray = PackedStringArray([
	"gravity",
	"elasticity",
	"friction",
	"hero_mass",
	"magnetic_field",
])


## Clamps all law parameters to their valid physical ranges.
func clamp_laws() -> void:
	var changed: bool = _has_any_difference(
		_clamp_finite(gravity, MIN_GRAVITY, MAX_GRAVITY, DEFAULT_GRAVITY),
		_clamp_finite(elasticity, MIN_ELASTICITY, MAX_ELASTICITY, DEFAULT_ELASTICITY),
		_clamp_finite(friction, MIN_FRICTION, MAX_FRICTION, DEFAULT_FRICTION),
		_clamp_finite(hero_mass, MIN_HERO_MASS, MAX_HERO_MASS, DEFAULT_HERO_MASS),
		_clamp_finite(magnetic_field, MIN_MAGNETIC_FIELD, MAX_MAGNETIC_FIELD, DEFAULT_MAGNETIC_FIELD)
	)
	if not changed:
		return
	_suppress_signal = true
	gravity = gravity
	elasticity = elasticity
	friction = friction
	hero_mass = hero_mass
	magnetic_field = magnetic_field
	_suppress_signal = false
	laws_changed.emit()


## Restores all physics laws to their Earth-standard defaults and emits laws_changed once if anything changed.
func reset_to_defaults() -> void:
	if not _has_any_difference(
		DEFAULT_GRAVITY,
		DEFAULT_ELASTICITY,
		DEFAULT_FRICTION,
		DEFAULT_HERO_MASS,
		DEFAULT_MAGNETIC_FIELD
	):
		return
	_suppress_signal = true
	gravity = DEFAULT_GRAVITY
	elasticity = DEFAULT_ELASTICITY
	friction = DEFAULT_FRICTION
	hero_mass = DEFAULT_HERO_MASS
	magnetic_field = DEFAULT_MAGNETIC_FIELD
	_suppress_signal = false
	laws_changed.emit()


## Configures and returns the active laws list available in the specified chapter or sandbox.
func configure_for_chapter(chapter_id: String) -> PackedStringArray:
	var raw_list: Array = CHAPTER_LAWS.get(chapter_id, CHAPTER_LAWS["sandbox"])
	var next_laws: PackedStringArray = PackedStringArray()
	for entry: Variant in raw_list:
		next_laws.append(str(entry))
	active_laws = next_laws
	active_laws_changed.emit(active_laws)
	return active_laws.duplicate()


## Returns true if the given law key is active in the current chapter configuration.
func is_law_active(law_name: String) -> bool:
	return active_laws.has(law_name)


## Computes 2.5D gravity force vector F_g = (0, -m * g, 0) for the given mass.
func compute_gravity_force(mass: float) -> Vector3:
	if not is_finite(mass):
		return Vector3.ZERO
	var safe_mass: float = maxf(0.0, mass)
	return Vector3(0.0, -safe_mass * gravity, 0.0)


## Computes scalar impact impulse p = m * |delta_v| clamped to >= 0.0.
func compute_impact_impulse(mass: float, relative_speed: float) -> float:
	if not is_finite(mass) or not is_finite(relative_speed):
		return 0.0
	return maxf(0.0, mass * absf(relative_speed))


## Computes 2.5D XY magnetic force acting on target_pos from a coil at coil_pos.
## Pulls toward coil when magnetic_field * polarity_sign > 0, pushes away when < 0.
func compute_magnetic_force(
	coil_pos: Vector3,
	target_pos: Vector3,
	polarity_sign: float,
	strength: float,
	max_range: float
) -> Vector3:
	if absf(magnetic_field) < MAGNETIC_EPSILON or max_range <= 0.0 or strength <= 0.0 or is_zero_approx(polarity_sign):
		return Vector3.ZERO

	var delta_xy: Vector2 = Vector2(coil_pos.x - target_pos.x, coil_pos.y - target_pos.y)
	var dist: float = delta_xy.length()
	if dist < DISTANCE_EPSILON or dist > max_range:
		return Vector3.ZERO

	var dir_to_coil: Vector2 = delta_xy / dist
	var interaction_sign: float = signf(magnetic_field * polarity_sign)
	var raw_magnitude: float = (absf(magnetic_field) * strength) / (dist * dist + MAGNETIC_SOFTENING)
	var clamped_magnitude: float = minf(MAX_MAGNETIC_FORCE, raw_magnitude)
	var force_xy: Vector2 = dir_to_coil * (interaction_sign * clamped_magnitude)
	return Vector3(force_xy.x, force_xy.y, 0.0)


## Constrains linear velocity to the XY plane and clamps speed to MAX_LINEAR_SPEED.
func clamp_linear_velocity(vel: Vector3) -> Vector3:
	if not is_finite(vel.x) or not is_finite(vel.y):
		return Vector3.ZERO
	var xy: Vector2 = Vector2(vel.x, vel.y)
	if xy.length_squared() > MAX_LINEAR_SPEED * MAX_LINEAR_SPEED:
		xy = xy.normalized() * MAX_LINEAR_SPEED
	return Vector3(xy.x, xy.y, 0.0)


## Returns live formula strings and current numeric readouts for the HUD margins panel.
func get_formula_readout(
	law_name: String,
	sample_speed: float = 4.0,
	sample_normal: float = 19.6
) -> Dictionary:
	match law_name:
		"gravity":
			var fg: float = hero_mass * gravity
			return {
				"symbol": "g",
				"formula": "F_g = m · g = %.1f · %.1f = %.1f Н" % [hero_mass, gravity, fg],
				"value_text": "%.1f" % gravity,
				"unit": "м/с²",
			}
		"elasticity":
			var v_after: float = -elasticity * sample_speed
			return {
				"symbol": "e",
				"formula": "v' = -e · v = -%.2f · %.1f = %.2f м/с" % [elasticity, sample_speed, v_after],
				"value_text": "%.2f" % elasticity,
				"unit": "",
			}
		"friction":
			var f_fric: float = friction * sample_normal
			return {
				"symbol": "μ",
				"formula": "F_тр = μ · N = %.2f · %.1f = %.1f Н" % [friction, sample_normal, f_fric],
				"value_text": "%.2f" % friction,
				"unit": "",
			}
		"hero_mass":
			var momentum: float = hero_mass * sample_speed
			return {
				"symbol": "m",
				"formula": "p = m · v = %.1f · %.1f = %.1f кг·м/с" % [hero_mass, sample_speed, momentum],
				"value_text": "%.1f" % hero_mass,
				"unit": "кг",
			}
		"magnetic_field":
			var mode: String = "выкл"
			if magnetic_field > MAGNETIC_EPSILON:
				mode = "притяжение"
			elif magnetic_field < -MAGNETIC_EPSILON:
				mode = "отталкивание"
			return {
				"symbol": "B",
				"formula": "F_B ~ B · q / r² (%+.2f, %s)" % [magnetic_field, mode],
				"value_text": "%+.2f" % magnetic_field,
				"unit": "Тл",
			}
		_:
			return {
				"symbol": "",
				"formula": "",
				"value_text": "",
				"unit": "",
			}


## Safely pushes the current gravity magnitude and direction to the 3D physics world space.
func apply_to_world(world_3d: World3D) -> void:
	if world_3d == null:
		return
	var space_rid: RID = world_3d.space
	if not space_rid.is_valid():
		return
	var gravity_dir: Vector3 = Vector3(0.0, -1.0, 0.0) if gravity >= 0.0 else Vector3(0.0, 1.0, 0.0)
	PhysicsServer3D.area_set_param(space_rid, PhysicsServer3D.AREA_PARAM_GRAVITY, absf(gravity))
	PhysicsServer3D.area_set_param(space_rid, PhysicsServer3D.AREA_PARAM_GRAVITY_VECTOR, gravity_dir)


## Applies current elasticity and friction settings to a PhysicsMaterial resource.
func apply_to_physics_material(material: PhysicsMaterial) -> void:
	if material == null:
		return
	material.bounce = elasticity
	material.friction = friction


func _clamp_finite(value: float, min_val: float, max_val: float, fallback: float) -> float:
	if not is_finite(value):
		return fallback
	return clampf(value, min_val, max_val)


func _has_any_difference(
	target_gravity: float,
	target_elasticity: float,
	target_friction: float,
	target_mass: float,
	target_magnetic: float
) -> bool:
	return (
		absf(gravity - target_gravity) > CHANGE_EPSILON
		or absf(elasticity - target_elasticity) > CHANGE_EPSILON
		or absf(friction - target_friction) > CHANGE_EPSILON
		or absf(hero_mass - target_mass) > CHANGE_EPSILON
		or absf(magnetic_field - target_magnetic) > CHANGE_EPSILON
	)
