extends TestCase

const TeacherRedPenScript := preload("res://scripts/entities/teacher_red_pen.gd")
const PEN_SCENE_PATH: String = "res://scenes/prefabs/teacher_red_pen.tscn"
const CHAPTER_12_SCENE_PATH: String = "res://scenes/chapters/chapter_12.tscn"
const HUD_SCENE_PATH: String = "res://scenes/ui/game_hud.tscn"
const MENU_SCENE_PATH: String = "res://scenes/ui/main_menu.tscn"
const FORBIDDEN_GLYPHS: Array[String] = ["→", "←", "↑", "▾", "▸", "∝", "★", "☆", "•", "−"]


func run_tests(tree: SceneTree) -> void:
	await _test_pen_prefab_and_reactive_behaviors(tree)
	await _test_hud_minus_button_and_main_menu_boss_entry(tree)
	await _test_chapter_12_boss_scene_and_acts(tree)


func _test_pen_prefab_and_reactive_behaviors(tree: SceneTree) -> void:
	assert_true(ResourceLoader.exists(PEN_SCENE_PATH), "teacher_red_pen.tscn must exist")
	var packed: PackedScene = load(PEN_SCENE_PATH) as PackedScene
	assert_not_null(packed, "teacher_red_pen.tscn must load as PackedScene")
	if packed == null:
		return

	PhysicsLaws.reset_to_defaults()
	var holder := Node3D.new()
	tree.root.add_child(holder)

	var pen: TeacherRedPenScript = packed.instantiate() as TeacherRedPenScript
	assert_not_null(pen, "teacher_red_pen.tscn must instantiate as TeacherRedPen")
	if pen == null:
		holder.queue_free()
		await tree.process_frame
		return
	pen.auto_spawn_initial_minus = false
	holder.add_child(pen)
	await tree.process_frame
	await tree.process_frame

	# Verify every mesh inside TeacherRedPen has a textured StandardMaterial3D
	var pen_meshes: Array[MeshInstance3D] = _collect_meshes(pen)
	assert_gt(float(pen_meshes.size()), 3.0, "TeacherRedPen prefab must have multiple 3D meshes")
	for mi: MeshInstance3D in pen_meshes:
		var mat: Material = mi.get_active_material(0)
		assert_true(
			mat is StandardMaterial3D and (mat as StandardMaterial3D).albedo_texture != null,
			"TeacherRedPen mesh '%s' must use textured StandardMaterial3D" % mi.name
		)

	# Verify signal tracking for reactive anti-gravity ceiling, heavy mass '!', stealable [-], and injection
	var events := {"ceiling": 0, "excl": 0, "stolen": 0, "injected": "", "comment": ""}
	pen.ink_ceiling_drawn.connect(func(_s: StaticBody3D, _p: Vector3) -> void:
		events["ceiling"] = int(events["ceiling"]) + 1
	)
	pen.exclamation_dropped.connect(func(_m: RigidBody3D, _p: Vector3) -> void:
		events["excl"] = int(events["excl"]) + 1
	)
	pen.minus_stolen.connect(func(c: int) -> void:
		events["stolen"] = c
	)
	pen.minus_injected.connect(func(eff: String) -> void:
		events["injected"] = eff
	)
	pen.teacher_comment.connect(func(k: String) -> void:
		events["comment"] = k
	)

	# Trigger anti-gravity -> solid ink ceiling drawn
	PhysicsLaws.gravity = -10.0
	await tree.process_frame
	assert_eq(int(events["ceiling"]), 1, "Anti-gravity (g < -0.5) must trigger TeacherRedPen ink_ceiling_drawn")
	assert_eq(str(events["comment"]), "pen.boss_ceiling", "Anti-gravity must emit pen.boss_ceiling comment")
	assert_eq(pen.get_active_strokes().size(), 1, "Pen must track spawned ceiling stroke")
	var stroke: StaticBody3D = pen.get_active_strokes()[0]
	assert_eq(stroke.collision_layer, 1, "Ink ceiling stroke must be solid World layer 1")

	# Cap strokes at MAX_INK_STROKES (4)
	for i: int in range(5):
		pen.trigger_ceiling_draw(Vector3(float(i) - 2.0, 5.0, 0.0))
	await tree.process_frame
	assert_eq(pen.get_active_strokes().size(), TeacherRedPenScript.MAX_INK_STROKES, "Pen must cap ink strokes at MAX_INK_STROKES")

	# Trigger heavy hero_mass -> 6.5 kg red '!' drop
	PhysicsLaws.hero_mass = 8.5
	await tree.process_frame
	assert_eq(int(events["excl"]), 1, "Heavy hero_mass >= 7.5 must trigger exclamation_dropped")
	assert_eq(str(events["comment"]), "pen.boss_exclamation", "Heavy mass must emit pen.boss_exclamation comment")
	var excls: Array[RigidBody3D] = pen.get_active_exclamations()
	assert_eq(excls.size(), 1, "Pen must track spawned exclamation weight")
	if not excls.is_empty():
		assert_approx(excls[0].mass, TeacherRedPenScript.EXCLAMATION_MASS, 0.01, "Dropped '!' weight must carry 6.5 kg mass")
		assert_eq(excls[0].collision_layer, 4, "Dropped '!' weight must use DynamicProps layer 4 for PressureGates")
		assert_true(excls[0].axis_lock_angular_z, "Dropped '!' weight must lock angular Z so it stays upright on plates")

	# Cap exclamations at MAX_EXCLAMATIONS (3)
	for i: int in range(4):
		pen.trigger_exclamation_drop(Vector3(float(i), 6.0, 0.0))
	await tree.process_frame
	assert_eq(pen.get_active_exclamations().size(), TeacherRedPenScript.MAX_EXCLAMATIONS, "Pen must cap exclamation weights")

	# Stealable [-] token + double-steal prevention + barrier shatter vs gravity invert
	var token: Area3D = pen.spawn_stealable_minus(Vector3(4.0, 1.0, 0.0))
	assert_not_null(token, "spawn_stealable_minus() must return Area3D token")
	assert_eq(pen.get_minus_charges(), 0, "Minus charges must start at 0")
	pen.steal_minus(token)
	assert_eq(pen.get_minus_charges(), 1, "Stealing token must increment minus charges to 1")
	pen.steal_minus(token)
	assert_eq(pen.get_minus_charges(), 1, "Already-stolen token must not grant duplicate charges")

		# Barrier present -> hides & disables it without freeing so reset_pen() can restore it
	var dummy_barrier := StaticBody3D.new()
	dummy_barrier.add_to_group("teacher_boss_barrier")
	var dummy_col := CollisionShape3D.new()
	dummy_col.shape = BoxShape3D.new()
	dummy_barrier.add_child(dummy_col)
	holder.add_child(dummy_barrier)
	var eff1: String = pen.use_stolen_minus()
	assert_eq(eff1, "barrier_shattered", "use_stolen_minus() must shatter active teacher_boss_barrier")
	assert_eq(pen.get_minus_charges(), 0, "Using minus must consume 1 charge")
	assert_false(dummy_barrier.is_in_group("teacher_boss_barrier"), "Shattered barrier must immediately leave group")
	assert_false(dummy_barrier.visible, "Shattered barrier must be hidden")
	assert_true(dummy_col.disabled, "Shattered barrier collider must be disabled")
	await tree.process_frame

	# No barrier -> inverts gravity
	PhysicsLaws.gravity = 9.8
	var token2: Area3D = pen.spawn_stealable_minus(Vector3(5.0, 1.0, 0.0))
	pen.steal_minus(token2)
	var eff2: String = pen.use_stolen_minus()
	assert_eq(eff2, "gravity_invert", "use_stolen_minus() without barrier must invert PhysicsLaws.gravity")
	assert_approx(PhysicsLaws.gravity, -9.8, 0.05, "Gravity must be inverted to -9.8")

	pen.reset_pen()
	await tree.process_frame
	assert_eq(pen.get_active_strokes().size(), 0, "reset_pen() must clear ink strokes")
	assert_eq(pen.get_active_exclamations().size(), 0, "reset_pen() must clear exclamation weights")
	assert_eq(pen.get_minus_charges(), 0, "reset_pen() must reset minus charges")
	assert_true(dummy_barrier.is_in_group("teacher_boss_barrier"), "reset_pen() must restore erased teacher_boss_barrier group")
	assert_true(dummy_barrier.visible, "reset_pen() must restore erased barrier visibility")
	assert_false(dummy_col.disabled, "reset_pen() must re-enable erased barrier collider")

	holder.queue_free()
	await tree.process_frame
	PhysicsLaws.reset_to_defaults()


