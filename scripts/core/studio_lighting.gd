class_name StudioLighting
extends RefCounted

## Applies studio 3-point lighting, soft shadows, Filmic tone mapping, subtle glow,
## and floating desk dust motes to chapter and menu 3D dioramas.


static func apply_to_scene(root: Node3D, _is_menu: bool = false) -> void:
	if root == null or not is_instance_valid(root):
		return

	var desk_lamp: DirectionalLight3D = root.get_node_or_null("DeskLamp") as DirectionalLight3D
	if desk_lamp != null:
		desk_lamp.light_color = Color(1.0, 0.945, 0.835, 1.0)
		desk_lamp.light_energy = 1.02
		desk_lamp.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
		desk_lamp.directional_shadow_max_distance = 42.0
		desk_lamp.shadow_bias = 0.045
		desk_lamp.shadow_normal_bias = 1.85
		desk_lamp.shadow_blur = 1.65

	if root.get_node_or_null("StudioFillLight") == null:
		var fill := DirectionalLight3D.new()
		fill.name = "StudioFillLight"
		fill.shadow_enabled = false
		fill.rotation_degrees = Vector3(-28.0, 145.0, 0.0)
		fill.light_color = Color(0.72, 0.85, 1.0, 1.0)
		fill.light_energy = 0.34
		root.add_child(fill)

	if root.get_node_or_null("StudioRimLight") == null:
		var rim := DirectionalLight3D.new()
		rim.name = "StudioRimLight"
		rim.shadow_enabled = false
		rim.rotation_degrees = Vector3(-16.0, -152.0, 0.0)
		rim.light_color = Color(1.0, 0.86, 0.60, 1.0)
		rim.light_energy = 0.28
		root.add_child(rim)

	var world_env: WorldEnvironment = root.get_node_or_null("WorldEnvironment") as WorldEnvironment
	if world_env != null:
		var env: Environment = world_env.environment.duplicate() as Environment if world_env.environment != null else Environment.new()
		env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
		env.tonemap_exposure = 1.03
		env.tonemap_white = 4.0
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color = Color(0.76, 0.81, 0.90, 1.0)
		env.ambient_light_energy = 0.36
		# Glow is a full-screen pass: too costly for the single-threaded Web build.
		env.glow_enabled = not OS.has_feature("web")
		env.glow_intensity = 0.30
		env.glow_strength = 0.72
		env.glow_bloom = 0.08
		env.glow_hdr_threshold = 0.95
		env.adjustment_enabled = true
		env.adjustment_contrast = 1.05
		env.adjustment_saturation = 1.06
		world_env.environment = env

	if DisplayServer.get_name() != "headless" and root.get_node_or_null("DeskDustMotes") == null:
		var motes := CPUParticles3D.new()
		motes.name = "DeskDustMotes"
		motes.position = Vector3(0.0, 5.5, 2.2)
		motes.amount = 24
		motes.lifetime = 7.0
		motes.preprocess = 3.0
		motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		motes.emission_box_extents = Vector3(14.0, 5.0, 2.5)
		motes.direction = Vector3(0.25, 1.0, 0.0)
		motes.spread = 35.0
		motes.gravity = Vector3(0.08, 0.06, 0.0)
		motes.initial_velocity_min = 0.08
		motes.initial_velocity_max = 0.22

		var sphere := SphereMesh.new()
		sphere.radius = 0.032
		sphere.height = 0.064
		sphere.radial_segments = 6
		sphere.rings = 4
		var mote_mat := StandardMaterial3D.new()
		mote_mat.albedo_color = Color(1.0, 0.93, 0.75, 0.42)
		mote_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mote_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		sphere.material = mote_mat
		motes.mesh = sphere
		root.add_child(motes)

