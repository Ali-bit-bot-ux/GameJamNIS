extends TestCase

const HERO_SCENE_PATH: String = "res://scenes/prefabs/hero_ball.tscn"
const BLOCK_SCENE_PATH: String = "res://scenes/prefabs/destructible_block.tscn"
const FLUID_TANK_SCENE_PATH: String = "res://scenes/prefabs/fluid_tank.tscn"
const BUOYANT_RAFT_SCENE_PATH: String = "res://scenes/prefabs/buoyant_raft.tscn"
const LASER_EMITTER_SCENE_PATH: String = "res://scenes/prefabs/laser_emitter.tscn"
const OPTIC_MIRROR_SCENE_PATH: String = "res://scenes/prefabs/optic_mirror.tscn"
const PHOTO_SENSOR_GATE_SCENE_PATH: String = "res://scenes/prefabs/photo_sensor_gate.tscn"
const GAME_HUD_SCENE_PATH: String = "res://scenes/ui/game_hud.tscn"
const VECTOR_OVERLAY_SCRIPT_PATH: String = "res://scripts/ui/force_vector_overlay.gd"
const SANDBOX_SCENE_PATH: String = "res://scenes/chapters/sandbox.tscn"
const DESTRUCTIBLE_SCRIPT_PATH: String = "res://scripts/entities/destructible_block.gd"


func run_tests(tree: SceneTree) -> void:
	await _test_fluid_tank_hero_buoyancy(tree)
	await _test_fluid_tank_buoyant_raft(tree)
	await _test_optic_mirror_angle_and_normal(tree)
	await _test_laser_optics_and_photo_sensor_gate(tree)
	await _test_hud_chapters_and_force_overlay(tree)


func _create_arena(tree: SceneTree, with_floor: bool = true) -> Node3D:
	PhysicsLaws.reset_to_defaults()
	if tree.root != null and tree.root.world_3d != null:
		PhysicsLaws.apply_to_world(tree.root.world_3d)
	_clear_debris_pool()

	var arena := Node3D.new()
	arena.name = "BuoyancyOpticsTestArena"
	tree.root.add_child(arena)

	if with_floor:
		var floor_body := StaticBody3D.new()
		floor_body.name = "TestFloor"
		floor_body.collision_layer = 1
		floor_body.collision_mask = 0
		floor_body.position = Vector3(0.0, -0.5, 0.0)
		var floor_col := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(80.0, 1.0, 4.0)
		floor_col.shape = box
		floor_body.add_child(floor_col)
		arena.add_child(floor_body)

	return arena


func _cleanup_arena(tree: SceneTree, arena: Node3D) -> void:
	_clear_debris_pool()
	if is_instance_valid(arena):
		arena.queue_free()
	await tree.process_frame
	await tree.physics_frame
	PhysicsLaws.reset_to_defaults()
	if tree.root != null and tree.root.world_3d != null:
		PhysicsLaws.apply_to_world(tree.root.world_3d)


func _step_physics(tree: SceneTree, frames: int) -> void:
	for _i in range(frames):
		await tree.physics_frame


func _instantiate_prefab(path: String) -> Node:
	var packed: PackedScene = load(path) as PackedScene
	if packed == null:
		return null
	return packed.instantiate()


func _clear_debris_pool() -> void:
	if ResourceLoader.exists(DESTRUCTIBLE_SCRIPT_PATH):
		var script_res: GDScript = load(DESTRUCTIBLE_SCRIPT_PATH) as GDScript
		if script_res != null and script_res.has_method("clear_all_debris"):
			script_res.call("clear_all_debris")


