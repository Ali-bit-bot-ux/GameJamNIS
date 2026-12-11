extends TestCase

const HERO_SCENE_PATH: String = "res://scenes/prefabs/hero_ball.tscn"
const THERMAL_VENT_SCENE_PATH: String = "res://scenes/prefabs/thermal_vent.tscn"
const TIMED_GATE_SCENE_PATH: String = "res://scenes/prefabs/timed_gate.tscn"
const VFX_MANAGER_SCRIPT_PATH: String = "res://scripts/core/vfx_manager.gd"
const AUDIO_MANAGER_SCRIPT_PATH: String = "res://scripts/core/audio_manager.gd"
const GAME_HUD_SCENE_PATH: String = "res://scenes/ui/game_hud.tscn"
const VECTOR_OVERLAY_SCRIPT_PATH: String = "res://scripts/ui/force_vector_overlay.gd"
const SANDBOX_SCENE_PATH: String = "res://scenes/chapters/sandbox.tscn"
const DESTRUCTIBLE_SCRIPT_PATH: String = "res://scripts/entities/destructible_block.gd"
const TEST_SAVE_PATH: String = "user://test_aero_chrono_save.json"


func run_tests(tree: SceneTree) -> void:
	await _test_thermal_vent_and_hero(tree)
	await _test_timed_gate_and_time_scale(tree)
	await _test_vfx_and_audio_juice(tree)
	await _test_hud_laws_8_9_and_wind_vector(tree)


func _create_arena(tree: SceneTree, with_floor: bool = true) -> Node3D:
	PhysicsLaws.reset_to_defaults()
	if tree.root != null and tree.root.world_3d != null:
		PhysicsLaws.apply_to_world(tree.root.world_3d)
	_clear_debris_pool()

	var arena := Node3D.new()
	arena.name = "AeroChronoTestArena"
	tree.root.add_child(arena)

	if with_floor:
		var floor_body := StaticBody3D.new()
		floor_body.name = "TestFloor"
		floor_body.collision_layer = 1
		floor_body.collision_mask = 0
		floor_body.position = Vector3(0.0, -0.5, 0.0)
		var floor_col := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(80.0, 1.0, 4.0)
		floor_col.shape = box
		floor_body.add_child(floor_col)
		arena.add_child(floor_body)

	return arena


func _cleanup_arena(tree: SceneTree, arena: Node3D) -> void:
	_clear_debris_pool()
	if is_instance_valid(arena):
		arena.queue_free()
	await tree.process_frame
	await tree.physics_frame
	PhysicsLaws.reset_to_defaults()
	if tree.root != null and tree.root.world_3d != null:
		PhysicsLaws.apply_to_world(tree.root.world_3d)


func _step_physics(tree: SceneTree, frames: int) -> void:
	for _i: int in range(frames):
		await tree.physics_frame


func _instantiate_prefab(path: String) -> Node:
	var packed: PackedScene = load(path) as PackedScene
	if packed == null:
		return null
	return packed.instantiate()


func _clear_debris_pool() -> void:
	if ResourceLoader.exists(DESTRUCTIBLE_SCRIPT_PATH):
		var script_res: GDScript = load(DESTRUCTIBLE_SCRIPT_PATH) as GDScript
		if script_res != null and script_res.has_method("clear_all_debris"):
			script_res.call("clear_all_debris")


