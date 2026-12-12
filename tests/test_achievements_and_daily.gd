extends TestCase

const TEST_SAVE_PATH: String = "user://test_achievements_daily_save.json"
const DAILY_SCENE_PATH: String = "res://scenes/chapters/daily_challenge.tscn"
const DAILY_SCRIPT_PATH: String = "res://scripts/core/daily_challenge_controller.gd"
const GAME_HUD_SCENE_PATH: String = "res://scenes/ui/game_hud.tscn"
const MAIN_MENU_SCENE_PATH: String = "res://scenes/ui/main_menu.tscn"
const RESULTS_MODAL_SCENE_PATH: String = "res://scenes/ui/results_modal.tscn"

const EXPECTED_ACHIEVEMENT_IDS: Array[String] = [
	"first_step",
	"gravity_tamer",
	"brick_breaker",
	"magician",
	"buoyancy_master",
	"optic_surgeon",
	"wind_rider",
	"exam_ace",
	"formula_hacker",
	"origami_master",
	"ghost_duo",
	"gold_speedrunner",
	"honors_student",
	"professor_margins",
]

const FORBIDDEN_GLYPHS: Array[String] = ["→", "←", "↑", "▾", "▸", "∝", "★", "☆", "•"]


func run_tests(tree: SceneTree) -> void:
	await _test_localization_keys_and_fonts(tree)
	await _test_save_manager_achievements_and_time_trial(tree)
	await _test_save_manager_daily_summary(tree)
	await _test_daily_challenge_scene_determinism(tree)
	await _test_game_hud_red_pen_and_mechanics_unlocks(tree)
	await _test_main_menu_daily_and_journal_tabs(tree)
	await _test_results_modal_rank_and_top_times(tree)


func _test_localization_keys_and_fonts(tree: SceneTree) -> void:
	var loc: Node = tree.root.get_node_or_null("Localization")
	assert_not_null(loc, "Localization autoload must exist")
	if loc == null:
		return

	var save_mgr: Node = tree.root.get_node_or_null("SaveManager")
	var original_path: String = ""
	if save_mgr != null:
		original_path = str(save_mgr.get("save_path"))
		_remove_file_if_exists(TEST_SAVE_PATH)
		save_mgr.set("save_path", TEST_SAVE_PATH)
		save_mgr.call("reset_progress")

	var required_keys: Array[String] = [
		"journal.tab_grades",
		"journal.tab_achievements",
		"journal.unlocked_ratio",
		"menu.daily_challenge",
		"daily.title",
		"daily.subtitle",
		"hud.achievement_unlocked",
		"hud.time_rank_gold",
		"hud.time_rank_silver",
		"hud.time_rank_bronze",
		"hud.top_times",
		"pen.fall_oob",
		"pen.antigrav",
		"pen.heavy_mass",
		"pen.fast_chrono",
		"pen.formula_hack",
		"pen.paper_fold",
		"pen.ghost_play",
		"pen.gold_finish",
	]
	for ach_id: String in EXPECTED_ACHIEVEMENT_IDS:
		required_keys.append("ach.%s.title" % ach_id)
		required_keys.append("ach.%s.desc" % ach_id)

	for lang: String in ["ru", "en"]:
		loc.call("set_language", lang)
		await tree.process_frame
		for k: String in required_keys:
			assert_true(bool(loc.call("has_key", k)), "%s must contain key '%s'" % [lang, k])
			var val: String = str(loc.call("tr_key", k))
			assert_false(val.is_empty(), "%s value for '%s' must not be empty" % [lang, k])
			for bad: String in FORBIDDEN_GLYPHS:
				assert_false(val.contains(bad), "%s[%s] must not contain tofu glyph '%s'" % [lang, k, bad])

	loc.call("set_language", "ru")
	await tree.process_frame
	if save_mgr != null:
		_remove_file_if_exists(TEST_SAVE_PATH)
		save_mgr.set("save_path", original_path)
		save_mgr.call("reset_progress")
		save_mgr.call("load_from_disk")


