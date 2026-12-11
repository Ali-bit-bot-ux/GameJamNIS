extends TestCase

const PHYSICS_LAWS_PATH: String = "res://scripts/core/physics_laws.gd"


func run_tests(tree: SceneTree) -> void:
	var laws_script: GDScript = load(PHYSICS_LAWS_PATH) as GDScript
	assert_not_null(laws_script, "PhysicsLaws script should load at %s" % PHYSICS_LAWS_PATH)
	if laws_script == null:
		return

	var laws: Variant = laws_script.new()
	assert_not_null(laws, "PhysicsLawsScript instance should be created")
	if laws == null:
		return

	# Verify autoload exists on SceneTree root and matches PhysicsLawsScript
	var autoload_node: Node = tree.root.get_node_or_null("PhysicsLaws")
	assert_not_null(autoload_node, "PhysicsLaws autoload should be registered under SceneTree root")
	assert_true(autoload_node is PhysicsLawsScript, "PhysicsLaws autoload must be an instance of PhysicsLawsScript")

	var typed_instance: PhysicsLawsScript = PhysicsLawsScript.new()
	assert_not_null(typed_instance, "PhysicsLawsScript.new() should succeed via global class_name")
	typed_instance.free()

	_test_defaults_and_constants(laws)
	_test_clamping_bounds(laws)
	_test_laws_changed_signal_and_reset(laws)
	_test_configure_for_chapter(laws)
	_test_compute_gravity_force(laws)
	_test_compute_impact_impulse(laws)
	_test_compute_magnetic_force(laws)
	_test_compute_buoyancy_force(laws)
	_test_compute_reflected_ray(laws)
	_test_clamp_linear_velocity(laws)
	_test_get_formula_readout(laws)
	_test_apply_to_world_safe(laws, tree)
	_test_apply_to_physics_material(laws)

	if laws is Node:
		(laws as Node).free()


func _test_defaults_and_constants(laws: Object) -> void:
	assert_approx(float(laws.get("gravity")), 9.8, 0.0001, "Default gravity should be 9.8")
	assert_approx(float(laws.get("elasticity")), 0.35, 0.0001, "Default elasticity should be 0.35")
	assert_approx(float(laws.get("friction")), 0.55, 0.0001, "Default friction should be 0.55")
	assert_approx(float(laws.get("hero_mass")), 2.0, 0.0001, "Default hero_mass should be 2.0")
	assert_approx(float(laws.get("magnetic_field")), 0.0, 0.0001, "Default magnetic_field should be 0.0")
	assert_approx(float(laws.get("fluid_density")), 1.0, 0.0001, "Default fluid_density should be 1.0")
	assert_approx(float(laws.get("mirror_angle")), 0.0, 0.0001, "Default mirror_angle should be 0.0")
	assert_approx(float(laws.get("MAX_LINEAR_SPEED")), 32.0, 0.0001, "MAX_LINEAR_SPEED constant should be 32.0")
	assert_approx(float(laws.get("MIN_FLUID_DENSITY")), 0.0, 0.0001, "MIN_FLUID_DENSITY should be 0.0")
	assert_approx(float(laws.get("MAX_FLUID_DENSITY")), 4.0, 0.0001, "MAX_FLUID_DENSITY should be 4.0")
	assert_approx(float(laws.get("DEFAULT_FLUID_DENSITY")), 1.0, 0.0001, "DEFAULT_FLUID_DENSITY should be 1.0")
	assert_approx(float(laws.get("MAX_BUOYANCY_FORCE")), 250.0, 0.0001, "MAX_BUOYANCY_FORCE should be 250.0")
	assert_approx(float(laws.get("MIN_MIRROR_ANGLE")), -60.0, 0.0001, "MIN_MIRROR_ANGLE should be -60.0")
	assert_approx(float(laws.get("MAX_MIRROR_ANGLE")), 60.0, 0.0001, "MAX_MIRROR_ANGLE should be 60.0")
	assert_approx(float(laws.get("DEFAULT_MIRROR_ANGLE")), 0.0, 0.0001, "DEFAULT_MIRROR_ANGLE should be 0.0")


