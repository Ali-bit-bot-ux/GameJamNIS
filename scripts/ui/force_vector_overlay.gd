class_name ForceVectorOverlay
extends Control

## Transparent 2D overlay projecting live 2.5D physics force vectors (Fg, v, Fтр, FB, FA, Fw)
## and a 10-dot parabolic ballistic trajectory arc over HeroBall.

const COLOR_FG: Color = Color(0.82, 0.16, 0.16, 0.94)
const COLOR_VEL: Color = Color(0.14, 0.36, 0.85, 0.94)
const COLOR_FRIC: Color = Color(0.84, 0.52, 0.08, 0.94)
const COLOR_MAG: Color = Color(0.55, 0.18, 0.78, 0.94)
const COLOR_BUOYANCY: Color = Color(0.06, 0.68, 0.78, 0.94)
const COLOR_WIND: Color = Color(0.16, 0.72, 0.44, 0.94)
const COLOR_TRAJECTORY: Color = Color(0.22, 0.25, 0.42, 0.78)
const COLOR_INK_SHADOW: Color = Color(0.14, 0.10, 0.08, 0.65)

const TRAJECTORY_DOT_COUNT: int = 10
const TRAJECTORY_TIME_STEP: float = 0.09
const MIN_ARROW_PX: float = 24.0
const MAX_ARROW_PX: float = 128.0

var _enabled: bool = true
var _chapter: ChapterController = null
var _hero: HeroBall = null
var _camera: Camera3D = null
var _coils: Array[MagnetCoil] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


func _exit_tree() -> void:
	_disconnect_sandbox_signals()


func _process(_delta: float) -> void:
	if _enabled and visible and _hero != null and is_instance_valid(_hero):
		queue_redraw()


## Binds the overlay to a ChapterController (or null to clear bindings).
func bind_chapter(controller: ChapterController) -> void:
	_disconnect_sandbox_signals()
	_chapter = controller
	_hero = null
	_camera = null
	_coils.clear()

	if _chapter != null and is_instance_valid(_chapter):
		_hero = _chapter.get_hero()
		_camera = _chapter.get_camera()
		_collect_magnet_coils(_chapter)
		if _chapter is SandboxController:
			var sb: SandboxController = _chapter as SandboxController
			if not sb.object_spawned.is_connected(_on_sandbox_object_spawned):
				sb.object_spawned.connect(_on_sandbox_object_spawned)
			if not sb.sheet_cleared.is_connected(_on_sandbox_sheet_cleared):
				sb.sheet_cleared.connect(_on_sandbox_sheet_cleared)

	queue_redraw()


## Enables or hides the force vector overlay.
func set_vectors_enabled(enabled: bool) -> void:
	_enabled = enabled
	visible = enabled
	queue_redraw()


## Returns true when force vector drawing is enabled.
func is_vectors_enabled() -> bool:
	return _enabled


## Computes active world-space force and velocity vectors acting on HeroBall.
func compute_active_vectors() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if _hero == null or not is_instance_valid(_hero):
		return result

	var fg: Vector3 = PhysicsLaws.compute_gravity_force(PhysicsLaws.hero_mass)
	result.append({
		"id": "Fg",
		"label": "Fg",
		"force_world": fg,
		"color": COLOR_FG,
		"scale": 0.11,
	})

	var vel: Vector3 = _hero.linear_velocity
	if vel.length() > 0.15:
		result.append({
			"id": "v",
			"label": "v",
			"force_world": vel,
			"color": COLOR_VEL,
			"scale": 0.24,
		})

	if _hero.is_grounded() and absf(vel.x) > 0.2 and PhysicsLaws.friction > 0.01:
		var normal_force: float = PhysicsLaws.hero_mass * absf(PhysicsLaws.gravity)
		var f_fric_mag: float = PhysicsLaws.friction * normal_force
		var f_fric := Vector3(-signf(vel.x) * f_fric_mag, 0.0, 0.0)
		result.append({
			"id": "Fтр",
			"label": "Fтр",
			"force_world": f_fric,
			"color": COLOR_FRIC,
			"scale": 0.14,
		})

	if _hero.affect_by_magnet and absf(PhysicsLaws.magnetic_field) >= PhysicsLaws.MAGNETIC_EPSILON:
		var total_mag: Vector3 = Vector3.ZERO
		var hero_pos: Vector3 = _hero.global_position
		for coil: MagnetCoil in _coils:
			if not is_instance_valid(coil) or not coil.affect_hero:
				continue
			var dist_sq: float = Vector2(
				coil.global_position.x - hero_pos.x,
				coil.global_position.y - hero_pos.y
			).length_squared()
			if dist_sq <= coil.effect_radius * coil.effect_radius:
				total_mag += PhysicsLaws.compute_magnetic_force(
					coil.global_position,
					hero_pos,
					coil.polarity_sign,
					coil.coil_strength * 0.35,
					coil.effect_radius
				)
		if total_mag.length() > 0.05:
			result.append({
				"id": "FB",
				"label": "FB",
				"force_world": total_mag,
				"color": COLOR_MAG,
				"scale": 0.14,
			})

	if _hero.current_buoyancy_force.length() > 0.05:
		result.append({
			"id": "FA",
			"label": "FA",
			"force_world": _hero.current_buoyancy_force,
			"color": COLOR_BUOYANCY,
			"scale": 0.11,
		})

	if _hero.current_wind_force.length() > 0.05:
		result.append({
			"id": "Fw",
			"label": "Fw",
			"force_world": _hero.current_wind_force,
			"color": COLOR_WIND,
			"scale": 0.11,
		})

	return result