func _test_save_manager_achievements_and_time_trial(tree: SceneTree) -> void:
	var save_mgr: Node = tree.root.get_node_or_null("SaveManager")
	assert_not_null(save_mgr, "SaveManager autoload must exist")
	if save_mgr == null:
		return

	var original_path: String = str(save_mgr.get("save_path"))
	_remove_file_if_exists(TEST_SAVE_PATH)
	save_mgr.set("save_path", TEST_SAVE_PATH)
	save_mgr.call("reset_progress")

	var save_script: GDScript = load("res://scripts/core/save_manager.gd") as GDScript
	var consts: Dictionary = save_script.get_script_constant_map() if save_script != null else {}
	var order_var: Variant = consts.get("ACHIEVEMENT_ORDER", [])
	var order_arr: Array = order_var as Array if order_var is Array else []
	assert_eq(order_arr.size(), 14, "ACHIEVEMENT_ORDER must have exactly 14 IDs")
	var expected_arr: Array = []
	for ach: String in EXPECTED_ACHIEVEMENT_IDS:
		expected_arr.append(ach)
	assert_eq(order_arr, expected_arr, "ACHIEVEMENT_ORDER must match the 14 specification IDs")

	assert_true(save_mgr.has_signal("achievement_unlocked"), "SaveManager must have achievement_unlocked signal")
	var unlocked_events: Array[String] = []
	var on_ach := func(ach_id: String) -> void:
		unlocked_events.append(ach_id)
	save_mgr.connect("achievement_unlocked", on_ach)

	assert_false(bool(save_mgr.call("is_achievement_unlocked", "first_step")), "Fresh SaveManager must have first_step locked")
	assert_true(bool(save_mgr.call("unlock_achievement", "first_step")), "unlock_achievement('first_step') must return true first time")
	assert_false(bool(save_mgr.call("unlock_achievement", "first_step")), "Duplicate unlock_achievement('first_step') must return false")
	assert_false(bool(save_mgr.call("unlock_achievement", "non_existent_ach")), "Invalid achievement ID must return false")
	assert_true(bool(save_mgr.call("is_achievement_unlocked", "first_step")), "first_step must be unlocked")
	assert_eq(unlocked_events, ["first_step"], "achievement_unlocked must emit once for first_step")

	var summary_list: Array = save_mgr.call("get_achievements_summary") as Array
	assert_eq(summary_list.size(), 14, "get_achievements_summary() must return 14 entries")
	if not summary_list.is_empty() and summary_list[0] is Dictionary:
		var first_entry: Dictionary = summary_list[0] as Dictionary
		assert_eq(str(first_entry.get("id", "")), "first_step", "Summary[0] id must be first_step")
		assert_true(bool(first_entry.get("unlocked", false)), "Summary[0] unlocked must be true")
		assert_eq(str(first_entry.get("title_key", "")), "ach.first_step.title", "Summary[0] title_key mismatch")
		assert_eq(str(first_entry.get("desc_key", "")), "ach.first_step.desc", "Summary[0] desc_key mismatch")

	# Time Trial compute_time_rank checks
	assert_eq(str(save_mgr.call("compute_time_rank", 10.0, 0.0)), "", "compute_time_rank with par<=0 must return ''")
	assert_eq(str(save_mgr.call("compute_time_rank", 14.0, 20.0)), "gold", "14.0 <= 20.0 * 0.72 (14.4) must be gold")
	assert_eq(str(save_mgr.call("compute_time_rank", 18.0, 20.0)), "silver", "18.0 <= 20.0 must be silver")
	assert_eq(str(save_mgr.call("compute_time_rank", 24.0, 20.0)), "bronze", "24.0 > 20.0 must be bronze")

	# Top-3 leaderboard & gold_speedrunner unlock
	save_mgr.call("record_chapter_result", "chapter_1", 25.0, 2, 3, false, 20.0)
	save_mgr.call("record_chapter_result", "chapter_1", 18.0, 3, 2, true, 20.0)
	save_mgr.call("record_chapter_result", "chapter_1", 12.0, 3, 2, true, 20.0)
	save_mgr.call("record_chapter_result", "chapter_1", 15.0, 3, 2, false, 20.0)
	var lb: Dictionary = save_mgr.call("get_time_trial_leaderboard", "chapter_1") as Dictionary
	var top_times: Array = lb.get("top_times", []) as Array
	assert_eq(top_times.size(), 3, "best_times must retain at most top 3 times")
	if top_times.size() == 3:
		assert_approx(float(top_times[0]), 12.0, 0.001, "Top-1 time must be 12.0")
		assert_approx(float(top_times[1]), 15.0, 0.001, "Top-2 time must be 15.0")
		assert_approx(float(top_times[2]), 18.0, 0.001, "Top-3 time must be 18.0")
	assert_eq(str(lb.get("best_rank", "")), "gold", "best_time_rank must be gold")
	assert_true(bool(save_mgr.call("is_achievement_unlocked", "gold_speedrunner")), "Gold rank must unlock gold_speedrunner")
	assert_true(bool(save_mgr.call("is_achievement_unlocked", "gravity_tamer")), "Completing chapter_1 must unlock gravity_tamer")

	# Story achievements, honors_student (3+ 5+), professor_margins (all 12 chapters)
	var story_map: Dictionary = {
		"chapter_2": "brick_breaker",
		"chapter_3": "magician",
		"chapter_4": "buoyancy_master",
		"chapter_5": "optic_surgeon",
		"chapter_6": "wind_rider",
		"chapter_7": "wind_rider",
		"chapter_8": "exam_ace",
		"chapter_9": "formula_hacker",
		"chapter_10": "origami_master",
		"chapter_11": "ghost_duo",
	}
	save_mgr.call("record_chapter_result", "chapter_0", 10.0, 3, 1, true, 18.0)
	save_mgr.call("record_chapter_result", "chapter_2", 20.0, 3, 2, true, 25.0)
	assert_true(bool(save_mgr.call("is_achievement_unlocked", "honors_student")), "3 flawless 3-star chapters (ch0, ch1, ch2) must unlock honors_student")

	for cid: String in story_map.keys():
		save_mgr.call("record_chapter_result", cid, 22.0, 2, 3, false, 25.0)
		var expected_ach: String = str(story_map[cid])
		assert_true(bool(save_mgr.call("is_achievement_unlocked", expected_ach)), "Completing %s must unlock %s" % [cid, expected_ach])

	assert_true(bool(save_mgr.call("is_achievement_unlocked", "professor_margins")), "Completing all 12 chapters (0..11) must unlock professor_margins")

	# Persistence across reset_progress + load_from_disk
	save_mgr.call("save_to_disk")
	save_mgr.call("reset_progress")
	assert_false(bool(save_mgr.call("is_achievement_unlocked", "professor_margins")), "reset_progress must clear in-memory achievements")
	assert_true(bool(save_mgr.call("load_from_disk")), "load_from_disk must succeed")
	assert_true(bool(save_mgr.call("is_achievement_unlocked", "professor_margins")), "load_from_disk must restore unlocked achievements")
	var lb_reloaded: Dictionary = save_mgr.call("get_time_trial_leaderboard", "chapter_1") as Dictionary
	assert_eq((lb_reloaded.get("top_times", []) as Array).size(), 3, "load_from_disk must restore top-3 times")
	assert_eq(str(lb_reloaded.get("best_rank", "")), "gold", "load_from_disk must restore best_time_rank")

	# reset_all_progress clears achievements & top times while keeping settings
	save_mgr.call("set_setting", "muted", true)
	save_mgr.call("reset_all_progress")
	assert_eq((save_mgr.call("get_unlocked_achievements") as Array).size(), 0, "reset_all_progress must clear all achievements")
	assert_eq((save_mgr.call("get_time_trial_leaderboard", "chapter_1").get("top_times", []) as Array).size(), 0, "reset_all_progress must clear top_times")
	assert_true(bool(save_mgr.call("get_setting", "muted", false)), "reset_all_progress must preserve settings")

	save_mgr.disconnect("achievement_unlocked", on_ach)
	_remove_file_if_exists(TEST_SAVE_PATH)
	save_mgr.set("save_path", original_path)
	save_mgr.call("reset_progress")
	save_mgr.call("load_from_disk")


