extends TestCase

const MATERIAL_PATHS: Array[String] = [
	"res://resources/materials/mat_paper_grid.tres",
	"res://resources/materials/mat_paper_lined.tres",
	"res://resources/materials/mat_wood_desk.tres",
	"res://resources/materials/mat_wood_ruler.tres",
	"res://resources/materials/mat_brass_hero.tres",
	"res://resources/materials/mat_eraser_rubber.tres",
	"res://resources/materials/mat_crate_wood.tres",
	"res://resources/materials/mat_domino_ivory.tres",
	"res://resources/materials/mat_copper_coil.tres",
	"res://resources/materials/mat_steel_metal.tres",
	"res://resources/materials/mat_book_cover.tres",
	"res://resources/materials/mat_flag_red.tres",
]

const PREFAB_PATHS: Array[String] = [
	"res://scenes/prefabs/book_spread.tscn",
	"res://scenes/prefabs/hero_ball.tscn",
	"res://scenes/prefabs/ruler_catapult.tscn",
	"res://scenes/prefabs/bouncy_eraser.tscn",
	"res://scenes/prefabs/destructible_block.tscn",
	"res://scenes/prefabs/domino_tile.tscn",
	"res://scenes/prefabs/magnet_coil.tscn",
	"res://scenes/prefabs/pendulum.tscn",
	"res://scenes/prefabs/metal_beam.tscn",
	"res://scenes/prefabs/steel_ball.tscn",
	"res://scenes/prefabs/checkpoint_pin.tscn",
	"res://scenes/prefabs/goal_flag.tscn",
	"res://scenes/prefabs/hazard_strip.tscn",
	"res://scenes/prefabs/pressure_gate.tscn",
]

const RIGIDBODY_PREFABS: Array[String] = [
	"res://scenes/prefabs/hero_ball.tscn",
	"res://scenes/prefabs/ruler_catapult.tscn",
	"res://scenes/prefabs/destructible_block.tscn",
	"res://scenes/prefabs/domino_tile.tscn",
	"res://scenes/prefabs/pendulum.tscn",
	"res://scenes/prefabs/metal_beam.tscn",
	"res://scenes/prefabs/steel_ball.tscn",
]


func run_tests(_tree: SceneTree) -> void:
	_test_materials()
	_test_prefabs()


func _test_materials() -> void:
	for mat_path: String in MATERIAL_PATHS:
		assert_true(ResourceLoader.exists(mat_path), "Material file should exist: %s" % mat_path)
		var res: Resource = load(mat_path)
		assert_not_null(res, "Material should load: %s" % mat_path)
		assert_true(res is StandardMaterial3D, "Resource should be StandardMaterial3D: %s" % mat_path)
		if res is StandardMaterial3D:
			var std_mat: StandardMaterial3D = res as StandardMaterial3D
			assert_not_null(std_mat.albedo_texture, "Material must have albedo_texture: %s" % mat_path)