func _test_hud_minus_button_and_main_menu_boss_entry(tree: SceneTree) -> void:
	var sv := SubViewport.new()
	sv.size = Vector2i(1280, 720)
	sv.gui_disable_input = false
	tree.root.add_child(sv)

	var ch12: ChapterController = (load(CHAPTER_12_SCENE_PATH) as PackedScene).instantiate() as ChapterController
	var hud: GameHUD = (load(HUD_SCENE_PATH) as PackedScene).instantiate() as GameHUD
	sv.add_child(ch12)
	sv.add_child(hud)
	await tree.process_frame
	hud.size = Vector2(1280.0, 720.0)
	hud.bind_chapter(ch12)
	hud.update_responsive_layout(Vector2(1280.0, 720.0))
	await tree.process_frame
	await tree.process_frame

	assert_true(hud.has_teacher_pen(), "HUD must detect TeacherRedPen in chapter_12")
	var minus_btn: Button = hud.find_child("MinusButton", true, false) as Button
	assert_not_null(minus_btn, "GameHUD must contain MinusButton")
	if minus_btn != null:
		assert_true(minus_btn.visible, "MinusButton must be visible in chapter_12")
		assert_true(minus_btn.disabled, "MinusButton must start disabled when 0 charges")

	var pen: TeacherRedPenScript = ch12.find_child("TeacherRedPen", true, false) as TeacherRedPenScript
	assert_not_null(pen, "chapter_12 must contain TeacherRedPen")
	if pen != null and minus_btn != null:
		pen.steal_minus(null)
		await tree.process_frame
		assert_false(minus_btn.disabled, "MinusButton must enable after stealing [-] charge")
		assert_true(minus_btn.text.contains("1"), "MinusButton text must show charge count")

		# Real SubViewport mouse click on MinusButton must trigger use_stolen_minus() and shatter barrier
		var pt: Vector2 = minus_btn.get_global_rect().get_center()
		var mm := InputEventMouseMotion.new()
		mm.position = pt
		mm.global_position = pt
		sv.push_input(mm)
		await tree.process_frame
		var down := InputEventMouseButton.new()
		down.button_index = MOUSE_BUTTON_LEFT
		down.button_mask = MOUSE_BUTTON_MASK_LEFT
		down.pressed = true
		down.position = pt
		down.global_position = pt
		sv.push_input(down)
		await tree.process_frame
		var up := InputEventMouseButton.new()
		up.button_index = MOUSE_BUTTON_LEFT
		up.pressed = false
		up.position = pt
		up.global_position = pt
		sv.push_input(up)
		await tree.process_frame
		await tree.process_frame
		assert_eq(pen.get_minus_charges(), 0, "Real click on MinusButton must consume charge and shatter boss barrier")

		# Physical KEY_E without logical keycode must also activate stolen minus
		pen.steal_minus(null)
		await tree.process_frame
		var key_e := InputEventKey.new()
		key_e.keycode = KEY_NONE
		key_e.physical_keycode = KEY_E
		key_e.pressed = true
		hud._unhandled_key_input(key_e)
		await tree.process_frame
		assert_eq(pen.get_minus_charges(), 0, "Physical KEY_E must consume stolen minus charge")

		# In-place reset_pen() must refresh MinusButton back to disabled, and bind_chapter(null) must hide it
		pen.steal_minus(null)
		await tree.process_frame
		assert_false(minus_btn.disabled, "MinusButton must enable before reset_pen()")
		pen.reset_pen()
		await tree.process_frame
		assert_true(minus_btn.disabled, "reset_pen() must refresh MinusButton back to disabled")
		hud.bind_chapter(null)
		await tree.process_frame
		assert_false(minus_btn.visible, "bind_chapter(null) must hide MinusButton")

	hud.queue_free()
	ch12.queue_free()
	sv.queue_free()
	await tree.process_frame

	# Verify MainMenu BossPenButton RU/EN & signal emission
	var menu: MainMenuUI = (load(MENU_SCENE_PATH) as PackedScene).instantiate() as MainMenuUI
	tree.root.add_child(menu)
	await tree.process_frame
	var boss_btn: Button = menu.find_child("BossPenButton", true, false) as Button
	assert_not_null(boss_btn, "MainMenu must contain BossPenButton")
	if boss_btn != null:
		assert_true(boss_btn.visible, "BossPenButton must be visible in PrologueRow")
		var picked := {"id": ""}
		menu.chapter_selected.connect(func(cid: String) -> void:
			picked["id"] = cid
		)
		boss_btn.emit_signal("pressed")
		assert_eq(str(picked["id"]), "chapter_12", "BossPenButton must emit chapter_selected('chapter_12')")

		Localization.set_language("en")
		await tree.process_frame
		assert_true(boss_btn.text.contains("Boss"), "BossPenButton must localize to EN ('Boss')")
		for bad: String in FORBIDDEN_GLYPHS:
			assert_false(boss_btn.text.contains(bad), "EN BossPenButton must have no tofu glyphs")
		Localization.set_language("ru")
		await tree.process_frame

	menu.queue_free()
	await tree.process_frame
	PhysicsLaws.reset_to_defaults()


