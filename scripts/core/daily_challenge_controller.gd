class_name DailyChallengeController
extends ChapterController

## Deterministic daily challenge chapter controller.
## Builds a seeded 3-stage physical obstacle course inside DailyCourse from YYYY-MM-DD.

const MAT_CRATE_WOOD: String = "res://resources/materials/mat_crate_wood.tres"
const MAT_WOOD_RULER: String = "res://resources/materials/mat_wood_ruler.tres"
const MAT_PAPER_GRID: String = "res://resources/materials/mat_paper_grid.tres"
const MAT_STEEL_METAL: String = "res://resources/materials/mat_steel_metal.tres"

const SCENE_ERASER: String = "res://scenes/prefabs/bouncy_eraser.tscn"
const SCENE_BLOCK: String = "res://scenes/prefabs/destructible_block.tscn"
const SCENE_CATAPULT: String = "res://scenes/prefabs/ruler_catapult.tscn"
const SCENE_PRESSURE_GATE: String = "res://scenes/prefabs/pressure_gate.tscn"
const SCENE_THERMAL_VENT: String = "res://scenes/prefabs/thermal_vent.tscn"
const SCENE_MAGNET_COIL: String = "res://scenes/prefabs/magnet_coil.tscn"
const SCENE_STEEL_BALL: String = "res://scenes/prefabs/steel_ball.tscn"
const SCENE_CHECKPOINT: String = "res://scenes/prefabs/checkpoint_pin.tscn"
const SCENE_HAZARD: String = "res://scenes/prefabs/hazard_strip.tscn"

@export var override_date_str: String = ""

var _active_date_str: String = ""
var _seed_value: int = 1
var _variant_index: int = 0
var _course_par_time: float = 26.0
var _layout_signature: String = ""
var _course_built: bool = false
var _res_cache: Dictionary = {}


func _ready() -> void:
	chapter_id = "daily_challenge"
	if chapter_title.is_empty():
		chapter_title = "Задача дня"
	_rebuild_daily_course()
	super._ready()
	_course_built = true
	_update_daily_notes()


## Sets a deterministic override date ("YYYY-MM-DD") and rebuilds the daily obstacle course.
func set_challenge_date(date_str: String) -> void:
	override_date_str = date_str.strip_edges()
	_rebuild_daily_course()
	if _course_built:
		var course: Node3D = _get_or_create_course_node()
		wire_dynamic_entity(course)
		_update_daily_notes()


## Returns deterministic seed metadata for the active daily challenge date.
func get_daily_seed_info() -> Dictionary:
	var date_val: String = _resolve_date_str()
	if _active_date_str != date_val:
		_compute_seed_params(date_val)
	var raw_laws: Array = PhysicsLaws.CHAPTER_LAWS.get("daily_challenge", ["gravity", "elasticity", "friction", "hero_mass", "magnetic_field", "wind_power"]) as Array
	var laws_copy: Array[String] = []
	for item: Variant in raw_laws:
		laws_copy.append(str(item))
	return {
		"date": _active_date_str,
		"seed": _seed_value,
		"variant": _variant_index,
		"par_time": _course_par_time,
		"laws": laws_copy,
	}


## Returns a canonical deterministic signature string describing the generated course layout.
func get_daily_layout_signature() -> String:
	return _layout_signature


## Returns the Time Trial par time for the active daily challenge.
func get_par_time() -> float:
	return _course_par_time


## Restarts the daily challenge cleanly, restoring any shattered or moved course props.
func restart_chapter() -> void:
	if is_inside_tree() and get_tree() != null and not scene_file_path.is_empty():
		if get_tree().current_scene == self:
			get_tree().reload_current_scene()
			return
	super.restart_chapter()
	_rebuild_daily_course()
	wire_dynamic_entity(_get_or_create_course_node())
	_update_daily_notes()


func _resolve_date_str() -> String:
	var trimmed: String = override_date_str.strip_edges()
	if not trimmed.is_empty():
		return trimmed
	return Time.get_date_string_from_system()


func _compute_seed_params(date_str: String) -> void:
	_active_date_str = date_str
	_seed_value = _hash_date_string(date_str)
	var rng := RandomNumberGenerator.new()
	rng.seed = _seed_value
	_variant_index = rng.randi_range(0, 3)
	_course_par_time = 24.0 + float(_variant_index) * 2.0 + float(rng.randi_range(0, 4))