func _test_save_manager_daily_summary(tree: SceneTree) -> void:
	var save_mgr: Node = tree.root.get_node_or_null("SaveManager")
	if save_mgr == null:
		return

	var original_path: String = str(save_mgr.get("save_path"))
	_remove_file_if_exists(TEST_SAVE_PATH)
	save_mgr.set("save_path", TEST_SAVE_PATH)
	save_mgr.call("reset_progress")

	var today_str: String = Time.get_date_string_from_system()
	save_mgr.call("record_daily_result", "2026-12-12", 18.0, "silver")
	save_mgr.call("record_daily_result", today_str, 14.5, "gold")
	save_mgr.call("record_daily_result", today_str, 16.0, "silver")

	var summary: Dictionary = save_mgr.call("get_daily_summary") as Dictionary
	var completed_dates: Array = summary.get("completed_dates", []) as Array
	assert_true(completed_dates.has("2026-12-12"), "completed_dates must contain 2026-12-12")
	assert_true(completed_dates.has(today_str), "completed_dates must contain today_str")
	assert_true(bool(summary.get("today_completed", false)), "today_completed must be true")
	assert_approx(float(summary.get("best_today_time", 0.0)), 14.5, 0.001, "best_today_time must keep fastest 14.5")
	assert_true(int(summary.get("streak", 0)) >= 1, "streak must be >= 1 when today is completed")

	save_mgr.call("reset_progress")
	assert_true(bool(save_mgr.call("load_from_disk")), "load_from_disk must restore daily records")
	var reloaded_summary: Dictionary = save_mgr.call("get_daily_summary") as Dictionary
	assert_true(bool(reloaded_summary.get("today_completed", false)), "reloaded today_completed must be true")
	assert_approx(float(reloaded_summary.get("best_today_time", 0.0)), 14.5, 0.001, "reloaded best_today_time must be 14.5")

	save_mgr.call("reset_all_progress")
	var cleared_summary: Dictionary = save_mgr.call("get_daily_summary") as Dictionary
	assert_false(bool(cleared_summary.get("today_completed", true)), "reset_all_progress must clear daily records")
	assert_eq((cleared_summary.get("completed_dates", []) as Array).size(), 0, "reset_all_progress must clear completed_dates")

	_remove_file_if_exists(TEST_SAVE_PATH)
	save_mgr.set("save_path", original_path)
	save_mgr.call("reset_progress")
	save_mgr.call("load_from_disk")