func _test_thermal_vent_and_hero(tree: SceneTree) -> void:
	var arena: Node3D = await _create_arena(tree, true)
	var vent: Area3D = _instantiate_prefab(THERMAL_VENT_SCENE_PATH) as Area3D
	var hero: RigidBody3D = _instantiate_prefab(HERO_SCENE_PATH) as RigidBody3D
	assert_not_null(vent, "ThermalVent prefab should instantiate")
	assert_not_null(hero, "HeroBall prefab should instantiate")
	if vent == null or hero == null:
		if vent != null:
			vent.queue_free()
		if hero != null:
			hero.queue_free()
		await _cleanup_arena(tree, arena)
		return

	assert_not_null(vent.get_script(), "ThermalVent prefab must have thermal_vent.gd script attached")
	if vent.get_script() == null:
		vent.queue_free()
		hero.queue_free()
		await _cleanup_arena(tree, arena)
		return

	arena.add_child(vent)
	vent.global_position = Vector3(0.0, 2.6, 0.0) # Y spans [0.0, 5.2]
	arena.add_child(hero)
	hero.global_position = Vector3(0.0, 1.0, 0.0)

	# 1. Light hero (m=0.75) in strong upward wind (W=16.0) at g=9.8 -> rises significantly
	PhysicsLaws.gravity = 9.8
	PhysicsLaws.hero_mass = 0.75
	PhysicsLaws.wind_power = 16.0
	await _step_physics(tree, 4)

	var wind_force_raw: Variant = hero.get("current_wind_force")
	assert_true(wind_force_raw is Vector3, "HeroBall must expose current_wind_force: Vector3")
	if wind_force_raw is Vector3:
		assert_gt((wind_force_raw as Vector3).y, 10.0, "HeroBall.current_wind_force.y must be positive and strong inside ThermalVent at W=16.0")

	var start_y_up: float = hero.global_position.y
	await _step_physics(tree, 20)
	assert_gt(hero.global_position.y, start_y_up + 0.5, "Light hero (m=0.75) inside ThermalVent (W=16.0) must rise upward")

	# 2. Heavy hero (m=9.0) with weaker wind (W=10.0) -> gravity dominates and hero falls down
	hero.linear_velocity = Vector3.ZERO
	hero.global_position = Vector3(0.0, 4.0, 0.0)
	PhysicsLaws.hero_mass = 9.0
	PhysicsLaws.wind_power = 10.0
	await _step_physics(tree, 3)
	var start_y_down: float = hero.global_position.y
	await _step_physics(tree, 24)
	assert_lt(hero.global_position.y, start_y_down - 0.4, "Heavy hero (m=9.0) with W=10.0 must fall downward")

	# 3. Leaving ThermalVent resets current_wind_force to Vector3.ZERO
	PhysicsLaws.hero_mass = 0.75
	PhysicsLaws.wind_power = 16.0
	hero.linear_velocity = Vector3.ZERO
	hero.global_position = Vector3(0.0, 2.0, 0.0)
	await _step_physics(tree, 4)
	var inside_force: Variant = hero.get("current_wind_force")
	if inside_force is Vector3:
		assert_gt((inside_force as Vector3).length(), 1.0, "current_wind_force must be non-zero inside ThermalVent")

	hero.global_position = Vector3(12.0, 2.0, 0.0)
	hero.linear_velocity = Vector3.ZERO
	await _step_physics(tree, 5)
	var outside_force: Variant = hero.get("current_wind_force")
	if outside_force is Vector3:
		assert_approx((outside_force as Vector3).length(), 0.0, 0.001, "current_wind_force must reset to Vector3.ZERO after leaving ThermalVent")

	# 4. Removing ThermalVent while hero is inside also resets current_wind_force to Vector3.ZERO
	hero.global_position = Vector3(0.0, 2.0, 0.0)
	hero.linear_velocity = Vector3.ZERO
	await _step_physics(tree, 4)
	var inside_before_free: Variant = hero.get("current_wind_force")
	if inside_before_free is Vector3:
		assert_gt((inside_before_free as Vector3).length(), 1.0, "current_wind_force must be non-zero before ThermalVent removal")

	vent.queue_free()
	await tree.process_frame
	await _step_physics(tree, 2)
	var after_free_force: Variant = hero.get("current_wind_force")
	if after_free_force is Vector3:
		assert_approx((after_free_force as Vector3).length(), 0.0, 0.001, "current_wind_force must reset to Vector3.ZERO when ThermalVent exits tree")

	await _cleanup_arena(tree, arena)


