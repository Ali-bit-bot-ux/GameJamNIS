class_name CheckpointPin
extends Area3D

## Textbook pin checkpoint that activates once on HeroBall entry and updates its respawn location.

signal checkpoint_reached(pos: Vector3)

@export var activated: bool = false
@export var respawn_offset: Vector3 = Vector3(0.0, 0.8, 0.0)

var _pin_tween: Tween = null
var _head_material: StandardMaterial3D = null

@onready var _pin_head: MeshInstance3D = get_node_or_null("PinHead") as MeshInstance3D


func _ready() -> void:
	if _pin_head != null:
		var mat: Material = _pin_head.get_surface_override_material(0)
		if mat is StandardMaterial3D:
			_head_material = (mat as StandardMaterial3D).duplicate() as StandardMaterial3D
			_pin_head.set_surface_override_material(0, _head_material)
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node3D) -> void:
	if activated:
		return
	if not (body is HeroBall or body.is_in_group("hero")):
		return

	activated = true
	var respawn_pos: Vector3 = Vector3(global_position.x, global_position.y, 0.0) + respawn_offset
	if body.has_method("set_checkpoint"):
		body.call("set_checkpoint", respawn_pos)
	_animate_activation()
	checkpoint_reached.emit(respawn_pos)


func _animate_activation() -> void:
	if _head_material != null:
		_head_material.albedo_color = Color(0.25, 0.85, 0.45, 1.0)
		_head_material.emission_enabled = true
		_head_material.emission = Color(0.25, 0.85, 0.45, 1.0)
		_head_material.emission_energy_multiplier = 0.7

	if _pin_head == null or not is_inside_tree():
		return
	if _pin_tween != null and _pin_tween.is_valid():
		_pin_tween.kill()
	var start_y: float = _pin_head.position.y
	_pin_tween = create_tween()
	_pin_tween.tween_property(_pin_head, "position:y", start_y + 0.16, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_pin_tween.tween_property(_pin_head, "position:y", start_y, 0.18).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
