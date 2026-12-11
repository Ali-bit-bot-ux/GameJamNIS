extends TestCase

const HERO_SCENE_PATH: String = "res://scenes/prefabs/hero_ball.tscn"
const BLOCK_SCENE_PATH: String = "res://scenes/prefabs/destructible_block.tscn"
const ERASER_SCENE_PATH: String = "res://scenes/prefabs/bouncy_eraser.tscn"
const MAGNET_SCENE_PATH: String = "res://scenes/prefabs/magnet_coil.tscn"
const METAL_BEAM_SCENE_PATH: String = "res://scenes/prefabs/metal_beam.tscn"
const STEEL_BALL_SCENE_PATH: String = "res://scenes/prefabs/steel_ball.tscn"
const PENDULUM_SCENE_PATH: String = "res://scenes/prefabs/pendulum.tscn"
const CHECKPOINT_SCENE_PATH: String = "res://scenes/prefabs/checkpoint_pin.tscn"
const GOAL_SCENE_PATH: String = "res://scenes/prefabs/goal_flag.tscn"
const HAZARD_SCENE_PATH: String = "res://scenes/prefabs/hazard_strip.tscn"
const PRESSURE_GATE_SCENE_PATH: String = "res://scenes/prefabs/pressure_gate.tscn"

const DESTRUCTIBLE_SCRIPT_PATH: String = "res://scripts/entities/destructible_block.gd"


func run_tests(tree: SceneTree) -> void:
	await _test_hero_ball_physics_laws_sync_and_clamp(tree)
	await _test_hero_ball_jump_and_coyote(tree)
	await _test_hero_ball_jump_apex_earth_vs_moon(tree)
	await _test_hero_ball_friction_control_scaling(tree)
	await _test_hero_ball_touch_move(tree)
	await _test_hero_ball_antigravity(tree)
	await _test_hero_ball_out_of_bounds_and_respawn(tree)
	await _test_hazard_strip_respawn(tree)
	await _test_pressure_gate_mass_trigger(tree)
	await _test_destructible_block_impulse_and_debris_pool(tree)
	await _test_magnet_coil_and_metal_body(tree)
	await _test_bouncy_eraser(tree)
	await _test_checkpoint_pin_and_goal_flag(tree)
	await _test_pendulum_prop(tree)


func _create_arena(tree: SceneTree, with_floor: bool = true) -> Node3D:
	PhysicsLaws.reset_to_defaults()
	if tree.root != null and tree.root.world_3d != null:
		PhysicsLaws.apply_to_world(tree.root.world_3d)
	_clear_debris_pool()

	var arena := Node3D.new()
	arena.name = "TestArena"
	tree.root.add_child(arena)

	if with_floor:
		var floor_body := StaticBody3D.new()
		floor_body.name = "TestFloor"
		floor_body.collision_layer = 1
		floor_body.collision_mask = 0
		floor_body.position = Vector3(0.0, -0.5, 0.0)
		var floor_col := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(60.0, 1.0, 4.0)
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
	for _i in range(frames):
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


func _get_active_debris_count() -> int:
	if ResourceLoader.exists(DESTRUCTIBLE_SCRIPT_PATH):
		var script_res: GDScript = load(DESTRUCTIBLE_SCRIPT_PATH) as GDScript
		if script_res != null and script_res.has_method("get_active_debris_count"):
			return int(script_res.call("get_active_debris_count"))
	return -1


func _test_hero_ball_physics_laws_sync_and_clamp(tree: SceneTree) -> void:
	var arena: Node3D = await _create_arena(tree, true)
	var hero: RigidBody3D = _instantiate_prefab(HERO_SCENE_PATH) as RigidBody3D
	assert_not_null(hero, "HeroBall prefab should instantiate")
	if hero == null:
		await _cleanup_arena(tree, arena)
		return

	arena.add_child(hero)
	hero.global_position = Vector3(0.0, 0.5, 0.35)
	await _step_physics(tree, 2)

	assert_not_null(hero.get_script(), "HeroBall must have script attached")
	PhysicsLaws.hero_mass = 6.5
	PhysicsLaws.elasticity = 0.88
	PhysicsLaws.friction = 0.15
	await _step_physics(tree, 2)

	assert_approx(hero.mass, 6.5, 0.01, "HeroBall mass must sync live with PhysicsLaws.hero_mass")
	assert_not_null(hero.physics_material_override, "HeroBall must initialize physics_material_override")
	if hero.physics_material_override != null:
		assert_approx(hero.physics_material_override.bounce, 0.88, 0.01, "HeroBall bounce must sync with PhysicsLaws.elasticity")
		assert_approx(hero.physics_material_override.friction, 0.15, 0.01, "HeroBall friction must sync with PhysicsLaws.friction")

	hero.linear_velocity = Vector3(45.0, 20.0, 12.0)
	await _step_physics(tree, 3)

	assert_true(
		hero.linear_velocity.length() <= PhysicsLaws.MAX_LINEAR_SPEED + 0.05,
		"HeroBall velocity must clamp <= MAX_LINEAR_SPEED (32.0)"
	)
	assert_lt(absf(hero.global_position.z), 0.05, "HeroBall must stay clamped on Z=0 plane")

	await _cleanup_arena(tree, arena)