func _test_daily_challenge_scene_determinism(tree: SceneTree) -> void:
	assert_true(ResourceLoader.exists(DAILY_SCRIPT_PATH), "daily_challenge_controller.gd must exist")
	assert_true(ResourceLoader.exists(DAILY_SCENE_PATH), "daily_challenge.tscn must exist")
	assert_true(
		PhysicsLaws.CHAPTER_LAWS.has("daily_challenge"),
		"PhysicsLaws.CHAPTER_LAWS must contain 'daily_challenge'"
	)
	assert_eq(
		Array(PhysicsLaws.CHAPTER_LAWS.get("daily_challenge", [])),
		["gravity", "elasticity", "friction", "hero_mass", "magnetic_field", "wind_power"],
		"daily_challenge laws mismatch"
	)
	assert_true(
		Array(PhysicsLaws.CHAPTER_LAWS.get("daily_challenge", [])).has("magnetic_field"),
		"daily_challenge laws must include 'magnetic_field' for variant 2 MagnetCoil + SteelBall"
	)

	var gm_script: GDScript = load("res://scripts/core/game_manager.gd") as GDScript
	if gm_script != null:
		var ch_scenes: Dictionary = gm_script.get_script_constant_map().get("CHAPTER_SCENES", {}) as Dictionary
		assert_eq(str(ch_scenes.get("daily_challenge", "")), DAILY_SCENE_PATH, "GameManager.CHAPTER_SCENES must map daily_challenge")

	if not ResourceLoader.exists(DAILY_SCENE_PATH):
		return

	var packed: PackedScene = load(DAILY_SCENE_PATH) as PackedScene
	assert_not_null(packed, "daily_challenge.tscn must load as PackedScene")
	if packed == null:
		return

	var inst_a: Node3D = packed.instantiate() as Node3D
	var inst_b: Node3D = packed.instantiate() as Node3D
	tree.root.add_child(inst_a)
	tree.root.add_child(inst_b)
	await tree.process_frame

	assert_true(inst_a.has_method("set_challenge_date"), "DailyChallengeController must define set_challenge_date()")
	assert_true(inst_a.has_method("get_daily_seed_info"), "DailyChallengeController must define get_daily_seed_info()")
	assert_true(inst_a.has_method("get_daily_layout_signature"), "DailyChallengeController must define get_daily_layout_signature()")

	inst_a.call("set_challenge_date", "2026-12-12")
	inst_b.call("set_challenge_date", "2026-12-12")
	await tree.process_frame

	var info_a: Dictionary = inst_a.call("get_daily_seed_info") as Dictionary
	var info_b: Dictionary = inst_b.call("get_daily_seed_info") as Dictionary
	assert_eq(str(info_a.get("date", "")), "2026-12-12", "seed info date mismatch")
	assert_eq(int(info_a.get("seed", 0)), int(info_b.get("seed", -1)), "Same date must produce identical seed")
	assert_eq(int(info_a.get("variant", -1)), int(info_b.get("variant", -2)), "Same date must produce identical variant")
	assert_gt(float(info_a.get("par_time", 0.0)), 0.0, "par_time must be > 0")

	var sig_a: String = str(inst_a.call("get_daily_layout_signature"))
	var sig_b: String = str(inst_b.call("get_daily_layout_signature"))
	assert_false(sig_a.is_empty(), "Layout signature must not be empty")
	assert_eq(sig_a, sig_b, "Identical dates must produce identical layout signatures")

	inst_b.call("set_challenge_date", "2026-12-13")
	await tree.process_frame
	var sig_other: String = str(inst_b.call("get_daily_layout_signature"))
	assert_true(sig_other != sig_a, "Different date '2026-12-13' must produce a different layout signature")

	var hero_a: Node3D = inst_a.call("get_hero") as Node3D
	var goal_a: Node3D = inst_a.call("get_goal") as Node3D
	assert_not_null(hero_a, "daily_challenge must have HeroBall")
	assert_not_null(goal_a, "daily_challenge must have GoalFlag")
	if hero_a != null:
		assert_approx(hero_a.global_position.x, -14.5, 0.2, "HeroBall must start near x = -14.5")
	if goal_a != null:
		assert_approx(goal_a.global_position.x, 14.5, 0.2, "GoalFlag must sit near x = 14.5")

	var untextured: Array[String] = []
	_check_textured_meshes(inst_a, untextured)
	assert_eq(untextured.size(), 0, "All generated meshes in daily_challenge must have textured StandardMaterial3D: %s" % str(untextured))

	DestructibleBlock.clear_all_debris()
	inst_a.queue_free()
	inst_b.queue_free()
	await tree.process_frame
	await tree.physics_frame
	PhysicsLaws.reset_to_defaults()


