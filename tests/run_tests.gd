extends SceneTree


func _initialize() -> void:
	call_deferred("_execute")


func _execute() -> void:
	var test_files: Array[String] = _discover_test_files("res://tests")
	if test_files.is_empty():
		printerr("[ERROR] No test_*.gd files found in res://tests/")
		quit(1)
		return

	var total_passed: int = 0
	var total_failed: int = 0
	var suites_failed: int = 0

	print("=== Running %d test suite(s) ===" % test_files.size())

	for file_path: String in test_files:
		var script_res: Resource = load(file_path)
		if script_res == null or not (script_res is GDScript):
			printerr("[FAIL] %s: failed to load GDScript" % file_path)
			suites_failed += 1
			total_failed += 1
			continue

		var gd_script: GDScript = script_res as GDScript
		if not gd_script.can_instantiate():
			printerr("[FAIL] %s: GDScript cannot be instantiated (compile/parse error)" % file_path)
			suites_failed += 1
			total_failed += 1
			continue
		var instance: Variant = gd_script.new()
		if not (instance is TestCase):
			printerr("[FAIL] %s: must extend TestCase" % file_path)
			suites_failed += 1
			total_failed += 1
			continue

		var test_case: TestCase = instance as TestCase
		await test_case.run_tests(self)

		var results: Dictionary = test_case.get_results()
		var passed: int = int(results.get("passed", 0))
		var failed: int = int(results.get("failed", 0))
		var errors: Array = results.get("errors", [])

		total_passed += passed
		total_failed += failed

		if failed == 0:
			print("[PASS] %s (%d assertions)" % [file_path, passed])
		else:
			suites_failed += 1
			print("[FAIL] %s (%d passed, %d failed)" % [file_path, passed, failed])
			for err: Variant in errors:
				printerr("  - %s" % str(err))

	print("=== Summary: %d passed, %d failed across %d suite(s) ===" % [
		total_passed,
		total_failed,
		test_files.size(),
	])

	if total_failed > 0 or suites_failed > 0:
		quit(1)
	else:
		quit(0)


func _discover_test_files(dir_path: String) -> Array[String]:
	var files: Array[String] = []
	var dir: DirAccess = DirAccess.open(dir_path)
	if dir == null:
		return files

	dir.list_dir_begin()
	var entry: String = dir.get_next()
	while not entry.is_empty():
		if not dir.current_is_dir():
			if entry.begins_with("test_") and entry.ends_with(".gd") and entry != "test_case.gd":
				files.append("%s/%s" % [dir_path, entry])
		entry = dir.get_next()
	dir.list_dir_end()

	files.sort()
	return files
