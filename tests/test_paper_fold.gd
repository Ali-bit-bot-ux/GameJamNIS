extends TestCase

const PAPER_FOLD_SCRIPT_PATH: String = "res://scripts/entities/paper_fold_controller.gd"
const HERO_BALL_SCENE_PATH: String = "res://scenes/prefabs/hero_ball.tscn"
const GAME_HUD_SCENE_PATH: String = "res://scenes/ui/game_hud.tscn"
const CHAPTER_1_SCENE_PATH: String = "res://scenes/chapters/chapter_1.tscn"
const CHAPTER_10_SCENE_PATH: String = "res://scenes/chapters/chapter_10.tscn"
const MAT_WOOD_PATH: String = "res://resources/materials/mat_wood_desk.tres"


func run_tests(tree: SceneTree) -> void:
	await _test_paper_fold_controller_mechanics(tree)
	await _test_hud_fold_button_and_tab_hotkey(tree)


func _test_paper_fold_controller_mechanics(tree: SceneTree) -> void:
	assert_true(ResourceLoader.exists(PAPER_FOLD_SCRIPT_PATH), "paper_fold_controller.gd must exist")
	if not ResourceLoader.exists(PAPER_FOLD_SCRIPT_PATH):
		return

	var fold_script: GDScript = load(PAPER_FOLD_SCRIPT_PATH) as GDScript
	assert_not_null(fold_script, "paper_fold_controller.gd must load as GDScript")
	if fold_script == null:
		return

	var arena := Node3D.new()
	arena.name = "PaperFoldArena"
	tree.root.add_child(arena)

	var left_floor := _make_static_box("LeftFloor", Vector3(-8.2, 0.9, 0.0), Vector3(10.0, 1.8, 1.6))
	arena.add_child(left_floor)

	var fold_center := Node3D.new()
	fold_center.name = "FoldCenter"
	var center_wall := _make_static_box("CenterDividerWall", Vector3(0.0, 4.0, 0.0), Vector3(0.7, 8.0, 1.6))
	fold_center.add_child(center_wall)
	var center_area := Area3D.new()
	center_area.name = "CenterHazardArea"
	var area_col := CollisionShape3D.new()
	var area_box := BoxShape3D.new()
	area_box.size = Vector3(6.0, 0.3, 1.2)
	area_col.shape = area_box
	center_area.add_child(area_col)
	fold_center.add_child(center_area)
	arena.add_child(fold_center)

	var fold_right := Node3D.new()
	fold_right.name = "FoldRight"
	var right_floor := _make_static_box("RightFloor", Vector3(8.2, 0.9, 0.0), Vector3(10.0, 1.8, 1.6))
	fold_right.add_child(right_floor)
	arena.add_child(fold_right)

	var hero: HeroBall = (load(HERO_BALL_SCENE_PATH) as PackedScene).instantiate() as HeroBall
	hero.position = Vector3(-6.0, 2.3, 0.0)
	arena.add_child(hero)

	var controller: Node3D = fold_script.new() as Node3D
	controller.name = "PaperFoldController"
	controller.set("fold_center_x", 0.0)
	controller.set("fold_half_width", 3.2)
	controller.set("fold_duration", 0.34)
	controller.set("center_node_path", NodePath("../FoldCenter"))
	controller.set("right_node_path", NodePath("../FoldRight"))
	arena.add_child(controller)

	await tree.process_frame

	assert_true(controller.has_signal("fold_state_changed"), "PaperFoldController must define fold_state_changed")
	assert_true(controller.has_signal("fold_blocked"), "PaperFoldController must define fold_blocked")
	var top_y_var: Variant = controller.get("deck_top_y")
	assert_not_null(top_y_var, "PaperFoldController must expose deck_top_y")
	if top_y_var != null:
		assert_approx(float(top_y_var), 1.8, 0.001, "PaperFoldController must expose deck_top_y == 1.8")
	assert_false(bool(controller.call("is_folded")), "PaperFoldController must start unfolded (is_folded() == false)")
	assert_approx(float(controller.call("get_fold_alpha")), 0.0, 0.001, "Initial fold alpha must be 0.0")

	# Verify FoldCreaseVisual mesh materials all have albedo_texture != null
	var crease_meshes: Array[MeshInstance3D] = []
	_collect_meshes(controller, crease_meshes)
	assert_true(crease_meshes.size() >= 2, "PaperFoldController must build FoldCreaseVisual leaf meshes (>= 2)")
	for m: MeshInstance3D in crease_meshes:
		var mat: Material = _get_effective_material(m)
		assert_true(mat is StandardMaterial3D and (mat as StandardMaterial3D).albedo_texture != null, "Crease mesh %s must have textured StandardMaterial3D" % m.name)

	var state_events: Array[bool] = []
	var blocked_reasons: Array[String] = []
	controller.connect("fold_state_changed", func(folded: bool) -> void:
		state_events.append(folded)
	)
	controller.connect("fold_blocked", func(reason: String) -> void:
		blocked_reasons.append(reason)
	)

	# Block folding when HeroBall is inside fold zone |x - 0.0| < 3.05
	hero.global_position = Vector3(0.5, 2.3, 0.0)
	await tree.physics_frame
	var blocked_ok: bool = bool(controller.call("set_folded", true, true))
	assert_false(blocked_ok, "set_folded(true) must return false when HeroBall is inside fold zone")
	assert_false(bool(controller.call("is_folded")), "is_folded() must stay false after blocked fold")
	assert_eq(blocked_reasons.size(), 1, "Blocked fold must emit fold_blocked once")

	# Move HeroBall onto LeftFloor outside fold zone, fold -> FoldCenter colliders disabled, FoldRight shifted by -6.4
	hero.global_position = Vector3(-6.0, 2.3, 0.0)
	await tree.physics_frame
	var folded_ok: bool = bool(controller.call("set_folded", true, true))
	assert_true(folded_ok, "set_folded(true, true) must succeed when HeroBall is clear of fold zone")
	assert_true(bool(controller.call("is_folded")), "is_folded() must be true after folding")
	assert_approx(float(controller.call("get_fold_alpha")), 1.0, 0.001, "Fold alpha must be 1.0 after instant fold")
	assert_approx(fold_right.position.x, -6.4, 0.001, "FoldRight must shift left by -2 * fold_half_width (-6.4)")
	assert_false(fold_center.visible, "FoldCenter must become invisible when folded")

	var wall_col: CollisionShape3D = center_wall.get_node("CollisionShape3D") as CollisionShape3D
	assert_true(wall_col.disabled, "CenterDividerWall CollisionShape3D must be disabled when folded")
	assert_eq(center_wall.collision_layer, 0, "CenterDividerWall collision_layer must be 0 when folded")
	assert_false(center_area.monitoring, "CenterHazardArea monitoring must be false when folded")
	assert_approx(hero.global_position.x, -6.0, 0.05, "HeroBall on LeftFloor must stay at x=-6.0 when folded")

	# Unfold back
	var unfolded_ok: bool = bool(controller.call("set_folded", false, true))
	assert_true(unfolded_ok, "set_folded(false, true) must succeed")
	assert_false(bool(controller.call("is_folded")), "is_folded() must return false after unfolding")
	assert_approx(float(controller.call("get_fold_alpha")), 0.0, 0.001, "Fold alpha must be 0.0 after instant unfold")
	assert_approx(fold_right.position.x, 0.0, 0.001, "FoldRight must return to x=0.0 after unfolding")
	assert_true(fold_center.visible, "FoldCenter must become visible again when unfolded")
	assert_false(wall_col.disabled, "CenterDividerWall CollisionShape3D must be restored when unfolded")
	assert_eq(center_wall.collision_layer, 1, "CenterDividerWall collision_layer must be restored to 1 when unfolded")
	assert_true(center_area.monitoring, "CenterHazardArea monitoring must be restored to true when unfolded")

	# Hero standing on FoldRight (x = 7.0 >= 3.0) rides along -6.4 when folded, and +6.4 when unfolded
	hero.linear_velocity = Vector3.ZERO
	hero.angular_velocity = Vector3.ZERO
	hero.global_position = Vector3(7.0, 2.3, 0.0)
	await tree.physics_frame
	assert_true(bool(controller.call("set_folded", true, true)), "Folding with HeroBall on FoldRight must succeed")
	assert_approx(hero.global_position.x, 0.6, 0.08, "HeroBall on FoldRight (x=7.0) must move by -6.4 to x=0.6 when folded")
	assert_true(bool(controller.call("set_folded", false, true)), "Unfolding with HeroBall on FoldRight must succeed")
	assert_approx(hero.global_position.x, 7.0, 0.08, "HeroBall on FoldRight (x=0.6) must move by +6.4 back to x=7.0 when unfolded")

	# Hero standing right on left side of seam (-3.25) when unfolding gets nudged safely left of seam
	assert_true(bool(controller.call("set_folded", true, true)), "Re-fold for seam nudge test")
	hero.linear_velocity = Vector3.ZERO
	hero.global_position = Vector3(-3.3, 2.3, 0.0)
	await tree.physics_frame
	assert_true(bool(controller.call("set_folded", false, true)), "Unfold near seam must succeed")
	assert_true(hero.global_position.x <= -3.5, "HeroBall near left edge of seam (-3.3) must be nudged safely left of seam (got %.2f)" % hero.global_position.x)

	assert_true(state_events.size() >= 4, "fold_state_changed must emit on each state transition")

	arena.queue_free()
	await tree.process_frame
	await tree.physics_frame


