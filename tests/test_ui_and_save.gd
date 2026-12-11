extends TestCase

const SAVE_MANAGER_SCRIPT_PATH: String = "res://scripts/core/save_manager.gd"
const TEXTBOOK_THEME_SCRIPT_PATH: String = "res://scripts/ui/textbook_theme.gd"
const MAIN_MENU_SCENE_PATH: String = "res://scenes/ui/main_menu.tscn"
const MAIN_MENU_SCRIPT_PATH: String = "res://scripts/ui/main_menu.gd"
const GAME_HUD_SCENE_PATH: String = "res://scenes/ui/game_hud.tscn"
const GAME_HUD_SCRIPT_PATH: String = "res://scripts/ui/game_hud.gd"
const VECTOR_OVERLAY_SCRIPT_PATH: String = "res://scripts/ui/force_vector_overlay.gd"
const RESULTS_MODAL_SCENE_PATH: String = "res://scenes/ui/results_modal.tscn"
const RESULTS_MODAL_SCRIPT_PATH: String = "res://scripts/ui/results_modal.gd"
const GAME_MANAGER_SCRIPT_PATH: String = "res://scripts/core/game_manager.gd"
const MAIN_SCENE_PATH: String = "res://scenes/main.tscn"
const TEST_SAVE_PATH: String = "user://test_save_data.json"


func run_tests(tree: SceneTree) -> void:
	await _test_save_manager(tree)
	await _test_game_hud_laws_and_sandbox(tree)
	await _test_game_hud_law_hotkeys(tree)
	await _test_game_hud_responsive_touch(tree)
	await _test_force_vector_overlay(tree)
	await _test_main_game_manager_flow(tree)


func _test_save_manager(tree: SceneTree) -> void:
	assert_true(ResourceLoader.exists(SAVE_MANAGER_SCRIPT_PATH), "SaveManager script must exist")
	var save_mgr: Node = tree.root.get_node_or_null("SaveManager")
	assert_not_null(save_mgr, "SaveManager autoload must be registered in project.godot")
	if save_mgr == null:
		return

	var original_path: String = str(save_mgr.get("save_path"))
	_remove_file_if_exists(TEST_SAVE_PATH)

	save_mgr.set("save_path", TEST_SAVE_PATH)
	if save_mgr.has_method("reset_progress"):
		save_mgr.call("reset_progress")

	assert_false(bool(save_mgr.call("is_chapter_completed", "chapter_1")), "Fresh SaveManager must report chapter_1 not completed")

	# Best time & stars preservation rules
	save_mgr.call("record_chapter_result", "chapter_1", 18.5, 3)
	assert_true(bool(save_mgr.call("is_chapter_completed", "chapter_1")), "chapter_1 must be completed after record_chapter_result")
	var prog1: Dictionary = save_mgr.call("get_chapter_progress", "chapter_1")
	assert_approx(float(prog1.get("best_time", 0.0)), 18.5, 0.001, "best_time must be 18.5 after first clear")
	assert_eq(int(prog1.get("stars", 0)), 3, "stars must be 3 after first clear")

	# Slower / lower-star run preserves 18.5 & 3
	save_mgr.call("record_chapter_result", "chapter_1", 40.0, 2)
	var prog2: Dictionary = save_mgr.call("get_chapter_progress", "chapter_1")
	assert_approx(float(prog2.get("best_time", 0.0)), 18.5, 0.001, "Slower run must preserve best_time == 18.5")
	assert_eq(int(prog2.get("stars", 0)), 3, "Lower-star run must preserve best stars == 3")

	# Faster run updates best_time
	save_mgr.call("record_chapter_result", "chapter_1", 12.2, 3)
	var prog3: Dictionary = save_mgr.call("get_chapter_progress", "chapter_1")
	assert_approx(float(prog3.get("best_time", 0.0)), 12.2, 0.001, "Faster run must update best_time == 12.2")

	# Settings persistence
	save_mgr.call("set_setting", "muted", true)
	save_mgr.call("set_setting", "master_volume", 0.42)
	save_mgr.call("set_setting", "show_vectors", false)
	save_mgr.call("set_setting", "touch_mode", "on")

	var saved_ok: bool = bool(save_mgr.call("save_to_disk"))
	assert_true(saved_ok, "save_to_disk() must return true")

	# Clear in-memory state, then reload from disk
	save_mgr.call("reset_progress")
	assert_false(bool(save_mgr.call("is_chapter_completed", "chapter_1")), "reset_progress() must clear in-memory chapter progress")

	var loaded_ok: bool = bool(save_mgr.call("load_from_disk"))
	assert_true(loaded_ok, "load_from_disk() must return true for saved file")
	assert_true(bool(save_mgr.call("is_chapter_completed", "chapter_1")), "load_from_disk() must restore chapter_1 completion")

	var reloaded_prog: Dictionary = save_mgr.call("get_chapter_progress", "chapter_1")
	assert_approx(float(reloaded_prog.get("best_time", 0.0)), 12.2, 0.001, "Reloaded best_time must be 12.2")
	assert_eq(int(reloaded_prog.get("stars", 0)), 3, "Reloaded stars must be 3")

	assert_eq(bool(save_mgr.call("get_setting", "muted", false)), true, "Reloaded muted setting must be true")
	assert_approx(float(save_mgr.call("get_setting", "master_volume", 1.0)), 0.42, 0.001, "Reloaded master_volume must be 0.42")
	assert_eq(bool(save_mgr.call("get_setting", "show_vectors", true)), false, "Reloaded show_vectors must be false")
	assert_eq(str(save_mgr.call("get_setting", "touch_mode", "auto")), "on", "Reloaded touch_mode must be 'on'")

	# Clean up test file and restore original SaveManager path
	_remove_file_if_exists(TEST_SAVE_PATH)
	save_mgr.set("save_path", original_path)
	save_mgr.call("reset_progress")
	save_mgr.call("load_from_disk")