func _test_timed_gate_and_time_scale(tree: SceneTree) -> void:
	var arena: Node3D = await _create_arena(tree, false)
	var gate: Node3D = _instantiate_prefab(TIMED_GATE_SCENE_PATH) as Node3D
	assert_not_null(gate, "TimedGate prefab should instantiate")
	if gate == null:
		await _cleanup_arena(tree, arena)
		return

	assert_not_null(gate.get_script(), "TimedGate prefab must have timed_gate.gd script attached")
	if gate.get_script() == null:
		gate.queue_free()
		await _cleanup_arena(tree, arena)
		return

	gate.set("cycle_period", 3.2)
	gate.set("open_duration", 0.6)
	gate.set("phase_offset", 0.0)
	arena.add_child(gate)
	await tree.process_frame

	assert_true(gate.has_method("is_gate_open"), "TimedGate must expose is_gate_open()")
	assert_true(gate.has_method("get_cycle_progress"), "TimedGate must expose get_cycle_progress()")
	assert_true(gate.has_method("reset_gate"), "TimedGate must expose reset_gate()")

	# Active phase at start (pos_in_cycle = 0.0 < 0.6) -> open
	PhysicsLaws.time_scale = 1.0
	gate.call("reset_gate")
	await _step_physics(tree, 2)
	assert_true(bool(gate.call("is_gate_open")), "TimedGate must be open during active phase (pos_in_cycle < open_duration)")

	# Advance past open_duration (0.6s -> ~45 physics frames = 0.75s at 60Hz) -> closed
	await _step_physics(tree, 45)
	assert_false(bool(gate.call("is_gate_open")), "TimedGate must close once pos_in_cycle >= open_duration")

	# Verify time_scale scaling: 0.25x is ~4x slower, 2.0x is ~2x faster than 1.0x
	gate.set("cycle_period", 10.0)
	gate.set("open_duration", 2.0)

	PhysicsLaws.time_scale = 1.0
	gate.call("reset_gate")
	var p1_start: float = float(gate.call("get_cycle_progress"))
	await _step_physics(tree, 12)
	var dp_1: float = float(gate.call("get_cycle_progress")) - p1_start
	assert_gt(dp_1, 0.005, "TimedGate cycle progress must advance at time_scale = 1.0")

	PhysicsLaws.time_scale = 0.25
	gate.call("reset_gate")
	var p025_start: float = float(gate.call("get_cycle_progress"))
	await _step_physics(tree, 12)
	var dp_025: float = float(gate.call("get_cycle_progress")) - p025_start
	assert_approx(dp_025 / dp_1, 0.25, 0.03, "TimedGate progress at time_scale=0.25 must be ~4x smaller than at 1.0")

	PhysicsLaws.time_scale = 2.0
	gate.call("reset_gate")
	var p2_start: float = float(gate.call("get_cycle_progress"))
	await _step_physics(tree, 12)
	var dp_2: float = float(gate.call("get_cycle_progress")) - p2_start
	assert_approx(dp_2 / dp_1, 2.0, 0.08, "TimedGate progress at time_scale=2.0 must be ~2x larger than at 1.0")

	await _cleanup_arena(tree, arena)


