extends TestCase

const FormulaTileScript := preload("res://scripts/ui/formula_tile.gd")
const FormulaSlotScript := preload("res://scripts/ui/formula_slot.gd")
const FormulaConstructorPanelScript := preload("res://scripts/ui/formula_constructor_panel.gd")

const CHAPTER_13_SCENE_PATH: String = "res://scenes/chapters/chapter_13.tscn"
const CHAPTER_1_SCENE_PATH: String = "res://scenes/chapters/chapter_1.tscn"
const HUD_SCENE_PATH: String = "res://scenes/ui/game_hud.tscn"
const MENU_SCENE_PATH: String = "res://scenes/ui/main_menu.tscn"
const FORBIDDEN_GLYPHS: Array[String] = ["→", "←", "↑", "▾", "▸", "∝", "★", "☆", "•", "−"]


func run_tests(tree: SceneTree) -> void:
	await _test_physics_laws_constructor_engine(tree)
	await _test_workbench_drag_drop_click_and_menu(tree)
	await _test_chapter_13_scene_and_three_acts(tree)


func _test_physics_laws_constructor_engine(tree: SceneTree) -> void:
	PhysicsLaws.reset_to_defaults()
	PhysicsLaws.configure_for_chapter("chapter_1")
	assert_false(PhysicsLaws.formula_constructor_enabled, "chapter_1 must not enable formula_constructor")
	assert_false(PhysicsLaws.is_feature_enabled("formula_constructor"), "is_feature_enabled must be false in chapter_1")

	PhysicsLaws.configure_for_chapter("sandbox")
	assert_true(PhysicsLaws.formula_constructor_enabled, "sandbox must enable formula_constructor")
	assert_true(PhysicsLaws.formula_hack_enabled, "sandbox must keep formula_hack enabled too")

	PhysicsLaws.configure_for_chapter("chapter_13")
	assert_true(PhysicsLaws.formula_constructor_enabled, "chapter_13 must enable formula_constructor")
	assert_false(PhysicsLaws.is_law_active("gravity"), "chapter_13 must lock out gravity slider to prevent bypass")
	assert_true(PhysicsLaws.is_law_active("magnetic_field"), "chapter_13 must keep magnetic_field slider active")
	assert_false(PhysicsLaws.has_custom_formula_slots(), "Constructor slots must start at defaults")

	# Reject invalid slot or tile
	assert_false(PhysicsLaws.set_formula_slot("bogus_slot", "g"), "Invalid slot id must return false")
	assert_false(PhysicsLaws.set_formula_slot("gravity_lhs", "invalid_tile"), "Invalid tile id must return false")
	assert_false(PhysicsLaws.has_custom_formula_slots(), "Failed sets must leave defaults untouched")

	# Zero-G gravity equation: F_g = 0 * g -> 0.0
	assert_true(PhysicsLaws.set_formula_slot("gravity_lhs", "0"), "Must allow setting gravity_lhs to '0'")
	assert_true(PhysicsLaws.has_custom_formula_slots(), "has_custom_formula_slots() must become true")
	assert_approx(PhysicsLaws.get_effective_hero_gravity_scale(4.0), 0.0, 0.001, "F_g = 0 * g must produce 0.0 gravity_scale")

	# Magnetic gravity equation: F_g = m * B at B = -0.5 -> -0.5
	PhysicsLaws.reset_formula_slots()
	PhysicsLaws.magnetic_field = -0.5
	PhysicsLaws.set_formula_slot("gravity_rhs", "B")
	assert_approx(PhysicsLaws.get_effective_hero_gravity_scale(0.0), -0.5, 0.01, "F_g = m * B at B=-0.5 must produce -0.5 gravity_scale")

	# Speed-coupled gravity equation: F_g = v * g at v = 4.0, m = 2.0 -> 2.0
	PhysicsLaws.reset_formula_slots()
	PhysicsLaws.set_formula_slot("gravity_lhs", "v")
	assert_approx(PhysicsLaws.get_effective_hero_gravity_scale(4.0), 2.0, 0.01, "F_g = v * g at v=4, m=2 must produce 2.0 gravity_scale")

	# Bounce substitution: e = g (9.8 / 10 -> 0.98) and e = 0 -> 0.0
	PhysicsLaws.set_formula_slot("bounce_src", "g")
	assert_approx(PhysicsLaws.get_effective_elasticity(), 0.98, 0.01, "e = g under g=9.8 must clamp to 0.98")
	var eraser_rb := RigidBody3D.new()
	eraser_rb.linear_velocity = Vector3(0.0, -4.0, 0.0)
	var eraser := BouncyEraser.new()
	tree.root.add_child(eraser_rb)
	tree.root.add_child(eraser)
	var bounce_vy: float = eraser.trigger_bounce(eraser_rb, -4.0)
	assert_gt(bounce_vy, 12.0, "BouncyEraser with e = g must boost HeroBall above 12.0 m/s")
	eraser_rb.queue_free()
	eraser.queue_free()
	await tree.process_frame

	PhysicsLaws.set_formula_slot("bounce_src", "0")
	assert_approx(PhysicsLaws.get_effective_elasticity(), 0.0, 0.001, "e = 0 must zero effective elasticity")

	# Impulse substitution: p = g * v and p = 0 * v + hero_mass readout check
	PhysicsLaws.set_formula_slot("impulse_lhs", "g")
	assert_approx(PhysicsLaws.compute_impact_impulse(2.0, 3.0), 29.4, 0.05, "p = g * v at g=9.8, v=3 must yield 29.4 >= 22.0")
	var hm_readout: Dictionary = PhysicsLaws.get_formula_readout("hero_mass", 4.0)
	assert_true(str(hm_readout.get("formula", "")).contains("g · v"), "hero_mass readout must reflect impulse_lhs='g'")
	PhysicsLaws.set_formula_slot("impulse_lhs", "0")
	assert_approx(PhysicsLaws.compute_impact_impulse(2.0, 6.0), 0.0, 0.001, "p = 0 * v must yield 0.0 impact impulse")

	PhysicsLaws.reset_formula_slots()
	assert_false(PhysicsLaws.has_custom_formula_slots(), "reset_formula_slots() must restore all defaults")
	assert_eq(PhysicsLaws.get_formula_slot("gravity_lhs"), "m", "Default gravity_lhs must be 'm'")
	assert_eq(PhysicsLaws.get_formula_slot("gravity_rhs"), "g", "Default gravity_rhs must be 'g'")
	assert_eq(PhysicsLaws.get_formula_slot("impulse_lhs"), "m", "Default impulse_lhs must be 'm'")
	assert_eq(PhysicsLaws.get_formula_slot("bounce_src"), "e", "Default bounce_src must be 'e'")

	PhysicsLaws.reset_to_defaults()
	await tree.process_frame


