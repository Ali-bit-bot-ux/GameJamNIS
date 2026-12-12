extends TestCase

const HERO_BALL_SCENE_PATH: String = "res://scenes/prefabs/hero_ball.tscn"
const DESTRUCTIBLE_SCENE_PATH: String = "res://scenes/prefabs/destructible_block.tscn"
const PRESSURE_GATE_SCENE_PATH: String = "res://scenes/prefabs/pressure_gate.tscn"
const GAME_HUD_SCENE_PATH: String = "res://scenes/ui/game_hud.tscn"
const CHAPTER_1_SCENE_PATH: String = "res://scenes/chapters/chapter_1.tscn"
const CHAPTER_9_SCENE_PATH: String = "res://scenes/chapters/chapter_9.tscn"
const SANDBOX_SCENE_PATH: String = "res://scenes/chapters/sandbox.tscn"
const FORBIDDEN_GLYPHS: Array[String] = ["→", "←", "↑", "▾", "▸", "∝", "★", "☆", "•"]


func run_tests(tree: SceneTree) -> void:
	await _test_physics_laws_formula_hacker(tree)
	await _test_hero_mass_in_gravity_and_break_gate(tree)
	await _test_hero_gravity_uses_speed_and_magnet_and_friction(tree)
	await _test_friction_surface_and_block_react_to_struck_mu(tree)
	await _test_hud_formula_hack_section_and_layouts(tree)


