extends TestCase

const TUTORIAL_SCENE_PATH: String = "res://scenes/chapters/tutorial.tscn"
const MAIN_MENU_SCENE_PATH: String = "res://scenes/ui/main_menu.tscn"
const GAME_MANAGER_SCRIPT_PATH: String = "res://scripts/core/game_manager.gd"
const TEST_SAVE_PATH: String = "user://test_tutorial_save.json"
const FORBIDDEN_GLYPHS: Array[String] = ["→", "←", "↑", "▾", "▸", "∝", "★", "☆", "•"]

const REQUIRED_LAWS: Array[String] = [
	"gravity",
	"elasticity",
	"friction",
	"hero_mass",
	"magnetic_field",
	"fluid_density",
	"mirror_angle",
	"wind_power",
	"time_scale",
]


func run_tests(tree: SceneTree) -> void:
	_test_registration_and_localization(tree)
	await _test_tutorial_scene_structure_and_completion(tree)
	await _test_main_menu_banner_skip_and_button(tree)


func _test_registration_and_localization(tree: SceneTree) -> void:
	var gm_script: GDScript = load(GAME_MANAGER_SCRIPT_PATH) as GDScript
	assert_not_null(gm_script, "game_manager.gd must load")
	if gm_script != null:
		var consts: Dictionary = gm_script.get_script_constant_map()
		var scenes: Dictionary = consts.get("CHAPTER_SCENES", {}) as Dictionary
		var next_map: Dictionary = consts.get("NEXT_CHAPTER_MAP", {}) as Dictionary
		assert_eq(str(scenes.get("tutorial", "")), TUTORIAL_SCENE_PATH, "CHAPTER_SCENES['tutorial'] must point to tutorial.tscn")
		assert_eq(str(next_map.get("tutorial", "")), "chapter_1", "NEXT_CHAPTER_MAP['tutorial'] must map to 'chapter_1'")

	var laws: Array = PhysicsLaws.CHAPTER_LAWS.get("tutorial", []) as Array
	assert_eq(laws.size(), 9, "PhysicsLaws.CHAPTER_LAWS['tutorial'] must unlock all 9 laws")
	for law_id: String in REQUIRED_LAWS:
		assert_true(laws.has(law_id), "tutorial CHAPTER_LAWS must include '%s'" % law_id)

	var loc: Node = tree.root.get_node_or_null("Localization")
	assert_not_null(loc, "Localization autoload must exist")
	if loc == null:
		return

	var orig_lang: String = str(loc.call("get_language"))
	var required_keys: Array[String] = [
		"menu.tutorial_btn",
		"menu.tutorial_banner_title",
		"menu.tutorial_banner_start",
		"menu.tutorial_banner_skip",
		"tutorial.title",
	]
	for i: int in range(6):
		required_keys.append("tutorial.note_%d" % i)
		required_keys.append("tutorial.hint_%d" % i)

	for lang: String in ["ru", "en"]:
		loc.call("set_language", lang)
		for k: String in required_keys:
			assert_true(bool(loc.call("has_key", k)), "Localization (%s) must define key '%s'" % [lang, k])
			var txt: String = str(loc.call("tr_key", k, ""))
			assert_false(txt.is_empty(), "Localization (%s) key '%s' must not be empty" % [lang, k])
			for glyph: String in FORBIDDEN_GLYPHS:
				assert_false(txt.contains(glyph), "Localization (%s) key '%s' must not contain forbidden glyph '%s'" % [lang, k, glyph])

	loc.call("set_language", orig_lang)