func _test_clamping_bounds(laws: Object) -> void:
	laws.set("gravity", -100.0)
	assert_approx(float(laws.get("gravity")), -15.0, 0.0001, "gravity should clamp to min -15.0")
	laws.set("gravity", 100.0)
	assert_approx(float(laws.get("gravity")), 25.0, 0.0001, "gravity should clamp to max 25.0")

	laws.set("elasticity", -1.5)
	assert_approx(float(laws.get("elasticity")), 0.0, 0.0001, "elasticity should clamp to min 0.0")
	laws.set("elasticity", 2.0)
	assert_approx(float(laws.get("elasticity")), 0.98, 0.0001, "elasticity should clamp to max 0.98")

	laws.set("friction", -0.5)
	assert_approx(float(laws.get("friction")), 0.0, 0.0001, "friction should clamp to min 0.0")
	laws.set("friction", 5.0)
	assert_approx(float(laws.get("friction")), 1.0, 0.0001, "friction should clamp to max 1.0")

	laws.set("hero_mass", 0.01)
	assert_approx(float(laws.get("hero_mass")), 0.5, 0.0001, "hero_mass should clamp to min 0.5")
	laws.set("hero_mass", 50.0)
	assert_approx(float(laws.get("hero_mass")), 10.0, 0.0001, "hero_mass should clamp to max 10.0")

	laws.set("magnetic_field", -5.0)
	assert_approx(float(laws.get("magnetic_field")), -1.0, 0.0001, "magnetic_field should clamp to min -1.0")
	laws.set("magnetic_field", 5.0)
	assert_approx(float(laws.get("magnetic_field")), 1.0, 0.0001, "magnetic_field should clamp to max 1.0")

	laws.set("fluid_density", -2.0)
	assert_approx(float(laws.get("fluid_density")), 0.0, 0.0001, "fluid_density should clamp to min 0.0")
	laws.set("fluid_density", 12.0)
	assert_approx(float(laws.get("fluid_density")), 4.0, 0.0001, "fluid_density should clamp to max 4.0")
	laws.set("fluid_density", 2.25)
	laws.set("fluid_density", NAN)
	assert_approx(float(laws.get("fluid_density")), 2.25, 0.0001, "fluid_density NAN must fall back cleanly")
	laws.set("fluid_density", INF)
	assert_approx(float(laws.get("fluid_density")), 2.25, 0.0001, "fluid_density INF must fall back cleanly")
	laws.set("fluid_density", -INF)
	assert_approx(float(laws.get("fluid_density")), 2.25, 0.0001, "fluid_density -INF must fall back cleanly")

	laws.set("mirror_angle", -120.0)
	assert_approx(float(laws.get("mirror_angle")), -60.0, 0.0001, "mirror_angle should clamp to min -60.0")
	laws.set("mirror_angle", 120.0)
	assert_approx(float(laws.get("mirror_angle")), 60.0, 0.0001, "mirror_angle should clamp to max 60.0")
	laws.set("mirror_angle", 18.5)
	laws.set("mirror_angle", NAN)
	assert_approx(float(laws.get("mirror_angle")), 18.5, 0.0001, "mirror_angle NAN must fall back cleanly")
	laws.set("mirror_angle", INF)
	assert_approx(float(laws.get("mirror_angle")), 18.5, 0.0001, "mirror_angle INF must fall back cleanly")
	laws.set("mirror_angle", -INF)
	assert_approx(float(laws.get("mirror_angle")), 18.5, 0.0001, "mirror_angle -INF must fall back cleanly")

	laws.call("reset_to_defaults")