func _test_game_hud_laws_and_sandbox(tree: SceneTree) -> void:
	assert_true(ResourceLoader.exists(TEXTBOOK_THEME_SCRIPT_PATH), "TextbookTheme script must exist")
	assert_true(ResourceLoader.exists(GAME_HUD_SCENE_PATH), "game_hud.tscn must exist")
	assert_true(ResourceLoader.exists(GAME_HUD_SCRIPT_PATH), "game_hud.gd must exist")
	if not ResourceLoader.exists(GAME_HUD_SCENE_PATH):
		return

	var packed_hud: PackedScene = load(GAME_HUD_SCENE_PATH) as PackedScene
	assert_not_null(packed_hud, "game_hud.tscn must load as PackedScene")
	if packed_hud == null:
		return

	var hud: Control = packed_hud.instantiate() as Control
	assert_not_null(hud, "game_hud.tscn must instantiate as Control")
	if hud == null:
		return

	tree.root.add_child(hud)
	await tree.process_frame

	# Bind to chapter_1: only gravity & elasticity visible, sandbox bar hidden
	var ch1_packed: PackedScene = load("res://scenes/chapters/chapter_1.tscn") as PackedScene
	var ch1: Node3D = ch1_packed.instantiate() as Node3D
	tree.root.add_child(ch1)
	await tree.process_frame

	hud.call("bind_chapter", ch1)
	await tree.process_frame

	var row_g: Control = hud.call("get_law_row", "gravity") as Control
	var row_e: Control = hud.call("get_law_row", "elasticity") as Control
	var row_mu: Control = hud.call("get_law_row", "friction") as Control
	var row_m: Control = hud.call("get_law_row", "hero_mass") as Control
	var row_b: Control = hud.call("get_law_row", "magnetic_field") as Control
	assert_not_null(row_g, "HUD must provide row for gravity")
	assert_not_null(row_e, "HUD must provide row for elasticity")
	assert_not_null(row_mu, "HUD must provide row for friction")
	assert_not_null(row_m, "HUD must provide row for hero_mass")
	assert_not_null(row_b, "HUD must provide row for magnetic_field")

	if row_g != null:
		assert_true(row_g.visible, "gravity row must be visible in chapter_1")
	if row_e != null:
		assert_true(row_e.visible, "elasticity row must be visible in chapter_1")
	if row_mu != null:
		assert_false(row_mu.visible, "friction row must be hidden in chapter_1")
	if row_m != null:
		assert_false(row_m.visible, "hero_mass row must be hidden in chapter_1")
	if row_b != null:
		assert_false(row_b.visible, "magnetic_field row must be hidden in chapter_1")

	var sandbox_bar: Control = hud.call("get_sandbox_bar") as Control
	assert_not_null(sandbox_bar, "HUD must provide get_sandbox_bar()")
	if sandbox_bar != null:
		assert_false(sandbox_bar.visible, "Sandbox toolbar must be hidden in chapter_1")

	# Changing gravity slider updates PhysicsLaws and formula readout text
	var g_slider: HSlider = _find_first_slider(row_g)
	var g_formula_label: Label = _find_formula_label(row_g)
	assert_not_null(g_slider, "gravity row must contain an HSlider")
	assert_not_null(g_formula_label, "gravity row must contain a formula Label")
	if g_slider != null and g_formula_label != null:
		var before_text: String = g_formula_label.text
		g_slider.value = -10.0
		await tree.process_frame
		assert_approx(PhysicsLaws.gravity, -10.0, 0.05, "Changing gravity HUD slider must update PhysicsLaws.gravity")
		assert_true(g_formula_label.text != before_text, "Formula readout label must update when gravity slider changes")
		assert_true(g_formula_label.text.contains("-10.0"), "Formula readout must display '-10.0' after slider update")

	ch1.queue_free()
	await tree.process_frame

	# Bind to SandboxController: all 5 laws visible + sandbox bar with 7 catalog buttons, pause, clear, counter
	var sb_packed: PackedScene = load("res://scenes/chapters/sandbox.tscn") as PackedScene
	var sb: Node3D = sb_packed.instantiate() as Node3D
	tree.root.add_child(sb)
	await tree.process_frame

	hud.call("bind_chapter", sb)
	await tree.process_frame

	for law_name: String in ["gravity", "elasticity", "friction", "hero_mass", "magnetic_field"]:
		var row: Control = hud.call("get_law_row", law_name) as Control
		assert_not_null(row, "Sandbox HUD must have row for '%s'" % law_name)
		if row != null:
			assert_true(row.visible, "Law row '%s' must be visible in Sandbox" % law_name)

	if sandbox_bar != null:
		assert_true(sandbox_bar.visible, "Sandbox toolbar must be visible when bound to SandboxController")
		var catalog_buttons: Array[Button] = _collect_buttons_with_prefix(sandbox_bar, "CatalogBtn_")
		assert_eq(catalog_buttons.size(), 7, "Sandbox toolbar must contain 7 catalog buttons")
		assert_not_null(sandbox_bar.find_child("PauseButton", true, false), "Sandbox toolbar must contain PauseButton")
		assert_not_null(sandbox_bar.find_child("ClearButton", true, false), "Sandbox toolbar must contain ClearButton")
		assert_not_null(sandbox_bar.find_child("CounterLabel", true, false), "Sandbox toolbar must contain CounterLabel")

	DestructibleBlock.clear_all_debris()
	sb.queue_free()
	hud.queue_free()
	await tree.process_frame
	await tree.physics_frame
	PhysicsLaws.reset_to_defaults()