func _test_hero_ball_jump_and_coyote(tree: SceneTree) -> void:
	var arena: Node3D = await _create_arena(tree, true)
	var hero: RigidBody3D = _instantiate_prefab(HERO_SCENE_PATH) as RigidBody3D
	arena.add_child(hero)
	hero.global_position = Vector3(0.0, 0.46, 0.0)
	await _step_physics(tree, 20)

	assert_true(hero.has_method("trigger_touch_jump"), "HeroBall must expose trigger_touch_jump()")
	assert_true(hero.has_signal("jumped"), "HeroBall must define jumped signal")
	var jump_count: Dictionary = {"n": 0}
	if hero.has_signal("jumped"):
		hero.connect("jumped", func() -> void: jump_count["n"] = int(jump_count["n"]) + 1)

	if hero.has_method("trigger_touch_jump"):
		hero.call("trigger_touch_jump")
	await _step_physics(tree, 3)

	assert_gt(hero.linear_velocity.y, 2.5, "Grounded HeroBall should jump upward on trigger_touch_jump()")
	assert_eq(int(jump_count["n"]), 1, "Grounded jump should emit jumped signal once")

	await _cleanup_arena(tree, arena)

	# Mid-air jump must fail after coyote time (0.12s)
	var air_arena: Node3D = await _create_arena(tree, false)
	var air_hero: RigidBody3D = _instantiate_prefab(HERO_SCENE_PATH) as RigidBody3D
	air_arena.add_child(air_hero)
	air_hero.global_position = Vector3(0.0, 18.0, 0.0)
	await _step_physics(tree, 25) # ~0.42s falling, well beyond 0.12s coyote time

	var vy_before: float = air_hero.linear_velocity.y
	assert_lt(vy_before, -1.0, "Airborne hero should be falling before mid-air jump test")
	if air_hero.has_method("trigger_touch_jump"):
		air_hero.call("trigger_touch_jump")
	await _step_physics(tree, 2)

	assert_lt(air_hero.linear_velocity.y, 0.0, "Mid-air jump after coyote time must not propel hero upward")

	await _cleanup_arena(tree, air_arena)


func _test_hero_ball_touch_move(tree: SceneTree) -> void:
	var arena: Node3D = await _create_arena(tree, true)
	var hero: RigidBody3D = _instantiate_prefab(HERO_SCENE_PATH) as RigidBody3D
	arena.add_child(hero)
	hero.global_position = Vector3(0.0, 0.46, 0.0)
	await _step_physics(tree, 10)

	assert_true(hero.has_method("set_touch_move"), "HeroBall must expose set_touch_move(axis)")
	if hero.has_method("set_touch_move"):
		hero.call("set_touch_move", 1.0)
	await _step_physics(tree, 25)

	assert_gt(hero.global_position.x, 0.5, "set_touch_move(1.0) must roll HeroBall right (+X)")
	assert_gt(hero.linear_velocity.x, 0.5, "set_touch_move(1.0) must produce positive X velocity")

	if hero.has_method("set_touch_move"):
		hero.call("set_touch_move", 0.0)

	await _cleanup_arena(tree, arena)


func _test_hero_ball_antigravity(tree: SceneTree) -> void:
	var arena: Node3D = await _create_arena(tree, true)
	var hero: RigidBody3D = _instantiate_prefab(HERO_SCENE_PATH) as RigidBody3D
	arena.add_child(hero)
	hero.global_position = Vector3(0.0, 0.46, 0.0)
	await _step_physics(tree, 12)

	PhysicsLaws.gravity = -12.0
	await _step_physics(tree, 20)

	assert_gt(hero.linear_velocity.y, 0.5, "Negative PhysicsLaws.gravity (-12.0) must accelerate HeroBall upward")
	assert_gt(hero.global_position.y, 0.8, "HeroBall must rise upward under antigravity")

	await _cleanup_arena(tree, arena)


