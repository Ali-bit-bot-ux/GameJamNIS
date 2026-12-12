class_name PaperFoldController
extends Node3D

## 2.5D accordion page-fold controller ([Tab]) that collapses FoldCenter,
## slides FoldRight flush against the left page, disables FoldCenter colliders,
## and safely transports or nudges HeroBall.

signal fold_state_changed(folded: bool)
signal fold_blocked(reason: String)

const MAT_PAPER_GRID_PATH: String = "res://resources/materials/mat_paper_grid.tres"
const MAT_FLAG_RED_PATH: String = "res://resources/materials/mat_flag_red.tres"
const HERO_BLOCK_MARGIN: float = 0.15
const SEAM_NUDGE_DISTANCE: float = 0.35
const RIGHT_PAGE_MARGIN: float = 0.20

@export var fold_center_x: float = 0.0
@export var fold_half_width: float = 3.2
@export var fold_duration: float = 0.34
@export var deck_top_y: float = 1.8
@export var center_node_path: NodePath = NodePath("../FoldCenter")
@export var right_node_path: NodePath = NodePath("../FoldRight")

var _is_folded: bool = false
var _fold_alpha: float = 0.0
var _fold_tween: Tween = null
var _riding_hero: Node3D = null

var _center_node: Node3D = null
var _right_node: Node3D = null

var _center_base_pos: Vector3 = Vector3.ZERO
var _center_base_scale: Vector3 = Vector3.ONE
var _center_base_rot: Vector3 = Vector3.ZERO
var _right_base_pos: Vector3 = Vector3.ZERO
var _right_base_x: float = 0.0
var _right_base_scale: Vector3 = Vector3.ONE
var _right_base_rot: Vector3 = Vector3.ZERO

var _saved_colliders: Array[Dictionary] = []

var _crease_visual: Node3D = null
var _left_leaf_pivot: Node3D = null
var _right_leaf_pivot: Node3D = null
var _crease_red_strip: MeshInstance3D = null
var _backdrop_crease_strip: MeshInstance3D = null


func _ready() -> void:
	_resolve_targets()
	_ensure_crease_visual()
	_apply_fold_alpha(0.0)


func _exit_tree() -> void:
	_kill_tween()


## Returns true when the page is currently folded (or folding toward folded).
func is_folded() -> bool:
	return _is_folded


## Returns the current fold progress in [0.0, 1.0].
func get_fold_alpha() -> float:
	return _fold_alpha


## Toggles between unfolded and folded page states.
func toggle_fold() -> bool:
	return set_folded(not _is_folded, false)


## Folds or unfolds the center strip. Returns false and emits fold_blocked if HeroBall blocks the fold.
func set_folded(folded: bool, instant: bool = false) -> bool:
	_resolve_targets()
	_ensure_crease_visual()

	var target_alpha: float = 1.0 if folded else 0.0
	if _is_folded == folded:
		if instant and absf(_fold_alpha - target_alpha) > 0.0001:
			_kill_tween()
			_apply_fold_alpha(target_alpha)
			_set_center_colliders_enabled(not folded)
		return true

	var hero: Node3D = _find_hero()
	_riding_hero = null
	if folded:
		if hero != null and is_instance_valid(hero):
			if absf(hero.global_position.x - fold_center_x) < (fold_half_width - HERO_BLOCK_MARGIN):
				fold_blocked.emit("Hero inside fold zone")
				return false
			if hero.global_position.x >= (fold_center_x + fold_half_width - RIGHT_PAGE_MARGIN):
				_riding_hero = hero
	else:
		if hero != null and is_instance_valid(hero):
			var seam_x: float = fold_center_x - fold_half_width
			if hero.global_position.x >= seam_x:
				_riding_hero = hero
			elif absf(hero.global_position.x - seam_x) < SEAM_NUDGE_DISTANCE:
				var nudge_x: float = seam_x - SEAM_NUDGE_DISTANCE
				_shift_hero_x(hero, nudge_x - hero.global_position.x)

	_is_folded = folded
	_kill_tween()

	if folded:
		_set_center_colliders_enabled(false)

	if instant or not is_inside_tree():
		_apply_fold_alpha(target_alpha)
		_riding_hero = null
		if not folded:
			_set_center_colliders_enabled(true)
	else:
		_fold_tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		_fold_tween.tween_method(_apply_fold_alpha, _fold_alpha, target_alpha, maxf(0.01, fold_duration))
		_fold_tween.tween_callback(_on_fold_tween_finished)

	_play_fold_feedback()
	fold_state_changed.emit(_is_folded)
	return true