func _test_game_hud_law_hotkeys(tree: SceneTree) -> void:
	var packed_hud: PackedScene = load(GAME_HUD_SCENE_PATH) as PackedScene
	var hud: Control = packed_hud.instantiate() as Control
	tree.root.add_child(hud)
	await tree.process_frame

	var ch1_packed: PackedScene = load("res://scenes/chapters/chapter_1.tscn") as PackedScene
	var ch1: Node3D = ch1_packed.instantiate() as Node3D
	tree.root.add_child(ch1)
	await tree.process_frame

	hud.call("bind_chapter", ch1)
	await tree.process_frame

	# Check law row titles include [1]..[5] hotkey labels
	var row_g: Control = hud.call("get_law_row", "gravity") as Control
	var title_g: Label = row_g.find_child("TitleLabel", true, false) as Label if row_g != null else null
	assert_not_null(title_g, "gravity row must have TitleLabel")
	if title_g != null:
		assert_true(title_g.text.begins_with("[1]"), "gravity TitleLabel must start with [1], got '%s'" % title_g.text)

	# KEY_1 toggles gravity between 9.8 and -10.0 in chapter_1
	var ev_1 := InputEventKey.new()
	ev_1.keycode = KEY_1
	ev_1.pressed = true
	ev_1.echo = false
	hud.call("_unhandled_key_input", ev_1)
	await tree.process_frame
	assert_approx(PhysicsLaws.gravity, -10.0, 0.05, "KEY_1 in chapter_1 must toggle gravity from 9.8 to -10.0")

	hud.call("_unhandled_key_input", ev_1)
	await tree.process_frame
	assert_approx(PhysicsLaws.gravity, 9.8, 0.05, "Second KEY_1 in chapter_1 must toggle gravity back to 9.8")

	# KEY_3 (friction) is inactive in chapter_1 and must be ignored
	var prev_friction: float = PhysicsLaws.friction
	var ev_3 := InputEventKey.new()
	ev_3.keycode = KEY_3
	ev_3.pressed = true
	ev_3.echo = false
	hud.call("_unhandled_key_input", ev_3)
	await tree.process_frame
	assert_approx(PhysicsLaws.friction, prev_friction, 0.01, "KEY_3 must be ignored in chapter_1 where friction is inactive")

	ch1.queue_free()
	await tree.process_frame

	# In Sandbox, all hotkeys [1]..[5] are active
	var sb_packed: PackedScene = load("res://scenes/chapters/sandbox.tscn") as PackedScene
	var sb: Node3D = sb_packed.instantiate() as Node3D
	tree.root.add_child(sb)
	await tree.process_frame
	hud.call("bind_chapter", sb)
	await tree.process_frame

	var ev_2 := InputEventKey.new()
	ev_2.keycode = KEY_2
	ev_2.pressed = true
	hud.call("_unhandled_key_input", ev_2)
	await tree.process_frame
	assert_approx(PhysicsLaws.elasticity, 0.90, 0.02, "KEY_2 in sandbox must toggle elasticity from 0.35 to 0.90")

	hud.call("_unhandled_key_input", ev_3)
	await tree.process_frame
	assert_approx(PhysicsLaws.friction, 0.05, 0.02, "KEY_3 in sandbox must toggle friction from 0.55 to 0.05")

	var ev_4 := InputEventKey.new()
	ev_4.keycode = KEY_4
	ev_4.pressed = true
	hud.call("_unhandled_key_input", ev_4)
	await tree.process_frame
	assert_approx(PhysicsLaws.hero_mass, 9.0, 0.05, "KEY_4 in sandbox must toggle hero_mass from 2.0 to 9.0")

	var ev_5 := InputEventKey.new()
	ev_5.keycode = KEY_5
	ev_5.pressed = true
	hud.call("_unhandled_key_input", ev_5)
	await tree.process_frame
	assert_approx(PhysicsLaws.magnetic_field, 1.0, 0.05, "KEY_5 in sandbox must cycle magnetic_field from 0.0 to 1.0")
	hud.call("_unhandled_key_input", ev_5)
	await tree.process_frame
	assert_approx(PhysicsLaws.magnetic_field, -1.0, 0.05, "Second KEY_5 must cycle magnetic_field from 1.0 to -1.0")
	hud.call("_unhandled_key_input", ev_5)
	await tree.process_frame
	assert_approx(PhysicsLaws.magnetic_field, 0.0, 0.05, "Third KEY_5 must cycle magnetic_field from -1.0 to 0.0")

	DestructibleBlock.clear_all_debris()
	sb.queue_free()
	hud.queue_free()
	await tree.process_frame
	await tree.physics_frame
	PhysicsLaws.reset_to_defaults()