func _test_hero_ball_out_of_bounds_and_respawn(tree: SceneTree) -> void:
	var arena: Node3D = await _create_arena(tree, false)
	var hero: RigidBody3D = _instantiate_prefab(HERO_SCENE_PATH) as RigidBody3D
	arena.add_child(hero)
	hero.global_position = Vector3(2.0, 1.5, 0.0)

	assert_true(hero.has_method("set_checkpoint"), "HeroBall must expose set_checkpoint(pos)")
	assert_true(hero.has_method("respawn_at_checkpoint"), "HeroBall must expose respawn_at_checkpoint()")
	assert_true(hero.has_signal("out_of_bounds_triggered"), "HeroBall must define out_of_bounds_triggered signal")
	assert_true(hero.has_signal("respawned"), "HeroBall must define respawned signal")

	if hero.has_method("set_checkpoint"):
		hero.call("set_checkpoint", Vector3(2.0, 2.5, 0.0))
	hero.set("out_of_bounds_y", -3.0)

	var oob_count: Dictionary = {"n": 0}
	var respawn_count: Dictionary = {"n": 0}
	if hero.has_signal("out_of_bounds_triggered"):
		hero.connect("out_of_bounds_triggered", func(_pos: Vector3) -> void: oob_count["n"] = int(oob_count["n"]) + 1)
	if hero.has_signal("respawned"):
		hero.connect("respawned", func(_pos: Vector3) -> void: respawn_count["n"] = int(respawn_count["n"]) + 1)

	for _i in range(90):
		await tree.physics_frame
		if int(oob_count["n"]) > 0:
			break
	await _step_physics(tree, 2)

	assert_gt(float(oob_count["n"]), 0.0, "Falling below out_of_bounds_y must emit out_of_bounds_triggered")
	assert_gt(float(respawn_count["n"]), 0.0, "Out-of-bounds must trigger respawned at checkpoint")
	assert_approx(hero.global_position.x, 2.0, 0.25, "Respawned HeroBall X must match checkpoint X")
	assert_gt(hero.global_position.y, 1.5, "Respawned HeroBall Y must return near checkpoint Y")

	await _cleanup_arena(tree, arena)


