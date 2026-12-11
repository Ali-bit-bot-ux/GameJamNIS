extends TestCase


func run_tests(_tree: SceneTree) -> void:
	var rendering_method: String = str(ProjectSettings.get_setting("rendering/renderer/rendering_method", ""))
	assert_eq(rendering_method, "gl_compatibility", "Desktop renderer should be gl_compatibility")

	var mobile_rendering_method: String = str(ProjectSettings.get_setting("rendering/renderer/rendering_method.mobile", ""))
	assert_eq(mobile_rendering_method, "gl_compatibility", "Mobile renderer should be gl_compatibility")

	var physics_fps: int = int(ProjectSettings.get_setting("physics/common/physics_ticks_per_second", 0))
	assert_eq(physics_fps, 60, "Physics ticks per second should be 60")

	var expected_actions: Dictionary = {
		"move_left": [KEY_A, KEY_LEFT],
		"move_right": [KEY_D, KEY_RIGHT],
		"jump": [KEY_SPACE, KEY_W, KEY_UP],
		"restart_level": [KEY_R],
		"toggle_vectors": [KEY_V],
		"reset_laws": [KEY_F],
	}
	for action_name: String in expected_actions.keys():
		assert_true(InputMap.has_action(action_name), "InputMap should have action '%s'" % action_name)
		if InputMap.has_action(action_name):
			var events: Array[InputEvent] = InputMap.action_get_events(action_name)
			var bound_keys: Array[int] = []
			for event: InputEvent in events:
				if event is InputEventKey:
					var key_event: InputEventKey = event as InputEventKey
					var code: int = key_event.physical_keycode if key_event.physical_keycode != KEY_NONE else key_event.keycode
					bound_keys.append(code)
			var expected_keys: Array = expected_actions[action_name]
			for expected_key: Variant in expected_keys:
				assert_true(
					bound_keys.has(int(expected_key)),
					"Action '%s' should bind key %s (bound: %s)" % [action_name, str(expected_key), str(bound_keys)]
				)

	var expected_layers: Dictionary = {
		1: "World",
		2: "Hero",
		3: "DynamicProps",
		4: "Destructible",
		5: "Debris",
		6: "Triggers",
		7: "Magnets",
	}
	for layer_index: int in expected_layers.keys():
		var setting_path: String = "layer_names/3d_physics/layer_%d" % layer_index
		var actual_name: String = str(ProjectSettings.get_setting(setting_path, ""))
		assert_eq(actual_name, expected_layers[layer_index], "3D physics layer %d name mismatch" % layer_index)