func _test_fluid_tank_hero_buoyancy(tree: SceneTree) -> void:
	var arena: Node3D = await _create_arena(tree, true)
	var tank: Area3D = _instantiate_prefab(FLUID_TANK_SCENE_PATH) as Area3D
	var hero: RigidBody3D = _instantiate_prefab(HERO_SCENE_PATH) as RigidBody3D
	assert_not_null(tank, "FluidTank prefab should instantiate")
	assert_not_null(hero, "HeroBall prefab should instantiate")
	if tank == null or hero == null:
		await _cleanup_arena(tree, arena)
		return

	assert_not_null(tank.get_script(), "FluidTank must have fluid_tank.gd script attached")
	arena.add_child(tank)
	tank.global_position = Vector3(0.0, 2.0, 0.0) # Y spans [0.0, 4.0]
	arena.add_child(hero)
	hero.global_position = Vector3(0.0, 1.2, 0.0)

	# 1. Mercury (rho=3.5), light hero (m=1.0), normal gravity (9.8): F_A > F_g -> rises
	PhysicsLaws.gravity = 9.8
	PhysicsLaws.hero_mass = 1.0
	PhysicsLaws.fluid_density = 3.5
	await _step_physics(tree, 4)

	var buoyancy_in_raw: Variant = hero.get("current_buoyancy_force")
	assert_true(buoyancy_in_raw is Vector3, "HeroBall must expose current_buoyancy_force: Vector3")
	if buoyancy_in_raw is Vector3:
		var buoyancy_in: Vector3 = buoyancy_in_raw as Vector3
		assert_gt(buoyancy_in.y, 9.8, "Buoyancy force in mercury (rho=3.5) must exceed gravity weight (9.8 N)")

	var start_y_rise: float = hero.global_position.y
	await _step_physics(tree, 24)
	assert_gt(hero.global_position.y, start_y_rise + 0.3, "HeroBall must float upward in FluidTank at fluid_density=3.5, hero_mass=1.0")

	# 2. Ether (rho=0.2), m=1.0 -> sinks
	hero.linear_velocity = Vector3.ZERO
	hero.global_position = Vector3(0.0, 3.0, 0.0)
	PhysicsLaws.fluid_density = 0.2
	await _step_physics(tree, 3)
	var start_y_ether: float = hero.global_position.y
	await _step_physics(tree, 25)
	assert_lt(hero.global_position.y, start_y_ether - 0.3, "HeroBall must sink in FluidTank at fluid_density=0.2")

	# 3. Heavy hero (m=9.0) in water (rho=1.0) -> sinks
	hero.linear_velocity = Vector3.ZERO
	hero.global_position = Vector3(0.0, 3.0, 0.0)
	PhysicsLaws.hero_mass = 9.0
	PhysicsLaws.fluid_density = 1.0
	await _step_physics(tree, 3)
	var start_y_heavy: float = hero.global_position.y
	await _step_physics(tree, 25)
	assert_lt(hero.global_position.y, start_y_heavy - 0.3, "Heavy HeroBall (m=9.0) must sink in water (rho=1.0)")

	# 4. Inverted gravity (g=-10.0, rho=3.5) -> buoyancy flips downward (y < 0.0)
	hero.linear_velocity = Vector3.ZERO
	hero.global_position = Vector3(0.0, 2.0, 0.0)
	PhysicsLaws.hero_mass = 1.0
	PhysicsLaws.gravity = -10.0
	PhysicsLaws.fluid_density = 3.5
	await _step_physics(tree, 5)
	var inv_buoyancy_raw: Variant = hero.get("current_buoyancy_force")
	if inv_buoyancy_raw is Vector3:
		assert_lt((inv_buoyancy_raw as Vector3).y, 0.0, "Inverted gravity (g=-10.0) must invert buoyancy force downward (y < 0)")

	# 5. Exiting FluidTank clears current_buoyancy_force to Vector3.ZERO
	PhysicsLaws.gravity = 9.8
	hero.linear_velocity = Vector3.ZERO
	hero.global_position = Vector3(0.0, 2.0, 0.0)
	await _step_physics(tree, 4)
	var inside_force: Variant = hero.get("current_buoyancy_force")
	if inside_force is Vector3:
		assert_gt((inside_force as Vector3).length(), 0.5, "current_buoyancy_force must be non-zero inside FluidTank")

	hero.global_position = Vector3(10.0, 2.0, 0.0)
	hero.linear_velocity = Vector3.ZERO
	await _step_physics(tree, 5)
	var outside_force: Variant = hero.get("current_buoyancy_force")
	if outside_force is Vector3:
		assert_approx((outside_force as Vector3).length(), 0.0, 0.001, "current_buoyancy_force must reset to Vector3.ZERO after leaving FluidTank")

	await _cleanup_arena(tree, arena)