func _test_destructible_block_impulse_and_debris_pool(tree: SceneTree) -> void:
	# 1. Low-speed impact must NOT shatter
	var arena_low: Node3D = await _create_arena(tree, true)
	var block_low: RigidBody3D = _instantiate_prefab(BLOCK_SCENE_PATH) as RigidBody3D
	var hero_low: RigidBody3D = _instantiate_prefab(HERO_SCENE_PATH) as RigidBody3D
	arena_low.add_child(block_low)
	arena_low.add_child(hero_low)
	block_low.global_position = Vector3(3.0, 0.5, 0.0)
	hero_low.global_position = Vector3(1.6, 0.46, 0.0)

	assert_not_null(block_low.get_script(), "DestructibleBlock must have script attached")
	assert_true(block_low.has_signal("shattered"), "DestructibleBlock must define shattered signal")
	var low_shattered: Dictionary = {"n": 0}
	if block_low.has_signal("shattered"):
		block_low.connect("shattered", func(_pos: Vector3, _imp: float) -> void: low_shattered["n"] = int(low_shattered["n"]) + 1)

	PhysicsLaws.hero_mass = 1.0
	await _step_physics(tree, 2)
	hero_low.linear_velocity = Vector3(1.8, 0.0, 0.0)
	await _step_physics(tree, 30)

	assert_eq(int(low_shattered["n"]), 0, "Low-impulse impact (< threshold) must NOT shatter DestructibleBlock")
	assert_true(is_instance_valid(block_low) and not block_low.is_queued_for_deletion(), "Unshattered block must remain valid")
	await _cleanup_arena(tree, arena_low)

	# 2. High-impulse impact DOES shatter and spawns layer 5 debris excluding Hero mask
	var arena_high: Node3D = await _create_arena(tree, true)
	var block_high: RigidBody3D = _instantiate_prefab(BLOCK_SCENE_PATH) as RigidBody3D
	var hero_high: RigidBody3D = _instantiate_prefab(HERO_SCENE_PATH) as RigidBody3D
	arena_high.add_child(block_high)
	arena_high.add_child(hero_high)
	block_high.global_position = Vector3(3.0, 0.5, 0.0)
	hero_high.global_position = Vector3(1.4, 0.46, 0.0)

	var high_shattered: Dictionary = {"n": 0}
	if block_high.has_signal("shattered"):
		block_high.connect("shattered", func(_pos: Vector3, _imp: float) -> void: high_shattered["n"] = int(high_shattered["n"]) + 1)

	PhysicsLaws.hero_mass = 8.0
	await _step_physics(tree, 2)
	hero_high.linear_velocity = Vector3(12.0, 0.0, 0.0)
	await _step_physics(tree, 25)

	assert_eq(int(high_shattered["n"]), 1, "High-impulse impact must shatter DestructibleBlock once")
	var debris_count: int = _get_active_debris_count()
	assert_gt(float(debris_count), 0.0, "Shattering DestructibleBlock must spawn debris pieces")

	var found_debris: RigidBody3D = null
	for child: Node in arena_high.get_children():
		if child is RigidBody3D and child != hero_high and child != block_high and (child as RigidBody3D).collision_layer == 16:
			found_debris = child as RigidBody3D
			break
	assert_not_null(found_debris, "Spawned debris RigidBody3D must exist on layer 5 (collision_layer == 16)")
	if found_debris != null:
		assert_eq(found_debris.collision_mask & 2, 0, "Debris collision_mask must exclude Hero layer 2")
		var has_crate_mat: bool = false
		for sub: Node in found_debris.get_children():
			if sub is MeshInstance3D:
				var m: Material = (sub as MeshInstance3D).material_override
				if m == null and (sub as MeshInstance3D).mesh != null and (sub as MeshInstance3D).mesh.get_surface_count() > 0:
					m = (sub as MeshInstance3D).get_surface_override_material(0)
				if m != null and m.resource_path.ends_with("mat_crate_wood.tres"):
					has_crate_mat = true
		assert_true(has_crate_mat, "Debris chunks must use mat_crate_wood.tres")

	await _cleanup_arena(tree, arena_high)

	# 3. Breaking many blocks enforces global MAX_DEBRIS_COUNT <= 40
	var arena_pool: Node3D = await _create_arena(tree, true)
	PhysicsLaws.hero_mass = 10.0
	var blocks: Array[RigidBody3D] = []
	for idx: int in range(10):
		var b: RigidBody3D = _instantiate_prefab(BLOCK_SCENE_PATH) as RigidBody3D
		b.set("debris_count", 6)
		b.set("break_impulse_threshold", 8.0)
		arena_pool.add_child(b)
		b.global_position = Vector3(2.0 + float(idx) * 1.15, 0.5, 0.0)
		blocks.append(b)

	var battering_ram: RigidBody3D = _instantiate_prefab(HERO_SCENE_PATH) as RigidBody3D
	arena_pool.add_child(battering_ram)
	battering_ram.global_position = Vector3(0.2, 0.46, 0.0)
	await _step_physics(tree, 2)
	for _burst in range(5):
		battering_ram.linear_velocity = Vector3(26.0, 0.0, 0.0)
		await _step_physics(tree, 12)

	var active_after: int = _get_active_debris_count()
	assert_gt(float(active_after), 0.0, "Pool test must shatter blocks and produce active debris")
	assert_true(active_after <= 40, "Global active debris count must remain <= MAX_DEBRIS_COUNT (40), got %d" % active_after)

	var tracked_debris: Array[RigidBody3D] = []
	for child: Node in arena_pool.get_children():
		if child is RigidBody3D and (child as RigidBody3D).collision_layer == 16:
			tracked_debris.append(child as RigidBody3D)
	assert_gt(float(tracked_debris.size()), 1.0, "Pool test must have multiple tracked debris nodes before clear")

	DestructibleBlock.clear_all_debris()
	await tree.process_frame
	assert_eq(_get_active_debris_count(), 0, "clear_all_debris must leave 0 active debris")
	for d: RigidBody3D in tracked_debris:
		assert_false(is_instance_valid(d), "clear_all_debris must free every pooled debris node without skipping")

	await _cleanup_arena(tree, arena_pool)


