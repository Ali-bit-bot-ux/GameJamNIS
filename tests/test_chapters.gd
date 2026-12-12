extends TestCase

const CHAPTER_1_SCENE_PATH: String = "res://scenes/chapters/chapter_1.tscn"
const CHAPTER_2_SCENE_PATH: String = "res://scenes/chapters/chapter_2.tscn"
const CHAPTER_3_SCENE_PATH: String = "res://scenes/chapters/chapter_3.tscn"
const CHAPTER_4_SCENE_PATH: String = "res://scenes/chapters/chapter_4.tscn"
const CHAPTER_5_SCENE_PATH: String = "res://scenes/chapters/chapter_5.tscn"
const CHAPTER_6_SCENE_PATH: String = "res://scenes/chapters/chapter_6.tscn"
const CHAPTER_7_SCENE_PATH: String = "res://scenes/chapters/chapter_7.tscn"
const CHAPTER_8_SCENE_PATH: String = "res://scenes/chapters/chapter_8.tscn"
const CHAPTER_9_SCENE_PATH: String = "res://scenes/chapters/chapter_9.tscn"
const CHAPTER_10_SCENE_PATH: String = "res://scenes/chapters/chapter_10.tscn"
const CHAPTER_11_SCENE_PATH: String = "res://scenes/chapters/chapter_11.tscn"
const CHAPTER_CONTROLLER_SCRIPT_PATH: String = "res://scripts/core/chapter_controller.gd"
const FRICTION_SURFACE_SCRIPT_PATH: String = "res://scripts/entities/friction_surface.gd"
const ThermalVentScript := preload("res://scripts/entities/thermal_vent.gd")
const TimedGateScript := preload("res://scripts/entities/timed_gate.gd")


func run_tests(tree: SceneTree) -> void:
	await _test_chapter_1_scene_and_completion(tree)
	await _test_chapter_2_scene_and_mechanics(tree)
	await _test_chapter_3_scene_and_mechanics(tree)
	await _test_chapter_4_scene_and_mechanics(tree)
	await _test_chapter_5_scene_and_mechanics(tree)
	await _test_chapter_6_scene_and_mechanics(tree)
	await _test_chapter_7_scene_and_mechanics(tree)
	await _test_chapter_8_scene_and_mechanics(tree)
	await _test_chapter_9_scene_and_mechanics(tree)
	await _test_chapter_10_scene_and_mechanics(tree)
	await _test_chapter_11_scene_and_mechanics(tree)


func _test_chapter_1_scene_and_completion(tree: SceneTree) -> void:
	assert_true(
		ResourceLoader.exists(CHAPTER_CONTROLLER_SCRIPT_PATH),
		"ChapterController script must exist at %s" % CHAPTER_CONTROLLER_SCRIPT_PATH
	)
	assert_true(
		ResourceLoader.exists(CHAPTER_1_SCENE_PATH),
		"Chapter 1 scene must exist at %s" % CHAPTER_1_SCENE_PATH
	)
	if not ResourceLoader.exists(CHAPTER_1_SCENE_PATH):
		return

	var packed: Resource = load(CHAPTER_1_SCENE_PATH)
	assert_true(packed is PackedScene, "chapter_1.tscn must load as PackedScene")
	if not (packed is PackedScene):
		return

	var chapter: Node3D = (packed as PackedScene).instantiate() as Node3D
	assert_not_null(chapter, "Chapter 1 scene must instantiate as Node3D")
	if chapter == null:
		return

	tree.root.add_child(chapter)
	await tree.process_frame

	assert_not_null(chapter.get_script(), "Chapter 1 root must have ChapterController script attached")
	assert_eq(str(chapter.get("chapter_id")), "chapter_1", "Chapter 1 chapter_id must be 'chapter_1'")

	var expected_laws: Array[String] = ["gravity", "elasticity"]
	var actual_laws: Array[String] = []
	for law: String in PhysicsLaws.active_laws:
		actual_laws.append(law)
	assert_eq(actual_laws, expected_laws, "PhysicsLaws.active_laws in Chapter 1 must equal ['gravity', 'elasticity']")

	var hero: HeroBall = chapter.call("get_hero") as HeroBall if chapter.has_method("get_hero") else null
	var goal: GoalFlag = chapter.call("get_goal") as GoalFlag if chapter.has_method("get_goal") else null
	var cam: Camera3D = chapter.call("get_camera") as Camera3D if chapter.has_method("get_camera") else null
	assert_not_null(hero, "Chapter 1 must contain a HeroBall (get_hero() != null)")
	assert_not_null(goal, "Chapter 1 must contain a GoalFlag (get_goal() != null)")
	assert_not_null(cam, "Chapter 1 must contain a Camera3D (get_camera() != null)")

	# Count key gameplay props in Chapter 1 subtree
	var counts: Dictionary = {
		"erasers": 0,
		"dominoes": 0,
		"pendulums": 0,
		"catapults": 0,
		"checkpoints": 0,
		"hazards": 0,
	}
	var meshes: Array[MeshInstance3D] = []
	var friction_surfaces: Array[FrictionSurface] = []
	var destructibles: Array[DestructibleBlock] = []
	var invalid_transforms: Array[String] = []
	_inspect_subtree(chapter, counts, meshes, friction_surfaces, destructibles, invalid_transforms)

	assert_true(int(counts["erasers"]) >= 2, "Chapter 1 must have >= 2 BouncyEraser nodes (got %d)" % int(counts["erasers"]))
	assert_true(int(counts["dominoes"]) >= 5, "Chapter 1 must have >= 5 DominoTile nodes (got %d)" % int(counts["dominoes"]))
	assert_true(int(counts["pendulums"]) >= 1, "Chapter 1 must have >= 1 PendulumProp nodes (got %d)" % int(counts["pendulums"]))
	assert_true(int(counts["catapults"]) >= 1, "Chapter 1 must have >= 1 RulerCatapult nodes (got %d)" % int(counts["catapults"]))
	assert_true(int(counts["checkpoints"]) >= 2, "Chapter 1 must have >= 2 CheckpointPin nodes (got %d)" % int(counts["checkpoints"]))
	assert_true(int(counts["hazards"]) >= 2, "Chapter 1 must have >= 2 HazardStrip nodes (got %d)" % int(counts["hazards"]))
	assert_eq(invalid_transforms.size(), 0, "Chapter 1 must have zero NaN/non-finite transforms: %s" % str(invalid_transforms))

	# Strict rule: every MeshInstance3D must have a textured material (albedo_texture != null)
	assert_gt(float(meshes.size()), 0.0, "Chapter 1 must contain MeshInstance3D nodes")
	var untextured_names: Array[String] = []
	for mesh_node: MeshInstance3D in meshes:
		var mat: Material = _get_effective_material(mesh_node)
		var has_tex: bool = mat is StandardMaterial3D and (mat as StandardMaterial3D).albedo_texture != null
		if not has_tex:
			untextured_names.append(str(mesh_node.get_path()))
	assert_eq(
		untextured_names.size(),
		0,
		"Every MeshInstance3D in Chapter 1 must use a textured StandardMaterial3D; untextured: %s" % str(untextured_names)
	)

	# Margin notes & signals check
	assert_true(chapter.has_signal("chapter_completed"), "ChapterController must define chapter_completed signal")
	assert_true(chapter.has_signal("margin_note_changed"), "ChapterController must define margin_note_changed signal")
	assert_true(chapter.has_signal("out_of_bounds_notice"), "ChapterController must define out_of_bounds_notice signal")
	assert_true(chapter.has_signal("camera_shake_requested"), "ChapterController must define camera_shake_requested signal")

	if chapter.has_method("get_active_margin_note"):
		var initial_note: String = str(chapter.call("get_active_margin_note"))
		assert_false(initial_note.is_empty(), "Chapter 1 must initialize active margin note")

	var completion_data: Dictionary = {
		"emitted": false,
		"chapter_id": "",
		"elapsed_time": -1.0,
		"stars": 0,
	}
	var oob_count: Dictionary = {"n": 0}
	if chapter.has_signal("chapter_completed"):
		chapter.connect("chapter_completed", func(cid: String, elapsed: float, stars: int) -> void:
			completion_data["emitted"] = true
			completion_data["chapter_id"] = cid
			completion_data["elapsed_time"] = elapsed
			completion_data["stars"] = stars
		)
	if chapter.has_signal("out_of_bounds_notice"):
		chapter.connect("out_of_bounds_notice", func() -> void:
			oob_count["n"] = int(oob_count["n"]) + 1
		)

	# Step 30 physics frames and ensure HeroBall stays finite and in bounds
	for _i: int in range(30):
		await tree.physics_frame

	if hero != null:
		assert_true(is_finite(hero.global_position.x) and is_finite(hero.global_position.y) and is_finite(hero.global_position.z), "HeroBall position must remain finite after 30 frames")
		assert_gt(hero.global_position.y, hero.out_of_bounds_y, "HeroBall must not fall out of bounds after 30 frames")
	assert_eq(int(oob_count["n"]), 0, "HeroBall must not trigger out_of_bounds_notice on initial settle")

	# Anti-cheese: BouncyEraser1 at default e=0.35 must stay below MidShelf (< 3.45m), while e=0.90 must launch > 3.7m
	var eraser1: BouncyEraser = chapter.get_node_or_null("Zone1/BouncyEraser1") as BouncyEraser
	assert_not_null(eraser1, "Chapter 1 must contain Zone1/BouncyEraser1")
	if hero != null and eraser1 != null:
		var bounce_state: Dictionary = {"count": 0}
		eraser1.bounced.connect(func(_strength: float, _pos: Vector3) -> void:
			bounce_state["count"] = int(bounce_state["count"]) + 1
		)

		PhysicsLaws.elasticity = 0.35
		hero.linear_velocity = Vector3.ZERO
		hero.angular_velocity = Vector3.ZERO
		hero.global_position = eraser1.global_position + Vector3(0.0, 1.8, 0.0)
		hero.sleeping = false
		var max_y_default: float = -100.0
		for _i: int in range(60):
			await tree.physics_frame
			if int(bounce_state["count"]) > 0:
				max_y_default = maxf(max_y_default, hero.global_position.y)
		assert_true(int(bounce_state["count"]) >= 1, "HeroBall dropped onto BouncyEraser1 at e=0.35 must bounce")
		assert_lt(max_y_default, 3.45, "At default e=0.35, BouncyEraser1 bounce apex (%.2fm) must stay < 3.45m (below MidShelf 3.65m)" % max_y_default)

		# Wait out cooldown, then drop with e=0.90
		bounce_state["count"] = 0
		PhysicsLaws.elasticity = 0.90
		hero.linear_velocity = Vector3.ZERO
		hero.angular_velocity = Vector3.ZERO
		hero.global_position = eraser1.global_position + Vector3(0.0, 2.2, 0.0)
		hero.sleeping = false
		var max_y_high: float = -100.0
		for _i: int in range(80):
			await tree.physics_frame
			if int(bounce_state["count"]) > 0:
				max_y_high = maxf(max_y_high, hero.global_position.y)
		assert_true(int(bounce_state["count"]) >= 1, "HeroBall dropped onto BouncyEraser1 at e=0.90 must bounce")
		assert_gt(max_y_high, 3.7, "At e=0.90, BouncyEraser1 bounce apex (%.2fm) must exceed 3.7m to reach MidShelf" % max_y_high)

		PhysicsLaws.elasticity = PhysicsLaws.DEFAULT_ELASTICITY
		hero.linear_velocity = Vector3.ZERO
		hero.angular_velocity = Vector3.ZERO
		hero.global_position = Vector3(-15.5, 1.2, 0.0)
		await tree.physics_frame
		await tree.process_frame
		await tree.process_frame

	# Check contextual margin notes update when hero crosses note_thresholds_x
	var note_history: Array[String] = []
	if chapter.has_signal("margin_note_changed"):
		chapter.connect("margin_note_changed", func(note_text: String) -> void:
			note_history.append(note_text)
		)

	if hero != null:
		hero.global_position = Vector3(-1.5, 4.0, 0.0)
		await tree.physics_frame
		await tree.process_frame
		await tree.process_frame
		hero.global_position = Vector3(3.5, 1.5, 0.0)
		await tree.physics_frame
		await tree.process_frame
		await tree.process_frame
		assert_eq(note_history.size(), 2, "Moving across Zone 2 and Zone 3 thresholds must emit 2 margin_note_changed updates")
		if note_history.size() == 2:
			assert_true(note_history[0] != note_history[1], "Margin notes in Zone 2 and Zone 3 must differ")

	# Move HeroBall onto GoalFlag and verify chapter_completed emission
	if hero != null and goal != null:
		hero.linear_velocity = Vector3.ZERO
		hero.angular_velocity = Vector3.ZERO
		hero.global_position = goal.global_position + Vector3(0.0, 0.7, 0.0)
		for _i: int in range(6):
			await tree.physics_frame

	assert_true(bool(completion_data["emitted"]), "Moving HeroBall onto GoalFlag must emit chapter_completed")
	assert_eq(str(completion_data["chapter_id"]), "chapter_1", "chapter_completed chapter_id must be 'chapter_1'")
	var stars: int = int(completion_data["stars"])
	assert_true(stars >= 1 and stars <= 3, "chapter_completed stars must be in 1..3 (got %d)" % stars)
	if chapter.has_method("is_completed"):
		assert_true(bool(chapter.call("is_completed")), "is_completed() must return true after reaching GoalFlag")

	# Verify restart_chapter resets completion & laws safely in embedded test mode
	PhysicsLaws.gravity = -5.0
	if chapter.has_method("restart_chapter"):
		chapter.call("restart_chapter")
		await tree.physics_frame
		assert_false(bool(chapter.call("is_completed")), "restart_chapter() must reset is_completed() to false")
		assert_approx(PhysicsLaws.gravity, PhysicsLaws.DEFAULT_GRAVITY, 0.01, "restart_chapter() must restore default gravity")

	# Cleanup cleanly
	chapter.queue_free()
	await tree.process_frame
	await tree.physics_frame
	PhysicsLaws.reset_to_defaults()
	if tree.root != null and tree.root.world_3d != null:
		PhysicsLaws.apply_to_world(tree.root.world_3d)


