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
	"res://resources/materials/mat_water_ink.tres",
	"res://resources/materials/mat_mirror_glass.tres",
	"res://resources/materials/mat_laser_ruby.tres",
	"res://resources/materials/mat_pencil_yellow.tres",
	"res://resources/materials/mat_wind_stream.tres",
	"res://resources/materials/mat_chrono_brass.tres",
	"res://resources/materials/mat_ghost_sketch.tres",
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
	"res://scenes/prefabs/fluid_tank.tscn",
	"res://scenes/prefabs/buoyant_raft.tscn",
	"res://scenes/prefabs/laser_emitter.tscn",
	"res://scenes/prefabs/optic_mirror.tscn",
	"res://scenes/prefabs/photo_sensor_gate.tscn",
	"res://scenes/prefabs/thermal_vent.tscn",
	"res://scenes/prefabs/timed_gate.tscn",
	"res://scenes/prefabs/ghost_ball.tscn",
]

const RIGIDBODY_PREFABS: Array[String] = [
	"res://scenes/prefabs/hero_ball.tscn",
	"res://scenes/prefabs/ruler_catapult.tscn",
	"res://scenes/prefabs/destructible_block.tscn",
	"res://scenes/prefabs/domino_tile.tscn",
	"res://scenes/prefabs/pendulum.tscn",
	"res://scenes/prefabs/metal_beam.tscn",
	"res://scenes/prefabs/steel_ball.tscn",
	"res://scenes/prefabs/buoyant_raft.tscn",
	"res://scenes/prefabs/ghost_ball.tscn",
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
			if mat_path.ends_with("mat_water_ink.tres"):
				assert_eq(std_mat.transparency, BaseMaterial3D.TRANSPARENCY_ALPHA, "mat_water_ink must use alpha transparency")
				assert_eq(std_mat.cull_mode, BaseMaterial3D.CULL_DISABLED, "mat_water_ink must use CULL_DISABLED")
			elif mat_path.ends_with("mat_mirror_glass.tres"):
				assert_gt(std_mat.metallic, 0.89, "mat_mirror_glass must be high metallic")
				assert_lt(std_mat.roughness, 0.12, "mat_mirror_glass must be low roughness")
			elif mat_path.ends_with("mat_laser_ruby.tres"):
				assert_true(std_mat.emission_enabled, "mat_laser_ruby must enable emission")
				assert_gt(std_mat.emission_energy_multiplier, 1.4, "mat_laser_ruby emission energy multiplier >= 1.5")
			elif mat_path.ends_with("mat_pencil_yellow.tres"):
				assert_approx(std_mat.metallic, 0.05, 0.01, "mat_pencil_yellow metallic should be 0.05")
				assert_approx(std_mat.roughness, 0.45, 0.01, "mat_pencil_yellow roughness should be 0.45")
			elif mat_path.ends_with("mat_wind_stream.tres"):
				assert_eq(std_mat.transparency, BaseMaterial3D.TRANSPARENCY_ALPHA, "mat_wind_stream must use alpha transparency")
				assert_eq(std_mat.cull_mode, BaseMaterial3D.CULL_DISABLED, "mat_wind_stream must use CULL_DISABLED")
				assert_approx(std_mat.roughness, 0.25, 0.01, "mat_wind_stream roughness should be 0.25")
				assert_approx(std_mat.albedo_color.a, 0.34, 0.02, "mat_wind_stream alpha should be ~0.34")
			elif mat_path.ends_with("mat_chrono_brass.tres"):
				assert_approx(std_mat.metallic, 0.82, 0.01, "mat_chrono_brass metallic should be 0.82")
				assert_approx(std_mat.roughness, 0.32, 0.01, "mat_chrono_brass roughness should be 0.32")
			elif mat_path.ends_with("mat_ghost_sketch.tres"):
				assert_true(ResourceLoader.exists("res://assets/textures/ghost_sketch.png"), "ghost_sketch.png should exist")
				assert_eq(std_mat.transparency, BaseMaterial3D.TRANSPARENCY_ALPHA, "mat_ghost_sketch must use alpha transparency")
				assert_approx(std_mat.albedo_color.r, 0.55, 0.02, "mat_ghost_sketch albedo red should be ~0.55")
				assert_approx(std_mat.albedo_color.g, 0.78, 0.02, "mat_ghost_sketch albedo green should be ~0.78")
				assert_approx(std_mat.albedo_color.b, 1.00, 0.02, "mat_ghost_sketch albedo blue should be ~1.0")
				assert_approx(std_mat.albedo_color.a, 0.72, 0.02, "mat_ghost_sketch alpha should be ~0.72")
				assert_approx(std_mat.roughness, 0.65, 0.01, "mat_ghost_sketch roughness should be 0.65")
				assert_approx(std_mat.metallic, 0.05, 0.01, "mat_ghost_sketch metallic should be 0.05")
				assert_true(std_mat.emission_enabled or std_mat.rim_enabled, "mat_ghost_sketch must enable rim or emission accent")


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

		if prefab_path.ends_with("fluid_tank.tscn"):
			assert_true(instance is Area3D, "FluidTank root should be Area3D")
			if instance is Area3D:
				assert_eq((instance as Area3D).collision_layer, 32, "FluidTank layer should be 32")
				assert_eq((instance as Area3D).collision_mask, 6, "FluidTank mask should be 6")
			assert_not_null(instance.get_node_or_null("WaterMesh"), "FluidTank must contain WaterMesh")
			assert_not_null(instance.get_node_or_null("TankFrame"), "FluidTank must contain TankFrame")
			for mesh_node: MeshInstance3D in meshes:
				var m: Material = _get_effective_material(mesh_node)
				assert_true(m is StandardMaterial3D and (m as StandardMaterial3D).albedo_texture != null, "FluidTank mesh %s must have textured StandardMaterial3D" % mesh_node.name)

		if prefab_path.ends_with("buoyant_raft.tscn"):
			assert_true(instance is RigidBody3D, "BuoyantRaft root should be RigidBody3D")
			if instance is RigidBody3D:
				var raft_rb: RigidBody3D = instance as RigidBody3D
				assert_eq(raft_rb.collision_layer, 4, "BuoyantRaft layer should be 4")
				assert_eq(raft_rb.collision_mask, 15, "BuoyantRaft mask should be 15")
				assert_approx(raft_rb.mass, 2.2, 0.01, "BuoyantRaft mass should be 2.2")
			for mesh_node: MeshInstance3D in meshes:
				var m: Material = _get_effective_material(mesh_node)
				assert_true(m is StandardMaterial3D and (m as StandardMaterial3D).albedo_texture != null, "BuoyantRaft mesh %s must have textured StandardMaterial3D" % mesh_node.name)

		if prefab_path.ends_with("laser_emitter.tscn"):
			assert_true(instance is StaticBody3D, "LaserEmitter root should be StaticBody3D")
			if instance is StaticBody3D:
				assert_eq((instance as StaticBody3D).collision_layer, 1, "LaserEmitter layer should be 1")
				assert_eq((instance as StaticBody3D).collision_mask, 0, "LaserEmitter mask should be 0")
			assert_not_null(instance.get_node_or_null("BeamContainer"), "LaserEmitter must contain BeamContainer")
			assert_not_null(instance.get_node_or_null("RubyLens"), "LaserEmitter must contain RubyLens")
			for mesh_node: MeshInstance3D in meshes:
				var m: Material = _get_effective_material(mesh_node)
				assert_true(m is StandardMaterial3D and (m as StandardMaterial3D).albedo_texture != null, "LaserEmitter mesh %s must have textured StandardMaterial3D" % mesh_node.name)

		if prefab_path.ends_with("optic_mirror.tscn"):
			assert_true(instance is StaticBody3D, "OpticMirror root should be StaticBody3D")
			if instance is StaticBody3D:
				assert_eq((instance as StaticBody3D).collision_layer, 1, "OpticMirror layer should be 1")
				assert_eq((instance as StaticBody3D).collision_mask, 0, "OpticMirror mask should be 0")
			var mirror_head: Node = instance.get_node_or_null("MirrorHead")
			assert_not_null(mirror_head, "OpticMirror must contain MirrorHead")
			if mirror_head != null:
				var mirror_col: Node = mirror_head.get_node_or_null("MirrorCollider")
				assert_true(mirror_col is StaticBody3D, "MirrorHead must contain MirrorCollider StaticBody3D")
				if mirror_col is StaticBody3D:
					assert_eq((mirror_col as StaticBody3D).collision_layer, 1, "MirrorCollider layer should be 1")
					assert_eq((mirror_col as StaticBody3D).collision_mask, 0, "MirrorCollider mask should be 0")
					var col_shape: Node = mirror_col.get_node_or_null("CollisionShape3D")
					assert_true(col_shape is CollisionShape3D, "MirrorCollider must contain CollisionShape3D")
			for mesh_node: MeshInstance3D in meshes:
				var m: Material = _get_effective_material(mesh_node)
				assert_true(m is StandardMaterial3D and (m as StandardMaterial3D).albedo_texture != null, "OpticMirror mesh %s must have textured StandardMaterial3D" % mesh_node.name)

		if prefab_path.ends_with("photo_sensor_gate.tscn"):
			assert_true(instance is Node3D, "PhotoSensorGate root should be Node3D")
			var sensor_mount: Node = instance.get_node_or_null("SensorMount")
			assert_true(sensor_mount is StaticBody3D, "PhotoSensorGate must contain SensorMount StaticBody3D")
			var sensor_lens: Node = instance.get_node_or_null("SensorLens")
			assert_true(sensor_lens is StaticBody3D, "PhotoSensorGate must contain SensorLens StaticBody3D")
			assert_true(instance.get_node_or_null("StatusLamp") is MeshInstance3D, "PhotoSensorGate must contain StatusLamp MeshInstance3D")
			var gate_door: Node = instance.get_node_or_null("GateDoor")
			assert_true(gate_door is StaticBody3D, "PhotoSensorGate must contain GateDoor StaticBody3D")
			if gate_door is StaticBody3D:
				assert_eq((gate_door as StaticBody3D).collision_layer, 1, "GateDoor layer should be 1")
				assert_eq((gate_door as StaticBody3D).collision_mask, 0, "GateDoor mask should be 0")
				assert_true(gate_door.get_node_or_null("CollisionShape3D") is CollisionShape3D, "GateDoor must contain CollisionShape3D")
			for mesh_node: MeshInstance3D in meshes:
				var m: Material = _get_effective_material(mesh_node)
				assert_true(m is StandardMaterial3D and (m as StandardMaterial3D).albedo_texture != null, "PhotoSensorGate mesh %s must have textured StandardMaterial3D" % mesh_node.name)

		if prefab_path.ends_with("book_spread.tscn"):
			var desk_pencil: Node = instance.get_node_or_null("DeskPencil")
			var desk_compass: Node = instance.get_node_or_null("DeskCompass")
			assert_not_null(desk_pencil, "BookSpread must contain DeskPencil")
			assert_not_null(desk_compass, "BookSpread must contain DeskCompass")
			for decor_prop: Node in [desk_pencil, desk_compass]:
				if decor_prop != null:
					var d_meshes: Array[MeshInstance3D] = []
					var d_cols: Array[CollisionShape3D] = []
					var d_rbs: Array[RigidBody3D] = []
					_collect_nodes(decor_prop, d_meshes, d_cols, d_rbs)
					assert_gt(float(d_meshes.size()), 0.0, "%s must have MeshInstance3D children" % decor_prop.name)
					assert_eq(d_cols.size(), 0, "%s must have no CollisionShape3D" % decor_prop.name)
					assert_eq(d_rbs.size(), 0, "%s must have no RigidBody3D" % decor_prop.name)
			for mesh_node: MeshInstance3D in meshes:
				var m: Material = _get_effective_material(mesh_node)
				assert_true(m is StandardMaterial3D and (m as StandardMaterial3D).albedo_texture != null, "BookSpread mesh %s must have textured StandardMaterial3D" % mesh_node.name)

		if prefab_path.ends_with("thermal_vent.tscn"):
			assert_true(instance is Area3D, "ThermalVent root should be Area3D")
			if instance is Area3D:
				assert_eq((instance as Area3D).collision_layer, 32, "ThermalVent layer should be 32")
				assert_eq((instance as Area3D).collision_mask, 6, "ThermalVent mask should be 6")
			assert_true(instance.get_node_or_null("StreamMesh") is MeshInstance3D, "ThermalVent must contain StreamMesh MeshInstance3D")
			var vent_base: Node = instance.get_node_or_null("VentBase")
			assert_not_null(vent_base, "ThermalVent must contain VentBase")
			if vent_base != null:
				var vb_meshes: Array[MeshInstance3D] = []
				var vb_cols: Array[CollisionShape3D] = []
				var vb_rbs: Array[RigidBody3D] = []
				_collect_nodes(vent_base, vb_meshes, vb_cols, vb_rbs)
				assert_gt(float(vb_meshes.size()), 0.0, "VentBase must contain decorative meshes")
				assert_eq(vb_cols.size(), 0, "VentBase must not have collisions")
			for mesh_node: MeshInstance3D in meshes:
				var m: Material = _get_effective_material(mesh_node)
				assert_true(m is StandardMaterial3D and (m as StandardMaterial3D).albedo_texture != null, "ThermalVent mesh %s must have textured StandardMaterial3D" % mesh_node.name)

		if prefab_path.ends_with("timed_gate.tscn"):
			assert_true(instance is Node3D, "TimedGate root should be Node3D")
			var clock_housing: Node = instance.get_node_or_null("ClockHousing")
			assert_true(clock_housing is StaticBody3D, "TimedGate must contain ClockHousing StaticBody3D")
			if clock_housing is StaticBody3D:
				assert_eq((clock_housing as StaticBody3D).collision_layer, 1, "ClockHousing layer should be 1")
				assert_eq((clock_housing as StaticBody3D).collision_mask, 0, "ClockHousing mask should be 0")
				assert_true(clock_housing.get_node_or_null("ClockFace") is MeshInstance3D, "ClockHousing must contain ClockFace MeshInstance3D")
				assert_true(clock_housing.get_node_or_null("CollisionShape3D") is CollisionShape3D, "ClockHousing must contain CollisionShape3D")
			assert_true(instance.get_node_or_null("ClockHand") is MeshInstance3D, "TimedGate must contain ClockHand MeshInstance3D")
			assert_true(instance.get_node_or_null("StatusLamp") is MeshInstance3D, "TimedGate must contain StatusLamp MeshInstance3D")
			var gate_door: Node = instance.get_node_or_null("GateDoor")
			assert_true(gate_door is StaticBody3D, "TimedGate must contain GateDoor StaticBody3D")
			if gate_door is StaticBody3D:
				assert_eq((gate_door as StaticBody3D).collision_layer, 1, "GateDoor layer should be 1")
				assert_eq((gate_door as StaticBody3D).collision_mask, 0, "GateDoor mask should be 0")
				assert_true(gate_door.get_node_or_null("DoorMesh") is MeshInstance3D, "GateDoor must contain DoorMesh MeshInstance3D")
				assert_true(gate_door.get_node_or_null("DoorTrimTop") is MeshInstance3D, "GateDoor must contain DoorTrimTop MeshInstance3D")
				assert_true(gate_door.get_node_or_null("DoorTrimBottom") is MeshInstance3D, "GateDoor must contain DoorTrimBottom MeshInstance3D")
				assert_true(gate_door.get_node_or_null("CollisionShape3D") is CollisionShape3D, "GateDoor must contain CollisionShape3D")
			for mesh_node: MeshInstance3D in meshes:
				var m: Material = _get_effective_material(mesh_node)
				assert_true(m is StandardMaterial3D and (m as StandardMaterial3D).albedo_texture != null, "TimedGate mesh %s must have textured StandardMaterial3D" % mesh_node.name)

		if prefab_path.ends_with("ghost_ball.tscn"):
			assert_true(instance is RigidBody3D, "GhostBall root should be RigidBody3D")
			if instance is RigidBody3D:
				var ghost_rb: RigidBody3D = instance as RigidBody3D
				assert_true(ghost_rb.freeze, "GhostBall must have freeze = true")
				assert_eq(ghost_rb.freeze_mode, RigidBody3D.FREEZE_MODE_KINEMATIC, "GhostBall freeze_mode should be FREEZE_MODE_KINEMATIC")
				assert_eq(ghost_rb.collision_layer, 4, "GhostBall collision_layer should be 4")
				assert_eq(ghost_rb.collision_mask, 13, "GhostBall collision_mask should be 13")
				assert_approx(ghost_rb.gravity_scale, 0.0, 0.001, "GhostBall gravity_scale should be 0.0")
				assert_approx(ghost_rb.mass, 1.0, 0.01, "GhostBall mass should be 1.0")
			var col_node: Node = instance.get_node_or_null("CollisionShape3D")
			assert_true(col_node is CollisionShape3D, "GhostBall must contain CollisionShape3D")
			if col_node is CollisionShape3D and (col_node as CollisionShape3D).shape is SphereShape3D:
				assert_approx(((col_node as CollisionShape3D).shape as SphereShape3D).radius, 0.45, 0.01, "GhostBall SphereShape3D radius should be 0.45")
			else:
				assert_true(false, "GhostBall CollisionShape3D must use SphereShape3D")
			assert_true(instance.get_node_or_null("GhostSphereMesh") is MeshInstance3D, "GhostBall must contain GhostSphereMesh MeshInstance3D")
			assert_true(instance.get_node_or_null("SketchRingMesh") is MeshInstance3D, "GhostBall must contain SketchRingMesh MeshInstance3D")
			for mesh_node: MeshInstance3D in meshes:
				var m: Material = _get_effective_material(mesh_node)
				assert_true(m is StandardMaterial3D and (m as StandardMaterial3D).albedo_texture != null, "GhostBall mesh %s must have textured StandardMaterial3D" % mesh_node.name)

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