func _test_vfx_and_audio_juice(tree: SceneTree) -> void:
	# 1. VFXManager new burst methods
	var vfx_script: GDScript = load(VFX_MANAGER_SCRIPT_PATH) as GDScript
	assert_not_null(vfx_script, "vfx_manager.gd must load")
	if vfx_script != null:
		var vfx_mgr: Node3D = vfx_script.new() as Node3D
		tree.root.add_child(vfx_mgr)
		await tree.process_frame

		assert_true(vfx_mgr.has_method("spawn_water_splash"), "VFXManager must expose spawn_water_splash()")
		assert_true(vfx_mgr.has_method("spawn_laser_spark"), "VFXManager must expose spawn_laser_spark()")
		assert_true(vfx_mgr.has_method("spawn_wind_gust"), "VFXManager must expose spawn_wind_gust()")

		if vfx_mgr.has_method("spawn_water_splash") and vfx_mgr.has_method("spawn_laser_spark") and vfx_mgr.has_method("spawn_wind_gust"):
			var p_water: Variant = vfx_mgr.call("spawn_water_splash", Vector3(0.0, 1.5, 0.0))
			var p_laser: Variant = vfx_mgr.call("spawn_laser_spark", Vector3(2.0, 1.0, 0.0))
			var p_wind: Variant = vfx_mgr.call("spawn_wind_gust", Vector3(-1.0, 2.0, 0.0), Vector2(0.0, 1.0))

			for p_var: Variant in [p_water, p_laser, p_wind]:
				assert_true(p_var is CPUParticles3D, "Juice VFX spawners must return valid CPUParticles3D")
				if p_var is CPUParticles3D:
					var cpu_p: CPUParticles3D = p_var as CPUParticles3D
					assert_true(cpu_p.one_shot, "Juice CPUParticles3D must have one_shot = true")
					assert_true(cpu_p.emitting, "Juice CPUParticles3D must be emitting")
					assert_not_null(cpu_p.get_node_or_null("CleanupTimer"), "Juice CPUParticles3D must have CleanupTimer child")

		vfx_mgr.queue_free()
		await tree.process_frame

	# 2. AudioManager water_splash + ambient music loop + SaveManager sync
	var audio_mgr: Node = tree.root.get_node_or_null("AudioManager")
	var save_mgr: Node = tree.root.get_node_or_null("SaveManager")
	assert_not_null(audio_mgr, "AudioManager autoload must exist")
	assert_not_null(save_mgr, "SaveManager autoload must exist")
	if audio_mgr == null or save_mgr == null:
		return

	var sound_names_var: Variant = audio_mgr.call("get_sound_names")
	if sound_names_var is PackedStringArray:
		assert_true((sound_names_var as PackedStringArray).has("water_splash"), "AudioManager must include 'water_splash' in SOUND_NAMES")

	var splash_stream: Variant = audio_mgr.call("get_stream", "water_splash")
	assert_true(splash_stream is AudioStreamWAV, "get_stream('water_splash') must return AudioStreamWAV")
	if splash_stream is AudioStreamWAV:
		var wav: AudioStreamWAV = splash_stream as AudioStreamWAV
		assert_eq(wav.format, AudioStreamWAV.FORMAT_16_BITS, "water_splash must be 16-bit")
		assert_eq(wav.mix_rate, 22050, "water_splash must be 22050 Hz")
		assert_false(wav.stereo, "water_splash must be mono")
		assert_gt(float(wav.data.size()), 0.0, "water_splash must have non-empty PCM data")

	assert_true(audio_mgr.has_method("get_music_stream"), "AudioManager must expose get_music_stream()")
	assert_true(audio_mgr.has_method("set_music_enabled"), "AudioManager must expose set_music_enabled()")
	assert_true(audio_mgr.has_method("is_music_enabled"), "AudioManager must expose is_music_enabled()")

	if audio_mgr.has_method("get_music_stream"):
		var music_var: Variant = audio_mgr.call("get_music_stream")
		assert_true(music_var is AudioStreamWAV, "get_music_stream() must return AudioStreamWAV")
		if music_var is AudioStreamWAV:
			var m_wav: AudioStreamWAV = music_var as AudioStreamWAV
			assert_eq(m_wav.format, AudioStreamWAV.FORMAT_16_BITS, "Music stream must be 16-bit")
			assert_eq(m_wav.mix_rate, 22050, "Music stream must be 22050 Hz")
			assert_false(m_wav.stereo, "Music stream must be mono")
			assert_eq(m_wav.loop_mode, AudioStreamWAV.LOOP_FORWARD, "Music stream must have LOOP_FORWARD enabled")
			assert_gt(float(m_wav.loop_end), 22050.0, "Music stream loop_end must be > 1 second of samples")

	if audio_mgr.has_method("set_music_enabled") and audio_mgr.has_method("is_music_enabled"):
		var original_path: String = str(save_mgr.get("save_path"))
		_remove_file_if_exists(TEST_SAVE_PATH)
		save_mgr.set("save_path", TEST_SAVE_PATH)
		save_mgr.call("reset_progress")

		# Default music_enabled == true
		assert_true(bool(save_mgr.call("get_setting", "music_enabled", false)), "SaveManager default music_enabled must be true")

		# AudioManager -> SaveManager sync
		audio_mgr.call("set_music_enabled", false)
		await tree.process_frame
		assert_false(bool(audio_mgr.call("is_music_enabled")), "set_music_enabled(false) must update is_music_enabled()")
		assert_false(bool(save_mgr.call("get_setting", "music_enabled", true)), "set_music_enabled(false) must sync to SaveManager")

		# SaveManager -> AudioManager sync
		save_mgr.call("set_setting", "music_enabled", true)
		await tree.process_frame
		assert_true(bool(audio_mgr.call("is_music_enabled")), "SaveManager music_enabled=true must sync back to AudioManager")

		_remove_file_if_exists(TEST_SAVE_PATH)
		save_mgr.set("save_path", original_path)
		save_mgr.call("reset_progress")
		save_mgr.call("load_from_disk")