func _test_chapter_2_scene_and_mechanics(tree: SceneTree) -> void:
	assert_true(
		ResourceLoader.exists(FRICTION_SURFACE_SCRIPT_PATH),
		"FrictionSurface script must exist at %s" % FRICTION_SURFACE_SCRIPT_PATH
	)
	assert_true(
		ResourceLoader.exists(CHAPTER_2_SCENE_PATH),
		"Chapter 2 scene must exist at %s" % CHAPTER_2_SCENE_PATH
	)
	if not ResourceLoader.exists(CHAPTER_2_SCENE_PATH):
		return

	var packed: Resource = load(CHAPTER_2_SCENE_PATH)
	assert_true(packed is PackedScene, "chapter_2.tscn must load as PackedScene")
	if not (packed is PackedScene):
		return

	var chapter: Node3D = (packed as PackedScene).instantiate() as Node3D
	assert_not_null(chapter, "Chapter 2 scene must instantiate as Node3D")
	if chapter == null:
		return

	tree.root.add_child(chapter)
	await tree.process_frame

	assert_not_null(chapter.get_script(), "Chapter 2 root must have ChapterController script attached")
	assert_eq(str(chapter.get("chapter_id")), "chapter_2", "Chapter 2 chapter_id must be 'chapter_2'")

	var expected_laws: Array[String] = ["friction", "hero_mass"]
	var actual_laws: Array[String] = []
	for law: String in PhysicsLaws.active_laws:
		actual_laws.append(law)
	assert_eq(actual_laws, expected_laws, "PhysicsLaws.active_laws in Chapter 2 must equal ['friction', 'hero_mass']")

	var hero: HeroBall = chapter.call("get_hero") as HeroBall if chapter.has_method("get_hero") else null
	var goal: GoalFlag = chapter.call("get_goal") as GoalFlag if chapter.has_method("get_goal") else null
	var cam: Camera3D = chapter.call("get_camera") as Camera3D if chapter.has_method("get_camera") else null
	assert_not_null(hero, "Chapter 2 must contain a HeroBall (get_hero() != null)")
	assert_not_null(goal, "Chapter 2 must contain a GoalFlag (get_goal() != null)")
	assert_not_null(cam, "Chapter 2 must contain a Camera3D (get_camera() != null)")

	var counts: Dictionary = {
		"erasers": 0,
		"dominoes": 0,
		"pendulums": 0,
		"catapults": 0,
		"checkpoints": 0,
		"hazards": 0,
		"friction_surfaces": 0,
		"destructibles": 0,
		"pressure_gates": 0,
	}
	var meshes: Array[MeshInstance3D] = []
	var friction_surfaces: Array[FrictionSurface] = []
	var destructibles: Array[DestructibleBlock] = []
	var invalid_transforms: Array[String] = []
	var pressure_gates: Array[PressureGate] = []
	_inspect_subtree(chapter, counts, meshes, friction_surfaces, destructibles, invalid_transforms, pressure_gates)

	assert_true(friction_surfaces.size() >= 2, "Chapter 2 must have >= 2 FrictionSurface nodes (got %d)" % friction_surfaces.size())
	assert_true(destructibles.size() >= 6, "Chapter 2 must have >= 6 DestructibleBlock nodes (got %d)" % destructibles.size())
	assert_true(int(counts["catapults"]) >= 1, "Chapter 2 must have >= 1 RulerCatapult nodes (got %d)" % int(counts["catapults"]))
	assert_true(int(counts["checkpoints"]) >= 1, "Chapter 2 must have >= 1 CheckpointPin nodes (got %d)" % int(counts["checkpoints"]))
	assert_true(pressure_gates.size() >= 1, "Chapter 2 must have >= 1 PressureGate nodes (got %d)" % pressure_gates.size())
	assert_true(int(counts["hazards"]) >= 1, "Chapter 2 must have >= 1 HazardStrip nodes (got %d)" % int(counts["hazards"]))
	assert_eq(invalid_transforms.size(), 0, "Chapter 2 must have zero NaN/non-finite transforms: %s" % str(invalid_transforms))

	assert_gt(float(meshes.size()), 0.0, "Chapter 2 must contain MeshInstance3D nodes")
	var untextured_names: Array[String] = []
	for mesh_node: MeshInstance3D in meshes:
		var mat: Material = _get_effective_material(mesh_node)
		var has_tex: bool = mat is StandardMaterial3D and (mat as StandardMaterial3D).albedo_texture != null
		if not has_tex:
			untextured_names.append(str(mesh_node.get_path()))
	assert_eq(
		untextured_names.size(),
		0,
		"Every MeshInstance3D in Chapter 2 must use a textured StandardMaterial3D; untextured: %s" % str(untextured_names)
	)

	# Test live FrictionSurface updates
	if friction_surfaces.size() > 0:
		var surface: FrictionSurface = friction_surfaces[0]
		assert_not_null(surface.physics_material_override, "FrictionSurface must own a PhysicsMaterial")

		PhysicsLaws.friction = 0.05
		await tree.physics_frame
		if surface.physics_material_override != null:
			assert_approx(surface.physics_material_override.friction, 0.05, 0.01, "FrictionSurface friction must sync to 0.05")

		var icy_mesh: MeshInstance3D = _find_child_mesh(surface)
		var icy_mat: Material = _get_effective_material(icy_mesh) if icy_mesh != null else null
		assert_true(icy_mat is StandardMaterial3D and (icy_mat as StandardMaterial3D).albedo_texture != null, "FrictionSurface must keep albedo_texture intact at low friction")
		if icy_mat is StandardMaterial3D:
			var icy_rough: float = (icy_mat as StandardMaterial3D).roughness

			PhysicsLaws.friction = 0.95
			await tree.physics_frame
			if surface.physics_material_override != null:
				assert_approx(surface.physics_material_override.friction, 0.95, 0.01, "FrictionSurface friction must sync to 0.95")

			var chalky_mat: Material = _get_effective_material(icy_mesh)
			assert_true(chalky_mat is StandardMaterial3D and (chalky_mat as StandardMaterial3D).albedo_texture != null, "FrictionSurface must keep albedo_texture intact at high friction")
			if chalky_mat is StandardMaterial3D:
				assert_gt((chalky_mat as StandardMaterial3D).roughness, icy_rough, "FrictionSurface roughness must increase as friction rises from 0.05 to 0.95")

	# Step 30 physics frames and ensure HeroBall stays finite and in bounds
	for _i: int in range(30):
		await tree.physics_frame

	if hero != null:
		assert_true(is_finite(hero.global_position.x) and is_finite(hero.global_position.y) and is_finite(hero.global_position.z), "Chapter 2 HeroBall position must remain finite after settle")
		assert_gt(hero.global_position.y, hero.out_of_bounds_y, "Chapter 2 HeroBall must not fall out of bounds on settle")

	# Test contextual margin notes update across Zone 2 and Zone 3 thresholds
	var note_history: Array[String] = []
	if chapter.has_signal("margin_note_changed"):
		chapter.connect("margin_note_changed", func(note_text: String) -> void:
			note_history.append(note_text)
		)
	if hero != null:
		hero.linear_velocity = Vector3.ZERO
		hero.angular_velocity = Vector3.ZERO
		hero.global_position = Vector3(-3.0, 2.0, 0.0)
		await tree.physics_frame
		await tree.process_frame
		await tree.process_frame
		hero.linear_velocity = Vector3.ZERO
		hero.angular_velocity = Vector3.ZERO
		hero.global_position = Vector3(7.0, 2.2, 0.0)
		await tree.physics_frame
		await tree.process_frame
		await tree.process_frame
		assert_eq(note_history.size(), 2, "Chapter 2 must emit 2 margin_note_changed updates across Zone 2 and Zone 3")
		if note_history.size() == 2:
			assert_true(note_history[0] != note_history[1], "Chapter 2 margin notes in Zone 2 and Zone 3 must differ")

	# Anti-cheese: PressureGate must stay closed at m=2.0 and open when hero_mass rises to 8.0
	if hero != null and pressure_gates.size() > 0:
		var gate: PressureGate = pressure_gates[0]
		gate.reset_gate()
		PhysicsLaws.hero_mass = 2.0
		hero.linear_velocity = Vector3.ZERO
		hero.angular_velocity = Vector3.ZERO
		hero.global_position = gate.global_position + Vector3(0.0, 0.65, 0.0)
		hero.sleeping = false
		for _i: int in range(15):
			await tree.physics_frame
		assert_false(gate.is_gate_open(), "PressureGate must stay closed when HeroBall stands on plate at m=2.0")

		PhysicsLaws.hero_mass = 8.0
		hero.sleeping = false
		for _i: int in range(15):
			await tree.physics_frame
		assert_true(gate.is_gate_open(), "PressureGate must open when HeroBall mass is increased to m=8.0")
		gate.reset_gate()
		PhysicsLaws.hero_mass = PhysicsLaws.DEFAULT_HERO_MASS

	# Test anti-cheese and real destruction in Chapter 2 against the first DestructibleBlock wall
	var shattered_count: Dictionary = {"n": 0}
	for block: DestructibleBlock in destructibles:
		block.shattered.connect(func(_pos: Vector3, _imp: float) -> void:
			shattered_count["n"] = int(shattered_count["n"]) + 1
		)

	if hero != null:
		PhysicsLaws.hero_mass = 2.0
		PhysicsLaws.friction = 0.05
		hero.linear_velocity = Vector3(6.2, 0.0, 0.0)
		hero.angular_velocity = Vector3.ZERO
		hero.global_position = Vector3(-4.2, 0.52, 0.0)
		hero.previous_linear_velocity = Vector3(6.2, 0.0, 0.0)
		hero.sleeping = false

		for _i: int in range(30):
			await tree.physics_frame

	assert_eq(int(shattered_count["n"]), 0, "Default m=2.0 HeroBall rolling at v=6.2 must NOT shatter Chapter 2 wall (threshold=42.0)")

	if hero != null:
		PhysicsLaws.hero_mass = 8.0
		PhysicsLaws.friction = 0.05
		hero.linear_velocity = Vector3(11.0, 0.0, 0.0)
		hero.angular_velocity = Vector3.ZERO
		hero.global_position = Vector3(-4.2, 0.52, 0.0)
		hero.previous_linear_velocity = Vector3(11.0, 0.0, 0.0)
		hero.sleeping = false

		for _i: int in range(35):
			await tree.physics_frame
			if int(shattered_count["n"]) > 0:
				break

	assert_true(int(shattered_count["n"]) >= 1, "Heavy HeroBall (m=8) moving into Chapter 2 wall must shatter >= 1 DestructibleBlock (got %d)" % int(shattered_count["n"]))

	# Verify GoalFlag completion
	var completion_data: Dictionary = {"emitted": false, "chapter_id": ""}
	if chapter.has_signal("chapter_completed"):
		chapter.connect("chapter_completed", func(cid: String, _elapsed: float, _stars: int) -> void:
			completion_data["emitted"] = true
			completion_data["chapter_id"] = cid
		)
	if hero != null and goal != null:
		hero.linear_velocity = Vector3.ZERO
		hero.angular_velocity = Vector3.ZERO
		hero.global_position = goal.global_position + Vector3(0.0, 0.7, 0.0)
		for _i: int in range(6):
			await tree.physics_frame

	assert_true(bool(completion_data["emitted"]), "Moving HeroBall onto Chapter 2 GoalFlag must emit chapter_completed")
	assert_eq(str(completion_data["chapter_id"]), "chapter_2", "Chapter 2 chapter_completed must report 'chapter_2'")

	# Cleanup cleanly
	DestructibleBlock.clear_all_debris()
	chapter.queue_free()
	await tree.process_frame
	await tree.physics_frame
	PhysicsLaws.reset_to_defaults()
	if tree.root != null and tree.root.world_3d != null:
		PhysicsLaws.apply_to_world(tree.root.world_3d)


func _test_chapter_3_scene_and_mechanics(tree: SceneTree) -> void:
	assert_true(
		ResourceLoader.exists(CHAPTER_3_SCENE_PATH),
		"Chapter 3 scene must exist at %s" % CHAPTER_3_SCENE_PATH
	)
	if not ResourceLoader.exists(CHAPTER_3_SCENE_PATH):
		return

	var packed: Resource = load(CHAPTER_3_SCENE_PATH)
	assert_true(packed is PackedScene, "chapter_3.tscn must load as PackedScene")
	if not (packed is PackedScene):
		return

	var chapter: Node3D = (packed as PackedScene).instantiate() as Node3D
	assert_not_null(chapter, "Chapter 3 scene must instantiate as Node3D")
	if chapter == null:
		return

	tree.root.add_child(chapter)
	await tree.process_frame

	assert_not_null(chapter.get_script(), "Chapter 3 root must have ChapterController script attached")
	assert_eq(str(chapter.get("chapter_id")), "chapter_3", "Chapter 3 chapter_id must be 'chapter_3'")

	for required_law: String in ["magnetic_field", "gravity", "friction", "hero_mass"]:
		assert_true(
			PhysicsLaws.is_law_active(required_law),
			"PhysicsLaws.active_laws in Chapter 3 must include '%s'" % required_law
		)

	var hero: HeroBall = chapter.call("get_hero") as HeroBall if chapter.has_method("get_hero") else null
	var goal: GoalFlag = chapter.call("get_goal") as GoalFlag if chapter.has_method("get_goal") else null
	var cam: Camera3D = chapter.call("get_camera") as Camera3D if chapter.has_method("get_camera") else null
	assert_not_null(hero, "Chapter 3 must contain a HeroBall (get_hero() != null)")
	assert_not_null(goal, "Chapter 3 must contain a GoalFlag (get_goal() != null)")
	assert_not_null(cam, "Chapter 3 must contain a Camera3D (get_camera() != null)")

	var counts: Dictionary = {
		"erasers": 0,
		"dominoes": 0,
		"pendulums": 0,
		"catapults": 0,
		"checkpoints": 0,
		"hazards": 0,
		"friction_surfaces": 0,
		"destructibles": 0,
		"magnets": 0,
		"metal_beams": 0,
		"steel_balls": 0,
	}
	var meshes: Array[MeshInstance3D] = []
	var friction_surfaces: Array[FrictionSurface] = []
	var destructibles: Array[DestructibleBlock] = []
	var invalid_transforms: Array[String] = []
	_inspect_subtree(chapter, counts, meshes, friction_surfaces, destructibles, invalid_transforms)

	assert_true(int(counts["magnets"]) >= 3, "Chapter 3 must have >= 3 MagnetCoil nodes (got %d)" % int(counts["magnets"]))
	assert_true(int(counts["metal_beams"]) >= 2, "Chapter 3 must have >= 2 MetalBeam nodes (got %d)" % int(counts["metal_beams"]))
	assert_true(int(counts["steel_balls"]) >= 2, "Chapter 3 must have >= 2 SteelBall nodes (got %d)" % int(counts["steel_balls"]))
	assert_true(destructibles.size() >= 6, "Chapter 3 must have >= 6 DestructibleBlock nodes (got %d)" % destructibles.size())
	var high_threshold_blocks: int = 0
	for block: DestructibleBlock in destructibles:
		if block.break_impulse_threshold >= 34.0:
			high_threshold_blocks += 1
	assert_true(high_threshold_blocks >= 6, "Chapter 3 must have >= 6 DestructibleBlock nodes with break_impulse_threshold >= 34.0 (got %d)" % high_threshold_blocks)
	assert_true(int(counts["checkpoints"]) >= 2, "Chapter 3 must have >= 2 CheckpointPin nodes (got %d)" % int(counts["checkpoints"]))
	assert_true(int(counts["hazards"]) >= 2, "Chapter 3 must have >= 2 HazardStrip nodes (got %d)" % int(counts["hazards"]))
	assert_eq(invalid_transforms.size(), 0, "Chapter 3 must have zero NaN/non-finite transforms: %s" % str(invalid_transforms))

	assert_gt(float(meshes.size()), 0.0, "Chapter 3 must contain MeshInstance3D nodes")
	var untextured_names: Array[String] = []
	for mesh_node: MeshInstance3D in meshes:
		var mat: Material = _get_effective_material(mesh_node)
		var has_tex: bool = mat is StandardMaterial3D and (mat as StandardMaterial3D).albedo_texture != null
		if not has_tex:
			untextured_names.append(str(mesh_node.get_path()))
	assert_eq(
		untextured_names.size(),
		0,
		"Every MeshInstance3D in Chapter 3 must use a textured StandardMaterial3D; untextured: %s" % str(untextured_names)
	)

	# Initial settle check
	for _i: int in range(20):
		await tree.physics_frame
	if hero != null:
		assert_true(is_finite(hero.global_position.x) and is_finite(hero.global_position.y) and is_finite(hero.global_position.z), "Chapter 3 HeroBall position must remain finite after settle")
		assert_gt(hero.global_position.y, hero.out_of_bounds_y, "Chapter 3 HeroBall must not fall out of bounds on settle")

	# Verify magnetic attraction in Zone 1: MagnetCoil1 pulls MetalBeam1 closer when B = 1.0
	var coil1: MagnetCoil = chapter.get_node_or_null("Zone1/MagnetCoil1") as MagnetCoil
	var beam1: MetalBody = chapter.get_node_or_null("Zone1/MetalBeam1") as MetalBody
	assert_not_null(coil1, "Chapter 3 must contain Zone1/MagnetCoil1")
	assert_not_null(beam1, "Chapter 3 must contain Zone1/MetalBeam1")
	if coil1 != null and beam1 != null:
		var initial_dist_x: float = absf(beam1.global_position.x - coil1.global_position.x)
		PhysicsLaws.magnetic_field = 1.0
		for _i: int in range(40):
			await tree.physics_frame
		var final_dist_x: float = absf(beam1.global_position.x - coil1.global_position.x)
		assert_lt(
			final_dist_x,
			initial_dist_x - 0.1,
			"Magnetic attraction (B=1.0) must pull MetalBeam1 measurably closer to MagnetCoil1 (initial %.3f -> final %.3f)" % [initial_dist_x, final_dist_x]
		)

	# Verify contextual margin notes across Zone 2 and Zone 3 thresholds
	if hero != null:
		hero.linear_velocity = Vector3.ZERO
		hero.angular_velocity = Vector3.ZERO
		hero.global_position = Vector3(-16.6, 2.0, 0.0)
		await tree.physics_frame
		await tree.process_frame
		await tree.process_frame

	var note_history: Array[String] = []
	if chapter.has_signal("margin_note_changed"):
		chapter.connect("margin_note_changed", func(note_text: String) -> void:
			note_history.append(note_text)
		)
	if hero != null:
		hero.linear_velocity = Vector3.ZERO
		hero.angular_velocity = Vector3.ZERO
		hero.global_position = Vector3(-1.0, 1.5, 0.0)
		await tree.physics_frame
		await tree.process_frame
		await tree.process_frame
		hero.linear_velocity = Vector3.ZERO
		hero.angular_velocity = Vector3.ZERO
		hero.global_position = Vector3(6.5, 1.5, 0.0)
		await tree.physics_frame
		await tree.process_frame
		await tree.process_frame
		assert_eq(note_history.size(), 2, "Chapter 3 must emit 2 margin_note_changed updates across Zone 2 and Zone 3")
		if note_history.size() == 2:
			assert_true(note_history[0] != note_history[1], "Chapter 3 margin notes in Zone 2 and Zone 3 must differ")

	# Verify GoalFlag completion
	var completion_data: Dictionary = {"emitted": false, "chapter_id": ""}
	if chapter.has_signal("chapter_completed"):
		chapter.connect("chapter_completed", func(cid: String, _elapsed: float, _stars: int) -> void:
			completion_data["emitted"] = true
			completion_data["chapter_id"] = cid
		)
	if hero != null and goal != null:
		hero.linear_velocity = Vector3.ZERO
		hero.angular_velocity = Vector3.ZERO
		hero.global_position = goal.global_position + Vector3(0.0, 0.7, 0.0)
		for _i: int in range(6):
			await tree.physics_frame

	assert_true(bool(completion_data["emitted"]), "Moving HeroBall onto Chapter 3 GoalFlag must emit chapter_completed")
	assert_eq(str(completion_data["chapter_id"]), "chapter_3", "Chapter 3 chapter_completed must report 'chapter_3'")

	# Cleanup cleanly
	DestructibleBlock.clear_all_debris()
	chapter.queue_free()
	await tree.process_frame
	await tree.physics_frame
	PhysicsLaws.reset_to_defaults()
	if tree.root != null and tree.root.world_3d != null:
		PhysicsLaws.apply_to_world(tree.root.world_3d)


