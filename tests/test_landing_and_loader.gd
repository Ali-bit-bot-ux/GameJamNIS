extends TestCase

const CUSTOM_SHELL_RES_PATH: String = "res://assets/web/custom_shell.html"
const MENU_ART_RES_PATH: String = "res://assets/textures/menu_textbook_art.png"
const MAIN_MENU_SCENE_PATH: String = "res://scenes/ui/main_menu.tscn"
const FORBIDDEN_GLYPHS: Array[String] = ["→", "←", "↑", "▾", "▸", "∝", "★", "☆", "•"]


func run_tests(tree: SceneTree) -> void:
	_test_custom_shell_magnetic_loader()
	_test_menu_art_asset()
	await _test_title_landing_view_and_about(tree)
	await _test_main_scene_hides_3d_backdrop_on_landing(tree)
	await _test_settings_and_journal_real_clicks_from_landing(tree)


func _test_custom_shell_magnetic_loader() -> void:
	assert_true(FileAccess.file_exists(CUSTOM_SHELL_RES_PATH), "custom_shell.html must exist")
	if not FileAccess.file_exists(CUSTOM_SHELL_RES_PATH):
		return
	var html: String = FileAccess.get_file_as_string(CUSTOM_SHELL_RES_PATH)
	assert_true(html.contains("magnet-stage"), "custom_shell.html must contain interactive magnet-stage canvas")
	assert_true(html.contains("cancelAnimationFrame"), "custom_shell.html must cleanly cancel animation frame on hide")
	assert_true(html.contains("pointermove") or html.contains("mousemove"), "custom_shell.html must support cursor magnetic interaction")
	assert_true(html.contains("$GODOT_CONFIG"), "custom_shell.html must preserve $GODOT_CONFIG")
	assert_true(html.contains("$GODOT_URL"), "custom_shell.html must preserve $GODOT_URL")
	assert_false(html.contains("shadowBlur"), "custom_shell.html must avoid expensive 2D canvas shadowBlur")
	assert_true(html.contains("pauseMagnetLoop"), "custom_shell.html must pause canvas RAF during WASM compile")
	assert_true(html.contains("@keyframes"), "custom_shell.html must include GPU-composited @keyframes shimmer")
	assert_true(html.contains("pointerdown"), "custom_shell.html must support grabbing magnets via pointerdown")
	assert_true(html.contains("pointerup"), "custom_shell.html must release/flip magnets via pointerup")
	assert_true(html.contains("hitTestMagnet"), "custom_shell.html must define hitTestMagnet for direct magnet contact")
	assert_true(html.contains("flipped"), "custom_shell.html must support flipping magnet polarity (N/S)")
	var start_idx: int = html.find("function renderMagnetFrame")
	var end_idx: int = html.find("function setStatusMode")
	assert_true(start_idx >= 0 and end_idx > start_idx, "custom_shell.html must define renderMagnetFrame before setStatusMode")
	if start_idx >= 0 and end_idx > start_idx:
		var render_body: String = html.substr(start_idx, end_idx - start_idx)
		assert_false(render_body.contains("createRadialGradient"), "renderMagnetFrame must use pre-baked sprites instead of createRadialGradient")
		assert_true(render_body.contains("FRAME_MS") or html.contains("FRAME_MS"), "custom_shell.html must throttle frame rate via FRAME_MS")


func _test_menu_art_asset() -> void:
	assert_true(ResourceLoader.exists(MENU_ART_RES_PATH), "menu_textbook_art.png must exist at %s" % MENU_ART_RES_PATH)
	if ResourceLoader.exists(MENU_ART_RES_PATH):
		var tex: Resource = load(MENU_ART_RES_PATH)
		assert_true(tex is Texture2D, "menu_textbook_art.png must load as Texture2D")