func _test_laws_changed_signal_and_reset(laws: Object) -> void:
	laws.call("reset_to_defaults")
	var emit_counter: Dictionary = {"count": 0}
	var on_changed: Callable = func() -> void:
		emit_counter["count"] = int(emit_counter["count"]) + 1

	assert_true(laws.has_signal("laws_changed"), "PhysicsLaws should define laws_changed signal")
	laws.connect("laws_changed", on_changed)

	# Setting same default values should NOT emit
	laws.set("gravity", 9.8)
	laws.set("elasticity", 0.35)
	laws.set("friction", 0.55)
	laws.set("hero_mass", 2.0)
	laws.set("magnetic_field", 0.0)
	laws.set("fluid_density", 1.0)
	laws.set("mirror_angle", 0.0)
	assert_eq(int(emit_counter["count"]), 0, "Setting identical values must not emit laws_changed")

	# Resetting when already at defaults should NOT emit
	laws.call("reset_to_defaults")
	assert_eq(int(emit_counter["count"]), 0, "reset_to_defaults when already default must not emit")

	# Changing gravity emits once
	laws.set("gravity", -5.0)
	assert_eq(int(emit_counter["count"]), 1, "Changing gravity should emit laws_changed")

	# Setting identical value (within epsilon) does NOT emit
	laws.set("gravity", -5.0)
	laws.set("gravity", -5.0 + 0.000001)
	assert_eq(int(emit_counter["count"]), 1, "Setting same gravity within epsilon must not emit")

	# Clamped value that doesn't change current value should NOT emit
	laws.set("elasticity", 0.98)
	assert_eq(int(emit_counter["count"]), 2, "Changing elasticity should emit")
	laws.set("elasticity", 5.0)
	assert_eq(int(emit_counter["count"]), 2, "Setting clamped elasticity unchanged must not emit")

	# Resetting from non-default restores all defaults and emits once
	laws.set("friction", 0.1)
	laws.set("hero_mass", 8.0)
	laws.set("magnetic_field", -0.75)
	laws.set("fluid_density", 3.2)
	laws.set("mirror_angle", -45.0)
	var before_reset_count: int = int(emit_counter["count"])
	laws.call("reset_to_defaults")
	assert_eq(int(emit_counter["count"]), before_reset_count + 1, "reset_to_defaults should emit once when values differed")
	assert_approx(float(laws.get("gravity")), 9.8, 0.0001, "reset_to_defaults restores gravity")
	assert_approx(float(laws.get("elasticity")), 0.35, 0.0001, "reset_to_defaults restores elasticity")
	assert_approx(float(laws.get("friction")), 0.55, 0.0001, "reset_to_defaults restores friction")
	assert_approx(float(laws.get("hero_mass")), 2.0, 0.0001, "reset_to_defaults restores hero_mass")
	assert_approx(float(laws.get("magnetic_field")), 0.0, 0.0001, "reset_to_defaults restores magnetic_field")
	assert_approx(float(laws.get("fluid_density")), 1.0, 0.0001, "reset_to_defaults restores fluid_density")
	assert_approx(float(laws.get("mirror_angle")), 0.0, 0.0001, "reset_to_defaults restores mirror_angle")

	# Resetting when only fluid_density differs must still emit and restore
	laws.set("fluid_density", 2.8)
	var only_rho_before: int = int(emit_counter["count"])
	laws.call("reset_to_defaults")
	assert_eq(int(emit_counter["count"]), only_rho_before + 1, "reset_to_defaults emits when only fluid_density differs")
	assert_approx(float(laws.get("fluid_density")), 1.0, 0.0001, "fluid_density restored to 1.0")

	# Resetting when only mirror_angle differs must still emit and restore
	laws.set("mirror_angle", 30.0)
	var only_theta_before: int = int(emit_counter["count"])
	laws.call("reset_to_defaults")
	assert_eq(int(emit_counter["count"]), only_theta_before + 1, "reset_to_defaults emits when only mirror_angle differs")
	assert_approx(float(laws.get("mirror_angle")), 0.0, 0.0001, "mirror_angle restored to 0.0")

	laws.disconnect("laws_changed", on_changed)