func _test_chapter_4_scene_and_mechanics(tree: SceneTree) -> void:
	assert_true(
		ResourceLoader.exists(CHAPTER_4_SCENE_PATH),
		"Chapter 4 scene must exist at %s" % CHAPTER_4_SCENE_PATH
	)
	if not ResourceLoader.exists(CHAPTER_4_SCENE_PATH):
		return

	var packed: Resource = load(CHAPTER_4_SCENE_PATH)
	assert_true(packed is PackedScene, "chapter_4.tscn must load as PackedScene")
	if not (packed is PackedScene):
		return

	var chapter: Node3D = (packed as PackedScene).instantiate() as Node3D
	assert_not_null(chapter, "Chapter 4 scene must instantiate as Node3D")
	if chapter == null:
		return

	tree.root.add_child(chapter)
	await tree.process_frame

	assert_not_null(chapter.get_script(), "Chapter 4 root must have ChapterController script attached")
	assert_eq(str(chapter.get("chapter_id")), "chapter_4", "Chapter 4 chapter_id must be 'chapter_4'")
	_assert_font_safe_text(str(chapter.get("chapter_title")), "Chapter 4 chapter_title")
	var ch4_notes: PackedStringArray = chapter.get("margin_notes") as PackedStringArray
	for note_idx: int in range(ch4_notes.size()):
		_assert_font_safe_text(ch4_notes[note_idx], "Chapter 4 margin_notes[%d]" % note_idx)

	var expected_laws: Array[String] = ["fluid_density", "hero_mass", "gravity"]
	var actual_laws: Array[String] = []
	for law: String in PhysicsLaws.active_laws:
		actual_laws.append(law)
	assert_eq(actual_laws, expected_laws, "PhysicsLaws.active_laws in Chapter 4 must equal ['fluid_density', 'hero_mass', 'gravity']")

	var hero: HeroBall = chapter.call("get_hero") as HeroBall if chapter.has_method("get_hero") else null
	var goal: GoalFlag = chapter.call("get_goal") as GoalFlag if chapter.has_method("get_goal") else null
	var cam: Camera3D = chapter.call("get_camera") as Camera3D if chapter.has_method("get_camera") else null
	assert_not_null(hero, "Chapter 4 must contain a HeroBall (get_hero() != null)")
	assert_not_null(goal, "Chapter 4 must contain a GoalFlag (get_goal() != null)")
	assert_not_null(cam, "Chapter 4 must contain a Camera3D (get_camera() != null)")

	var counts: Dictionary = {
		"erasers": 0,
		"dominoes": 0,
		"pendulums": 0,
		"catapults": 0,
		"checkpoints": 0,
		"hazards": 0,
		"friction_surfaces": 0,
		"destructibles": 0,
		"pressure_gates": 0,
		"fluid_tanks": 0,
		"buoyant_rafts": 0,
	}
	var meshes: Array[MeshInstance3D] = []
	var friction_surfaces: Array[FrictionSurface] = []
	var destructibles: Array[DestructibleBlock] = []
	var invalid_transforms: Array[String] = []
	var pressure_gates: Array[PressureGate] = []
	_inspect_subtree(chapter, counts, meshes, friction_surfaces, destructibles, invalid_transforms, pressure_gates)

	assert_true(int(counts["fluid_tanks"]) >= 3, "Chapter 4 must have >= 3 FluidTank nodes (got %d)" % int(counts["fluid_tanks"]))
	assert_true(int(counts["buoyant_rafts"]) >= 1, "Chapter 4 must have >= 1 BuoyantRaft nodes (got %d)" % int(counts["buoyant_rafts"]))
	assert_true(pressure_gates.size() >= 1, "Chapter 4 must have >= 1 PressureGate nodes (got %d)" % pressure_gates.size())
	assert_true(int(counts["checkpoints"]) >= 2, "Chapter 4 must have >= 2 CheckpointPin nodes (got %d)" % int(counts["checkpoints"]))
	assert_true(int(counts["hazards"]) >= 2, "Chapter 4 must have >= 2 HazardStrip nodes (got %d)" % int(counts["hazards"]))
	assert_eq(invalid_transforms.size(), 0, "Chapter 4 must have zero NaN/non-finite transforms: %s" % str(invalid_transforms))

	assert_gt(float(meshes.size()), 0.0, "Chapter 4 must contain MeshInstance3D nodes")
	var untextured_names: Array[String] = []
	for mesh_node: MeshInstance3D in meshes:
		var mat: Material = _get_effective_material(mesh_node)
		var has_tex: bool = mat is StandardMaterial3D and (mat as StandardMaterial3D).albedo_texture != null
		if not has_tex:
			untextured_names.append(str(mesh_node.get_path()))
	assert_eq(
		untextured_names.size(),
		0,
		"Every MeshInstance3D in Chapter 4 must use a textured StandardMaterial3D; untextured: %s" % str(untextured_names)
	)

	# Initial settle check
	for _i: int in range(25):
		await tree.physics_frame
	if hero != null:
		assert_true(is_finite(hero.global_position.x) and is_finite(hero.global_position.y) and is_finite(hero.global_position.z), "Chapter 4 HeroBall position must remain finite after settle")
		assert_gt(hero.global_position.y, hero.out_of_bounds_y, "Chapter 4 HeroBall must not fall out of bounds on settle")

	# Anti-cheese 1: FluidTank1 buoyancy (floats upward at m=1.0, rho=3.5; sinks at rho=0.2)
	var tank1: FluidTank = chapter.get_node_or_null("Zone1/FluidTank1") as FluidTank
	assert_not_null(tank1, "Chapter 4 must contain Zone1/FluidTank1")
	if hero != null and tank1 != null:
		PhysicsLaws.gravity = 9.8
		PhysicsLaws.hero_mass = 1.0
		PhysicsLaws.fluid_density = 3.5
		hero.linear_velocity = Vector3.ZERO
		hero.angular_velocity = Vector3.ZERO
		hero.global_position = Vector3(tank1.global_position.x - 1.5, tank1.global_position.y - 0.8, 0.0)
		hero.sleeping = false
		await tree.physics_frame
		var start_rise_y: float = hero.global_position.y
		var max_rise_y: float = start_rise_y
		for _i: int in range(28):
			await tree.physics_frame
			max_rise_y = maxf(max_rise_y, hero.global_position.y)
		assert_gt(max_rise_y, start_rise_y + 0.35, "HeroBall in FluidTank1 at m=1.0, rho=3.5 must float upward (start %.2f -> max %.2f)" % [start_rise_y, max_rise_y])

		PhysicsLaws.fluid_density = 0.2
		hero.linear_velocity = Vector3.ZERO
		hero.angular_velocity = Vector3.ZERO
		hero.global_position = Vector3(tank1.global_position.x - 1.5, tank1.global_position.y + 1.0, 0.0)
		hero.sleeping = false
		await tree.physics_frame
		var start_sink_y: float = hero.global_position.y
		for _i: int in range(28):
			await tree.physics_frame
		assert_lt(hero.global_position.y, start_sink_y - 0.35, "HeroBall in FluidTank1 at rho=0.2 must sink downward (start %.2f -> end %.2f)" % [start_sink_y, hero.global_position.y])

		# Inversion check: g = -10.0 in FluidTank must invert current_buoyancy_force.y < 0.0
		PhysicsLaws.gravity = -10.0
		PhysicsLaws.fluid_density = 3.5
		hero.linear_velocity = Vector3.ZERO
		hero.angular_velocity = Vector3.ZERO
		hero.global_position = Vector3(tank1.global_position.x - 1.5, tank1.global_position.y, 0.0)
		hero.sleeping = false
		for _i: int in range(5):
			await tree.physics_frame
		assert_lt(hero.current_buoyancy_force.y, 0.0, "Inverted gravity g=-10.0 inside FluidTank1 must invert buoyancy downward (y < 0.0)")

		PhysicsLaws.reset_to_defaults()
		PhysicsLaws.configure_for_chapter("chapter_4")
		PhysicsLaws.apply_to_world(tree.root.world_3d)

	# Anti-cheese 2: Underwater PressureGate1 stays closed at m=2.0 and opens at m=8.5
	var pgate1: PressureGate = chapter.get_node_or_null("Zone2/PressureGate1") as PressureGate
	assert_not_null(pgate1, "Chapter 4 must contain Zone2/PressureGate1")
	if hero != null and pgate1 != null:
		pgate1.reset_gate()
		PhysicsLaws.gravity = 9.8
		PhysicsLaws.fluid_density = 1.0
		PhysicsLaws.hero_mass = 2.0
		hero.linear_velocity = Vector3.ZERO
		hero.angular_velocity = Vector3.ZERO
		hero.global_position = pgate1.global_position + Vector3(0.0, 0.65, 0.0)
		hero.sleeping = false
		for _i: int in range(18):
			await tree.physics_frame
		assert_false(pgate1.is_gate_open(), "Underwater PressureGate1 must stay closed at default m=2.0")

		PhysicsLaws.hero_mass = 8.5
		hero.linear_velocity = Vector3.ZERO
		hero.global_position = pgate1.global_position + Vector3(0.0, 0.65, 0.0)
		hero.sleeping = false
		for _i: int in range(20):
			await tree.physics_frame
		assert_true(pgate1.is_gate_open(), "Underwater PressureGate1 must open when heavy HeroBall (m=8.5) presses ScalePlate")
		pgate1.reset_gate()
		PhysicsLaws.hero_mass = PhysicsLaws.DEFAULT_HERO_MASS

	# Verify contextual margin notes across Zone 2 and Zone 3 thresholds
	if hero != null:
		hero.linear_velocity = Vector3.ZERO
		hero.angular_velocity = Vector3.ZERO
		hero.global_position = Vector3(-16.6, 2.0, 0.0)
		await tree.physics_frame
		await tree.process_frame
		await tree.process_frame

	var note_history: Array[String] = []
	if chapter.has_signal("margin_note_changed"):
		chapter.connect("margin_note_changed", func(note_text: String) -> void:
			note_history.append(note_text)
		)
	if hero != null:
		hero.linear_velocity = Vector3.ZERO
		hero.angular_velocity = Vector3.ZERO
		hero.global_position = Vector3(-5.0, 5.5, 0.0)
		await tree.physics_frame
		await tree.process_frame
		await tree.process_frame
		hero.linear_velocity = Vector3.ZERO
		hero.angular_velocity = Vector3.ZERO
		hero.global_position = Vector3(4.0, 5.5, 0.0)
		await tree.physics_frame
		await tree.process_frame
		await tree.process_frame
		assert_eq(note_history.size(), 2, "Chapter 4 must emit 2 margin_note_changed updates across Zone 2 and Zone 3")
		if note_history.size() == 2:
			assert_true(note_history[0] != note_history[1], "Chapter 4 margin notes in Zone 2 and Zone 3 must differ")

	# Verify GoalFlag completion
	var completion_data: Dictionary = {"emitted": false, "chapter_id": ""}
	if chapter.has_signal("chapter_completed"):
		chapter.connect("chapter_completed", func(cid: String, _elapsed: float, _stars: int) -> void:
			completion_data["emitted"] = true
			completion_data["chapter_id"] = cid
		)
	if hero != null and goal != null:
		hero.linear_velocity = Vector3.ZERO
		hero.angular_velocity = Vector3.ZERO
		hero.global_position = goal.global_position + Vector3(0.0, 0.7, 0.0)
		for _i: int in range(6):
			await tree.physics_frame

	assert_true(bool(completion_data["emitted"]), "Moving HeroBall onto Chapter 4 GoalFlag must emit chapter_completed")
	assert_eq(str(completion_data["chapter_id"]), "chapter_4", "Chapter 4 chapter_completed must report 'chapter_4'")

	chapter.queue_free()
	await tree.process_frame
	await tree.physics_frame
	PhysicsLaws.reset_to_defaults()
	if tree.root != null and tree.root.world_3d != null:
		PhysicsLaws.apply_to_world(tree.root.world_3d)


func _test_chapter_5_scene_and_mechanics(tree: SceneTree) -> void:
	assert_true(
		ResourceLoader.exists(CHAPTER_5_SCENE_PATH),
		"Chapter 5 scene must exist at %s" % CHAPTER_5_SCENE_PATH
	)
	if not ResourceLoader.exists(CHAPTER_5_SCENE_PATH):
		return

	var packed: Resource = load(CHAPTER_5_SCENE_PATH)
	assert_true(packed is PackedScene, "chapter_5.tscn must load as PackedScene")
	if not (packed is PackedScene):
		return

	var chapter: Node3D = (packed as PackedScene).instantiate() as Node3D
	assert_not_null(chapter, "Chapter 5 scene must instantiate as Node3D")
	if chapter == null:
		return

	tree.root.add_child(chapter)
	await tree.process_frame

	assert_not_null(chapter.get_script(), "Chapter 5 root must have ChapterController script attached")
	assert_eq(str(chapter.get("chapter_id")), "chapter_5", "Chapter 5 chapter_id must be 'chapter_5'")
	_assert_font_safe_text(str(chapter.get("chapter_title")), "Chapter 5 chapter_title")
	var ch5_notes: PackedStringArray = chapter.get("margin_notes") as PackedStringArray
	for note_idx: int in range(ch5_notes.size()):
		_assert_font_safe_text(ch5_notes[note_idx], "Chapter 5 margin_notes[%d]" % note_idx)

	var expected_laws: Array[String] = ["mirror_angle", "hero_mass", "magnetic_field", "gravity"]
	var actual_laws: Array[String] = []
	for law: String in PhysicsLaws.active_laws:
		actual_laws.append(law)
	assert_eq(actual_laws, expected_laws, "PhysicsLaws.active_laws in Chapter 5 must equal ['mirror_angle', 'hero_mass', 'magnetic_field', 'gravity']")

	var hero: HeroBall = chapter.call("get_hero") as HeroBall if chapter.has_method("get_hero") else null
	var goal: GoalFlag = chapter.call("get_goal") as GoalFlag if chapter.has_method("get_goal") else null
	var cam: Camera3D = chapter.call("get_camera") as Camera3D if chapter.has_method("get_camera") else null
	assert_not_null(hero, "Chapter 5 must contain a HeroBall (get_hero() != null)")
	assert_not_null(goal, "Chapter 5 must contain a GoalFlag (get_goal() != null)")
	assert_not_null(cam, "Chapter 5 must contain a Camera3D (get_camera() != null)")

	var counts: Dictionary = {
		"erasers": 0,
		"dominoes": 0,
		"pendulums": 0,
		"catapults": 0,
		"checkpoints": 0,
		"hazards": 0,
		"friction_surfaces": 0,
		"destructibles": 0,
		"magnets": 0,
		"metal_beams": 0,
		"steel_balls": 0,
		"laser_emitters": 0,
		"optic_mirrors": 0,
		"photo_sensor_gates": 0,
	}
	var meshes: Array[MeshInstance3D] = []
	var friction_surfaces: Array[FrictionSurface] = []
	var destructibles: Array[DestructibleBlock] = []
	var invalid_transforms: Array[String] = []
	var pressure_gates: Array[PressureGate] = []
	_inspect_subtree(chapter, counts, meshes, friction_surfaces, destructibles, invalid_transforms, pressure_gates)

	assert_true(int(counts["laser_emitters"]) >= 2, "Chapter 5 must have >= 2 LaserEmitter nodes (got %d)" % int(counts["laser_emitters"]))
	assert_true(int(counts["optic_mirrors"]) >= 2, "Chapter 5 must have >= 2 OpticMirror nodes (got %d)" % int(counts["optic_mirrors"]))
	assert_true(int(counts["photo_sensor_gates"]) >= 2, "Chapter 5 must have >= 2 PhotoSensorGate nodes (got %d)" % int(counts["photo_sensor_gates"]))
	assert_true(destructibles.size() >= 2, "Chapter 5 must have >= 2 DestructibleBlock nodes (got %d)" % destructibles.size())
	var high_threshold_blocks: int = 0
	for block: DestructibleBlock in destructibles:
		if block.break_impulse_threshold >= 34.0:
			high_threshold_blocks += 1
	assert_true(high_threshold_blocks >= 2, "Chapter 5 must have >= 2 DestructibleBlock nodes with break_impulse_threshold >= 34.0 (got %d)" % high_threshold_blocks)
	assert_true(int(counts["magnets"]) >= 1, "Chapter 5 must have >= 1 MagnetCoil nodes (got %d)" % int(counts["magnets"]))
	assert_true(int(counts["metal_beams"]) + int(counts["steel_balls"]) >= 1, "Chapter 5 must have >= 1 MetalBeam or SteelBall nodes")
	assert_true(int(counts["checkpoints"]) >= 2, "Chapter 5 must have >= 2 CheckpointPin nodes (got %d)" % int(counts["checkpoints"]))
	assert_true(int(counts["hazards"]) >= 2, "Chapter 5 must have >= 2 HazardStrip nodes (got %d)" % int(counts["hazards"]))
	assert_eq(invalid_transforms.size(), 0, "Chapter 5 must have zero NaN/non-finite transforms: %s" % str(invalid_transforms))

	assert_gt(float(meshes.size()), 0.0, "Chapter 5 must contain MeshInstance3D nodes")
	var untextured_names: Array[String] = []
	for mesh_node: MeshInstance3D in meshes:
		var mat: Material = _get_effective_material(mesh_node)
		var has_tex: bool = mat is StandardMaterial3D and (mat as StandardMaterial3D).albedo_texture != null
		if not has_tex:
			untextured_names.append(str(mesh_node.get_path()))
	assert_eq(
		untextured_names.size(),
		0,
		"Every MeshInstance3D in Chapter 5 must use a textured StandardMaterial3D; untextured: %s" % str(untextured_names)
	)

	# Initial settle check
	for _i: int in range(15):
		await tree.physics_frame
	if hero != null:
		assert_true(is_finite(hero.global_position.x) and is_finite(hero.global_position.y) and is_finite(hero.global_position.z), "Chapter 5 HeroBall position must remain finite after settle")
		assert_gt(hero.global_position.y, hero.out_of_bounds_y, "Chapter 5 HeroBall must not fall out of bounds on settle")

	# Anti-cheese 1: Zone1 PhotoSensorGate1 starts closed (DestructibleBlock blocks beam, mirror_angle=0)
	var gate1: PhotoSensorGate = chapter.get_node_or_null("Zone1/PhotoSensorGate1") as PhotoSensorGate
	var block1: DestructibleBlock = chapter.get_node_or_null("Zone1/Block1_1") as DestructibleBlock
	assert_not_null(gate1, "Chapter 5 must contain Zone1/PhotoSensorGate1")
	assert_not_null(block1, "Chapter 5 must contain Zone1/Block1_1")
	if gate1 != null and block1 != null and hero != null:
		assert_false(gate1.is_gate_open(), "PhotoSensorGate1 must start closed while Block1_1 blocks LaserEmitter1 and mirror_angle=0")

		# Even with target mirror_angle=+35, blocked beam cannot open PhotoSensorGate1
		PhysicsLaws.mirror_angle = 35.0
		for _i: int in range(6):
			await tree.physics_frame
		assert_false(gate1.is_gate_open(), "PhotoSensorGate1 must remain closed while Block1_1 blocks the laser beam")

		# Default m=2.0 HeroBall rolling into Block1_1 must NOT shatter it (threshold=34.0)
		var shattered_z1: Dictionary = {"n": 0}
		block1.shattered.connect(func(_pos: Vector3, _imp: float) -> void:
			shattered_z1["n"] = int(shattered_z1["n"]) + 1
		)
		PhysicsLaws.hero_mass = 2.0
		hero.linear_velocity = Vector3(6.2, 0.0, 0.0)
		hero.angular_velocity = Vector3.ZERO
		hero.global_position = Vector3(-14.2, 0.48, 0.0)
		hero.previous_linear_velocity = Vector3(6.2, 0.0, 0.0)
		hero.sleeping = false
		for _i: int in range(25):
			await tree.physics_frame
		assert_eq(int(shattered_z1["n"]), 0, "Default m=2.0 HeroBall must NOT shatter Block1_1 (threshold=34.0)")

		# Heavy m=9.0 HeroBall shatters Block1_1 -> clear beam + mirror_angle=+35.0 opens PhotoSensorGate1
		PhysicsLaws.hero_mass = 9.0
		hero.linear_velocity = Vector3(9.5, 0.0, 0.0)
		hero.angular_velocity = Vector3.ZERO
		hero.global_position = Vector3(-14.2, 0.48, 0.0)
		hero.previous_linear_velocity = Vector3(9.5, 0.0, 0.0)
		hero.sleeping = false
		for _i: int in range(30):
			await tree.physics_frame
			if int(shattered_z1["n"]) > 0:
				break
		assert_true(int(shattered_z1["n"]) >= 1, "Heavy m=9.0 HeroBall must shatter Block1_1")

		PhysicsLaws.mirror_angle = 35.0
		for _i: int in range(8):
			await tree.physics_frame
		assert_true(gate1.is_gate_open(), "After breaking Block1_1 and setting mirror_angle=+35.0, reflected beam must open PhotoSensorGate1")

	# Anti-cheese 2: Zone2 PhotoSensorGate2 starts closed due to SteelBall1; magnet + mirror_angle=-35.0 opens it
	var gate2: PhotoSensorGate = chapter.get_node_or_null("Zone2/PhotoSensorGate2") as PhotoSensorGate
	var steel1: MetalBody = chapter.get_node_or_null("Zone2/SteelBall1") as MetalBody
	assert_not_null(gate2, "Chapter 5 must contain Zone2/PhotoSensorGate2")
	assert_not_null(steel1, "Chapter 5 must contain Zone2/SteelBall1")
	if gate2 != null and steel1 != null:
		PhysicsLaws.magnetic_field = 0.0
		PhysicsLaws.mirror_angle = -35.0
		for _i: int in range(12):
			await tree.physics_frame
		assert_false(gate2.is_gate_open(), "PhotoSensorGate2 must stay closed while SteelBall1 blocks LaserEmitter2 beam")

		# Enable magnetic attraction (B=+1.0) to lift SteelBall1 off the beam path
		PhysicsLaws.magnetic_field = 1.0
		for _i: int in range(38):
			await tree.physics_frame
		assert_true(gate2.is_gate_open(), "After MagnetCoil1 clears SteelBall1 (B=+1.0) at mirror_angle=-35.0, PhotoSensorGate2 must open")

	# Verify contextual margin notes across Zone 2 and Zone 3 thresholds
	if hero != null:
		hero.linear_velocity = Vector3.ZERO
		hero.angular_velocity = Vector3.ZERO
		hero.global_position = Vector3(-16.6, 2.0, 0.0)
		await tree.physics_frame
		await tree.process_frame

	var note_history: Array[String] = []
	if chapter.has_signal("margin_note_changed"):
		chapter.connect("margin_note_changed", func(note_text: String) -> void:
			note_history.append(note_text)
		)
	if hero != null:
		hero.linear_velocity = Vector3.ZERO
		hero.angular_velocity = Vector3.ZERO
		hero.global_position = Vector3(-3.5, 0.6, 0.0)
		await tree.physics_frame
		await tree.process_frame
		await tree.process_frame
		hero.linear_velocity = Vector3.ZERO
		hero.angular_velocity = Vector3.ZERO
		hero.global_position = Vector3(7.5, 0.6, 0.0)
		await tree.physics_frame
		await tree.process_frame
		await tree.process_frame
		assert_eq(note_history.size(), 2, "Chapter 5 must emit 2 margin_note_changed updates across Zone 2 and Zone 3")
		if note_history.size() == 2:
			assert_true(note_history[0] != note_history[1], "Chapter 5 margin notes in Zone 2 and Zone 3 must differ")

	# Verify GoalFlag completion
	var completion_data: Dictionary = {"emitted": false, "chapter_id": ""}
	if chapter.has_signal("chapter_completed"):
		chapter.connect("chapter_completed", func(cid: String, _elapsed: float, _stars: int) -> void:
			completion_data["emitted"] = true
			completion_data["chapter_id"] = cid
		)
	if hero != null and goal != null:
		hero.linear_velocity = Vector3.ZERO
		hero.angular_velocity = Vector3.ZERO
		hero.global_position = goal.global_position + Vector3(0.0, 0.7, 0.0)
		for _i: int in range(6):
			await tree.physics_frame

	assert_true(bool(completion_data["emitted"]), "Moving HeroBall onto Chapter 5 GoalFlag must emit chapter_completed")
	assert_eq(str(completion_data["chapter_id"]), "chapter_5", "Chapter 5 chapter_completed must report 'chapter_5'")

	DestructibleBlock.clear_all_debris()
	chapter.queue_free()
	await tree.process_frame
	await tree.physics_frame
	PhysicsLaws.reset_to_defaults()
	if tree.root != null and tree.root.world_3d != null:
		PhysicsLaws.apply_to_world(tree.root.world_3d)


