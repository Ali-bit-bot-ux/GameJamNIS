class_name MagnetCoil
extends StaticBody3D

## Electromagnet coil that attracts or repels nearby metal bodies and HeroBall based on PhysicsLaws.magnetic_field.

@export var polarity_sign: float = 1.0
@export var coil_strength: float = 36.0
@export var effect_radius: float = 3.5
@export var affect_hero: bool = true

var _field_material: StandardMaterial3D = null

@onready var _field_area: Area3D = get_node_or_null("FieldArea") as Area3D
@onready var _field_ring: MeshInstance3D = get_node_or_null("FieldRing") as MeshInstance3D


func _ready() -> void:
	_configure_field_radius()
	_ensure_unique_field_material()
	if not PhysicsLaws.laws_changed.is_connected(_on_laws_changed):
		PhysicsLaws.laws_changed.connect(_on_laws_changed)
	_update_field_visual()


func _exit_tree() -> void:
	if PhysicsLaws.laws_changed.is_connected(_on_laws_changed):
		PhysicsLaws.laws_changed.disconnect(_on_laws_changed)


func _physics_process(_delta: float) -> void:
	if _field_area == null:
		return
	if absf(PhysicsLaws.magnetic_field) < PhysicsLaws.MAGNETIC_EPSILON:
		return

	var field_center: Vector3 = _field_area.global_position
	for body: Node3D in _field_area.get_overlapping_bodies():
		if not (body is RigidBody3D):
			continue
		var rb: RigidBody3D = body as RigidBody3D
		if rb.is_in_group("magnetic_metal"):
			var body_polarity: float = 1.0
			var raw_pol: Variant = rb.get("polarity_sign")
			if raw_pol != null:
				body_polarity = float(raw_pol)
			var force: Vector3 = PhysicsLaws.compute_magnetic_force(
				field_center,
				rb.global_position,
				polarity_sign * body_polarity,
				coil_strength,
				effect_radius
			)
			if force.length_squared() > 0.0001:
				rb.sleeping = false
				rb.apply_central_force(force)
		elif affect_hero and (rb is HeroBall or rb.is_in_group("hero")):
			var hero_enabled: bool = true
			var raw_affect: Variant = rb.get("affect_by_magnet")
			if raw_affect != null:
				hero_enabled = bool(raw_affect)
			if not hero_enabled:
				continue
			var hero_force: Vector3 = PhysicsLaws.compute_magnetic_force(
				field_center,
				rb.global_position,
				polarity_sign,
				coil_strength * 0.35,
				effect_radius
			)
			if hero_force.length_squared() > 0.0001:
				rb.sleeping = false
				rb.apply_central_force(hero_force)


func _on_laws_changed() -> void:
	_update_field_visual()
	if _field_area != null and absf(PhysicsLaws.magnetic_field) >= PhysicsLaws.MAGNETIC_EPSILON:
		for body: Node3D in _field_area.get_overlapping_bodies():
			if body is RigidBody3D:
				(body as RigidBody3D).sleeping = false


func _configure_field_radius() -> void:
	if _field_area == null:
		return
	var col: CollisionShape3D = _field_area.get_node_or_null("CollisionShape3D") as CollisionShape3D
	if col != null and col.shape is SphereShape3D:
		var sphere: SphereShape3D = (col.shape as SphereShape3D).duplicate() as SphereShape3D
		sphere.radius = maxf(0.5, effect_radius)
		col.shape = sphere


func _ensure_unique_field_material() -> void:
	if _field_ring == null:
		return
	var mat: Material = _field_ring.get_surface_override_material(0)
	if mat is StandardMaterial3D:
		_field_material = (mat as StandardMaterial3D).duplicate() as StandardMaterial3D
		_field_ring.set_surface_override_material(0, _field_material)


func _update_field_visual() -> void:
	if _field_ring == null:
		return
	var effective_b: float = PhysicsLaws.magnetic_field * polarity_sign
	var active: bool = absf(PhysicsLaws.magnetic_field) >= PhysicsLaws.MAGNETIC_EPSILON
	_field_ring.visible = active
	if not active:
		return

	var radius_scale: float = (effect_radius / 3.5) * (0.88 + absf(effective_b) * 0.25)
	_field_ring.scale = Vector3(radius_scale, radius_scale, radius_scale)

	if _field_material != null:
		if effective_b > 0.0:
			_field_material.albedo_color = Color(0.28, 0.78, 1.0, 0.42)
			_field_material.emission = Color(0.22, 0.72, 1.0, 1.0)
		else:
			_field_material.albedo_color = Color(1.0, 0.36, 0.36, 0.42)
			_field_material.emission = Color(1.0, 0.28, 0.28, 1.0)
		_field_material.emission_energy_multiplier = 0.65 + absf(effective_b) * 0.85