func _test_game_hud_responsive_touch(tree: SceneTree) -> void:
	if not ResourceLoader.exists(GAME_HUD_SCENE_PATH):
		return
	var save_mgr: Node = tree.root.get_node_or_null("SaveManager")
	if save_mgr == null:
		return

	var original_path: String = str(save_mgr.get("save_path"))
	save_mgr.set("save_path", TEST_SAVE_PATH)

	var packed_hud: PackedScene = load(GAME_HUD_SCENE_PATH) as PackedScene
	var hud: Control = packed_hud.instantiate() as Control
	tree.root.add_child(hud)
	await tree.process_frame

	var touch_controls: Control = hud.call("get_touch_controls") as Control
	assert_not_null(touch_controls, "HUD must provide get_touch_controls()")

	if touch_controls != null:
		# Mobile viewport width (< 920) with auto -> visible
		save_mgr.call("set_setting", "touch_mode", "auto")
		hud.call("update_responsive_layout", Vector2(844.0, 390.0))
		assert_true(touch_controls.visible, "TouchControls must be visible on narrow viewport (< 920) in auto mode")

		# Desktop viewport width (1280) with touch_mode == "on" -> visible
		save_mgr.call("set_setting", "touch_mode", "on")
		hud.call("update_responsive_layout", Vector2(1280.0, 720.0))
		assert_true(touch_controls.visible, "TouchControls must be visible when touch_mode == 'on' even at 1280px")

		# Desktop viewport width (1280) with touch_mode == "off" -> hidden
		save_mgr.call("set_setting", "touch_mode", "off")
		hud.call("update_responsive_layout", Vector2(1280.0, 720.0))
		assert_false(touch_controls.visible, "TouchControls must be hidden when touch_mode == 'off' on desktop (1280px)")

	hud.queue_free()
	await tree.process_frame
	_remove_file_if_exists(TEST_SAVE_PATH)
	save_mgr.set("save_path", original_path)
	save_mgr.call("reset_progress")
	save_mgr.call("load_from_disk")


