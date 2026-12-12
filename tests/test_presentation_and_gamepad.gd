extends TestCase

const MAIN_SCENE_PATH: String = "res://scenes/main.tscn"
const MAIN_MENU_SCENE_PATH: String = "res://scenes/ui/main_menu.tscn"
const GAME_HUD_SCENE_PATH: String = "res://scenes/ui/game_hud.tscn"
const TEST_SAVE_PATH: String = "user://test_presentation_gamepad_save.json"
const FORBIDDEN_GLYPHS: Array[String] = ["→", "←", "↑", "▾", "▸", "∝", "★", "☆", "•"]


func run_tests(tree: SceneTree) -> void:
	await _test_gamepad_input_map()
	await _test_hud_gamepad_controls(tree)
	await _test_main_menu_12_chapters_ru_en_and_layout(tree)
	await _test_game_manager_gamepad_menu_and_presentation(tree)


func _test_gamepad_input_map() -> void:
	var expected_actions: Dictionary = {
		"move_left": {"deadzone": 0.35, "motion_axis": 0, "motion_sign": -1.0, "buttons": [13]},
		"move_right": {"deadzone": 0.35, "motion_axis": 0, "motion_sign": 1.0, "buttons": [14]},
		"jump": {"buttons": [0]},
		"toggle_vectors": {"buttons": [3]},
		"restart_level": {"buttons": [4]},
		"gamepad_prev_preset": {"buttons": [9]},
		"gamepad_next_preset": {"buttons": [10]},
		"gamepad_action": {"buttons": [2]},
		"gamepad_hint": {"buttons": [11]},
		"gamepad_menu": {"buttons": [6]},
	}

	for action_name: String in expected_actions.keys():
		assert_true(InputMap.has_action(action_name), "InputMap must have action '%s'" % action_name)
		var setting_key: String = "input/%s" % action_name
		assert_true(ProjectSettings.has_setting(setting_key), "ProjectSettings must define '%s'" % setting_key)
		var spec: Dictionary = expected_actions[action_name] as Dictionary
		if spec.has("deadzone"):
			assert_approx(
				InputMap.action_get_deadzone(action_name),
				float(spec["deadzone"]),
				0.02,
				"Action '%s' deadzone must be %.2f" % [action_name, float(spec["deadzone"])]
			)

		var events: Array[InputEvent] = InputMap.action_get_events(action_name)
		if spec.has("motion_axis"):
			var req_axis: int = int(spec["motion_axis"])
			var req_sign: float = float(spec["motion_sign"])
			var found_motion: bool = false
			for ev: InputEvent in events:
				if ev is InputEventJoypadMotion:
					var jm: InputEventJoypadMotion = ev as InputEventJoypadMotion
					if jm.axis == req_axis and signf(jm.axis_value) == signf(req_sign):
						found_motion = true
						break
			assert_true(found_motion, "Action '%s' must bind InputEventJoypadMotion axis %d sign %.0f" % [action_name, req_axis, req_sign])

		var req_buttons: Array = spec.get("buttons", []) as Array
		for btn_idx_var: Variant in req_buttons:
			var req_btn: int = int(btn_idx_var)
			var found_btn: bool = false
			for ev: InputEvent in events:
				if ev is InputEventJoypadButton:
					var jb: InputEventJoypadButton = ev as InputEventJoypadButton
					if jb.button_index == req_btn:
						found_btn = true
						break
			assert_true(found_btn, "Action '%s' must bind InputEventJoypadButton index %d" % [action_name, req_btn])