func _test_physics_laws_formula_hacker(_tree: SceneTree) -> void:
	PhysicsLaws.reset_to_defaults()
	assert_false(PhysicsLaws.formula_hack_enabled, "formula_hack_enabled must default to false")
	assert_false(PhysicsLaws.is_feature_enabled("formula_hack"), "is_feature_enabled('formula_hack') must default to false")

	PhysicsLaws.configure_for_chapter("chapter_1")
	assert_false(PhysicsLaws.formula_hack_enabled, "chapter_1 must keep formula_hack_enabled == false")
	assert_false(PhysicsLaws.is_feature_enabled("formula_hack"), "chapter_1 must report formula_hack disabled")

	var ch9_laws: PackedStringArray = PhysicsLaws.configure_for_chapter("chapter_9")
	assert_eq(
		ch9_laws,
		PackedStringArray(["gravity", "hero_mass", "friction", "magnetic_field"]),
		"chapter_9 active laws must be ['gravity', 'hero_mass', 'friction', 'magnetic_field']"
	)
	assert_true(PhysicsLaws.formula_hack_enabled, "chapter_9 must enable formula_hack_enabled")
	assert_true(PhysicsLaws.is_feature_enabled("formula_hack"), "chapter_9 must report formula_hack enabled")

	PhysicsLaws.configure_for_chapter("sandbox")
	assert_true(PhysicsLaws.formula_hack_enabled, "sandbox must enable formula_hack_enabled")

	var signal_count: Dictionary = {"count": 0}
	var on_laws: Callable = func() -> void:
		signal_count["count"] = int(signal_count["count"]) + 1
	PhysicsLaws.laws_changed.connect(on_laws)

	PhysicsLaws.toggle_strike_var("mass_in_gravity")
	assert_true(PhysicsLaws.is_var_struck("mass_in_gravity"), "toggle_strike_var must enable mass_in_gravity")
	assert_eq(int(signal_count["count"]), 1, "toggle_strike_var must emit laws_changed")

	PhysicsLaws.toggle_swap_var("gravity_uses_speed")
	assert_true(PhysicsLaws.is_var_swapped("gravity_uses_speed"), "toggle_swap_var must enable gravity_uses_speed")
	assert_eq(int(signal_count["count"]), 2, "toggle_swap_var must emit laws_changed")

	PhysicsLaws.toggle_strike_var("mass_in_gravity")
	assert_false(PhysicsLaws.is_var_struck("mass_in_gravity"), "second toggle_strike_var must disable mass_in_gravity")

	PhysicsLaws.toggle_strike_var("friction_mu")
	PhysicsLaws.toggle_swap_var("mass_uses_magnet")
	assert_true(PhysicsLaws.is_var_struck("friction_mu"), "friction_mu must be struck")
	assert_true(PhysicsLaws.is_var_swapped("mass_uses_magnet"), "mass_uses_magnet must be swapped")

	# Check readout strings reflect active hacks and contain no tofu glyphs
	PhysicsLaws.toggle_strike_var("mass_in_gravity")
	PhysicsLaws.toggle_swap_var("gravity_uses_speed") # turn off gravity_uses_speed to inspect mass_in_gravity readout
	var r_grav_struck: Dictionary = PhysicsLaws.get_formula_readout("gravity", 4.0, 19.6)
	assert_true(str(r_grav_struck.get("formula", "")).contains("[X m]"), "gravity readout must show '[X m]' when mass_in_gravity is struck")

	PhysicsLaws.toggle_swap_var("gravity_uses_speed")
	var r_grav_speed: Dictionary = PhysicsLaws.get_formula_readout("gravity", 4.0, 19.6)
	assert_true(str(r_grav_speed.get("formula", "")).contains("v"), "gravity readout must reflect v * g when gravity_uses_speed is swapped")

	var r_fric: Dictionary = PhysicsLaws.get_formula_readout("friction", 4.0, 19.6)
	assert_true(str(r_fric.get("formula", "")).contains("[X"), "friction readout must reflect struck mu")

	PhysicsLaws.magnetic_field = 1.0
	var r_mass: Dictionary = PhysicsLaws.get_formula_readout("hero_mass", 4.0, 19.6)
	assert_true(str(r_mass.get("formula", "")).contains("|B|"), "hero_mass readout must reflect m = |B|")
	assert_approx(PhysicsLaws.get_effective_hero_mass(), 9.5, 0.05, "mass_uses_magnet at B=1.0 must yield 9.5 kg")
	assert_approx(PhysicsLaws.get_effective_friction(), 0.0, 0.0001, "friction_mu struck must yield 0.0 effective friction")

	for law_name: String in ["gravity", "friction", "hero_mass"]:
		var readout: Dictionary = PhysicsLaws.get_formula_readout(law_name, 4.0, 19.6)
		for bad: String in FORBIDDEN_GLYPHS:
			assert_false(str(readout.get("formula", "")).contains(bad), "Hacked readout for %s must not contain '%s'" % [law_name, bad])

	PhysicsLaws.clear_formula_hacks()
	assert_false(PhysicsLaws.is_var_struck("mass_in_gravity"), "clear_formula_hacks must clear struck_vars")
	assert_false(PhysicsLaws.is_var_struck("friction_mu"), "clear_formula_hacks must clear all struck_vars")
	assert_false(PhysicsLaws.is_var_swapped("mass_uses_magnet"), "clear_formula_hacks must clear swapped_vars")
	assert_true(PhysicsLaws.formula_hack_enabled, "clear_formula_hacks must keep chapter formula_hack_enabled intact")

	PhysicsLaws.toggle_strike_var("mass_in_gravity")
	PhysicsLaws.reset_to_defaults()
	assert_false(PhysicsLaws.formula_hack_enabled, "reset_to_defaults must reset formula_hack_enabled to false")
	assert_false(PhysicsLaws.is_var_struck("mass_in_gravity"), "reset_to_defaults must clear struck_vars")
	assert_true(PhysicsLaws.struck_vars.is_empty(), "reset_to_defaults must empty struck_vars")
	assert_true(PhysicsLaws.swapped_vars.is_empty(), "reset_to_defaults must empty swapped_vars")

	PhysicsLaws.laws_changed.disconnect(on_laws)


