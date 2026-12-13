class_name ShaderWarmup
extends CanvasLayer

## Browsers compile shaders synchronously the first time a material is drawn, which froze the game
## for seconds when a chapter opened. This shows a progress screen and reveals the chapter's
## meshes one material per frame, so the same work happens in short, visible steps.

signal finished()

const PAPER: Color = Color("f4ead2")
const INK: Color = Color("5a1d14")

var _bar: ProgressBar = null


func run(chapter: Node3D, caption: String) -> void:
	layer = 90
	_build_screen(caption)
	var groups: Array = _group_by_material(chapter)
	for group: Array in groups:
		for node: GeometryInstance3D in group:
			node.visible = false
	chapter.set_process(false)
	for i: int in range(2):
		await get_tree().process_frame

	for i: int in range(groups.size()):
		if not is_instance_valid(chapter):
			break
		for node: Variant in groups[i]:
			if is_instance_valid(node):
				(node as GeometryInstance3D).visible = true
		_bar.value = 100.0 * float(i + 1) / float(groups.size())
		await get_tree().process_frame

	if is_instance_valid(chapter):
		chapter.set_process(true)
	finished.emit()
	queue_free()


## Visible meshes of the chapter, split into lists that share one material.
func _group_by_material(chapter: Node3D) -> Array:
	var groups: Dictionary = {}
	for node: Node in chapter.find_children("*", "GeometryInstance3D", true, false):
		var geometry: GeometryInstance3D = node as GeometryInstance3D
		if not geometry.visible:
			continue
		var key: int = _material_key(geometry)
		if not groups.has(key):
			groups[key] = []
		(groups[key] as Array).append(geometry)
	return groups.values()


func _material_key(geometry: GeometryInstance3D) -> int:
	var material: Material = geometry.material_override
	var mesh_instance: MeshInstance3D = geometry as MeshInstance3D
	if material == null and mesh_instance != null and mesh_instance.mesh != null:
		material = mesh_instance.get_active_material(0)
	return material.get_instance_id() if material != null else geometry.get_instance_id()


func _build_screen(caption: String) -> void:
	var background := ColorRect.new()
	background.color = PAPER
	add_child(background)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var center := CenterContainer.new()
	background.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 16)
	center.add_child(column)

	var label := Label.new()
	label.text = caption
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_color_override("font_color", INK)
	label.add_theme_font_size_override("font_size", 26)
	column.add_child(label)

	_bar = ProgressBar.new()
	_bar.custom_minimum_size = Vector2(360.0, 18.0)
	_bar.show_percentage = false
	column.add_child(_bar)