func _draw() -> void:
	if not _enabled or _hero == null or not is_instance_valid(_hero):
		return
	if _camera == null or not is_instance_valid(_camera) or not _camera.is_inside_tree():
		return

	var hero_pos: Vector3 = _hero.global_position
	if _camera.is_position_behind(hero_pos):
		return

	var origin_2d: Vector2 = _camera.unproject_position(hero_pos)
	var font: Font = ThemeDB.fallback_font
	var font_size: int = 14

	if not _hero.is_grounded():
		_draw_ballistic_trajectory(hero_pos)

	var vectors: Array[Dictionary] = compute_active_vectors()
	for entry: Dictionary in vectors:
		var force_world: Vector3 = entry.get("force_world", Vector3.ZERO)
		var mag: float = force_world.length()
		if mag < 0.05:
			continue

		var scale_factor: float = float(entry.get("scale", 0.14))
		var world_probe: Vector3 = hero_pos + force_world.normalized()
		if _camera.is_position_behind(world_probe):
			continue
		var probe_2d: Vector2 = _camera.unproject_position(world_probe)
		var dir_2d: Vector2 = (probe_2d - origin_2d)
		if dir_2d.length_squared() < 0.0001:
			continue
		dir_2d = dir_2d.normalized()

		var px_per_unit: float = (probe_2d - origin_2d).length()
		var arrow_len: float = clampf(mag * scale_factor * px_per_unit, MIN_ARROW_PX, MAX_ARROW_PX)
		var tip_2d: Vector2 = origin_2d + dir_2d * arrow_len
		var color: Color = entry.get("color", COLOR_FG)
		var label: String = str(entry.get("label", ""))

		_draw_ink_arrow(origin_2d, tip_2d, color)
		if font != null and not label.is_empty():
			var label_offset: Vector2 = dir_2d * 10.0 + Vector2(6.0, -4.0)
			var text_pos: Vector2 = tip_2d + label_offset
			draw_string(font, text_pos + Vector2(1.0, 1.0), label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, COLOR_INK_SHADOW)
			draw_string(font, text_pos, label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


func _draw_ink_arrow(from_pt: Vector2, to_pt: Vector2, color: Color) -> void:
	var delta: Vector2 = to_pt - from_pt
	var len_px: float = delta.length()
	if len_px < 4.0:
		return
	var dir: Vector2 = delta / len_px
	var perp: Vector2 = Vector2(-dir.y, dir.x)
	var head_len: float = minf(12.0, len_px * 0.35)
	var head_width: float = 5.5

	draw_line(from_pt, to_pt, COLOR_INK_SHADOW, 4.5, true)
	draw_line(from_pt, to_pt - dir * (head_len * 0.5), color, 2.8, true)

	var p1: Vector2 = to_pt
	var p2: Vector2 = to_pt - dir * head_len + perp * head_width
	var p3: Vector2 = to_pt - dir * head_len - perp * head_width
	draw_colored_polygon(PackedVector2Array([p1, p2, p3]), color)


func _draw_ballistic_trajectory(hero_pos: Vector3) -> void:
	var vel: Vector3 = _hero.linear_velocity
	if vel.length_squared() < 0.25:
		return
	var grav_accel := Vector3(0.0, -PhysicsLaws.gravity, 0.0)
	for i: int in range(1, TRAJECTORY_DOT_COUNT + 1):
		var t: float = float(i) * TRAJECTORY_TIME_STEP
		var world_pt: Vector3 = hero_pos + vel * t + 0.5 * grav_accel * (t * t)
		if _camera.is_position_behind(world_pt):
			continue
		var screen_pt: Vector2 = _camera.unproject_position(world_pt)
		var alpha: float = 0.85 - float(i - 1) * 0.065
		var dot_col := Color(COLOR_TRAJECTORY.r, COLOR_TRAJECTORY.g, COLOR_TRAJECTORY.b, maxf(0.18, alpha))
		var radius: float = 4.2 - float(i - 1) * 0.2
		draw_circle(screen_pt, radius, dot_col)


func _collect_magnet_coils(node: Node) -> void:
	if node is MagnetCoil:
		_coils.append(node as MagnetCoil)
	for child: Node in node.get_children():
		_collect_magnet_coils(child)


func _on_sandbox_object_spawned(node: Node3D, _total_count: int) -> void:
	if node is MagnetCoil and not _coils.has(node as MagnetCoil):
		_coils.append(node as MagnetCoil)


func _on_sandbox_sheet_cleared() -> void:
	_coils.clear()
	if _chapter != null and is_instance_valid(_chapter):
		_collect_magnet_coils(_chapter)


func _disconnect_sandbox_signals() -> void:
	if _chapter != null and is_instance_valid(_chapter) and _chapter is SandboxController:
		var sb: SandboxController = _chapter as SandboxController
		if sb.object_spawned.is_connected(_on_sandbox_object_spawned):
			sb.object_spawned.disconnect(_on_sandbox_object_spawned)
		if sb.sheet_cleared.is_connected(_on_sandbox_sheet_cleared):
			sb.sheet_cleared.disconnect(_on_sandbox_sheet_cleared)
