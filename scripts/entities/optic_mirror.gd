class_name OpticMirror
extends StaticBody3D

## 2.5D rotatable optic mirror whose reflective head tracks PhysicsLaws.mirror_angle.

@export var base_angle_deg: float = 0.0:
	set(value):
		base_angle_deg = value
		_update_mirror_angle()

@export var angle_multiplier: float = 1.0:
	set(value):
		angle_multiplier = value
		_update_mirror_angle()

@export var controlled_by_law: bool = true:
	set(value):
		controlled_by_law = value
		_update_mirror_angle()

@onready var _mirror_head: Node3D = get_node_or_null("MirrorHead") as Node3D
@onready var _mirror_collider: StaticBody3D = get_node_or_null("MirrorHead/MirrorCollider") as StaticBody3D


func _ready() -> void:
	if _mirror_collider != null:
		_mirror_collider.add_to_group("optic_mirror")
		_mirror_collider.set_meta("optic_mirror", self)
	if not PhysicsLaws.laws_changed.is_connected(_on_laws_changed):
		PhysicsLaws.laws_changed.connect(_on_laws_changed)
	_update_mirror_angle()


func _exit_tree() -> void:
	if PhysicsLaws.laws_changed.is_connected(_on_laws_changed):
		PhysicsLaws.laws_changed.disconnect(_on_laws_changed)


## Returns the normalized 2D world-space reflecting normal (local +Y of MirrorHead in XY plane).
func get_mirror_normal_2d() -> Vector2:
	var basis_y: Vector3 = _mirror_head.global_transform.basis.y if _mirror_head != null else global_transform.basis.y
	var normal_2d := Vector2(basis_y.x, basis_y.y)
	if normal_2d.length_squared() < 0.000001:
		return Vector2.UP
	return normal_2d.normalized()


func _on_laws_changed() -> void:
	_update_mirror_angle()


func _update_mirror_angle() -> void:
	if _mirror_head == null:
		return
	var law_offset: float = PhysicsLaws.mirror_angle * angle_multiplier if controlled_by_law else 0.0
	_mirror_head.rotation.z = deg_to_rad(base_angle_deg + law_offset)