func _test_force_vector_overlay(tree: SceneTree) -> void:
	assert_true(ResourceLoader.exists(VECTOR_OVERLAY_SCRIPT_PATH), "ForceVectorOverlay script must exist")
	if not ResourceLoader.exists(VECTOR_OVERLAY_SCRIPT_PATH):
		return

	var overlay_script: GDScript = load(VECTOR_OVERLAY_SCRIPT_PATH) as GDScript
	assert_not_null(overlay_script, "force_vector_overlay.gd must load as GDScript")
	if overlay_script == null:
		return

	var ch1_packed: PackedScene = load("res://scenes/chapters/chapter_1.tscn") as PackedScene
	var ch1: Node3D = ch1_packed.instantiate() as Node3D
	tree.root.add_child(ch1)
	await tree.process_frame

	var overlay: Control = overlay_script.new() as Control
	assert_not_null(overlay, "ForceVectorOverlay must instantiate as Control")
	tree.root.add_child(overlay)
	await tree.process_frame

	overlay.call("bind_chapter", ch1)

	overlay.call("set_vectors_enabled", false)
	assert_false(overlay.visible, "set_vectors_enabled(false) must hide ForceVectorOverlay")
	assert_false(bool(overlay.call("is_vectors_enabled")), "is_vectors_enabled() must return false")

	overlay.call("set_vectors_enabled", true)
	assert_true(overlay.visible, "set_vectors_enabled(true) must show ForceVectorOverlay")
	assert_true(bool(overlay.call("is_vectors_enabled")), "is_vectors_enabled() must return true")

	# Normal gravity -> gravity force Y < 0
	PhysicsLaws.gravity = 9.8
	var vecs_down: Array = overlay.call("compute_active_vectors")
	var fg_down: Dictionary = _find_vector_by_id(vecs_down, "Fg")
	assert_false(fg_down.is_empty(), "compute_active_vectors() must include 'Fg' vector")
	if not fg_down.is_empty():
		var force_down: Vector3 = fg_down.get("force_world", Vector3.ZERO)
		assert_lt(force_down.y, 0.0, "Positive gravity must produce downward Fg (force_world.y < 0)")

	# Negative gravity -> gravity force Y > 0
	PhysicsLaws.gravity = -12.0
	var vecs_up: Array = overlay.call("compute_active_vectors")
	var fg_up: Dictionary = _find_vector_by_id(vecs_up, "Fg")
	assert_false(fg_up.is_empty(), "compute_active_vectors() must include 'Fg' vector under negative gravity")
	if not fg_up.is_empty():
		var force_up: Vector3 = fg_up.get("force_world", Vector3.ZERO)
		assert_gt(force_up.y, 0.0, "Negative gravity (g < 0) must flip Fg upward (force_world.y > 0)")

	overlay.queue_free()
	ch1.queue_free()
	await tree.process_frame
	await tree.physics_frame
	PhysicsLaws.reset_to_defaults()


