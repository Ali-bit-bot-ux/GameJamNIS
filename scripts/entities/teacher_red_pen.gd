class_name TeacherRedPen
extends Node3D

## Living 3D antagonist ("Красная Ручка Учителя") that hovers across the textbook spread,
## reacts live to extreme law changes (drawing crimson ceiling lines when g < -0.5 and
## dropping heavy 6.5 kg '!' weights when hero_mass >= 7.5), and exposes stealable [-] charges
## that shatter final barriers on [E].

signal ink_ceiling_drawn(stroke_node: StaticBody3D, pos: Vector3)
signal exclamation_dropped(mark_node: RigidBody3D, pos: Vector3)
signal minus_spawned(token_node: Area3D, pos: Vector3)
signal minus_stolen(charges: int)
signal minus_injected(effect_name: String)
signal teacher_comment(loc_key: String)

const MAT_FLAG_RED_PATH: String = "res://resources/materials/mat_flag_red.tres"
const MAT_BRASS_HERO_PATH: String = "res://resources/materials/mat_brass_hero.tres"
const MAT_PAPER_LINED_PATH: String = "res://resources/materials/mat_paper_lined.tres"

const MAX_INK_STROKES: int = 4
const MAX_EXCLAMATIONS: int = 3
const CEILING_COOLDOWN_SEC: float = 3.2
const EXCLAMATION_COOLDOWN_SEC: float = 3.5
const CEILING_SIZE: Vector3 = Vector3(4.6, 0.28, 1.5)
const CEILING_OFFSET_Y: float = 0.80
const EXCLAMATION_MASS: float = 6.5

@export var hero_path: NodePath = NodePath("../HeroBall")
@export var hover_height_offset: float = 3.8
@export var auto_spawn_initial_minus: bool = true
@export var initial_minus_offset: Vector3 = Vector3(8.5, 0.75, 0.0)

var _hero: Node3D = null
var _hover_time: float = 0.0
var _swoop_timer: float = 0.0
var _swoop_target: Vector3 = Vector3.ZERO
var _ceiling_cooldown: float = 0.0
var _exclamation_cooldown: float = 0.0
var _minus_charges: int = 0
var _was_antigrav: bool = false
var _was_heavy_mass: bool = false
var _ready_settled: bool = false

var _ink_strokes: Array[StaticBody3D] = []
var _exclamations: Array[RigidBody3D] = []
var _minus_tokens: Array[Area3D] = []
var _erased_barriers: Array[Node] = []

var _mat_red: Material = null
var _mat_brass: Material = null
var _mat_paper: Material = null

var _ceiling_mesh_cached: BoxMesh = null
var _ceiling_shape_cached: BoxShape3D = null
var _excl_stem_mesh: BoxMesh = null
var _excl_dot_mesh: BoxMesh = null
var _excl_stem_shape: BoxShape3D = null
var _excl_dot_shape: BoxShape3D = null
var _token_plate_mesh: BoxMesh = null
var _token_bar_mesh: BoxMesh = null
var _token_shape: SphereShape3D = null

@onready var _pen_visual: Node3D = get_node_or_null("PenVisual") as Node3D


func _ready() -> void:
	_load_materials()
	_hero = _resolve_hero()
	if _pen_visual == null:
		_pen_visual = self

	_was_antigrav = PhysicsLaws.gravity < -0.5
	_was_heavy_mass = PhysicsLaws.get_effective_hero_mass() >= 7.5

	if not PhysicsLaws.laws_changed.is_connected(_on_physics_laws_changed):
		PhysicsLaws.laws_changed.connect(_on_physics_laws_changed)

	if auto_spawn_initial_minus:
		call_deferred("_spawn_initial_minus_if_needed")
	call_deferred("_mark_ready_settled")


func _exit_tree() -> void:
	if PhysicsLaws.laws_changed.is_connected(_on_physics_laws_changed):
		PhysicsLaws.laws_changed.disconnect(_on_physics_laws_changed)
	_cleanup_spawned_nodes(true)


