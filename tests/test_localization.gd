extends TestCase

const LOCALIZATION_SCRIPT_PATH: String = "res://scripts/core/localization.gd"
const TEST_SAVE_PATH: String = "user://test_localization_save.json"
const FORBIDDEN_GLYPHS: Array[String] = ["→", "←", "↑", "▾", "▸", "∝", "★", "☆", "•"]


func run_tests(tree: SceneTree) -> void:
	await _test_localization_autoload_and_keys(tree)
	await _test_localization_switching_and_save_sync(tree)
	await _test_en_formula_readout_and_force_vector_localization(tree)


func _test_localization_autoload_and_keys(tree: SceneTree) -> void:
	assert_true(ResourceLoader.exists(LOCALIZATION_SCRIPT_PATH), "localization.gd must exist")
	var loc: Node = tree.root.get_node_or_null("Localization")
	assert_not_null(loc, "Localization autoload must be registered in project.godot")
	if loc == null:
		return

	assert_true(loc.has_signal("language_changed"), "Localization must define signal language_changed")
	assert_true(loc.has_method("set_language"), "Localization must define set_language()")
	assert_true(loc.has_method("get_language"), "Localization must define get_language()")
	assert_true(loc.has_method("tr_key"), "Localization must define tr_key()")
	assert_true(loc.has_method("has_key"), "Localization must define has_key()")
	assert_true(loc.has_method("get_all_keys"), "Localization must define get_all_keys()")

	var save_mgr: Node = tree.root.get_node_or_null("SaveManager")
	assert_not_null(save_mgr, "SaveManager autoload required")
	if save_mgr == null:
		return

	var original_path: String = str(save_mgr.get("save_path"))
	_remove_file_if_exists(TEST_SAVE_PATH)
	save_mgr.set("save_path", TEST_SAVE_PATH)
	save_mgr.call("reset_progress")
	await tree.process_frame

	assert_eq(str(loc.call("get_language")), "ru", "Default language must be 'ru'")

	var ru_keys_var: Variant = loc.call("get_all_keys")
	assert_true(ru_keys_var is PackedStringArray, "get_all_keys() must return PackedStringArray")
	var ru_keys: PackedStringArray = ru_keys_var as PackedStringArray
	assert_gt(float(ru_keys.size()), 60.0, "Localization must contain comprehensive translation keys")

	var required_keys: Array[String] = [
		"menu.title",
		"menu.subtitle",
		"menu.sound_on",
		"menu.sound_off",
		"menu.music_on",
		"menu.music_off",
		"menu.vectors_on",
		"menu.vectors_off",
		"menu.touch_auto",
		"menu.touch_on",
		"menu.touch_off",
		"menu.journal",
		"menu.settings",
		"menu.prologue",
		"menu.prologue_first",
		"menu.open",
		"menu.close",
		"chapter_0.title",
		"chapter_0.desc",
		"chapter_1.title",
		"chapter_8.title",
		"chapter_9.title",
		"chapter_10.title",
		"chapter_11.title",
		"sandbox.title",
		"daily_challenge.title",
		"hud.menu",
		"hud.vectors_on",
		"hud.vectors_off",
		"hud.sound_on",
		"hud.sound_off",
		"hud.norm",
		"hud.restart",
		"hud.formulas_show",
		"hud.formulas_hide",
		"hud.hint",
		"hud.no_hints",
		"hud.controls_hint",
		"hud.oob_toast",
		"law.gravity.title",
		"law.elasticity.title",
		"law.friction.title",
		"law.hero_mass.title",
		"law.magnetic_field.title",
		"law.fluid_density.title",
		"law.mirror_angle.title",
		"law.wind_power.title",
		"law.time_scale.title",
		"results.solved",
		"results.next_chapter",
		"results.to_sandbox",
		"results.replay",
		"results.menu",
		"results.time",
		"results.best_time",
		"results.grade",
		"results.switches",
		"results.flawless",
		"journal.title",
		"journal.summary",
		"settings.title",
		"settings.music_vol",
		"settings.sfx_vol",
		"settings.large_font_on",
		"settings.large_font_off",
		"settings.colorblind_on",
		"settings.colorblind_off",
		"settings.language",
		"settings.reset_progress",
		"settings.reset_confirm",
		"settings.yes",
		"settings.no",
		"chapter_0.note_0",
		"chapter_0.note_1",
		"chapter_0.hint_0",
		"chapter_0.hint_1",
		"unit.n",
		"unit.mps",
		"unit.mps2",
		"unit.kg",
		"unit.kgmps",
		"unit.tesla",
		"unit.density",
		"formula.off",
		"formula.attract",
		"formula.repel",
		"formula.mirror_turn",
		"formula.fric_sym",
		"formula.dt_label",
		"vector.friction",
	]

	for req_key: String in required_keys:
		assert_true(bool(loc.call("has_key", req_key)), "Localization must have key '%s'" % req_key)

	for key: String in ru_keys:
		var ru_val: String = str(loc.call("tr_key", key))
		assert_false(ru_val.is_empty(), "RU translation for '%s' must not be empty" % key)
		_assert_font_safe(ru_val, "RU[%s]" % key)

	loc.call("set_language", "en")
	await tree.process_frame
	var en_keys: PackedStringArray = loc.call("get_all_keys") as PackedStringArray
	var ru_sorted: Array = Array(ru_keys)
	var en_sorted: Array = Array(en_keys)
	ru_sorted.sort()
	en_sorted.sort()
	assert_eq(en_sorted, ru_sorted, "RU and EN dictionaries must have identical key sets")

	for key: String in en_keys:
		var en_val: String = str(loc.call("tr_key", key))
		assert_false(en_val.is_empty(), "EN translation for '%s' must not be empty" % key)
		_assert_font_safe(en_val, "EN[%s]" % key)

	loc.call("set_language", "ru")
	await tree.process_frame
	_remove_file_if_exists(TEST_SAVE_PATH)
	save_mgr.set("save_path", original_path)
	save_mgr.call("reset_progress")
	save_mgr.call("load_from_disk")