func _resolve_targets() -> void:
	if _center_node == null:
		_center_node = get_node_or_null(center_node_path) as Node3D
		if _center_node != null:
			_center_base_pos = _center_node.position
			_center_base_scale = _center_node.scale
			_center_base_rot = _center_node.rotation
			_snapshot_center_colliders(_center_node)

	if _right_node == null:
		_right_node = get_node_or_null(right_node_path) as Node3D
		if _right_node != null:
			_right_base_pos = _right_node.position
			_right_base_x = _right_node.position.x
			_right_base_scale = _right_node.scale
			_right_base_rot = _right_node.rotation


func _snapshot_center_colliders(root: Node) -> void:
	_saved_colliders.clear()
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var cur: Node = stack.pop_back()
		if cur is CollisionShape3D:
			var col_shape: CollisionShape3D = cur as CollisionShape3D
			_saved_colliders.append({
				"node": col_shape,
				"kind": "shape",
				"disabled": col_shape.disabled,
			})
		elif cur is CollisionObject3D:
			var col_obj: CollisionObject3D = cur as CollisionObject3D
			var entry: Dictionary = {
				"node": col_obj,
				"kind": "area" if cur is Area3D else "body",
				"collision_layer": col_obj.collision_layer,
			}
			if cur is Area3D:
				entry["monitoring"] = (cur as Area3D).monitoring
			_saved_colliders.append(entry)
		for child: Node in cur.get_children():
			stack.append(child)


func _set_center_colliders_enabled(enabled: bool) -> void:
	for entry: Dictionary in _saved_colliders:
		var node_var: Variant = entry.get("node", null)
		if node_var == null or not is_instance_valid(node_var):
			continue
		var kind: String = str(entry.get("kind", ""))
		if kind == "shape":
			var shape_node: CollisionShape3D = node_var as CollisionShape3D
			if shape_node != null:
				shape_node.disabled = bool(entry.get("disabled", false)) if enabled else true
		elif kind == "area":
			var area_node: Area3D = node_var as Area3D
			if area_node != null:
				area_node.collision_layer = int(entry.get("collision_layer", 0)) if enabled else 0
				area_node.monitoring = bool(entry.get("monitoring", true)) if enabled else false
		elif kind == "body":
			var body_node: CollisionObject3D = node_var as CollisionObject3D
			if body_node != null:
				body_node.collision_layer = int(entry.get("collision_layer", 0)) if enabled else 0


func _apply_fold_alpha(alpha: float) -> void:
	_fold_alpha = clampf(alpha, 0.0, 1.0)

	if _center_node != null and is_instance_valid(_center_node):
		var sx: float = lerpf(_center_base_scale.x, 0.005, _fold_alpha)
		_center_node.scale = Vector3(sx, _center_base_scale.y, _center_base_scale.z)
		_center_node.position = Vector3(
			_center_base_pos.x + (fold_center_x - _center_base_pos.x) * _fold_alpha * 0.995,
			_center_base_pos.y,
			_center_base_pos.z
		)
		_center_node.rotation = _center_base_rot
		_center_node.visible = (_fold_alpha < 0.98)

	if _right_node != null and is_instance_valid(_right_node):
		var old_right_x: float = _right_node.position.x
		var new_right_x: float = _right_base_x - fold_half_width * 2.0 * _fold_alpha
		_right_node.position = Vector3(
			new_right_x,
			_right_base_pos.y,
			_right_base_pos.z
		)
		_right_node.scale = _right_base_scale
		_right_node.rotation = _right_base_rot
		if _riding_hero != null and is_instance_valid(_riding_hero):
			var dx: float = new_right_x - old_right_x
			if absf(dx) > 0.00001:
				_shift_hero_x(_riding_hero, dx)

	_update_crease_visual()