func _test_chapter_6_scene_and_mechanics(tree: SceneTree) -> void:
	assert_true(
		ResourceLoader.exists(CHAPTER_6_SCENE_PATH),
		"Chapter 6 scene must exist at %s" % CHAPTER_6_SCENE_PATH
	)
	if not ResourceLoader.exists(CHAPTER_6_SCENE_PATH):
		return

	var packed: Resource = load(CHAPTER_6_SCENE_PATH)
	assert_true(packed is PackedScene, "chapter_6.tscn must load as PackedScene")
	if not (packed is PackedScene):
		return

	var chapter: Node3D = (packed as PackedScene).instantiate() as Node3D
	assert_not_null(chapter, "Chapter 6 scene must instantiate as Node3D")
	if chapter == null:
		return

	tree.root.add_child(chapter)
	await tree.process_frame

	assert_not_null(chapter.get_script(), "Chapter 6 root must have ChapterController script attached")
	assert_eq(str(chapter.get("chapter_id")), "chapter_6", "Chapter 6 chapter_id must be 'chapter_6'")
	assert_eq(str(chapter.get("chapter_title")), "§6. Контрольная работа", "Chapter 6 chapter_title must match spec")
	_assert_font_safe_text(str(chapter.get("chapter_title")), "Chapter 6 chapter_title")
	var ch6_notes: PackedStringArray = chapter.get("margin_notes") as PackedStringArray
	assert_true(ch6_notes.size() >= 4, "Chapter 6 must define margin notes for all 4 exam chambers")
	for note_idx: int in range(ch6_notes.size()):
		_assert_font_safe_text(ch6_notes[note_idx], "Chapter 6 margin_notes[%d]" % note_idx)

	var expected_laws: Array[String] = [
		"gravity",
		"elasticity",
		"friction",
		"hero_mass",
		"magnetic_field",
		"fluid_density",
		"mirror_angle",
	]
	var actual_laws: Array[String] = []
	for law: String in PhysicsLaws.active_laws:
		actual_laws.append(law)
	assert_eq(actual_laws, expected_laws, "PhysicsLaws.active_laws in Chapter 6 must activate all 7 laws")

	var hero: HeroBall = chapter.call("get_hero") as HeroBall if chapter.has_method("get_hero") else null
	var goal: GoalFlag = chapter.call("get_goal") as GoalFlag if chapter.has_method("get_goal") else null
	var cam: Camera3D = chapter.call("get_camera") as Camera3D if chapter.has_method("get_camera") else null
	assert_not_null(hero, "Chapter 6 must contain a HeroBall (get_hero() != null)")
	assert_not_null(goal, "Chapter 6 must contain a GoalFlag (get_goal() != null)")
	assert_not_null(cam, "Chapter 6 must contain a Camera3D (get_camera() != null)")
	assert_approx(float(chapter.get("camera_z")), 18.6, 0.01, "Chapter 6 camera_z must be 18.6")
	assert_approx(float(chapter.get("camera_min_x")), -8.5, 0.01, "Chapter 6 camera_min_x must be -8.5")
	assert_approx(float(chapter.get("camera_max_x")), 8.5, 0.01, "Chapter 6 camera_max_x must be 8.5")

	var counts: Dictionary = {
		"erasers": 0,
		"dominoes": 0,
		"pendulums": 0,
		"catapults": 0,
		"checkpoints": 0,
		"hazards": 0,
		"friction_surfaces": 0,
		"destructibles": 0,
		"pressure_gates": 0,
		"fluid_tanks": 0,
		"buoyant_rafts": 0,
		"magnets": 0,
		"metal_beams": 0,
		"steel_balls": 0,
		"laser_emitters": 0,
		"optic_mirrors": 0,
		"photo_sensor_gates": 0,
	}
	var meshes: Array[MeshInstance3D] = []
	var friction_surfaces: Array[FrictionSurface] = []
	var destructibles: Array[DestructibleBlock] = []
	var invalid_transforms: Array[String] = []
	var pressure_gates: Array[PressureGate] = []
	_inspect_subtree(chapter, counts, meshes, friction_surfaces, destructibles, invalid_transforms, pressure_gates)

	assert_true(int(counts["erasers"]) >= 1, "Chapter 6 must have >= 1 BouncyEraser nodes (got %d)" % int(counts["erasers"]))
	assert_true(friction_surfaces.size() >= 1, "Chapter 6 must have >= 1 FrictionSurface nodes (got %d)" % friction_surfaces.size())
	var high_threshold_blocks: int = 0
	for block: DestructibleBlock in destructibles:
		if block.break_impulse_threshold >= 34.0:
			high_threshold_blocks += 1
	assert_true(high_threshold_blocks >= 4, "Chapter 6 must have >= 4 DestructibleBlock nodes with break_impulse_threshold >= 34.0 (got %d)" % high_threshold_blocks)
	assert_true(pressure_gates.size() >= 1, "Chapter 6 must have >= 1 PressureGate nodes (got %d)" % pressure_gates.size())
	assert_true(int(counts["fluid_tanks"]) >= 1, "Chapter 6 must have >= 1 FluidTank nodes (got %d)" % int(counts["fluid_tanks"]))
	assert_true(int(counts["magnets"]) >= 1, "Chapter 6 must have >= 1 MagnetCoil nodes (got %d)" % int(counts["magnets"]))
	assert_true(int(counts["metal_beams"]) + int(counts["steel_balls"]) >= 1, "Chapter 6 must have >= 1 MetalBeam or SteelBall nodes")
	assert_true(int(counts["laser_emitters"]) >= 1, "Chapter 6 must have >= 1 LaserEmitter nodes (got %d)" % int(counts["laser_emitters"]))
	assert_true(int(counts["optic_mirrors"]) >= 1, "Chapter 6 must have >= 1 OpticMirror nodes (got %d)" % int(counts["optic_mirrors"]))
	assert_true(int(counts["photo_sensor_gates"]) >= 1, "Chapter 6 must have >= 1 PhotoSensorGate nodes (got %d)" % int(counts["photo_sensor_gates"]))
	assert_true(int(counts["checkpoints"]) >= 2, "Chapter 6 must have >= 2 CheckpointPin nodes (got %d)" % int(counts["checkpoints"]))
	assert_true(int(counts["hazards"]) >= 2, "Chapter 6 must have >= 2 HazardStrip nodes (got %d)" % int(counts["hazards"]))
	assert_eq(invalid_transforms.size(), 0, "Chapter 6 must have zero NaN/non-finite transforms: %s" % str(invalid_transforms))

	assert_gt(float(meshes.size()), 0.0, "Chapter 6 must contain MeshInstance3D nodes")
	var untextured_names: Array[String] = []
	for mesh_node: MeshInstance3D in meshes:
		var mat: Material = _get_effective_material(mesh_node)
		var has_tex: bool = mat is StandardMaterial3D and (mat as StandardMaterial3D).albedo_texture != null
		if not has_tex:
			untextured_names.append(str(mesh_node.get_path()))
	assert_eq(
		untextured_names.size(),
		0,
		"Every MeshInstance3D in Chapter 6 must use a textured StandardMaterial3D; untextured: %s" % str(untextured_names)
	)

	# Initial settle check
	for _i: int in range(15):
		await tree.physics_frame
	if hero != null:
		assert_true(is_finite(hero.global_position.x) and is_finite(hero.global_position.y) and is_finite(hero.global_position.z), "Chapter 6 HeroBall position must remain finite after settle")
		assert_gt(hero.global_position.y, hero.out_of_bounds_y, "Chapter 6 HeroBall must not fall out of bounds on settle")

	# Anti-cheese Chamber 1: BouncyEraser1 at e=0.35 stays below Balcony1 (3.4m), e=0.90 launches above 4.2m
	var eraser1: BouncyEraser = chapter.get_node_or_null("Zone1/BouncyEraser1") as BouncyEraser
	assert_not_null(eraser1, "Chapter 6 must contain Zone1/BouncyEraser1")
	if hero != null and eraser1 != null:
		var bounce_state: Dictionary = {"count": 0}
		eraser1.bounced.connect(func(_strength: float, _pos: Vector3) -> void:
			bounce_state["count"] = int(bounce_state["count"]) + 1
		)

		PhysicsLaws.elasticity = 0.35
		hero.linear_velocity = Vector3.ZERO
		hero.angular_velocity = Vector3.ZERO
		hero.global_position = eraser1.global_position + Vector3(0.0, 1.8, 0.0)
		hero.sleeping = false
		var max_y_default: float = -100.0
		for _i: int in range(60):
			await tree.physics_frame
			if int(bounce_state["count"]) > 0:
				max_y_default = maxf(max_y_default, hero.global_position.y)
		assert_true(int(bounce_state["count"]) >= 1, "HeroBall dropped onto Chapter 6 BouncyEraser1 at e=0.35 must bounce")
		assert_lt(max_y_default, 3.25, "At default e=0.35, Chapter 6 BouncyEraser1 apex (%.2fm) must stay < 3.25m (below Balcony1 3.4m)" % max_y_default)

		bounce_state["count"] = 0
		PhysicsLaws.elasticity = 0.90
		hero.linear_velocity = Vector3.ZERO
		hero.angular_velocity = Vector3.ZERO
		hero.global_position = eraser1.global_position + Vector3(0.0, 2.2, 0.0)
		hero.sleeping = false
		var max_y_high: float = -100.0
		for _i: int in range(80):
			await tree.physics_frame
			if int(bounce_state["count"]) > 0:
				max_y_high = maxf(max_y_high, hero.global_position.y)
		assert_true(int(bounce_state["count"]) >= 1, "HeroBall dropped onto Chapter 6 BouncyEraser1 at e=0.90 must bounce")
		assert_gt(max_y_high, 4.2, "At e=0.90, Chapter 6 BouncyEraser1 apex (%.2fm) must exceed 4.2m onto Balcony1" % max_y_high)
		PhysicsLaws.elasticity = PhysicsLaws.DEFAULT_ELASTICITY

	# Anti-cheese Chamber 2: DestructibleBlock (threshold=34.0) + PressureGate1 (required_mass=6.0)
	var block2_1: DestructibleBlock = chapter.get_node_or_null("Zone2/Block2_1") as DestructibleBlock
	var pgate1: PressureGate = chapter.get_node_or_null("Zone2/PressureGate1") as PressureGate
	assert_not_null(block2_1, "Chapter 6 must contain Zone2/Block2_1")
	assert_not_null(pgate1, "Chapter 6 must contain Zone2/PressureGate1")
	if hero != null and block2_1 != null and pgate1 != null:
		pgate1.reset_gate()
		assert_false(pgate1.is_gate_open(), "Chapter 6 PressureGate1 must start closed")

		var shattered_z2: Dictionary = {"n": 0}
		block2_1.shattered.connect(func(_pos: Vector3, _imp: float) -> void:
			shattered_z2["n"] = int(shattered_z2["n"]) + 1
		)
		PhysicsLaws.hero_mass = 2.0
		hero.linear_velocity = Vector3(6.2, 0.0, 0.0)
		hero.angular_velocity = Vector3.ZERO
		hero.global_position = Vector3(-5.65, 0.48, 0.0)
		hero.previous_linear_velocity = Vector3(6.2, 0.0, 0.0)
		hero.sleeping = false
		for _i: int in range(25):
			await tree.physics_frame
		assert_eq(int(shattered_z2["n"]), 0, "Default m=2.0 HeroBall must NOT shatter Block2_1 (threshold=34.0)")

		PhysicsLaws.hero_mass = 9.0
		hero.linear_velocity = Vector3(9.5, 0.0, 0.0)
		hero.angular_velocity = Vector3.ZERO
		hero.global_position = Vector3(-5.65, 0.48, 0.0)
		hero.previous_linear_velocity = Vector3(9.5, 0.0, 0.0)
		hero.sleeping = false
		for _i: int in range(30):
			await tree.physics_frame
			if int(shattered_z2["n"]) > 0:
				break
		assert_true(int(shattered_z2["n"]) >= 1, "Heavy m=9.0 HeroBall must shatter Block2_1")

		PhysicsLaws.hero_mass = 2.0
		hero.linear_velocity = Vector3.ZERO
		hero.angular_velocity = Vector3.ZERO
		hero.global_position = pgate1.global_position + Vector3(0.0, 0.65, 0.0)
		hero.sleeping = false
		for _i: int in range(18):
			await tree.physics_frame
		assert_false(pgate1.is_gate_open(), "Chapter 6 PressureGate1 must remain closed at default m=2.0 (< 6.0)")

		PhysicsLaws.hero_mass = 9.0
		hero.linear_velocity = Vector3.ZERO
		hero.global_position = pgate1.global_position + Vector3(0.0, 0.65, 0.0)
		hero.sleeping = false
		for _i: int in range(20):
			await tree.physics_frame
		assert_true(pgate1.is_gate_open(), "Chapter 6 PressureGate1 must open when heavy HeroBall (m=9.0 >= 6.0) presses ScalePlate")
		pgate1.reset_gate()
		PhysicsLaws.hero_mass = PhysicsLaws.DEFAULT_HERO_MASS

	# Anti-cheese Chamber 3: FluidTank1 buoyancy switching (sink under baffle vs float onto ExitBalcony3)
	var tank1: FluidTank = chapter.get_node_or_null("Zone3/FluidTank1") as FluidTank
	assert_not_null(tank1, "Chapter 6 must contain Zone3/FluidTank1")
	if hero != null and tank1 != null:
		PhysicsLaws.gravity = 9.8
		PhysicsLaws.hero_mass = 6.0
		PhysicsLaws.fluid_density = 0.5
		hero.linear_velocity = Vector3.ZERO
		hero.angular_velocity = Vector3.ZERO
		hero.global_position = Vector3(tank1.global_position.x - 1.5, tank1.global_position.y + 0.8, 0.0)
		hero.sleeping = false
		await tree.physics_frame
		var sink_start_y: float = hero.global_position.y
		for _i: int in range(28):
			await tree.physics_frame
		assert_lt(hero.global_position.y, sink_start_y - 0.35, "HeroBall in Chapter 6 FluidTank1 at m=6.0, rho=0.5 must sink downward")

		PhysicsLaws.hero_mass = 0.75
		PhysicsLaws.fluid_density = 3.5
		hero.linear_velocity = Vector3.ZERO
		hero.angular_velocity = Vector3.ZERO
		hero.global_position = Vector3(tank1.global_position.x + 1.5, tank1.global_position.y - 0.9, 0.0)
		hero.sleeping = false
		await tree.physics_frame
		var rise_start_y: float = hero.global_position.y
		var rise_max_y: float = rise_start_y
		for _i: int in range(28):
			await tree.physics_frame
			rise_max_y = maxf(rise_max_y, hero.global_position.y)
		assert_gt(rise_max_y, rise_start_y + 0.35, "HeroBall in Chapter 6 FluidTank1 at m=0.75, rho=3.5 must float upward")

		PhysicsLaws.reset_to_defaults()
		PhysicsLaws.configure_for_chapter("chapter_6")
		PhysicsLaws.apply_to_world(tree.root.world_3d)

	# Anti-cheese Chamber 4: PhotoSensorGate1 starts closed (SteelBall1 + mirror_angle=0.0) and opens when cleared + mirror_angle=-35.0
	var sensor_gate1: PhotoSensorGate = chapter.get_node_or_null("Zone4/PhotoSensorGate1") as PhotoSensorGate
	var steel1: MetalBody = chapter.get_node_or_null("Zone4/SteelBall1") as MetalBody
	assert_not_null(sensor_gate1, "Chapter 6 must contain Zone4/PhotoSensorGate1")
	assert_not_null(steel1, "Chapter 6 must contain Zone4/SteelBall1")
	if sensor_gate1 != null and steel1 != null:
		PhysicsLaws.magnetic_field = 0.0
		PhysicsLaws.mirror_angle = 0.0
		for _i: int in range(10):
			await tree.physics_frame
		assert_false(sensor_gate1.is_gate_open(), "PhotoSensorGate1 must start closed when SteelBall1 blocks beam and mirror_angle=0.0")

		PhysicsLaws.mirror_angle = -35.0
		for _i: int in range(10):
			await tree.physics_frame
		assert_false(sensor_gate1.is_gate_open(), "PhotoSensorGate1 must remain closed while SteelBall1 blocks LaserEmitter1 beam")

		PhysicsLaws.magnetic_field = 1.0
		PhysicsLaws.mirror_angle = 0.0
		for _i: int in range(38):
			await tree.physics_frame
		assert_false(sensor_gate1.is_gate_open(), "PhotoSensorGate1 must remain closed after clearing SteelBall1 if mirror_angle=0.0")

		PhysicsLaws.mirror_angle = -35.0
		for _i: int in range(10):
			await tree.physics_frame
		assert_true(sensor_gate1.is_gate_open(), "PhotoSensorGate1 must open after MagnetCoil1 clears SteelBall1 (B=+1.0) and mirror_angle=-35.0")

	# Verify contextual margin notes across all 4 chambers
	if hero != null:
		hero.linear_velocity = Vector3.ZERO
		hero.angular_velocity = Vector3.ZERO
		hero.global_position = Vector3(-16.8, 1.65, 0.0)
		await tree.physics_frame
		await tree.process_frame
		await tree.process_frame

	var note_history: Array[String] = []
	if chapter.has_signal("margin_note_changed"):
		chapter.connect("margin_note_changed", func(note_text: String) -> void:
			note_history.append(note_text)
		)
	if hero != null:
		for test_x: float in [-8.0, 0.0, 8.0]:
			hero.linear_velocity = Vector3.ZERO
			hero.angular_velocity = Vector3.ZERO
			hero.global_position = Vector3(test_x, 1.0, 0.0)
			await tree.physics_frame
			await tree.process_frame
			await tree.process_frame
		assert_eq(note_history.size(), 3, "Chapter 6 must emit 3 margin_note_changed updates across Chambers 2, 3, and 4")
		if note_history.size() == 3:
			assert_true(note_history[0] != note_history[1] and note_history[1] != note_history[2] and note_history[0] != note_history[2], "Chapter 6 margin notes across chambers must all differ")

	# Verify GoalFlag completion
	var completion_data: Dictionary = {"emitted": false, "chapter_id": ""}
	if chapter.has_signal("chapter_completed"):
		chapter.connect("chapter_completed", func(cid: String, _elapsed: float, _stars: int) -> void:
			completion_data["emitted"] = true
			completion_data["chapter_id"] = cid
		)
	if hero != null and goal != null:
		hero.linear_velocity = Vector3.ZERO
		hero.angular_velocity = Vector3.ZERO
		hero.global_position = goal.global_position + Vector3(0.0, 0.7, 0.0)
		for _i: int in range(6):
			await tree.physics_frame

	assert_true(bool(completion_data["emitted"]), "Moving HeroBall onto Chapter 6 GoalFlag must emit chapter_completed")
	assert_eq(str(completion_data["chapter_id"]), "chapter_6", "Chapter 6 chapter_completed must report 'chapter_6'")

	DestructibleBlock.clear_all_debris()
	chapter.queue_free()
	await tree.process_frame
	await tree.physics_frame
	PhysicsLaws.reset_to_defaults()
	if tree.root != null and tree.root.world_3d != null:
		PhysicsLaws.apply_to_world(tree.root.world_3d)