func _test_hud_fold_button_and_tab_hotkey(tree: SceneTree) -> void:
	assert_true(ResourceLoader.exists(GAME_HUD_SCENE_PATH), "game_hud.tscn must exist")
	var hud: GameHUD = (load(GAME_HUD_SCENE_PATH) as PackedScene).instantiate() as GameHUD
	tree.root.add_child(hud)
	await tree.process_frame

	assert_true(hud.has_method("has_fold_controller"), "GameHUD must expose has_fold_controller()")
	var fold_btn: Button = hud.find_child("FoldButton", true, false) as Button
	assert_not_null(fold_btn, "GameHUD TopBarFlow must contain FoldButton")

	# Hidden in chapter_1
	var ch1: Node3D = (load(CHAPTER_1_SCENE_PATH) as PackedScene).instantiate() as Node3D
	tree.root.add_child(ch1)
	await tree.process_frame
	hud.bind_chapter(ch1 as ChapterController)
	await tree.process_frame

	assert_false(bool(hud.call("has_fold_controller")), "has_fold_controller() must be false in chapter_1")
	if fold_btn != null:
		assert_false(fold_btn.visible, "FoldButton must be hidden in chapter_1")

	ch1.queue_free()
	await tree.process_frame

	# Visible in chapter_10, KEY_TAB toggles fold
	assert_true(ResourceLoader.exists(CHAPTER_10_SCENE_PATH), "chapter_10.tscn must exist for HUD FoldButton test")
	if ResourceLoader.exists(CHAPTER_10_SCENE_PATH):
		var ch10: Node3D = (load(CHAPTER_10_SCENE_PATH) as PackedScene).instantiate() as Node3D
		tree.root.add_child(ch10)
		await tree.process_frame
		hud.bind_chapter(ch10 as ChapterController)
		await tree.process_frame

		assert_true(bool(hud.call("has_fold_controller")), "has_fold_controller() must be true in chapter_10")
		if fold_btn != null:
			assert_true(fold_btn.visible, "FoldButton must be visible in chapter_10")
			assert_true(fold_btn.text.contains("Tab"), "FoldButton text must mention Tab")

		var pfc: Node = ch10.find_child("PaperFoldController", true, false)
		assert_not_null(pfc, "chapter_10 must contain PaperFoldController")
		if pfc != null:
			assert_false(bool(pfc.call("is_folded")), "chapter_10 PaperFoldController must start unfolded")
			var ev_tab := InputEventKey.new()
			ev_tab.keycode = KEY_TAB
			ev_tab.pressed = true
			ev_tab.echo = false
			hud._unhandled_key_input(ev_tab)
			await tree.process_frame
			assert_true(bool(pfc.call("is_folded")), "Pressing KEY_TAB in chapter_10 must fold the page")
			if fold_btn != null:
				assert_true(fold_btn.text.contains("Развернуть") or fold_btn.text.contains("Unfold"), "FoldButton text must switch to Unfold when folded")

			# Check FoldButton + TopBarPanel fit inside desktop and mobile viewports
			var top_bar: Control = hud.find_child("TopBarPanel", true, false) as Control
			if top_bar != null:
				for vp_size: Vector2 in [Vector2(1280.0, 720.0), Vector2(844.0, 390.0)]:
					hud.size = vp_size
					hud.update_responsive_layout(vp_size)
					await tree.process_frame
					assert_true(top_bar.get_global_rect().end.x <= vp_size.x + 1.0, "TopBarPanel with FoldButton must fit width at %s" % str(vp_size))
					assert_true(top_bar.get_global_rect().end.y <= vp_size.y + 1.0, "TopBarPanel with FoldButton must fit height at %s" % str(vp_size))

			# Test KEY_TAB via _input while a HUD button holds GUI focus!
			assert_true(bool(pfc.call("set_folded", false, true)), "Reset fold before _input focus test")
			var menu_btn: Button = hud.find_child("MenuButton", true, false) as Button
			if menu_btn != null:
				menu_btn.grab_focus()
				await tree.process_frame
				assert_true(menu_btn.has_focus(), "MenuButton must hold GUI focus before KEY_TAB _input check")
			hud._input(ev_tab)
			await tree.process_frame
			assert_true(bool(pfc.call("is_folded")), "KEY_TAB in GameHUD._input must fold page even while HUD button has GUI focus")

			# While modal blocking is enabled, KEY_TAB must not toggle fold
			if hud.has_method("set_modal_blocking"):
				hud.call("set_modal_blocking", true)
				hud._input(ev_tab)
				hud._unhandled_key_input(ev_tab)
				await tree.process_frame
				assert_true(bool(pfc.call("is_folded")), "KEY_TAB must be ignored when modal_blocking=true")
				hud.call("set_modal_blocking", false)

			# ChapterController.restart_chapter() must unfold PaperFoldController
			ch10.call("restart_chapter")
			await tree.process_frame
			await tree.physics_frame
			assert_false(bool(pfc.call("is_folded")), "ChapterController.restart_chapter() must unfold PaperFoldController")

			# Unfold, move HeroBall inside fold zone, verify blocked toast
			assert_true(bool(pfc.call("set_folded", false, true)), "Unfold before blocked toast check")
			var hero_ch10: HeroBall = ch10.call("get_hero") as HeroBall
			var oob_toast: Control = hud.find_child("OobToast", true, false) as Control
			var oob_label: Label = hud.find_child("OobLabel", true, false) as Label
			if hero_ch10 != null:
				hero_ch10.global_position = Vector3(0.0, 2.5, 0.0)
				await tree.physics_frame
				hud._unhandled_key_input(ev_tab)
				await tree.process_frame
				assert_false(bool(pfc.call("is_folded")), "Blocked KEY_TAB must keep is_folded() == false")
				if oob_toast != null and oob_label != null:
					assert_true(oob_toast.visible, "Blocked fold must show OobToast notice")
					assert_eq(oob_label.text, "Выйди из зоны сгиба!", "Blocked fold toast must display localized fold_blocked message")

		ch10.queue_free()
		await tree.process_frame

	hud.queue_free()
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


func _collect_meshes(node: Node, out: Array[MeshInstance3D]) -> void:
	if node is MeshInstance3D:
		out.append(node as MeshInstance3D)
	for child: Node in node.get_children():
		_collect_meshes(child, out)


func _get_effective_material(mesh_node: MeshInstance3D) -> Material:
	if mesh_node.material_override != null:
		return mesh_node.material_override
	if mesh_node.mesh != null and mesh_node.mesh.get_surface_count() > 0:
		var surf_mat: Material = mesh_node.get_surface_override_material(0)
		if surf_mat != null:
			return surf_mat
		return mesh_node.mesh.surface_get_material(0)
	return null