func _test_magnet_coil_and_metal_body(tree: SceneTree) -> void:
	var arena: Node3D = await _create_arena(tree, true)
	var coil: StaticBody3D = _instantiate_prefab(MAGNET_SCENE_PATH) as StaticBody3D
	var steel_ball: RigidBody3D = _instantiate_prefab(STEEL_BALL_SCENE_PATH) as RigidBody3D
	var metal_beam: RigidBody3D = _instantiate_prefab(METAL_BEAM_SCENE_PATH) as RigidBody3D

	arena.add_child(coil)
	arena.add_child(steel_ball)
	arena.add_child(metal_beam)

	assert_not_null(coil.get_script(), "MagnetCoil must have script attached")
	assert_not_null(steel_ball.get_script(), "SteelBall must have MetalBody script attached")
	assert_not_null(metal_beam.get_script(), "MetalBeam must have MetalBody script attached")

	coil.global_position = Vector3(3.0, 0.0, 0.0)
	steel_ball.global_position = Vector3(1.0, 0.38, 0.0)
	metal_beam.global_position = Vector3(-12.0, 0.2, 0.0) # Out of coil range so it doesn't interfere

	PhysicsLaws.friction = 0.0
	PhysicsLaws.magnetic_field = 1.0
	await _step_physics(tree, 28)

	assert_true(steel_ball.is_in_group("magnetic_metal"), "SteelBall must belong to magnetic_metal group")
	assert_true(metal_beam.is_in_group("magnetic_metal"), "MetalBeam must belong to magnetic_metal group")
	assert_gt(steel_ball.global_position.x, 1.2, "Positive magnetic_field must attract SteelBall toward MagnetCoil (+X)")
	assert_gt(steel_ball.linear_velocity.x, 0.2, "Attracted SteelBall must gain +X velocity")

	# Reverse polarity -> push away (-X)
	steel_ball.global_position = Vector3(1.0, 0.38, 0.0)
	steel_ball.linear_velocity = Vector3.ZERO
	steel_ball.angular_velocity = Vector3.ZERO
	PhysicsLaws.magnetic_field = -1.0
	await _step_physics(tree, 28)

	assert_lt(steel_ball.global_position.x, 0.8, "Negative magnetic_field must repel SteelBall away from MagnetCoil (-X)")
	assert_lt(steel_ball.linear_velocity.x, -0.2, "Repelled SteelBall must gain -X velocity")

	await _cleanup_arena(tree, arena)


func _test_bouncy_eraser(tree: SceneTree) -> void:
	# Low elasticity rebound
	var arena_low: Node3D = await _create_arena(tree, true)
	var eraser_low: StaticBody3D = _instantiate_prefab(ERASER_SCENE_PATH) as StaticBody3D
	var hero_low: RigidBody3D = _instantiate_prefab(HERO_SCENE_PATH) as RigidBody3D
	arena_low.add_child(eraser_low)
	arena_low.add_child(hero_low)
	assert_not_null(eraser_low.get_script(), "BouncyEraser must have script attached")
	assert_true(eraser_low.has_signal("bounced"), "BouncyEraser must define bounced signal")

	var bounce_low_count: Dictionary = {"n": 0}
	if eraser_low.has_signal("bounced"):
		eraser_low.connect("bounced", func(_s: float, _p: Vector3) -> void: bounce_low_count["n"] = int(bounce_low_count["n"]) + 1)

	PhysicsLaws.elasticity = 0.1
	eraser_low.global_position = Vector3(0.0, 0.0, 0.0)
	hero_low.global_position = Vector3(0.0, 4.0, 0.0)

	var max_y_after_low: float = 0.0
	for _i in range(90):
		await tree.physics_frame
		if int(bounce_low_count["n"]) > 0:
			max_y_after_low = maxf(max_y_after_low, hero_low.global_position.y)

	assert_gt(float(bounce_low_count["n"]), 0.0, "HeroBall hitting BouncyEraser must emit bounced (e=0.1)")
	await _cleanup_arena(tree, arena_low)

	# High elasticity rebound
	var arena_high: Node3D = await _create_arena(tree, true)
	var eraser_high: StaticBody3D = _instantiate_prefab(ERASER_SCENE_PATH) as StaticBody3D
	var hero_high: RigidBody3D = _instantiate_prefab(HERO_SCENE_PATH) as RigidBody3D
	arena_high.add_child(eraser_high)
	arena_high.add_child(hero_high)

	var bounce_high_count: Dictionary = {"n": 0}
	if eraser_high.has_signal("bounced"):
		eraser_high.connect("bounced", func(_s: float, _p: Vector3) -> void: bounce_high_count["n"] = int(bounce_high_count["n"]) + 1)

	PhysicsLaws.elasticity = 0.9
	eraser_high.global_position = Vector3(0.0, 0.0, 0.0)
	hero_high.global_position = Vector3(0.0, 4.0, 0.0)

	var max_y_after_high: float = 0.0
	for _i in range(110):
		await tree.physics_frame
		if int(bounce_high_count["n"]) > 0:
			max_y_after_high = maxf(max_y_after_high, hero_high.global_position.y)

	assert_gt(float(bounce_high_count["n"]), 0.0, "HeroBall hitting BouncyEraser must emit bounced (e=0.9)")
	assert_gt(
		max_y_after_high,
		max_y_after_low + 1.5,
		"BouncyEraser with e=0.9 (%.2f) must rebound significantly higher than e=0.1 (%.2f)" % [max_y_after_high, max_y_after_low]
	)
	await _cleanup_arena(tree, arena_high)