func _test_fluid_tank_buoyant_raft(tree: SceneTree) -> void:
	var arena: Node3D = await _create_arena(tree, true)
	var tank: Area3D = _instantiate_prefab(FLUID_TANK_SCENE_PATH) as Area3D
	var raft: RigidBody3D = _instantiate_prefab(BUOYANT_RAFT_SCENE_PATH) as RigidBody3D
	assert_not_null(tank, "FluidTank prefab should instantiate")
	assert_not_null(raft, "BuoyantRaft prefab should instantiate")
	if tank == null or raft == null:
		await _cleanup_arena(tree, arena)
		return

	assert_not_null(raft.get_script(), "BuoyantRaft must have buoyant_raft.gd script attached")
	arena.add_child(tank)
	tank.global_position = Vector3(0.0, 2.0, 0.0)
	arena.add_child(raft)
	raft.global_position = Vector3(0.0, 1.3, 0.0)

	# In water (rho=1.0), raft (m=2.2, V=3.2) floats upward
	PhysicsLaws.gravity = 9.8
	PhysicsLaws.fluid_density = 1.0
	await _step_physics(tree, 3)
	var y_water_start: float = raft.global_position.y
	await _step_physics(tree, 28)
	assert_gt(raft.global_position.y, y_water_start + 0.15, "BuoyantRaft must float upward in water (rho=1.0)")

	# In mercury (rho=3.5), raft rises strongly
	raft.linear_velocity = Vector3.ZERO
	raft.angular_velocity = Vector3.ZERO
	raft.rotation = Vector3.ZERO
	raft.global_position = Vector3(0.0, 1.0, 0.0)
	PhysicsLaws.fluid_density = 3.5
	await _step_physics(tree, 3)
	var y_merc_start: float = raft.global_position.y
	await _step_physics(tree, 22)
	assert_gt(raft.global_position.y, y_merc_start + 0.4, "BuoyantRaft must float strongly in mercury (rho=3.5)")

	# In ether (rho=0.2), raft sinks
	raft.linear_velocity = Vector3.ZERO
	raft.angular_velocity = Vector3.ZERO
	raft.rotation = Vector3.ZERO
	raft.global_position = Vector3(0.0, 3.2, 0.0)
	PhysicsLaws.fluid_density = 0.2
	await _step_physics(tree, 3)
	var y_ether_start: float = raft.global_position.y
	await _step_physics(tree, 28)
	assert_lt(raft.global_position.y, y_ether_start - 0.3, "BuoyantRaft must sink in ether (rho=0.2)")

	await _cleanup_arena(tree, arena)


func _test_optic_mirror_angle_and_normal(tree: SceneTree) -> void:
	var arena: Node3D = await _create_arena(tree, false)
	var mirror: Node3D = _instantiate_prefab(OPTIC_MIRROR_SCENE_PATH) as Node3D
	assert_not_null(mirror, "OpticMirror prefab should instantiate")
	if mirror == null:
		await _cleanup_arena(tree, arena)
		return

	assert_not_null(mirror.get_script(), "OpticMirror must have optic_mirror.gd script attached")
	arena.add_child(mirror)
	await tree.process_frame

	var mirror_head: Node3D = mirror.get_node_or_null("MirrorHead") as Node3D
	assert_not_null(mirror_head, "OpticMirror must contain MirrorHead")
	assert_true(mirror.has_method("get_mirror_normal_2d"), "OpticMirror must expose get_mirror_normal_2d()")

	PhysicsLaws.mirror_angle = 0.0
	await tree.process_frame
	if mirror_head != null:
		assert_approx(mirror_head.rotation.z, 0.0, 0.01, "MirrorHead rotation.z must be 0 when mirror_angle=0")
	var normal_0: Vector2 = mirror.call("get_mirror_normal_2d") if mirror.has_method("get_mirror_normal_2d") else Vector2.ZERO
	assert_approx(normal_0.x, 0.0, 0.01, "Mirror normal at 0 deg must have x ~ 0")
	assert_approx(normal_0.y, 1.0, 0.01, "Mirror normal at 0 deg must have y ~ 1")

	PhysicsLaws.mirror_angle = 30.0
	await tree.process_frame
	if mirror_head != null:
		assert_approx(mirror_head.rotation.z, deg_to_rad(30.0), 0.01, "MirrorHead rotation.z must match deg_to_rad(30.0)")
	var normal_30: Vector2 = mirror.call("get_mirror_normal_2d") if mirror.has_method("get_mirror_normal_2d") else Vector2.ZERO
	assert_approx(normal_30.x, -0.5, 0.02, "Mirror normal at 30 deg must have x ~ -0.5")
	assert_approx(normal_30.y, 0.866, 0.02, "Mirror normal at 30 deg must have y ~ 0.866")
	assert_gt(normal_30.distance_to(normal_0), 0.2, "get_mirror_normal_2d() must change when mirror_angle changes")

	await _cleanup_arena(tree, arena)


