extends TestCase

const CHAPTER_1_SCENE_PATH: String = "res://scenes/chapters/chapter_1.tscn"
const CHAPTER_2_SCENE_PATH: String = "res://scenes/chapters/chapter_2.tscn"
const CHAPTER_CONTROLLER_SCRIPT_PATH: String = "res://scripts/core/chapter_controller.gd"
const FRICTION_SURFACE_SCRIPT_PATH: String = "res://scripts/entities/friction_surface.gd"


func run_tests(tree: SceneTree) -> void:
	await _test_chapter_1_scene_and_completion(tree)
	await _test_chapter_2_scene_and_mechanics(tree)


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
	}
	var meshes: Array[MeshInstance3D] = []
	_inspect_subtree(chapter, counts, meshes)

	assert_true(int(counts["erasers"]) >= 2, "Chapter 1 must have >= 2 BouncyEraser nodes (got %d)" % int(counts["erasers"]))
	assert_true(int(counts["dominoes"]) >= 5, "Chapter 1 must have >= 5 DominoTile nodes (got %d)" % int(counts["dominoes"]))
	assert_true(int(counts["pendulums"]) >= 1, "Chapter 1 must have >= 1 PendulumProp nodes (got %d)" % int(counts["pendulums"]))
	assert_true(int(counts["catapults"]) >= 1, "Chapter 1 must have >= 1 RulerCatapult nodes (got %d)" % int(counts["catapults"]))
	assert_true(int(counts["checkpoints"]) >= 2, "Chapter 1 must have >= 2 CheckpointPin nodes (got %d)" % int(counts["checkpoints"]))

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
		hero.global_position = Vector3(3.5, 1.5, 0.0)
		await tree.physics_frame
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
		"friction_surfaces": 0,
		"destructibles": 0,
	}
	var meshes: Array[MeshInstance3D] = []
	var friction_surfaces: Array[FrictionSurface] = []
	var destructibles: Array[DestructibleBlock] = []
	var invalid_transforms: Array[String] = []
	_inspect_subtree(chapter, counts, meshes, friction_surfaces, destructibles, invalid_transforms)

	assert_true(friction_surfaces.size() >= 2, "Chapter 2 must have >= 2 FrictionSurface nodes (got %d)" % friction_surfaces.size())
	assert_true(destructibles.size() >= 6, "Chapter 2 must have >= 6 DestructibleBlock nodes (got %d)" % destructibles.size())
	assert_true(int(counts["catapults"]) >= 1, "Chapter 2 must have >= 1 RulerCatapult nodes (got %d)" % int(counts["catapults"]))
	assert_true(int(counts["checkpoints"]) >= 1, "Chapter 2 must have >= 1 CheckpointPin nodes (got %d)" % int(counts["checkpoints"]))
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
		hero.linear_velocity = Vector3.ZERO
		hero.angular_velocity = Vector3.ZERO
		hero.global_position = Vector3(7.0, 2.2, 0.0)
		await tree.physics_frame
		await tree.process_frame
		assert_eq(note_history.size(), 2, "Chapter 2 must emit 2 margin_note_changed updates across Zone 2 and Zone 3")
		if note_history.size() == 2:
			assert_true(note_history[0] != note_history[1], "Chapter 2 margin notes in Zone 2 and Zone 3 must differ")

	# Test real destruction in Chapter 2 against the first DestructibleBlock wall
	var shattered_count: Dictionary = {"n": 0}
	for block: DestructibleBlock in destructibles:
		block.shattered.connect(func(_pos: Vector3, _imp: float) -> void:
			shattered_count["n"] = int(shattered_count["n"]) + 1
		)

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
	invalid_transforms: Array[String] = []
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
	if node is FrictionSurface:
		counts["friction_surfaces"] = int(counts.get("friction_surfaces", 0)) + 1
		friction_surfaces.append(node as FrictionSurface)
	if node is DestructibleBlock:
		counts["destructibles"] = int(counts.get("destructibles", 0)) + 1
		destructibles.append(node as DestructibleBlock)
	if node.name.begins_with("DominoTile") or node.scene_file_path.ends_with("domino_tile.tscn"):
		counts["dominoes"] = int(counts["dominoes"]) + 1
	if node.name.begins_with("RulerCatapult") or node.scene_file_path.ends_with("ruler_catapult.tscn"):
		counts["catapults"] = int(counts["catapults"]) + 1
	if node is MeshInstance3D:
		meshes.append(node as MeshInstance3D)

	for child: Node in node.get_children():
		_inspect_subtree(child, counts, meshes, friction_surfaces, destructibles, invalid_transforms)


func _get_effective_material(mesh_node: MeshInstance3D) -> Material:
	if mesh_node.material_override != null:
		return mesh_node.material_override
	if mesh_node.mesh != null and mesh_node.mesh.get_surface_count() > 0:
		var surf_mat: Material = mesh_node.get_surface_override_material(0)
		if surf_mat != null:
			return surf_mat
		return mesh_node.mesh.surface_get_material(0)
	return null
