extends TestCase

## Regression checks: crate-shatter performance, star rating, side-panel camera and prologue stopper.

const BLOCK_SCRIPT: String = "res://scripts/entities/destructible_block.gd"


func run_tests(tree: SceneTree) -> void:
	_test_debris_budget()
	await _test_vfx_prewarm_and_coalescing(tree)
	_test_star_row()
	await _test_side_panel_camera(tree)
	_test_prologue_stopper()
	await _test_menu_backdrop_is_not_solid(tree)
	await _test_shader_warmup(tree)


func _test_debris_budget() -> void:
	var script: Script = load(BLOCK_SCRIPT)
	var constants: Dictionary = script.get_script_constant_map()
	assert_true(int(constants.get("MAX_DEBRIS_COUNT", 999)) <= 24, "Debris pool must stay small for WebGL")
	assert_eq(int(constants.get("DEBRIS_COLLISION_MASK", -1)), 1, "Debris must collide with the world only")


func _test_vfx_prewarm_and_coalescing(tree: SceneTree) -> void:
	var vfx: Node3D = (load("res://scripts/core/vfx_manager.gd") as GDScript).new()
	tree.root.add_child(vfx)
	await tree.process_frame

	assert_eq(int(vfx.call("prewarm", Vector3(1.0, 2.0, 0.0))), 4, "Prewarm must draw every particle shader once")
	for child: Node in vfx.get_children():
		vfx.remove_child(child)
		child.free()

	var first: CPUParticles3D = vfx.call("spawn_shatter_burst", Vector3.ZERO, 24.0)
	var second: CPUParticles3D = vfx.call("spawn_shatter_burst", Vector3.ZERO, 24.0)
	for i: int in range(6):
		vfx.call("spawn_shatter_burst", Vector3.ZERO, 24.0)
	assert_lt(float(second.amount), float(first.amount), "Simultaneous bursts must be lighter")
	assert_true(vfx.get_child_count() <= 3, "A chain of crates must not stack more than 3 bursts")
	vfx.queue_free()


func _test_star_row() -> void:
	var row: Control = (load("res://scripts/ui/star_row.gd") as GDScript).new()
	row.call("set_stars", 7)
	assert_eq(int(row.get("stars")), 3, "Stars are clamped to 3")
	row.free()
	assert_eq(TextbookTheme.format_stars(2), "2/3", "Text rating must not look like a broken glyph")


func _test_side_panel_camera(tree: SceneTree) -> void:
	var chapter: Node3D = (load("res://scenes/chapters/chapter_0.tscn") as PackedScene).instantiate()
	tree.root.add_child(chapter)
	await tree.process_frame
	var camera: Camera3D = chapter.get_node("Camera3D")
	chapter.call("set_side_panel_fraction", 0.27)
	chapter.call("_update_camera", 0.016)
	assert_gt(camera.h_offset, 1.0, "Open panel must shift the playfield left")
	assert_gt(camera.global_position.z, float(chapter.get("camera_z")), "Open panel must zoom out")
	chapter.call("set_side_panel_fraction", 0.0)
	chapter.call("_update_camera", 0.016)
	assert_approx(camera.h_offset, 0.0, 0.001, "Closed panel restores the framing")
	chapter.queue_free()
	await tree.process_frame


func _test_prologue_stopper() -> void:
	var chapter: Node = (load("res://scenes/chapters/chapter_0.tscn") as PackedScene).instantiate()
	var stopper: Node3D = chapter.get_node_or_null("Zone1/FinishStopper")
	var goal: Node3D = chapter.get_node_or_null("Zone1/GoalFlag")
	assert_not_null(stopper, "Prologue needs a wall right behind the finish flag")
	if stopper != null and goal != null:
		var gap: float = stopper.position.x - goal.position.x
		assert_true(gap > 1.0 and gap < 4.0, "Wall must be just past the flag")
	chapter.free()


func _test_menu_backdrop_is_not_solid(tree: SceneTree) -> void:
	var game: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	tree.root.add_child(game)
	await tree.process_frame
	game.call("load_chapter", "chapter_0")
	await tree.process_frame
	var heroes: Array[Node] = game.find_children("HeroBall", "RigidBody3D", true, false)
	assert_eq(heroes.size(), 1, "Chapter 0 has one hero")
	if not heroes.is_empty():
		var hero: RigidBody3D = heroes[0]
		var start_x: float = hero.global_position.x
		for i: int in range(150):
			await tree.physics_frame
		assert_approx(hero.global_position.x, start_x, 0.05, "Hero must not move without input")
	game.queue_free()
	await tree.process_frame


func _test_shader_warmup(tree: SceneTree) -> void:
	var chapter: Node3D = (load("res://scenes/chapters/chapter_1.tscn") as PackedScene).instantiate()
	tree.root.add_child(chapter)
	await tree.process_frame
	var meshes: Array[Node] = chapter.find_children("*", "GeometryInstance3D", true, false)
	var visible_before: int = meshes.filter(func(m: Node) -> bool: return (m as GeometryInstance3D).visible).size()

	var warmup: CanvasLayer = (load("res://scripts/ui/shader_warmup.gd") as GDScript).new()
	tree.root.add_child(warmup)
	var state: Dictionary = {"done": false}
	warmup.connect("finished", func() -> void: state["done"] = true)
	warmup.call("run", chapter, "test")
	assert_false(chapter.is_processing(), "Chapter timer must wait for the warm-up")
	for i: int in range(400):
		if bool(state["done"]):
			break
		await tree.process_frame
	assert_true(bool(state["done"]), "Warm-up must finish")
	assert_true(chapter.is_processing(), "Chapter resumes after warm-up")
	var visible_after: int = meshes.filter(func(m: Node) -> bool: return (m as GeometryInstance3D).visible).size()
	assert_eq(visible_after, visible_before, "Every hidden mesh must be shown again")
	chapter.queue_free()
	await tree.process_frame