func _test_chapter_7_scene_and_mechanics(tree: SceneTree) -> void:
	assert_true(
		ResourceLoader.exists(CHAPTER_7_SCENE_PATH),
		"Chapter 7 scene must exist at %s" % CHAPTER_7_SCENE_PATH
	)
	if not ResourceLoader.exists(CHAPTER_7_SCENE_PATH):
		return

	var packed: Resource = load(CHAPTER_7_SCENE_PATH)
	assert_true(packed is PackedScene, "chapter_7.tscn must load as PackedScene")
	if not (packed is PackedScene):
		return

	var chapter: Node3D = (packed as PackedScene).instantiate() as Node3D
	assert_not_null(chapter, "Chapter 7 scene must instantiate as Node3D")
	if chapter == null:
		return

	tree.root.add_child(chapter)
	await tree.process_frame

	assert_not_null(chapter.get_script(), "Chapter 7 root must have ChapterController script attached")
	assert_eq(str(chapter.get("chapter_id")), "chapter_7", "Chapter 7 chapter_id must be 'chapter_7'")
	assert_eq(str(chapter.get("chapter_title")), "§7. Аэродинамика и Потоки", "Chapter 7 chapter_title must match spec")
	_assert_font_safe_text(str(chapter.get("chapter_title")), "Chapter 7 chapter_title")
	var ch7_notes: PackedStringArray = chapter.get("margin_notes") as PackedStringArray
	assert_true(ch7_notes.size() >= 3, "Chapter 7 must define margin notes for all 3 zones")
	for note_idx: int in range(ch7_notes.size()):
		_assert_font_safe_text(ch7_notes[note_idx], "Chapter 7 margin_notes[%d]" % note_idx)

	var expected_laws: Array[String] = ["wind_power", "hero_mass", "gravity"]
	var actual_laws: Array[String] = []
	for law: String in PhysicsLaws.active_laws:
		actual_laws.append(law)
	assert_eq(actual_laws, expected_laws, "PhysicsLaws.active_laws in Chapter 7 must equal ['wind_power', 'hero_mass', 'gravity']")

	var hero: HeroBall = chapter.call("get_hero") as HeroBall if chapter.has_method("get_hero") else null
	var goal: GoalFlag = chapter.call("get_goal") as GoalFlag if chapter.has_method("get_goal") else null
	var cam: Camera3D = chapter.call("get_camera") as Camera3D if chapter.has_method("get_camera") else null
	assert_not_null(hero, "Chapter 7 must contain a HeroBall (get_hero() != null)")
	assert_not_null(goal, "Chapter 7 must contain a GoalFlag (get_goal() != null)")
	assert_not_null(cam, "Chapter 7 must contain a Camera3D (get_camera() != null)")
	assert_approx(float(chapter.get("camera_z")), 18.6, 0.01, "Chapter 7 camera_z must be 18.6")
	assert_approx(float(chapter.get("camera_min_x")), -8.5, 0.01, "Chapter 7 camera_min_x must be -8.5")
	assert_approx(float(chapter.get("camera_max_x")), 8.5, 0.01, "Chapter 7 camera_max_x must be 8.5")

	var counts: Dictionary = {
		"erasers": 0,
		"dominoes": 0,
		"pendulums": 0,
		"catapults": 0,
		"checkpoints": 0,
		"hazards": 0,
		"friction_surfaces": 0,
		"destructibles": 0,
		"pressure_gates": 0,
		"thermal_vents": 0,
		"timed_gates": 0,
	}
	var meshes: Array[MeshInstance3D] = []
	var friction_surfaces: Array[FrictionSurface] = []
	var destructibles: Array[DestructibleBlock] = []
	var invalid_transforms: Array[String] = []
	var pressure_gates: Array[PressureGate] = []
	_inspect_subtree(chapter, counts, meshes, friction_surfaces, destructibles, invalid_transforms, pressure_gates)

	assert_true(int(counts["thermal_vents"]) >= 3, "Chapter 7 must have >= 3 ThermalVent nodes (got %d)" % int(counts["thermal_vents"]))
	assert_true(pressure_gates.size() >= 1, "Chapter 7 must have >= 1 PressureGate nodes (got %d)" % pressure_gates.size())
	assert_true(int(counts["checkpoints"]) >= 2, "Chapter 7 must have >= 2 CheckpointPin nodes (got %d)" % int(counts["checkpoints"]))
	assert_true(int(counts["hazards"]) >= 2, "Chapter 7 must have >= 2 HazardStrip nodes (got %d)" % int(counts["hazards"]))
	assert_eq(invalid_transforms.size(), 0, "Chapter 7 must have zero NaN/non-finite transforms: %s" % str(invalid_transforms))

	assert_gt(float(meshes.size()), 0.0, "Chapter 7 must contain MeshInstance3D nodes")
	var untextured_names: Array[String] = []
	for mesh_node: MeshInstance3D in meshes:
		var mat: Material = _get_effective_material(mesh_node)
		var has_tex: bool = mat is StandardMaterial3D and (mat as StandardMaterial3D).albedo_texture != null
		if not has_tex:
			untextured_names.append(str(mesh_node.get_path()))
	assert_eq(
		untextured_names.size(),
		0,
		"Every MeshInstance3D in Chapter 7 must use a textured StandardMaterial3D; untextured: %s" % str(untextured_names)
	)

	# Initial settle check
	for _i: int in range(15):
		await tree.physics_frame
	if hero != null:
		assert_true(is_finite(hero.global_position.x) and is_finite(hero.global_position.y) and is_finite(hero.global_position.z), "Chapter 7 HeroBall position must remain finite after settle")
		assert_gt(hero.global_position.y, hero.out_of_bounds_y, "Chapter 7 HeroBall must not fall out of bounds on settle")

	# Anti-cheese 1: Zone1/ThermalVent1 stays on floor at (m=2.0, W=0.0) and (m=2.0, W=16.0), rises at (m=0.75, W=16.0)
	var vent1: Area3D = chapter.get_node_or_null("Zone1/ThermalVent1") as Area3D
	assert_not_null(vent1, "Chapter 7 must contain Zone1/ThermalVent1")
	assert_true(vent1 is ThermalVentScript, "Zone1/ThermalVent1 must use ThermalVent script")
	if hero != null and vent1 != null:
		PhysicsLaws.gravity = 9.8
		PhysicsLaws.hero_mass = 2.0
		PhysicsLaws.wind_power = 0.0
		hero.linear_velocity = Vector3.ZERO
		hero.angular_velocity = Vector3.ZERO
		hero.global_position = Vector3(vent1.global_position.x, 2.2, 0.0)
		hero.sleeping = false
		for _i: int in range(30):
			await tree.physics_frame
		assert_lt(hero.global_position.y, 1.0, "At default m=2.0, W=0.0 inside ThermalVent1, HeroBall must fall/stay on the floor (y=%.2f)" % hero.global_position.y)

		PhysicsLaws.hero_mass = 2.0
		PhysicsLaws.wind_power = 16.0
		hero.linear_velocity = Vector3.ZERO
		hero.angular_velocity = Vector3.ZERO
		hero.global_position = Vector3(vent1.global_position.x, 1.2, 0.0)
		hero.sleeping = false
		var max_y_heavy: float = hero.global_position.y
		for _i: int in range(30):
			await tree.physics_frame
			max_y_heavy = maxf(max_y_heavy, hero.global_position.y)
		assert_lt(max_y_heavy, 1.4, "At m=2.0, W=16.0 inside ThermalVent1, heavy HeroBall must not lift up (max_y=%.2f)" % max_y_heavy)

		PhysicsLaws.hero_mass = 0.75
		PhysicsLaws.wind_power = 16.0
		hero.linear_velocity = Vector3.ZERO
		hero.angular_velocity = Vector3.ZERO
		hero.global_position = Vector3(vent1.global_position.x, 1.2, 0.0)
		hero.sleeping = false
		var start_y_lift: float = hero.global_position.y
		var max_y_lift: float = start_y_lift
		for _i: int in range(32):
			await tree.physics_frame
			max_y_lift = maxf(max_y_lift, hero.global_position.y)
		assert_gt(max_y_lift, start_y_lift + 1.2, "At m=0.75, W=16.0 inside ThermalVent1, HeroBall must rise noticeably (start=%.2f -> max=%.2f)" % [start_y_lift, max_y_lift])

	# Anti-cheese 2: Zone2/PressureGate1 stays closed at m=2.0 and opens at m=9.0 + W=-12.0
	var pgate1: PressureGate = chapter.get_node_or_null("Zone2/PressureGate1") as PressureGate
	assert_not_null(pgate1, "Chapter 7 must contain Zone2/PressureGate1")
	if hero != null and pgate1 != null:
		pgate1.reset_gate()
		PhysicsLaws.gravity = 9.8
		PhysicsLaws.hero_mass = 2.0
		PhysicsLaws.wind_power = 0.0
		hero.linear_velocity = Vector3.ZERO
		hero.angular_velocity = Vector3.ZERO
		hero.global_position = pgate1.global_position + Vector3(0.0, 0.65, 0.0)
		hero.sleeping = false
		for _i: int in range(18):
			await tree.physics_frame
		assert_false(pgate1.is_gate_open(), "Chapter 7 PressureGate1 must remain closed at default m=2.0")

		PhysicsLaws.hero_mass = 9.0
		PhysicsLaws.wind_power = -12.0
		hero.linear_velocity = Vector3.ZERO
		hero.global_position = pgate1.global_position + Vector3(0.0, 0.65, 0.0)
		hero.sleeping = false
		for _i: int in range(20):
			await tree.physics_frame
		assert_true(pgate1.is_gate_open(), "Chapter 7 PressureGate1 must open at m=9.0 and W=-12.0")
		pgate1.reset_gate()

	# Horizontal ThermalVent3 check
	var vent3: Area3D = chapter.get_node_or_null("Zone3/ThermalVent3") as Area3D
	assert_not_null(vent3, "Chapter 7 must contain Zone3/ThermalVent3")
	assert_true(vent3 is ThermalVentScript, "Zone3/ThermalVent3 must use ThermalVent script")
	if hero != null and vent3 != null:
		PhysicsLaws.gravity = 9.8
		PhysicsLaws.hero_mass = 0.75
		PhysicsLaws.wind_power = 16.0
		hero.linear_velocity = Vector3.ZERO
		hero.angular_velocity = Vector3.ZERO
		hero.global_position = vent3.global_position + Vector3(-1.5, 0.0, 0.0)
		hero.sleeping = false
		var start_x: float = hero.global_position.x
		for _i: int in range(16):
			await tree.physics_frame
		assert_gt(hero.current_wind_force.x, 10.0, "Horizontal ThermalVent3 at W=16.0 must push HeroBall in +X")
		assert_gt(hero.global_position.x, start_x + 1.0, "HeroBall inside ThermalVent3 at m=0.75, W=16.0 must accelerate horizontally in +X")

	PhysicsLaws.reset_to_defaults()
	PhysicsLaws.configure_for_chapter("chapter_7")
	PhysicsLaws.apply_to_world(tree.root.world_3d)

	# Verify contextual margin notes across Zone 2 and Zone 3 thresholds
	if hero != null:
		hero.linear_velocity = Vector3.ZERO
		hero.angular_velocity = Vector3.ZERO
		hero.global_position = Vector3(-16.6, 1.65, 0.0)
		await tree.physics_frame
		await tree.process_frame
		await tree.process_frame

	var note_history: Array[String] = []
	if chapter.has_signal("margin_note_changed"):
		chapter.connect("margin_note_changed", func(note_text: String) -> void:
			note_history.append(note_text)
		)
	if hero != null:
		hero.linear_velocity = Vector3.ZERO
		hero.angular_velocity = Vector3.ZERO
		hero.global_position = Vector3(-2.0, 2.0, 0.0)
		await tree.physics_frame
		await tree.process_frame
		await tree.process_frame
		hero.linear_velocity = Vector3.ZERO
		hero.angular_velocity = Vector3.ZERO
		hero.global_position = Vector3(8.0, 6.0, 0.0)
		await tree.physics_frame
		await tree.process_frame
		await tree.process_frame
		assert_eq(note_history.size(), 2, "Chapter 7 must emit 2 margin_note_changed updates across Zone 2 and Zone 3")
		if note_history.size() == 2:
			assert_true(note_history[0] != note_history[1], "Chapter 7 margin notes in Zone 2 and Zone 3 must differ")

	# Verify GoalFlag completion
	var completion_data: Dictionary = {"emitted": false, "chapter_id": ""}
	if chapter.has_signal("chapter_completed"):
		chapter.connect("chapter_completed", func(cid: String, _elapsed: float, _stars: int) -> void:
			completion_data["emitted"] = true
			completion_data["chapter_id"] = cid
		)
	if hero != null and goal != null:
		hero.linear_velocity = Vector3.ZERO
		hero.angular_velocity = Vector3.ZERO
		hero.global_position = goal.global_position + Vector3(0.0, 0.7, 0.0)
		for _i: int in range(6):
			await tree.physics_frame

	assert_true(bool(completion_data["emitted"]), "Moving HeroBall onto Chapter 7 GoalFlag must emit chapter_completed")
	assert_eq(str(completion_data["chapter_id"]), "chapter_7", "Chapter 7 chapter_completed must report 'chapter_7'")

	chapter.queue_free()
	await tree.process_frame
	await tree.physics_frame
	PhysicsLaws.reset_to_defaults()
	if tree.root != null and tree.root.world_3d != null:
		PhysicsLaws.apply_to_world(tree.root.world_3d)