func _rebuild_daily_course() -> void:
	var date_val: String = _resolve_date_str()
	_compute_seed_params(date_val)

	var course: Node3D = _get_or_create_course_node()
	for child: Node in course.get_children():
		course.remove_child(child)
		child.queue_free()

	var rng := RandomNumberGenerator.new()
	rng.seed = _seed_value
	# Advance past variant/par consumption so obstacle parameters stay aligned.
	rng.randi_range(0, 3)
	rng.randi_range(0, 4)

	var sig_parts: Array[String] = [
		"date=%s" % _active_date_str,
		"seed=%d" % _seed_value,
		"var=%d" % _variant_index,
		"par=%.1f" % _course_par_time,
	]

	match _variant_index:
		0:
			_build_variant_bounce_and_shelf(course, rng, sig_parts)
		1:
			_build_variant_walls_and_scale(course, rng, sig_parts)
		2:
			_build_variant_bridge_wind_magnet(course, rng, sig_parts)
		_:
			_build_variant_combo_gate_crossbar(course, rng, sig_parts)

	star_time_3 = _course_par_time
	star_time_2 = _course_par_time * 1.85
	par_time = _course_par_time
	_layout_signature = "|".join(sig_parts)


func _build_variant_bounce_and_shelf(course: Node3D, rng: RandomNumberGenerator, sig_parts: Array[String]) -> void:
	var shelf_h: float = snappedf(rng.randf_range(2.6, 3.6), 0.1)
	var eraser_x: float = snappedf(rng.randf_range(-10.2, -8.8), 0.1)
	var block_cols: int = rng.randi_range(2, 3)

	_spawn_prefab(course, SCENE_ERASER, "Stage1Eraser", Vector3(eraser_x, 0.0, 0.0))
	_spawn_static_box(course, "Stage1Shelf", Vector3(-5.0, shelf_h, 0.0), Vector3(5.2, 0.28, 1.5), MAT_WOOD_RULER)
	_spawn_prefab(course, SCENE_HAZARD, "Stage1Hazard", Vector3(-5.5, 0.08, 0.0))
	_spawn_prefab(course, SCENE_CHECKPOINT, "DailyCheckpoint1", Vector3(-3.0, shelf_h + 0.16, 0.0))

	var ceiling_y: float = snappedf(shelf_h + rng.randf_range(2.2, 2.7), 0.1)
	_spawn_static_box(course, "Stage2Ceiling", Vector3(1.0, ceiling_y, 0.0), Vector3(6.4, 0.28, 1.5), MAT_PAPER_GRID)
	_spawn_prefab(course, SCENE_HAZARD, "Stage2Hazard", Vector3(0.8, 0.08, 0.0))
	_spawn_static_box(course, "Stage2Deck", Vector3(1.2, 1.4, 0.0), Vector3(4.8, 0.26, 1.5), MAT_WOOD_RULER)
	_spawn_prefab(course, SCENE_CHECKPOINT, "DailyCheckpoint2", Vector3(3.1, 1.55, 0.0))

	for i: int in range(block_cols):
		_spawn_prefab(course, SCENE_BLOCK, "Stage3Block_%d" % i, Vector3(8.0, 0.52 + float(i) * 1.02, 0.0))

	sig_parts.append("s1=%.1f,%.1f" % [eraser_x, shelf_h])
	sig_parts.append("s2=%.1f" % ceiling_y)
	sig_parts.append("s3=blocks:%d" % block_cols)