func _process(delta: float) -> void:
	var dt: float = maxf(0.0, delta)
	_hover_time += dt
	if _ceiling_cooldown > 0.0:
		_ceiling_cooldown = maxf(0.0, _ceiling_cooldown - dt)
	if _exclamation_cooldown > 0.0:
		_exclamation_cooldown = maxf(0.0, _exclamation_cooldown - dt)

	var target_pos: Vector3 = global_position
	var hero: Node3D = _resolve_hero()
	if _swoop_timer > 0.0:
		_swoop_timer = maxf(0.0, _swoop_timer - dt)
		target_pos = _swoop_target + Vector3(sin(_hover_time * 36.0) * 0.25, 0.0, 0.0)
	elif hero != null and is_instance_valid(hero):
		target_pos = Vector3(
			clampf(hero.global_position.x + 1.2, -16.0, 16.0),
			clampf(hero.global_position.y + hover_height_offset + sin(_hover_time * 2.4) * 0.28, 2.2, 10.2),
			0.35
		)
	else:
		target_pos = Vector3(sin(_hover_time * 0.8) * 3.0, 6.2 + sin(_hover_time * 2.0) * 0.25, 0.35)

	var blend: float = minf(1.0, dt * 6.5)
	if _pen_visual != null and _pen_visual != self:
		var world_goal: Vector3 = target_pos
		_pen_visual.global_position = _pen_visual.global_position.lerp(world_goal, blend)
		var tilt: float = -0.35 + sin(_hover_time * 3.0) * 0.08
		if _swoop_timer > 0.0:
			tilt = -0.15 + sin(_hover_time * 42.0) * 0.16
		_pen_visual.rotation.z = lerpf(_pen_visual.rotation.z, tilt, minf(1.0, dt * 10.0))
	else:
		global_position = global_position.lerp(target_pos, blend)
		rotation.z = lerpf(rotation.z, -0.32 + sin(_hover_time * 2.8) * 0.08, minf(1.0, dt * 10.0))


## Spawns a solid crimson ink ceiling beam above target_pos and returns it.
func trigger_ceiling_draw(target_pos: Vector3) -> StaticBody3D:
	_load_materials()
	_prune_invalid_nodes()
	while _ink_strokes.size() >= MAX_INK_STROKES:
		var oldest: StaticBody3D = _ink_strokes.pop_front()
		if is_instance_valid(oldest):
			if oldest.get_parent() != null:
				oldest.get_parent().remove_child(oldest)
			oldest.queue_free()

	if _ceiling_mesh_cached == null:
		_ceiling_mesh_cached = BoxMesh.new()
		_ceiling_mesh_cached.size = CEILING_SIZE
	if _ceiling_shape_cached == null:
		_ceiling_shape_cached = BoxShape3D.new()
		_ceiling_shape_cached.size = CEILING_SIZE

	var stroke := StaticBody3D.new()
	stroke.name = "InkCeilingStroke_%d" % _ink_strokes.size()
	stroke.collision_layer = 1
	stroke.collision_mask = 0
	stroke.add_to_group("red_pen_ink")

	var col := CollisionShape3D.new()
	col.shape = _ceiling_shape_cached
	stroke.add_child(col)

	var mesh := MeshInstance3D.new()
	mesh.mesh = _ceiling_mesh_cached
	if _mat_red != null:
		mesh.material_override = _mat_red
	stroke.add_child(mesh)

	var host: Node = get_parent() if get_parent() != null else self
	var clamped_pos := Vector3(
		clampf(target_pos.x, -15.2, 15.2),
		clampf(target_pos.y, 1.45, 9.2),
		0.0
	)
	host.add_child(stroke)
	stroke.global_position = clamped_pos
	_ink_strokes.append(stroke)

	_ceiling_cooldown = CEILING_COOLDOWN_SEC
	_swoop_to(clamped_pos + Vector3(0.0, 0.55, 0.35), 0.45)
	_play_pen_feedback(clamped_pos)
	ink_ceiling_drawn.emit(stroke, clamped_pos)
	teacher_comment.emit("pen.boss_ceiling")
	return stroke