func _test_configure_for_chapter(laws: Object) -> void:
	var ch1: PackedStringArray = laws.call("configure_for_chapter", "chapter_1")
	assert_eq(ch1, PackedStringArray(["gravity", "elasticity"]), "chapter_1 active_laws mismatch")
	assert_eq(laws.get("active_laws"), PackedStringArray(["gravity", "elasticity"]), "active_laws property mismatch for chapter_1")
	assert_true(bool(laws.call("is_law_active", "gravity")), "gravity should be active in chapter_1")
	assert_false(bool(laws.call("is_law_active", "magnetic_field")), "magnetic_field should not be active in chapter_1")

	var ch2: PackedStringArray = laws.call("configure_for_chapter", "chapter_2")
	assert_eq(ch2, PackedStringArray(["friction", "hero_mass"]), "chapter_2 active_laws mismatch")
	assert_eq(laws.get("active_laws"), PackedStringArray(["friction", "hero_mass"]), "active_laws property mismatch for chapter_2")

	var ch3: PackedStringArray = laws.call("configure_for_chapter", "chapter_3")
	assert_eq(ch3, PackedStringArray(["magnetic_field", "gravity", "friction", "hero_mass"]), "chapter_3 active_laws mismatch")

	var ch4: PackedStringArray = laws.call("configure_for_chapter", "chapter_4")
	assert_eq(ch4, PackedStringArray(["fluid_density", "hero_mass", "gravity"]), "chapter_4 active_laws mismatch")
	assert_true(bool(laws.call("is_law_active", "fluid_density")), "fluid_density should be active in chapter_4")
	assert_false(bool(laws.call("is_law_active", "mirror_angle")), "mirror_angle should not be active in chapter_4")

	var ch5: PackedStringArray = laws.call("configure_for_chapter", "chapter_5")
	assert_eq(ch5, PackedStringArray(["mirror_angle", "hero_mass", "magnetic_field", "gravity"]), "chapter_5 active_laws mismatch")
	assert_true(bool(laws.call("is_law_active", "mirror_angle")), "mirror_angle should be active in chapter_5")
	assert_false(bool(laws.call("is_law_active", "fluid_density")), "fluid_density should not be active in chapter_5")

	var expected_all_seven: PackedStringArray = PackedStringArray([
		"gravity",
		"elasticity",
		"friction",
		"hero_mass",
		"magnetic_field",
		"fluid_density",
		"mirror_angle",
	])
	var ch6: PackedStringArray = laws.call("configure_for_chapter", "chapter_6")
	assert_eq(ch6, expected_all_seven, "chapter_6 active_laws mismatch")

	var sb: PackedStringArray = laws.call("configure_for_chapter", "sandbox")
	assert_eq(sb, expected_all_seven, "sandbox active_laws mismatch")


func _test_compute_gravity_force(laws: Object) -> void:
	laws.set("gravity", 9.8)
	var f_down: Vector3 = laws.call("compute_gravity_force", 2.0)
	assert_approx(f_down.x, 0.0, 0.0001, "Gravity force X should be 0")
	assert_approx(f_down.y, -19.6, 0.001, "Gravity force Y should be -19.6 for m=2, g=9.8")
	assert_approx(f_down.z, 0.0, 0.0001, "Gravity force Z should be 0")

	laws.set("gravity", -10.0)
	var f_up: Vector3 = laws.call("compute_gravity_force", 3.0)
	assert_approx(f_up.y, 30.0, 0.001, "Anti-gravity (g=-10) should produce +30.0 upward force")
	assert_gt(f_up.y, 0.0, "Negative gravity must produce positive Y force")

	laws.set("gravity", 0.0)
	var f_zero: Vector3 = laws.call("compute_gravity_force", 5.0)
	assert_approx(f_zero.length(), 0.0, 0.0001, "Zero gravity should produce zero force")

	laws.call("reset_to_defaults")


func _test_compute_impact_impulse(laws: Object) -> void:
	var p1: float = float(laws.call("compute_impact_impulse", 2.0, 5.0))
	assert_approx(p1, 10.0, 0.0001, "Impulse for m=2, v=5 should be 10.0")

	var p2: float = float(laws.call("compute_impact_impulse", 4.0, -7.5))
	assert_approx(p2, 30.0, 0.0001, "Impulse uses abs(relative_speed), m=4, v=-7.5 -> 30.0")

	var p3: float = float(laws.call("compute_impact_impulse", -1.0, 5.0))
	assert_approx(p3, 0.0, 0.0001, "Negative mass impulse should clamp to 0.0")