func _test_title_landing_view_and_about(tree: SceneTree) -> void:
	var packed: PackedScene = load(MAIN_MENU_SCENE_PATH) as PackedScene
	assert_not_null(packed, "main_menu.tscn must load")
	if packed == null:
		return

	var loc: Node = tree.root.get_node_or_null("Localization")
	var orig_lang: String = str(loc.call("get_language")) if loc != null else "ru"

	var menu: MainMenuUI = packed.instantiate() as MainMenuUI
	tree.root.add_child(menu)
	await tree.process_frame

	for method_name: String in [
		"is_title_landing_visible",
		"show_chapters_view",
		"show_title_landing",
		"open_about",
		"close_about",
		"is_about_open",
	]:
		assert_true(menu.has_method(method_name), "MainMenu must provide %s()" % method_name)

	if menu.has_method("is_title_landing_visible"):
		assert_true(bool(menu.call("is_title_landing_visible")), "MainMenu must start on TitleLandingView")

	var landing: Control = menu.find_child("TitleLandingView", true, false) as Control
	var play_btn: Button = menu.find_child("PlayRulerButton", true, false) as Button
	var tut_btn: Button = menu.find_child("TitleTutorialButton", true, false) as Button
	var daily_btn: Button = menu.find_child("TitleDailyButton", true, false) as Button
	var sandbox_btn: Button = menu.find_child("TitleSandboxButton", true, false) as Button
	var journal_btn: Button = menu.find_child("TitleJournalButton", true, false) as Button
	var settings_btn: Button = menu.find_child("TitleSettingsButton", true, false) as Button
	var about_btn: Button = menu.find_child("TitleAboutButton", true, false) as Button
	var util_bar: Control = menu.find_child("RulerUtilityBar", true, false) as Control
	var about_overlay: Control = menu.find_child("AboutOverlay", true, false) as Control
	var back_btn: Button = menu.find_child("BackToTitleButton", true, false) as Button

	assert_not_null(landing, "TitleLandingView must exist")
	assert_not_null(play_btn, "PlayRulerButton must exist")
	assert_not_null(tut_btn, "TitleTutorialButton must exist")
	assert_not_null(daily_btn, "TitleDailyButton must exist")
	assert_not_null(sandbox_btn, "TitleSandboxButton must exist")
	assert_not_null(journal_btn, "TitleJournalButton must exist")
	assert_not_null(settings_btn, "TitleSettingsButton must exist")
	assert_not_null(about_btn, "TitleAboutButton must exist")
	assert_not_null(util_bar, "RulerUtilityBar must exist")
	assert_not_null(about_overlay, "AboutOverlay must exist")
	assert_not_null(back_btn, "BackToTitleButton must exist")

	# PlayRulerButton -> Chapters view, BackToTitleButton -> TitleLandingView
	if play_btn != null:
		play_btn.emit_signal("pressed")
		await tree.process_frame
	if menu.has_method("is_title_landing_visible"):
		assert_false(bool(menu.call("is_title_landing_visible")), "PlayRulerButton must switch to chapters grid")
	if back_btn != null:
		back_btn.emit_signal("pressed")
		await tree.process_frame
	if menu.has_method("is_title_landing_visible"):
		assert_true(bool(menu.call("is_title_landing_visible")), "BackToTitleButton must return to TitleLandingView")

	# Quick launch chapter buttons
	var selected: Array[String] = []
	menu.chapter_selected.connect(func(cid: String) -> void:
		selected.append(cid)
	)
	if tut_btn != null:
		tut_btn.emit_signal("pressed")
	if daily_btn != null:
		daily_btn.emit_signal("pressed")
	if sandbox_btn != null:
		sandbox_btn.emit_signal("pressed")
	assert_eq(selected, ["tutorial", "daily_challenge", "sandbox"], "Landing cards must emit tutorial, daily_challenge, sandbox")

	# AboutOverlay open / close
	if about_btn != null and menu.has_method("is_about_open"):
		about_btn.emit_signal("pressed")
		await tree.process_frame
		assert_true(bool(menu.call("is_about_open")), "Clicking TitleAboutButton must open AboutOverlay")
		menu.call("close_about")
		await tree.process_frame
		assert_false(bool(menu.call("is_about_open")), "close_about() must close AboutOverlay")

	# EN translation & glyph check on TitleLandingView
	if loc != null and play_btn != null:
		loc.call("set_language", "en")
		await tree.process_frame
		assert_true(play_btn.text.to_upper().contains("PLAY"), "PlayRulerButton must translate to English")
		if landing != null:
			var stack: Array[Node] = [landing]
			while not stack.is_empty():
				var cur: Node = stack.pop_back()
				if cur is Label:
					var ltxt: String = (cur as Label).text
					for bad: String in FORBIDDEN_GLYPHS:
						assert_false(ltxt.contains(bad), "EN Landing label '%s' must not contain '%s'" % [ltxt, bad])
				elif cur is Button:
					var btxt: String = (cur as Button).text
					for bad: String in FORBIDDEN_GLYPHS:
						assert_false(btxt.contains(bad), "EN Landing button '%s' must not contain '%s'" % [btxt, bad])
				for ch: Node in cur.get_children():
					stack.append(ch)
		loc.call("set_language", orig_lang)
		await tree.process_frame

	# Responsive viewport layout at 1280x720 and 844x390
	var left_notes: Control = menu.find_child("LeftMarginNotes", true, false) as Control
	var right_notes: Control = menu.find_child("RightMarginNotes", true, false) as Control
	for vp: Vector2 in [Vector2(1280.0, 720.0), Vector2(844.0, 390.0)]:
		menu.size = vp
		await tree.process_frame
		await tree.process_frame
		if landing != null:
			var lr: Rect2 = landing.get_global_rect()
			assert_true(lr.size.x <= vp.x + 1.0 and lr.size.y <= vp.y + 1.0, "TitleLandingView must fit %s" % str(vp))
		if play_btn != null and util_bar != null:
			assert_true(play_btn.get_global_rect().end.y <= util_bar.get_global_rect().position.y + 2.0, "PlayRulerButton must not overlap RulerUtilityBar at %s" % str(vp))
		if vp.x < 980.0:
			if left_notes != null:
				assert_false(left_notes.visible, "LeftMarginNotes must auto-hide on narrow viewport %s" % str(vp))
			if right_notes != null:
				assert_false(right_notes.visible, "RightMarginNotes must auto-hide on narrow viewport %s" % str(vp))

	menu.queue_free()
	await tree.process_frame