## Spawns a heavy 6.5 kg physical crimson '!' weight above target_pos and returns it.
func trigger_exclamation_drop(target_pos: Vector3) -> RigidBody3D:
	_load_materials()
	_prune_invalid_nodes()
	while _exclamations.size() >= MAX_EXCLAMATIONS:
		var oldest: RigidBody3D = _exclamations.pop_front()
		if is_instance_valid(oldest):
			if oldest.get_parent() != null:
				oldest.get_parent().remove_child(oldest)
			oldest.queue_free()

	if _excl_stem_mesh == null:
		_excl_stem_mesh = BoxMesh.new()
		_excl_stem_mesh.size = Vector3(0.42, 0.72, 0.56)
	if _excl_dot_mesh == null:
		_excl_dot_mesh = BoxMesh.new()
		_excl_dot_mesh.size = Vector3(0.42, 0.28, 0.56)
	if _excl_stem_shape == null:
		_excl_stem_shape = BoxShape3D.new()
		_excl_stem_shape.size = Vector3(0.42, 0.72, 0.56)
	if _excl_dot_shape == null:
		_excl_dot_shape = BoxShape3D.new()
		_excl_dot_shape.size = Vector3(0.42, 0.28, 0.56)

	var body := RigidBody3D.new()
	body.name = "ExclamationWeight_%d" % _exclamations.size()
	body.collision_layer = 4
	body.collision_mask = 15
	body.mass = EXCLAMATION_MASS
	body.continuous_cd = true
	body.axis_lock_linear_z = true
	body.axis_lock_angular_x = true
	body.axis_lock_angular_y = true
	body.axis_lock_angular_z = true
	body.add_to_group("red_pen_exclamation")

	var stem_col := CollisionShape3D.new()
	stem_col.position = Vector3(0.0, 0.22, 0.0)
	stem_col.shape = _excl_stem_shape
	body.add_child(stem_col)

	var dot_col := CollisionShape3D.new()
	dot_col.position = Vector3(0.0, -0.34, 0.0)
	dot_col.shape = _excl_dot_shape
	body.add_child(dot_col)

	var stem_mesh := MeshInstance3D.new()
	stem_mesh.position = Vector3(0.0, 0.22, 0.0)
	stem_mesh.mesh = _excl_stem_mesh
	stem_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if _mat_red != null:
		stem_mesh.material_override = _mat_red
	body.add_child(stem_mesh)

	var dot_mesh := MeshInstance3D.new()
	dot_mesh.position = Vector3(0.0, -0.34, 0.0)
	dot_mesh.mesh = _excl_dot_mesh
	dot_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if _mat_red != null:
		dot_mesh.material_override = _mat_red
	body.add_child(dot_mesh)

	var host: Node = get_parent() if get_parent() != null else self
	var spawn_pos := Vector3(
		clampf(target_pos.x, -16.0, 16.0),
		clampf(target_pos.y, 2.2, 9.6),
		0.0
	)
	host.add_child(body)
	body.global_position = spawn_pos
	_exclamations.append(body)

	_exclamation_cooldown = EXCLAMATION_COOLDOWN_SEC
	_swoop_to(spawn_pos + Vector3(0.0, 1.0, 0.35), 0.45)
	_play_pen_feedback(spawn_pos)
	exclamation_dropped.emit(body, spawn_pos)
	teacher_comment.emit("pen.boss_exclamation")
	return body


## Spawns a stealable red '2-' / [-] token on the page that awards a [E] charge when touched.
func spawn_stealable_minus(world_pos: Vector3) -> Area3D:
	_load_materials()
	_prune_invalid_nodes()
	if _token_plate_mesh == null:
		_token_plate_mesh = BoxMesh.new()
		_token_plate_mesh.size = Vector3(1.15, 0.9, 0.14)
	if _token_bar_mesh == null:
		_token_bar_mesh = BoxMesh.new()
		_token_bar_mesh.size = Vector3(0.72, 0.18, 0.18)
	if _token_shape == null:
		_token_shape = SphereShape3D.new()
		_token_shape.radius = 0.72

	var token := Area3D.new()
	token.name = "StealableMinus_%d" % _minus_tokens.size()
	token.collision_layer = 32
	token.collision_mask = 2
	token.monitoring = true
	token.set_meta("stolen", false)

	var col := CollisionShape3D.new()
	col.shape = _token_shape
	token.add_child(col)

	var plate := MeshInstance3D.new()
	plate.name = "GradeSlipMesh"
	plate.mesh = _token_plate_mesh
	plate.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if _mat_paper != null:
		plate.material_override = _mat_paper
	token.add_child(plate)

	var minus_bar := MeshInstance3D.new()
	minus_bar.name = "MinusBarMesh"
	minus_bar.mesh = _token_bar_mesh
	minus_bar.position = Vector3(0.0, 0.0, 0.05)
	minus_bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if _mat_red != null:
		minus_bar.material_override = _mat_red
	token.add_child(minus_bar)

	token.body_entered.connect(_on_minus_token_body_entered.bind(token))

	var host: Node = get_parent() if get_parent() != null else self
	var safe_pos := Vector3(world_pos.x, world_pos.y, 0.0)
	host.add_child(token)
	token.global_position = safe_pos
	_minus_tokens.append(token)
	minus_spawned.emit(token, safe_pos)
	return token