func _test_compute_magnetic_force(laws: Object) -> void:
	var coil_pos: Vector3 = Vector3(4.0, 2.0, 0.0)
	var target_pos: Vector3 = Vector3(1.0, 2.0, 5.0) # Z offset ignored for 2.5D XY

	# Near-zero magnetic field -> Vector3.ZERO
	laws.set("magnetic_field", 0.005)
	var f_off: Vector3 = laws.call("compute_magnetic_force", coil_pos, target_pos, 1.0, 40.0, 10.0)
	assert_approx(f_off.length(), 0.0, 0.0001, "Magnetic force should be zero when |B| < 0.01")

	# Out of range -> Vector3.ZERO
	laws.set("magnetic_field", 1.0)
	var f_far: Vector3 = laws.call("compute_magnetic_force", coil_pos, Vector3(20.0, 2.0, 0.0), 1.0, 40.0, 10.0)
	assert_approx(f_far.length(), 0.0, 0.0001, "Magnetic force should be zero when XY distance > max_range")

	# Too close (< 0.001) -> Vector3.ZERO
	var f_same: Vector3 = laws.call("compute_magnetic_force", coil_pos, Vector3(4.0, 2.0, 9.0), 1.0, 40.0, 10.0)
	assert_approx(f_same.length(), 0.0, 0.0001, "Magnetic force should be zero when XY distance < 0.001")

	# Attract when magnetic_field * polarity_sign > 0 (target at x=1, coil at x=4 -> +X pull)
	laws.set("magnetic_field", 0.8)
	var f_attract: Vector3 = laws.call("compute_magnetic_force", coil_pos, target_pos, 1.0, 50.0, 10.0)
	assert_gt(f_attract.x, 0.0, "Positive B * polarity_sign should pull target toward coil (+X)")
	assert_approx(f_attract.y, 0.0, 0.0001, "Aligned on Y should yield 0 Y force")
	assert_approx(f_attract.z, 0.0, 0.0001, "Magnetic force Z must always be 0.0")

	# Push when magnetic_field * polarity_sign < 0 (e.g. negative B with +polarity)
	laws.set("magnetic_field", -0.8)
	var f_push: Vector3 = laws.call("compute_magnetic_force", coil_pos, target_pos, 1.0, 50.0, 10.0)
	assert_lt(f_push.x, 0.0, "Negative B * polarity_sign should push target away from coil (-X)")
	assert_approx(f_push.x, -f_attract.x, 0.001, "Opposite polarity should invert force vector")

	# Two negatives -> positive product -> attract
	var f_double_neg: Vector3 = laws.call("compute_magnetic_force", coil_pos, target_pos, -1.0, 50.0, 10.0)
	assert_gt(f_double_neg.x, 0.0, "Negative B * negative polarity_sign > 0 should attract")

	# Inverse-square falloff: closer target experiences stronger force than further target
	laws.set("magnetic_field", 1.0)
	var f_near: Vector3 = laws.call("compute_magnetic_force", coil_pos, Vector3(3.0, 2.0, 0.0), 1.0, 50.0, 10.0) # dist = 1
	var f_mid: Vector3 = laws.call("compute_magnetic_force", coil_pos, Vector3(1.0, 2.0, 0.0), 1.0, 50.0, 10.0)  # dist = 3
	assert_gt(f_near.length(), f_mid.length(), "Magnetic force should fall off with distance")
	# Exact ratio check for 1 / (d^2 + 0.6): (9 + 0.6) / (1 + 0.6) = 9.6 / 1.6 = 6.0
	assert_approx(f_near.length() / f_mid.length(), 6.0, 0.01, "Falloff should follow 1/(dist^2 + 0.6)")

	# Clamped maximum magnitude <= 120.0
	var f_huge: Vector3 = laws.call("compute_magnetic_force", coil_pos, Vector3(3.99, 2.0, 0.0), 1.0, 5000.0, 10.0)
	assert_true(f_huge.length() <= 120.001, "Magnetic force magnitude must be clamped <= 120.0")
	assert_approx(f_huge.z, 0.0, 0.0001, "Clamped magnetic force Z must be 0.0")

	laws.call("reset_to_defaults")