func _test_localization_switching_and_save_sync(tree: SceneTree) -> void:
	var loc: Node = tree.root.get_node_or_null("Localization")
	var save_mgr: Node = tree.root.get_node_or_null("SaveManager")
	if loc == null or save_mgr == null:
		return

	var original_path: String = str(save_mgr.get("save_path"))
	_remove_file_if_exists(TEST_SAVE_PATH)
	save_mgr.set("save_path", TEST_SAVE_PATH)
	save_mgr.call("reset_progress")
	await tree.process_frame

	var events: Array[String] = []
	var cb: Callable = func(lang: String) -> void:
		events.append(lang)
	loc.connect("language_changed", cb)

	var ru_title: String = str(loc.call("tr_key", "menu.title"))
	loc.call("set_language", "en")
	await tree.process_frame

	assert_eq(str(loc.call("get_language")), "en", "set_language('en') must switch active language to 'en'")
	assert_eq(str(save_mgr.call("get_setting", "language", "ru")), "en", "set_language('en') must sync 'language' to SaveManager")
	assert_true(events.has("en"), "set_language('en') must emit language_changed('en')")

	var en_title: String = str(loc.call("tr_key", "menu.title"))
	assert_true(en_title != ru_title, "EN menu.title must differ from RU menu.title")

	# Fallback for missing key
	assert_eq(str(loc.call("tr_key", "nonexistent.key", "fallback_val")), "fallback_val", "tr_key must return fallback for missing key")

	# Invalid language ignored
	loc.call("set_language", "xx")
	await tree.process_frame
	assert_eq(str(loc.call("get_language")), "en", "Invalid language code must be ignored")

	# SaveManager -> Localization sync
	save_mgr.call("set_setting", "language", "ru")
	await tree.process_frame
	assert_eq(str(loc.call("get_language")), "ru", "SaveManager.set_setting('language', 'ru') must sync to Localization")
	assert_true(events.has("ru"), "SaveManager language update must emit language_changed('ru')")

	loc.disconnect("language_changed", cb)
	_remove_file_if_exists(TEST_SAVE_PATH)
	save_mgr.set("save_path", original_path)
	save_mgr.call("reset_progress")
	save_mgr.call("load_from_disk")


