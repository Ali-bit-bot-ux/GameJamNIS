class_name GoalFlag
extends Area3D

## Chapter goal pennant that triggers completion once when HeroBall enters.

signal goal_reached()

@export var reached: bool = false

var _goal_tween: Tween = null

@onready var _flag_banner: MeshInstance3D = get_node_or_null("FlagBanner") as MeshInstance3D
@onready var _glow_ring: MeshInstance3D = get_node_or_null("GlowRing") as MeshInstance3D


func _ready() -> void:
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node3D) -> void:
	if reached:
		return
	if not (body is HeroBall or body.is_in_group("hero")):
		return

	reached = true
	_animate_goal_reached()
	goal_reached.emit()


func _animate_goal_reached() -> void:
	if not is_inside_tree():
		return
	if _goal_tween != null and _goal_tween.is_valid():
		_goal_tween.kill()
	_goal_tween = create_tween().set_parallel(true)
	if _flag_banner != null:
		var base_y: float = _flag_banner.position.y
		_goal_tween.tween_property(_flag_banner, "position:y", base_y + 0.2, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if _glow_ring != null:
		_goal_tween.tween_property(_glow_ring, "scale", Vector3(1.35, 1.35, 1.35), 0.3).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