func _test_laser_optics_and_photo_sensor_gate(tree: SceneTree) -> void:
	var arena: Node3D = await _create_arena(tree, false)
	var emitter: Node3D = _instantiate_prefab(LASER_EMITTER_SCENE_PATH) as Node3D
	var mirror: Node3D = _instantiate_prefab(OPTIC_MIRROR_SCENE_PATH) as Node3D
	var gate: Node3D = _instantiate_prefab(PHOTO_SENSOR_GATE_SCENE_PATH) as Node3D
	var blocker: RigidBody3D = _instantiate_prefab(BLOCK_SCENE_PATH) as RigidBody3D

	assert_not_null(emitter, "LaserEmitter prefab should instantiate")
	assert_not_null(mirror, "OpticMirror prefab should instantiate")
	assert_not_null(gate, "PhotoSensorGate prefab should instantiate")
	assert_not_null(blocker, "DestructibleBlock prefab should instantiate")
	if emitter == null or mirror == null or gate == null or blocker == null:
		await _cleanup_arena(tree, arena)
		return

	assert_not_null(emitter.get_script(), "LaserEmitter must have laser_emitter.gd attached")
	assert_not_null(gate.get_script(), "PhotoSensorGate must have photo_sensor_gate.gd attached")

	# Geometry:
	# LaserEmitter at (-5, 0, 0) -> BeamContainer at (-4.38, 0.42, 0), dir=(1, 0)
	# OpticMirror at (0, 0.42, 0) with base_angle_deg = -10.0.
	# At mirror_angle = 32.5 -> total mirror angle = 22.5 deg -> reflects (1,0) at 45 deg up-right!
	# Hit point on MirrorCollider (half thickness 0.12) is x=-0.3136, y=0.42 -> at x=3.6, y=4.37.
	# PhotoSensorGate at (4.0, 3.35, 0.0) -> SensorMount y=[3.35, 4.25], SensorLens y=[4.00, 4.80].
	mirror.set("base_angle_deg", -10.0)
	blocker.gravity_scale = 0.0

	arena.add_child(emitter)
	emitter.global_position = Vector3(-5.0, 0.0, 0.0)
	arena.add_child(mirror)
	mirror.global_position = Vector3(0.0, 0.42, 0.0)
	arena.add_child(gate)
	gate.global_position = Vector3(4.0, 3.35, 0.0)
	arena.add_child(blocker)
	blocker.global_position = Vector3(-2.0, 0.42, 0.0)

	# 1. Path blocked by DestructibleBlock (Layer 4) even with ideal mirror angle -> gate stays closed
	PhysicsLaws.mirror_angle = 32.5
	await _step_physics(tree, 4)
	assert_true(gate.has_method("is_gate_open"), "PhotoSensorGate must expose is_gate_open()")
	if gate.has_method("is_gate_open"):
		assert_false(bool(gate.call("is_gate_open")), "PhotoSensorGate must remain closed when DestructibleBlock blocks the laser beam")

	# 2. Blocker removed, but wrong mirror_angle (0.0 -> total -10 deg, reflects downward) -> gate stays closed
	blocker.queue_free()
	await tree.process_frame
	PhysicsLaws.mirror_angle = 0.0
	await _step_physics(tree, 14) # Wait past any sensor hold window
	if gate.has_method("is_gate_open"):
		assert_false(bool(gate.call("is_gate_open")), "PhotoSensorGate must remain closed when mirror_angle aims beam away from SensorLens")

	# 3. Blocker removed and mirror_angle aligned (32.5 -> total 22.5 deg) -> reflected beam hits SensorLens and opens gate
	PhysicsLaws.mirror_angle = 32.5
	await _step_physics(tree, 5)
	assert_true(emitter.has_method("get_beam_points"), "LaserEmitter must expose get_beam_points()")
	if emitter.has_method("get_beam_points"):
		var pts: PackedVector3Array = emitter.call("get_beam_points")
		assert_gt(float(pts.size()), 2.0, "Reflected laser beam must have at least 3 points in get_beam_points()")
	if gate.has_method("is_gate_open"):
		assert_true(bool(gate.call("is_gate_open")), "PhotoSensorGate must open when reflected beam strikes SensorLens")

	# 4. HeroBall (Layer 2) in the beam path must NOT block the laser beam
	var hero: RigidBody3D = _instantiate_prefab(HERO_SCENE_PATH) as RigidBody3D
	if hero != null:
		hero.gravity_scale = 0.0
		arena.add_child(hero)
		hero.global_position = Vector3(-2.0, 0.42, 0.0)
		await _step_physics(tree, 5)
		if gate.has_method("is_gate_open"):
			assert_true(bool(gate.call("is_gate_open")), "HeroBall (Layer 2) must NOT block the laser beam")

	# 5. Laser striking the wooden backing (back face of OpticMirror) must stop and NOT reflect
	mirror.rotation.z = PI
	PhysicsLaws.mirror_angle = 32.5
	await _step_physics(tree, 14)
	if emitter.has_method("get_beam_points"):
		var back_pts: PackedVector3Array = emitter.call("get_beam_points")
		assert_eq(back_pts.size(), 2, "Laser striking wooden backing of OpticMirror must terminate without reflection")
	if gate.has_method("is_gate_open"):
		assert_false(bool(gate.call("is_gate_open")), "PhotoSensorGate must close when laser hits the back of OpticMirror")

	await _cleanup_arena(tree, arena)


