extends TestCase

const TRACING_GHOST_SCRIPT_PATH: String = "res://scripts/entities/tracing_ghost_controller.gd"
const GHOST_BALL_SCENE_PATH: String = "res://scenes/prefabs/ghost_ball.tscn"
const HERO_BALL_SCENE_PATH: String = "res://scenes/prefabs/hero_ball.tscn"
const PRESSURE_GATE_SCENE_PATH: String = "res://scenes/prefabs/pressure_gate.tscn"
const MAT_WOOD_PATH: String = "res://resources/materials/mat_wood_desk.tres"


func run_tests(tree: SceneTree) -> void:
	await _test_tracing_ghost_recording_playback_and_coop(tree)
	await _test_tracing_ghost_loop_and_max_duration(tree)


func _test_tracing_ghost_recording_playback_and_coop(tree: SceneTree) -> void:
	assert_true(ResourceLoader.exists(TRACING_GHOST_SCRIPT_PATH), "tracing_ghost_controller.gd must exist")
	assert_true(ResourceLoader.exists(GHOST_BALL_SCENE_PATH), "ghost_ball.tscn must exist")
	if not ResourceLoader.exists(TRACING_GHOST_SCRIPT_PATH) or not ResourceLoader.exists(GHOST_BALL_SCENE_PATH):
		return

	var ghost_script: GDScript = load(TRACING_GHOST_SCRIPT_PATH) as GDScript
	assert_not_null(ghost_script, "tracing_ghost_controller.gd must load as GDScript")
	if ghost_script == null:
		return

	var arena := Node3D.new()
	arena.name = "TracingGhostArena"
	tree.root.add_child(arena)

	var floor_body := _make_static_box("Floor", Vector3(0.0, -0.5, 0.0), Vector3(24.0, 1.0, 2.0))
	arena.add_child(floor_body)

	var hero: HeroBall = (load(HERO_BALL_SCENE_PATH) as PackedScene).instantiate() as HeroBall
	hero.name = "HeroBall"
	hero.position = Vector3(-4.0, 0.45, 0.0)
	arena.add_child(hero)

	var gate: PressureGate = (load(PRESSURE_GATE_SCENE_PATH) as PackedScene).instantiate() as PressureGate
	gate.name = "PressureGate1"
	gate.position = Vector3(0.0, 0.0, 0.0)
	gate.required_mass = 7.5
	gate.latch_open = false
	gate.gate_offset = Vector3(3.5, 1.7, 0.0)
	gate.gate_size = Vector3(0.55, 3.4, 1.4)
	arena.add_child(gate)

	var controller: Node3D = ghost_script.new() as Node3D
	controller.name = "TracingGhostController"
	controller.set("max_duration", 10.0)
	controller.set("sample_interval", 0.05)
	controller.set("loop_playback", true)
	controller.set("hero_path", NodePath("../HeroBall"))
	arena.add_child(controller)

	await tree.process_frame
	await tree.physics_frame

	for sig_name: String in ["recording_started", "recording_stopped", "playback_started", "playback_stopped", "ghost_cleared"]:
		assert_true(controller.has_signal(sig_name), "TracingGhostController must define signal '%s'" % sig_name)

	assert_false(bool(controller.call("is_recording")), "Controller must start with is_recording() == false")
	assert_false(bool(controller.call("is_playing")), "Controller must start with is_playing() == false")
	assert_false(bool(controller.call("has_recording")), "Controller must start with has_recording() == false")
	assert_eq(int(controller.call("get_sample_count")), 0, "Initial sample count must be 0")
	assert_eq(controller.call("get_ghost_node"), null, "Initial get_ghost_node() must be null")

	var events: Array[String] = []
	controller.connect("recording_started", func() -> void: events.append("rec_start"))
	controller.connect("recording_stopped", func(_count: int) -> void: events.append("rec_stop"))
	controller.connect("playback_started", func() -> void: events.append("play_start"))
	controller.connect("playback_stopped", func() -> void: events.append("play_stop"))
	controller.connect("ghost_cleared", func() -> void: events.append("cleared"))

	# Place heavy HeroBall (m=9.0) on unlatched PressureGate1 and record
	PhysicsLaws.hero_mass = 9.0
	hero.linear_velocity = Vector3.ZERO
	hero.angular_velocity = Vector3.ZERO
	hero.global_position = gate.global_position + Vector3(0.0, 0.65, 0.0)
	hero.sleeping = false
	for _i: int in range(8):
		await tree.physics_frame
	assert_true(gate.is_gate_open(), "PressureGate1 must open when heavy HeroBall (m=9.0) stands on it")

	var rec_state: String = str(controller.call("toggle_ghost"))
	assert_eq(rec_state, "recording", "First toggle_ghost() must start recording and return 'recording'")
	assert_true(bool(controller.call("is_recording")), "is_recording() must be true after toggle_ghost()")
	assert_false(bool(controller.call("is_playing")), "is_playing() must be false while recording")
	assert_true(events.has("rec_start"), "recording_started must emit")

	for _i: int in range(15):
		await tree.physics_frame

	assert_gt(float(controller.call("get_sample_count")), 1.0, "Recording for 15 frames must capture > 1 samples")

	# Stop recording & start playback -> spawns GhostBall carrying m=9.0
	var play_state: String = str(controller.call("toggle_ghost"))
	assert_eq(play_state, "playing", "Second toggle_ghost() must start playback and return 'playing'")
	assert_false(bool(controller.call("is_recording")), "is_recording() must become false")
	assert_true(bool(controller.call("is_playing")), "is_playing() must become true")
	assert_true(bool(controller.call("has_recording")), "has_recording() must be true")
	assert_true(events.has("rec_stop"), "recording_stopped must emit")
	assert_true(events.has("play_start"), "playback_started must emit")

	var ghost_node: RigidBody3D = controller.call("get_ghost_node") as RigidBody3D
	assert_not_null(ghost_node, "get_ghost_node() must return spawned GhostBall RigidBody3D")
	assert_approx(float(controller.call("get_recorded_mass")), 9.0, 0.05, "get_recorded_mass() must preserve 9.0")
	if ghost_node != null:
		assert_approx(ghost_node.mass, 9.0, 0.05, "Spawned GhostBall.mass must preserve recorded mass 9.0")

	# Now reduce real HeroBall mass to 1.0 and move real HeroBall past the gate door (x=5.0)
	PhysicsLaws.hero_mass = 1.0
	hero.linear_velocity = Vector3.ZERO
	hero.angular_velocity = Vector3.ZERO
	hero.global_position = Vector3(5.0, 0.45, 0.0)
	hero.sleeping = false

	for _i: int in range(18):
		await tree.physics_frame

	if ghost_node != null:
		assert_approx(ghost_node.mass, 9.0, 0.05, "GhostBall.mass must stay 9.0 even after PhysicsLaws.hero_mass drops to 1.0")
	assert_true(
		gate.is_gate_open(),
		"Unlatched PressureGate1 (latch_open=false) must remain OPEN while GhostBall (m=9.0) holds the plate"
	)

	# Clear ghost -> GhostBall removed, unlatched gate closes again
	var clear_state: String = str(controller.call("toggle_ghost"))
	assert_eq(clear_state, "cleared", "Third toggle_ghost() must clear ghost and return 'cleared'")
	assert_false(bool(controller.call("is_playing")), "is_playing() must be false after clear_ghost()")
	assert_false(bool(controller.call("has_recording")), "has_recording() must be false after clear_ghost()")
	assert_eq(int(controller.call("get_sample_count")), 0, "Sample count must reset to 0 after clear_ghost()")
	assert_true(events.has("play_stop"), "playback_stopped must emit on clear_ghost()")
	assert_true(events.has("cleared"), "ghost_cleared must emit on clear_ghost()")

	for _i: int in range(12):
		await tree.physics_frame
	assert_false(gate.is_gate_open(), "Unlatched PressureGate1 must close after GhostBall is cleared")

	arena.queue_free()
	await tree.process_frame
	await tree.physics_frame
	PhysicsLaws.reset_to_defaults()


