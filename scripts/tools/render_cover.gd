extends SceneTree
## Renders the title-screen art from the game's own prefabs and materials.
## Run (needs a window): godot --path . --script res://scripts/tools/render_cover.gd

const OUT_PATH: String = "res://assets/textures/menu_textbook_art.png"
const SIZE := Vector2i(1280, 720)
const PREFABS: String = "res://scenes/prefabs/"
const MATERIALS: String = "res://resources/materials/"

var _stage: Node3D = null
var _parent: Node3D = null


func _initialize() -> void:
	call_deferred("_render")


func _render() -> void:
	var viewport := SubViewport.new()
	viewport.size = SIZE * 2
	viewport.msaa_3d = Viewport.MSAA_4X
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	_stage = Node3D.new()
	viewport.add_child(_stage)
	_build_light_and_camera()
	_parent = _stage
	_build_book()
	_parent = Node3D.new()
	_parent.scale = Vector3.ONE * 1.0
	_parent.position = Vector3(0.0, 0.0, -0.1)
	_stage.add_child(_parent)
	_build_left_page()
	_build_right_page()
	for i: int in range(20):
		await process_frame
	# The pen drops its stealable "minus" slip next to itself: not wanted on the cover.
	for token: Node in root.find_children("StealableMinus_*", "Node3D", true, false):
		(token as Node3D).visible = false
	for i: int in range(3):
		await process_frame
	await RenderingServer.frame_post_draw
	var image: Image = viewport.get_texture().get_image()
	image.resize(SIZE.x, SIZE.y, Image.INTERPOLATE_LANCZOS)
	image.save_png(OUT_PATH)
	print("saved ", OUT_PATH)
	quit()


func _build_light_and_camera() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("6b4c33")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.92, 0.87, 0.80)
	env.ambient_light_energy = 0.48
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 4.0
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.08
	var world := WorldEnvironment.new()
	world.environment = env
	_stage.add_child(world)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52.0, -34.0, 0.0)
	sun.light_color = Color(1.0, 0.94, 0.82)
	sun.light_energy = 0.82
	sun.shadow_enabled = true
	sun.shadow_blur = 2.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 40.0
	_stage.add_child(sun)

	var camera := Camera3D.new()
	camera.fov = 33.0
	_stage.add_child(camera)
	camera.look_at_from_position(Vector3(0.0, 17.1, 10.1), Vector3(0.0, 0.0, -0.6))
	camera.current = true


func _build_book() -> void:
	var desk: StandardMaterial3D = (_mat("mat_wood_desk") as StandardMaterial3D).duplicate()
	desk.albedo_color = Color(0.42, 0.40, 0.40)
	_box(Vector3(40.0, 0.4, 30.0), Vector3(0.0, -0.85, 0.0), desk)
	_box(Vector3(23.3, 0.3, 14.3), Vector3(0.0, -0.45, -1.2), _flat(Color("24365c")))
	var paper: StandardMaterial3D = _flat(Color("f4dcac"))
	var rule: StandardMaterial3D = _flat(Color("7f9cc0"))
	var margin: StandardMaterial3D = _flat(Color("c9474d"))
	for side: float in [-1.0, 1.0]:
		_box(Vector3(11.3, 0.4, 13.8), Vector3(side * 5.7, -0.2, -1.25), paper)
		for i: int in range(21):
			_box(Vector3(11.1, 0.008, 0.028), Vector3(side * 5.7, 0.003, -7.4 + i * 0.62), rule)
		_box(Vector3(0.045, 0.01, 13.6), Vector3(side * 7.35, 0.006, -1.25), margin)
	_box(Vector3(0.1, 0.012, 13.8), Vector3(0.0, 0.006, -1.25), _flat(Color("b9a67c")))


