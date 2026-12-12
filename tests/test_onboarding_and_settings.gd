extends TestCase

const CHAPTER_0_SCENE_PATH: String = "res://scenes/chapters/chapter_0.tscn"
const GAME_HUD_SCENE_PATH: String = "res://scenes/ui/game_hud.tscn"
const MAIN_MENU_SCENE_PATH: String = "res://scenes/ui/main_menu.tscn"
const RESULTS_MODAL_SCENE_PATH: String = "res://scenes/ui/results_modal.tscn"
const GAME_MANAGER_SCRIPT_PATH: String = "res://scripts/core/game_manager.gd"
const VECTOR_OVERLAY_SCRIPT_PATH: String = "res://scripts/ui/force_vector_overlay.gd"
const TEST_SAVE_PATH: String = "user://test_onboarding_settings_save.json"
const FORBIDDEN_GLYPHS: Array[String] = ["→", "←", "↑", "▾", "▸", "∝", "★", "☆", "•"]


func run_tests(tree: SceneTree) -> void:
	await _test_chapter_0_prologue_and_anti_cheese(tree)
	await _test_hints_and_hud_highlight(tree)
	await _test_extended_settings_and_accessibility(tree)
	await _test_main_menu_prologue_settings_and_reset(tree)


func _test_chapter_0_prologue_and_anti_cheese(tree: SceneTree) -> void:
	assert_true(ResourceLoader.exists(CHAPTER_0_SCENE_PATH), "chapter_0.tscn must exist")
	if not ResourceLoader.exists(CHAPTER_0_SCENE_PATH):
		return

	var gm_script: GDScript = load(GAME_MANAGER_SCRIPT_PATH) as GDScript
	assert_not_null(gm_script, "game_manager.gd must load")
	if gm_script != null:
		var gm_consts: Dictionary = gm_script.get_script_constant_map()
		var chapter_scenes: Dictionary = gm_consts.get("CHAPTER_SCENES", {}) as Dictionary
		var next_map: Dictionary = gm_consts.get("NEXT_CHAPTER_MAP", {}) as Dictionary
		assert_eq(str(chapter_scenes.get("chapter_0", "")), CHAPTER_0_SCENE_PATH, "GameManager.CHAPTER_SCENES must include chapter_0")
		assert_eq(str(next_map.get("chapter_0", "")), "chapter_1", "NEXT_CHAPTER_MAP must map chapter_0 -> chapter_1")

	var packed: PackedScene = load(CHAPTER_0_SCENE_PATH) as PackedScene
	assert_not_null(packed, "chapter_0.tscn must load as PackedScene")
	if packed == null:
		return

	var chapter: Node3D = packed.instantiate() as Node3D
	assert_not_null(chapter, "chapter_0.tscn must instantiate as Node3D")
	if chapter == null:
		return

	tree.root.add_child(chapter)
	await tree.process_frame

	assert_eq(str(chapter.get("chapter_id")), "chapter_0", "chapter_0 chapter_id must be 'chapter_0'")
	assert_eq(str(chapter.get("chapter_title")), "§0. Как читать поля", "chapter_0 title mismatch")

	var actual_laws: Array[String] = []
	for law: String in PhysicsLaws.active_laws:
		actual_laws.append(law)
	assert_eq(actual_laws, ["gravity"], "chapter_0 active_laws must equal ['gravity']")

	var hero: HeroBall = chapter.call("get_hero") as HeroBall
	var goal: GoalFlag = chapter.call("get_goal") as GoalFlag
	var cam: Camera3D = chapter.call("get_camera") as Camera3D
	assert_not_null(hero, "chapter_0 must contain HeroBall")
	assert_not_null(goal, "chapter_0 must contain GoalFlag")
	assert_not_null(cam, "chapter_0 must contain Camera3D")
	if cam != null:
		assert_approx(cam.global_position.z, 18.6, 0.05, "chapter_0 camera_z must be 18.6")

	var meshes: Array[MeshInstance3D] = []
	var invalid_transforms: Array[String] = []
	var gpu_particles: int = 0
	var checkpoints: int = 0
	var stack: Array[Node] = [chapter]
	while not stack.is_empty():
		var cur: Node = stack.pop_back()
		if cur is Node3D and not (cur as Node3D).transform.is_finite():
			invalid_transforms.append(str(cur.get_path()))
		if cur is MeshInstance3D:
			meshes.append(cur as MeshInstance3D)
		if cur is GPUParticles3D:
			gpu_particles += 1
		if cur is CheckpointPin:
			checkpoints += 1
		for child: Node in cur.get_children():
			stack.append(child)

	assert_eq(invalid_transforms.size(), 0, "chapter_0 must have zero NaN transforms")
	assert_eq(gpu_particles, 0, "chapter_0 must contain zero GPUParticles3D")
	assert_true(checkpoints >= 1, "chapter_0 must contain >= 1 CheckpointPin")
	assert_gt(float(meshes.size()), 0.0, "chapter_0 must contain MeshInstance3D nodes")
	for mesh_node: MeshInstance3D in meshes:
		var mat: Material = _get_effective_material(mesh_node)
		assert_true(mat is StandardMaterial3D and (mat as StandardMaterial3D).albedo_texture != null, "chapter_0 mesh %s must use textured StandardMaterial3D" % mesh_node.name)

	if chapter.has_method("get_active_margin_note"):
		var note: String = str(chapter.call("get_active_margin_note"))
		assert_false(note.is_empty(), "chapter_0 must have active margin note")
		_assert_font_safe(note, "chapter_0 margin note")

	# Anti-cheese: at default g=9.8 jump cannot reach step y=2.7m (ball center >= 3.15m); at g=1.6 or g=-10.0 it easily exceeds 3.3m
	if hero != null:
		for _i: int in range(25):
			await tree.physics_frame
		PhysicsLaws.gravity = 9.8
		hero.linear_velocity = Vector3.ZERO
		hero.angular_velocity = Vector3.ZERO
		hero.global_position = Vector3(-9.0, 0.5, 0.0)
		for _i: int in range(20):
			await tree.physics_frame
		hero.trigger_touch_jump()
		var max_y_earth: float = hero.global_position.y
		for _i: int in range(45):
			await tree.physics_frame
			max_y_earth = maxf(max_y_earth, hero.global_position.y)
		assert_lt(max_y_earth, 2.4, "At g=9.8, HeroBall jump apex (%.2fm) must stay below 2.7m step" % max_y_earth)

		# Moon gravity g=1.6 -> jump easily exceeds 3.3m
		PhysicsLaws.gravity = 1.6
		hero.linear_velocity = Vector3.ZERO
		hero.global_position = Vector3(-9.0, 0.5, 0.0)
		for _i: int in range(15):
			await tree.physics_frame
		hero.trigger_touch_jump()
		var max_y_moon: float = hero.global_position.y
		for _i: int in range(60):
			await tree.physics_frame
			max_y_moon = maxf(max_y_moon, hero.global_position.y)
		assert_gt(max_y_moon, 3.3, "At g=1.6 (Moon), HeroBall jump apex (%.2fm) must exceed 3.3m to clear 2.7m step" % max_y_moon)

		# Anti-gravity g=-10.0 -> floats above 3.5m
		PhysicsLaws.gravity = -10.0
		hero.linear_velocity = Vector3.ZERO
		hero.global_position = Vector3(-9.0, 0.5, 0.0)
		var max_y_anti: float = hero.global_position.y
		for _i: int in range(55):
			await tree.physics_frame
			max_y_anti = maxf(max_y_anti, hero.global_position.y)
		assert_gt(max_y_anti, 3.5, "At g=-10.0 (Anti), HeroBall must rise > 3.5m")
		PhysicsLaws.gravity = 9.8

	# GoalFlag completion
	var completion_state: Dictionary = {"emitted": false, "cid": ""}
	chapter.connect("chapter_completed", func(cid: String, _elapsed: float, _stars: int) -> void:
		completion_state["emitted"] = true
		completion_state["cid"] = cid
	)
	if hero != null and goal != null:
		hero.linear_velocity = Vector3.ZERO
		hero.global_position = goal.global_position + Vector3(0.0, 0.7, 0.0)
		for _i: int in range(8):
			await tree.physics_frame
	assert_true(bool(completion_state["emitted"]), "Reaching GoalFlag in chapter_0 must emit chapter_completed")
	assert_eq(str(completion_state["cid"]), "chapter_0", "chapter_completed id must be 'chapter_0'")

	# ResultsModal next button for chapter_0
	var results_packed: PackedScene = load(RESULTS_MODAL_SCENE_PATH) as PackedScene
	if results_packed != null:
		var modal: Control = results_packed.instantiate() as Control
		tree.root.add_child(modal)
		await tree.process_frame
		modal.call("show_results", "chapter_0", "§0. Как читать поля", 8.5, 3, 8.5, 1, true)
		var next_btn: Button = modal.find_child("NextButton", true, false) as Button
		assert_not_null(next_btn, "ResultsModal must contain NextButton")
		if next_btn != null:
			assert_true(next_btn.visible, "ResultsModal NextButton must be visible for chapter_0")
			assert_eq(next_btn.text, "Следующая глава", "ResultsModal NextButton for chapter_0 must say 'Следующая глава'")
		modal.queue_free()
		await tree.process_frame

	chapter.queue_free()
	await tree.process_frame
	await tree.physics_frame
	PhysicsLaws.reset_to_defaults()


