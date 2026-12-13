class_name VFXManager
extends Node3D

## Lightweight 2.5D CPUParticles3D effect spawner (WebGL2 / gl_compatibility safe)
## for wood shatter splinters, chalk dust puffs, rubber bounces, checkpoint sparkles, and victory confetti.

const AUTO_FREE_PADDING: float = 0.25
const Z_PLANE_OFFSET: float = 0.14
const MAX_ACTIVE_PARTICLES: int = 16
const AMBIENT_PARTICLE_CAP: int = 10

const BURST_WINDOW_MSEC: int = 90
const MAX_BURSTS_PER_WINDOW: int = 3

# Static so the particle shaders survive chapter reloads instead of recompiling mid-game.
static var _wood_box_mesh: BoxMesh = null
static var _confetti_box_mesh: BoxMesh = null
static var _dust_sphere_mesh: SphereMesh = null
static var _spark_sphere_mesh: SphereMesh = null

var _burst_window_start: int = -BURST_WINDOW_MSEC
var _bursts_in_window: int = 0
var _gradient_cache: Dictionary = {}


func _ready() -> void:
	_ensure_meshes()


## Draws one invisibly small particle of every kind on screen, so WebGL compiles the shaders
## during chapter load rather than on the first broken crate. Returns the number of emitters.
func prewarm(visible_pos: Vector3) -> int:
	_ensure_meshes()
	var meshes: Array[Mesh] = [_wood_box_mesh, _confetti_box_mesh, _dust_sphere_mesh, _spark_sphere_mesh]
	for mesh: Mesh in meshes:
		var p := _create_base_particles("VFX_Prewarm", visible_pos, mesh, 1, 0.2)
		p.scale_amount_min = 0.01
		p.scale_amount_max = 0.01
		_finalize_particles(p)
	return meshes.size()


## Spawns warm wooden splinter and chalk-dust particles when a DestructibleBlock shatters.
## Crates broken together share a budget: later bursts are lighter, extra ones are skipped (null).
func spawn_shatter_burst(pos: Vector3, impulse: float = 16.0) -> CPUParticles3D:
	var now: int = Time.get_ticks_msec()
	if now - _burst_window_start >= BURST_WINDOW_MSEC:
		_burst_window_start = now
		_bursts_in_window = 0
	if _bursts_in_window >= MAX_BURSTS_PER_WINDOW:
		return null
	_bursts_in_window += 1
	_ensure_meshes()
	var safe_imp: float = clampf(impulse, 8.0, 40.0) if is_finite(impulse) else 16.0
	var p := _create_base_particles(
		"VFX_Shatter",
		pos,
		_wood_box_mesh,
		clampi(int(12.0 + safe_imp * 0.35), 12, 26) if _bursts_in_window == 1 else 8,
		0.65
	)
	p.explosiveness = 0.94
	p.direction = Vector3(0.0, 0.7, 0.0)
	p.spread = 165.0
	p.flatness = 0.85
	p.gravity = Vector3(0.0, -14.5, 0.0)
	p.initial_velocity_min = 3.2
	p.initial_velocity_max = 6.5 + safe_imp * 0.12
	p.angular_velocity_min = -320.0
	p.angular_velocity_max = 320.0
	p.scale_amount_min = 0.75
	p.scale_amount_max = 1.45
	p.color_ramp = _make_fade_gradient(
		Color(0.82, 0.58, 0.34, 1.0),
		Color(0.62, 0.40, 0.22, 0.0)
	)
	_finalize_particles(p)
	return p