func _test_main_scene_hides_3d_backdrop_on_landing(tree: SceneTree) -> void:
	var main_packed: PackedScene = load("res://scenes/main.tscn") as PackedScene
	assert_not_null(main_packed, "main.tscn must load")
	if main_packed == null:
		return

	var main_node: Node = main_packed.instantiate()
	tree.root.add_child(main_node)
	await tree.process_frame

	var backdrop: Node3D = main_node.get_node_or_null("MenuBackdrop3D") as Node3D
	var menu: MainMenuUI = main_node.get_node_or_null("UILayer/MainMenu") as MainMenuUI
	assert_not_null(backdrop, "Main scene must contain MenuBackdrop3D")
	assert_not_null(menu, "Main scene must contain UILayer/MainMenu")

	if backdrop != null and menu != null:
		assert_false(backdrop.visible, "MenuBackdrop3D must be hidden while opaque TitleLandingView is active")
		menu.call("show_chapters_view")
		await tree.process_frame
		assert_true(backdrop.visible, "MenuBackdrop3D must become visible when switching to chapters view")
		menu.call("show_title_landing")
		await tree.process_frame
		assert_false(backdrop.visible, "MenuBackdrop3D must hide again when returning to TitleLandingView")

	main_node.queue_free()
	await tree.process_frame


func _click_control(tree: SceneTree, vp: SubViewport, ctrl: Control) -> void:
	if ctrl == null or not ctrl.is_visible_in_tree():
		return
	var pos: Vector2 = ctrl.get_global_rect().get_center()
	var ev_down := InputEventMouseButton.new()
	ev_down.button_index = MOUSE_BUTTON_LEFT
	ev_down.pressed = true
	ev_down.position = pos
	ev_down.global_position = pos
	vp.push_input(ev_down)
	await tree.process_frame
	var ev_up := InputEventMouseButton.new()
	ev_up.button_index = MOUSE_BUTTON_LEFT
	ev_up.pressed = false
	ev_up.position = pos
	ev_up.global_position = pos
	vp.push_input(ev_up)
	await tree.process_frame