func _test_hints_and_hud_highlight(tree: SceneTree) -> void:
	var hud_packed: PackedScene = load(GAME_HUD_SCENE_PATH) as PackedScene
	var hud: Control = hud_packed.instantiate() as Control
	tree.root.add_child(hud)
	await tree.process_frame

	var hint_btn: Button = hud.find_child("HintButton", true, false) as Button
	assert_not_null(hint_btn, "GameHUD TopBarFlow must contain HintButton")
	assert_true(hud.has_method("get_highlighted_law"), "GameHUD must expose get_highlighted_law()")

	# Check all chapters 0..8 define get_active_hint() with font-safe text
	for idx: int in range(0, 9):
		var path: String = "res://scenes/chapters/chapter_%d.tscn" % idx
		var ch_packed: PackedScene = load(path) as PackedScene
		assert_not_null(ch_packed, "Chapter %d must load" % idx)
		if ch_packed == null:
			continue
		var ch: Node3D = ch_packed.instantiate() as Node3D
		tree.root.add_child(ch)
		await tree.process_frame
		assert_true(ch.has_method("get_active_hint"), "ChapterController must define get_active_hint()")
		if ch.has_method("get_active_hint"):
			var hint: Dictionary = ch.call("get_active_hint")
			var h_text: String = str(hint.get("text", ""))
			var h_law: String = str(hint.get("law", ""))
			assert_false(h_text.is_empty(), "chapter_%d get_active_hint() text must not be empty" % idx)
			assert_false(h_law.is_empty(), "chapter_%d get_active_hint() law must not be empty" % idx)
			_assert_font_safe(h_text, "chapter_%d hint" % idx)
		ch.queue_free()
		await tree.process_frame

	# Bind chapter_0 to HUD and test KEY_H toggle & zone change clear
	var ch0_packed: PackedScene = load(CHAPTER_0_SCENE_PATH) as PackedScene
	var ch0: Node3D = ch0_packed.instantiate() as Node3D
	tree.root.add_child(ch0)
	await tree.process_frame

	hud.call("bind_chapter", ch0)
	await tree.process_frame

	var note_label: Label = hud.find_child("MarginNoteLabel", true, false) as Label
	var initial_note: String = note_label.text if note_label != null else ""

	var ev_h := InputEventKey.new()
	ev_h.keycode = KEY_H
	ev_h.pressed = true
	ev_h.echo = false
	hud.call("_unhandled_key_input", ev_h)
	await tree.process_frame

	assert_eq(str(hud.call("get_highlighted_law")), "gravity", "Pressing H in chapter_0 must highlight 'gravity'")
	if note_label != null:
		assert_true(note_label.text != initial_note, "Pressing H must show hint text in MarginNoteBanner")
		assert_true(note_label.text.contains("1") or note_label.text.contains("Луна"), "chapter_0 hint must mention [1] or Луна")

	# Second H press clears highlight and restores margin note
	hud.call("_unhandled_key_input", ev_h)
	await tree.process_frame
	assert_eq(str(hud.call("get_highlighted_law")), "", "Second KEY_H press must clear highlighted law")
	if note_label != null:
		assert_eq(note_label.text, initial_note, "Second KEY_H press must restore active margin note")

	# Highlight again, then verify 6.0s auto-clear
	hud.call("_unhandled_key_input", ev_h)
	await tree.process_frame
	assert_eq(str(hud.call("get_highlighted_law")), "gravity", "KEY_H must re-enable highlight")
	hud.call("_process", 6.1)
	await tree.process_frame
	assert_eq(str(hud.call("get_highlighted_law")), "", "Hint highlight must auto-clear after 6.0s")

	# Highlight again, then simulate zone switch -> clears highlight
	hud.call("_unhandled_key_input", ev_h)
	await tree.process_frame
	assert_eq(str(hud.call("get_highlighted_law")), "gravity", "KEY_H must re-enable highlight before zone switch")
	ch0.emit_signal("margin_note_changed", "Новая заметка зоны")
	await tree.process_frame
	assert_eq(str(hud.call("get_highlighted_law")), "", "Switching zone must clear highlighted law")

	ch0.queue_free()
	hud.queue_free()
	await tree.process_frame
	await tree.physics_frame
	PhysicsLaws.reset_to_defaults()