## Spawns coral-rubber and chalk bounce sparks on BouncyEraser rebound.
func spawn_bounce_burst(pos: Vector3, strength: float = 1.0) -> CPUParticles3D:
	_ensure_meshes()
	var safe_s: float = clampf(strength, 0.5, 20.0) if is_finite(strength) else 1.0
	var p := _create_base_particles(
		"VFX_Bounce",
		pos,
		_spark_sphere_mesh,
		14,
		0.45
	)
	p.explosiveness = 0.92
	p.direction = Vector3(0.0, 1.0, 0.0)
	p.spread = 68.0
	p.flatness = 0.85
	p.gravity = Vector3(0.0, -8.5, 0.0)
	p.initial_velocity_min = 2.4
	p.initial_velocity_max = 4.6 + minf(safe_s * 0.18, 2.5)
	p.scale_amount_min = 0.8
	p.scale_amount_max = 1.5
	p.color_ramp = _make_fade_gradient(
		Color(0.95, 0.54, 0.50, 1.0),
		Color(1.0, 0.84, 0.65, 0.0)
	)
	_finalize_particles(p)
	return p


## Spawns a subtle warm chalk/paper dust puff on hero impacts and jumps.
func spawn_dust_puff(pos: Vector3, scale_factor: float = 1.0) -> CPUParticles3D:
	_ensure_meshes()
	var safe_scale: float = clampf(scale_factor, 0.4, 2.5) if is_finite(scale_factor) else 1.0
	var p := _create_base_particles(
		"VFX_Dust",
		pos,
		_dust_sphere_mesh,
		clampi(int(round(9.0 * safe_scale)), 6, 18),
		0.36
	)
	p.explosiveness = 0.88
	p.direction = Vector3(0.0, 1.0, 0.0)
	p.spread = 82.0
	p.flatness = 0.85
	p.gravity = Vector3(0.0, -3.0, 0.0)
	p.initial_velocity_min = 1.1 * safe_scale
	p.initial_velocity_max = 2.8 * safe_scale
	p.scale_amount_min = 0.7 * safe_scale
	p.scale_amount_max = 1.35 * safe_scale
	p.color_ramp = _make_fade_gradient(
		Color(0.95, 0.92, 0.82, 0.85),
		Color(0.88, 0.83, 0.72, 0.0)
	)
	_finalize_particles(p)
	return p


## Spawns emerald-and-brass sparkles when a CheckpointPin activates.
func spawn_checkpoint_sparkle(pos: Vector3) -> CPUParticles3D:
	_ensure_meshes()
	var p := _create_base_particles(
		"VFX_Checkpoint",
		pos,
		_spark_sphere_mesh,
		18,
		0.68
	)
	p.explosiveness = 0.86
	p.direction = Vector3(0.0, 1.0, 0.0)
	p.spread = 150.0
	p.flatness = 0.85
	p.gravity = Vector3(0.0, -4.5, 0.0)
	p.initial_velocity_min = 2.2
	p.initial_velocity_max = 5.0
	p.scale_amount_min = 0.85
	p.scale_amount_max = 1.65
	p.color_ramp = _make_three_stop_gradient(
		Color(0.32, 0.92, 0.52, 1.0),
		Color(0.98, 0.82, 0.28, 0.95),
		Color(0.98, 0.82, 0.28, 0.0)
	)
	_finalize_particles(p)
	return p


## Spawns festive textbook ink-and-brass confetti burst when GoalFlag is reached.
func spawn_victory_confetti(pos: Vector3) -> CPUParticles3D:
	_ensure_meshes()
	var p := _create_base_particles(
		"VFX_Victory",
		pos,
		_confetti_box_mesh,
		32,
		1.10
	)
	p.explosiveness = 0.90
	p.direction = Vector3(0.0, 1.0, 0.0)
	p.spread = 135.0
	p.flatness = 0.78
	p.gravity = Vector3(0.0, -6.8, 0.0)
	p.initial_velocity_min = 3.8
	p.initial_velocity_max = 8.4
	p.angular_velocity_min = -420.0
	p.angular_velocity_max = 420.0
	p.scale_amount_min = 0.85
	p.scale_amount_max = 1.55
	p.color_ramp = _make_three_stop_gradient(
		Color(0.95, 0.28, 0.26, 1.0),
		Color(0.98, 0.78, 0.22, 0.98),
		Color(0.24, 0.76, 0.92, 0.0)
	)
	_finalize_particles(p)
	return p