func _build_left_page() -> void:
	var ruler: Material = _mat("mat_wood_ruler")
	_prefab("destructible_block", Vector3(-6.3, 0.55, 0.4), 1.1, 18.0)
	_prefab("destructible_block", Vector3(-3.0, 0.45, -0.7), 0.9, -12.0)
	_box(Vector3(3.9, 0.14, 1.0), Vector3(-4.65, 1.12, -0.1), ruler, Vector3(0.0, 17.0, -3.0))
	_prefab("hero_ball", Vector3(-4.5, 1.72, -0.08), 1.45, 0.0)
	_prefab("goal_flag", Vector3(-6.4, 1.1, 0.42), 0.75, 0.0)
	for i: int in range(4):
		_prefab("domino_tile", Vector3(-2.7 + i * 0.55, 0.55, 1.5 - i * 0.12), 0.85, 8.0 * i)
	_prefab("bouncy_eraser", Vector3(-5.2, 0.28, 2.15), 0.95, 12.0)
	_prefab("steel_ball", Vector3(-1.6, 0.45, -0.5), 0.9, 0.0)


func _build_right_page() -> void:
	_prefab("magnet_coil", Vector3(1.9, 0.6, -0.6), 0.95, -20.0)
	_prefab("laser_emitter", Vector3(2.4, 0.45, 1.6), 1.15, 0.0)
	_build_mirror(Vector3(6.15, 0.0, 1.6))
	var beam: StandardMaterial3D = _flat(Color("ff1f30"))
	beam.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_box(Vector3(3.2, 0.09, 0.09), Vector3(4.55, 0.62, 1.6), beam)
	_box(Vector3(0.09, 0.09, 1.9), Vector3(6.15, 0.62, 0.65), beam)
	_prefab("destructible_block", Vector3(4.3, 0.45, -0.7), 0.9, 8.0)
	_prefab("destructible_block", Vector3(5.3, 0.45, -0.75), 0.9, -6.0)
	_prefab("destructible_block", Vector3(4.8, 1.35, -0.72), 0.9, 14.0)
	_prefab("goal_flag", Vector3(6.3, 0.0, -1.5), 0.85, 0.0)
	var pen: Node3D = _prefab("teacher_red_pen", Vector3(3.3, 2.0, 0.1), 0.95, 0.0)
	pen.rotation_degrees = Vector3(0.0, 0.0, -28.0)
	for child: Node in pen.get_children():
		if child is Node3D and child.name != &"PenVisual":
			(child as Node3D).visible = false
	_build_popup_arch(Vector3(3.0, 0.0, -2.6))


func _build_mirror(base: Vector3) -> void:
	_box(Vector3(0.9, 0.2, 0.9), base + Vector3(0.0, 0.1, 0.0), _mat("mat_wood_desk"))
	_box(Vector3(1.25, 1.2, 0.1), base + Vector3(0.0, 0.82, 0.0), _mat("mat_brass_hero"), Vector3(0.0, -45.0, 0.0))
	var glass: StandardMaterial3D = _flat(Color("bfeaf5"))
	glass.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_box(Vector3(1.07, 1.02, 0.04), base + Vector3(-0.05, 0.82, 0.05), glass, Vector3(0.0, -45.0, 0.0))


## A folded-paper arch, the pop-up part of the textbook.
func _build_popup_arch(base: Vector3) -> void:
	var card: StandardMaterial3D = _flat(Color("c9955a"))
	for offset_x: float in [-0.75, 0.75]:
		_box(Vector3(0.45, 1.5, 0.18), base + Vector3(offset_x, 0.75, 0.0), card)
		_box(Vector3(0.45, 0.04, 0.6), base + Vector3(offset_x, 0.02, 0.3), card)
	_box(Vector3(1.95, 0.45, 0.18), base + Vector3(0.0, 1.7, 0.0), card)


func _prefab(prefab_name: String, pos: Vector3, scale_factor: float, yaw: float) -> Node3D:
	var node: Node3D = (load(PREFABS + prefab_name + ".tscn") as PackedScene).instantiate()
	node.process_mode = Node.PROCESS_MODE_DISABLED
	if node is RigidBody3D:
		(node as RigidBody3D).freeze = true
	_parent.add_child(node)
	node.position = pos
	node.rotation_degrees = Vector3(0.0, yaw, 0.0)
	node.scale = Vector3.ONE * scale_factor
	return node


func _box(box_size: Vector3, pos: Vector3, material: Material, rotation: Vector3 = Vector3.ZERO) -> void:
	var mesh := BoxMesh.new()
	mesh.size = box_size
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.position = pos
	instance.rotation_degrees = rotation
	_parent.add_child(instance)


func _flat(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.85
	return material


func _mat(material_name: String) -> Material:
	return load(MATERIALS + material_name + ".tres") as Material
