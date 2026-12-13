class_name PhysicsLawsScript
extends Node

## Central autoload singleton storing and computing the real-time physics laws
## ("Margins of Physics") for 2.5D textbook gameplay and unit testing.

signal laws_changed
signal active_laws_changed(active: PackedStringArray)

const MAX_LINEAR_SPEED: float = 32.0
const MAX_MAGNETIC_FORCE: float = 120.0
const MAX_BUOYANCY_FORCE: float = 250.0
const MAX_WIND_FORCE: float = 180.0
const WIND_AREA_GAIN: float = 2.2
const MAGNETIC_EPSILON: float = 0.01
const DISTANCE_EPSILON: float = 0.001
const REFLECT_DIR_EPSILON: float = 0.0001
const MAGNETIC_SOFTENING: float = 0.6
const CHANGE_EPSILON: float = 0.00001

const DEFAULT_GRAVITY: float = 9.8
const DEFAULT_ELASTICITY: float = 0.35
const DEFAULT_FRICTION: float = 0.55
const DEFAULT_HERO_MASS: float = 2.0
const DEFAULT_MAGNETIC_FIELD: float = 0.0
const DEFAULT_FLUID_DENSITY: float = 1.0
const DEFAULT_MIRROR_ANGLE: float = 0.0
const DEFAULT_WIND_POWER: float = 0.0
const DEFAULT_TIME_SCALE: float = 1.0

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
const MIN_FLUID_DENSITY: float = 0.0
const MAX_FLUID_DENSITY: float = 4.0
const MIN_MIRROR_ANGLE: float = -60.0
const MAX_MIRROR_ANGLE: float = 60.0
const MIN_WIND_POWER: float = -20.0
const MAX_WIND_POWER: float = 20.0
const MIN_TIME_SCALE: float = 0.25
const MAX_TIME_SCALE: float = 2.0

const CHAPTER_LAWS: Dictionary = {
	"chapter_0": ["gravity"],
	"chapter_1": ["gravity", "elasticity"],
	"chapter_2": ["friction", "hero_mass"],
	"chapter_3": ["magnetic_field", "gravity", "friction", "hero_mass"],
	"chapter_4": ["fluid_density", "hero_mass", "gravity"],
	"chapter_5": ["mirror_angle", "hero_mass", "magnetic_field", "gravity"],
	"chapter_6": ["gravity", "elasticity", "friction", "hero_mass", "magnetic_field", "fluid_density", "mirror_angle"],
	"chapter_7": ["wind_power", "hero_mass", "gravity"],
	"chapter_8": ["time_scale", "gravity", "elasticity", "hero_mass"],
	"chapter_9": ["gravity", "hero_mass", "friction", "magnetic_field"],
	"chapter_10": ["gravity", "mirror_angle", "hero_mass"],
	"chapter_11": ["gravity", "hero_mass", "elasticity"],
	"chapter_12": ["gravity", "hero_mass", "elasticity", "friction"],
	"daily_challenge": ["gravity", "elasticity", "friction", "hero_mass", "magnetic_field", "wind_power"],
	"sandbox": ["gravity", "elasticity", "friction", "hero_mass", "magnetic_field", "fluid_density", "mirror_angle", "wind_power", "time_scale"],
}