func _test_main_game_manager_flow(tree: SceneTree) -> void:
	assert_true(ResourceLoader.exists(MAIN_MENU_SCENE_PATH), "main_menu.tscn must exist")
	assert_true(ResourceLoader.exists(MAIN_MENU_SCRIPT_PATH), "main_menu.gd must exist")
	assert_true(ResourceLoader.exists(RESULTS_MODAL_SCENE_PATH), "results_modal.tscn must exist")
	assert_true(ResourceLoader.exists(RESULTS_MODAL_SCRIPT_PATH), "results_modal.gd must exist")
	assert_true(ResourceLoader.exists(GAME_MANAGER_SCRIPT_PATH), "game_manager.gd must exist")
	assert_true(ResourceLoader.exists(MAIN_SCENE_PATH), "main.tscn must exist")

	var main_packed: PackedScene = load(MAIN_SCENE_PATH) as PackedScene
	assert_not_null(main_packed, "main.tscn must load as PackedScene")
	if main_packed == null:
		return

	var save_mgr: Node = tree.root.get_node_or_null("SaveManager")
	var original_path: String = ""
	if save_mgr != null:
		original_path = str(save_mgr.get("save_path"))
		_remove_file_if_exists(TEST_SAVE_PATH)
		save_mgr.set("save_path", TEST_SAVE_PATH)
		save_mgr.call("reset_progress")

	var main_node: Node = main_packed.instantiate()
	assert_not_null(main_node, "main.tscn must instantiate")
	assert_not_null(main_node.get_script(), "Main root must have game_manager.gd attached")
	if main_node.get_script() == null:
		main_node.queue_free()
		await tree.process_frame
		return

	tree.root.add_child(main_node)
	await tree.process_frame

	assert_true(bool(main_node.call("is_in_menu")), "Main must start in Main Menu (is_in_menu() == true)")

	# Switch through all 4 playable chapters
	for cid: String in ["chapter_1", "chapter_2", "chapter_3", "sandbox"]:
		main_node.call("load_chapter", cid)
		await tree.process_frame
		await tree.physics_frame
		assert_false(bool(main_node.call("is_in_menu")), "is_in_menu() must be false after load_chapter('%s')" % cid)
		var current_ch: Node = main_node.call("get_current_chapter")
		assert_not_null(current_ch, "get_current_chapter() must be non-null for '%s'" % cid)
		if current_ch != null:
			assert_eq(str(current_ch.get("chapter_id")), cid, "Loaded chapter_id must match '%s'" % cid)

	# Switch back to chapter_1 and emit chapter_completed -> opens ResultsModal & records SaveManager
	main_node.call("load_chapter", "chapter_1")
	await tree.process_frame
	var ch1: Node = main_node.call("get_current_chapter")
	var results_modal: Control = main_node.call("get_results_modal") as Control
	assert_not_null(results_modal, "Main must provide get_results_modal()")
	if results_modal != null:
		assert_false(results_modal.visible, "ResultsModal must be hidden during active gameplay")

	if ch1 != null:
		ch1.emit_signal("chapter_completed", "chapter_1", 19.4, 3)
		await tree.process_frame

	if results_modal != null:
		assert_true(results_modal.visible, "ResultsModal must become visible when chapter_completed fires")

	if save_mgr != null:
		assert_true(bool(save_mgr.call("is_chapter_completed", "chapter_1")), "SaveManager must record chapter_1 completion on chapter_completed")
		var prog: Dictionary = save_mgr.call("get_chapter_progress", "chapter_1")
		assert_approx(float(prog.get("best_time", 0.0)), 19.4, 0.001, "SaveManager must store best_time 19.4 from chapter_completed")

	# Switch to chapter_2, simulate block shatter + completion, then restart_current_chapter()
	main_node.call("load_chapter", "chapter_2")
	await tree.process_frame
	var ch2: Node = main_node.call("get_current_chapter")
	var initial_blocks: int = _count_destructible_blocks(ch2)
	assert_gt(float(initial_blocks), 0.0, "chapter_2 must contain DestructibleBlock instances")
	var first_block: Node = _find_first_destructible_block(ch2)
	if first_block != null:
		first_block.queue_free()
		await tree.process_frame
	assert_eq(_count_destructible_blocks(ch2), initial_blocks - 1, "Destroying a block must reduce count before restart")

	if ch2 != null:
		ch2.emit_signal("chapter_completed", "chapter_2", 22.0, 3)
		await tree.process_frame
	if results_modal != null:
		assert_true(results_modal.visible, "ResultsModal must open when chapter_2 completes")

	main_node.call("restart_current_chapter")
	await tree.process_frame
	if results_modal != null:
		assert_false(results_modal.visible, "restart_current_chapter() must hide ResultsModal")
	var restarted_ch2: Node = main_node.call("get_current_chapter")
	assert_not_null(restarted_ch2, "restarted chapter_2 must be active")
	assert_eq(_count_destructible_blocks(restarted_ch2), initial_blocks, "restart_current_chapter() must restore all DestructibleBlock instances")

	# Return to menu cleanly
	main_node.call("return_to_menu")
	await tree.process_frame
	await tree.physics_frame
	assert_true(bool(main_node.call("is_in_menu")), "return_to_menu() must return Main to menu (is_in_menu() == true)")
	assert_eq(main_node.call("get_current_chapter"), null, "get_current_chapter() must be null after return_to_menu()")
	if results_modal != null:
		assert_false(results_modal.visible, "ResultsModal must be hidden after return_to_menu()")

	DestructibleBlock.clear_all_debris()
	main_node.queue_free()
	await tree.process_frame
	await tree.physics_frame
	PhysicsLaws.reset_to_defaults()

	if save_mgr != null:
		_remove_file_if_exists(TEST_SAVE_PATH)
		save_mgr.set("save_path", original_path)
		save_mgr.call("reset_progress")
		save_mgr.call("load_from_disk")