## Spawns bright water-droplet splash particles when a hero or raft enters FluidTank.
func spawn_water_splash(pos: Vector3) -> CPUParticles3D:
	_ensure_meshes()
	var p := _create_base_particles(
		"VFX_WaterSplash",
		pos,
		_spark_sphere_mesh,
		16,
		0.55
	)
	p.explosiveness = 0.90
	p.direction = Vector3(0.0, 1.0, 0.0)
	p.spread = 64.0
	p.flatness = 0.85
	p.gravity = Vector3(0.0, -12.5, 0.0)
	p.initial_velocity_min = 2.2
	p.initial_velocity_max = 5.0
	p.scale_amount_min = 0.75
	p.scale_amount_max = 1.45
	p.color_ramp = _make_fade_gradient(
		Color(0.86, 0.96, 1.0, 0.95),
		Color(0.32, 0.76, 0.94, 0.0)
	)
	_finalize_particles(p)
	return p


## Spawns ruby-gold optical sparks when a LaserEmitter beam strikes a mirror or sensor.
func spawn_laser_spark(pos: Vector3) -> CPUParticles3D:
	if _count_active_particles() >= AMBIENT_PARTICLE_CAP:
		return null
	_ensure_meshes()
	var p := _create_base_particles(
		"VFX_LaserSpark",
		pos,
		_spark_sphere_mesh,
		10,
		0.30
	)
	p.explosiveness = 0.92
	p.direction = Vector3(0.0, 0.5, 0.0)
	p.spread = 165.0
	p.flatness = 0.85
	p.gravity = Vector3(0.0, -4.0, 0.0)
	p.initial_velocity_min = 1.8
	p.initial_velocity_max = 4.2
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.15
	p.color_ramp = _make_fade_gradient(
		Color(1.0, 0.84, 0.45, 1.0),
		Color(0.98, 0.22, 0.24, 0.0)
	)
	_finalize_particles(p)
	return p


## Spawns crimson ink droplets when the Living Red Pen writes or a barrier shatters.
func spawn_red_ink_burst(pos: Vector3) -> CPUParticles3D:
	if _count_active_particles() >= AMBIENT_PARTICLE_CAP:
		return null
	_ensure_meshes()
	var p := _create_base_particles(
		"VFX_RedInk",
		pos,
		_spark_sphere_mesh,
		12,
		0.42
	)
	p.explosiveness = 0.92
	p.direction = Vector3(0.0, 0.65, 0.0)
	p.spread = 155.0
	p.flatness = 0.85
	p.gravity = Vector3(0.0, -9.5, 0.0)
	p.initial_velocity_min = 2.0
	p.initial_velocity_max = 4.8
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.35
	p.color_ramp = _make_fade_gradient(
		Color(0.95, 0.16, 0.16, 1.0),
		Color(0.65, 0.08, 0.10, 0.0)
	)
	_finalize_particles(p)
	return p


## Spawns soft mint-white directional wind gust puffs inside a ThermalVent stream.
func spawn_wind_gust(pos: Vector3, dir: Vector2 = Vector2(0.0, 1.0)) -> CPUParticles3D:
	if _count_active_particles() >= AMBIENT_PARTICLE_CAP:
		return null
	_ensure_meshes()
	var dir_n: Vector2 = dir.normalized() if dir.is_finite() and dir.length_squared() > 0.0001 else Vector2(0.0, 1.0)
	var p := _create_base_particles(
		"VFX_WindGust",
		pos,
		_dust_sphere_mesh,
		8,
		0.48
	)
	p.explosiveness = 0.45
	p.direction = Vector3(dir_n.x, dir_n.y, 0.0)
	p.spread = 22.0
	p.flatness = 0.85
	p.gravity = Vector3.ZERO
	p.initial_velocity_min = 3.2
	p.initial_velocity_max = 5.6
	p.scale_amount_min = 0.55
	p.scale_amount_max = 1.05
	p.color_ramp = _make_fade_gradient(
		Color(0.76, 0.96, 0.86, 0.65),
		Color(0.55, 0.88, 0.74, 0.0)
	)
	_finalize_particles(p)
	return p