func _test_prefabs() -> void:
	var temp_root := Node3D.new()

	for prefab_path: String in PREFAB_PATHS:
		assert_true(ResourceLoader.exists(prefab_path), "Prefab file should exist: %s" % prefab_path)
		var packed: Resource = load(prefab_path)
		assert_not_null(packed, "Prefab should load: %s" % prefab_path)
		assert_true(packed is PackedScene, "Resource should be PackedScene: %s" % prefab_path)
		if not (packed is PackedScene):
			continue

		var instance: Node = (packed as PackedScene).instantiate()
		assert_not_null(instance, "Prefab should instantiate: %s" % prefab_path)
		if instance == null:
			continue

		temp_root.add_child(instance)

		var meshes: Array[MeshInstance3D] = []
		var colliders: Array[CollisionShape3D] = []
		var rigid_bodies: Array[RigidBody3D] = []
		_collect_nodes(instance, meshes, colliders, rigid_bodies)

		assert_gt(float(meshes.size()), 0.0, "Prefab must have MeshInstance3D: %s" % prefab_path)
		var has_textured_mesh: bool = false
		for mesh_node: MeshInstance3D in meshes:
			var mat: Material = _get_effective_material(mesh_node)
			if mat is StandardMaterial3D and (mat as StandardMaterial3D).albedo_texture != null:
				has_textured_mesh = true
				break
		assert_true(
			has_textured_mesh,
			"Prefab must have at least one MeshInstance3D with textured material: %s" % prefab_path
		)

		assert_gt(float(colliders.size()), 0.0, "Prefab must have CollisionShape3D: %s" % prefab_path)
		for col: CollisionShape3D in colliders:
			assert_not_null(col.shape, "CollisionShape3D must have shape in %s (%s)" % [prefab_path, col.name])

		if RIGIDBODY_PREFABS.has(prefab_path):
			assert_gt(float(rigid_bodies.size()), 0.0, "Expected RigidBody3D in %s" % prefab_path)

		for rb: RigidBody3D in rigid_bodies:
			assert_true(rb.axis_lock_linear_z, "RigidBody3D axis_lock_linear_z in %s" % prefab_path)
			assert_true(rb.axis_lock_angular_x, "RigidBody3D axis_lock_angular_x in %s" % prefab_path)
			assert_true(rb.axis_lock_angular_y, "RigidBody3D axis_lock_angular_y in %s" % prefab_path)

		if prefab_path.ends_with("hero_ball.tscn"):
			assert_true(instance is RigidBody3D, "HeroBall root should be RigidBody3D")
			if instance is RigidBody3D:
				var hero_rb: RigidBody3D = instance as RigidBody3D
				assert_true(hero_rb.continuous_cd, "HeroBall must have continuous_cd = true")
				assert_eq(hero_rb.collision_layer, 2, "HeroBall collision_layer should be 2")
				assert_eq(hero_rb.collision_mask, 45, "HeroBall collision_mask should be 45")

		if prefab_path.ends_with("bouncy_eraser.tscn"):
			var bounce_area: Node = instance.get_node_or_null("BounceArea")
			assert_true(bounce_area is Area3D, "BouncyEraser must contain BounceArea Area3D")
			if bounce_area is Area3D:
				assert_eq((bounce_area as Area3D).collision_layer, 32, "BounceArea layer should be 32")
				assert_eq((bounce_area as Area3D).collision_mask, 6, "BounceArea mask should be 6")

		if prefab_path.ends_with("magnet_coil.tscn"):
			var field_area: Node = instance.get_node_or_null("FieldArea")
			assert_true(field_area is Area3D, "MagnetCoil must contain FieldArea Area3D")
			if field_area is Area3D:
				assert_eq((field_area as Area3D).collision_layer, 64, "FieldArea layer should be 64")
				assert_eq((field_area as Area3D).collision_mask, 6, "FieldArea mask should be 6")

		if prefab_path.ends_with("hazard_strip.tscn"):
			assert_true(instance is Area3D, "HazardStrip root should be Area3D")
			if instance is Area3D:
				assert_eq((instance as Area3D).collision_layer, 32, "HazardStrip layer should be 32")
				assert_eq((instance as Area3D).collision_mask, 2, "HazardStrip mask should be 2")
			for mesh_node: MeshInstance3D in meshes:
				var m: Material = _get_effective_material(mesh_node)
				assert_true(m is StandardMaterial3D and (m as StandardMaterial3D).albedo_texture != null, "HazardStrip mesh %s must have textured StandardMaterial3D" % mesh_node.name)

		if prefab_path.ends_with("pressure_gate.tscn"):
			var plate_area: Node = instance.get_node_or_null("PlateArea")
			assert_true(plate_area is Area3D, "PressureGate must contain PlateArea Area3D")
			if plate_area is Area3D:
				assert_eq((plate_area as Area3D).collision_layer, 32, "PlateArea layer should be 32")
				assert_eq((plate_area as Area3D).collision_mask, 6, "PlateArea mask should be 6")
			var gate_door: Node = instance.get_node_or_null("GateDoor")
			assert_true(gate_door is StaticBody3D, "PressureGate must contain GateDoor StaticBody3D")
			for mesh_node: MeshInstance3D in meshes:
				var m: Material = _get_effective_material(mesh_node)
				assert_true(m is StandardMaterial3D and (m as StandardMaterial3D).albedo_texture != null, "PressureGate mesh %s must have textured StandardMaterial3D" % mesh_node.name)

		temp_root.remove_child(instance)
		instance.free()

	temp_root.free()


func _collect_nodes(
	node: Node,
	meshes: Array[MeshInstance3D],
	colliders: Array[CollisionShape3D],
	rigid_bodies: Array[RigidBody3D]
) -> void:
	if node is MeshInstance3D:
		meshes.append(node as MeshInstance3D)
	if node is CollisionShape3D:
		colliders.append(node as CollisionShape3D)
	if node is RigidBody3D:
		rigid_bodies.append(node as RigidBody3D)

	for child: Node in node.get_children():
		_collect_nodes(child, meshes, colliders, rigid_bodies)


func _get_effective_material(mesh_node: MeshInstance3D) -> Material:
	if mesh_node.material_override != null:
		return mesh_node.material_override
	if mesh_node.mesh != null and mesh_node.mesh.get_surface_count() > 0:
		var surf_mat: Material = mesh_node.get_surface_override_material(0)
		if surf_mat != null:
			return surf_mat
		return mesh_node.mesh.surface_get_material(0)
	return null