func _test_extended_settings_and_accessibility(tree: SceneTree) -> void:
	var save_mgr: Node = tree.root.get_node_or_null("SaveManager")
	var audio_mgr: Node = tree.root.get_node_or_null("AudioManager")
	assert_not_null(save_mgr, "SaveManager required")
	assert_not_null(audio_mgr, "AudioManager required")
	if save_mgr == null or audio_mgr == null:
		return

	var original_path: String = str(save_mgr.get("save_path"))
	_remove_file_if_exists(TEST_SAVE_PATH)
	save_mgr.set("save_path", TEST_SAVE_PATH)
	save_mgr.call("reset_progress")
	await tree.process_frame

	# SaveManager new defaults
	assert_approx(float(save_mgr.call("get_setting", "music_volume", -1.0)), 0.6, 0.01, "Default music_volume must be 0.6")
	assert_approx(float(save_mgr.call("get_setting", "sfx_volume", -1.0)), 0.9, 0.01, "Default sfx_volume must be 0.9")
	assert_eq(bool(save_mgr.call("get_setting", "large_font", true)), false, "Default large_font must be false")
	assert_eq(bool(save_mgr.call("get_setting", "colorblind_mode", true)), false, "Default colorblind_mode must be false")
	assert_eq(str(save_mgr.call("get_setting", "language", "")), "ru", "Default language must be 'ru'")

	# AudioManager separate music_volume / sfx_volume
	assert_true(audio_mgr.has_method("set_music_volume"), "AudioManager must define set_music_volume")
	assert_true(audio_mgr.has_method("get_music_volume"), "AudioManager must define get_music_volume")
	assert_true(audio_mgr.has_method("set_sfx_volume"), "AudioManager must define set_sfx_volume")
	assert_true(audio_mgr.has_method("get_sfx_volume"), "AudioManager must define get_sfx_volume")
	audio_mgr.call("set_music_volume", 0.35)
	audio_mgr.call("set_sfx_volume", 0.45)
	await tree.process_frame
	assert_approx(float(audio_mgr.call("get_music_volume")), 0.35, 0.01, "AudioManager music_volume must be 0.35")
	assert_approx(float(audio_mgr.call("get_sfx_volume")), 0.45, 0.01, "AudioManager sfx_volume must be 0.45")
	assert_approx(float(save_mgr.call("get_setting", "music_volume", 0.0)), 0.35, 0.01, "music_volume must sync to SaveManager")
	assert_approx(float(save_mgr.call("get_setting", "sfx_volume", 0.0)), 0.45, 0.01, "sfx_volume must sync to SaveManager")

	# TextbookTheme large_font scaling
	TextbookTheme.set_large_font(false)
	assert_false(TextbookTheme.is_large_font(), "is_large_font() must be false")
	assert_approx(TextbookTheme.get_font_scale(), 1.0, 0.001, "get_font_scale() must be 1.0 when disabled")
	assert_eq(TextbookTheme.scaled_font(16), 16, "scaled_font(16) must stay 16 at 1.0x")

	TextbookTheme.set_large_font(true)
	assert_true(TextbookTheme.is_large_font(), "is_large_font() must be true")
	assert_approx(TextbookTheme.get_font_scale(), 1.25, 0.01, "get_font_scale() must be 1.25 when enabled")
	assert_eq(TextbookTheme.scaled_font(16), 20, "scaled_font(16) must be 20 at 1.25x")
	TextbookTheme.set_large_font(false)

	# GameHUD layout fits 1280x720 and 844x390 when large_font=true
	var hud_packed: PackedScene = load(GAME_HUD_SCENE_PATH) as PackedScene
	var hud: Control = hud_packed.instantiate() as Control
	tree.root.add_child(hud)
	await tree.process_frame
	var ch1_packed: PackedScene = load("res://scenes/chapters/chapter_1.tscn") as PackedScene
	var ch1: Node3D = ch1_packed.instantiate() as Node3D
	tree.root.add_child(ch1)
	await tree.process_frame
	hud.call("bind_chapter", ch1)
	save_mgr.call("set_setting", "large_font", true)
	await tree.process_frame

	var top_bar: Control = hud.get_node_or_null("TopBarPanel") as Control
	var margin_card: Control = hud.get_node_or_null("MarginCard") as Control
	for vp_size: Vector2 in [Vector2(1280.0, 720.0), Vector2(844.0, 390.0)]:
		hud.size = vp_size
		hud.call("update_responsive_layout", vp_size)
		await tree.process_frame
		await tree.process_frame
		if top_bar != null:
			assert_true(top_bar.get_global_rect().end.x <= vp_size.x + 1.0, "TopBarPanel must fit width at %s with large_font=true" % str(vp_size))
			assert_true(top_bar.get_global_rect().end.y <= vp_size.y + 1.0, "TopBarPanel must fit height at %s with large_font=true" % str(vp_size))
		if margin_card != null:
			assert_true(margin_card.get_global_rect().end.x <= vp_size.x + 1.0, "MarginCard must fit width at %s with large_font=true" % str(vp_size))
			assert_true(margin_card.get_global_rect().end.y <= vp_size.y + 1.0, "MarginCard must fit height at %s with large_font=true" % str(vp_size))
			if top_bar != null:
				assert_true(margin_card.get_global_rect().position.y >= top_bar.get_global_rect().end.y - 1.0, "MarginCard must sit below TopBarPanel at %s with large_font=true" % str(vp_size))

	save_mgr.call("set_setting", "large_font", false)
	TextbookTheme.set_large_font(false)
	ch1.queue_free()
	hud.queue_free()
	await tree.process_frame

	# ForceVectorOverlay colorblind marker shapes
	var overlay_script: GDScript = load(VECTOR_OVERLAY_SCRIPT_PATH) as GDScript
	var overlay: Control = overlay_script.new() as Control
	tree.root.add_child(overlay)
	await tree.process_frame

	assert_true(overlay.has_method("is_colorblind_mode"), "ForceVectorOverlay must define is_colorblind_mode()")
	assert_true(overlay.has_method("get_vector_marker_shape"), "ForceVectorOverlay must define get_vector_marker_shape()")
	assert_false(bool(overlay.call("is_colorblind_mode")), "colorblind_mode must start false")

	save_mgr.call("set_setting", "colorblind_mode", true)
	await tree.process_frame
	assert_true(bool(overlay.call("is_colorblind_mode")), "ForceVectorOverlay must sync colorblind_mode=true from SaveManager")

	assert_eq(str(overlay.call("get_vector_marker_shape", "Fg")), "triangle", "Fg marker shape must be triangle")
	assert_eq(str(overlay.call("get_vector_marker_shape", "v")), "circle", "v marker shape must be circle")
	assert_eq(str(overlay.call("get_vector_marker_shape", "Fтр")), "square", "Fтр marker shape must be square")
	assert_eq(str(overlay.call("get_vector_marker_shape", "FB")), "diamond", "FB marker shape must be diamond")
	assert_eq(str(overlay.call("get_vector_marker_shape", "FA")), "hexagon", "FA marker shape must be hexagon")
	assert_eq(str(overlay.call("get_vector_marker_shape", "Fw")), "star", "Fw marker shape must be star")

	overlay.queue_free()
	await tree.process_frame
	_remove_file_if_exists(TEST_SAVE_PATH)
	save_mgr.set("save_path", original_path)
	save_mgr.call("reset_progress")
	save_mgr.call("load_from_disk")