func _test_workbench_drag_drop_click_and_menu(tree: SceneTree) -> void:
	var sv := SubViewport.new()
	sv.size = Vector2i(1280, 720)
	sv.gui_disable_input = false
	tree.root.add_child(sv)

	var ch13: ChapterController = (load(CHAPTER_13_SCENE_PATH) as PackedScene).instantiate() as ChapterController
	var hud: GameHUD = (load(HUD_SCENE_PATH) as PackedScene).instantiate() as GameHUD
	sv.add_child(ch13)
	sv.add_child(hud)
	await tree.process_frame
	hud.size = Vector2(1280.0, 720.0)
	hud.bind_chapter(ch13)
	hud.update_responsive_layout(Vector2(1280.0, 720.0))
	await tree.process_frame
	await tree.process_frame

	assert_true(hud.has_formula_constructor(), "HUD must enable FormulaConstructorPanel in chapter_13")
	var panel: FormulaConstructorPanelScript = hud.get_formula_constructor_panel() as FormulaConstructorPanelScript
	assert_not_null(panel, "HUD must provide get_formula_constructor_panel()")
	if panel != null:
		assert_true(panel.visible, "FormulaConstructorPanel must be visible in chapter_13")
		var tile_g: FormulaTileScript = panel.get_tile_button("g")
		var tile_0: FormulaTileScript = panel.get_tile_button("0")
		var slot_e: FormulaSlotScript = panel.get_slot_button("bounce_src")
		var slot_gl: FormulaSlotScript = panel.get_slot_button("gravity_lhs")
		var reset_btn: Button = panel.get_reset_button()
		assert_not_null(tile_g, "Tray must expose Tile_g")
		assert_not_null(tile_0, "Tray must expose Tile_0")
		assert_not_null(slot_e, "Workbench must expose Slot_bounce_src")
		assert_not_null(slot_gl, "Workbench must expose Slot_gravity_lhs")
		assert_not_null(reset_btn, "Workbench must expose ResetConstructorButton")

		if tile_g != null and slot_e != null and tile_0 != null and slot_gl != null and reset_btn != null:
			# Native Godot drag-and-drop protocol: _get_drag_data -> _can_drop_data -> _drop_data
			var drag_data: Variant = tile_g._get_drag_data(Vector2(10.0, 10.0))
			assert_true(drag_data is Dictionary, "FormulaTile._get_drag_data() must return Dictionary")
			assert_true(slot_e._can_drop_data(Vector2(10.0, 10.0), drag_data), "FormulaSlot._can_drop_data() must accept formula_tile payload")
			assert_false(slot_e._can_drop_data(Vector2(10.0, 10.0), {"type": "invalid"}), "FormulaSlot must reject non-tile payloads")
			slot_e._drop_data(Vector2(10.0, 10.0), drag_data)
			await tree.process_frame
			assert_eq(PhysicsLaws.get_formula_slot("bounce_src"), "g", "Dropping Tile_g into bounce_src must set PhysicsLaws slot to 'g'")
			assert_eq(slot_e.text, "[g]", "Dropped bounce_src slot text must update to '[g]'")

			# Click-to-place: select Tile_0 then click Slot_gravity_lhs
			tile_0.emit_signal("pressed")
			await tree.process_frame
			assert_eq(panel.get_selected_tile_id(), "0", "Clicking Tile_0 must select '0'")
			slot_gl.emit_signal("pressed")
			await tree.process_frame
			assert_eq(PhysicsLaws.get_formula_slot("gravity_lhs"), "0", "Click-to-place must assign '0' to gravity_lhs")
			assert_eq(slot_gl.text, "[0]", "Slot_gravity_lhs text must show '[0]'")

			# Keyboard [C] and Reset button must restore defaults and clear tile selection
			tile_g.emit_signal("pressed")
			await tree.process_frame
			var key_c := InputEventKey.new()
			key_c.keycode = KEY_NONE
			key_c.physical_keycode = KEY_C
			key_c.pressed = true
			hud._unhandled_key_input(key_c)
			await tree.process_frame
			assert_false(PhysicsLaws.has_custom_formula_slots(), "Pressing KEY_C must reset constructor slots")
			assert_eq(slot_e.text, "[e]", "Slot_bounce_src must reset text to '[e]'")
			assert_eq(panel.get_selected_tile_id(), "", "KEY_C must clear selected tile highlight")

			tile_g.emit_signal("pressed")
			slot_e.emit_signal("pressed")
			await tree.process_frame
			assert_true(PhysicsLaws.has_custom_formula_slots(), "Custom slot should be active before Reset button test")
			reset_btn.emit_signal("pressed")
			await tree.process_frame
			assert_false(PhysicsLaws.has_custom_formula_slots(), "ResetConstructorButton must restore default slots")

	# Verify panel hides automatically when switching to chapter_1
	var ch1: ChapterController = (load(CHAPTER_1_SCENE_PATH) as PackedScene).instantiate() as ChapterController
	sv.add_child(ch1)
	hud.bind_chapter(ch1)
	await tree.process_frame
	assert_false(hud.has_formula_constructor(), "chapter_1 must not expose formula constructor in HUD")
	if panel != null:
		assert_false(panel.visible, "FormulaConstructorPanel must hide when switching to chapter_1")

	hud.queue_free()
	ch13.queue_free()
	ch1.queue_free()
	sv.queue_free()
	await tree.process_frame

	# Verify MainMenu AlchemyButton RU/EN & signal
	var menu: MainMenuUI = (load(MENU_SCENE_PATH) as PackedScene).instantiate() as MainMenuUI
	tree.root.add_child(menu)
	await tree.process_frame
	var alch_btn: Button = menu.find_child("AlchemyButton", true, false) as Button
	assert_not_null(alch_btn, "MainMenu must contain AlchemyButton")
	if alch_btn != null:
		assert_true(alch_btn.visible, "AlchemyButton must be visible in PrologueRow")
		for bad: String in FORBIDDEN_GLYPHS:
			assert_false(alch_btn.text.contains(bad), "RU AlchemyButton must have no tofu glyphs")
		var picked := {"id": ""}
		menu.chapter_selected.connect(func(cid: String) -> void:
			picked["id"] = cid
		)
		alch_btn.emit_signal("pressed")
		assert_eq(str(picked["id"]), "chapter_13", "AlchemyButton must emit chapter_selected('chapter_13')")

		Localization.set_language("en")
		await tree.process_frame
		assert_true(alch_btn.text.contains("Alchemy"), "AlchemyButton must localize to EN ('Alchemy')")
		for bad: String in FORBIDDEN_GLYPHS:
			assert_false(alch_btn.text.contains(bad), "EN AlchemyButton must have no tofu glyphs")
		Localization.set_language("ru")
		await tree.process_frame

	menu.queue_free()
	await tree.process_frame
	PhysicsLaws.reset_to_defaults()


