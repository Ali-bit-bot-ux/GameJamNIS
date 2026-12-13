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