func _test_hud_gamepad_controls(tree: SceneTree) -> void:
	var hud: GameHUD = (load(GAME_HUD_SCENE_PATH) as PackedScene).instantiate() as GameHUD
	tree.root.add_child(hud)
	await tree.process_frame

	assert_true(hud.has_method("cycle_active_law_preset"), "GameHUD must define cycle_active_law_preset()")
	assert_true(hud.has_method("nudge_law_value"), "GameHUD must define nudge_law_value()")
	assert_true(hud.has_method("trigger_chapter_special_action"), "GameHUD must define trigger_chapter_special_action()")
	assert_true(hud.has_method("toggle_hint"), "GameHUD must define toggle_hint()")

	# chapter_1: cycle_active_law_preset & nudge_law_value & toggle_hint
	var ch1: Node3D = (load("res://scenes/chapters/chapter_1.tscn") as PackedScene).instantiate() as Node3D
	tree.root.add_child(ch1)
	await tree.process_frame
	hud.bind_chapter(ch1 as ChapterController)
	await tree.process_frame

	PhysicsLaws.gravity = 9.8
	var cycled_next: bool = bool(hud.call("cycle_active_law_preset", 1))
	assert_true(cycled_next, "cycle_active_law_preset(1) in chapter_1 must return true")
	assert_approx(PhysicsLaws.gravity, -10.0, 0.05, "cycle_active_law_preset(1) from Earth (9.8) must wrap to Anti (-10.0)")

	var cycled_next_2: bool = bool(hud.call("cycle_active_law_preset", 1))
	assert_true(cycled_next_2, "Second cycle_active_law_preset(1) must return true")
	assert_approx(PhysicsLaws.gravity, 1.6, 0.05, "Second cycle_active_law_preset(1) must advance to Moon (1.6)")

	var cycled_prev: bool = bool(hud.call("cycle_active_law_preset", -1))
	assert_true(cycled_prev, "cycle_active_law_preset(-1) must return true")
	assert_approx(PhysicsLaws.gravity, -10.0, 0.05, "cycle_active_law_preset(-1) from Moon (1.6) must return to Anti (-10.0)")

	var nudged: bool = bool(hud.call("nudge_law_value", "gravity", 2.5))
	assert_true(nudged, "nudge_law_value('gravity', 2.5) must return true")
	assert_approx(PhysicsLaws.gravity, -7.5, 0.05, "nudge_law_value must shift gravity to -7.5")

	# InputEventAction dispatch for gamepad_next_preset and gamepad_hint
	var ev_next := InputEventAction.new()
	ev_next.action = "gamepad_next_preset"
	ev_next.pressed = true
	hud._unhandled_input(ev_next)
	await tree.process_frame
	assert_approx(PhysicsLaws.gravity, 1.6, 0.05, "gamepad_next_preset InputEventAction must cycle gravity preset")

	var expected_hint_law: String = str((ch1.call("get_active_hint") as Dictionary).get("law", ""))
	hud.call("toggle_hint")
	await tree.process_frame
	assert_eq(str(hud.call("get_highlighted_law")), expected_hint_law, "toggle_hint() in chapter_1 must highlight active hint law '%s'" % expected_hint_law)
	var ev_hint := InputEventAction.new()
	ev_hint.action = "gamepad_hint"
	ev_hint.pressed = true
	hud._unhandled_input(ev_hint)
	await tree.process_frame
	assert_eq(str(hud.call("get_highlighted_law")), "", "gamepad_hint InputEventAction must toggle hint off")

	ch1.queue_free()
	await tree.process_frame

	# chapter_9: trigger_chapter_special_action -> formula_hack
	var ch9: Node3D = (load("res://scenes/chapters/chapter_9.tscn") as PackedScene).instantiate() as Node3D
	tree.root.add_child(ch9)
	await tree.process_frame
	hud.bind_chapter(ch9 as ChapterController)
	await tree.process_frame

	var act9: String = str(hud.call("trigger_chapter_special_action"))
	assert_eq(act9, "formula_hack", "trigger_chapter_special_action() in chapter_9 must return 'formula_hack'")
	assert_true(
		not PhysicsLaws.struck_vars.is_empty() or not PhysicsLaws.swapped_vars.is_empty(),
		"trigger_chapter_special_action() in chapter_9 must toggle a formula hack"
	)
	ch9.queue_free()
	await tree.process_frame

	# chapter_10: trigger_chapter_special_action -> paper_fold
	var ch10: Node3D = (load("res://scenes/chapters/chapter_10.tscn") as PackedScene).instantiate() as Node3D
	tree.root.add_child(ch10)
	await tree.process_frame
	hud.bind_chapter(ch10 as ChapterController)
	await tree.process_frame

	var fold_ctrl: Node = ch10.find_child("PaperFoldController", true, false)
	assert_not_null(fold_ctrl, "chapter_10 must contain PaperFoldController")
	if fold_ctrl != null:
		var was_folded: bool = bool(fold_ctrl.call("is_folded"))
		var act10: String = str(hud.call("trigger_chapter_special_action"))
		assert_eq(act10, "paper_fold", "trigger_chapter_special_action() in chapter_10 must return 'paper_fold'")
		assert_true(bool(fold_ctrl.call("is_folded")) != was_folded, "trigger_chapter_special_action() must toggle PaperFoldController")
	ch10.queue_free()
	await tree.process_frame

	# chapter_11: trigger_chapter_special_action -> tracing_ghost
	var ch11: Node3D = (load("res://scenes/chapters/chapter_11.tscn") as PackedScene).instantiate() as Node3D
	tree.root.add_child(ch11)
	await tree.process_frame
	hud.bind_chapter(ch11 as ChapterController)
	await tree.process_frame

	var ghost_ctrl: Node = ch11.find_child("TracingGhostController", true, false)
	assert_not_null(ghost_ctrl, "chapter_11 must contain TracingGhostController")
	if ghost_ctrl != null:
		assert_false(bool(ghost_ctrl.call("is_recording")), "Ghost must not start recording before gamepad_action")
		var ev_act := InputEventAction.new()
		ev_act.action = "gamepad_action"
		ev_act.pressed = true
		hud._unhandled_input(ev_act)
		await tree.process_frame
		assert_true(bool(ghost_ctrl.call("is_recording")), "gamepad_action in chapter_11 must start TracingGhost recording")
	ch11.queue_free()
	await tree.process_frame

	hud.queue_free()
	await tree.process_frame
	await tree.physics_frame
	PhysicsLaws.reset_to_defaults()