func _test_chapter_13_scene_and_three_acts(tree: SceneTree) -> void:
	assert_true(ResourceLoader.exists(CHAPTER_13_SCENE_PATH), "chapter_13.tscn must exist")
	var packed: PackedScene = load(CHAPTER_13_SCENE_PATH) as PackedScene
	assert_not_null(packed, "chapter_13.tscn must load as PackedScene")
	if packed == null:
		return

	var chapter: ChapterController = packed.instantiate() as ChapterController
	tree.root.add_child(chapter)
	await tree.process_frame
	await tree.physics_frame

	assert_eq(chapter.chapter_id, "chapter_13", "Chapter 13 chapter_id must be 'chapter_13'")
	assert_true(PhysicsLaws.is_feature_enabled("formula_constructor"), "chapter_13 must enable 'formula_constructor'")

	# Zero untextured meshes across entire chapter 13
	for mi: MeshInstance3D in _collect_meshes(chapter):
		var mat: Material = mi.get_active_material(0)
		assert_true(
			mat is StandardMaterial3D and (mat as StandardMaterial3D).albedo_texture != null,
			"Chapter 13 mesh '%s' must use textured StandardMaterial3D" % mi.name
		)

	# Font glyph safety on chapter 13 notes/hints + constructor localization keys
	for i: int in range(chapter.margin_notes.size()):
		for bad: String in FORBIDDEN_GLYPHS:
			assert_false(chapter.margin_notes[i].contains(bad), "Chapter 13 margin note must have no tofu glyph")
	for i: int in range(chapter.hints.size()):
		for bad: String in FORBIDDEN_GLYPHS:
			assert_false(chapter.hints[i].contains(bad), "Chapter 13 hint must have no tofu glyph")
	for lang: String in ["ru", "en"]:
		Localization.set_language(lang)
		for key: String in ["menu.alchemy", "chapter_13.title", "chapter_13.note_0", "chapter_13.note_1", "chapter_13.note_2", "constructor.title", "constructor.reset", "constructor.hint"]:
			var val: String = Localization.tr_key(key, "")
			assert_false(val.is_empty(), "Missing '%s' localization in %s" % [key, lang])
			for bad: String in FORBIDDEN_GLYPHS:
				assert_false(val.contains(bad), "Localization '%s' (%s) must have no tofu glyph" % [key, lang])
	Localization.set_language("ru")

	var hero: HeroBall = chapter.get_hero()
	var eraser: BouncyEraser = chapter.find_child("BouncyEraser1", true, false) as BouncyEraser
	var crate_bottom: DestructibleBlock = chapter.find_child("ArmoredCrateBottom", true, false) as DestructibleBlock
	var goal: GoalFlag = chapter.get_goal()
	assert_not_null(hero, "chapter_13 must contain HeroBall")
	assert_not_null(eraser, "chapter_13 must contain BouncyEraser1")
	assert_not_null(crate_bottom, "chapter_13 must contain ArmoredCrateBottom")
	assert_not_null(goal, "chapter_13 must contain GoalFlag")

	if hero != null and eraser != null and crate_bottom != null and goal != null:
		# Act 1: BouncyEraser1 under e = g boosts hero > 12 m/s toward UpperDeck
		PhysicsLaws.set_formula_slot("bounce_src", "g")
		var vy_boost: float = eraser.trigger_bounce(hero, -4.0)
		assert_gt(vy_boost, 12.0, "Act 1 BouncyEraser1 with e=g must launch HeroBall > 12 m/s")

		# Act 2: Zero-G formula F_g = 0 * g must drive HeroBall gravity_scale to 0.0
		PhysicsLaws.set_formula_slot("gravity_lhs", "0")
		for _step: int in range(3):
			await tree.physics_frame
		assert_approx(hero.gravity_scale, 0.0, 0.001, "Act 2 F_g = 0 * g must zero HeroBall.gravity_scale")
		PhysicsLaws.reset_formula_slots()

		# Act 3: ArmoredCrateBottom (threshold 22.0) resists default mass (2.0 kg), shatters under p = g * v
		assert_approx(crate_bottom.break_impulse_threshold, 22.0, 0.05, "ArmoredCrateBottom must require 22.0 N*s impulse")
		var shattered := {"flag": false}
		if is_instance_valid(crate_bottom):
			crate_bottom.shattered.connect(func(_pos: Vector3, _imp: float) -> void:
				shattered["flag"] = true
			)
		hero.set_checkpoint(Vector3(5.8, 5.9, 0.0))
		hero.global_position = Vector3(10.15, 6.0, 0.0)
		hero.linear_velocity = Vector3(5.8, 0.0, 0.0)
		hero.previous_linear_velocity = Vector3(5.8, 0.0, 0.0)
		hero.sleeping = false
		for _step: int in range(12):
			await tree.physics_frame
		assert_true(is_instance_valid(crate_bottom) and not crate_bottom.is_queued_for_deletion(), "Default m=2.0 must NOT break ArmoredCrateBottom")

		PhysicsLaws.set_formula_slot("impulse_lhs", "g")
		hero.global_position = Vector3(10.15, 6.0, 0.0)
		hero.linear_velocity = Vector3(5.8, 0.0, 0.0)
		hero.previous_linear_velocity = Vector3(5.8, 0.0, 0.0)
		hero.sleeping = false
		for _step: int in range(18):
			await tree.physics_frame
			if bool(shattered["flag"]):
				break
		assert_true(bool(shattered["flag"]), "Act 3 p = g * v impact must shatter ArmoredCrateBottom at 2.0 kg hero mass")

		# Complete chapter at GoalFlag
		var completed := {"flag": false}
		chapter.chapter_completed.connect(func(_id: String, _t: float, _s: int) -> void:
			completed["flag"] = true
		)
		hero.global_position = goal.global_position + Vector3(0.0, 0.3, 0.0)
		for _step: int in range(12):
			await tree.physics_frame
			if bool(completed["flag"]):
				break
		assert_true(bool(completed["flag"]), "HeroBall reaching GoalFlag must complete chapter_13")

	chapter.queue_free()
	await tree.process_frame
	await tree.physics_frame
	PhysicsLaws.reset_to_defaults()


func _collect_meshes(root: Node) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	if root == null or not is_instance_valid(root):
		return out
	if root is MeshInstance3D:
		out.append(root as MeshInstance3D)
	for child: Node in root.get_children():
		out.append_array(_collect_meshes(child))
	return out