func _test_hud_chapters_and_force_overlay(tree: SceneTree) -> void:
	var packed_hud: PackedScene = load(GAME_HUD_SCENE_PATH) as PackedScene
	assert_not_null(packed_hud, "game_hud.tscn must load")
	if packed_hud == null:
		return

	var hud: Control = packed_hud.instantiate() as Control
	tree.root.add_child(hud)
	await tree.process_frame

	# Chapter 4: fluid_density ([6]) visible and KEY_6 cycles fluid_density
	PhysicsLaws.reset_to_defaults()
	PhysicsLaws.configure_for_chapter("chapter_4")
	await tree.process_frame
	var row_rho: Control = hud.call("get_law_row", "fluid_density") as Control
	assert_not_null(row_rho, "HUD must provide row for fluid_density")
	if row_rho != null:
		assert_true(row_rho.visible, "fluid_density row must be visible in chapter_4")
		var title_rho: Label = row_rho.find_child("TitleLabel", true, false) as Label
		if title_rho != null:
			assert_true(title_rho.text.begins_with("[6]"), "fluid_density TitleLabel must start with [6]")

	var ev_6 := InputEventKey.new()
	ev_6.keycode = KEY_6
	ev_6.pressed = true
	hud.call("_unhandled_key_input", ev_6)
	await tree.process_frame
	assert_approx(PhysicsLaws.fluid_density, 3.5, 0.05, "KEY_6 in chapter_4 must cycle fluid_density from 1.0 to 3.5")
	hud.call("_unhandled_key_input", ev_6)
	await tree.process_frame
	assert_approx(PhysicsLaws.fluid_density, 0.2, 0.05, "Second KEY_6 must cycle fluid_density from 3.5 to 0.2")
	hud.call("_unhandled_key_input", ev_6)
	await tree.process_frame
	assert_approx(PhysicsLaws.fluid_density, 1.0, 0.05, "Third KEY_6 must cycle fluid_density from 0.2 to 1.0")

	# Chapter 5: mirror_angle ([7]) visible and KEY_7 cycles mirror_angle
	PhysicsLaws.reset_to_defaults()
	PhysicsLaws.configure_for_chapter("chapter_5")
	await tree.process_frame
	var row_theta: Control = hud.call("get_law_row", "mirror_angle") as Control
	assert_not_null(row_theta, "HUD must provide row for mirror_angle")
	if row_theta != null:
		assert_true(row_theta.visible, "mirror_angle row must be visible in chapter_5")
		var title_theta: Label = row_theta.find_child("TitleLabel", true, false) as Label
		if title_theta != null:
			assert_true(title_theta.text.begins_with("[7]"), "mirror_angle TitleLabel must start with [7]")

	var ev_7 := InputEventKey.new()
	ev_7.keycode = KEY_7
	ev_7.pressed = true
	hud.call("_unhandled_key_input", ev_7)
	await tree.process_frame
	assert_approx(PhysicsLaws.mirror_angle, 35.0, 0.5, "KEY_7 in chapter_5 must cycle mirror_angle from 0.0 to 35.0")
	hud.call("_unhandled_key_input", ev_7)
	await tree.process_frame
	assert_approx(PhysicsLaws.mirror_angle, -35.0, 0.5, "Second KEY_7 must cycle mirror_angle from 35.0 to -35.0")
	hud.call("_unhandled_key_input", ev_7)
	await tree.process_frame
	assert_approx(PhysicsLaws.mirror_angle, 0.0, 0.5, "Third KEY_7 must cycle mirror_angle from -35.0 to 0.0")

	# Chapter 6 and Sandbox: all 7 laws active & visible, MarginCard fits within 1280x720 and 844x390
	var all_seven: Array[String] = [
		"gravity",
		"elasticity",
		"friction",
		"hero_mass",
		"magnetic_field",
		"fluid_density",
		"mirror_angle",
	]
	for cid: String in ["chapter_6", "sandbox"]:
		PhysicsLaws.configure_for_chapter(cid)
		await tree.process_frame
		for law_name: String in all_seven:
			var r: Control = hud.call("get_law_row", law_name) as Control
			assert_not_null(r, "%s HUD must provide row '%s'" % [cid, law_name])
			if r != null:
				assert_true(r.visible, "%s HUD must display law '%s'" % [cid, law_name])

		var margin_card: Control = hud.get_node_or_null("MarginCard") as Control
		assert_not_null(margin_card, "HUD must contain MarginCard")
		if margin_card != null:
			for vp_size: Vector2 in [Vector2(1280.0, 720.0), Vector2(844.0, 390.0)]:
				hud.size = vp_size
				hud.call("update_responsive_layout", vp_size)
				await tree.process_frame
				var rect: Rect2 = margin_card.get_global_rect()
				assert_true(rect.position.x >= 0.0, "MarginCard left must stay inside %s (%s)" % [str(vp_size), cid])
				assert_true(rect.position.y >= 0.0, "MarginCard top must stay inside %s (%s)" % [str(vp_size), cid])
				assert_true(rect.end.x <= vp_size.x + 1.0, "MarginCard right must stay inside %s (%s)" % [str(vp_size), cid])
				assert_true(rect.end.y <= vp_size.y + 1.0, "MarginCard bottom must stay inside %s (%s)" % [str(vp_size), cid])

			# Also verify expanded MarginCard on mobile 844x390 stays inside viewport via LawsScroll
			var collapse_btn: Button = hud.find_child("CollapseButton", true, false) as Button
			if collapse_btn != null:
				hud.size = Vector2(844.0, 390.0)
				hud.call("_set_formulas_collapsed_state", false, true)
				await tree.process_frame
				var exp_rect: Rect2 = margin_card.get_global_rect()
				assert_true(exp_rect.end.y <= 391.0, "Expanded MarginCard must stay inside 844x390 (%s)" % cid)
				hud.set("_user_toggled_collapse", false)

	hud.queue_free()
	await tree.process_frame

	# ForceVectorOverlay: returns "FA" when hero.current_buoyancy_force is non-zero
	var sb_packed: PackedScene = load(SANDBOX_SCENE_PATH) as PackedScene
	var overlay_script: GDScript = load(VECTOR_OVERLAY_SCRIPT_PATH) as GDScript
	if sb_packed != null and overlay_script != null:
		var sb: Node3D = sb_packed.instantiate() as Node3D
		tree.root.add_child(sb)
		await tree.process_frame

		var overlay: Control = overlay_script.new() as Control
		tree.root.add_child(overlay)
		await tree.process_frame
		overlay.call("bind_chapter", sb)

		var hero: Node = sb.call("get_hero")
		assert_not_null(hero, "Sandbox must provide hero for ForceVectorOverlay test")
		if hero != null:
			hero.set("current_buoyancy_force", Vector3(0.0, 24.5, 0.0))
			var vecs: Array = overlay.call("compute_active_vectors")
			var fa_entry: Dictionary = {}
			for entry: Variant in vecs:
				if entry is Dictionary and str((entry as Dictionary).get("id", "")) == "FA":
					fa_entry = entry as Dictionary
					break
			assert_false(fa_entry.is_empty(), "ForceVectorOverlay.compute_active_vectors() must include 'FA' when hero.current_buoyancy_force is non-zero")

		overlay.queue_free()
		DestructibleBlock.clear_all_debris()
		sb.queue_free()
		await tree.process_frame
		await tree.physics_frame

	PhysicsLaws.reset_to_defaults()