func _test_hero_mass_in_gravity_and_break_gate(tree: SceneTree) -> void:
	var arena := Node3D.new()
	arena.name = "FormulaHackArena"
	tree.root.add_child(arena)

	var floor_body := StaticBody3D.new()
	floor_body.collision_layer = 1
	floor_body.collision_mask = 0
	var floor_col := CollisionShape3D.new()
	var floor_box := BoxShape3D.new()
	floor_box.size = Vector3(30.0, 1.0, 4.0)
	floor_col.shape = floor_box
	floor_body.add_child(floor_col)
	floor_body.position = Vector3(0.0, -0.5, 0.0)
	arena.add_child(floor_body)

	var hero: HeroBall = (load(HERO_BALL_SCENE_PATH) as PackedScene).instantiate() as HeroBall
	hero.position = Vector3(-4.0, 0.45, 0.0)
	arena.add_child(hero)
	await tree.process_frame

	PhysicsLaws.reset_to_defaults()
	PhysicsLaws.configure_for_chapter("chapter_9")
	PhysicsLaws.apply_to_world(arena.get_world_3d())
	PhysicsLaws.gravity = 9.8
	PhysicsLaws.hero_mass = 9.0
	await tree.physics_frame

	# Normal jump at m=9.0 without mass_in_gravity
	for _i: int in range(12):
		await tree.physics_frame
	hero.trigger_touch_jump()
	var apex_normal: float = hero.global_position.y
	for _i: int in range(45):
		await tree.physics_frame
		apex_normal = maxf(apex_normal, hero.global_position.y)
	assert_lt(apex_normal, 2.5, "At m=9.0 without mass_in_gravity, jump apex (%.2fm) must stay < 2.5m" % apex_normal)

	# Enable [X m]: gravity_scale < 0.3, jumps much higher, yet retains mass = 9.0
	PhysicsLaws.toggle_strike_var("mass_in_gravity")
	await tree.physics_frame
	assert_lt(hero.gravity_scale, 0.3, "At m=9.0 with mass_in_gravity=true, HeroBall.gravity_scale must be < 0.3 (got %.3f)" % hero.gravity_scale)
	assert_approx(hero.mass, 9.0, 0.01, "HeroBall must retain mass = 9.0 even when mass_in_gravity is struck")

	hero.linear_velocity = Vector3.ZERO
	hero.angular_velocity = Vector3.ZERO
	hero.global_position = Vector3(-4.0, 0.45, 0.0)
	for _i: int in range(15):
		await tree.physics_frame
	hero.trigger_touch_jump()
	var apex_hacked: float = hero.global_position.y
	for _i: int in range(60):
		await tree.physics_frame
		apex_hacked = maxf(apex_hacked, hero.global_position.y)
	assert_gt(apex_hacked, apex_normal + 2.5, "With mass_in_gravity, m=9.0 jump apex (%.2fm) must exceed normal (%.2fm) by >2.5m" % [apex_hacked, apex_normal])

	# Shatter DestructibleBlock (threshold 34.0) while mass_in_gravity is active
	var block: DestructibleBlock = (load(DESTRUCTIBLE_SCENE_PATH) as PackedScene).instantiate() as DestructibleBlock
	block.break_impulse_threshold = 34.0
	block.position = Vector3(1.0, 0.5, 0.0)
	arena.add_child(block)
	var shatter_state := {"hit": false}
	block.shattered.connect(func(_pos: Vector3, _imp: float) -> void:
		shatter_state["hit"] = true
	)
	await tree.process_frame
	hero.global_position = Vector3(-1.5, 0.45, 0.0)
	hero.linear_velocity = Vector3(6.0, 0.0, 0.0)
	hero.sleeping = false
	for _i: int in range(30):
		await tree.physics_frame
	assert_true(bool(shatter_state["hit"]), "Heavy HeroBall (m=9.0) with mass_in_gravity must still shatter DestructibleBlock (34.0)")

	# Open PressureGate (required_mass 6.0) while mass_in_gravity is active
	var pgate: PressureGate = (load(PRESSURE_GATE_SCENE_PATH) as PackedScene).instantiate() as PressureGate
	pgate.required_mass = 6.0
	pgate.position = Vector3(5.0, 0.0, 0.0)
	arena.add_child(pgate)
	await tree.process_frame
	hero.linear_velocity = Vector3.ZERO
	hero.angular_velocity = Vector3.ZERO
	hero.global_position = Vector3(5.0, 0.65, 0.0)
	hero.sleeping = false
	for _i: int in range(25):
		await tree.physics_frame
	assert_true(pgate.is_gate_open(), "Heavy HeroBall (m=9.0) with mass_in_gravity must open PressureGate (6.0)")

	DestructibleBlock.clear_all_debris()
	arena.queue_free()
	await tree.process_frame
	await tree.physics_frame
	PhysicsLaws.reset_to_defaults()
	if tree.root != null and tree.root.world_3d != null:
		PhysicsLaws.apply_to_world(tree.root.world_3d)