func _ensure_crease_visual() -> void:
	if _crease_visual != null and is_instance_valid(_crease_visual):
		return

	var existing: Node3D = get_node_or_null("FoldCreaseVisual") as Node3D
	if existing != null:
		_crease_visual = existing
		_left_leaf_pivot = existing.get_node_or_null("LeftLeafPivot") as Node3D
		_right_leaf_pivot = existing.get_node_or_null("RightLeafPivot") as Node3D
		_crease_red_strip = existing.get_node_or_null("CreaseRedStrip") as MeshInstance3D
		_backdrop_crease_strip = existing.get_node_or_null("BackdropCreaseStrip") as MeshInstance3D
		return

	var mat_paper: Material = load(MAT_PAPER_GRID_PATH) as Material if ResourceLoader.exists(MAT_PAPER_GRID_PATH) else null
	var mat_red: Material = load(MAT_FLAG_RED_PATH) as Material if ResourceLoader.exists(MAT_FLAG_RED_PATH) else null

	_crease_visual = Node3D.new()
	_crease_visual.name = "FoldCreaseVisual"
	_crease_visual.position = Vector3(fold_center_x - position.x, 0.0, 0.0)
	add_child(_crease_visual)

	_left_leaf_pivot = Node3D.new()
	_left_leaf_pivot.name = "LeftLeafPivot"
	_crease_visual.add_child(_left_leaf_pivot)

	var left_leaf := MeshInstance3D.new()
	left_leaf.name = "LeftLeafMesh"
	var left_box := BoxMesh.new()
	left_box.size = Vector3(fold_half_width, 0.07, 2.05)
	left_leaf.mesh = left_box
	left_leaf.position = Vector3(fold_half_width * 0.5, 0.0, 0.0)
	if mat_paper != null:
		left_leaf.material_override = mat_paper
	_left_leaf_pivot.add_child(left_leaf)

	_right_leaf_pivot = Node3D.new()
	_right_leaf_pivot.name = "RightLeafPivot"
	_crease_visual.add_child(_right_leaf_pivot)

	var right_leaf := MeshInstance3D.new()
	right_leaf.name = "RightLeafMesh"
	var right_box := BoxMesh.new()
	right_box.size = Vector3(fold_half_width, 0.07, 2.05)
	right_leaf.mesh = right_box
	right_leaf.position = Vector3(-fold_half_width * 0.5, 0.0, 0.0)
	if mat_paper != null:
		right_leaf.material_override = mat_paper
	_right_leaf_pivot.add_child(right_leaf)

	_crease_red_strip = MeshInstance3D.new()
	_crease_red_strip.name = "CreaseRedStrip"
	var strip_box := BoxMesh.new()
	strip_box.size = Vector3(0.14, 0.12, 2.12)
	_crease_red_strip.mesh = strip_box
	if mat_red != null:
		_crease_red_strip.material_override = mat_red
	_crease_visual.add_child(_crease_red_strip)

	_backdrop_crease_strip = MeshInstance3D.new()
	_backdrop_crease_strip.name = "BackdropCreaseStrip"
	var back_box := BoxMesh.new()
	back_box.size = Vector3(0.16, 11.6, 0.08)
	_backdrop_crease_strip.mesh = back_box
	if mat_red != null:
		_backdrop_crease_strip.material_override = mat_red
	_crease_visual.add_child(_backdrop_crease_strip)