func _create_base_particles(
	node_name: String,
	world_pos: Vector3,
	particle_mesh: Mesh,
	count: int,
	duration: float
) -> CPUParticles3D:
	_enforce_particle_cap()
	var p := CPUParticles3D.new()
	p.name = node_name
	p.one_shot = true
	p.amount = maxi(1, count)
	p.lifetime = maxf(0.1, duration)
	p.mesh = particle_mesh
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.14
	p.damping_min = 0.4
	p.damping_max = 1.2

	var target_world := Vector3(world_pos.x, world_pos.y, Z_PLANE_OFFSET)
	add_child(p)
	if is_inside_tree():
		p.global_position = target_world
	else:
		p.position = target_world
	return p


func _finalize_particles(p: CPUParticles3D) -> void:
	p.emitting = true
	var timer := Timer.new()
	timer.name = "CleanupTimer"
	timer.one_shot = true
	timer.wait_time = p.lifetime + AUTO_FREE_PADDING
	timer.autostart = true
	timer.timeout.connect(p.queue_free)
	p.add_child(timer)


func _ensure_meshes() -> void:
	if _wood_box_mesh == null:
		_wood_box_mesh = BoxMesh.new()
		_wood_box_mesh.size = Vector3(0.13, 0.08, 0.08)
		_wood_box_mesh.material = _make_particle_material(false)

	if _confetti_box_mesh == null:
		_confetti_box_mesh = BoxMesh.new()
		_confetti_box_mesh.size = Vector3(0.14, 0.07, 0.02)
		_confetti_box_mesh.material = _make_particle_material(true)

	if _dust_sphere_mesh == null:
		_dust_sphere_mesh = SphereMesh.new()
		_dust_sphere_mesh.radius = 0.08
		_dust_sphere_mesh.height = 0.16
		_dust_sphere_mesh.radial_segments = 6
		_dust_sphere_mesh.rings = 4
		_dust_sphere_mesh.material = _make_particle_material(true)

	if _spark_sphere_mesh == null:
		_spark_sphere_mesh = SphereMesh.new()
		_spark_sphere_mesh.radius = 0.065
		_spark_sphere_mesh.height = 0.13
		_spark_sphere_mesh.radial_segments = 6
		_spark_sphere_mesh.rings = 4
		_spark_sphere_mesh.material = _make_particle_material(true)


func _make_particle_material(unshaded: bool) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 0.72
	if unshaded:
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return mat


func _make_fade_gradient(start_col: Color, end_col: Color) -> Gradient:
	var cache_key: String = "2:%s:%s" % [start_col.to_html(true), end_col.to_html(true)]
	if _gradient_cache.has(cache_key):
		return _gradient_cache[cache_key] as Gradient
	var grad := Gradient.new()
	grad.set_color(0, start_col)
	grad.set_color(1, end_col)
	_gradient_cache[cache_key] = grad
	return grad


func _make_three_stop_gradient(c0: Color, c1: Color, c2: Color) -> Gradient:
	var cache_key: String = "3:%s:%s:%s" % [c0.to_html(true), c1.to_html(true), c2.to_html(true)]
	if _gradient_cache.has(cache_key):
		return _gradient_cache[cache_key] as Gradient
	var grad := Gradient.new()
	grad.set_color(0, c0)
	grad.set_color(1, c2)
	grad.add_point(0.48, c1)
	_gradient_cache[cache_key] = grad
	return grad


func _count_active_particles() -> int:
	var active: int = 0
	for child: Node in get_children():
		if child is CPUParticles3D and not child.is_queued_for_deletion():
			active += 1
	return active


func _enforce_particle_cap() -> void:
	while _count_active_particles() >= MAX_ACTIVE_PARTICLES:
		var removed: bool = false
		for child: Node in get_children():
			if child is CPUParticles3D and not child.is_queued_for_deletion():
				remove_child(child)
				child.queue_free()
				removed = true
				break
		if not removed:
			break
