class_name TestCase
extends RefCounted

var _passed: int = 0
var _failed: int = 0
var _errors: Array[String] = []


func run_tests(_tree: SceneTree) -> void:
	pass


func assert_true(condition: bool, message: String = "") -> void:
	if condition:
		_passed += 1
	else:
		_record_failure("Expected true, got false", message)


func assert_false(condition: bool, message: String = "") -> void:
	if not condition:
		_passed += 1
	else:
		_record_failure("Expected false, got true", message)


func assert_eq(actual: Variant, expected: Variant, message: String = "") -> void:
	var equal: bool = false
	if (actual is int or actual is float) and (expected is int or expected is float):
		equal = actual == expected
	elif (actual is String or actual is StringName) and (expected is String or expected is StringName):
		equal = String(actual) == String(expected)
	elif typeof(actual) == typeof(expected):
		equal = actual == expected

	if equal:
		_passed += 1
	else:
		_record_failure("Expected %s, got %s" % [str(expected), str(actual)], message)


func assert_approx(actual: float, expected: float, tolerance: float = 0.001, message: String = "") -> void:
	if absf(actual - expected) <= tolerance:
		_passed += 1
	else:
		_record_failure(
			"Expected approx %s (+-%s), got %s" % [str(expected), str(tolerance), str(actual)],
			message
		)


func assert_gt(actual: float, threshold: float, message: String = "") -> void:
	if actual > threshold:
		_passed += 1
	else:
		_record_failure("Expected %s > %s" % [str(actual), str(threshold)], message)


func assert_lt(actual: float, threshold: float, message: String = "") -> void:
	if actual < threshold:
		_passed += 1
	else:
		_record_failure("Expected %s < %s" % [str(actual), str(threshold)], message)


func assert_not_null(value: Variant, message: String = "") -> void:
	if value != null:
		_passed += 1
	else:
		_record_failure("Expected non-null value, got null", message)


func get_results() -> Dictionary:
	return {
		"passed": _passed,
		"failed": _failed,
		"errors": _errors.duplicate(),
	}


func _record_failure(detail: String, message: String) -> void:
	_failed += 1
	if message.is_empty():
		_errors.append(detail)
	else:
		_errors.append("%s (%s)" % [message, detail])