const CHAPTER_FEATURES: Dictionary = {
	"chapter_9": ["formula_hack"],
	"chapter_10": ["paper_fold"],
	"chapter_11": ["tracing_ghost"],
	"chapter_12": ["living_red_pen"],
	"sandbox": ["formula_hack"],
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

var fluid_density: float = DEFAULT_FLUID_DENSITY:
	set(value):
		var clamped: float = _clamp_finite(value, MIN_FLUID_DENSITY, MAX_FLUID_DENSITY, fluid_density)
		if absf(clamped - fluid_density) > CHANGE_EPSILON:
			fluid_density = clamped
			if not _suppress_signal:
				laws_changed.emit()

var mirror_angle: float = DEFAULT_MIRROR_ANGLE:
	set(value):
		var clamped: float = _clamp_finite(value, MIN_MIRROR_ANGLE, MAX_MIRROR_ANGLE, mirror_angle)
		if absf(clamped - mirror_angle) > CHANGE_EPSILON:
			mirror_angle = clamped
			if not _suppress_signal:
				laws_changed.emit()

var wind_power: float = DEFAULT_WIND_POWER:
	set(value):
		var clamped: float = _clamp_finite(value, MIN_WIND_POWER, MAX_WIND_POWER, wind_power)
		if absf(clamped - wind_power) > CHANGE_EPSILON:
			wind_power = clamped
			if not _suppress_signal:
				laws_changed.emit()

var time_scale: float = DEFAULT_TIME_SCALE:
	set(value):
		var clamped: float = _clamp_finite(value, MIN_TIME_SCALE, MAX_TIME_SCALE, time_scale)
		if absf(clamped - time_scale) > CHANGE_EPSILON:
			time_scale = clamped
			if not _suppress_signal:
				laws_changed.emit()

var active_laws: PackedStringArray = PackedStringArray([
	"gravity",
	"elasticity",
	"friction",
	"hero_mass",
	"magnetic_field",
	"fluid_density",
	"mirror_angle",
	"wind_power",
	"time_scale",
])

var formula_hack_enabled: bool = false
var struck_vars: Dictionary = {}
var swapped_vars: Dictionary = {}
var _active_features: PackedStringArray = PackedStringArray()


## Clamps all law parameters to their valid physical ranges.
func clamp_laws() -> void:
	var target_g: float = _clamp_finite(gravity, MIN_GRAVITY, MAX_GRAVITY, DEFAULT_GRAVITY)
	var target_e: float = _clamp_finite(elasticity, MIN_ELASTICITY, MAX_ELASTICITY, DEFAULT_ELASTICITY)
	var target_mu: float = _clamp_finite(friction, MIN_FRICTION, MAX_FRICTION, DEFAULT_FRICTION)
	var target_m: float = _clamp_finite(hero_mass, MIN_HERO_MASS, MAX_HERO_MASS, DEFAULT_HERO_MASS)
	var target_b: float = _clamp_finite(magnetic_field, MIN_MAGNETIC_FIELD, MAX_MAGNETIC_FIELD, DEFAULT_MAGNETIC_FIELD)
	var target_rho: float = _clamp_finite(fluid_density, MIN_FLUID_DENSITY, MAX_FLUID_DENSITY, DEFAULT_FLUID_DENSITY)
	var target_theta: float = _clamp_finite(mirror_angle, MIN_MIRROR_ANGLE, MAX_MIRROR_ANGLE, DEFAULT_MIRROR_ANGLE)
	var target_w: float = _clamp_finite(wind_power, MIN_WIND_POWER, MAX_WIND_POWER, DEFAULT_WIND_POWER)
	var target_dt: float = _clamp_finite(time_scale, MIN_TIME_SCALE, MAX_TIME_SCALE, DEFAULT_TIME_SCALE)
	if not _has_any_difference(target_g, target_e, target_mu, target_m, target_b, target_rho, target_theta, target_w, target_dt):
		return
	_suppress_signal = true
	gravity = target_g
	elasticity = target_e
	friction = target_mu
	hero_mass = target_m
	magnetic_field = target_b
	fluid_density = target_rho
	mirror_angle = target_theta
	wind_power = target_w
	time_scale = target_dt
	_suppress_signal = false
	laws_changed.emit()


## Restores all physics laws to their Earth-standard defaults and emits laws_changed once if anything changed.
func reset_to_defaults() -> void:
	var hacks_changed: bool = formula_hack_enabled or not _active_features.is_empty() or not struck_vars.is_empty() or not swapped_vars.is_empty()
	if not hacks_changed and not _has_any_difference(
		DEFAULT_GRAVITY,
		DEFAULT_ELASTICITY,
		DEFAULT_FRICTION,
		DEFAULT_HERO_MASS,
		DEFAULT_MAGNETIC_FIELD,
		DEFAULT_FLUID_DENSITY,
		DEFAULT_MIRROR_ANGLE,
		DEFAULT_WIND_POWER,
		DEFAULT_TIME_SCALE
	):
		return
	_suppress_signal = true
	gravity = DEFAULT_GRAVITY
	elasticity = DEFAULT_ELASTICITY
	friction = DEFAULT_FRICTION
	hero_mass = DEFAULT_HERO_MASS
	magnetic_field = DEFAULT_MAGNETIC_FIELD
	fluid_density = DEFAULT_FLUID_DENSITY
	mirror_angle = DEFAULT_MIRROR_ANGLE
	wind_power = DEFAULT_WIND_POWER
	time_scale = DEFAULT_TIME_SCALE
	formula_hack_enabled = false
	_active_features = PackedStringArray()
	struck_vars.clear()
	swapped_vars.clear()
	_suppress_signal = false
	laws_changed.emit()


## Configures and returns the active laws list available in the specified chapter or sandbox.
func configure_for_chapter(chapter_id: String) -> PackedStringArray:
	var raw_list: Array = CHAPTER_LAWS.get(chapter_id, CHAPTER_LAWS["sandbox"])
	var next_laws: PackedStringArray = PackedStringArray()
	for entry: Variant in raw_list:
		next_laws.append(str(entry))
	active_laws = next_laws

	var raw_features: Array = CHAPTER_FEATURES.get(chapter_id, []) as Array
	var next_features: PackedStringArray = PackedStringArray()
	for feat: Variant in raw_features:
		next_features.append(str(feat))
	_active_features = next_features
	formula_hack_enabled = _active_features.has("formula_hack")
	struck_vars.clear()
	swapped_vars.clear()

	active_laws_changed.emit(active_laws)
	return active_laws.duplicate()


## Returns true if the given law key is active in the current chapter configuration.
func is_law_active(law_name: String) -> bool:
	return active_laws.has(law_name)


## Returns true if the given chapter feature (e.g. "formula_hack") is enabled.
func is_feature_enabled(feature_name: String) -> bool:
	if feature_name == "formula_hack":
		return formula_hack_enabled
	return _active_features.has(feature_name)


## Toggles striking out a variable in formula hacker mode and emits laws_changed.
func toggle_strike_var(key: String) -> void:
	if key.is_empty():
		return
	if bool(struck_vars.get(key, false)):
		struck_vars.erase(key)
	else:
		struck_vars[key] = true
	laws_changed.emit()


## Returns true if the given variable key is currently struck out.
func is_var_struck(key: String) -> bool:
	return bool(struck_vars.get(key, false))


## Toggles swapping a variable in formula hacker mode and emits laws_changed.
func toggle_swap_var(key: String) -> void:
	if key.is_empty():
		return
	if bool(swapped_vars.get(key, false)):
		swapped_vars.erase(key)
	else:
		swapped_vars[key] = true
	laws_changed.emit()


## Returns true if the given variable key is currently swapped.
func is_var_swapped(key: String) -> bool:
	return bool(swapped_vars.get(key, false))


## Clears all active struck and swapped formula hacks without disabling the chapter feature.
func clear_formula_hacks() -> void:
	if struck_vars.is_empty() and swapped_vars.is_empty():
		return
	struck_vars.clear()
	swapped_vars.clear()
	laws_changed.emit()


## Returns effective hero mass, substituting |B| when mass_uses_magnet hack is active.
func get_effective_hero_mass() -> float:
	if formula_hack_enabled and is_var_swapped("mass_uses_magnet"):
		return clampf(1.0 + absf(magnetic_field) * 8.5, MIN_HERO_MASS, MAX_HERO_MASS)
	return hero_mass


## Returns effective HeroBall gravity_scale based on active formula hacks and horizontal speed.
func get_effective_hero_gravity_scale(hero_speed_x: float) -> float:
	if not formula_hack_enabled:
		return 1.0
	var safe_speed_x: float = hero_speed_x if is_finite(hero_speed_x) else 0.0
	if is_var_swapped("gravity_uses_speed"):
		return clampf(absf(safe_speed_x) / 3.5, 0.0, 1.5)
	if is_var_struck("mass_in_gravity"):
		var m_eff: float = get_effective_hero_mass()
		return clampf(1.5 / maxf(0.5, m_eff), 0.16, 2.0)
	return 1.0


## Returns effective hero friction coefficient (0.0 when friction_mu is struck out).
func get_effective_friction() -> float:
	if formula_hack_enabled and is_var_struck("friction_mu"):
		return 0.0
	return friction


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


## Computes 2.5D Archimedes buoyancy force F_A = (0, clamp(rho * g * V * f, -250, 250), 0).
func compute_buoyancy_force(volume: float, submerged_fraction: float = 1.0) -> Vector3:
	if not is_finite(volume) or not is_finite(submerged_fraction) or volume <= 0.0:
		return Vector3.ZERO
	var safe_fraction: float = clampf(submerged_fraction, 0.0, 1.0)
	var force_y: float = clampf(
		fluid_density * gravity * volume * safe_fraction,
		-MAX_BUOYANCY_FORCE,
		MAX_BUOYANCY_FORCE
	)
	return Vector3(0.0, force_y, 0.0)


## Computes normalized 2D ray reflection d - 2 * dot(d, n) * n, zero-safe for degenerate/non-finite inputs.
func compute_reflected_ray(incoming_dir: Vector2, normal: Vector2) -> Vector2:
	if not incoming_dir.is_finite() or not normal.is_finite():
		return Vector2.ZERO
	var in_len: float = incoming_dir.length()
	var n_len: float = normal.length()
	if in_len < REFLECT_DIR_EPSILON or n_len < REFLECT_DIR_EPSILON:
		return Vector2.ZERO
	var d: Vector2 = incoming_dir / in_len
	var n: Vector2 = normal / n_len
	var reflected: Vector2 = d - 2.0 * d.dot(n) * n
	if not reflected.is_finite() or reflected.length() < REFLECT_DIR_EPSILON:
		return Vector2.ZERO
	return reflected.normalized()


## Computes 2.5D aerodynamic wind force F_w = clamp(W * A * k, -180, 180) * normalize(flow_dir).
func compute_wind_force(area: float, flow_dir: Vector2 = Vector2(0.0, 1.0)) -> Vector3:
	if (
		not is_finite(area)
		or area <= 0.0
		or not flow_dir.is_finite()
		or flow_dir.length_squared() < REFLECT_DIR_EPSILON
	):
		return Vector3.ZERO
	var dir_n: Vector2 = flow_dir.normalized()
	var mag: float = clampf(wind_power * area * WIND_AREA_GAIN, -MAX_WIND_FORCE, MAX_WIND_FORCE)
	return Vector3(dir_n.x * mag, dir_n.y * mag, 0.0)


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
	var unit_n: String = _tr("unit.n", "Н")
	var unit_mps: String = _tr("unit.mps", "м/с")
	var unit_mps2: String = _tr("unit.mps2", "м/с²")
	var unit_kg: String = _tr("unit.kg", "кг")
	var unit_kgmps: String = _tr("unit.kgmps", "кг*м/с")
	match law_name:
		"gravity":
			var m_eff: float = get_effective_hero_mass()
			if formula_hack_enabled and is_var_swapped("gravity_uses_speed"):
				var g_scale: float = get_effective_hero_gravity_scale(sample_speed)
				var fg_speed: float = m_eff * gravity * g_scale
				return {
					"symbol": "g",
					"formula": "F_g = v · g (%.1f %s, %.1f %s)" % [sample_speed, unit_mps, fg_speed, unit_n],
					"value_text": "%.1f" % gravity,
					"unit": unit_mps2,
				}
			if formula_hack_enabled and is_var_struck("mass_in_gravity"):
				var g_scale: float = get_effective_hero_gravity_scale(sample_speed)
				var fg_struck: float = m_eff * gravity * g_scale
				return {
					"symbol": "g",
					"formula": "F_g = [X m] · g = %.1f %s" % [fg_struck, unit_n],
					"value_text": "%.1f" % gravity,
					"unit": unit_mps2,
				}
			var fg: float = m_eff * gravity
			return {
				"symbol": "g",
				"formula": "F_g = m · g = %.1f · %.1f = %.1f %s" % [m_eff, gravity, fg, unit_n],
				"value_text": "%.1f" % gravity,
				"unit": unit_mps2,
			}
		"elasticity":
			var v_after: float = -elasticity * sample_speed
			return {
				"symbol": "e",
				"formula": "v' = -e · v = -%.2f · %.1f = %.2f %s" % [elasticity, sample_speed, v_after, unit_mps],
				"value_text": "%.2f" % elasticity,
				"unit": "",
			}
		"friction":
			var fric_sym: String = _tr("formula.fric_sym", "F_тр")
			if formula_hack_enabled and is_var_struck("friction_mu"):
				return {
					"symbol": "μ",
					"formula": "%s = [X mu] · N = 0.0 %s" % [fric_sym, unit_n],
					"value_text": "0.00",
					"unit": "",
				}
			var f_fric: float = friction * sample_normal
			return {
				"symbol": "μ",
				"formula": "%s = μ · N = %.2f · %.1f = %.1f %s" % [fric_sym, friction, sample_normal, f_fric, unit_n],
				"value_text": "%.2f" % friction,
				"unit": "",
			}
		"hero_mass":
			var m_eff: float = get_effective_hero_mass()
			var momentum: float = m_eff * sample_speed
			if formula_hack_enabled and is_var_swapped("mass_uses_magnet"):
				return {
					"symbol": "m",
					"formula": "m = |B| = %.1f %s (p = %.1f %s)" % [m_eff, unit_kg, momentum, unit_kgmps],
					"value_text": "%.1f" % m_eff,
					"unit": unit_kg,
				}
			return {
				"symbol": "m",
				"formula": "p = m · v = %.1f · %.1f = %.1f %s" % [m_eff, sample_speed, momentum, unit_kgmps],
				"value_text": "%.1f" % m_eff,
				"unit": unit_kg,
			}
		"magnetic_field":
			var mode: String = _tr("formula.off", "выкл")
			if magnetic_field > MAGNETIC_EPSILON:
				mode = _tr("formula.attract", "притяжение")
			elif magnetic_field < -MAGNETIC_EPSILON:
				mode = _tr("formula.repel", "отталкивание")
			return {
				"symbol": "B",
				"formula": "F_B ~ B · q / r² (%+.2f, %s)" % [magnetic_field, mode],
				"value_text": "%+.2f" % magnetic_field,
				"unit": _tr("unit.tesla", "Тл"),
			}
		"fluid_density":
			var fa: float = fluid_density * gravity * 1.0
			return {
				"symbol": "ρ",
				"formula": "F_A = ρ · g · V = %.2f · %.1f · 1.0 = %.1f %s" % [fluid_density, gravity, fa, unit_n],
				"value_text": "%.2f" % fluid_density,
				"unit": _tr("unit.density", "т/м³"),
			}
		"mirror_angle":
			return {
				"symbol": "θ",
				"formula": "α = β, %s θ = %+.1f°" % [_tr("formula.mirror_turn", "поворот зеркал"), mirror_angle],
				"value_text": "%+.1f" % mirror_angle,
				"unit": "°",
			}
		"wind_power":
			return {
				"symbol": "W",
				"formula": "F_w = k · W · A = %+.1f · %.1f = %+.1f %s" % [wind_power, 1.0, wind_power * WIND_AREA_GAIN, unit_n],
				"value_text": "%+.1f" % wind_power,
				"unit": unit_mps,
			}
		"time_scale":
			var dt_sym: String = _tr("formula.dt_label", "dt")
			return {
				"symbol": dt_sym,
				"formula": "t' = %s · t = %.2fx" % [dt_sym, time_scale],
				"value_text": "%.2f" % time_scale,
				"unit": "x",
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


func _tr(key: String, fallback: String) -> String:
	var tree: SceneTree = get_tree() if is_inside_tree() else Engine.get_main_loop() as SceneTree
	if tree != null and tree.root != null:
		var loc: Node = tree.root.get_node_or_null("Localization")
		if loc != null and loc.has_method("tr_key"):
			return str(loc.call("tr_key", key, fallback))
	return fallback


func _clamp_finite(value: float, min_val: float, max_val: float, fallback: float) -> float:
	if not is_finite(value):
		return fallback
	return clampf(value, min_val, max_val)


func _has_any_difference(
	target_gravity: float,
	target_elasticity: float,
	target_friction: float,
	target_mass: float,
	target_magnetic: float,
	target_fluid_density: float,
	target_mirror_angle: float,
	target_wind_power: float,
	target_time_scale: float
) -> bool:
	return (
		absf(gravity - target_gravity) > CHANGE_EPSILON
		or absf(elasticity - target_elasticity) > CHANGE_EPSILON
		or absf(friction - target_friction) > CHANGE_EPSILON
		or absf(hero_mass - target_mass) > CHANGE_EPSILON
		or absf(magnetic_field - target_magnetic) > CHANGE_EPSILON
		or absf(fluid_density - target_fluid_density) > CHANGE_EPSILON
		or absf(mirror_angle - target_mirror_angle) > CHANGE_EPSILON
		or absf(wind_power - target_wind_power) > CHANGE_EPSILON
		or absf(time_scale - target_time_scale) > CHANGE_EPSILON
	)