func _test_hero_gravity_uses_speed_and_magnet_and_friction(tree: SceneTree) -> void:
	var arena := Node3D.new()
	arena.name = "FormulaHackVarsArena"
	tree.root.add_child(arena)

	var hero: HeroBall = (load(HERO_BALL_SCENE_PATH) as PackedScene).instantiate() as HeroBall
	hero.position = Vector3(0.0, 5.0, 0.0)
	arena.add_child(hero)
	await tree.process_frame

	PhysicsLaws.reset_to_defaults()
	PhysicsLaws.configure_for_chapter("chapter_9")
	PhysicsLaws.toggle_swap_var("gravity_uses_speed")

	hero.linear_velocity = Vector3(0.0, 0.0, 0.0)
	await tree.physics_frame
	await tree.physics_frame
	assert_approx(hero.gravity_scale, 0.0, 0.05, "With gravity_uses_speed and vx=0, gravity_scale must be ~0.0")

	hero.linear_velocity = Vector3(5.0, 0.0, 0.0)
	await tree.physics_frame
	await tree.physics_frame
	assert_gt(hero.gravity_scale, 1.0, "With gravity_uses_speed and vx=5.0, gravity_scale must be > 1.0 (got %.3f)" % hero.gravity_scale)

	# mass_uses_magnet: B = 1.0 -> HeroBall.mass >= 9.0
	PhysicsLaws.clear_formula_hacks()
	PhysicsLaws.hero_mass = 1.0
	PhysicsLaws.magnetic_field = 1.0
	PhysicsLaws.toggle_swap_var("mass_uses_magnet")
	await tree.physics_frame
	assert_true(hero.mass >= 9.0, "With mass_uses_magnet and B=1.0, HeroBall.mass must be >= 9.0 (got %.2f)" % hero.mass)

	# friction_mu: effective friction == 0.0 on physics_material_override
	PhysicsLaws.friction = 0.95
	PhysicsLaws.toggle_strike_var("friction_mu")
	await tree.physics_frame
	assert_not_null(hero.physics_material_override, "HeroBall must have physics_material_override")
	if hero.physics_material_override != null:
		assert_approx(hero.physics_material_override.friction, 0.0, 0.001, "With friction_mu struck, HeroBall friction must be 0.0")

	arena.queue_free()
	await tree.process_frame
	await tree.physics_frame
	PhysicsLaws.reset_to_defaults()


func _test_friction_surface_and_block_react_to_struck_mu(tree: SceneTree) -> void:
	if not ResourceLoader.exists(CHAPTER_9_SCENE_PATH):
		return
	var ch9: Node3D = (load(CHAPTER_9_SCENE_PATH) as PackedScene).instantiate() as Node3D
	tree.root.add_child(ch9)
	await tree.process_frame

	var strip: FrictionSurface = ch9.get_node_or_null("Zone3/SandpaperStrip3") as FrictionSurface
	var block: DestructibleBlock = ch9.get_node_or_null("Zone3/DestructibleBlock3") as DestructibleBlock
	assert_not_null(strip, "Chapter 9 must contain Zone3/SandpaperStrip3 as FrictionSurface")
	assert_not_null(block, "Chapter 9 must contain Zone3/DestructibleBlock3 as DestructibleBlock")

	# Verify chapter_9.tscn text no longer contains invalid property 'surface_friction ='
	var tscn_txt: String = FileAccess.get_file_as_string(CHAPTER_9_SCENE_PATH)
	assert_false(tscn_txt.contains("surface_friction"), "chapter_9.tscn must not contain nonexistent property surface_friction")

	PhysicsLaws.friction = 0.95
	await tree.process_frame
	if strip != null and strip.physics_material_override != null:
		assert_approx(strip.physics_material_override.friction, 0.95, 0.01, "FrictionSurface must match PhysicsLaws.friction=0.95 before [X mu]")
	if block != null and block.physics_material_override != null:
		assert_approx(block.physics_material_override.friction, 0.95, 0.01, "DestructibleBlock must match PhysicsLaws.friction=0.95 before [X mu]")

	PhysicsLaws.toggle_strike_var("friction_mu")
	await tree.process_frame
	if strip != null:
		assert_not_null(strip.physics_material_override, "FrictionSurface must have physics_material_override")
		if strip.physics_material_override != null:
			assert_approx(strip.physics_material_override.friction, 0.0, 0.001, "FrictionSurface friction must drop to 0.0 when [X mu] is active")
		var surf_mesh: MeshInstance3D = strip.get_node_or_null("SurfaceMesh") as MeshInstance3D
		if surf_mesh != null:
			var mat: StandardMaterial3D = surf_mesh.get_surface_override_material(0) as StandardMaterial3D
			assert_not_null(mat, "FrictionSurface SurfaceMesh must have StandardMaterial3D override")
			if mat != null:
				assert_approx(mat.roughness, FrictionSurface.ICY_ROUGHNESS, 0.01, "FrictionSurface must switch roughness to ICY_ROUGHNESS under [X mu]")
				assert_approx(mat.albedo_color.b, FrictionSurface.ICY_TINT.b, 0.02, "FrictionSurface must switch albedo_color to ICY_TINT under [X mu]")
	if block != null and block.physics_material_override != null:
		assert_approx(block.physics_material_override.friction, 0.0, 0.001, "DestructibleBlock friction must drop to 0.0 when [X mu] is active")

	PhysicsLaws.toggle_strike_var("friction_mu")
	await tree.process_frame
	if strip != null and strip.physics_material_override != null:
		assert_approx(strip.physics_material_override.friction, 0.95, 0.01, "FrictionSurface friction must restore to 0.95 after clearing [X mu]")
	if block != null and block.physics_material_override != null:
		assert_approx(block.physics_material_override.friction, 0.95, 0.01, "DestructibleBlock friction must restore to 0.95 after clearing [X mu]")

	DestructibleBlock.clear_all_debris()
	ch9.queue_free()
	await tree.process_frame
	await tree.physics_frame
	PhysicsLaws.reset_to_defaults()