func _test_chapter_8_scene_and_mechanics(tree: SceneTree) -> void:
	assert_true(
		ResourceLoader.exists(CHAPTER_8_SCENE_PATH),
		"Chapter 8 scene must exist at %s" % CHAPTER_8_SCENE_PATH
	)
	if not ResourceLoader.exists(CHAPTER_8_SCENE_PATH):
		return

	var packed: Resource = load(CHAPTER_8_SCENE_PATH)
	assert_true(packed is PackedScene, "chapter_8.tscn must load as PackedScene")
	if not (packed is PackedScene):
		return

	var chapter: Node3D = (packed as PackedScene).instantiate() as Node3D
	assert_not_null(chapter, "Chapter 8 scene must instantiate as Node3D")
	if chapter == null:
		return

	tree.root.add_child(chapter)
	await tree.process_frame

	assert_not_null(chapter.get_script(), "Chapter 8 root must have ChapterController script attached")
	assert_eq(str(chapter.get("chapter_id")), "chapter_8", "Chapter 8 chapter_id must be 'chapter_8'")
	assert_eq(str(chapter.get("chapter_title")), "§8. Масштаб времени", "Chapter 8 chapter_title must match spec")
	_assert_font_safe_text(str(chapter.get("chapter_title")), "Chapter 8 chapter_title")
	var ch8_notes: PackedStringArray = chapter.get("margin_notes") as PackedStringArray
	assert_true(ch8_notes.size() >= 3, "Chapter 8 must define margin notes for all 3 zones")
	for note_idx: int in range(ch8_notes.size()):
		_assert_font_safe_text(ch8_notes[note_idx], "Chapter 8 margin_notes[%d]" % note_idx)

	var expected_laws: Array[String] = ["time_scale", "gravity", "elasticity", "hero_mass"]
	var actual_laws: Array[String] = []
	for law: String in PhysicsLaws.active_laws:
		actual_laws.append(law)
	assert_eq(actual_laws, expected_laws, "PhysicsLaws.active_laws in Chapter 8 must equal ['time_scale', 'gravity', 'elasticity', 'hero_mass']")

	var hero: HeroBall = chapter.call("get_hero") as HeroBall if chapter.has_method("get_hero") else null
	var goal: GoalFlag = chapter.call("get_goal") as GoalFlag if chapter.has_method("get_goal") else null
	var cam: Camera3D = chapter.call("get_camera") as Camera3D if chapter.has_method("get_camera") else null
	assert_not_null(hero, "Chapter 8 must contain a HeroBall (get_hero() != null)")
	assert_not_null(goal, "Chapter 8 must contain a GoalFlag (get_goal() != null)")
	assert_not_null(cam, "Chapter 8 must contain a Camera3D (get_camera() != null)")
	assert_approx(float(chapter.get("camera_z")), 18.6, 0.01, "Chapter 8 camera_z must be 18.6")
	assert_approx(float(chapter.get("camera_min_x")), -8.5, 0.01, "Chapter 8 camera_min_x must be -8.5")
	assert_approx(float(chapter.get("camera_max_x")), 8.5, 0.01, "Chapter 8 camera_max_x must be 8.5")

	var counts: Dictionary = {
		"erasers": 0,
		"dominoes": 0,
		"pendulums": 0,
		"catapults": 0,
		"checkpoints": 0,
		"hazards": 0,
		"friction_surfaces": 0,
		"destructibles": 0,
		"pressure_gates": 0,
		"thermal_vents": 0,
		"timed_gates": 0,
	}
	var meshes: Array[MeshInstance3D] = []
	var friction_surfaces: Array[FrictionSurface] = []
	var destructibles: Array[DestructibleBlock] = []
	var invalid_transforms: Array[String] = []
	var pressure_gates: Array[PressureGate] = []
	_inspect_subtree(chapter, counts, meshes, friction_surfaces, destructibles, invalid_transforms, pressure_gates)

	assert_true(int(counts["timed_gates"]) >= 3, "Chapter 8 must have >= 3 TimedGate nodes (got %d)" % int(counts["timed_gates"]))
	assert_true(int(counts["erasers"]) >= 1, "Chapter 8 must have >= 1 BouncyEraser nodes (got %d)" % int(counts["erasers"]))
	assert_true(int(counts["pendulums"]) >= 1, "Chapter 8 must have >= 1 PendulumProp nodes (got %d)" % int(counts["pendulums"]))
	assert_true(int(counts["checkpoints"]) >= 2, "Chapter 8 must have >= 2 CheckpointPin nodes (got %d)" % int(counts["checkpoints"]))
	assert_true(int(counts["hazards"]) >= 2, "Chapter 8 must have >= 2 HazardStrip nodes (got %d)" % int(counts["hazards"]))
	assert_eq(invalid_transforms.size(), 0, "Chapter 8 must have zero NaN/non-finite transforms: %s" % str(invalid_transforms))

	assert_gt(float(meshes.size()), 0.0, "Chapter 8 must contain MeshInstance3D nodes")
	var untextured_names: Array[String] = []
	for mesh_node: MeshInstance3D in meshes:
		var mat: Material = _get_effective_material(mesh_node)
		var has_tex: bool = mat is StandardMaterial3D and (mat as StandardMaterial3D).albedo_texture != null
		if not has_tex:
			untextured_names.append(str(mesh_node.get_path()))
	assert_eq(
		untextured_names.size(),
		0,
		"Every MeshInstance3D in Chapter 8 must use a textured StandardMaterial3D; untextured: %s" % str(untextured_names)
	)

	# Initial settle check
	for _i: int in range(15):
		await tree.physics_frame
	if hero != null:
		assert_true(is_finite(hero.global_position.x) and is_finite(hero.global_position.y) and is_finite(hero.global_position.z), "Chapter 8 HeroBall position must remain finite after settle")
		assert_gt(hero.global_position.y, hero.out_of_bounds_y, "Chapter 8 HeroBall must not fall out of bounds on settle")

	# Anti-cheese & physics 1: Zone1/TimedGate1 time_scale scaling (0.25x is ~4x slower) & open passage
	var tgate1: Node3D = chapter.get_node_or_null("Zone1/TimedGate1") as Node3D
	assert_not_null(tgate1, "Chapter 8 must contain Zone1/TimedGate1")
	assert_true(tgate1 is TimedGateScript, "Zone1/TimedGate1 must use TimedGate script")
	if hero != null and tgate1 != null:
		PhysicsLaws.time_scale = 1.0
		tgate1.call("reset_gate")
		var p1_start: float = float(tgate1.call("get_cycle_progress"))
		for _i: int in range(12):
			await tree.physics_frame
		var dp_1: float = float(tgate1.call("get_cycle_progress")) - p1_start
		assert_gt(dp_1, 0.01, "TimedGate1 cycle progress must advance at time_scale = 1.0")

		PhysicsLaws.time_scale = 0.25
		tgate1.call("reset_gate")
		var p025_start: float = float(tgate1.call("get_cycle_progress"))
		for _i: int in range(12):
			await tree.physics_frame
		var dp_025: float = float(tgate1.call("get_cycle_progress")) - p025_start
		assert_approx(dp_025 / dp_1, 0.25, 0.04, "TimedGate1 phase progress at time_scale=0.25 must be ~4x slower than at 1.0")

		# In open phase at time_scale=0.25, TimedGate1 is open and lets HeroBall roll cleanly past GateDoor
		tgate1.call("reset_gate")
		assert_true(bool(tgate1.call("is_gate_open")), "TimedGate1 must report is_gate_open() == true in its open phase")
		hero.linear_velocity = Vector3(6.2, 0.0, 0.0)
		hero.angular_velocity = Vector3.ZERO
		hero.global_position = Vector3(-7.6, 0.45, 0.0)
		hero.sleeping = false
		for _i: int in range(36):
			await tree.physics_frame
		assert_gt(hero.global_position.x, -5.5, "HeroBall must pass through open TimedGate1 doorway at time_scale=0.25 (x=%.2f)" % hero.global_position.x)

	# Zone2/TimedGate2 speed-up check (1.8x advances ~1.8x faster through long closed phase)
	var tgate2: Node3D = chapter.get_node_or_null("Zone2/TimedGate2") as Node3D
	assert_not_null(tgate2, "Chapter 8 must contain Zone2/TimedGate2")
	assert_true(tgate2 is TimedGateScript, "Zone2/TimedGate2 must use TimedGate script")
	if tgate2 != null:
		PhysicsLaws.time_scale = 1.0
		tgate2.call("reset_gate")
		assert_false(bool(tgate2.call("is_gate_open")), "TimedGate2 (phase_offset=4.2) must start closed")
		var g2_1_start: float = float(tgate2.call("get_cycle_progress"))
		for _i: int in range(12):
			await tree.physics_frame
		var dg2_1: float = float(tgate2.call("get_cycle_progress")) - g2_1_start

		PhysicsLaws.time_scale = 1.8
		tgate2.call("reset_gate")
		var g2_18_start: float = float(tgate2.call("get_cycle_progress"))
		for _i: int in range(12):
			await tree.physics_frame
		var dg2_18: float = float(tgate2.call("get_cycle_progress")) - g2_18_start
		assert_approx(dg2_18 / dg2_1, 1.8, 0.08, "TimedGate2 phase progress at time_scale=1.8 must be ~1.8x faster than at 1.0")
		PhysicsLaws.time_scale = PhysicsLaws.DEFAULT_TIME_SCALE

	# Anti-cheese & physics 2: Zone2/BouncyEraser1 (e=0.35 < 3.4m vs e=0.90 > 4.5m onto UpperShelf2)
	var eraser1: BouncyEraser = chapter.get_node_or_null("Zone2/BouncyEraser1") as BouncyEraser
	assert_not_null(eraser1, "Chapter 8 must contain Zone2/BouncyEraser1")
	if hero != null and eraser1 != null:
		var bounce_state: Dictionary = {"count": 0}
		eraser1.bounced.connect(func(_strength: float, _pos: Vector3) -> void:
			bounce_state["count"] = int(bounce_state["count"]) + 1
		)

		PhysicsLaws.elasticity = 0.35
		hero.linear_velocity = Vector3.ZERO
		hero.angular_velocity = Vector3.ZERO
		hero.global_position = eraser1.global_position + Vector3(0.0, 1.8, 0.0)
		hero.sleeping = false
		var max_y_default: float = -100.0
		for _i: int in range(60):
			await tree.physics_frame
			if int(bounce_state["count"]) > 0:
				max_y_default = maxf(max_y_default, hero.global_position.y)
		assert_true(int(bounce_state["count"]) >= 1, "HeroBall dropped onto Chapter 8 BouncyEraser1 at e=0.35 must bounce")
		assert_lt(max_y_default, 3.4, "At default e=0.35, Chapter 8 BouncyEraser1 apex (%.2fm) must stay < 3.4m (below UpperShelf2 4.2m)" % max_y_default)

		bounce_state["count"] = 0
		PhysicsLaws.elasticity = 0.90
		hero.linear_velocity = Vector3.ZERO
		hero.angular_velocity = Vector3.ZERO
		hero.global_position = eraser1.global_position + Vector3(0.0, 2.2, 0.0)
		hero.sleeping = false
		var max_y_high: float = -100.0
		for _i: int in range(80):
			await tree.physics_frame
			if int(bounce_state["count"]) > 0:
				max_y_high = maxf(max_y_high, hero.global_position.y)
		assert_true(int(bounce_state["count"]) >= 1, "HeroBall dropped onto Chapter 8 BouncyEraser1 at e=0.90 must bounce")
		assert_gt(max_y_high, 4.5, "At e=0.90, Chapter 8 BouncyEraser1 apex (%.2fm) must exceed 4.5m onto UpperShelf2" % max_y_high)
		PhysicsLaws.elasticity = PhysicsLaws.DEFAULT_ELASTICITY

	# Verify contextual margin notes across Zone 2 and Zone 3 thresholds
	if hero != null:
		hero.linear_velocity = Vector3.ZERO
		hero.angular_velocity = Vector3.ZERO
		hero.global_position = Vector3(-16.6, 0.45, 0.0)
		await tree.physics_frame
		await tree.process_frame
		await tree.process_frame

	var note_history: Array[String] = []
	if chapter.has_signal("margin_note_changed"):
		chapter.connect("margin_note_changed", func(note_text: String) -> void:
			note_history.append(note_text)
		)
	if hero != null:
		hero.linear_velocity = Vector3.ZERO
		hero.angular_velocity = Vector3.ZERO
		hero.global_position = Vector3(-3.0, 1.0, 0.0)
		await tree.physics_frame
		await tree.process_frame
		await tree.process_frame
		hero.linear_velocity = Vector3.ZERO
		hero.angular_velocity = Vector3.ZERO
		hero.global_position = Vector3(7.5, 1.0, 0.0)
		await tree.physics_frame
		await tree.process_frame
		await tree.process_frame
		assert_eq(note_history.size(), 2, "Chapter 8 must emit 2 margin_note_changed updates across Zone 2 and Zone 3")
		if note_history.size() == 2:
			assert_true(note_history[0] != note_history[1], "Chapter 8 margin notes in Zone 2 and Zone 3 must differ")

	# Verify GoalFlag completion
	var completion_data: Dictionary = {"emitted": false, "chapter_id": ""}
	if chapter.has_signal("chapter_completed"):
		chapter.connect("chapter_completed", func(cid: String, _elapsed: float, _stars: int) -> void:
			completion_data["emitted"] = true
			completion_data["chapter_id"] = cid
		)
	if hero != null and goal != null:
		hero.linear_velocity = Vector3.ZERO
		hero.angular_velocity = Vector3.ZERO
		hero.global_position = goal.global_position + Vector3(0.0, 0.7, 0.0)
		for _i: int in range(6):
			await tree.physics_frame

	assert_true(bool(completion_data["emitted"]), "Moving HeroBall onto Chapter 8 GoalFlag must emit chapter_completed")
	assert_eq(str(completion_data["chapter_id"]), "chapter_8", "Chapter 8 chapter_completed must report 'chapter_8'")

	chapter.queue_free()
	await tree.process_frame
	await tree.physics_frame
	PhysicsLaws.reset_to_defaults()
	if tree.root != null and tree.root.world_3d != null:
		PhysicsLaws.apply_to_world(tree.root.world_3d)