func _test_compute_buoyancy_force(laws: Object) -> void:
	laws.set("fluid_density", 2.0)
	laws.set("gravity", 10.0)

	var fb_full: Vector3 = laws.call("compute_buoyancy_force", 1.5, 1.0)
	assert_approx(fb_full.x, 0.0, 0.0001, "Buoyancy X must be 0.0")
	assert_approx(fb_full.y, 30.0, 0.001, "Buoyancy Y must be rho*g*V = 2*10*1.5 = 30.0")
	assert_approx(fb_full.z, 0.0, 0.0001, "Buoyancy Z must be 0.0")
	assert_gt(fb_full.y, 0.0, "Positive gravity and fluid_density must push upward (+Y)")

	var fb_half: Vector3 = laws.call("compute_buoyancy_force", 1.5, 0.5)
	assert_approx(fb_half.y, 15.0, 0.001, "Half submerged should yield half buoyancy force")

	var fb_clamped_frac_hi: Vector3 = laws.call("compute_buoyancy_force", 1.5, 3.0)
	assert_approx(fb_clamped_frac_hi.y, 30.0, 0.001, "submerged_fraction > 1.0 must clamp to 1.0")

	var fb_clamped_frac_lo: Vector3 = laws.call("compute_buoyancy_force", 1.5, -0.5)
	assert_approx(fb_clamped_frac_lo.length(), 0.0, 0.0001, "submerged_fraction < 0.0 must clamp to 0.0")

	# Anti-gravity inversion: g < 0 flips buoyancy downward
	laws.set("gravity", -10.0)
	var fb_inverted: Vector3 = laws.call("compute_buoyancy_force", 1.5, 1.0)
	assert_lt(fb_inverted.y, 0.0, "Negative gravity (g < 0) must flip buoyancy downward (-Y)")
	assert_approx(fb_inverted.y, -30.0, 0.001, "Inverted buoyancy must equal -30.0")

	# Clamped to [-250.0, 250.0]
	laws.set("fluid_density", 4.0)
	laws.set("gravity", 25.0)
	var fb_max: Vector3 = laws.call("compute_buoyancy_force", 10.0, 1.0)
	assert_approx(fb_max.y, 250.0, 0.001, "Buoyancy must clamp to +250.0")

	laws.set("gravity", -15.0)
	var fb_min: Vector3 = laws.call("compute_buoyancy_force", 10.0, 1.0)
	assert_approx(fb_min.y, -250.0, 0.001, "Inverted buoyancy must clamp to -250.0")

	# Invalid / zero volume and non-finite guards
	assert_eq(laws.call("compute_buoyancy_force", 0.0, 1.0), Vector3.ZERO, "Zero volume returns Vector3.ZERO")
	assert_eq(laws.call("compute_buoyancy_force", -2.0, 1.0), Vector3.ZERO, "Negative volume returns Vector3.ZERO")
	assert_eq(laws.call("compute_buoyancy_force", NAN, 1.0), Vector3.ZERO, "NAN volume returns Vector3.ZERO")
	assert_eq(laws.call("compute_buoyancy_force", INF, 1.0), Vector3.ZERO, "INF volume returns Vector3.ZERO")
	assert_eq(laws.call("compute_buoyancy_force", 1.0, NAN), Vector3.ZERO, "NAN submerged_fraction returns Vector3.ZERO")
	assert_eq(laws.call("compute_buoyancy_force", 1.0, INF), Vector3.ZERO, "INF submerged_fraction returns Vector3.ZERO")

	laws.call("reset_to_defaults")