func _test_main_menu_prologue_settings_and_reset(tree: SceneTree) -> void:
	var save_mgr: Node = tree.root.get_node_or_null("SaveManager")
	var loc: Node = tree.root.get_node_or_null("Localization")
	if save_mgr == null or loc == null:
		return

	var original_path: String = str(save_mgr.get("save_path"))
	_remove_file_if_exists(TEST_SAVE_PATH)
	save_mgr.set("save_path", TEST_SAVE_PATH)
	save_mgr.call("reset_progress")
	await tree.process_frame

	var menu_packed: PackedScene = load(MAIN_MENU_SCENE_PATH) as PackedScene
	var menu: Control = menu_packed.instantiate() as Control
	tree.root.add_child(menu)
	await tree.process_frame

	# PrologueButton states
	var prologue_btn: Button = menu.find_child("PrologueButton", true, false) as Button
	assert_not_null(prologue_btn, "MainMenu must contain PrologueButton")
	if prologue_btn != null:
		assert_eq(prologue_btn.text, "§0. Пролог (начни здесь!)", "PrologueButton must highlight first launch text when chapter_0 incomplete")
		var selected: Array[String] = []
		menu.connect("chapter_selected", func(cid: String) -> void:
			selected.append(cid)
		)
		prologue_btn.emit_signal("pressed")
		await tree.process_frame
		assert_eq(selected, ["chapter_0"], "Pressing PrologueButton must emit chapter_selected('chapter_0')")

		save_mgr.call("record_chapter_result", "chapter_0", 7.2, 3, 1, true)
		menu.call("refresh_from_save")
		await tree.process_frame
		assert_eq(prologue_btn.text, "§0. Пролог", "PrologueButton must switch to '§0. Пролог' after chapter_0 completion")

	# Settings overlay & controls
	var settings_btn: Button = menu.find_child("SettingsButton", true, false) as Button
	assert_not_null(settings_btn, "MainMenu must contain SettingsButton")
	assert_true(menu.has_method("open_settings"), "MainMenu must define open_settings()")
	assert_true(menu.has_method("close_settings"), "MainMenu must define close_settings()")
	assert_true(menu.has_method("is_settings_open"), "MainMenu must define is_settings_open()")
	assert_true(menu.has_method("request_reset_progress"), "MainMenu must define request_reset_progress()")
	assert_true(menu.has_method("confirm_reset_progress"), "MainMenu must define confirm_reset_progress()")
	assert_true(menu.has_method("cancel_reset_progress"), "MainMenu must define cancel_reset_progress()")
	assert_true(menu.has_method("is_reset_confirm_open"), "MainMenu must define is_reset_confirm_open()")

	assert_false(bool(menu.call("is_settings_open")), "Settings overlay must start closed")
	menu.call("open_settings")
	await tree.process_frame
	assert_true(bool(menu.call("is_settings_open")), "open_settings() must open Settings overlay")

	var music_slider: HSlider = menu.find_child("MusicVolumeSlider", true, false) as HSlider
	var sfx_slider: HSlider = menu.find_child("SfxVolumeSlider", true, false) as HSlider
	var large_font_btn: Button = menu.find_child("LargeFontButton", true, false) as Button
	var colorblind_btn: Button = menu.find_child("ColorblindButton", true, false) as Button
	var lang_btn: Button = menu.find_child("LanguageButton", true, false) as Button
	var reset_btn: Button = menu.find_child("ResetProgressButton", true, false) as Button
	var confirm_row: Control = menu.find_child("ResetConfirmRow", true, false) as Control
	var yes_btn: Button = menu.find_child("ConfirmResetYes", true, false) as Button
	var no_btn: Button = menu.find_child("ConfirmResetNo", true, false) as Button

	assert_not_null(music_slider, "SettingsPanel must contain MusicVolumeSlider")
	assert_not_null(sfx_slider, "SettingsPanel must contain SfxVolumeSlider")
	assert_not_null(large_font_btn, "SettingsPanel must contain LargeFontButton")
	assert_not_null(colorblind_btn, "SettingsPanel must contain ColorblindButton")
	assert_not_null(lang_btn, "SettingsPanel must contain LanguageButton")
	assert_not_null(reset_btn, "SettingsPanel must contain ResetProgressButton")
	assert_not_null(confirm_row, "SettingsPanel must contain ResetConfirmRow")
	assert_not_null(yes_btn, "SettingsPanel must contain ConfirmResetYes")
	assert_not_null(no_btn, "SettingsPanel must contain ConfirmResetNo")

	if large_font_btn != null:
		large_font_btn.emit_signal("pressed")
		await tree.process_frame
		assert_true(bool(save_mgr.call("get_setting", "large_font", false)), "Pressing LargeFontButton must toggle large_font=true")

	if colorblind_btn != null:
		colorblind_btn.emit_signal("pressed")
		await tree.process_frame
		assert_true(bool(save_mgr.call("get_setting", "colorblind_mode", false)), "Pressing ColorblindButton must toggle colorblind_mode=true")

	if lang_btn != null:
		lang_btn.emit_signal("pressed")
		await tree.process_frame
		assert_eq(str(loc.call("get_language")), "en", "Pressing LanguageButton must toggle language to 'en'")
		var title_lbl: Label = menu.find_child("TitleLabel", true, false) as Label
		if title_lbl != null:
			assert_eq(title_lbl.text, str(loc.call("tr_key", "menu.title")), "MainMenu TitleLabel must translate to EN")

	# Reset progress confirmation preserves settings
	assert_false(bool(menu.call("is_reset_confirm_open")), "Reset confirm must start closed")
	menu.call("request_reset_progress")
	await tree.process_frame
	assert_true(bool(menu.call("is_reset_confirm_open")), "request_reset_progress() must open confirm row")

	menu.call("cancel_reset_progress")
	await tree.process_frame
	assert_false(bool(menu.call("is_reset_confirm_open")), "cancel_reset_progress() must close confirm row")
	assert_true(bool(save_mgr.call("is_chapter_completed", "chapter_0")), "Canceling reset must preserve chapter_0 progress")

	menu.call("request_reset_progress")
	await tree.process_frame
	menu.call("confirm_reset_progress")
	await tree.process_frame
	assert_false(bool(menu.call("is_reset_confirm_open")), "confirm_reset_progress() must close confirm row")
	assert_false(bool(save_mgr.call("is_chapter_completed", "chapter_0")), "confirm_reset_progress() must clear chapter progress")
	assert_true(bool(save_mgr.call("get_setting", "large_font", false)), "reset_all_progress must preserve large_font setting")
	assert_true(bool(save_mgr.call("get_setting", "colorblind_mode", false)), "reset_all_progress must preserve colorblind_mode setting")
	assert_eq(str(save_mgr.call("get_setting", "language", "ru")), "en", "reset_all_progress must preserve language setting")

	menu.call("close_settings")
	await tree.process_frame
	assert_false(bool(menu.call("is_settings_open")), "close_settings() must close Settings overlay")

	TextbookTheme.set_large_font(false)
	loc.call("set_language", "ru")
	menu.queue_free()
	await tree.process_frame
	_remove_file_if_exists(TEST_SAVE_PATH)
	save_mgr.set("save_path", original_path)
	save_mgr.call("reset_progress")
	save_mgr.call("load_from_disk")


func _get_effective_material(mesh_node: MeshInstance3D) -> Material:
	if mesh_node.material_override != null:
		return mesh_node.material_override
	if mesh_node.mesh != null and mesh_node.mesh.get_surface_count() > 0:
		var surf_mat: Material = mesh_node.get_surface_override_material(0)
		if surf_mat != null:
			return surf_mat
		return mesh_node.mesh.surface_get_material(0)
	return null


func _assert_font_safe(text: String, context_label: String) -> void:
	for bad: String in FORBIDDEN_GLYPHS:
		assert_false(text.contains(bad), "%s must not contain unsupported glyph '%s'" % [context_label, bad])


func _remove_file_if_exists(virtual_path: String) -> void:
	if FileAccess.file_exists(virtual_path):
		DirAccess.remove_absolute(virtual_path)