func _test_chapter_9_scene_and_mechanics(tree: SceneTree) -> void:
	assert_true(
		ResourceLoader.exists(CHAPTER_9_SCENE_PATH),
		"Chapter 9 scene must exist at %s" % CHAPTER_9_SCENE_PATH
	)
	if not ResourceLoader.exists(CHAPTER_9_SCENE_PATH):
		return

	var packed: Resource = load(CHAPTER_9_SCENE_PATH)
	assert_true(packed is PackedScene, "chapter_9.tscn must load as PackedScene")
	if not (packed is PackedScene):
		return

	var chapter: Node3D = (packed as PackedScene).instantiate() as Node3D
	assert_not_null(chapter, "Chapter 9 scene must instantiate as Node3D")
	if chapter == null:
		return

	tree.root.add_child(chapter)
	await tree.process_frame

	assert_not_null(chapter.get_script(), "Chapter 9 root must have ChapterController script attached")
	assert_eq(str(chapter.get("chapter_id")), "chapter_9", "Chapter 9 chapter_id must be 'chapter_9'")
	assert_eq(str(chapter.get("chapter_title")), "§9. Взлом Формул", "Chapter 9 chapter_title must match spec")
	_assert_font_safe_text(str(chapter.get("chapter_title")), "Chapter 9 chapter_title")
	var ch9_notes: PackedStringArray = chapter.get("margin_notes") as PackedStringArray
	assert_true(ch9_notes.size() >= 3, "Chapter 9 must define margin notes for all 3 zones")
	for note_idx: int in range(ch9_notes.size()):
		_assert_font_safe_text(ch9_notes[note_idx], "Chapter 9 margin_notes[%d]" % note_idx)

	var expected_laws: Array[String] = ["gravity", "hero_mass", "friction", "magnetic_field"]
	var actual_laws: Array[String] = []
	for law: String in PhysicsLaws.active_laws:
		actual_laws.append(law)
	assert_eq(actual_laws, expected_laws, "PhysicsLaws.active_laws in Chapter 9 must equal ['gravity', 'hero_mass', 'friction', 'magnetic_field']")
	assert_true(PhysicsLaws.formula_hack_enabled, "Chapter 9 must enable PhysicsLaws.formula_hack_enabled")

	var hero: HeroBall = chapter.call("get_hero") as HeroBall if chapter.has_method("get_hero") else null
	var goal: GoalFlag = chapter.call("get_goal") as GoalFlag if chapter.has_method("get_goal") else null
	var cam: Camera3D = chapter.call("get_camera") as Camera3D if chapter.has_method("get_camera") else null
	assert_not_null(hero, "Chapter 9 must contain a HeroBall (get_hero() != null)")
	assert_not_null(goal, "Chapter 9 must contain a GoalFlag (get_goal() != null)")
	assert_not_null(cam, "Chapter 9 must contain a Camera3D (get_camera() != null)")
	assert_approx(float(chapter.get("camera_z")), 18.6, 0.01, "Chapter 9 camera_z must be 18.6")

	var counts: Dictionary = {
		"erasers": 0,
		"dominoes": 0,
		"pendulums": 0,
		"catapults": 0,
		"checkpoints": 0,
		"hazards": 0,
		"friction_surfaces": 0,
		"destructibles": 0,
		"pressure_gates": 0,
	}
	var meshes: Array[MeshInstance3D] = []
	var friction_surfaces: Array[FrictionSurface] = []
	var destructibles: Array[DestructibleBlock] = []
	var invalid_transforms: Array[String] = []
	var pressure_gates: Array[PressureGate] = []
	_inspect_subtree(chapter, counts, meshes, friction_surfaces, destructibles, invalid_transforms, pressure_gates)

	assert_true(destructibles.size() >= 2, "Chapter 9 must have >= 2 DestructibleBlock nodes (got %d)" % destructibles.size())
	assert_true(pressure_gates.size() >= 2, "Chapter 9 must have >= 2 PressureGate nodes (got %d)" % pressure_gates.size())
	assert_true(int(counts.get("magnets", 0)) >= 1, "Chapter 9 must have >= 1 MagnetCoil node")
	assert_true(int(counts["checkpoints"]) >= 2, "Chapter 9 must have >= 2 CheckpointPin nodes (got %d)" % int(counts["checkpoints"]))
	assert_true(int(counts["hazards"]) >= 2, "Chapter 9 must have >= 2 HazardStrip nodes (got %d)" % int(counts["hazards"]))
	assert_eq(invalid_transforms.size(), 0, "Chapter 9 must have zero NaN/non-finite transforms: %s" % str(invalid_transforms))

	assert_gt(float(meshes.size()), 0.0, "Chapter 9 must contain MeshInstance3D nodes")
	var untextured_names: Array[String] = []
	for mesh_node: MeshInstance3D in meshes:
		var mat: Material = _get_effective_material(mesh_node)
		var has_tex: bool = mat is StandardMaterial3D and (mat as StandardMaterial3D).albedo_texture != null
		if not has_tex:
			untextured_names.append(str(mesh_node.get_path()))
	assert_eq(
		untextured_names.size(),
		0,
		"Every MeshInstance3D in Chapter 9 must use a textured StandardMaterial3D; untextured: %s" % str(untextured_names)
	)

	# Initial settle check
	for _i: int in range(15):
		await tree.physics_frame
	if hero != null:
		assert_true(is_finite(hero.global_position.x) and is_finite(hero.global_position.y) and is_finite(hero.global_position.z), "Chapter 9 HeroBall position must remain finite after settle")
		assert_gt(hero.global_position.y, hero.out_of_bounds_y, "Chapter 9 HeroBall must not fall out of bounds on settle")

	# Zone1 anti-cheese: m=9 without mass_in_gravity cannot reach y=4.6 ledge; with mass_in_gravity it easily reaches > 5.2m
	if hero != null:
		PhysicsLaws.clear_formula_hacks()
		PhysicsLaws.gravity = 9.8
		PhysicsLaws.hero_mass = 9.0
		hero.linear_velocity = Vector3.ZERO
		hero.angular_velocity = Vector3.ZERO
		hero.global_position = Vector3(-15.0, 0.45, 0.0)
		for _i: int in range(12):
			await tree.physics_frame
		hero.trigger_touch_jump()
		var max_y_no_hack: float = hero.global_position.y
		for _i: int in range(45):
			await tree.physics_frame
			max_y_no_hack = maxf(max_y_no_hack, hero.global_position.y)
		assert_lt(max_y_no_hack, 2.5, "Chapter 9 Zone1 without [X m] must stay < 2.5m (got %.2fm)" % max_y_no_hack)

		PhysicsLaws.toggle_strike_var("mass_in_gravity")
		hero.linear_velocity = Vector3.ZERO
		hero.angular_velocity = Vector3.ZERO
		hero.global_position = Vector3(-15.0, 0.45, 0.0)
		for _i: int in range(12):
			await tree.physics_frame
		hero.trigger_touch_jump()
		var max_y_hack: float = hero.global_position.y
		for _i: int in range(110):
			await tree.physics_frame
			max_y_hack = maxf(max_y_hack, hero.global_position.y)
		assert_gt(max_y_hack, 5.2, "Chapter 9 Zone1 with [X m] at m=9 must jump > 5.2m onto y=4.6 ledge (got %.2fm)" % max_y_hack)
		PhysicsLaws.clear_formula_hacks()
		PhysicsLaws.hero_mass = PhysicsLaws.DEFAULT_HERO_MASS

	# Zone1 PressureGate1: stays closed at m=2.0, opens at m=9.0 (even with mass_in_gravity)
	var pgate1: PressureGate = chapter.get_node_or_null("Zone1/PressureGate1") as PressureGate
	assert_not_null(pgate1, "Chapter 9 must contain Zone1/PressureGate1")
	if hero != null and pgate1 != null:
		pgate1.reset_gate()
		PhysicsLaws.hero_mass = 2.0
		hero.linear_velocity = Vector3.ZERO
		hero.angular_velocity = Vector3.ZERO
		hero.global_position = pgate1.global_position + Vector3(0.0, 0.65, 0.0)
		hero.sleeping = false
		for _i: int in range(16):
			await tree.physics_frame
		assert_false(pgate1.is_gate_open(), "Chapter 9 Zone1/PressureGate1 must stay closed at m=2.0")

		PhysicsLaws.hero_mass = 9.0
		if not PhysicsLaws.is_var_struck("mass_in_gravity"):
			PhysicsLaws.toggle_strike_var("mass_in_gravity")
		hero.linear_velocity = Vector3.ZERO
		hero.global_position = pgate1.global_position + Vector3(0.0, 0.65, 0.0)
		hero.sleeping = false
		for _i: int in range(18):
			await tree.physics_frame
		assert_true(pgate1.is_gate_open(), "Chapter 9 Zone1/PressureGate1 must open at m=9.0 even with [X m]")
		pgate1.reset_gate()
		PhysicsLaws.clear_formula_hacks()
		PhysicsLaws.hero_mass = PhysicsLaws.DEFAULT_HERO_MASS

	# Verify contextual margin notes across Zone 2 and Zone 3 thresholds
	if hero != null:
		hero.linear_velocity = Vector3.ZERO
		hero.angular_velocity = Vector3.ZERO
		hero.global_position = Vector3(-16.6, 0.45, 0.0)
		await tree.physics_frame
		await tree.process_frame
		await tree.process_frame

	var note_history: Array[String] = []
	if chapter.has_signal("margin_note_changed"):
		chapter.connect("margin_note_changed", func(note_text: String) -> void:
			note_history.append(note_text)
		)
	if hero != null:
		hero.linear_velocity = Vector3.ZERO
		hero.angular_velocity = Vector3.ZERO
		hero.global_position = Vector3(-3.0, 5.2, 0.0)
		await tree.physics_frame
		await tree.process_frame
		await tree.process_frame
		hero.linear_velocity = Vector3.ZERO
		hero.angular_velocity = Vector3.ZERO
		hero.global_position = Vector3(7.5, 1.0, 0.0)
		await tree.physics_frame
		await tree.process_frame
		await tree.process_frame
		assert_eq(note_history.size(), 2, "Chapter 9 must emit 2 margin_note_changed updates across Zone 2 and Zone 3")
		if note_history.size() == 2:
			assert_true(note_history[0] != note_history[1], "Chapter 9 margin notes in Zone 2 and Zone 3 must differ")

	# Verify GoalFlag completion
	var completion_data: Dictionary = {"emitted": false, "chapter_id": ""}
	if chapter.has_signal("chapter_completed"):
		chapter.connect("chapter_completed", func(cid: String, _elapsed: float, _stars: int) -> void:
			completion_data["emitted"] = true
			completion_data["chapter_id"] = cid
		)
	if hero != null and goal != null:
		hero.linear_velocity = Vector3.ZERO
		hero.angular_velocity = Vector3.ZERO
		hero.global_position = goal.global_position + Vector3(0.0, 0.7, 0.0)
		for _i: int in range(6):
			await tree.physics_frame

	assert_true(bool(completion_data["emitted"]), "Moving HeroBall onto Chapter 9 GoalFlag must emit chapter_completed")
	assert_eq(str(completion_data["chapter_id"]), "chapter_9", "Chapter 9 chapter_completed must report 'chapter_9'")

	DestructibleBlock.clear_all_debris()
	chapter.queue_free()
	await tree.process_frame
	await tree.physics_frame
	PhysicsLaws.reset_to_defaults()
	if tree.root != null and tree.root.world_3d != null:
		PhysicsLaws.apply_to_world(tree.root.world_3d)


func _test_chapter_10_scene_and_mechanics(tree: SceneTree) -> void:
	assert_true(
		ResourceLoader.exists(CHAPTER_10_SCENE_PATH),
		"Chapter 10 scene must exist at %s" % CHAPTER_10_SCENE_PATH
	)
	if not ResourceLoader.exists(CHAPTER_10_SCENE_PATH):
		return

	var packed: Resource = load(CHAPTER_10_SCENE_PATH)
	assert_true(packed is PackedScene, "chapter_10.tscn must load as PackedScene")
	if not (packed is PackedScene):
		return

	var chapter: Node3D = (packed as PackedScene).instantiate() as Node3D
	assert_not_null(chapter, "Chapter 10 scene must instantiate as Node3D")
	if chapter == null:
		return

	tree.root.add_child(chapter)
	await tree.process_frame

	assert_not_null(chapter.get_script(), "Chapter 10 root must have ChapterController script attached")
	assert_eq(str(chapter.get("chapter_id")), "chapter_10", "Chapter 10 chapter_id must be 'chapter_10'")
	assert_eq(str(chapter.get("chapter_title")), "§10. Сгиб Страницы", "Chapter 10 chapter_title must match spec")
	_assert_font_safe_text(str(chapter.get("chapter_title")), "Chapter 10 chapter_title")
	var ch10_notes: PackedStringArray = chapter.get("margin_notes") as PackedStringArray
	assert_true(ch10_notes.size() >= 3, "Chapter 10 must define margin notes for all 3 zones")
	for note_idx: int in range(ch10_notes.size()):
		_assert_font_safe_text(ch10_notes[note_idx], "Chapter 10 margin_notes[%d]" % note_idx)
	var ch10_hints: PackedStringArray = chapter.get("hints") as PackedStringArray
	assert_true(ch10_hints.size() >= 3, "Chapter 10 must define hints for all 3 zones")
	for hint_idx: int in range(ch10_hints.size()):
		_assert_font_safe_text(ch10_hints[hint_idx], "Chapter 10 hints[%d]" % hint_idx)

	var expected_laws: Array[String] = ["gravity", "mirror_angle", "hero_mass"]
	var actual_laws: Array[String] = []
	for law: String in PhysicsLaws.active_laws:
		actual_laws.append(law)
	assert_eq(actual_laws, expected_laws, "PhysicsLaws.active_laws in Chapter 10 must equal ['gravity', 'mirror_angle', 'hero_mass']")
	assert_true(PhysicsLaws.is_feature_enabled("paper_fold"), "Chapter 10 must enable 'paper_fold' feature in PhysicsLaws")

	var hero: HeroBall = chapter.call("get_hero") as HeroBall if chapter.has_method("get_hero") else null
	var goal: GoalFlag = chapter.call("get_goal") as GoalFlag if chapter.has_method("get_goal") else null
	var cam: Camera3D = chapter.call("get_camera") as Camera3D if chapter.has_method("get_camera") else null
	assert_not_null(hero, "Chapter 10 must contain a HeroBall (get_hero() != null)")
	assert_not_null(goal, "Chapter 10 must contain a GoalFlag (get_goal() != null)")
	assert_not_null(cam, "Chapter 10 must contain a Camera3D (get_camera() != null)")
	assert_approx(float(chapter.get("camera_z")), 18.6, 0.01, "Chapter 10 camera_z must be 18.6")

	var pfc: Node3D = chapter.find_child("PaperFoldController", true, false) as Node3D
	assert_not_null(pfc, "Chapter 10 must contain PaperFoldController")
	var gate1: PhotoSensorGate = chapter.find_child("PhotoSensorGate1", true, false) as PhotoSensorGate
	assert_not_null(gate1, "Chapter 10 must contain PhotoSensorGate1")

	var counts: Dictionary = {
		"erasers": 0,
		"dominoes": 0,
		"pendulums": 0,
		"catapults": 0,
		"checkpoints": 0,
		"hazards": 0,
		"friction_surfaces": 0,
		"destructibles": 0,
		"pressure_gates": 0,
		"laser_emitters": 0,
		"optic_mirrors": 0,
		"photo_sensor_gates": 0,
	}
	var meshes: Array[MeshInstance3D] = []
	var friction_surfaces: Array[FrictionSurface] = []
	var destructibles: Array[DestructibleBlock] = []
	var invalid_transforms: Array[String] = []
	var pressure_gates: Array[PressureGate] = []
	_inspect_subtree(chapter, counts, meshes, friction_surfaces, destructibles, invalid_transforms, pressure_gates)

	assert_true(int(counts["laser_emitters"]) >= 1, "Chapter 10 must have >= 1 LaserEmitter")
	assert_true(int(counts["optic_mirrors"]) >= 1, "Chapter 10 must have >= 1 OpticMirror")
	assert_true(int(counts["photo_sensor_gates"]) >= 1, "Chapter 10 must have >= 1 PhotoSensorGate")
	assert_true(int(counts["checkpoints"]) >= 1, "Chapter 10 must have >= 1 CheckpointPin")
	assert_true(int(counts["hazards"]) >= 1, "Chapter 10 must have >= 1 HazardStrip")
	assert_eq(invalid_transforms.size(), 0, "Chapter 10 must have zero NaN/non-finite transforms: %s" % str(invalid_transforms))

	assert_gt(float(meshes.size()), 0.0, "Chapter 10 must contain MeshInstance3D nodes")
	var untextured_names: Array[String] = []
	for mesh_node: MeshInstance3D in meshes:
		var mat: Material = _get_effective_material(mesh_node)
		var has_tex: bool = mat is StandardMaterial3D and (mat as StandardMaterial3D).albedo_texture != null
		if not has_tex:
			untextured_names.append(str(mesh_node.get_path()))
	assert_eq(
		untextured_names.size(),
		0,
		"Every MeshInstance3D in Chapter 10 must use a textured StandardMaterial3D; untextured: %s" % str(untextured_names)
	)

	# Initial settle check
	for _i: int in range(15):
		await tree.physics_frame
	if hero != null:
		assert_true(is_finite(hero.global_position.x) and is_finite(hero.global_position.y) and is_finite(hero.global_position.z), "Chapter 10 HeroBall position must remain finite after settle")
		assert_gt(hero.global_position.y, hero.out_of_bounds_y, "Chapter 10 HeroBall must not fall out of bounds on settle")

	# Anti-cheese: before fold, CenterDividerWall blocks the laser even when mirror_angle = +35 deg
	if pfc != null and gate1 != null:
		assert_false(bool(pfc.call("is_folded")), "Chapter 10 must start unfolded")
		PhysicsLaws.mirror_angle = 35.0
		for _i: int in range(8):
			await tree.physics_frame
		assert_false(gate1.is_gate_open(), "PhotoSensorGate1 must stay closed before page fold while CenterDividerWall blocks laser")

		# Fold instantly + mirror_angle = +35 deg -> beam passes seam, reflects off OpticMirror1, opens PhotoSensorGate1
		var folded_ok: bool = bool(pfc.call("set_folded", true, true))
		assert_true(folded_ok, "Chapter 10 set_folded(true, true) must succeed from hero start position")
		for _i: int in range(10):
			await tree.physics_frame
		assert_true(gate1.is_gate_open(), "After folding page and setting mirror_angle=+35.0, PhotoSensorGate1 must open")

		# HeroBall rolls smoothly across the folded seam (x=-4.2 -> x > -1.0) without falling into chasm
		if hero != null:
			hero.linear_velocity = Vector3(6.0, 0.0, 0.0)
			hero.angular_velocity = Vector3.ZERO
			hero.global_position = Vector3(-4.2, 2.26, 0.0)
			hero.set_touch_move(1.0)
			hero.sleeping = false
			for _i: int in range(36):
				await tree.physics_frame
			hero.set_touch_move(0.0)
			assert_gt(hero.global_position.x, -1.0, "HeroBall must roll cleanly across folded seam onto RightDeck (x=%.2f)" % hero.global_position.x)
			assert_gt(hero.global_position.y, 1.8, "HeroBall must stay on top of joined decks at y>1.8 (y=%.2f)" % hero.global_position.y)
			hero.linear_velocity = Vector3.ZERO
			hero.global_position = Vector3(-14.5, 2.5, 0.0)
			for _i: int in range(6):
				await tree.physics_frame

		# Unfold again -> CenterDividerWall returns and closes unlatched PhotoSensorGate1
		assert_true(bool(pfc.call("set_folded", false, true)), "Chapter 10 set_folded(false, true) must succeed")
		for _i: int in range(16):
			await tree.physics_frame
		assert_false(gate1.is_gate_open(), "After unfolding page, CenterDividerWall must block beam and close PhotoSensorGate1")
		PhysicsLaws.mirror_angle = PhysicsLaws.DEFAULT_MIRROR_ANGLE

	# Verify contextual margin notes across Zone 2 and Zone 3 thresholds
	if hero != null:
		hero.linear_velocity = Vector3.ZERO
		hero.angular_velocity = Vector3.ZERO
		hero.global_position = Vector3(-14.5, 2.5, 0.0)
		await tree.physics_frame
		await tree.process_frame
		await tree.process_frame

	var note_history: Array[String] = []
	if chapter.has_signal("margin_note_changed"):
		chapter.connect("margin_note_changed", func(note_text: String) -> void:
			note_history.append(note_text)
		)
	if hero != null:
		hero.linear_velocity = Vector3.ZERO
		hero.angular_velocity = Vector3.ZERO
		hero.global_position = Vector3(1.0, 2.5, 0.0)
		await tree.physics_frame
		await tree.process_frame
		await tree.process_frame
		hero.linear_velocity = Vector3.ZERO
		hero.angular_velocity = Vector3.ZERO
		hero.global_position = Vector3(8.5, 2.5, 0.0)
		await tree.physics_frame
		await tree.process_frame
		await tree.process_frame
		assert_eq(note_history.size(), 2, "Chapter 10 must emit 2 margin_note_changed updates across Zone 2 and Zone 3")
		if note_history.size() == 2:
			assert_true(note_history[0] != note_history[1], "Chapter 10 margin notes in Zone 2 and Zone 3 must differ")

	# Verify GoalFlag completion
	var completion_data: Dictionary = {"emitted": false, "chapter_id": ""}
	if chapter.has_signal("chapter_completed"):
		chapter.connect("chapter_completed", func(cid: String, _elapsed: float, _stars: int) -> void:
			completion_data["emitted"] = true
			completion_data["chapter_id"] = cid
		)
	if hero != null and goal != null:
		hero.linear_velocity = Vector3.ZERO
		hero.angular_velocity = Vector3.ZERO
		hero.global_position = goal.global_position + Vector3(0.0, 0.7, 0.0)
		for _i: int in range(6):
			await tree.physics_frame

	assert_true(bool(completion_data["emitted"]), "Moving HeroBall onto Chapter 10 GoalFlag must emit chapter_completed")
	assert_eq(str(completion_data["chapter_id"]), "chapter_10", "Chapter 10 chapter_completed must report 'chapter_10'")

	DestructibleBlock.clear_all_debris()
	chapter.queue_free()
	await tree.process_frame
	await tree.physics_frame
	PhysicsLaws.reset_to_defaults()
	if tree.root != null and tree.root.world_3d != null:
		PhysicsLaws.apply_to_world(tree.root.world_3d)


