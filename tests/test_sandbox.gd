extends TestCase

const SANDBOX_SCENE_PATH: String = "res://scenes/chapters/sandbox.tscn"
const SANDBOX_CONTROLLER_PATH: String = "res://scripts/core/sandbox_controller.gd"
const TEST_BLUEPRINT_PATH: String = "user://test_blueprint.json"


func run_tests(tree: SceneTree) -> void:
	await _test_sandbox_mode(tree)


func _test_sandbox_mode(tree: SceneTree) -> void:
	assert_true(
		ResourceLoader.exists(SANDBOX_CONTROLLER_PATH),
		"SandboxController script must exist at %s" % SANDBOX_CONTROLLER_PATH
	)
	assert_true(
		ResourceLoader.exists(SANDBOX_SCENE_PATH),
		"Sandbox scene must exist at %s" % SANDBOX_SCENE_PATH
	)
	if not ResourceLoader.exists(SANDBOX_CONTROLLER_PATH) or not ResourceLoader.exists(SANDBOX_SCENE_PATH):
		return

	var controller_script: GDScript = load(SANDBOX_CONTROLLER_PATH) as GDScript
	assert_not_null(controller_script, "SandboxController script must load as GDScript")
	if controller_script != null:
		var const_map: Dictionary = controller_script.get_script_constant_map()
		assert_eq(
			int(const_map.get("MAX_SPAWNED_OBJECTS", -1)),
			60,
			"SandboxController.MAX_SPAWNED_OBJECTS must equal 60"
		)

	var packed: Resource = load(SANDBOX_SCENE_PATH)
	assert_true(packed is PackedScene, "sandbox.tscn must load as PackedScene")
	if not (packed is PackedScene):
		return

	var sandbox: Node3D = (packed as PackedScene).instantiate() as Node3D
	assert_not_null(sandbox, "sandbox.tscn must instantiate as Node3D")
	if sandbox == null:
		return

	tree.root.add_child(sandbox)
	await tree.process_frame

	assert_not_null(sandbox.get_script(), "Sandbox root must have SandboxController script attached")
	assert_eq(str(sandbox.get("chapter_id")), "sandbox", "Sandbox chapter_id must be 'sandbox'")

	# 1. All 9 laws active
	var expected_laws: Array[String] = [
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
	for law: String in expected_laws:
		assert_true(
			PhysicsLaws.is_law_active(law),
			"PhysicsLaws.active_laws in Sandbox must include '%s'" % law
		)
	assert_eq(PhysicsLaws.active_laws.size(), 9, "Sandbox must activate all 9 physics laws")

	# 2. Core scene nodes & textured materials check
	var hero: HeroBall = sandbox.call("get_hero") as HeroBall if sandbox.has_method("get_hero") else null
	var cam: Camera3D = sandbox.call("get_camera") as Camera3D if sandbox.has_method("get_camera") else null
	var goal: Variant = sandbox.call("get_goal") if sandbox.has_method("get_goal") else null
	assert_not_null(hero, "Sandbox must contain a HeroBall (get_hero() != null)")
	assert_not_null(cam, "Sandbox must contain a Camera3D (get_camera() != null)")
	assert_eq(goal, null, "Sandbox must not require a GoalFlag (get_goal() == null)")

	var meshes: Array[MeshInstance3D] = []
	var invalid_transforms: Array[String] = []
	_collect_meshes_and_transforms(sandbox, meshes, invalid_transforms)
	assert_eq(invalid_transforms.size(), 0, "Sandbox must have zero non-finite transforms: %s" % str(invalid_transforms))
	assert_gt(float(meshes.size()), 0.0, "Sandbox must contain MeshInstance3D nodes")
	var untextured: Array[String] = []
	for mesh_node: MeshInstance3D in meshes:
		var mat: Material = _get_effective_material(mesh_node)
		var has_tex: bool = mat is StandardMaterial3D and (mat as StandardMaterial3D).albedo_texture != null
		if not has_tex:
			untextured.append(str(mesh_node.get_path()))
	assert_eq(
		untextured.size(),
		0,
		"Every MeshInstance3D in sandbox.tscn must have albedo_texture != null; untextured: %s" % str(untextured)
	)

	# 3. Catalog IDs and labels (13 prefabs)
	var expected_catalog: Array[String] = [
		"steel_ball",
		"destructible_block",
		"domino_tile",
		"bouncy_eraser",
		"magnet_coil",
		"pendulum",
		"ruler_catapult",
		"fluid_tank",
		"buoyant_raft",
		"laser_emitter",
		"optic_mirror",
		"thermal_vent",
		"timed_gate",
	]
	assert_true(sandbox.has_method("get_catalog_ids"), "SandboxController must define get_catalog_ids()")
	var raw_ids: PackedStringArray = sandbox.call("get_catalog_ids") if sandbox.has_method("get_catalog_ids") else PackedStringArray()
	var actual_ids: Array[String] = []
	for item_id: String in raw_ids:
		actual_ids.append(item_id)
	assert_eq(actual_ids, expected_catalog, "get_catalog_ids() must return all 13 catalog IDs")

	var expected_new_labels: Dictionary = {
		"fluid_tank": "Резервуар воды",
		"buoyant_raft": "Плот",
		"laser_emitter": "Лазер",
		"optic_mirror": "Зеркало",
		"thermal_vent": "Поток воздуха",
		"timed_gate": "Хроно-шлюз",
	}
	for item_id: String in expected_catalog:
		var label: String = str(sandbox.call("get_catalog_label", item_id)) if sandbox.has_method("get_catalog_label") else ""
		assert_false(label.is_empty(), "get_catalog_label('%s') must return a non-empty Russian label" % item_id)
		if expected_new_labels.has(item_id):
			assert_eq(label, str(expected_new_labels[item_id]), "get_catalog_label('%s') must match expected label" % item_id)

	# 4. select_item & selected_item_changed
	var selected_events: Array[String] = []
	if sandbox.has_signal("selected_item_changed"):
		sandbox.connect("selected_item_changed", func(item_id: String) -> void:
			selected_events.append(item_id)
		)
	if sandbox.has_method("select_item"):
		sandbox.call("select_item", "magnet_coil")
	assert_eq(str(sandbox.get("selected_item_id")), "magnet_coil", "select_item() must update selected_item_id")
	assert_eq(selected_events.size(), 1, "select_item() must emit selected_item_changed once")
	if selected_events.size() == 1:
		assert_eq(selected_events[0], "magnet_coil", "selected_item_changed must carry 'magnet_coil'")

	# 5. spawn_at_world_pos for all 13 items + XY clamping + Z=0 + object_spawned signal + metadata
	var spawned_events: Array[Dictionary] = []
	if sandbox.has_signal("object_spawned"):
		sandbox.connect("object_spawned", func(node: Node3D, total_count: int) -> void:
			spawned_events.append({"node": node, "count": total_count})
		)

	var spawn_positions: Array[Vector3] = [
		Vector3(-50.0, 25.0, 4.2),   # tests clamping to (-16.5, 10.5, 0)
		Vector3(50.0, -4.0, -3.5),   # tests clamping to (16.5, 0.5, 0)
		Vector3(-4.0, 2.5, 1.25),
		Vector3(-1.0, 1.0, -0.8),
		Vector3(2.0, 1.0, 0.5),
		Vector3(5.0, 8.0, -1.5),
		Vector3(8.5, 1.2, 2.0),
		Vector3(-10.0, 3.0, 1.1),    # fluid_tank
		Vector3(-10.0, 4.5, -2.4),   # buoyant_raft
		Vector3(11.0, 2.2, 0.9),     # laser_emitter
		Vector3(14.0, 2.2, -1.8),    # optic_mirror
		Vector3(-6.0, 3.0, 1.4),     # thermal_vent
		Vector3(6.5, 0.5, -0.9),     # timed_gate
	]

	for i: int in range(expected_catalog.size()):
		var item_id: String = expected_catalog[i]
		var target_pos: Vector3 = spawn_positions[i]
		var spawned: Node3D = sandbox.call("spawn_at_world_pos", target_pos, item_id) as Node3D if sandbox.has_method("spawn_at_world_pos") else null
		assert_not_null(spawned, "spawn_at_world_pos must spawn '%s'" % item_id)
		if spawned != null:
			assert_eq(str(spawned.get_meta("sandbox_item_id", "")), item_id, "Spawned '%s' must carry sandbox_item_id meta" % item_id)
			assert_lt(absf(spawned.global_position.z), 0.01, "Spawned '%s' must stay on XY plane (z ~= 0)" % item_id)
			assert_true(
				spawned.global_position.x >= -16.5 - 0.001 and spawned.global_position.x <= 16.5 + 0.001,
				"Spawned '%s' X must be clamped to [-16.5, 16.5] (got %f)" % [item_id, spawned.global_position.x]
			)
			assert_true(
				spawned.global_position.y >= 0.5 - 0.001 and spawned.global_position.y <= 10.5 + 0.001,
				"Spawned '%s' Y must be clamped to [0.5, 10.5] (got %f)" % [item_id, spawned.global_position.y]
			)
			if i == 0:
				assert_approx(spawned.global_position.x, -16.5, 0.01, "Out-of-bounds left X must clamp to -16.5")
				assert_approx(spawned.global_position.y, 10.5, 0.01, "Out-of-bounds top Y must clamp to 10.5")
			elif i == 1:
				assert_approx(spawned.global_position.x, 16.5, 0.01, "Out-of-bounds right X must clamp to 16.5")
				assert_approx(spawned.global_position.y, 0.5, 0.01, "Out-of-bounds bottom Y must clamp to 0.5")

		var count_now: int = int(sandbox.call("get_spawned_count")) if sandbox.has_method("get_spawned_count") else -1
		assert_eq(count_now, i + 1, "get_spawned_count() must increment to %d" % (i + 1))

	await tree.physics_frame
	assert_eq(spawned_events.size(), 13, "Spawning 13 items must emit object_spawned 13 times")
	if spawned_events.size() == 13:
		assert_eq(int(spawned_events[12]["count"]), 13, "Last object_spawned total_count must be 13")

	# Verify screen_to_play_plane returns valid z == 0 world point
	if sandbox.has_method("screen_to_play_plane"):
		var world_pt: Vector3 = sandbox.call("screen_to_play_plane", Vector2(640.0, 360.0))
		assert_true(is_finite(world_pt.x) and is_finite(world_pt.y) and is_finite(world_pt.z), "screen_to_play_plane must return finite coordinates")
		assert_lt(absf(world_pt.z), 0.01, "screen_to_play_plane must project onto z = 0 plane")

	# 6. FIFO limit enforcement: spawn 70 items -> <= 60 and oldest evicted
	if sandbox.has_method("clear_sheet"):
		sandbox.call("clear_sheet")
		await tree.process_frame

	var fifo_nodes: Array[Node3D] = []
	for i: int in range(70):
		var px: float = -15.0 + float(i % 15) * 2.0
		var py: float = 2.0 + float(int(i / 15)) * 1.5
		var node: Node3D = sandbox.call("spawn_at_world_pos", Vector3(px, py, 0.0), "destructible_block") as Node3D
		if node != null:
			fifo_nodes.append(node)
	await tree.process_frame
	await tree.process_frame

	var capped_count: int = int(sandbox.call("get_spawned_count")) if sandbox.has_method("get_spawned_count") else -1
	assert_true(capped_count <= 60, "Spawning 70 items must enforce get_spawned_count() <= 60 (got %d)" % capped_count)
	assert_eq(capped_count, 60, "Spawning 70 items must leave exactly 60 items via FIFO eviction")
	for i: int in range(10):
		assert_false(is_instance_valid(fifo_nodes[i]), "Oldest spawned item #%d must be freed by FIFO eviction" % i)
	for i: int in range(10, 70):
		assert_true(is_instance_valid(fifo_nodes[i]), "Recent spawned item #%d must stay alive" % i)

	# 7. Pause & unpause simulation: freezes RigidBody3Ds, preserves velocities, allows spawning while paused, pauses timer
	if sandbox.has_method("clear_sheet"):
		sandbox.call("clear_sheet")
		await tree.process_frame

	var pause_events: Array[bool] = []
	if sandbox.has_signal("simulation_pause_changed"):
		sandbox.connect("simulation_pause_changed", func(paused: bool) -> void:
			pause_events.append(paused)
		)

	var ball: RigidBody3D = sandbox.call("spawn_at_world_pos", Vector3(0.0, 5.0, 0.0), "steel_ball") as RigidBody3D
	assert_not_null(ball, "Spawned steel_ball must be a RigidBody3D")
	if hero != null and ball != null:
		hero.linear_velocity = Vector3(3.5, 1.5, 0.0)
		hero.angular_velocity = Vector3(0.0, 0.0, -2.0)
		ball.linear_velocity = Vector3(-2.5, 1.0, 0.0)
		ball.angular_velocity = Vector3(0.0, 0.0, 1.5)
		await tree.physics_frame

		var pre_pause_hero_vel: Vector3 = hero.linear_velocity
		var pre_pause_ball_vel: Vector3 = ball.linear_velocity
		var pre_pause_hero_pos: Vector3 = hero.global_position
		var pre_pause_ball_pos: Vector3 = ball.global_position
		var pre_pause_time: float = float(sandbox.call("get_elapsed_time")) if sandbox.has_method("get_elapsed_time") else 0.0

		sandbox.call("set_simulation_paused", true)
		assert_true(bool(sandbox.get("simulation_paused")), "simulation_paused must be true after set_simulation_paused(true)")
		assert_true(bool(sandbox.call("_is_timer_paused")), "_is_timer_paused() must return true while paused")
		assert_true(hero.freeze, "HeroBall must be frozen when simulation is paused")
		assert_true(ball.freeze, "Spawned SteelBall must be frozen when simulation is paused")

		# Spawning while paused must still succeed and freeze the newly spawned body
		var paused_block: RigidBody3D = sandbox.call("spawn_at_world_pos", Vector3(4.0, 6.0, 0.0), "destructible_block") as RigidBody3D
		assert_not_null(paused_block, "Must allow spawning destructible_block while paused")
		if paused_block != null:
			assert_true(paused_block.freeze, "RigidBody3D spawned while paused must immediately be frozen")

		for _i: int in range(10):
			await tree.physics_frame
			await tree.process_frame

		assert_approx(hero.global_position.x, pre_pause_hero_pos.x, 0.005, "HeroBall X must remain frozen while paused")
		assert_approx(hero.global_position.y, pre_pause_hero_pos.y, 0.005, "HeroBall Y must remain frozen while paused")
		assert_approx(ball.global_position.x, pre_pause_ball_pos.x, 0.005, "SteelBall X must remain frozen while paused")
		assert_approx(ball.global_position.y, pre_pause_ball_pos.y, 0.005, "SteelBall Y must remain frozen while paused")
		var during_pause_time: float = float(sandbox.call("get_elapsed_time")) if sandbox.has_method("get_elapsed_time") else 0.0
		assert_approx(during_pause_time, pre_pause_time, 0.001, "Chapter timer must not advance while simulation is paused")

		sandbox.call("set_simulation_paused", false)
		assert_false(bool(sandbox.get("simulation_paused")), "simulation_paused must be false after unpausing")
		assert_false(bool(sandbox.call("_is_timer_paused")), "_is_timer_paused() must return false after unpausing")
		assert_false(hero.freeze, "HeroBall must unfreeze on resume")
		assert_false(ball.freeze, "SteelBall must unfreeze on resume")
		if paused_block != null:
			assert_false(paused_block.freeze, "Block spawned while paused must unfreeze on resume")

		assert_approx(hero.linear_velocity.x, pre_pause_hero_vel.x, 0.01, "HeroBall X velocity must be preserved across pause/unpause")
		assert_approx(hero.linear_velocity.y, pre_pause_hero_vel.y, 0.01, "HeroBall Y velocity must be preserved across pause/unpause")
		assert_approx(ball.linear_velocity.x, pre_pause_ball_vel.x, 0.01, "SteelBall X velocity must be preserved across pause/unpause")
		assert_approx(ball.linear_velocity.y, pre_pause_ball_vel.y, 0.01, "SteelBall Y velocity must be preserved across pause/unpause")
		assert_eq(pause_events, [true, false], "simulation_pause_changed must emit [true, false]")

	# 8. clear_sheet removes spawned items + debris and resets HeroBall to hero_start_pos
	var cleared_count: Dictionary = {"n": 0}
	if sandbox.has_signal("sheet_cleared"):
		sandbox.connect("sheet_cleared", func() -> void:
			cleared_count["n"] = int(cleared_count["n"]) + 1
		)

	# Create debris by shattering a spawned block with heavy hero
	var break_block: DestructibleBlock = sandbox.call("spawn_at_world_pos", Vector3(2.5, 0.55, 0.0), "destructible_block") as DestructibleBlock
	if hero != null and break_block != null:
		PhysicsLaws.hero_mass = 8.0
		hero.linear_velocity = Vector3(14.0, 0.0, 0.0)
		hero.previous_linear_velocity = Vector3(14.0, 0.0, 0.0)
		hero.global_position = Vector3(1.1, 0.55, 0.0)
		for _i: int in range(25):
			await tree.physics_frame
			if DestructibleBlock.get_active_debris_count() > 0:
				break
	assert_true(DestructibleBlock.get_active_debris_count() > 0, "Shattering spawned block must produce active debris before clear_sheet()")

	if hero != null:
		hero.global_position = Vector3(6.0, 3.0, 0.0)
		hero.linear_velocity = Vector3(4.0, 2.0, 0.0)

	sandbox.call("clear_sheet")
	await tree.process_frame
	await tree.physics_frame

	assert_eq(int(sandbox.call("get_spawned_count")), 0, "clear_sheet() must remove all spawned items")
	assert_eq(DestructibleBlock.get_active_debris_count(), 0, "clear_sheet() must clear all DestructibleBlock debris")
	assert_eq(int(cleared_count["n"]), 1, "clear_sheet() must emit sheet_cleared")
	assert_true(is_instance_valid(hero), "clear_sheet() must keep HeroBall alive")
	if hero != null:
		var start_pos: Vector3 = sandbox.get("hero_start_pos")
		assert_approx(hero.global_position.x, start_pos.x, 0.02, "clear_sheet() must reset HeroBall X to hero_start_pos")
		assert_approx(hero.global_position.y, start_pos.y, 0.02, "clear_sheet() must reset HeroBall Y to hero_start_pos")
		assert_approx(hero.linear_velocity.length(), 0.0, 0.05, "clear_sheet() must zero HeroBall velocity")

	# 9. Presets (3 physical stands: laser_range, archimedes_sub, chain_reaction)
	assert_true(sandbox.has_method("get_preset_ids"), "SandboxController must define get_preset_ids()")
	assert_true(sandbox.has_method("load_preset"), "SandboxController must define load_preset()")
	if sandbox.has_method("get_preset_ids") and sandbox.has_method("load_preset"):
		var preset_ids: PackedStringArray = sandbox.call("get_preset_ids")
		assert_eq(
			Array(preset_ids),
			["laser_range", "archimedes_sub", "chain_reaction"],
			"get_preset_ids() must return ['laser_range', 'archimedes_sub', 'chain_reaction']"
		)

		var expected_preset_items: Dictionary = {
			"laser_range": ["laser_emitter", "optic_mirror", "destructible_block"],
			"archimedes_sub": ["fluid_tank", "buoyant_raft", "steel_ball"],
			"chain_reaction": ["ruler_catapult", "pendulum", "bouncy_eraser", "domino_tile", "magnet_coil"],
		}
		var spawn_container: Node3D = sandbox.get_node_or_null("SpawnContainer") as Node3D
		for pid: String in ["laser_range", "archimedes_sub", "chain_reaction"]:
			PhysicsLaws.gravity = -12.0
			var loaded_count: int = int(sandbox.call("load_preset", pid))
			await tree.process_frame
			if pid == "laser_range":
				assert_approx(PhysicsLaws.gravity, PhysicsLaws.DEFAULT_GRAVITY, 0.01, "load_preset('laser_range') must reset leftover laws to defaults")
			assert_gt(float(loaded_count), 0.0, "load_preset('%s') must spawn > 0 objects" % pid)
			assert_eq(int(sandbox.call("get_spawned_count")), loaded_count, "get_spawned_count() must match load_preset('%s') return value" % pid)

			var found_ids: Array[String] = []
			if spawn_container != null:
				for child: Node in spawn_container.get_children():
					if child is Node3D and not child.is_queued_for_deletion():
						var n3d := child as Node3D
						assert_lt(absf(n3d.global_position.z), 0.01, "Preset '%s' child '%s' must stay on XY plane (z ~= 0)" % [pid, child.name])
						assert_true(
							n3d.global_position.x >= -16.5 - 0.001 and n3d.global_position.x <= 16.5 + 0.001,
							"Preset '%s' child X must be within [-16.5, 16.5]" % pid
						)
						assert_true(
							n3d.global_position.y >= 0.5 - 0.001 and n3d.global_position.y <= 10.5 + 0.001,
							"Preset '%s' child Y must be within [0.5, 10.5]" % pid
						)
						var meta_id: String = str(n3d.get_meta("sandbox_item_id", ""))
						if not meta_id.is_empty() and not found_ids.has(meta_id):
							found_ids.append(meta_id)
			for req_id: String in expected_preset_items[pid]:
				assert_true(found_ids.has(req_id), "Preset '%s' must spawn '%s'" % [pid, req_id])

		var invalid_count: int = int(sandbox.call("load_preset", "nonexistent_preset"))
		assert_eq(invalid_count, 0, "load_preset() with unknown id must return 0")

	# 10. Blueprint save & load on temporary user://test_blueprint.json
	assert_true(sandbox.has_method("save_blueprint"), "SandboxController must define save_blueprint()")
	assert_true(sandbox.has_method("load_blueprint"), "SandboxController must define load_blueprint()")
	if sandbox.has_method("save_blueprint") and sandbox.has_method("load_blueprint"):
		if FileAccess.file_exists(TEST_BLUEPRINT_PATH):
			DirAccess.remove_absolute(TEST_BLUEPRINT_PATH)
		sandbox.call("clear_sheet")
		await tree.process_frame

		PhysicsLaws.gravity = -6.0
		PhysicsLaws.wind_power = 14.0
		PhysicsLaws.time_scale = 0.5
		sandbox.call("spawn_at_world_pos", Vector3(-3.0, 2.5, 0.0), "thermal_vent")
		sandbox.call("spawn_at_world_pos", Vector3(4.5, 1.0, 0.0), "timed_gate")
		sandbox.call("spawn_at_world_pos", Vector3(7.5, 3.0, 0.0), "steel_ball")
		await tree.process_frame

		var saved_bp: bool = bool(sandbox.call("save_blueprint", TEST_BLUEPRINT_PATH))
		assert_true(saved_bp, "save_blueprint() must return true")
		assert_true(FileAccess.file_exists(TEST_BLUEPRINT_PATH), "Blueprint JSON file must exist on disk after save_blueprint()")

		sandbox.call("clear_sheet")
		PhysicsLaws.reset_to_defaults()
		await tree.process_frame
		assert_eq(int(sandbox.call("get_spawned_count")), 0, "clear_sheet() must empty spawned count before load_blueprint()")

		var restored_count: int = int(sandbox.call("load_blueprint", TEST_BLUEPRINT_PATH))
		await tree.process_frame
		assert_eq(restored_count, 3, "load_blueprint() must restore all 3 saved objects")
		assert_eq(int(sandbox.call("get_spawned_count")), 3, "get_spawned_count() must equal 3 after load_blueprint()")
		assert_approx(PhysicsLaws.gravity, -6.0, 0.05, "load_blueprint() must restore gravity == -6.0")
		assert_approx(PhysicsLaws.wind_power, 14.0, 0.05, "load_blueprint() must restore wind_power == 14.0")
		assert_approx(PhysicsLaws.time_scale, 0.5, 0.02, "load_blueprint() must restore time_scale == 0.5")

		var bp_container: Node3D = sandbox.get_node_or_null("SpawnContainer") as Node3D
		if bp_container != null:
			var bp_items: Dictionary = {}
			for child: Node in bp_container.get_children():
				if child is Node3D and not child.is_queued_for_deletion():
					var mid: String = str(child.get_meta("sandbox_item_id", ""))
					bp_items[mid] = (child as Node3D).global_position
			assert_true(bp_items.has("thermal_vent"), "Loaded blueprint must include thermal_vent")
			assert_true(bp_items.has("timed_gate"), "Loaded blueprint must include timed_gate")
			assert_true(bp_items.has("steel_ball"), "Loaded blueprint must include steel_ball")
			if bp_items.has("thermal_vent"):
				assert_approx((bp_items["thermal_vent"] as Vector3).x, -3.0, 0.02, "Restored thermal_vent X must match")
			if bp_items.has("timed_gate"):
				assert_approx((bp_items["timed_gate"] as Vector3).x, 4.5, 0.02, "Restored timed_gate X must match")

		if FileAccess.file_exists(TEST_BLUEPRINT_PATH):
			DirAccess.remove_absolute(TEST_BLUEPRINT_PATH)

	# Cleanup cleanly
	DestructibleBlock.clear_all_debris()
	sandbox.queue_free()
	await tree.process_frame
	await tree.physics_frame
	PhysicsLaws.reset_to_defaults()
	if tree.root != null and tree.root.world_3d != null:
		PhysicsLaws.apply_to_world(tree.root.world_3d)


func _collect_meshes_and_transforms(
	node: Node,
	meshes: Array[MeshInstance3D],
	invalid_transforms: Array[String]
) -> void:
	if node is Node3D:
		var t: Transform3D = (node as Node3D).transform
		if not t.is_finite():
			invalid_transforms.append(str(node.get_path()))
	if node is MeshInstance3D:
		meshes.append(node as MeshInstance3D)
	for child: Node in node.get_children():
		_collect_meshes_and_transforms(child, meshes, invalid_transforms)


func _get_effective_material(mesh_node: MeshInstance3D) -> Material:
	if mesh_node.material_override != null:
		return mesh_node.material_override
	if mesh_node.mesh != null and mesh_node.mesh.get_surface_count() > 0:
		var surf_mat: Material = mesh_node.get_surface_override_material(0)
		if surf_mat != null:
			return surf_mat
		return mesh_node.mesh.surface_get_material(0)
	return null