func _test_checkpoint_pin_and_goal_flag(tree: SceneTree) -> void:
	var arena: Node3D = await _create_arena(tree, true)
	var checkpoint: Area3D = _instantiate_prefab(CHECKPOINT_SCENE_PATH) as Area3D
	var goal: Area3D = _instantiate_prefab(GOAL_SCENE_PATH) as Area3D
	var hero: RigidBody3D = _instantiate_prefab(HERO_SCENE_PATH) as RigidBody3D

	arena.add_child(checkpoint)
	arena.add_child(goal)
	arena.add_child(hero)

	assert_not_null(checkpoint.get_script(), "CheckpointPin must have script attached")
	assert_not_null(goal.get_script(), "GoalFlag must have script attached")
	assert_true(checkpoint.has_signal("checkpoint_reached"), "CheckpointPin must define checkpoint_reached signal")
	assert_true(goal.has_signal("goal_reached"), "GoalFlag must define goal_reached signal")

	checkpoint.global_position = Vector3(2.0, 0.0, 0.0)
	goal.global_position = Vector3(5.0, 0.0, 0.0)
	hero.global_position = Vector3(0.0, 0.46, 0.0)

	var cp_count: Dictionary = {"n": 0}
	var goal_count: Dictionary = {"n": 0}
	if checkpoint.has_signal("checkpoint_reached"):
		checkpoint.connect("checkpoint_reached", func(_pos: Vector3) -> void: cp_count["n"] = int(cp_count["n"]) + 1)
	if goal.has_signal("goal_reached"):
		goal.connect("goal_reached", func() -> void: goal_count["n"] = int(goal_count["n"]) + 1)

	# Move hero into CheckpointPin
	hero.global_position = Vector3(2.0, 0.6, 0.0)
	await _step_physics(tree, 5)
	# Move away and re-enter to verify single trigger
	hero.global_position = Vector3(0.0, 0.6, 0.0)
	await _step_physics(tree, 4)
	hero.global_position = Vector3(2.0, 0.6, 0.0)
	await _step_physics(tree, 5)

	assert_eq(int(cp_count["n"]), 1, "CheckpointPin must emit checkpoint_reached exactly once")

	# Move hero to origin, call respawn_at_checkpoint -> should return to checkpoint (x ~ 2.0)
	hero.global_position = Vector3(-4.0, 0.6, 0.0)
	if hero.has_method("respawn_at_checkpoint"):
		hero.call("respawn_at_checkpoint")
	await _step_physics(tree, 2)
	assert_approx(hero.global_position.x, 2.0, 0.2, "CheckpointPin must update HeroBall checkpoint to x=2.0")

	# Move hero into GoalFlag twice -> emits once
	hero.global_position = Vector3(5.0, 0.8, 0.0)
	await _step_physics(tree, 5)
	hero.global_position = Vector3(0.0, 0.8, 0.0)
	await _step_physics(tree, 4)
	hero.global_position = Vector3(5.0, 0.8, 0.0)
	await _step_physics(tree, 5)

	assert_eq(int(goal_count["n"]), 1, "GoalFlag must emit goal_reached exactly once")

	await _cleanup_arena(tree, arena)


func _test_pendulum_prop(tree: SceneTree) -> void:
	var arena: Node3D = await _create_arena(tree, true)
	var pendulum: Node3D = _instantiate_prefab(PENDULUM_SCENE_PATH) as Node3D
	arena.add_child(pendulum)
	pendulum.global_position = Vector3(0.0, 5.0, 0.0)

	assert_not_null(pendulum.get_script(), "Pendulum must have script attached")
	var bob: RigidBody3D = pendulum.get_node_or_null("PendulumBob") as RigidBody3D
	assert_not_null(bob, "Pendulum must contain PendulumBob RigidBody3D")
	await _step_physics(tree, 30)

	if bob != null:
		assert_true(
			absf(bob.linear_velocity.x) > 0.05 or absf(bob.position.x) > 0.05,
			"PendulumBob should swing along X when sustain_swing is active"
		)

	await _cleanup_arena(tree, arena)