func _test_compute_reflected_ray(laws: Object) -> void:
	# Exact 45-degree mirror reflection: (1, 0) off (-1/sqrt(2), 1/sqrt(2)) -> (0, 1)
	var inv_sqrt2: float = 1.0 / sqrt(2.0)
	var r1: Vector2 = laws.call("compute_reflected_ray", Vector2(1.0, 0.0), Vector2(-inv_sqrt2, inv_sqrt2))
	assert_approx(r1.x, 0.0, 0.0001, "Reflected X of (1,0) off (-1/sqrt2, 1/sqrt2) must be 0.0")
	assert_approx(r1.y, 1.0, 0.0001, "Reflected Y of (1,0) off (-1/sqrt2, 1/sqrt2) must be 1.0")
	assert_approx(r1.length(), 1.0, 0.0001, "Reflected ray must be unit length")

	# Head-on reflection: (1, 0) off (-1, 0) -> (-1, 0)
	var r2: Vector2 = laws.call("compute_reflected_ray", Vector2(1.0, 0.0), Vector2(-1.0, 0.0))
	assert_approx(r2.x, -1.0, 0.0001, "Head-on reflection X must be -1.0")
	assert_approx(r2.y, 0.0, 0.0001, "Head-on reflection Y must be 0.0")

	# Non-unit inputs normalize properly
	var r3: Vector2 = laws.call("compute_reflected_ray", Vector2(5.0, 0.0), Vector2(-3.0, 3.0))
	assert_approx(r3.x, 0.0, 0.0001, "Unnormalized inputs must still reflect to (0, 1) X")
	assert_approx(r3.y, 1.0, 0.0001, "Unnormalized inputs must still reflect to (0, 1) Y")

	# Zero-safe and non-finite guards
	assert_eq(laws.call("compute_reflected_ray", Vector2.ZERO, Vector2(0.0, 1.0)), Vector2.ZERO, "Zero incoming returns Vector2.ZERO")
	assert_eq(laws.call("compute_reflected_ray", Vector2(1.0, 0.0), Vector2.ZERO), Vector2.ZERO, "Zero normal returns Vector2.ZERO")
	assert_eq(laws.call("compute_reflected_ray", Vector2(0.00001, 0.0), Vector2(0.0, 1.0)), Vector2.ZERO, "Tiny incoming returns Vector2.ZERO")
	assert_eq(laws.call("compute_reflected_ray", Vector2(INF, 0.0), Vector2(0.0, 1.0)), Vector2.ZERO, "INF incoming returns Vector2.ZERO")
	assert_eq(laws.call("compute_reflected_ray", Vector2(1.0, 0.0), Vector2(NAN, 1.0)), Vector2.ZERO, "NAN normal returns Vector2.ZERO")


func _test_clamp_linear_velocity(laws: Object) -> void:
	var v_small: Vector3 = laws.call("clamp_linear_velocity", Vector3(3.0, -4.0, 9.5))
	assert_approx(v_small.x, 3.0, 0.0001, "Small XY velocity X preserved")
	assert_approx(v_small.y, -4.0, 0.0001, "Small XY velocity Y preserved")
	assert_approx(v_small.z, 0.0, 0.0001, "Velocity Z must be zeroed")

	var v_large: Vector3 = laws.call("clamp_linear_velocity", Vector3(30.0, 40.0, -12.0))
	assert_approx(v_large.z, 0.0, 0.0001, "Clamped velocity Z must be zeroed")
	assert_approx(v_large.length(), 32.0, 0.001, "XY speed must clamp to MAX_LINEAR_SPEED (32.0)")
	assert_approx(v_large.x, 32.0 * 0.6, 0.001, "Clamped velocity X preserves direction")
	assert_approx(v_large.y, 32.0 * 0.8, 0.001, "Clamped velocity Y preserves direction")

	assert_eq(laws.call("clamp_linear_velocity", Vector3(INF, 0.0, 0.0)), Vector3.ZERO, "INF velocity clamps to ZERO")
	assert_eq(laws.call("compute_gravity_force", INF), Vector3.ZERO, "INF mass gravity force returns ZERO")
	assert_approx(float(laws.call("compute_impact_impulse", INF, 5.0)), 0.0, 0.0001, "INF mass impact impulse returns 0.0")