func _test_hud_formula_hack_section_and_layouts(tree: SceneTree) -> void:
	var hud: GameHUD = (load(GAME_HUD_SCENE_PATH) as PackedScene).instantiate() as GameHUD
	tree.root.add_child(hud)
	await tree.process_frame

	# Hidden in chapter_1
	var ch1: Node3D = (load(CHAPTER_1_SCENE_PATH) as PackedScene).instantiate() as Node3D
	tree.root.add_child(ch1)
	await tree.process_frame
	hud.bind_chapter(ch1 as ChapterController)
	await tree.process_frame

	var hack_section: Control = hud.find_child("FormulaHackSection", true, false) as Control
	assert_not_null(hack_section, "GameHUD must contain FormulaHackSection inside MarginCard")
	if hack_section != null:
		assert_false(hack_section.visible, "FormulaHackSection must be hidden in chapter_1")

	# Pressing KEY_X in chapter_1 must do nothing
	var key_x := InputEventKey.new()
	key_x.keycode = KEY_X
	key_x.pressed = true
	hud._unhandled_key_input(key_x)
	assert_false(PhysicsLaws.is_var_struck("mass_in_gravity"), "KEY_X must not toggle mass_in_gravity in chapter_1")

	ch1.queue_free()
	await tree.process_frame

	# Visible in chapter_9 if scene exists (hosted in 1280x720 SubViewport so real Viewport.push_input routes clicks cleanly)
	if ResourceLoader.exists(CHAPTER_9_SCENE_PATH):
		var sv := SubViewport.new()
		sv.size = Vector2i(1280, 720)
		sv.gui_disable_input = false
		tree.root.add_child(sv)
		var ch9: Node3D = (load(CHAPTER_9_SCENE_PATH) as PackedScene).instantiate() as Node3D
		sv.add_child(ch9)
		var sv_hud: GameHUD = (load(GAME_HUD_SCENE_PATH) as PackedScene).instantiate() as GameHUD
		sv.add_child(sv_hud)
		await tree.process_frame
		sv_hud.size = Vector2(1280.0, 720.0)
		sv_hud.bind_chapter(ch9 as ChapterController)
		sv_hud.update_responsive_layout(Vector2(1280.0, 720.0))
		await tree.process_frame
		await tree.process_frame

		var sv_hack_section: Control = sv_hud.find_child("FormulaHackSection", true, false) as Control
		if sv_hack_section != null:
			assert_true(sv_hack_section.visible, "FormulaHackSection must be visible in chapter_9")
			assert_eq(sv_hack_section.get_index(), 0, "FormulaHackSection must sit at top (index 0) of LawsContainer without scrolling")
		var btn_keys: Array[String] = ["mass_in_gravity", "gravity_uses_speed", "mass_uses_magnet", "friction_mu"]
		for hk: String in btn_keys:
			var hbtn: Button = sv_hud.find_child("HackBtn_%s" % hk, true, false) as Button
			assert_not_null(hbtn, "FormulaHackSection must contain button HackBtn_%s" % hk)
			if hbtn != null:
				assert_false(hbtn.text.is_empty(), "HackBtn_%s must have non-empty text" % hk)
				for bad: String in FORBIDDEN_GLYPHS:
					assert_false(hbtn.text.contains(bad), "HackBtn_%s text must not contain '%s'" % [hk, bad])
				await _simulate_real_mouse_click(tree, sv, hbtn)
		assert_true(PhysicsLaws.is_var_struck("mass_in_gravity"), "Clicking HackBtn_mass_in_gravity must strike mass_in_gravity")
		assert_true(PhysicsLaws.is_var_swapped("gravity_uses_speed"), "Clicking HackBtn_gravity_uses_speed must swap gravity_uses_speed")
		assert_true(PhysicsLaws.is_var_swapped("mass_uses_magnet"), "Clicking HackBtn_mass_uses_magnet must swap mass_uses_magnet")
		assert_true(PhysicsLaws.is_var_struck("friction_mu"), "Clicking HackBtn_friction_mu must strike friction_mu")

		# KEY_X toggles mass_in_gravity off in chapter_9
		sv_hud._unhandled_key_input(key_x)
		await tree.process_frame
		assert_false(PhysicsLaws.is_var_struck("mass_in_gravity"), "KEY_X in chapter_9 must toggle mass_in_gravity")

		# Check MarginCard stays inside viewport on 1280x720 and 844x390
		var margin_card: Control = sv_hud.find_child("MarginCard", true, false) as Control
		assert_not_null(margin_card, "HUD must contain MarginCard")
		if margin_card != null:
			for vp_size: Vector2 in [Vector2(1280.0, 720.0), Vector2(844.0, 390.0)]:
				sv.size = Vector2i(int(vp_size.x), int(vp_size.y))
				sv_hud.size = vp_size
				sv_hud.update_responsive_layout(vp_size)
				await tree.process_frame
				var rect: Rect2 = margin_card.get_global_rect()
				assert_true(rect.position.x >= 0.0 and rect.end.x <= vp_size.x + 1.0, "MarginCard horizontal bounds must fit %s (rect=%s)" % [str(vp_size), str(rect)])
				assert_true(rect.position.y >= 0.0 and rect.end.y <= vp_size.y + 1.0, "MarginCard vertical bounds must fit %s (rect=%s)" % [str(vp_size), str(rect)])

		sv_hud.queue_free()
		ch9.queue_free()
		sv.queue_free()
		await tree.process_frame

	# Check MarginCard in sandbox with all 9 laws + FormulaHackSection on 1280x720 and 844x390
	var sb: Node3D = (load(SANDBOX_SCENE_PATH) as PackedScene).instantiate() as Node3D
	tree.root.add_child(sb)
	await tree.process_frame
	hud.bind_chapter(sb as ChapterController)
	await tree.process_frame
	if hack_section != null:
		assert_true(hack_section.visible, "FormulaHackSection must be visible in sandbox")
	var sb_margin_card: Control = hud.find_child("MarginCard", true, false) as Control
	var laws_scroll: ScrollContainer = hud.find_child("LawsScroll", true, false) as ScrollContainer
	if sb_margin_card != null and laws_scroll != null:
		for vp_size: Vector2 in [Vector2(1280.0, 720.0), Vector2(844.0, 390.0)]:
			hud.size = vp_size
			hud.update_responsive_layout(vp_size)
			await tree.process_frame
			var rect: Rect2 = sb_margin_card.get_global_rect()
			assert_true(rect.position.x >= 0.0 and rect.end.x <= vp_size.x + 1.0, "Sandbox MarginCard X must fit %s" % str(vp_size))
			assert_true(rect.position.y >= 0.0 and rect.end.y <= vp_size.y + 1.0, "Sandbox MarginCard Y must fit %s" % str(vp_size))

	sb.queue_free()
	hud.queue_free()
	await tree.process_frame
	await tree.physics_frame
	PhysicsLaws.reset_to_defaults()


func _simulate_real_mouse_click(tree: SceneTree, vp: SubViewport, btn: Button) -> void:
	var center: Vector2 = btn.get_global_rect().get_center()
	var motion := InputEventMouseMotion.new()
	motion.position = center
	motion.global_position = center
	vp.push_input(motion)
	await tree.process_frame
	var down := InputEventMouseButton.new()
	down.button_index = MOUSE_BUTTON_LEFT
	down.button_mask = MOUSE_BUTTON_MASK_LEFT
	down.pressed = true
	down.position = center
	down.global_position = center
	vp.push_input(down)
	await tree.process_frame
	var up := InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_LEFT
	up.pressed = false
	up.position = center
	up.global_position = center
	vp.push_input(up)
	await tree.process_frame
	await tree.process_frame