func _test_hero_ball_jump_apex_earth_vs_moon(tree: SceneTree) -> void:
	# Earth gravity (9.8): jump apex must stay < 2.2m
	var earth_arena: Node3D = await _create_arena(tree, true)
	var earth_hero: RigidBody3D = _instantiate_prefab(HERO_SCENE_PATH) as RigidBody3D
	earth_arena.add_child(earth_hero)
	earth_hero.global_position = Vector3(0.0, 0.46, 0.0)
	await _step_physics(tree, 15)

	assert_approx(float(earth_hero.get("jump_velocity")), 5.4, 0.01, "HeroBall jump_velocity default must be 5.4")
	assert_approx(float(earth_hero.get("move_max_speed")), 6.2, 0.01, "HeroBall move_max_speed default must be 6.2")

	earth_hero.call("trigger_touch_jump")
	var earth_max_y: float = earth_hero.global_position.y
	for _i: int in range(55):
		await tree.physics_frame
		earth_max_y = maxf(earth_max_y, earth_hero.global_position.y)

	assert_gt(earth_max_y, 1.2, "Earth jump must lift HeroBall noticeably above floor")
	assert_lt(earth_max_y, 2.2, "Earth jump apex (%.2f) must remain < 2.2m" % earth_max_y)
	await _cleanup_arena(tree, earth_arena)

	# Moon gravity (1.6): jump apex must exceed 3.5m
	var moon_arena: Node3D = await _create_arena(tree, true)
	var moon_hero: RigidBody3D = _instantiate_prefab(HERO_SCENE_PATH) as RigidBody3D
	moon_arena.add_child(moon_hero)
	moon_hero.global_position = Vector3(0.0, 0.46, 0.0)
	await _step_physics(tree, 15)

	PhysicsLaws.gravity = 1.6
	await _step_physics(tree, 2)
	moon_hero.call("trigger_touch_jump")
	var moon_max_y: float = moon_hero.global_position.y
	for _i: int in range(130):
		await tree.physics_frame
		moon_max_y = maxf(moon_max_y, moon_hero.global_position.y)

	assert_gt(moon_max_y, 3.5, "Moon (g=1.6) jump apex (%.2f) must exceed 3.5m" % moon_max_y)
	await _cleanup_arena(tree, moon_arena)


func _test_hero_ball_friction_control_scaling(tree: SceneTree) -> void:
	# Low friction (0.05) should accelerate noticeably slower on ground than high friction (0.95)
	var arena_low: Node3D = await _create_arena(tree, true)
	var hero_low: RigidBody3D = _instantiate_prefab(HERO_SCENE_PATH) as RigidBody3D
	arena_low.add_child(hero_low)
	hero_low.global_position = Vector3(0.0, 0.46, 0.0)
	PhysicsLaws.friction = 0.05
	await _step_physics(tree, 12)
	hero_low.call("set_touch_move", 1.0)
	await _step_physics(tree, 18)
	var vx_low: float = hero_low.linear_velocity.x
	await _cleanup_arena(tree, arena_low)

	var arena_high: Node3D = await _create_arena(tree, true)
	var hero_high: RigidBody3D = _instantiate_prefab(HERO_SCENE_PATH) as RigidBody3D
	arena_high.add_child(hero_high)
	hero_high.global_position = Vector3(0.0, 0.46, 0.0)
	PhysicsLaws.friction = 0.95
	await _step_physics(tree, 12)
	hero_high.call("set_touch_move", 1.0)
	await _step_physics(tree, 18)
	var vx_high: float = hero_high.linear_velocity.x
	await _cleanup_arena(tree, arena_high)

	assert_gt(vx_high, vx_low + 1.0, "High friction (%.2f) must accelerate grounded HeroBall faster than low friction (%.2f)" % [vx_high, vx_low])