func _test_main_menu_12_chapters_ru_en_and_layout(tree: SceneTree) -> void:
	var save_mgr: Node = tree.root.get_node_or_null("SaveManager")
	var loc: Node = tree.root.get_node_or_null("Localization")
	assert_not_null(save_mgr, "SaveManager autoload required")
	assert_not_null(loc, "Localization autoload required")
	if save_mgr == null or loc == null:
		return

	var original_path: String = str(save_mgr.get("save_path"))
	_remove_file_if_exists(TEST_SAVE_PATH)
	save_mgr.set("save_path", TEST_SAVE_PATH)
	save_mgr.call("reset_progress")
	loc.call("set_language", "ru")

	# Record progress across prologue and late chapters (0, 9, 10, 11)
	save_mgr.call("record_chapter_result", "chapter_0", 9.0, 3, 1, true)
	save_mgr.call("record_chapter_result", "chapter_9", 21.5, 3, 2, true)
	save_mgr.call("record_chapter_result", "chapter_10", 24.0, 2, 3, false)
	save_mgr.call("record_chapter_result", "chapter_11", 31.0, 3, 2, false)

	var menu: MainMenuUI = (load(MAIN_MENU_SCENE_PATH) as PackedScene).instantiate() as MainMenuUI
	tree.root.add_child(menu)
	await tree.process_frame

	# 1. Verify all 12 cards (chapter_1..chapter_11 + sandbox) + Prologue + DailyChallenge
	var card_ids: PackedStringArray = menu.get_card_ids()
	var expected_card_ids: Array[String] = [
		"chapter_1", "chapter_2", "chapter_3", "chapter_4", "chapter_5", "chapter_6",
		"chapter_7", "chapter_8", "chapter_9", "chapter_10", "chapter_11", "sandbox",
	]
	assert_eq(Array(card_ids), expected_card_ids, "MainMenu must expose all 12 CardsGrid entries (chapter_1..11 + sandbox)")

	var prologue_btn: Button = menu.find_child("PrologueButton", true, false) as Button
	var daily_btn: Button = menu.find_child("DailyChallengeButton", true, false) as Button
	var lang_quick_btn: Button = menu.find_child("LanguageQuickButton", true, false) as Button
	assert_not_null(prologue_btn, "MainMenu must contain PrologueButton")
	assert_not_null(daily_btn, "MainMenu must contain DailyChallengeButton")
	assert_not_null(lang_quick_btn, "MainMenu must contain LanguageQuickButton in SettingsRow")

	# Focus modes for gamepad D-Pad navigation
	if prologue_btn != null:
		assert_eq(prologue_btn.focus_mode, Control.FOCUS_ALL, "PrologueButton must support FOCUS_ALL for gamepad navigation")
	if daily_btn != null:
		assert_eq(daily_btn.focus_mode, Control.FOCUS_ALL, "DailyChallengeButton must support FOCUS_ALL for gamepad navigation")
	if lang_quick_btn != null:
		assert_eq(lang_quick_btn.focus_mode, Control.FOCUS_ALL, "LanguageQuickButton must support FOCUS_ALL for gamepad navigation")

	var cards_grid: GridContainer = menu.find_child("CardsGrid", true, false) as GridContainer
	assert_not_null(cards_grid, "MainMenu must contain CardsGrid")
	for idx: int in range(1, 12):
		var card: PanelContainer = cards_grid.get_node_or_null("CardChapter%d" % idx) as PanelContainer
		assert_not_null(card, "CardsGrid must contain CardChapter%d" % idx)
		if card != null:
			var open_btn: Button = card.get_node_or_null("CardVBox/BottomRow/OpenButton") as Button
			assert_not_null(open_btn, "CardChapter%d must have OpenButton" % idx)
			if open_btn != null:
				assert_eq(open_btn.focus_mode, Control.FOCUS_ALL, "CardChapter%d OpenButton must have FOCUS_ALL" % idx)

	# Stamps and grades on chapter_9, chapter_10, chapter_11
	for ch_check: Dictionary in [
		{"node": "CardChapter9", "grade": "5+", "stamp": "РЕШЕНО!"},
		{"node": "CardChapter10", "grade": "4", "stamp": "РЕШЕНО!"},
		{"node": "CardChapter11", "grade": "5", "stamp": "РЕШЕНО!"},
	]:
		var card: PanelContainer = cards_grid.get_node_or_null(str(ch_check["node"])) as PanelContainer
		if card != null:
			var stamp_lbl: Label = card.get_node_or_null("CardVBox/TopRow/StampLabel") as Label
			var status_lbl: Label = card.get_node_or_null("CardVBox/BottomRow/StatusLabel") as Label
			if stamp_lbl != null:
				assert_true(stamp_lbl.visible, "%s stamp must be visible when completed" % str(ch_check["node"]))
				assert_eq(stamp_lbl.text, str(ch_check["stamp"]), "%s stamp text mismatch" % str(ch_check["node"]))
			if status_lbl != null:
				assert_true(status_lbl.text.contains(str(ch_check["grade"])), "%s StatusLabel must show grade '%s', got '%s'" % [str(ch_check["node"]), str(ch_check["grade"]), status_lbl.text])

	# Journal shows all 12 chapters (chapter_0..chapter_11)
	menu.open_journal()
	await tree.process_frame
	var journal_rows: VBoxContainer = menu.find_child("JournalRows", true, false) as VBoxContainer
	assert_not_null(journal_rows, "JournalOverlay must contain JournalRows")
	if journal_rows != null:
		assert_eq(journal_rows.get_child_count(), 12, "Journal grades tab must list all 12 chapters (chapter_0..chapter_11)")
		# Immediate tab switch without waiting a frame must remove previous children immediately
		menu.set_journal_tab("achievements")
		assert_eq(journal_rows.get_child_count(), 14, "Switching Journal tab to achievements must immediately yield 14 rows without stale queued children")
		menu.set_journal_tab("grades")
		assert_eq(journal_rows.get_child_count(), 12, "Switching Journal tab back to grades must immediately yield 12 rows")
	var journal_panel: Control = menu.find_child("JournalPanel", true, false) as Control
	if journal_panel != null:
		var j_txt: String = "\n".join(_collect_visible_labels(journal_panel))
		assert_true(j_txt.contains("4/12"), "JournalSummaryLabel must show 4/12 completed, got '%s'" % j_txt)
		assert_true(j_txt.contains("§0."), "Journal must include chapter_0 title")
		assert_true(j_txt.contains("§9."), "Journal must include chapter_9 title")
		assert_true(j_txt.contains("§10."), "Journal must include chapter_10 title")
		assert_true(j_txt.contains("§11."), "Journal must include chapter_11 title")
	menu.close_journal()
	await tree.process_frame

	# 2. LanguageQuickButton RU <-> EN switching + full card translation + font-safety
	if lang_quick_btn != null:
		assert_eq(lang_quick_btn.text, "Язык: RU", "LanguageQuickButton must show 'Язык: RU' in Russian mode")
		lang_quick_btn.emit_signal("pressed")
		await tree.process_frame
		assert_eq(str(loc.call("get_language")), "en", "Pressing LanguageQuickButton must switch Localization to 'en'")
		assert_eq(str(save_mgr.call("get_setting", "language", "")), "en", "LanguageQuickButton must sync 'en' to SaveManager")
		assert_eq(lang_quick_btn.text, "Lang: EN", "LanguageQuickButton must show 'Lang: EN' in English mode")

		for idx: int in range(1, 12):
			var cid: String = "chapter_%d" % idx
			var card: PanelContainer = cards_grid.get_node_or_null("CardChapter%d" % idx) as PanelContainer
			if card != null:
				var title_lbl: Label = card.get_node_or_null("CardVBox/TopRow/TitleLabel") as Label
				var desc_lbl: Label = card.get_node_or_null("CardVBox/DescLabel") as Label
				if title_lbl != null:
					assert_eq(title_lbl.text, str(loc.call("tr_key", "%s.title" % cid)), "%s title must translate to EN" % cid)
					_assert_font_safe(title_lbl.text, "EN %s title" % cid)
				if desc_lbl != null:
					assert_eq(desc_lbl.text, str(loc.call("tr_key", "%s.desc" % cid)), "%s desc must translate to EN" % cid)
					_assert_font_safe(desc_lbl.text, "EN %s desc" % cid)

		var en_c9_stamp: Label = cards_grid.get_node_or_null("CardChapter9/CardVBox/TopRow/StampLabel") as Label
		if en_c9_stamp != null:
			assert_eq(en_c9_stamp.text, "SOLVED!", "CardChapter9 stamp must translate to 'SOLVED!' in EN")

		# Switch back to RU
		lang_quick_btn.emit_signal("pressed")
		await tree.process_frame
		assert_eq(str(loc.call("get_language")), "ru", "Second press of LanguageQuickButton must switch back to 'ru'")
		assert_eq(lang_quick_btn.text, "Язык: RU", "LanguageQuickButton must return to 'Язык: RU'")
		var ru_c9_title: Label = cards_grid.get_node_or_null("CardChapter9/CardVBox/TopRow/TitleLabel") as Label
		if ru_c9_title != null:
			assert_eq(ru_c9_title.text, "§9. Взлом Формул", "CardChapter9 title must restore to RU")

	# 3. Responsive layout & no horizontal overflow / overlap at 1280x720 and 844x390
	var scroll: ScrollContainer = menu.find_child("ScrollContainer", true, false) as ScrollContainer
	var cover_panel: Control = menu.find_child("CoverPanel", true, false) as Control
	var header_box: Control = menu.find_child("HeaderBox", true, false) as Control
	var prologue_row: Control = menu.find_child("PrologueRow", true, false) as Control
	var settings_row: Control = menu.find_child("SettingsRow", true, false) as Control

	for vp_size: Vector2 in [Vector2(1280.0, 720.0), Vector2(844.0, 390.0)]:
		menu.size = vp_size
		await tree.process_frame
		await tree.process_frame

		var expected_cols: int = 3 if vp_size.x >= 1060.0 else 2
		assert_eq(cards_grid.columns, expected_cols, "CardsGrid columns at %s must be %d" % [str(vp_size), expected_cols])

		if cover_panel != null:
			assert_true(cover_panel.size.x <= vp_size.x + 1.0, "CoverPanel width (%.1f) must fit viewport %.1f" % [cover_panel.size.x, vp_size.x])
			if vp_size.x >= 1200.0:
				assert_true(cover_panel.size.y <= vp_size.y + 1.0, "CoverPanel height (%.1f) must fit 1280x720 desktop viewport" % cover_panel.size.y)
		if scroll != null:
			var h_bar: HScrollBar = scroll.get_h_scroll_bar()
			if h_bar != null:
				assert_false(h_bar.visible, "MainMenu ScrollContainer must not overflow horizontally at %s" % str(vp_size))

		if header_box != null and prologue_row != null and settings_row != null:
			assert_true(header_box.get_global_rect().end.y <= prologue_row.get_global_rect().position.y + 1.0, "HeaderBox must not overlap PrologueRow at %s" % str(vp_size))
			assert_true(prologue_row.get_global_rect().end.y <= cards_grid.get_global_rect().position.y + 1.0, "PrologueRow must not overlap CardsGrid at %s" % str(vp_size))
			assert_true(cards_grid.get_global_rect().end.y <= settings_row.get_global_rect().position.y + 1.0, "CardsGrid must not overlap SettingsRow at %s" % str(vp_size))

		# Check all 12 cards fit inside CoverPanel horizontally and don't overlap each other
		var card_rects: Array[Rect2] = []
		for child: Node in cards_grid.get_children():
			if child is Control and (child as Control).visible:
				var r: Rect2 = (child as Control).get_global_rect()
				if cover_panel != null:
					assert_true(r.end.x <= cover_panel.get_global_rect().end.x + 1.0, "Card %s must fit inside CoverPanel width at %s" % [child.name, str(vp_size)])
				for prev_r: Rect2 in card_rects:
					var inter: Rect2 = r.intersection(prev_r)
					assert_true(inter.size.x <= 1.0 or inter.size.y <= 1.0, "Card %s must not overlap sibling cards at %s" % [child.name, str(vp_size)])
				card_rects.append(r)

	menu.queue_free()
	await tree.process_frame
	loc.call("set_language", "ru")
	_remove_file_if_exists(TEST_SAVE_PATH)
	save_mgr.set("save_path", original_path)
	save_mgr.call("reset_progress")
	save_mgr.call("load_from_disk")