func _test_tutorial_scene_structure_and_completion(tree: SceneTree) -> void:
	assert_true(ResourceLoader.exists(TUTORIAL_SCENE_PATH), "tutorial.tscn must exist")
	if not ResourceLoader.exists(TUTORIAL_SCENE_PATH):
		return

	var packed: PackedScene = load(TUTORIAL_SCENE_PATH) as PackedScene
	assert_not_null(packed, "tutorial.tscn must load as PackedScene")
	if packed == null:
		return

	var tutorial: Node3D = packed.instantiate() as Node3D
	assert_not_null(tutorial, "tutorial.tscn must instantiate as Node3D")
	if tutorial == null:
		return

	tree.root.add_child(tutorial)
	await tree.process_frame

	assert_eq(str(tutorial.get("chapter_id")), "tutorial", "tutorial chapter_id must be 'tutorial'")
	assert_true(tutorial.has_method("get_station_count"), "TutorialController must implement get_station_count()")
	if tutorial.has_method("get_station_count"):
		assert_eq(int(tutorial.call("get_station_count")), 6, "Tutorial must define 6 stations")

	var notes: PackedStringArray = tutorial.get("margin_notes") as PackedStringArray
	var hints_arr: PackedStringArray = tutorial.get("hints") as PackedStringArray
	var thresholds: PackedFloat32Array = tutorial.get("note_thresholds_x") as PackedFloat32Array
	assert_eq(notes.size(), 6, "tutorial margin_notes must have 6 entries")
	assert_eq(hints_arr.size(), 6, "tutorial hints must have 6 entries")
	assert_eq(thresholds.size(), 5, "tutorial note_thresholds_x must have 5 thresholds for 6 stations")

	var hero: HeroBall = tutorial.call("get_hero") as HeroBall
	var goal: GoalFlag = tutorial.call("get_goal") as GoalFlag
	assert_not_null(hero, "tutorial must contain HeroBall")
	assert_not_null(goal, "tutorial must contain GoalFlag")

	var counts: Dictionary = {
		"CheckpointPin": 0,
		"BouncyEraser": 0,
		"DestructibleBlock": 0,
		"FluidTank": 0,
		"BuoyantRaft": 0,
		"MagnetCoil": 0,
		"LaserEmitter": 0,
		"OpticMirror": 0,
		"ThermalVent": 0,
		"TimedGate": 0,
		"HazardStrip": 0,
		"GPUParticles3D": 0,
	}
	var bad_transforms: Array[String] = []
	var untextured: Array[String] = []
	var stack: Array[Node] = [tutorial]
	while not stack.is_empty():
		var cur: Node = stack.pop_back()
		if cur is Node3D and not (cur as Node3D).transform.is_finite():
			bad_transforms.append(str(cur.get_path()))
		if cur is CheckpointPin:
			counts["CheckpointPin"] += 1
		if cur is BouncyEraser:
			counts["BouncyEraser"] += 1
		if cur is DestructibleBlock:
			counts["DestructibleBlock"] += 1
		if cur is FluidTank:
			counts["FluidTank"] += 1
		if cur is BuoyantRaft:
			counts["BuoyantRaft"] += 1
		if cur is MagnetCoil:
			counts["MagnetCoil"] += 1
		if cur is LaserEmitter:
			counts["LaserEmitter"] += 1
		if cur is OpticMirror:
			counts["OpticMirror"] += 1
		if cur is ThermalVent:
			counts["ThermalVent"] += 1
		if cur is TimedGate:
			counts["TimedGate"] += 1
		if cur is HazardStrip:
			counts["HazardStrip"] += 1
		if cur is GPUParticles3D:
			counts["GPUParticles3D"] += 1
		if cur is MeshInstance3D:
			var m_node: MeshInstance3D = cur as MeshInstance3D
			var mat: Material = _get_effective_material(m_node)
			if not (mat is StandardMaterial3D and (mat as StandardMaterial3D).albedo_texture != null):
				untextured.append(str(m_node.get_path()))
		for ch: Node in cur.get_children():
			stack.append(ch)

	assert_eq(bad_transforms.size(), 0, "tutorial must have zero NaN transforms")
	assert_eq(int(counts["GPUParticles3D"]), 0, "tutorial must use zero GPUParticles3D")
	assert_eq(untextured.size(), 0, "All tutorial meshes must use textured StandardMaterial3D; missing: %s" % str(untextured))
	assert_eq(int(counts["HazardStrip"]), 0, "Safe training course must have 0 HazardStrips")
	assert_true(int(counts["CheckpointPin"]) >= 3, "tutorial must contain >= 3 CheckpointPins")
	for req: String in ["BouncyEraser", "DestructibleBlock", "FluidTank", "BuoyantRaft", "MagnetCoil", "LaserEmitter", "OpticMirror", "ThermalVent", "TimedGate"]:
		assert_true(int(counts[req]) >= 1, "tutorial must demonstrate %s" % req)

	var comp: Dictionary = {"done": false, "cid": ""}
	tutorial.connect("chapter_completed", func(cid: String, _t: float, _s: int) -> void:
		comp["done"] = true
		comp["cid"] = cid
	)
	if hero != null and goal != null:
		hero.linear_velocity = Vector3.ZERO
		hero.global_position = goal.global_position + Vector3(0.0, 0.7, 0.0)
		for _f: int in range(8):
			await tree.physics_frame
	assert_true(bool(comp["done"]), "Touching GoalFlag in tutorial must emit chapter_completed")
	assert_eq(str(comp["cid"]), "tutorial", "tutorial completion id must be 'tutorial'")

	tutorial.queue_free()
	await tree.process_frame
	await tree.physics_frame
	PhysicsLaws.reset_to_defaults()