func _test_hazard_strip_respawn(tree: SceneTree) -> void:
	assert_true(ResourceLoader.exists(HAZARD_SCENE_PATH), "hazard_strip.tscn must exist")
	if not ResourceLoader.exists(HAZARD_SCENE_PATH):
		return

	var arena: Node3D = await _create_arena(tree, true)
	var hazard: Area3D = _instantiate_prefab(HAZARD_SCENE_PATH) as Area3D
	var hero: RigidBody3D = _instantiate_prefab(HERO_SCENE_PATH) as RigidBody3D
	assert_not_null(hazard, "HazardStrip prefab must instantiate as Area3D")
	if hazard == null:
		await _cleanup_arena(tree, arena)
		return

	arena.add_child(hazard)
	arena.add_child(hero)
	hazard.global_position = Vector3(3.0, 0.0, 0.0)
	hero.global_position = Vector3(-2.0, 0.5, 0.0)
	hero.call("set_checkpoint", Vector3(-2.0, 1.2, 0.0))

	assert_true(hazard.has_signal("hazard_touched"), "HazardStrip must define hazard_touched signal")
	var touched_count: Dictionary = {"n": 0}
	var oob_count: Dictionary = {"n": 0}
	var respawn_count: Dictionary = {"n": 0}
	if hazard.has_signal("hazard_touched"):
		hazard.connect("hazard_touched", func(_pos: Vector3) -> void: touched_count["n"] = int(touched_count["n"]) + 1)
	hero.connect("out_of_bounds_triggered", func(_pos: Vector3) -> void: oob_count["n"] = int(oob_count["n"]) + 1)
	hero.connect("respawned", func(_pos: Vector3) -> void: respawn_count["n"] = int(respawn_count["n"]) + 1)

	await _step_physics(tree, 5)
	hero.global_position = Vector3(3.0, 0.45, 0.0)
	await _step_physics(tree, 6)

	assert_gt(float(touched_count["n"]), 0.0, "Entering HazardStrip must emit hazard_touched")
	assert_gt(float(oob_count["n"]), 0.0, "Entering HazardStrip must emit HeroBall.out_of_bounds_triggered")
	assert_gt(float(respawn_count["n"]), 0.0, "Entering HazardStrip must respawn HeroBall at checkpoint")
	assert_approx(hero.global_position.x, -2.0, 0.3, "Respawned HeroBall X must return to checkpoint X (-2.0)")

	await _cleanup_arena(tree, arena)


func _test_pressure_gate_mass_trigger(tree: SceneTree) -> void:
	assert_true(ResourceLoader.exists(PRESSURE_GATE_SCENE_PATH), "pressure_gate.tscn must exist")
	if not ResourceLoader.exists(PRESSURE_GATE_SCENE_PATH):
		return

	var arena: Node3D = await _create_arena(tree, true)
	var gate: Node3D = _instantiate_prefab(PRESSURE_GATE_SCENE_PATH) as Node3D
	var hero: RigidBody3D = _instantiate_prefab(HERO_SCENE_PATH) as RigidBody3D
	assert_not_null(gate, "PressureGate prefab must instantiate as Node3D")
	if gate == null:
		await _cleanup_arena(tree, arena)
		return

	arena.add_child(gate)
	arena.add_child(hero)
	gate.global_position = Vector3(0.0, 0.0, 0.0)
	hero.global_position = Vector3(0.0, 0.62, 0.0)

	assert_true(gate.has_signal("gate_opened"), "PressureGate must define gate_opened signal")
	assert_true(gate.has_signal("gate_closed"), "PressureGate must define gate_closed signal")
	assert_true(gate.has_signal("plate_mass_changed"), "PressureGate must define plate_mass_changed signal")
	assert_true(gate.has_method("is_gate_open"), "PressureGate must expose is_gate_open()")
	assert_true(gate.has_method("reset_gate"), "PressureGate must expose reset_gate()")
	assert_true(gate.has_method("get_current_plate_mass"), "PressureGate must expose get_current_plate_mass()")

	var opened_count: Dictionary = {"n": 0}
	if gate.has_signal("gate_opened"):
		gate.connect("gate_opened", func() -> void: opened_count["n"] = int(opened_count["n"]) + 1)

	PhysicsLaws.hero_mass = 2.0
	await _step_physics(tree, 20)

	assert_false(bool(gate.call("is_gate_open")), "PressureGate must stay closed at hero_mass = 2.0 (< 6.5)")
	assert_eq(int(opened_count["n"]), 0, "gate_opened must not emit at hero_mass = 2.0")
	assert_approx(float(gate.call("get_current_plate_mass")), 2.0, 0.15, "Plate mass must read ~2.0 while hero stands on plate")

	PhysicsLaws.hero_mass = 8.0
	await _step_physics(tree, 30)

	assert_true(bool(gate.call("is_gate_open")), "PressureGate must open when hero_mass changes to 8.0 on plate")
	assert_eq(int(opened_count["n"]), 1, "gate_opened must emit once when threshold is reached")
	assert_approx(float(gate.call("get_current_plate_mass")), 8.0, 0.15, "Plate mass must update to ~8.0")

	var gate_door: Node3D = gate.get_node_or_null("GateDoor") as Node3D
	assert_not_null(gate_door, "PressureGate must contain GateDoor")
	if gate_door != null:
		var base_y: float = (gate.get("gate_offset") as Vector3).y
		assert_gt(gate_door.position.y, base_y + 1.0, "GateDoor must raise upward after opening")

	await _cleanup_arena(tree, arena)