func _test_settings_and_journal_real_clicks_from_landing(tree: SceneTree) -> void:
	var packed: PackedScene = load(MAIN_MENU_SCENE_PATH) as PackedScene
	assert_not_null(packed, "main_menu.tscn must load for real click test")
	if packed == null:
		return

	var vp := SubViewport.new()
	vp.size = Vector2i(1280, 720)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	tree.root.add_child(vp)

	var menu: MainMenuUI = packed.instantiate() as MainMenuUI
	vp.add_child(menu)
	await tree.process_frame
	await tree.process_frame

	var title_landing: Control = menu.get_node_or_null("TitleLandingView") as Control
	var journal_overlay: Control = menu.get_node_or_null("JournalOverlay") as Control
	var settings_overlay: Control = menu.get_node_or_null("SettingsOverlay") as Control
	var about_overlay: Control = menu.get_node_or_null("AboutOverlay") as Control
	assert_not_null(title_landing, "TitleLandingView must exist")
	assert_not_null(journal_overlay, "JournalOverlay must exist")
	assert_not_null(settings_overlay, "SettingsOverlay must exist")
	assert_not_null(about_overlay, "AboutOverlay must exist")
	if title_landing != null and journal_overlay != null:
		assert_true(title_landing.get_index() < journal_overlay.get_index(), "TitleLandingView must precede JournalOverlay in scene tree")
	if title_landing != null and settings_overlay != null:
		assert_true(title_landing.get_index() < settings_overlay.get_index(), "TitleLandingView must precede SettingsOverlay in scene tree")
	if title_landing != null and about_overlay != null:
		assert_true(title_landing.get_index() < about_overlay.get_index(), "TitleLandingView must precede AboutOverlay in scene tree")

	var settings_btn: Button = menu.find_child("TitleSettingsButton", true, false) as Button
	var large_font_btn: Button = menu.find_child("LargeFontButton", true, false) as Button
	var colorblind_btn: Button = menu.find_child("ColorblindButton", true, false) as Button
	var reset_btn: Button = menu.find_child("ResetProgressButton", true, false) as Button
	var confirm_no_btn: Button = menu.find_child("ConfirmResetNo", true, false) as Button
	var settings_close_btn: Button = menu.find_child("SettingsCloseButton", true, false) as Button

	await _click_control(tree, vp, settings_btn)
	assert_true(menu.is_settings_open(), "Clicking TitleSettingsButton must open SettingsOverlay")

	var save_mgr: Node = tree.root.get_node_or_null("SaveManager")
	if save_mgr != null and large_font_btn != null and colorblind_btn != null:
		var orig_large: bool = bool(save_mgr.call("get_setting", "large_font", false))
		var orig_cb: bool = bool(save_mgr.call("get_setting", "colorblind_mode", false))

		await _click_control(tree, vp, large_font_btn)
		assert_eq(bool(save_mgr.call("get_setting", "large_font", false)), not orig_large, "Real click on LargeFontButton must toggle large_font")
		await _click_control(tree, vp, large_font_btn)
		assert_eq(bool(save_mgr.call("get_setting", "large_font", false)), orig_large, "Second click on LargeFontButton must restore large_font")

		await _click_control(tree, vp, colorblind_btn)
		assert_eq(bool(save_mgr.call("get_setting", "colorblind_mode", false)), not orig_cb, "Real click on ColorblindButton must toggle colorblind_mode")
		await _click_control(tree, vp, colorblind_btn)
		assert_eq(bool(save_mgr.call("get_setting", "colorblind_mode", false)), orig_cb, "Second click on ColorblindButton must restore colorblind_mode")

	await _click_control(tree, vp, reset_btn)
	assert_true(menu.is_reset_confirm_open(), "Real click on ResetProgressButton must open reset confirmation")
	await _click_control(tree, vp, confirm_no_btn)
	assert_false(menu.is_reset_confirm_open(), "Real click on ConfirmResetNo must close reset confirmation")

	await _click_control(tree, vp, settings_close_btn)
	assert_false(menu.is_settings_open(), "Real click on SettingsCloseButton must close SettingsOverlay")

	var journal_btn: Button = menu.find_child("TitleJournalButton", true, false) as Button
	var tab_ach_btn: Button = menu.find_child("TabAchievementsButton", true, false) as Button
	var journal_close_btn: Button = menu.find_child("JournalCloseButton", true, false) as Button

	await _click_control(tree, vp, journal_btn)
	assert_true(menu.is_journal_open(), "Real click on TitleJournalButton must open JournalOverlay")
	await _click_control(tree, vp, tab_ach_btn)
	assert_eq(menu.get_journal_tab(), "achievements", "Real click on TabAchievementsButton must switch journal tab")
	await _click_control(tree, vp, journal_close_btn)
	assert_false(menu.is_journal_open(), "Real click on JournalCloseButton must close JournalOverlay")

	vp.queue_free()
	await tree.process_frame