func _test_main_menu_banner_skip_and_button(tree: SceneTree) -> void:
	var save_mgr: Node = tree.root.get_node_or_null("SaveManager")
	assert_not_null(save_mgr, "SaveManager autoload must exist")
	if save_mgr == null:
		return

	var orig_path: String = str(save_mgr.get("save_path"))
	_remove_file_if_exists(TEST_SAVE_PATH)
	save_mgr.set("save_path", TEST_SAVE_PATH)
	save_mgr.call("reset_progress")
	await tree.process_frame

	var menu_packed: PackedScene = load(MAIN_MENU_SCENE_PATH) as PackedScene
	assert_not_null(menu_packed, "main_menu.tscn must load")
	if menu_packed == null:
		save_mgr.set("save_path", orig_path)
		return

	var menu: MainMenuUI = menu_packed.instantiate() as MainMenuUI
	tree.root.add_child(menu)
	await tree.process_frame

	var banner: Control = menu.find_child("TutorialBanner", true, false) as Control
	var start_btn: Button = menu.find_child("TutorialStartButton", true, false) as Button
	var skip_btn: Button = menu.find_child("TutorialSkipButton", true, false) as Button
	var perm_btn: Button = menu.find_child("TutorialButton", true, false) as Button

	assert_not_null(banner, "MainMenu must contain TutorialBanner")
	assert_not_null(start_btn, "MainMenu must contain TutorialStartButton")
	assert_not_null(skip_btn, "MainMenu must contain TutorialSkipButton")
	assert_not_null(perm_btn, "MainMenu PrologueRow must contain TutorialButton")
	if banner != null:
		assert_true(banner.visible, "TutorialBanner must be visible on first visit")

	var emitted: Dictionary = {"cid": ""}
	menu.chapter_selected.connect(func(cid: String) -> void:
		emitted["cid"] = cid
	)

	if skip_btn != null:
		skip_btn.emit_signal("pressed")
		await tree.process_frame
	if banner != null:
		assert_false(banner.visible, "Clicking Skip must hide TutorialBanner")
	assert_true(bool(save_mgr.call("get_setting", "tutorial_banner_dismissed", false)), "Skipping must persist tutorial_banner_dismissed = true")
	if perm_btn != null:
		assert_true(perm_btn.visible, "Permanent TutorialButton must remain visible after skip")
		perm_btn.emit_signal("pressed")
		await tree.process_frame
	assert_eq(str(emitted["cid"]), "tutorial", "Clicking permanent TutorialButton must emit chapter_selected('tutorial')")

	# Recording tutorial completion should keep banner hidden and mark [OK]
	save_mgr.call("reset_progress")
	await tree.process_frame
	save_mgr.call("record_chapter_result", "tutorial", 45.0, 3, 5, true, 65.0)
	menu.refresh_from_save()
	await tree.process_frame
	if banner != null:
		assert_false(banner.visible, "Completed tutorial must hide TutorialBanner")
	if perm_btn != null:
		assert_true(perm_btn.text.contains("[OK]"), "Completed tutorial must mark TutorialButton with [OK]")

	menu.queue_free()
	await tree.process_frame
	save_mgr.set("save_path", orig_path)
	save_mgr.call("load_from_disk")
	_remove_file_if_exists(TEST_SAVE_PATH)


func _get_effective_material(mesh_node: MeshInstance3D) -> Material:
	if mesh_node.material_override != null:
		return mesh_node.material_override
	var surf: Material = mesh_node.get_surface_override_material(0)
	if surf != null:
		return surf
	if mesh_node.mesh != null and mesh_node.mesh.get_surface_count() > 0:
		return mesh_node.mesh.surface_get_material(0)
	return null


func _remove_file_if_exists(path: String) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