func _test_tracing_ghost_loop_and_max_duration(tree: SceneTree) -> void:
	if not ResourceLoader.exists(TRACING_GHOST_SCRIPT_PATH):
		return

	var ghost_script: GDScript = load(TRACING_GHOST_SCRIPT_PATH) as GDScript
	var arena := Node3D.new()
	arena.name = "TracingGhostLoopArena"
	tree.root.add_child(arena)

	var floor_body := _make_static_box("Floor", Vector3(0.0, -0.5, 0.0), Vector3(24.0, 1.0, 2.0))
	arena.add_child(floor_body)

	var hero: HeroBall = (load(HERO_BALL_SCENE_PATH) as PackedScene).instantiate() as HeroBall
	hero.name = "HeroBall"
	hero.position = Vector3(-4.0, 0.45, 0.0)
	arena.add_child(hero)

	var controller: Node3D = ghost_script.new() as Node3D
	controller.name = "TracingGhostController"
	controller.set("max_duration", 10.0)
	controller.set("sample_interval", 0.05)
	controller.set("loop_playback", true)
	controller.set("hero_path", NodePath("../HeroBall"))
	arena.add_child(controller)

	await tree.process_frame
	await tree.physics_frame

	# Record moving trajectory from x=-4.0 toward right
	assert_true(bool(controller.call("start_recording")), "start_recording() must return true")
	hero.linear_velocity = Vector3(5.0, 0.0, 0.0)
	for _i: int in range(18):
		await tree.physics_frame
	assert_true(bool(controller.call("stop_recording_and_play", true)), "stop_recording_and_play() must return true")

	var dur: float = float(controller.call("get_recorded_duration"))
	assert_gt(dur, 0.15, "Recorded duration must exceed 0.15s")
	var ghost_node: RigidBody3D = controller.call("get_ghost_node") as RigidBody3D
	assert_not_null(ghost_node, "Ghost node must exist during looped playback")

	# Step past 1.5x duration -> verify loop wraps back and keeps playing
	var seen_right: bool = false
	var seen_looped_left: bool = false
	var loop_frames: int = int(ceil(dur * 60.0 * 1.6)) + 10
	for _i: int in range(loop_frames):
		await tree.physics_frame
		if ghost_node != null and is_instance_valid(ghost_node):
			if ghost_node.global_position.x > -3.2:
				seen_right = true
			if seen_right and ghost_node.global_position.x < -3.6:
				seen_looped_left = true
				break

	assert_true(bool(controller.call("is_playing")), "Looped playback must remain in PLAYING state")
	assert_true(seen_looped_left, "Looped ghost must wrap back near start position after reaching end")

	# Test max_duration auto-stop
	controller.call("clear_ghost")
	controller.set("max_duration", 0.2)
	hero.linear_velocity = Vector3.ZERO
	hero.global_position = Vector3(-2.0, 0.45, 0.0)
	await tree.physics_frame
	assert_true(bool(controller.call("start_recording")), "start_recording() with max_duration=0.2 must succeed")
	for _i: int in range(20):
		await tree.physics_frame
		if not bool(controller.call("is_recording")):
			break
	assert_false(bool(controller.call("is_recording")), "Recording must auto-stop at max_duration")
	assert_true(bool(controller.call("is_playing")), "Auto-stop at max_duration must transition to PLAYING")
	assert_true(float(controller.call("get_recorded_duration")) <= 0.24, "Recorded duration must not exceed max_duration")

	arena.queue_free()
	await tree.process_frame
	await tree.physics_frame
	PhysicsLaws.reset_to_defaults()


func _make_static_box(node_name: String, pos: Vector3, size: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = node_name
	body.position = pos
	body.collision_layer = 1
	body.collision_mask = 0
	var mesh_inst := MeshInstance3D.new()
	mesh_inst.name = "MeshInstance3D"
	var box_mesh := BoxMesh.new()
	box_mesh.size = size
	mesh_inst.mesh = box_mesh
	if ResourceLoader.exists(MAT_WOOD_PATH):
		mesh_inst.material_override = load(MAT_WOOD_PATH) as Material
	body.add_child(mesh_inst)
	var col := CollisionShape3D.new()
	col.name = "CollisionShape3D"
	var box_shape := BoxShape3D.new()
	box_shape.size = size
	col.shape = box_shape
	body.add_child(col)
	return body