func _test_game_manager_gamepad_menu_and_presentation(tree: SceneTree) -> void:
	var save_mgr: Node = tree.root.get_node_or_null("SaveManager")
	var original_path: String = ""
	if save_mgr != null:
		original_path = str(save_mgr.get("save_path"))
		_remove_file_if_exists(TEST_SAVE_PATH)
		save_mgr.set("save_path", TEST_SAVE_PATH)
		save_mgr.call("reset_progress")

	var main_node: Node = (load(MAIN_SCENE_PATH) as PackedScene).instantiate()
	tree.root.add_child(main_node)
	await tree.process_frame

	# Presentation checks: VignetteOverlay & play_page_turn_3d
	var vignette: TextureRect = main_node.get_node_or_null("UILayer/VignetteOverlay") as TextureRect
	assert_not_null(vignette, "Main must contain UILayer/VignetteOverlay")
	if vignette != null:
		assert_eq(vignette.mouse_filter, Control.MOUSE_FILTER_IGNORE, "VignetteOverlay must ignore mouse")
		assert_lt(float(vignette.z_index), 0.0, "VignetteOverlay z_index must be < 0")
		assert_true(vignette.texture is GradientTexture2D, "VignetteOverlay must use GradientTexture2D")

	assert_true(main_node.has_method("play_page_turn_3d"), "GameManager must expose play_page_turn_3d()")
	assert_true(main_node.has_method("is_page_turning"), "GameManager must expose is_page_turning()")
	main_node.call("play_page_turn_3d")
	assert_true(bool(main_node.call("is_page_turning")), "play_page_turn_3d() must set is_page_turning() = true")
	await tree.create_timer(0.40).timeout
	await tree.process_frame
	assert_false(bool(main_node.call("is_page_turning")), "is_page_turning() must reset to false after flip")

	# Load chapter_1, then trigger gamepad_menu action -> returns to MainMenu
	main_node.call("load_chapter", "chapter_1")
	await tree.process_frame
	assert_false(bool(main_node.call("is_in_menu")), "GameManager must be in gameplay after load_chapter('chapter_1')")

	assert_true(main_node.has_method("handle_gamepad_menu_action"), "GameManager must expose handle_gamepad_menu_action()")
	if main_node.has_method("handle_gamepad_menu_action"):
		main_node.call("handle_gamepad_menu_action")
		await tree.process_frame
		await tree.physics_frame
		assert_true(bool(main_node.call("is_in_menu")), "gamepad_menu action during chapter must return to MainMenu")
		assert_eq(main_node.call("get_current_chapter"), null, "Current chapter must be unloaded after gamepad_menu")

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


func _collect_visible_labels(root: Node) -> PackedStringArray:
	var out := PackedStringArray()
	if root == null or not is_instance_valid(root):
		return out
	if root is Control and not (root as Control).visible:
		return out
	if root is Label:
		out.append((root as Label).text)
	for child: Node in root.get_children():
		out.append_array(_collect_visible_labels(child))
	return out


func _assert_font_safe(text: String, ctx: String) -> void:
	for bad: String in FORBIDDEN_GLYPHS:
		assert_false(text.contains(bad), "%s must not contain unsupported glyph '%s'" % [ctx, bad])


func _remove_file_if_exists(virtual_path: String) -> void:
	if FileAccess.file_exists(virtual_path):
		DirAccess.remove_absolute(virtual_path)
