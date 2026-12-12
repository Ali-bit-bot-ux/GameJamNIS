class_name SandboxController
extends ChapterController

## Free-play sandbox ("Черновик") controller with all 7 laws unlocked,
## click/tap object spawning on the XY plane, FIFO 60-object cap, pause/resume, and sheet reset.

signal object_spawned(node: Node3D, total_count: int)
signal sheet_cleared()
signal simulation_pause_changed(paused: bool)
signal selected_item_changed(item_id: String)

const MAX_SPAWNED_OBJECTS: int = 60
const MIN_SPAWN_X: float = -16.5
const MAX_SPAWN_X: float = 16.5
const MIN_SPAWN_Y: float = 0.5
const MAX_SPAWN_Y: float = 10.5
const DEFAULT_BLUEPRINT_PATH: String = "user://sandbox_blueprint.json"

const CATALOG_ORDER: Array[String] = [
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

const SPAWN_CATALOG: Dictionary = {
	"steel_ball": {
		"name": "Стальной шар",
		"scene": "res://scenes/prefabs/steel_ball.tscn",
	},
	"destructible_block": {
		"name": "Разрушаемый блок",
		"scene": "res://scenes/prefabs/destructible_block.tscn",
	},
	"domino_tile": {
		"name": "Домино",
		"scene": "res://scenes/prefabs/domino_tile.tscn",
	},
	"bouncy_eraser": {
		"name": "Батут-ластик",
		"scene": "res://scenes/prefabs/bouncy_eraser.tscn",
	},
	"magnet_coil": {
		"name": "Магнитная катушка",
		"scene": "res://scenes/prefabs/magnet_coil.tscn",
	},
	"pendulum": {
		"name": "Маятник",
		"scene": "res://scenes/prefabs/pendulum.tscn",
	},
	"ruler_catapult": {
		"name": "Линейка-катапульта",
		"scene": "res://scenes/prefabs/ruler_catapult.tscn",
	},
	"fluid_tank": {
		"name": "Резервуар воды",
		"scene": "res://scenes/prefabs/fluid_tank.tscn",
	},
	"buoyant_raft": {
		"name": "Плот",
		"scene": "res://scenes/prefabs/buoyant_raft.tscn",
	},
	"laser_emitter": {
		"name": "Лазер",
		"scene": "res://scenes/prefabs/laser_emitter.tscn",
	},
	"optic_mirror": {
		"name": "Зеркало",
		"scene": "res://scenes/prefabs/optic_mirror.tscn",
	},
	"thermal_vent": {
		"name": "Поток воздуха",
		"scene": "res://scenes/prefabs/thermal_vent.tscn",
	},
	"timed_gate": {
		"name": "Хроно-шлюз",
		"scene": "res://scenes/prefabs/timed_gate.tscn",
	},
}

const PRESET_ORDER: Array[String] = [
	"laser_range",
	"archimedes_sub",
	"chain_reaction",
]

const PRESET_DEFS: Dictionary = {
	"laser_range": {
		"name": "Лазерный тир",
		"laws": {"mirror_angle": 35.0},
		"items": [
			{"id": "laser_emitter", "pos": Vector3(-4.0, 0.5, 0.0)},
			{"id": "steel_ball", "pos": Vector3(-1.5, 0.9, 0.0)},
			{"id": "destructible_block", "pos": Vector3(1.0, 0.5, 0.0)},
			{"id": "destructible_block", "pos": Vector3(1.0, 1.5, 0.0)},
			{"id": "optic_mirror", "pos": Vector3(5.5, 0.92, 0.0)},
			{"id": "optic_mirror", "pos": Vector3(5.5, 5.2, 0.0)},
			{"id": "destructible_block", "pos": Vector3(10.0, 0.5, 0.0)},
			{"id": "destructible_block", "pos": Vector3(10.0, 1.5, 0.0)},
			{"id": "destructible_block", "pos": Vector3(11.2, 0.5, 0.0)},
		],
	},
	"archimedes_sub": {
		"name": "Батискаф Архимеда",
		"laws": {"fluid_density": 2.4},
		"items": [
			{"id": "fluid_tank", "pos": Vector3(1.0, 2.5, 0.0)},
			{"id": "buoyant_raft", "pos": Vector3(1.0, 3.6, 0.0)},
			{"id": "steel_ball", "pos": Vector3(0.5, 4.5, 0.0)},
			{"id": "fluid_tank", "pos": Vector3(8.0, 2.5, 0.0)},
			{"id": "buoyant_raft", "pos": Vector3(8.0, 3.6, 0.0)},
			{"id": "steel_ball", "pos": Vector3(7.5, 4.5, 0.0)},
			{"id": "steel_ball", "pos": Vector3(8.5, 4.5, 0.0)},
		],
	},
	"chain_reaction": {
		"name": "Цепная реакция",
		"laws": {"magnetic_field": 1.0},
		"items": [
			{"id": "ruler_catapult", "pos": Vector3(-4.5, 0.5, 0.0)},
			{"id": "pendulum", "pos": Vector3(0.5, 6.2, 0.0)},
			{"id": "bouncy_eraser", "pos": Vector3(3.5, 0.5, 0.0)},
			{"id": "domino_tile", "pos": Vector3(6.2, 0.9, 0.0)},
			{"id": "domino_tile", "pos": Vector3(7.3, 0.9, 0.0)},
			{"id": "domino_tile", "pos": Vector3(8.4, 0.9, 0.0)},
			{"id": "steel_ball", "pos": Vector3(10.0, 1.2, 0.0)},
			{"id": "magnet_coil", "pos": Vector3(11.8, 0.5, 0.0)},
		],
	},
}

const BLUEPRINT_LAW_KEYS: Array[String] = [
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

@export var hero_start_pos: Vector3 = Vector3(-10.0, 1.4, 0.0)

var selected_item_id: String = "destructible_block"
var simulation_paused: bool = false

var _spawn_container: Node3D = null
var _spawned_objects: Array[Node3D] = []
var _packed_cache: Dictionary = {}
var _saved_velocities: Dictionary = {}


func _ready() -> void:
	chapter_id = "sandbox"
	super._ready()
	_spawn_container = _ensure_spawn_container()
	_hero_start_pos = Vector3(hero_start_pos.x, hero_start_pos.y, 0.0)
	if _hero != null:
		_hero.set_checkpoint(_hero_start_pos)


## Returns the ordered catalog IDs for all 11 spawnable sandbox objects.
func get_catalog_ids() -> PackedStringArray:
	return PackedStringArray(CATALOG_ORDER)


## Returns the Russian display label for a catalog item ID, or empty string if unknown.
func get_catalog_label(item_id: String) -> String:
	if not SPAWN_CATALOG.has(item_id):
		return ""
	var entry: Dictionary = SPAWN_CATALOG[item_id]
	return str(entry.get("name", ""))


## Selects the active spawnable item ID and emits selected_item_changed.
func select_item(item_id: String) -> void:
	if not SPAWN_CATALOG.has(item_id):
		return
	selected_item_id = item_id
	selected_item_changed.emit(item_id)


## Spawns a catalog prefab on the z = 0 XY plane clamped within book bounds, enforcing MAX_SPAWNED_OBJECTS FIFO.
func spawn_at_world_pos(world_pos: Vector3, item_id: String = "") -> Node3D:
	var resolved_id: String = selected_item_id if item_id.is_empty() else item_id
	if not SPAWN_CATALOG.has(resolved_id):
		return null

	var packed: PackedScene = _get_packed_scene(resolved_id)
	if packed == null:
		return null

	_prune_spawned_objects()
	while _spawned_objects.size() >= MAX_SPAWNED_OBJECTS:
		var oldest: Node3D = _spawned_objects.pop_front()
		if is_instance_valid(oldest):
			_erase_saved_velocities_recursive(oldest)
			if oldest.get_parent() != null:
				oldest.get_parent().remove_child(oldest)
			oldest.queue_free()

	var instance: Node3D = packed.instantiate() as Node3D
	if instance == null:
		return null

	var container: Node3D = _ensure_spawn_container()
	var safe_x: float = world_pos.x if is_finite(world_pos.x) else 0.0
	var safe_y: float = world_pos.y if is_finite(world_pos.y) else 2.0
	var clamped_pos := Vector3(
		clampf(safe_x, MIN_SPAWN_X, MAX_SPAWN_X),
		clampf(safe_y, MIN_SPAWN_Y, MAX_SPAWN_Y),
		0.0
	)

	container.add_child(instance)
	instance.global_position = clamped_pos
	instance.set_meta("sandbox_item_id", resolved_id)

	wire_dynamic_entity(instance)

	if simulation_paused:
		_freeze_bodies_recursive(instance, true)

	_spawned_objects.append(instance)
	object_spawned.emit(instance, _spawned_objects.size())
	return instance


## Projects a 2D viewport screen coordinate onto the 2.5D z = 0 play plane.
func screen_to_play_plane(screen_pos: Vector2) -> Vector3:
	if _camera == null:
		return Vector3.ZERO
	var ray_origin: Vector3 = _camera.project_ray_origin(screen_pos)
	var ray_dir: Vector3 = _camera.project_ray_normal(screen_pos)
	if absf(ray_dir.z) < 0.0001:
		return Vector3(ray_origin.x, ray_origin.y, 0.0)
	var t: float = -ray_origin.z / ray_dir.z
	if t < 0.0:
		return Vector3.ZERO
	var hit: Vector3 = ray_origin + ray_dir * t
	return Vector3(hit.x, hit.y, 0.0)


## Pauses or resumes all dynamic RigidBody3D physics simulation while preserving velocities.
func set_simulation_paused(paused: bool) -> void:
	if simulation_paused == paused:
		return
	simulation_paused = paused

	if simulation_paused:
		_saved_velocities.clear()
		_freeze_bodies_recursive(self, false)
	else:
		_unfreeze_bodies_recursive(self)
		_saved_velocities.clear()

	simulation_pause_changed.emit(simulation_paused)


## Toggles simulation pause state.
func toggle_simulation_paused() -> void:
	set_simulation_paused(not simulation_paused)


## Clears all spawned items and debris while keeping HeroBall alive at hero_start_pos.
func clear_sheet() -> void:
	for node: Node3D in _spawned_objects:
		if is_instance_valid(node):
			_erase_saved_velocities_recursive(node)
			if node.get_parent() != null:
				node.get_parent().remove_child(node)
			node.queue_free()
	_spawned_objects.clear()

	if _spawn_container != null:
		for child: Node in _spawn_container.get_children():
			if is_instance_valid(child):
				_erase_saved_velocities_recursive(child)
				_spawn_container.remove_child(child)
				child.queue_free()

	DestructibleBlock.clear_all_debris()

	var reset_pos := Vector3(hero_start_pos.x, hero_start_pos.y, 0.0)
	_hero_start_pos = reset_pos
	if _hero != null and is_instance_valid(_hero):
		_hero.set_checkpoint(reset_pos)
		_hero.respawn_at_checkpoint()
		_hero.global_position = reset_pos
		_hero.linear_velocity = Vector3.ZERO
		_hero.angular_velocity = Vector3.ZERO
		_hero.previous_linear_velocity = Vector3.ZERO
		var hero_id: int = _hero.get_instance_id()
		if simulation_paused:
			_saved_velocities[hero_id] = {
				"linear": Vector3.ZERO,
				"angular": Vector3.ZERO,
			}
			_hero.freeze = true
		else:
			_saved_velocities.erase(hero_id)

	if not simulation_paused:
		_saved_velocities.clear()

	sheet_cleared.emit()


## Returns the current number of active spawned sandbox items.
func get_spawned_count() -> int:
	_prune_spawned_objects()
	return _spawned_objects.size()


## Returns the ordered preset stand IDs available in the sandbox.
func get_preset_ids() -> PackedStringArray:
	return PackedStringArray(PRESET_ORDER)


## Clears the sheet and builds one of the 3 curated physics experiment stands.
func load_preset(preset_id: String) -> int:
	if not PRESET_DEFS.has(preset_id):
		return 0
	clear_sheet()
	PhysicsLaws.reset_to_defaults()
	PhysicsLaws.configure_for_chapter(chapter_id)
	var preset: Dictionary = PRESET_DEFS[preset_id] as Dictionary
	var law_overrides: Dictionary = preset.get("laws", {}) as Dictionary
	for law_key: Variant in law_overrides.keys():
		var key_str: String = str(law_key)
		if BLUEPRINT_LAW_KEYS.has(key_str):
			PhysicsLaws.set(key_str, float(law_overrides[law_key]))

	var count: int = 0
	var items: Array = preset.get("items", []) as Array
	for item_var: Variant in items:
		if item_var is Dictionary:
			var item_dict: Dictionary = item_var as Dictionary
			var item_id: String = str(item_dict.get("id", ""))
			var pos: Vector3 = item_dict.get("pos", Vector3.ZERO)
			var spawned: Node3D = spawn_at_world_pos(pos, item_id)
			if spawned != null:
				count += 1
	return count


## Saves all spawned sandbox objects and current physics laws as JSON to path.
func save_blueprint(path: String = DEFAULT_BLUEPRINT_PATH) -> bool:
	if path.is_empty():
		return false
	_prune_spawned_objects()
	var objects: Array[Dictionary] = []
	for node: Node3D in _spawned_objects:
		if not is_instance_valid(node) or node.is_queued_for_deletion():
			continue
		var item_id: String = str(node.get_meta("sandbox_item_id", ""))
		if item_id.is_empty() or not SPAWN_CATALOG.has(item_id):
			continue
		objects.append({
			"id": item_id,
			"x": node.global_position.x,
			"y": node.global_position.y,
		})

	var laws: Dictionary = {}
	for law_key: String in BLUEPRINT_LAW_KEYS:
		laws[law_key] = float(PhysicsLaws.get(law_key))

	var payload: Dictionary = {
		"objects": objects,
		"laws": laws,
	}
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(payload, "\t"))
	file.close()
	return true


## Clears the sheet and restores a previously saved sandbox blueprint from path.
func load_blueprint(path: String = DEFAULT_BLUEPRINT_PATH) -> int:
	if path.is_empty() or not FileAccess.file_exists(path):
		return 0
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		return 0
	var raw_text: String = file.get_as_text()
	file.close()
	if raw_text.is_empty():
		return 0

	var parsed: Variant = JSON.parse_string(raw_text)
	if not (parsed is Dictionary):
		return 0

	var payload: Dictionary = parsed as Dictionary
	clear_sheet()

	if payload.has("laws") and payload["laws"] is Dictionary:
		var laws: Dictionary = payload["laws"] as Dictionary
		for law_key: String in BLUEPRINT_LAW_KEYS:
			if laws.has(law_key):
				PhysicsLaws.set(law_key, float(laws[law_key]))

	var count: int = 0
	if payload.has("objects") and payload["objects"] is Array:
		var objects: Array = payload["objects"] as Array
		for entry_var: Variant in objects:
			if entry_var is Dictionary:
				var entry: Dictionary = entry_var as Dictionary
				var item_id: String = str(entry.get("id", ""))
				var px: float = float(entry.get("x", 0.0))
				var py: float = float(entry.get("y", 2.0))
				var spawned: Node3D = spawn_at_world_pos(Vector3(px, py, 0.0), item_id)
				if spawned != null:
					count += 1
	return count


## Resets sandbox state cleanly when restarted in-place.
func restart_chapter() -> void:
	if is_inside_tree() and get_tree() != null and not scene_file_path.is_empty():
		if get_tree().current_scene == self:
			get_tree().reload_current_scene()
			return
	set_simulation_paused(false)
	clear_sheet()
	super.restart_chapter()


func _is_timer_paused() -> bool:
	return simulation_paused


func _ensure_spawn_container() -> Node3D:
	if _spawn_container != null and is_instance_valid(_spawn_container):
		return _spawn_container
	var existing: Node3D = get_node_or_null("SpawnContainer") as Node3D
	if existing != null:
		_spawn_container = existing
		return _spawn_container
	var created := Node3D.new()
	created.name = "SpawnContainer"
	add_child(created)
	_spawn_container = created
	return _spawn_container


func _get_packed_scene(item_id: String) -> PackedScene:
	if _packed_cache.has(item_id):
		return _packed_cache[item_id] as PackedScene
	var entry: Dictionary = SPAWN_CATALOG.get(item_id, {})
	var path: String = str(entry.get("scene", ""))
	if path.is_empty() or not ResourceLoader.exists(path):
		return null
	var packed: PackedScene = load(path) as PackedScene
	if packed != null:
		_packed_cache[item_id] = packed
	return packed


func _prune_spawned_objects() -> void:
	var alive: Array[Node3D] = []
	for node: Node3D in _spawned_objects:
		if is_instance_valid(node) and not node.is_queued_for_deletion():
			alive.append(node)
	_spawned_objects = alive


func _freeze_bodies_recursive(root_node: Node, zero_velocity: bool) -> void:
	if root_node is RigidBody3D:
		var rb: RigidBody3D = root_node as RigidBody3D
		var id: int = rb.get_instance_id()
		if zero_velocity:
			_saved_velocities[id] = {
				"linear": Vector3.ZERO,
				"angular": Vector3.ZERO,
			}
		else:
			_saved_velocities[id] = {
				"linear": rb.linear_velocity,
				"angular": rb.angular_velocity,
			}
		rb.freeze = true

	for child: Node in root_node.get_children():
		_freeze_bodies_recursive(child, zero_velocity)


func _unfreeze_bodies_recursive(root_node: Node) -> void:
	if root_node is RigidBody3D:
		var rb: RigidBody3D = root_node as RigidBody3D
		var id: int = rb.get_instance_id()
		rb.freeze = false
		rb.sleeping = false
		if _saved_velocities.has(id):
			var saved: Dictionary = _saved_velocities[id]
			var lin_vel: Vector3 = saved.get("linear", Vector3.ZERO)
			var ang_vel: Vector3 = saved.get("angular", Vector3.ZERO)
			rb.linear_velocity = lin_vel
			rb.angular_velocity = ang_vel
			if rb is HeroBall:
				(rb as HeroBall).previous_linear_velocity = lin_vel

	for child: Node in root_node.get_children():
		_unfreeze_bodies_recursive(child)


func _erase_saved_velocities_recursive(root_node: Node) -> void:
	if root_node is RigidBody3D:
		_saved_velocities.erase(root_node.get_instance_id())
	for child: Node in root_node.get_children():
		_erase_saved_velocities_recursive(child)