func _test_en_formula_readout_and_force_vector_localization(tree: SceneTree) -> void:
	var loc: Node = tree.root.get_node_or_null("Localization")
	var save_mgr: Node = tree.root.get_node_or_null("SaveManager")
	if loc == null or save_mgr == null:
		return

	var original_path: String = str(save_mgr.get("save_path"))
	_remove_file_if_exists(TEST_SAVE_PATH)
	save_mgr.set("save_path", TEST_SAVE_PATH)
	save_mgr.call("reset_progress")
	await tree.process_frame

	loc.call("set_language", "en")
	await tree.process_frame

	PhysicsLaws.reset_to_defaults()
	PhysicsLaws.configure_for_chapter("sandbox")
	var all_laws: Array[String] = [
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
	for law_name: String in all_laws:
		var readout: Dictionary = PhysicsLaws.get_formula_readout(law_name, 4.0, 19.6)
		for field: String in ["symbol", "formula", "value_text", "unit"]:
			var txt: String = str(readout.get(field, ""))
			assert_false(_contains_cyrillic(txt), "EN readout %s.%s must not contain Cyrillic (got '%s')" % [law_name, field, txt])
			_assert_font_safe(txt, "EN readout %s.%s" % [law_name, field])

	# Verify magnetic_field modes and formula hacks in EN contain zero Cyrillic
	for b_val: float in [-1.0, 0.0, 1.0]:
		PhysicsLaws.magnetic_field = b_val
		var mag_ro: Dictionary = PhysicsLaws.get_formula_readout("magnetic_field", 4.0, 19.6)
		assert_false(_contains_cyrillic(str(mag_ro.get("formula", ""))), "EN magnetic_field(%.1f) formula must not contain Cyrillic" % b_val)
		assert_eq(str(mag_ro.get("unit", "")), "T", "EN magnetic_field unit must be 'T'")

	PhysicsLaws.toggle_strike_var("mass_in_gravity")
	assert_false(_contains_cyrillic(str(PhysicsLaws.get_formula_readout("gravity").get("formula", ""))), "EN struck mass_in_gravity must have no Cyrillic")
	PhysicsLaws.toggle_swap_var("gravity_uses_speed")
	assert_false(_contains_cyrillic(str(PhysicsLaws.get_formula_readout("gravity").get("formula", ""))), "EN swapped gravity_uses_speed must have no Cyrillic")
	PhysicsLaws.toggle_strike_var("friction_mu")
	assert_false(_contains_cyrillic(str(PhysicsLaws.get_formula_readout("friction").get("formula", ""))), "EN struck friction_mu must have no Cyrillic")
	PhysicsLaws.toggle_swap_var("mass_uses_magnet")
	assert_false(_contains_cyrillic(str(PhysicsLaws.get_formula_readout("hero_mass").get("formula", ""))), "EN swapped mass_uses_magnet must have no Cyrillic")
	PhysicsLaws.clear_formula_hacks()

	# GameHUD formula label updates immediately on language change
	var hud: GameHUD = (load("res://scenes/ui/game_hud.tscn") as PackedScene).instantiate() as GameHUD
	tree.root.add_child(hud)
	await tree.process_frame
	var g_row: Control = hud.get_law_row("gravity")
	var g_formula_lbl: Label = g_row.find_child("FormulaLabel", true, false) as Label if g_row != null else null
	if g_formula_lbl != null:
		assert_false(_contains_cyrillic(g_formula_lbl.text), "GameHUD gravity formula label must be EN after language switch (got '%s')" % g_formula_lbl.text)
		loc.call("set_language", "ru")
		await tree.process_frame
		assert_true(_contains_cyrillic(g_formula_lbl.text), "GameHUD gravity formula label must switch back to RU (got '%s')" % g_formula_lbl.text)
		loc.call("set_language", "en")
		await tree.process_frame
		assert_false(_contains_cyrillic(g_formula_lbl.text), "GameHUD gravity formula label must refresh immediately on _on_language_changed (got '%s')" % g_formula_lbl.text)
	hud.queue_free()
	await tree.process_frame

	# ForceVectorOverlay friction vector label: "Ff" in EN, "Fтр" in RU
	var ch2: Node3D = (load("res://scenes/chapters/chapter_2.tscn") as PackedScene).instantiate() as Node3D
	tree.root.add_child(ch2)
	await tree.process_frame
	var overlay: ForceVectorOverlay = (load("res://scripts/ui/force_vector_overlay.gd") as GDScript).new() as ForceVectorOverlay
	tree.root.add_child(overlay)
	await tree.process_frame
	overlay.bind_chapter(ch2 as ChapterController)
	var hero: HeroBall = (ch2 as ChapterController).get_hero()
	if hero != null:
		for _i: int in range(15):
			await tree.physics_frame
		hero.linear_velocity = Vector3(3.0, 0.0, 0.0)
		PhysicsLaws.friction = 0.65
		var vecs_en: Array = overlay.compute_active_vectors()
		var found_en: String = ""
		for entry: Variant in vecs_en:
			if entry is Dictionary and str((entry as Dictionary).get("id", "")) == "Fтр":
				found_en = str((entry as Dictionary).get("label", ""))
		assert_eq(found_en, "Ff", "ForceVectorOverlay friction vector label must be 'Ff' in EN mode")

		loc.call("set_language", "ru")
		await tree.process_frame
		var vecs_ru: Array = overlay.compute_active_vectors()
		var found_ru: String = ""
		for entry: Variant in vecs_ru:
			if entry is Dictionary and str((entry as Dictionary).get("id", "")) == "Fтр":
				found_ru = str((entry as Dictionary).get("label", ""))
		assert_eq(found_ru, "Fтр", "ForceVectorOverlay friction vector label must be 'Fтр' in RU mode")

	overlay.queue_free()
	ch2.queue_free()
	await tree.process_frame
	await tree.physics_frame
	PhysicsLaws.reset_to_defaults()
	loc.call("set_language", "ru")
	_remove_file_if_exists(TEST_SAVE_PATH)
	save_mgr.set("save_path", original_path)
	save_mgr.call("reset_progress")
	save_mgr.call("load_from_disk")


func _contains_cyrillic(text: String) -> bool:
	for i: int in range(text.length()):
		var code: int = text.unicode_at(i)
		if (code >= 0x0400 and code <= 0x04FF):
			return true
	return false


func _assert_font_safe(text: String, context_label: String) -> void:
	for bad: String in FORBIDDEN_GLYPHS:
		assert_false(text.contains(bad), "%s must not contain unsupported glyph '%s'" % [context_label, bad])


func _remove_file_if_exists(virtual_path: String) -> void:
	if FileAccess.file_exists(virtual_path):
		DirAccess.remove_absolute(virtual_path)
