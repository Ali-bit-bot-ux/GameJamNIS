extends TestCase

const NORMAL_MAPS: Dictionary = {
	"res://resources/materials/mat_wood_desk.tres": "res://assets/textures/normals/wood_desk_n.png",
	"res://resources/materials/mat_wood_ruler.tres": "res://assets/textures/normals/wood_ruler_n.png",
	"res://resources/materials/mat_crate_wood.tres": "res://assets/textures/normals/crate_wood_n.png",
	"res://resources/materials/mat_brass_hero.tres": "res://assets/textures/normals/brass_hero_n.png",
	"res://resources/materials/mat_paper_grid.tres": "res://assets/textures/normals/paper_grid_n.png",
	"res://resources/materials/mat_paper_lined.tres": "res://assets/textures/normals/paper_lined_n.png",
	"res://resources/materials/mat_eraser_rubber.tres": "res://assets/textures/normals/eraser_rubber_n.png",
	"res://resources/materials/mat_domino_ivory.tres": "res://assets/textures/normals/domino_ivory_n.png",
	"res://resources/materials/mat_book_cover.tres": "res://assets/textures/normals/book_cover_n.png",
	"res://resources/materials/mat_steel_metal.tres": "res://assets/textures/normals/steel_metal_n.png",
	"res://resources/materials/mat_copper_coil.tres": "res://assets/textures/normals/copper_coil_n.png",
}

const TRIPLANAR_MATERIALS: Array[String] = [
	"res://resources/materials/mat_wood_desk.tres",
	"res://resources/materials/mat_crate_wood.tres",
	"res://resources/materials/mat_steel_metal.tres",
]


func run_tests(tree: SceneTree) -> void:
	_test_normal_maps_and_pbr_materials()
	await _test_studio_lighting_on_chapter(tree)
	_test_book_spread_diorama_craft()
	_test_hero_ball_craft_details()
	_test_chapter_13_ruler_uv_fix()


func _test_normal_maps_and_pbr_materials() -> void:
	for mat_path: String in NORMAL_MAPS.keys():
		var norm_path: String = str(NORMAL_MAPS[mat_path])
		assert_true(ResourceLoader.exists(norm_path), "Normal map must exist: %s" % norm_path)
		var mat_res: Resource = load(mat_path)
		assert_true(mat_res is StandardMaterial3D, "Material must be StandardMaterial3D: %s" % mat_path)
		if mat_res is StandardMaterial3D:
			var std_mat: StandardMaterial3D = mat_res as StandardMaterial3D
			assert_true(std_mat.normal_enabled, "Material must enable normal_enabled: %s" % mat_path)
			assert_not_null(std_mat.normal_texture, "Material must bind normal_texture: %s" % mat_path)
			if TRIPLANAR_MATERIALS.has(mat_path):
				assert_true(std_mat.uv1_triplanar, "Material must enable uv1_triplanar for uniform texel density: %s" % mat_path)


func _test_studio_lighting_on_chapter(tree: SceneTree) -> void:
	var lighting_path: String = "res://scripts/core/studio_lighting.gd"
	assert_true(ResourceLoader.exists(lighting_path), "StudioLighting script must exist: %s" % lighting_path)

	var ch1_res: Resource = load("res://scenes/chapters/chapter_1.tscn")
	assert_true(ch1_res is PackedScene, "chapter_1.tscn must load as PackedScene")
	if not (ch1_res is PackedScene):
		return

	var ch1: Node3D = (ch1_res as PackedScene).instantiate() as Node3D
	tree.root.add_child(ch1)
	await tree.process_frame

	var desk_lamp: DirectionalLight3D = ch1.get_node_or_null("DeskLamp") as DirectionalLight3D
	assert_not_null(desk_lamp, "Chapter1 must contain DeskLamp DirectionalLight3D")
	if desk_lamp != null:
		assert_true(desk_lamp.shadow_blur >= 1.2, "DeskLamp shadow_blur must be >= 1.2")
		assert_true(desk_lamp.shadow_normal_bias >= 1.5, "DeskLamp shadow_normal_bias must be >= 1.5")
		assert_eq(desk_lamp.directional_shadow_mode, DirectionalLight3D.SHADOW_ORTHOGONAL, "DeskLamp must use SHADOW_ORTHOGONAL")

	var fill_light: DirectionalLight3D = ch1.get_node_or_null("StudioFillLight") as DirectionalLight3D
	assert_not_null(fill_light, "Chapter1 must have StudioFillLight")
	if fill_light != null:
		assert_false(fill_light.shadow_enabled, "StudioFillLight must not cast extra shadows")

	var rim_light: DirectionalLight3D = ch1.get_node_or_null("StudioRimLight") as DirectionalLight3D
	assert_not_null(rim_light, "Chapter1 must have StudioRimLight")
	if rim_light != null:
		assert_false(rim_light.shadow_enabled, "StudioRimLight must not cast extra shadows")

	var world_env: WorldEnvironment = ch1.get_node_or_null("WorldEnvironment") as WorldEnvironment
	assert_not_null(world_env, "Chapter1 must have WorldEnvironment")
	if world_env != null and world_env.environment != null:
		assert_eq(world_env.environment.tonemap_mode, Environment.TONE_MAPPER_FILMIC, "Environment must use Filmic tone mapping")
		assert_true(world_env.environment.glow_enabled, "Environment must enable subtle glow")

	tree.root.remove_child(ch1)
	ch1.queue_free()
	await tree.process_frame