func _test_chapter_11_scene_and_mechanics(tree: SceneTree) -> void:
	assert_true(
		ResourceLoader.exists(CHAPTER_11_SCENE_PATH),
		"Chapter 11 scene must exist at %s" % CHAPTER_11_SCENE_PATH
	)
	if not ResourceLoader.exists(CHAPTER_11_SCENE_PATH):
		return

	var packed: Resource = load(CHAPTER_11_SCENE_PATH)
	assert_true(packed is PackedScene, "chapter_11.tscn must load as PackedScene")
	if not (packed is PackedScene):
		return

	var chapter: Node3D = (packed as PackedScene).instantiate() as Node3D
	assert_not_null(chapter, "Chapter 11 scene must instantiate as Node3D")
	if chapter == null:
		return

	tree.root.add_child(chapter)
	await tree.process_frame

	assert_not_null(chapter.get_script(), "Chapter 11 root must have ChapterController script attached")
	assert_eq(str(chapter.get("chapter_id")), "chapter_11", "Chapter 11 chapter_id must be 'chapter_11'")
	assert_eq(str(chapter.get("chapter_title")), "§11. Калька-Призрак", "Chapter 11 chapter_title must match spec")
	_assert_font_safe_text(str(chapter.get("chapter_title")), "Chapter 11 chapter_title")
	var ch11_notes: PackedStringArray = chapter.get("margin_notes") as PackedStringArray
	assert_true(ch11_notes.size() >= 3, "Chapter 11 must define margin notes for all 3 zones")
	for note_idx: int in range(ch11_notes.size()):
		_assert_font_safe_text(ch11_notes[note_idx], "Chapter 11 margin_notes[%d]" % note_idx)
	var ch11_hints: PackedStringArray = chapter.get("hints") as PackedStringArray
	assert_true(ch11_hints.size() >= 3, "Chapter 11 must define hints for all 3 zones")
	for hint_idx: int in range(ch11_hints.size()):
		_assert_font_safe_text(ch11_hints[hint_idx], "Chapter 11 hints[%d]" % hint_idx)

	var expected_laws: Array[String] = ["gravity", "hero_mass", "elasticity"]
	var actual_laws: Array[String] = []
	for law: String in PhysicsLaws.active_laws:
		actual_laws.append(law)
	assert_eq(actual_laws, expected_laws, "PhysicsLaws.active_laws in Chapter 11 must equal ['gravity', 'hero_mass', 'elasticity']")
	assert_true(PhysicsLaws.is_feature_enabled("tracing_ghost"), "Chapter 11 must enable 'tracing_ghost' feature in PhysicsLaws")

	var hero: HeroBall = chapter.call("get_hero") as HeroBall if chapter.has_method("get_hero") else null
	var goal: GoalFlag = chapter.call("get_goal") as GoalFlag if chapter.has_method("get_goal") else null
	var cam: Camera3D = chapter.call("get_camera") as Camera3D if chapter.has_method("get_camera") else null
	assert_not_null(hero, "Chapter 11 must contain a HeroBall (get_hero() != null)")
	assert_not_null(goal, "Chapter 11 must contain a GoalFlag (get_goal() != null)")
	assert_not_null(cam, "Chapter 11 must contain a Camera3D (get_camera() != null)")
	assert_approx(float(chapter.get("camera_z")), 18.6, 0.01, "Chapter 11 camera_z must be 18.6")

	var ghost_ctrl: Node3D = chapter.find_child("TracingGhostController", true, false) as Node3D
	assert_not_null(ghost_ctrl, "Chapter 11 must contain TracingGhostController")
	var pgate1: PressureGate = chapter.find_child("PressureGate1", true, false) as PressureGate
	assert_not_null(pgate1, "Chapter 11 must contain PressureGate1")
	if pgate1 != null:
		assert_false(pgate1.latch_open, "Chapter 11 PressureGate1 must be unlatched (latch_open == false)")
		assert_true(pgate1.required_mass >= 7.0, "Chapter 11 PressureGate1 required_mass must be >= 7.0")
	var eraser1: BouncyEraser = chapter.find_child("ElasticEraser", true, false) as BouncyEraser
	assert_not_null(eraser1, "Chapter 11 must contain ElasticEraser")

	var counts: Dictionary = {
		"erasers": 0,
		"dominoes": 0,
		"pendulums": 0,
		"catapults": 0,
		"checkpoints": 0,
		"hazards": 0,
		"friction_surfaces": 0,
		"destructibles": 0,
		"pressure_gates": 0,
	}
	var meshes: Array[MeshInstance3D] = []
	var friction_surfaces: Array[FrictionSurface] = []
	var destructibles: Array[DestructibleBlock] = []
	var invalid_transforms: Array[String] = []
	var pressure_gates: Array[PressureGate] = []
	_inspect_subtree(chapter, counts, meshes, friction_surfaces, destructibles, invalid_transforms, pressure_gates)

	assert_true(pressure_gates.size() >= 1, "Chapter 11 must have >= 1 PressureGate")
	assert_true(int(counts["erasers"]) >= 1, "Chapter 11 must have >= 1 BouncyEraser")
	assert_true(int(counts["checkpoints"]) >= 1, "Chapter 11 must have >= 1 CheckpointPin")
	assert_eq(invalid_transforms.size(), 0, "Chapter 11 must have zero NaN/non-finite transforms: %s" % str(invalid_transforms))

	assert_gt(float(meshes.size()), 0.0, "Chapter 11 must contain MeshInstance3D nodes")
	var untextured_names: Array[String] = []
	for mesh_node: MeshInstance3D in meshes:
		var mat: Material = _get_effective_material(mesh_node)
		var has_tex: bool = mat is StandardMaterial3D and (mat as StandardMaterial3D).albedo_texture != null
		if not has_tex:
			untextured_names.append(str(mesh_node.get_path()))
	assert_eq(
		untextured_names.size(),
		0,
		"Every MeshInstance3D in Chapter 11 must use a textured StandardMaterial3D; untextured: %s" % str(untextured_names)
	)

	# Initial settle check
	for _i: int in range(15):
		await tree.physics_frame
	if hero != null:
		assert_true(is_finite(hero.global_position.x) and is_finite(hero.global_position.y) and is_finite(hero.global_position.z), "Chapter 11 HeroBall position must remain finite after settle")
		assert_gt(hero.global_position.y, hero.out_of_bounds_y, "Chapter 11 HeroBall must not fall out of bounds on settle")

	# Anti-cheese 1: at m=2.0, PressureGate1 stays closed
	if hero != null and pgate1 != null and ghost_ctrl != null:
		PhysicsLaws.hero_mass = 2.0
		hero.linear_velocity = Vector3.ZERO
		hero.angular_velocity = Vector3.ZERO
		hero.global_position = pgate1.global_position + Vector3(0.0, 0.65, 0.0)
		hero.sleeping = false
		for _i: int in range(16):
			await tree.physics_frame
		assert_false(pgate1.is_gate_open(), "Chapter 11 PressureGate1 must stay closed at default m=2.0")

		# Anti-cheese 2: record heavy GhostBall (m=9.0) on PressureGate1, then switch real HeroBall to m=1.5 and roll through open GateDoor
		PhysicsLaws.hero_mass = 9.0
		hero.linear_velocity = Vector3.ZERO
		hero.angular_velocity = Vector3.ZERO
		hero.global_position = pgate1.global_position + Vector3(0.0, 0.65, 0.0)
		hero.sleeping = false
		for _i: int in range(10):
			await tree.physics_frame
		assert_true(pgate1.is_gate_open(), "PressureGate1 must open when heavy HeroBall (m=9.0) stands on scale")

		assert_true(bool(ghost_ctrl.call("start_recording")), "TracingGhostController.start_recording() must succeed in Chapter 11")
		for _i: int in range(10):
			await tree.physics_frame
		assert_true(bool(ghost_ctrl.call("stop_recording_and_play", true)), "TracingGhostController.stop_recording_and_play() must succeed")

		PhysicsLaws.hero_mass = 1.5
		hero.linear_velocity = Vector3(5.5, 0.0, 0.0)
		hero.angular_velocity = Vector3.ZERO
		hero.global_position = Vector3(-0.2, 0.55, 0.0)
		hero.set_touch_move(1.0)
		hero.sleeping = false
		for _i: int in range(38):
			await tree.physics_frame
		hero.set_touch_move(0.0)

		assert_true(pgate1.is_gate_open(), "PressureGate1 must remain OPEN via GhostBall (m=9.0) after real HeroBall drops to m=1.5 and leaves scale")
		assert_gt(hero.global_position.x, 2.2, "Light HeroBall (m=1.5) must roll cleanly past opened GateDoor (x=1.5) -> x=%.2f" % hero.global_position.x)

		# Verify restart_chapter clears ghost
		if chapter.has_method("restart_chapter"):
			chapter.call("restart_chapter")
			await tree.physics_frame
			assert_false(bool(ghost_ctrl.call("is_playing")), "restart_chapter() must stop and clear TracingGhostController")
			assert_false(bool(ghost_ctrl.call("has_recording")), "restart_chapter() must clear ghost samples")

	# Anti-cheese 3: ElasticEraser bounce scales with elasticity (low e < 3.0m, high e > 3.4m to GoalShelf)
	if hero != null and eraser1 != null:
		PhysicsLaws.hero_mass = 1.5
		PhysicsLaws.elasticity = 0.05
		hero.linear_velocity = Vector3.ZERO
		hero.angular_velocity = Vector3.ZERO
		hero.global_position = eraser1.global_position + Vector3(0.0, 2.2, 0.0)
		hero.sleeping = false
		var max_y_low_e: float = -100.0
		for _i: int in range(60):
			await tree.physics_frame
			max_y_low_e = maxf(max_y_low_e, hero.global_position.y)
		assert_lt(max_y_low_e, 3.0, "At e=0.05, ElasticEraser bounce apex (%.2fm) must stay below 3.0m goal shelf" % max_y_low_e)

		PhysicsLaws.elasticity = 0.90
		hero.linear_velocity = Vector3.ZERO
		hero.angular_velocity = Vector3.ZERO
		hero.global_position = eraser1.global_position + Vector3(0.0, 2.2, 0.0)
		hero.sleeping = false
		var max_y_high_e: float = -100.0
		for _i: int in range(75):
			await tree.physics_frame
			max_y_high_e = maxf(max_y_high_e, hero.global_position.y)
		assert_gt(max_y_high_e, 3.4, "At e=0.90, ElasticEraser bounce apex (%.2fm) must exceed 3.4m to reach GoalShelf" % max_y_high_e)
		PhysicsLaws.reset_to_defaults()
		PhysicsLaws.configure_for_chapter("chapter_11")

	# Verify contextual margin notes across Zone 2 and Zone 3 thresholds
	if hero != null:
		hero.linear_velocity = Vector3.ZERO
		hero.angular_velocity = Vector3.ZERO
		hero.global_position = Vector3(-14.5, 0.6, 0.0)
		await tree.physics_frame
		await tree.process_frame
		await tree.process_frame

	var note_history: Array[String] = []
	if chapter.has_signal("margin_note_changed"):
		chapter.connect("margin_note_changed", func(note_text: String) -> void:
			note_history.append(note_text)
		)
	if hero != null:
		hero.linear_velocity = Vector3.ZERO
		hero.angular_velocity = Vector3.ZERO
		hero.global_position = Vector3(-1.5, 0.6, 0.0)
		await tree.physics_frame
		await tree.process_frame
		await tree.process_frame
		hero.linear_velocity = Vector3.ZERO
		hero.angular_velocity = Vector3.ZERO
		hero.global_position = Vector3(6.0, 0.6, 0.0)
		await tree.physics_frame
		await tree.process_frame
		await tree.process_frame
		assert_eq(note_history.size(), 2, "Chapter 11 must emit 2 margin_note_changed updates across Zone 2 and Zone 3")
		if note_history.size() == 2:
			assert_true(note_history[0] != note_history[1], "Chapter 11 margin notes in Zone 2 and Zone 3 must differ")

	# Verify GoalFlag completion
	var completion_data: Dictionary = {"emitted": false, "chapter_id": ""}
	if chapter.has_signal("chapter_completed"):
		chapter.connect("chapter_completed", func(cid: String, _elapsed: float, _stars: int) -> void:
			completion_data["emitted"] = true
			completion_data["chapter_id"] = cid
		)
	if hero != null and goal != null:
		hero.linear_velocity = Vector3.ZERO
		hero.angular_velocity = Vector3.ZERO
		hero.global_position = goal.global_position + Vector3(0.0, 0.7, 0.0)
		for _i: int in range(6):
			await tree.physics_frame

	assert_true(bool(completion_data["emitted"]), "Moving HeroBall onto Chapter 11 GoalFlag must emit chapter_completed")
	assert_eq(str(completion_data["chapter_id"]), "chapter_11", "Chapter 11 chapter_completed must report 'chapter_11'")

	DestructibleBlock.clear_all_debris()
	chapter.queue_free()
	await tree.process_frame
	await tree.physics_frame
	PhysicsLaws.reset_to_defaults()
	if tree.root != null and tree.root.world_3d != null:
		PhysicsLaws.apply_to_world(tree.root.world_3d)


func _assert_font_safe_text(text: String, context_label: String) -> void:
	var forbidden: Array[String] = ["→", "←", "↑", "▾", "▸", "∝", "★", "☆"]
	for ch: String in forbidden:
		assert_false(text.contains(ch), "%s must not contain unsupported glyph '%s'" % [context_label, ch])


func _find_child_mesh(node: Node) -> MeshInstance3D:
	for child: Node in node.get_children():
		if child is MeshInstance3D:
			return child as MeshInstance3D
	return null


func _inspect_subtree(
	node: Node,
	counts: Dictionary,
	meshes: Array[MeshInstance3D],
	friction_surfaces: Array[FrictionSurface] = [],
	destructibles: Array[DestructibleBlock] = [],
	invalid_transforms: Array[String] = [],
	pressure_gates: Array[PressureGate] = []
) -> void:
	if node is Node3D:
		var t: Transform3D = (node as Node3D).transform
		if not t.is_finite():
			invalid_transforms.append(str(node.get_path()))
	if node is BouncyEraser:
		counts["erasers"] = int(counts["erasers"]) + 1
	if node is PendulumProp:
		counts["pendulums"] = int(counts["pendulums"]) + 1
	if node is CheckpointPin:
		counts["checkpoints"] = int(counts["checkpoints"]) + 1
	if node is HazardStrip:
		counts["hazards"] = int(counts.get("hazards", 0)) + 1
	if node is PressureGate:
		counts["pressure_gates"] = int(counts.get("pressure_gates", 0)) + 1
		pressure_gates.append(node as PressureGate)
	if node is FrictionSurface:
		counts["friction_surfaces"] = int(counts.get("friction_surfaces", 0)) + 1
		friction_surfaces.append(node as FrictionSurface)
	if node is DestructibleBlock:
		counts["destructibles"] = int(counts.get("destructibles", 0)) + 1
		destructibles.append(node as DestructibleBlock)
	if node is MagnetCoil:
		counts["magnets"] = int(counts.get("magnets", 0)) + 1
	if node is FluidTank:
		counts["fluid_tanks"] = int(counts.get("fluid_tanks", 0)) + 1
	if node is BuoyantRaft:
		counts["buoyant_rafts"] = int(counts.get("buoyant_rafts", 0)) + 1
	if node is LaserEmitter:
		counts["laser_emitters"] = int(counts.get("laser_emitters", 0)) + 1
	if node is OpticMirror:
		counts["optic_mirrors"] = int(counts.get("optic_mirrors", 0)) + 1
	if node is PhotoSensorGate:
		counts["photo_sensor_gates"] = int(counts.get("photo_sensor_gates", 0)) + 1
	if node is ThermalVentScript:
		counts["thermal_vents"] = int(counts.get("thermal_vents", 0)) + 1
	if node is TimedGateScript:
		counts["timed_gates"] = int(counts.get("timed_gates", 0)) + 1
	if node.name.begins_with("MetalBeam") or node.scene_file_path.ends_with("metal_beam.tscn"):
		counts["metal_beams"] = int(counts.get("metal_beams", 0)) + 1
	if node.name.begins_with("SteelBall") or node.scene_file_path.ends_with("steel_ball.tscn"):
		counts["steel_balls"] = int(counts.get("steel_balls", 0)) + 1
	if node.name.begins_with("DominoTile") or node.scene_file_path.ends_with("domino_tile.tscn"):
		counts["dominoes"] = int(counts["dominoes"]) + 1
	if node.name.begins_with("RulerCatapult") or node.scene_file_path.ends_with("ruler_catapult.tscn"):
		counts["catapults"] = int(counts["catapults"]) + 1
	if node is MeshInstance3D:
		meshes.append(node as MeshInstance3D)

	for child: Node in node.get_children():
		_inspect_subtree(child, counts, meshes, friction_surfaces, destructibles, invalid_transforms, pressure_gates)


func _get_effective_material(mesh_node: MeshInstance3D) -> Material:
	if mesh_node.material_override != null:
		return mesh_node.material_override
	if mesh_node.mesh != null and mesh_node.mesh.get_surface_count() > 0:
		var surf_mat: Material = mesh_node.get_surface_override_material(0)
		if surf_mat != null:
			return surf_mat
		return mesh_node.mesh.surface_get_material(0)
	return null