## Awards a stolen [-] charge (converting the red token into brass '5+' mark if provided).
func steal_minus(token: Area3D = null) -> int:
	if token != null and is_instance_valid(token):
		if bool(token.get_meta("stolen", false)):
			return _minus_charges
		token.set_meta("stolen", true)
		var bar: MeshInstance3D = token.get_node_or_null("MinusBarMesh") as MeshInstance3D
		if bar != null and _mat_brass != null:
			bar.material_override = _mat_brass
			bar.rotation.z = 0.0
		var vbar := MeshInstance3D.new()
		vbar.name = "PlusCrossMesh"
		vbar.mesh = _token_bar_mesh
		vbar.position = Vector3(0.0, 0.0, 0.05)
		vbar.rotation.z = PI * 0.5
		vbar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if _mat_brass != null:
			vbar.material_override = _mat_brass
		token.add_child(vbar)

	_minus_charges += 1
	var play_pos: Vector3 = token.global_position if (token != null and is_instance_valid(token)) else global_position
	_play_sfx("checkpoint")
	_spawn_ink_burst(play_pos)
	minus_stolen.emit(_minus_charges)
	teacher_comment.emit("pen.boss_minus_stolen")
	return _minus_charges


## Consumes 1 stolen [-] charge to shatter the teacher boss barrier or invert gravity.
func use_stolen_minus() -> String:
	if _minus_charges <= 0:
		return ""
	_minus_charges -= 1

	var barrier: Node = _find_active_boss_barrier()
	if barrier != null and is_instance_valid(barrier):
		var b_pos: Vector3 = (barrier as Node3D).global_position if barrier is Node3D else global_position
		barrier.remove_from_group("teacher_boss_barrier")
		_set_barrier_colliders_enabled(barrier, false)
		if barrier is Node3D:
			(barrier as Node3D).visible = false
		if not _erased_barriers.has(barrier):
			_erased_barriers.append(barrier)

		_swoop_to(b_pos + Vector3(0.0, 2.2, 0.4), 0.5)
		_play_sfx("shatter")
		_spawn_ink_burst(b_pos)
		var vfx_mgr: Node = _find_vfx_manager()
		if vfx_mgr != null and vfx_mgr.has_method("spawn_shatter_burst"):
			vfx_mgr.call("spawn_shatter_burst", b_pos, 28.0)
		minus_injected.emit("barrier_shattered")
		teacher_comment.emit("pen.boss_defeated")
		return "barrier_shattered"

	var next_g: float = -PhysicsLaws.gravity if absf(PhysicsLaws.gravity) > 0.25 else -9.8
	PhysicsLaws.gravity = clampf(next_g, PhysicsLaws.MIN_GRAVITY, PhysicsLaws.MAX_GRAVITY)
	_play_sfx("pen_scratch")
	minus_injected.emit("gravity_invert")
	return "gravity_invert"


## Returns the number of currently held stolen [-] charges.
func get_minus_charges() -> int:
	return _minus_charges


## Returns all active ink ceiling StaticBody3D nodes currently spawned by the pen.
func get_active_strokes() -> Array[StaticBody3D]:
	_prune_invalid_nodes()
	return _ink_strokes.duplicate()