func _update_crease_visual() -> void:
	if _crease_visual == null or not is_instance_valid(_crease_visual):
		return
	_crease_visual.position = Vector3(fold_center_x - position.x, 0.0, 0.0)

	var in_transition: bool = _fold_alpha > 0.01 and _fold_alpha < 0.99
	var is_fully_folded: bool = _fold_alpha >= 0.99

	if in_transition:
		var cos_a: float = clampf(1.0 - _fold_alpha, 0.0, 1.0)
		var tilt: float = acos(cos_a)
		var z_pop: float = 0.35 * sin(_fold_alpha * PI)
		var peak_x: float = -fold_half_width * _fold_alpha
		var peak_y: float = deck_top_y + fold_half_width * sin(tilt)

		if _left_leaf_pivot != null:
			_left_leaf_pivot.visible = true
			_left_leaf_pivot.position = Vector3(-fold_half_width, deck_top_y, z_pop)
			_left_leaf_pivot.rotation = Vector3(0.0, 0.0, tilt)
		if _right_leaf_pivot != null:
			_right_leaf_pivot.visible = true
			_right_leaf_pivot.position = Vector3(fold_half_width * (1.0 - 2.0 * _fold_alpha), deck_top_y, z_pop)
			_right_leaf_pivot.rotation = Vector3(0.0, 0.0, -tilt)
		if _crease_red_strip != null:
			_crease_red_strip.visible = true
			_crease_red_strip.position = Vector3(peak_x, peak_y, z_pop)
		if _backdrop_crease_strip != null:
			_backdrop_crease_strip.visible = false
	elif is_fully_folded:
		if _left_leaf_pivot != null:
			_left_leaf_pivot.visible = false
		if _right_leaf_pivot != null:
			_right_leaf_pivot.visible = false
		if _crease_red_strip != null:
			_crease_red_strip.visible = true
			_crease_red_strip.position = Vector3(-fold_half_width, deck_top_y - 0.01, 0.0)
		if _backdrop_crease_strip != null:
			_backdrop_crease_strip.visible = true
			_backdrop_crease_strip.position = Vector3(-fold_half_width, 5.8, -1.10)
	else:
		if _left_leaf_pivot != null:
			_left_leaf_pivot.visible = false
		if _right_leaf_pivot != null:
			_right_leaf_pivot.visible = false
		if _crease_red_strip != null:
			_crease_red_strip.visible = false
		if _backdrop_crease_strip != null:
			_backdrop_crease_strip.visible = false


func _on_fold_tween_finished() -> void:
	_riding_hero = null
	if not _is_folded:
		_set_center_colliders_enabled(true)


func _kill_tween() -> void:
	if _fold_tween != null and _fold_tween.is_valid():
		_fold_tween.kill()
	_fold_tween = null


func _find_hero() -> Node3D:
	var parent_node: Node = get_parent()
	while parent_node != null:
		if parent_node.has_method("get_hero"):
			var ch_hero: Variant = parent_node.call("get_hero")
			if ch_hero is Node3D and is_instance_valid(ch_hero):
				return ch_hero as Node3D
		var local_hero: Node3D = _find_group_node_in_subtree(parent_node, "hero")
		if local_hero != null:
			return local_hero
		parent_node = parent_node.get_parent()

	if is_inside_tree() and get_tree() != null:
		return get_tree().get_first_node_in_group("hero") as Node3D
	return null


func _find_group_node_in_subtree(root: Node, group_name: String) -> Node3D:
	if root is Node3D and root.is_in_group(group_name):
		return root as Node3D
	for child: Node in root.get_children():
		var found: Node3D = _find_group_node_in_subtree(child, group_name)
		if found != null:
			return found
	return null


func _shift_hero_x(hero: Node3D, delta_x: float) -> void:
	var next_pos := Vector3(hero.global_position.x + delta_x, hero.global_position.y, hero.global_position.z)
	hero.global_position = next_pos
	if hero is RigidBody3D:
		var rb: RigidBody3D = hero as RigidBody3D
		rb.sleeping = false
		if rb.is_inside_tree() and rb.get_rid().is_valid():
			PhysicsServer3D.body_set_state(rb.get_rid(), PhysicsServer3D.BODY_STATE_TRANSFORM, rb.global_transform)


func _play_fold_feedback() -> void:
	if not is_inside_tree() or get_tree() == null:
		return
	if DisplayServer.get_name() != "headless":
		var audio_mgr: Node = get_tree().root.get_node_or_null("AudioManager")
		if audio_mgr != null and audio_mgr.has_method("play_sfx"):
			audio_mgr.call("play_sfx", "paper_fold")

	var vfx_mgr: Node = _find_vfx_manager()
	if vfx_mgr != null and vfx_mgr.has_method("spawn_dust_puff"):
		var seam_x: float = fold_center_x - fold_half_width if _is_folded else fold_center_x
		vfx_mgr.call("spawn_dust_puff", Vector3(seam_x, 2.0, 0.0), 1.2)


func _find_vfx_manager() -> Node:
	var node: Node = get_parent()
	while node != null:
		if node.has_method("get_vfx_manager"):
			var vfx: Variant = node.call("get_vfx_manager")
			if vfx is Node and is_instance_valid(vfx):
				return vfx as Node
		node = node.get_parent()
	return null