func _test_game_hud_red_pen_and_mechanics_unlocks(tree: SceneTree) -> void:
	var save_mgr: Node = tree.root.get_node_or_null("SaveManager")
	var original_path: String = ""
	if save_mgr != null:
		original_path = str(save_mgr.get("save_path"))
		_remove_file_if_exists(TEST_SAVE_PATH)
		save_mgr.set("save_path", TEST_SAVE_PATH)
		save_mgr.call("reset_progress")

	var hud: GameHUD = (load(GAME_HUD_SCENE_PATH) as PackedScene).instantiate() as GameHUD
	tree.root.add_child(hud)
	await tree.process_frame

	assert_true(hud.has_method("show_red_pen_note"), "GameHUD must expose show_red_pen_note()")
	assert_true(hud.has_method("get_last_red_pen_key"), "GameHUD must expose get_last_red_pen_key()")
	assert_true(hud.has_signal("red_pen_note_shown"), "GameHUD must expose red_pen_note_shown signal")

	var red_pen_toast: Control = hud.find_child("RedPenToast", true, false) as Control
	assert_not_null(red_pen_toast, "GameHUD must contain RedPenToast")
	if red_pen_toast != null:
		assert_eq(red_pen_toast.mouse_filter, Control.MOUSE_FILTER_IGNORE, "RedPenToast must have MOUSE_FILTER_IGNORE")

	var shown_keys: Array[String] = []
	hud.connect("red_pen_note_shown", func(k: String) -> void:
		shown_keys.append(k)
	)

	assert_true(bool(hud.call("show_red_pen_note", "pen.antigrav")), "First show_red_pen_note must return true")
	assert_eq(str(hud.call("get_last_red_pen_key")), "pen.antigrav", "get_last_red_pen_key must be pen.antigrav")
	if red_pen_toast != null:
		assert_true(red_pen_toast.visible, "RedPenToast must become visible")
	assert_false(bool(hud.call("show_red_pen_note", "pen.heavy_mass")), "Immediate second call without force must respect cooldown")
	assert_true(bool(hud.call("show_red_pen_note", "pen.heavy_mass", true)), "Call with force=true must bypass cooldown")
	assert_eq(shown_keys, ["pen.antigrav", "pen.heavy_mass"], "red_pen_note_shown must emit for forced calls")

	# Bind chapter_9 to test formula hack unlock & red pen trigger
	var ch9: Node3D = (load("res://scenes/chapters/chapter_9.tscn") as PackedScene).instantiate() as Node3D
	tree.root.add_child(ch9)
	await tree.process_frame
	hud.bind_chapter(ch9 as ChapterController)
	await tree.process_frame

	PhysicsLaws.gravity = -10.0
	await tree.process_frame
	if save_mgr != null:
		assert_true(bool(save_mgr.call("is_achievement_unlocked", "gravity_tamer")), "Antigravity must unlock gravity_tamer immediately")

	PhysicsLaws.toggle_strike_var("mass_in_gravity")
	await tree.process_frame
	if save_mgr != null:
		assert_true(bool(save_mgr.call("is_achievement_unlocked", "formula_hacker")), "Formula hack must unlock formula_hacker immediately")

	ch9.queue_free()
	await tree.process_frame

	# Bind chapter_10 to test origami_master unlock on fold
	var ch10: Node3D = (load("res://scenes/chapters/chapter_10.tscn") as PackedScene).instantiate() as Node3D
	tree.root.add_child(ch10)
	await tree.process_frame
	hud.bind_chapter(ch10 as ChapterController)
	await tree.process_frame
	var fold_ctrl: Node = ch10.find_child("PaperFoldController", true, false)
	if fold_ctrl != null:
		fold_ctrl.call("set_folded", true, true)
		await tree.process_frame
	if save_mgr != null:
		assert_true(bool(save_mgr.call("is_achievement_unlocked", "origami_master")), "Page fold must unlock origami_master immediately")
	ch10.queue_free()
	await tree.process_frame

	# Bind chapter_11 to test ghost_duo unlock on ghost playback
	var ch11: Node3D = (load("res://scenes/chapters/chapter_11.tscn") as PackedScene).instantiate() as Node3D
	tree.root.add_child(ch11)
	await tree.process_frame
	hud.bind_chapter(ch11 as ChapterController)
	await tree.process_frame
	var ghost_ctrl: Node = ch11.find_child("TracingGhostController", true, false)
	if ghost_ctrl != null:
		ghost_ctrl.call("start_recording")
		await tree.physics_frame
		ghost_ctrl.call("stop_recording_and_play", true)
		await tree.process_frame
	if save_mgr != null:
		assert_true(bool(save_mgr.call("is_achievement_unlocked", "ghost_duo")), "Ghost playback must unlock ghost_duo immediately")
	ch11.queue_free()
	await tree.process_frame

	hud.queue_free()
	await tree.process_frame
	await tree.physics_frame
	PhysicsLaws.reset_to_defaults()

	if save_mgr != null:
		_remove_file_if_exists(TEST_SAVE_PATH)
		save_mgr.set("save_path", original_path)
		save_mgr.call("reset_progress")
		save_mgr.call("load_from_disk")