## Returns all active exclamation RigidBody3D weights currently spawned by the pen.
func get_active_exclamations() -> Array[RigidBody3D]:
	_prune_invalid_nodes()
	return _exclamations.duplicate()


## Removes all spawned strokes, weights, and tokens, restoring erased barriers and resetting charges.
func reset_pen() -> void:
	_cleanup_spawned_nodes(false)
	for barrier: Node in _erased_barriers:
		if is_instance_valid(barrier):
			if barrier is Node3D:
				(barrier as Node3D).visible = true
			_set_barrier_colliders_enabled(barrier, true)
			barrier.add_to_group("teacher_boss_barrier")
	_erased_barriers.clear()
	_minus_charges = 0
	_ceiling_cooldown = 0.0
	_exclamation_cooldown = 0.0
	_swoop_timer = 0.0
	_was_antigrav = PhysicsLaws.gravity < -0.5
	_was_heavy_mass = PhysicsLaws.get_effective_hero_mass() >= 7.5
	if auto_spawn_initial_minus:
		_spawn_initial_minus_if_needed()
	minus_stolen.emit(0)


func _mark_ready_settled() -> void:
	_ready_settled = true


func _spawn_initial_minus_if_needed() -> void:
	_prune_invalid_nodes()
	if _minus_tokens.is_empty():
		spawn_stealable_minus(initial_minus_offset)


func _on_physics_laws_changed() -> void:
	if not _ready_settled or not is_inside_tree():
		_was_antigrav = PhysicsLaws.gravity < -0.5
		_was_heavy_mass = PhysicsLaws.get_effective_hero_mass() >= 7.5
		return

	var is_antigrav: bool = PhysicsLaws.gravity < -0.5
	var is_heavy: bool = PhysicsLaws.get_effective_hero_mass() >= 7.5
	var hero: Node3D = _resolve_hero()
	var h_pos: Vector3 = hero.global_position if (hero != null and is_instance_valid(hero)) else Vector3(0.0, 2.0, 0.0)

	if is_antigrav and not _was_antigrav and _ceiling_cooldown <= 0.0:
		trigger_ceiling_draw(Vector3(h_pos.x, h_pos.y + CEILING_OFFSET_Y, 0.0))

	if is_heavy and not _was_heavy_mass and _exclamation_cooldown <= 0.0:
		trigger_exclamation_drop(Vector3(h_pos.x + 0.75, clampf(h_pos.y + 2.6, 2.2, 8.6), 0.0))

	_was_antigrav = is_antigrav
	_was_heavy_mass = is_heavy


func _on_minus_token_body_entered(body: Node3D, token: Area3D) -> void:
	if body is HeroBall or body.is_in_group("hero"):
		steal_minus(token)


func _swoop_to(world_pos: Vector3, duration: float) -> void:
	_swoop_target = world_pos
	_swoop_timer = maxf(_swoop_timer, duration)


func _find_active_boss_barrier() -> Node:
	if not is_inside_tree() or get_tree() == null:
		return null
	var chapter_root: Node = get_parent()
	if chapter_root != null:
		var local_hit: Node = _find_group_member_recursive(chapter_root, "teacher_boss_barrier")
		if local_hit != null:
			return local_hit
	return get_tree().get_first_node_in_group("teacher_boss_barrier")


func _find_group_member_recursive(root: Node, grp: String) -> Node:
	if root.is_in_group(grp):
		return root
	for child: Node in root.get_children():
		var hit: Node = _find_group_member_recursive(child, grp)
		if hit != null:
			return hit
	return null


func _set_barrier_colliders_enabled(root: Node, enabled: bool) -> void:
	if root is CollisionObject3D:
		var co: CollisionObject3D = root as CollisionObject3D
		if not enabled:
			if not co.has_meta("_orig_layer"):
				co.set_meta("_orig_layer", co.collision_layer)
				co.set_meta("_orig_mask", co.collision_mask)
			co.collision_layer = 0
			co.collision_mask = 0
		else:
			co.collision_layer = int(co.get_meta("_orig_layer", 1))
			co.collision_mask = int(co.get_meta("_orig_mask", 0))
	if root is CollisionShape3D:
		(root as CollisionShape3D).disabled = not enabled
	for child: Node in root.get_children():
		_set_barrier_colliders_enabled(child, enabled)