func _test_get_formula_readout(laws: Object) -> void:
	laws.call("reset_to_defaults")
	var law_names: Array[String] = [
		"gravity",
		"elasticity",
		"friction",
		"hero_mass",
		"magnetic_field",
		"fluid_density",
		"mirror_angle",
	]
	var forbidden_glyphs: Array[String] = ["→", "←", "↑", "▾", "∝", "★", "☆"]
	for law_name: String in law_names:
		var readout: Dictionary = laws.call("get_formula_readout", law_name, 4.0, 19.6)
		assert_true(readout.has("symbol"), "%s readout missing symbol" % law_name)
		assert_true(readout.has("formula"), "%s readout missing formula" % law_name)
		assert_true(readout.has("value_text"), "%s readout missing value_text" % law_name)
		assert_true(readout.has("unit"), "%s readout missing unit" % law_name)
		assert_false(str(readout["symbol"]).is_empty(), "%s symbol should not be empty" % law_name)
		assert_false(str(readout["formula"]).is_empty(), "%s formula should not be empty" % law_name)
		assert_false(str(readout["value_text"]).is_empty(), "%s value_text should not be empty" % law_name)
		if law_name == "fluid_density" or law_name == "mirror_angle":
			assert_false(str(readout["unit"]).is_empty(), "%s unit should not be empty" % law_name)
		for field: String in ["symbol", "formula", "value_text", "unit"]:
			var txt: String = str(readout[field])
			for bad: String in forbidden_glyphs:
				assert_false(txt.contains(bad), "%s.%s must not contain tofu glyph '%s'" % [law_name, field, bad])

	# Live numeric update check
	laws.set("gravity", -10.0)
	laws.set("hero_mass", 5.0)
	var updated_g: Dictionary = laws.call("get_formula_readout", "gravity", 4.0, 19.6)
	assert_true(str(updated_g["value_text"]).contains("-10.0"), "Updated gravity value_text should reflect -10.0")
	assert_true(str(updated_g["formula"]).contains("-50.0"), "Updated gravity formula should reflect m*g = -50.0")

	laws.set("fluid_density", 2.5)
	laws.set("gravity", 10.0)
	var updated_rho: Dictionary = laws.call("get_formula_readout", "fluid_density", 4.0, 19.6)
	assert_true(str(updated_rho["value_text"]).contains("2.50"), "Updated fluid_density value_text should reflect 2.50")
	assert_true(str(updated_rho["formula"]).contains("25.0"), "Updated fluid_density formula should reflect rho*g*1 = 25.0")

	laws.set("mirror_angle", -35.5)
	var updated_theta: Dictionary = laws.call("get_formula_readout", "mirror_angle", 4.0, 19.6)
	assert_true(str(updated_theta["value_text"]).contains("-35.5"), "Updated mirror_angle value_text should reflect -35.5")
	assert_true(str(updated_theta["formula"]).contains("-35.5"), "Updated mirror_angle formula should reflect -35.5")

	var unknown_readout: Dictionary = laws.call("get_formula_readout", "unknown_law", 4.0, 19.6)
	assert_eq(str(unknown_readout.get("symbol", "")), "", "Unknown law readout returns empty symbol")
	laws.call("reset_to_defaults")


func _test_apply_to_world_safe(laws: Object, tree: SceneTree) -> void:
	# Must not crash with null World3D
	laws.call("apply_to_world", null)
	# Must work safely with root World3D if present
	if tree.root != null and tree.root.world_3d != null:
		laws.set("gravity", -12.0)
		laws.call("apply_to_world", tree.root.world_3d)
		var space_rid: RID = tree.root.world_3d.space
		if space_rid.is_valid():
			var server_grav: float = float(PhysicsServer3D.area_get_param(space_rid, PhysicsServer3D.AREA_PARAM_GRAVITY))
			var server_vec: Vector3 = PhysicsServer3D.area_get_param(space_rid, PhysicsServer3D.AREA_PARAM_GRAVITY_VECTOR)
			assert_approx(server_grav, 12.0, 0.001, "PhysicsServer3D gravity magnitude should be absf(gravity)")
			assert_approx(server_vec.y, 1.0, 0.001, "PhysicsServer3D gravity vector should point +Y when gravity < 0")
	laws.call("reset_to_defaults")


func _test_apply_to_physics_material(laws: Object) -> void:
	laws.call("apply_to_physics_material", null)
	var mat: PhysicsMaterial = PhysicsMaterial.new()
	laws.set("elasticity", 0.91)
	laws.set("friction", 0.12)
	laws.call("apply_to_physics_material", mat)
	assert_approx(mat.bounce, 0.91, 0.001, "apply_to_physics_material updates bounce")
	assert_approx(mat.friction, 0.12, 0.001, "apply_to_physics_material updates friction")
	laws.call("reset_to_defaults")