func _test_book_spread_diorama_craft() -> void:
	var spread_res: Resource = load("res://scenes/prefabs/book_spread.tscn")
	assert_true(spread_res is PackedScene, "book_spread.tscn must load")
	if not (spread_res is PackedScene):
		return
	var spread: Node3D = (spread_res as PackedScene).instantiate() as Node3D
	var required_nodes: Array[String] = [
		"LeftBrassCorner",
		"RightBrassCorner",
		"BookmarkTailFront",
		"DeskInkwell",
		"DeskRedGradingPencil",
		"DeskBrassLampHead",
	]
	for node_name: String in required_nodes:
		assert_not_null(spread.get_node_or_null(node_name), "BookSpread must include 3D craft prop: %s" % node_name)
	spread.free()


func _test_hero_ball_craft_details() -> void:
	var hero_res: Resource = load("res://scenes/prefabs/hero_ball.tscn")
	assert_true(hero_res is PackedScene, "hero_ball.tscn must load")
	if not (hero_res is PackedScene):
		return
	var hero: Node3D = (hero_res as PackedScene).instantiate() as Node3D
	assert_not_null(hero.get_node_or_null("NorthPoleCap"), "HeroBall must contain NorthPoleCap")
	assert_not_null(hero.get_node_or_null("SouthPoleCap"), "HeroBall must contain SouthPoleCap")
	var col: CollisionShape3D = hero.get_node_or_null("CollisionShape3D") as CollisionShape3D
	assert_not_null(col, "HeroBall must preserve CollisionShape3D")
	if col != null and col.shape is SphereShape3D:
		assert_approx((col.shape as SphereShape3D).radius, 0.45, 0.001, "HeroBall SphereShape3D radius must remain 0.45")
	hero.free()


func _test_chapter_13_ruler_uv_fix() -> void:
	var ch13_res: Resource = load("res://scenes/chapters/chapter_13.tscn")
	assert_true(ch13_res is PackedScene, "chapter_13.tscn must load")
	if not (ch13_res is PackedScene):
		return
	var ch13: Node3D = (ch13_res as PackedScene).instantiate() as Node3D
	var wood_desk_mat: Resource = load("res://resources/materials/mat_wood_desk.tres")

	var upper_mesh: MeshInstance3D = ch13.get_node_or_null("Act1/UpperDeck/MeshInstance3D") as MeshInstance3D
	assert_not_null(upper_mesh, "Chapter13 Act1/UpperDeck/MeshInstance3D must exist")
	if upper_mesh != null:
		assert_eq(upper_mesh.get_surface_override_material(0), wood_desk_mat, "UpperDeck must use mat_wood_desk.tres")
	assert_not_null(ch13.get_node_or_null("Act1/UpperDeck/UpperDeckRulerCap"), "UpperDeck must have UpperDeckRulerCap")

	var breach_mesh: MeshInstance3D = ch13.get_node_or_null("Act3/BreachDeck/MeshInstance3D") as MeshInstance3D
	assert_not_null(breach_mesh, "Chapter13 Act3/BreachDeck/MeshInstance3D must exist")
	if breach_mesh != null:
		assert_eq(breach_mesh.get_surface_override_material(0), wood_desk_mat, "BreachDeck must use mat_wood_desk.tres")
	assert_not_null(ch13.get_node_or_null("Act3/BreachDeck/BreachDeckRulerCap"), "BreachDeck must have BreachDeckRulerCap")
	ch13.free()