func _test_chapter_12_boss_scene_and_acts(tree: SceneTree) -> void:
	assert_true(ResourceLoader.exists(CHAPTER_12_SCENE_PATH), "chapter_12.tscn must exist")
	var packed: PackedScene = load(CHAPTER_12_SCENE_PATH) as PackedScene
	assert_not_null(packed, "chapter_12.tscn must load")
	if packed == null:
		return

	var chapter: ChapterController = packed.instantiate() as ChapterController
	tree.root.add_child(chapter)
	await tree.process_frame
	await tree.physics_frame

	assert_eq(chapter.chapter_id, "chapter_12", "Chapter 12 chapter_id must be 'chapter_12'")
	assert_true(PhysicsLaws.is_feature_enabled("living_red_pen"), "chapter_12 must enable 'living_red_pen'")

	# Zero untextured meshes across entire chapter 12
	for mi: MeshInstance3D in _collect_meshes(chapter):
		var mat: Material = mi.get_active_material(0)
		assert_true(
			mat is StandardMaterial3D and (mat as StandardMaterial3D).albedo_texture != null,
			"Chapter 12 mesh '%s' must use textured StandardMaterial3D" % mi.name
		)

	# Font glyph safety
	for i: int in range(chapter.margin_notes.size()):
		for bad: String in FORBIDDEN_GLYPHS:
			assert_false(chapter.margin_notes[i].contains(bad), "Chapter 12 margin note must have no tofu glyph")
	for i: int in range(chapter.hints.size()):
		for bad: String in FORBIDDEN_GLYPHS:
			assert_false(chapter.hints[i].contains(bad), "Chapter 12 hint must have no tofu glyph")

	# Act 2 PressureGate1 must be unlatched and hold open when 6.5 kg '!' drops onto it
	var gate: PressureGate = chapter.find_child("PressureGate1", true, false) as PressureGate
	var pen: TeacherRedPenScript = chapter.find_child("TeacherRedPen", true, false) as TeacherRedPenScript
	var hero: HeroBall = chapter.get_hero()
	var barrier: Node3D = chapter.find_child("TeacherBossBarrier", true, false) as Node3D
	var goal: GoalFlag = chapter.get_goal()
	assert_not_null(gate, "chapter_12 must contain PressureGate1")
	assert_not_null(pen, "chapter_12 must contain TeacherRedPen")
	assert_not_null(hero, "chapter_12 must contain HeroBall")
	assert_not_null(barrier, "chapter_12 must contain TeacherBossBarrier")
	assert_not_null(goal, "chapter_12 must contain GoalFlag")

	if gate != null and pen != null and barrier != null and goal != null and hero != null:
		# Act 1: settle HeroBall onto StartDeck (top = 1.2), then anti-gravity ceiling must stay jumpable (<= 1.2 + 1.45)
		for _settle: int in range(30):
			await tree.physics_frame
		var start_hero_y: float = hero.global_position.y
		PhysicsLaws.gravity = -10.0
		await tree.process_frame
		var act1_strokes: Array[StaticBody3D] = pen.get_active_strokes()
		assert_eq(act1_strokes.size(), 1, "Act 1 anti-gravity must draw ink ceiling in chapter_12")
		if not act1_strokes.is_empty():
			var stroke_top: float = act1_strokes[0].global_position.y + TeacherRedPenScript.CEILING_SIZE.y * 0.5
			assert_true(stroke_top > start_hero_y + 0.35, "Act 1 ink ceiling must spawn above HeroBall top")
			assert_true(stroke_top <= 1.2 + 1.45, "Act 1 ink ceiling top must be jumpable from StartDeck under g = 9.8")
		PhysicsLaws.reset_to_defaults()
		await tree.process_frame

		assert_false(gate.latch_open, "Act 2 PressureGate1 must have latch_open == false")
		assert_approx(gate.required_mass, 6.0, 0.05, "Act 2 PressureGate1 must require 6.0 kg (less than 6.5 kg '!')")
		var excl: RigidBody3D = pen.trigger_exclamation_drop(gate.global_position + Vector3(0.0, 1.2, 0.0))
		for _step: int in range(45):
			await tree.physics_frame
		assert_true(gate.is_gate_open(), "Dropped 6.5 kg '!' must hold unlatched PressureGate1 open without HeroBall")
		if is_instance_valid(excl):
			excl.queue_free()

		# Act 3: HeroBall physically rolls into auto-spawned [-] token (body_entered), shatters barrier, reaches goal
		await tree.create_timer(0.05).timeout
		await tree.process_frame
		var token_node: Area3D = chapter.find_child("StealableMinus_0", true, false) as Area3D
		assert_not_null(token_node, "chapter_12 must auto-spawn StealableMinus_0")
		if token_node != null:
			hero.global_position = token_node.global_position
			for _step: int in range(8):
				await tree.physics_frame
				if pen.get_minus_charges() > 0:
					break
		assert_eq(pen.get_minus_charges(), 1, "HeroBall body_entered overlap must steal [-] token in Act 3")
		var res: String = pen.use_stolen_minus()
		assert_eq(res, "barrier_shattered", "Using stolen [-] in chapter_12 must shatter TeacherBossBarrier")
		await tree.physics_frame

		var completed := {"flag": false}
		chapter.chapter_completed.connect(func(_id: String, _t: float, _s: int) -> void:
			completed["flag"] = true
		)
		hero.global_position = goal.global_position + Vector3(0.0, 0.3, 0.0)
		for _step: int in range(15):
			await tree.physics_frame
			if bool(completed["flag"]):
				break
		assert_true(bool(completed["flag"]), "HeroBall must complete chapter_12 cleanly after shattering barrier")

	chapter.queue_free()
	await tree.process_frame
	await tree.physics_frame
	PhysicsLaws.reset_to_defaults()


func _collect_meshes(root: Node) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	if root == null or not is_instance_valid(root):
		return out
	if root is MeshInstance3D:
		out.append(root as MeshInstance3D)
	for child: Node in root.get_children():
		out.append_array(_collect_meshes(child))
	return out