func _test_hud_laws_8_9_and_wind_vector(tree: SceneTree) -> void:
	var packed_hud: PackedScene = load(GAME_HUD_SCENE_PATH) as PackedScene
	assert_not_null(packed_hud, "game_hud.tscn must load")
	if packed_hud == null:
		return

	var hud: Control = packed_hud.instantiate() as Control
	tree.root.add_child(hud)
	await tree.process_frame

	# 1. chapter_7: wind_power ([8]) visible & KEY_8 works
	PhysicsLaws.reset_to_defaults()
	PhysicsLaws.configure_for_chapter("chapter_7")
	await tree.process_frame

	var row_w: Control = hud.call("get_law_row", "wind_power") as Control
	assert_not_null(row_w, "HUD must provide row for wind_power")
	if row_w != null:
		assert_true(row_w.visible, "wind_power row must be visible in chapter_7")
		var title_w: Label = row_w.find_child("TitleLabel", true, false) as Label
		if title_w != null:
			assert_true(title_w.text.begins_with("[8]"), "wind_power TitleLabel must start with [8]")

	var ev_8 := InputEventKey.new()
	ev_8.keycode = KEY_8
	ev_8.pressed = true
	hud.call("_unhandled_key_input", ev_8)
	await tree.process_frame
	assert_approx(PhysicsLaws.wind_power, 16.0, 0.5, "KEY_8 in chapter_7 must toggle wind_power from 0.0 to 16.0")
	hud.call("_unhandled_key_input", ev_8)
	await tree.process_frame
	assert_approx(PhysicsLaws.wind_power, -12.0, 0.5, "Second KEY_8 must cycle wind_power from 16.0 to -12.0")
	hud.call("_unhandled_key_input", ev_8)
	await tree.process_frame
	assert_approx(PhysicsLaws.wind_power, 0.0, 0.5, "Third KEY_8 must cycle wind_power from -12.0 to 0.0")

	# 2. chapter_8: time_scale ([9]) visible & KEY_9 works
	PhysicsLaws.reset_to_defaults()
	PhysicsLaws.configure_for_chapter("chapter_8")
	await tree.process_frame

	var row_dt: Control = hud.call("get_law_row", "time_scale") as Control
	assert_not_null(row_dt, "HUD must provide row for time_scale")
	if row_dt != null:
		assert_true(row_dt.visible, "time_scale row must be visible in chapter_8")
		var title_dt: Label = row_dt.find_child("TitleLabel", true, false) as Label
		if title_dt != null:
			assert_true(title_dt.text.begins_with("[9]"), "time_scale TitleLabel must start with [9]")

	var ev_9 := InputEventKey.new()
	ev_9.keycode = KEY_9
	ev_9.pressed = true
	hud.call("_unhandled_key_input", ev_9)
	await tree.process_frame
	assert_approx(PhysicsLaws.time_scale, 1.8, 0.05, "KEY_9 in chapter_8 must cycle time_scale from 1.0 to 1.8")
	hud.call("_unhandled_key_input", ev_9)
	await tree.process_frame
	assert_approx(PhysicsLaws.time_scale, 0.25, 0.05, "Second KEY_9 must cycle time_scale from 1.8 to 0.25")
	hud.call("_unhandled_key_input", ev_9)
	await tree.process_frame
	assert_approx(PhysicsLaws.time_scale, 1.0, 0.05, "Third KEY_9 must cycle time_scale from 0.25 to 1.0")

	# 3. sandbox: all 9 laws visible & MarginCard fits within 1280x720 and 844x390 (including expanded on 844x390)
	var all_nine: Array[String] = [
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
	PhysicsLaws.configure_for_chapter("sandbox")
	await tree.process_frame
	for law_name: String in all_nine:
		var r: Control = hud.call("get_law_row", law_name) as Control
		assert_not_null(r, "Sandbox HUD must provide row '%s'" % law_name)
		if r != null:
			assert_true(r.visible, "Sandbox HUD must display law '%s'" % law_name)

	var margin_card: Control = hud.get_node_or_null("MarginCard") as Control
	assert_not_null(margin_card, "HUD must contain MarginCard")
	if margin_card != null:
		for vp_size: Vector2 in [Vector2(1280.0, 720.0), Vector2(844.0, 390.0)]:
			hud.size = vp_size
			hud.call("update_responsive_layout", vp_size)
			await tree.process_frame
			var rect: Rect2 = margin_card.get_global_rect()
			assert_true(rect.position.x >= 0.0, "MarginCard left must stay inside %s" % str(vp_size))
			assert_true(rect.position.y >= 0.0, "MarginCard top must stay inside %s" % str(vp_size))
			assert_true(rect.end.x <= vp_size.x + 1.0, "MarginCard right must stay inside %s" % str(vp_size))
			assert_true(rect.end.y <= vp_size.y + 1.0, "MarginCard bottom must stay inside %s" % str(vp_size))

		hud.size = Vector2(844.0, 390.0)
		hud.call("_set_formulas_collapsed_state", false, true)
		await tree.process_frame
		var exp_rect: Rect2 = margin_card.get_global_rect()
		assert_true(exp_rect.position.y >= 0.0, "Expanded MarginCard top must stay inside 844x390")
		assert_true(exp_rect.end.x <= 845.0, "Expanded MarginCard right must stay inside 844x390")
		assert_true(exp_rect.end.y <= 391.0, "Expanded MarginCard bottom must stay inside 844x390")
		hud.set("_user_toggled_collapse", false)

	hud.queue_free()
	await tree.process_frame

	# 4. ForceVectorOverlay returns "Fw" when hero.current_wind_force is non-zero
	var sb_packed: PackedScene = load(SANDBOX_SCENE_PATH) as PackedScene
	var overlay_script: GDScript = load(VECTOR_OVERLAY_SCRIPT_PATH) as GDScript
	if sb_packed != null and overlay_script != null:
		var sb: Node3D = sb_packed.instantiate() as Node3D
		tree.root.add_child(sb)
		await tree.process_frame

		var overlay: Control = overlay_script.new() as Control
		tree.root.add_child(overlay)
		await tree.process_frame
		overlay.call("bind_chapter", sb)

		var hero: Node = sb.call("get_hero")
		assert_not_null(hero, "Sandbox must provide hero for ForceVectorOverlay Fw test")
		if hero != null:
			hero.set("current_wind_force", Vector3(0.0, 44.0, 0.0))
			var vecs: Array = overlay.call("compute_active_vectors")
			var fw_entry: Dictionary = {}
			for entry: Variant in vecs:
				if entry is Dictionary and str((entry as Dictionary).get("id", "")) == "Fw":
					fw_entry = entry as Dictionary
					break
			assert_false(fw_entry.is_empty(), "ForceVectorOverlay.compute_active_vectors() must include 'Fw' when hero.current_wind_force is non-zero")

		overlay.queue_free()
		DestructibleBlock.clear_all_debris()
		sb.queue_free()
		await tree.process_frame
		await tree.physics_frame

	PhysicsLaws.reset_to_defaults()


func _remove_file_if_exists(virtual_path: String) -> void:
	if FileAccess.file_exists(virtual_path):
		DirAccess.remove_absolute(virtual_path)