func _resolve_hero() -> Node3D:
	if _hero != null and is_instance_valid(_hero):
		return _hero
	if not hero_path.is_empty():
		var direct: Node3D = get_node_or_null(hero_path) as Node3D
		if direct != null and is_instance_valid(direct):
			_hero = direct
			return _hero
	var parent_node: Node = get_parent()
	while parent_node != null:
		if parent_node.has_method("get_hero"):
			var h: Variant = parent_node.call("get_hero")
			if h is Node3D and is_instance_valid(h):
				_hero = h as Node3D
				return _hero
		parent_node = parent_node.get_parent()
	if is_inside_tree() and get_tree() != null:
		_hero = get_tree().get_first_node_in_group("hero") as Node3D
	return _hero


func _load_materials() -> void:
	if _mat_red == null and ResourceLoader.exists(MAT_FLAG_RED_PATH):
		_mat_red = load(MAT_FLAG_RED_PATH) as Material
	if _mat_brass == null and ResourceLoader.exists(MAT_BRASS_HERO_PATH):
		_mat_brass = load(MAT_BRASS_HERO_PATH) as Material
	if _mat_paper == null and ResourceLoader.exists(MAT_PAPER_LINED_PATH):
		_mat_paper = load(MAT_PAPER_LINED_PATH) as Material


func _play_pen_feedback(world_pos: Vector3) -> void:
	_play_sfx("pen_scratch")
	_spawn_ink_burst(world_pos)


func _play_sfx(sfx_name: String) -> void:
	if not is_inside_tree() or get_tree() == null or DisplayServer.get_name() == "headless":
		return
	var audio_mgr: Node = get_tree().root.get_node_or_null("AudioManager")
	if audio_mgr != null and audio_mgr.has_method("play_sfx"):
		audio_mgr.call("play_sfx", sfx_name)


func _spawn_ink_burst(world_pos: Vector3) -> void:
	if not is_inside_tree() or DisplayServer.get_name() == "headless":
		return
	var vfx_mgr: Node = _find_vfx_manager()
	if vfx_mgr != null and vfx_mgr.has_method("spawn_red_ink_burst"):
		vfx_mgr.call("spawn_red_ink_burst", world_pos)


func _find_vfx_manager() -> Node:
	var node: Node = get_parent()
	while node != null:
		if node.has_method("get_vfx_manager"):
			var vfx: Variant = node.call("get_vfx_manager")
			if vfx is Node and is_instance_valid(vfx):
				return vfx as Node
		node = node.get_parent()
	return null


func _prune_invalid_nodes() -> void:
	var valid_strokes: Array[StaticBody3D] = []
	for s: StaticBody3D in _ink_strokes:
		if is_instance_valid(s) and not s.is_queued_for_deletion():
			valid_strokes.append(s)
	_ink_strokes = valid_strokes

	var valid_excl: Array[RigidBody3D] = []
	for e: RigidBody3D in _exclamations:
		if is_instance_valid(e) and not e.is_queued_for_deletion():
			valid_excl.append(e)
	_exclamations = valid_excl

	var valid_tokens: Array[Area3D] = []
	for t: Area3D in _minus_tokens:
		if is_instance_valid(t) and not t.is_queued_for_deletion():
			valid_tokens.append(t)
	_minus_tokens = valid_tokens


func _cleanup_spawned_nodes(from_exit_tree: bool) -> void:
	for s: StaticBody3D in _ink_strokes:
		if is_instance_valid(s):
			if not from_exit_tree and s.get_parent() != null:
				s.get_parent().remove_child(s)
			s.queue_free()
	_ink_strokes.clear()

	for e: RigidBody3D in _exclamations:
		if is_instance_valid(e):
			if not from_exit_tree and e.get_parent() != null:
				e.get_parent().remove_child(e)
			e.queue_free()
	_exclamations.clear()

	for t: Area3D in _minus_tokens:
		if is_instance_valid(t):
			if not from_exit_tree and t.get_parent() != null:
				t.get_parent().remove_child(t)
			t.queue_free()
	_minus_tokens.clear()