func _remove_file_if_exists(virtual_path: String) -> void:
	if FileAccess.file_exists(virtual_path):
		DirAccess.remove_absolute(virtual_path)


func _find_first_slider(root: Node) -> HSlider:
	if root == null:
		return null
	if root is HSlider:
		return root as HSlider
	for child: Node in root.get_children():
		var found: HSlider = _find_first_slider(child)
		if found != null:
			return found
	return null


func _find_formula_label(root: Node) -> Label:
	if root == null:
		return null
	var named: Node = root.find_child("FormulaLabel", true, false)
	if named is Label:
		return named as Label
	for child: Node in root.get_children():
		if child is Label:
			return child as Label
		var nested: Label = _find_formula_label(child)
		if nested != null:
			return nested
	return null


func _collect_buttons_with_prefix(root: Node, prefix: String) -> Array[Button]:
	var result: Array[Button] = []
	if root == null:
		return result
	if root is Button and root.name.begins_with(prefix):
		result.append(root as Button)
	for child: Node in root.get_children():
		result.append_array(_collect_buttons_with_prefix(child, prefix))
	return result


func _find_vector_by_id(vectors: Array, target_id: String) -> Dictionary:
	for entry: Variant in vectors:
		if entry is Dictionary:
			var dict: Dictionary = entry as Dictionary
			if str(dict.get("id", "")) == target_id:
				return dict
	return {}


func _count_destructible_blocks(root: Node) -> int:
	if root == null or not is_instance_valid(root):
		return 0
	var total: int = 1 if (root is DestructibleBlock and not root.is_queued_for_deletion()) else 0
	for child: Node in root.get_children():
		total += _count_destructible_blocks(child)
	return total


func _find_first_destructible_block(root: Node) -> Node:
	if root == null or not is_instance_valid(root):
		return null
	if root is DestructibleBlock and not root.is_queued_for_deletion():
		return root
	for child: Node in root.get_children():
		var found: Node = _find_first_destructible_block(child)
		if found != null:
			return found
	return null