func _test_main_menu_daily_and_journal_tabs(tree: SceneTree) -> void:
	var save_mgr: Node = tree.root.get_node_or_null("SaveManager")
	var original_path: String = ""
	if save_mgr != null:
		original_path = str(save_mgr.get("save_path"))
		_remove_file_if_exists(TEST_SAVE_PATH)
		save_mgr.set("save_path", TEST_SAVE_PATH)
		save_mgr.call("reset_progress")
		save_mgr.call("unlock_achievement", "first_step")

	var menu: Control = (load(MAIN_MENU_SCENE_PATH) as PackedScene).instantiate() as Control
	tree.root.add_child(menu)
	await tree.process_frame

	var daily_btn: Button = menu.find_child("DailyChallengeButton", true, false) as Button
	assert_not_null(daily_btn, "MainMenu must contain DailyChallengeButton")
	var selected: Array[String] = []
	menu.connect("chapter_selected", func(cid: String) -> void:
		selected.append(cid)
	)
	if daily_btn != null:
		daily_btn.emit_signal("pressed")
		await tree.process_frame
	assert_eq(selected, ["daily_challenge"], "DailyChallengeButton must emit chapter_selected('daily_challenge')")

	assert_true(menu.has_method("set_journal_tab"), "MainMenu must expose set_journal_tab()")
	assert_true(menu.has_method("get_journal_tab"), "MainMenu must expose get_journal_tab()")
	menu.call("open_journal")
	await tree.process_frame
	assert_eq(str(menu.call("get_journal_tab")), "grades", "Journal must default to 'grades' tab")

	var tab_ach_btn: Button = menu.find_child("TabAchievementsButton", true, false) as Button
	assert_not_null(tab_ach_btn, "JournalOverlay must contain TabAchievementsButton")
	if tab_ach_btn != null:
		assert_true(tab_ach_btn.text.contains("1/14"), "TabAchievementsButton must display unlocked ratio (1/14), got '%s'" % tab_ach_btn.text)

	menu.call("set_journal_tab", "achievements")
	await tree.process_frame
	assert_eq(str(menu.call("get_journal_tab")), "achievements", "set_journal_tab('achievements') must activate achievements tab")
	var journal_panel: Control = menu.find_child("JournalPanel", true, false) as Control
	if journal_panel != null:
		var labels_txt: String = "\n".join(_collect_visible_labels(journal_panel))
		assert_true(labels_txt.contains("1 / 14") or labels_txt.contains("1/14"), "Achievements tab must show 1 / 14 unlocked ratio")
		assert_true(labels_txt.contains("Первый шаг"), "Achievements tab must list unlocked achievement title")
		for bad: String in FORBIDDEN_GLYPHS:
			assert_false(labels_txt.contains(bad), "Achievements tab must not contain tofu glyph '%s'" % bad)

	menu.call("close_journal")
	menu.queue_free()
	await tree.process_frame

	if save_mgr != null:
		_remove_file_if_exists(TEST_SAVE_PATH)
		save_mgr.set("save_path", original_path)
		save_mgr.call("reset_progress")
		save_mgr.call("load_from_disk")