func _build_variant_walls_and_scale(course: Node3D, rng: RandomNumberGenerator, sig_parts: Array[String]) -> void:
	var wall_x: float = snappedf(rng.randf_range(-8.8, -7.4), 0.1)
	var wall_rows: int = rng.randi_range(2, 3)
	var req_mass: float = snappedf(rng.randf_range(5.5, 7.5), 0.5)
	var step_h: float = snappedf(rng.randf_range(2.2, 3.0), 0.1)

	for r: int in range(wall_rows):
		_spawn_prefab(course, SCENE_BLOCK, "Stage1Wall_%d" % r, Vector3(wall_x, 0.52 + float(r) * 1.02, 0.0))
	_spawn_static_box(course, "Stage1Header", Vector3(wall_x, 3.9, 0.0), Vector3(1.4, 0.32, 1.5), MAT_CRATE_WOOD)

	var gate: Node3D = _spawn_prefab(course, SCENE_PRESSURE_GATE, "Stage2ScaleGate", Vector3(-1.6, 0.0, 0.0))
	if gate != null:
		gate.set("required_mass", req_mass)
		gate.set("latch_open", true)
	_spawn_prefab(course, SCENE_CHECKPOINT, "DailyCheckpoint1", Vector3(2.2, 0.05, 0.0))

	_spawn_prefab(course, SCENE_CATAPULT, "Stage3Catapult", Vector3(5.6, 0.0, 0.0))
	_spawn_static_box(course, "Stage3Bridge", Vector3(9.4, step_h, 0.0), Vector3(4.8, 0.26, 1.5), MAT_WOOD_RULER)
	_spawn_prefab(course, SCENE_ERASER, "Stage3Eraser", Vector3(11.4, 0.0, 0.0))

	sig_parts.append("s1=%.1f,rows:%d" % [wall_x, wall_rows])
	sig_parts.append("s2=scale:%.1f" % req_mass)
	sig_parts.append("s3=%.1f" % step_h)


func _build_variant_bridge_wind_magnet(course: Node3D, rng: RandomNumberGenerator, sig_parts: Array[String]) -> void:
	var bridge_y: float = snappedf(rng.randf_range(2.4, 3.3), 0.1)
	var vent_x: float = snappedf(rng.randf_range(-9.5, -8.2), 0.1)
	var magnet_x: float = snappedf(rng.randf_range(6.8, 8.6), 0.1)

	var vent_up: Node3D = _spawn_prefab(course, SCENE_THERMAL_VENT, "Stage1Updraft", Vector3(vent_x, 2.55, 0.0))
	if vent_up != null:
		vent_up.set("flow_direction", Vector2(0.0, 1.0))
	_spawn_static_box(course, "Stage1Bridge", Vector3(-4.2, bridge_y, 0.0), Vector3(5.4, 0.26, 1.5), MAT_PAPER_GRID)
	_spawn_prefab(course, SCENE_HAZARD, "Stage1Hazard", Vector3(-4.4, 0.08, 0.0))
	_spawn_prefab(course, SCENE_CHECKPOINT, "DailyCheckpoint1", Vector3(-2.0, bridge_y + 0.16, 0.0))

	var vent_cross: Node3D = _spawn_prefab(course, SCENE_THERMAL_VENT, "Stage2Crosswind", Vector3(1.5, 2.55, 0.0))
	if vent_cross != null:
		vent_cross.set("flow_direction", Vector2(-1.0, 0.15))
	_spawn_static_box(course, "Stage2Platform", Vector3(1.8, 1.2, 0.0), Vector3(4.2, 0.24, 1.5), MAT_STEEL_METAL)
	_spawn_prefab(course, SCENE_CHECKPOINT, "DailyCheckpoint2", Vector3(4.5, 0.05, 0.0))

	_spawn_prefab(course, SCENE_MAGNET_COIL, "Stage3Magnet", Vector3(magnet_x, 3.4, 0.0))
	_spawn_prefab(course, SCENE_STEEL_BALL, "Stage3SteelBall", Vector3(magnet_x - 1.4, 0.6, 0.0))
	_spawn_prefab(course, SCENE_BLOCK, "Stage3GuardBlock", Vector3(magnet_x + 2.0, 0.52, 0.0))

	sig_parts.append("s1=%.1f,%.1f" % [vent_x, bridge_y])
	sig_parts.append("s2=crosswind")
	sig_parts.append("s3=mag:%.1f" % magnet_x)