func _test_results_modal_rank_and_top_times(tree: SceneTree) -> void:
	var modal: Control = (load(RESULTS_MODAL_SCENE_PATH) as PackedScene).instantiate() as Control
	tree.root.add_child(modal)
	await tree.process_frame

	var top_times: Array[float] = [12.4, 15.0, 18.2]
	modal.call("show_results", "daily_challenge", "Задача дня", 12.4, 3, 12.4, 2, true, "gold", top_times)
	await tree.process_frame

	var next_btn: Button = modal.find_child("NextButton", true, false) as Button
	if next_btn != null:
		assert_false(next_btn.visible, "ResultsModal NextButton must be hidden for daily_challenge")

	var texts: String = "\n".join(_collect_visible_labels(modal))
	assert_true(texts.contains("ЗОЛОТО") or texts.contains("GOLD"), "ResultsModal must display Gold time trial rank")
	assert_true(texts.contains("12.4"), "ResultsModal must display top-3 times")

	modal.queue_free()
	await tree.process_frame


func _check_textured_meshes(root: Node, out_untextured: Array[String]) -> void:
	if root is MeshInstance3D:
		var mi: MeshInstance3D = root as MeshInstance3D
		var mat: Material = mi.get_surface_override_material(0)
		if mat == null and mi.mesh != null and mi.mesh.get_surface_count() > 0:
			mat = mi.mesh.surface_get_material(0)
		if not (mat is StandardMaterial3D) or (mat as StandardMaterial3D).albedo_texture == null:
			out_untextured.append(str(mi.name))
	for child: Node in root.get_children():
		_check_textured_meshes(child, out_untextured)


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


func _remove_file_if_exists(virtual_path: String) -> void:
	if FileAccess.file_exists(virtual_path):
		DirAccess.remove_absolute(virtual_path)