func _build_variant_combo_gate_crossbar(course: Node3D, rng: RandomNumberGenerator, sig_parts: Array[String]) -> void:
	var bar_y: float = snappedf(rng.randf_range(2.6, 3.5), 0.1)
	var eraser_x: float = snappedf(rng.randf_range(-5.2, -3.8), 0.1)
	var req_mass: float = snappedf(rng.randf_range(6.0, 8.0), 0.5)

	var gate: Node3D = _spawn_prefab(course, SCENE_PRESSURE_GATE, "Stage1Gate", Vector3(-9.5, 0.0, 0.0))
	if gate != null:
		gate.set("required_mass", req_mass)
		gate.set("latch_open", true)
	_spawn_prefab(course, SCENE_ERASER, "Stage1Eraser", Vector3(eraser_x, 0.0, 0.0))
	_spawn_prefab(course, SCENE_CHECKPOINT, "DailyCheckpoint1", Vector3(-1.4, 0.05, 0.0))

	_spawn_static_box(course, "Stage2Crossbar", Vector3(2.0, bar_y, 0.0), Vector3(3.4, 0.34, 1.5), MAT_STEEL_METAL)
	_spawn_static_box(course, "Stage2Step", Vector3(2.0, 1.1, 0.0), Vector3(3.6, 0.24, 1.5), MAT_WOOD_RULER)
	_spawn_prefab(course, SCENE_CHECKPOINT, "DailyCheckpoint2", Vector3(4.8, 0.05, 0.0))

	var vent: Node3D = _spawn_prefab(course, SCENE_THERMAL_VENT, "Stage3Vent", Vector3(8.2, 2.55, 0.0))
	if vent != null:
		vent.set("flow_direction", Vector2(0.0, 1.0))
	_spawn_prefab(course, SCENE_BLOCK, "Stage3Block_0", Vector3(10.8, 0.52, 0.0))
	_spawn_prefab(course, SCENE_BLOCK, "Stage3Block_1", Vector3(10.8, 1.54, 0.0))

	sig_parts.append("s1=gate:%.1f,er:%.1f" % [req_mass, eraser_x])
	sig_parts.append("s2=bar:%.1f" % bar_y)
	sig_parts.append("s3=vent_blocks")


func _get_cached_resource(path: String) -> Resource:
	if _res_cache.has(path):
		return _res_cache[path] as Resource
	if not ResourceLoader.exists(path):
		return null
	var res: Resource = load(path)
	if res != null:
		_res_cache[path] = res
	return res


func _spawn_prefab(parent: Node, scene_ref: Variant, node_name: String, pos: Vector3) -> Node3D:
	var scene: PackedScene = scene_ref as PackedScene if scene_ref is PackedScene else _get_cached_resource(str(scene_ref)) as PackedScene
	if scene == null:
		return null
	var inst: Node3D = scene.instantiate() as Node3D
	if inst == null:
		return null
	inst.name = node_name
	inst.position = pos
	parent.add_child(inst)
	return inst


func _spawn_static_box(parent: Node, node_name: String, pos: Vector3, box_size: Vector3, mat_ref: Variant) -> StaticBody3D:
	var mat: Material = mat_ref as Material if mat_ref is Material else _get_cached_resource(str(mat_ref)) as Material
	var body := StaticBody3D.new()
	body.name = node_name
	body.position = pos
	body.collision_layer = 1
	body.collision_mask = 0

	var mesh_inst := MeshInstance3D.new()
	mesh_inst.name = "MeshInstance3D"
	var box_mesh := BoxMesh.new()
	box_mesh.size = box_size
	mesh_inst.mesh = box_mesh
	if mat != null:
		mesh_inst.set_surface_override_material(0, mat)
	body.add_child(mesh_inst)

	var col := CollisionShape3D.new()
	col.name = "CollisionShape3D"
	var box_shape := BoxShape3D.new()
	box_shape.size = box_size
	col.shape = box_shape
	body.add_child(col)

	parent.add_child(body)
	return body


func _get_or_create_course_node() -> Node3D:
	var existing: Node3D = get_node_or_null("DailyCourse") as Node3D
	if existing != null:
		return existing
	var course := Node3D.new()
	course.name = "DailyCourse"
	add_child(course)
	return course


func _update_daily_notes() -> void:
	var subtitle_tmpl: String = "Ежедневная полоса испытаний (%s)"
	var loc: Node = _get_localization()
	if loc != null and loc.has_method("tr_key"):
		subtitle_tmpl = str(loc.call("tr_key", "daily.subtitle", subtitle_tmpl))
	margin_notes = PackedStringArray([subtitle_tmpl % _active_date_str])
	note_thresholds_x = PackedFloat32Array()
	_active_note_index = -1
	_update_margin_note(true)


static func _hash_date_string(date_str: String) -> int:
	var h: int = 2166136261
	var bytes: PackedByteArray = date_str.to_utf8_buffer()
	for b: int in bytes:
		h = int((h ^ b) * 16777619) & 0x7FFFFFFF
	return maxi(1, h)
