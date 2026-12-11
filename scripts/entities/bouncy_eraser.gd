class_name BouncyEraser
extends StaticBody3D

## Spring-mounted rubber eraser pad that rebounds falling dynamic bodies based on PhysicsLaws.elasticity.

signal bounced(strength: float, pos: Vector3)

const BOUNCE_COOLDOWN_MS: int = 120

@export var base_bounce_speed: float = 2.5
@export var max_bounce_speed: float = 20.0
@export var min_trigger_upward_speed: float = 1.5

var _last_bounce_by_id: Dictionary = {}
var _pad_tween: Tween = null
var _pad_rest_pos: Vector3 = Vector3.ZERO

@onready var _bounce_area: Area3D = get_node_or_null("BounceArea") as Area3D
@onready var _eraser_pad: MeshInstance3D = get_node_or_null("EraserPad") as MeshInstance3D


func _ready() -> void:
	if _eraser_pad != null:
		_pad_rest_pos = _eraser_pad.position
	if _bounce_area != null and not _bounce_area.body_entered.is_connected(_on_bounce_area_body_entered):
		_bounce_area.body_entered.connect(_on_bounce_area_body_entered)


## Computes and applies a rubber-pad bounce for the given RigidBody3D, returning the upward Y speed or -1.0 if skipped.
func trigger_bounce(rb: RigidBody3D, incoming_vy: float = INF) -> float:
	if rb == null:
		return -1.0

	var prev_vy: float = incoming_vy if is_finite(incoming_vy) else rb.linear_velocity.y
	if not is_finite(incoming_vy):
		var raw_prev: Variant = rb.get("previous_linear_velocity")
		if raw_prev is Vector3:
			prev_vy = (raw_prev as Vector3).y

	if rb.linear_velocity.y > min_trigger_upward_speed and prev_vy > min_trigger_upward_speed:
		return -1.0

	var id: int = rb.get_instance_id()
	var now_ms: int = Time.get_ticks_msec()
	if _last_bounce_by_id.has(id) and (now_ms - int(_last_bounce_by_id[id])) < BOUNCE_COOLDOWN_MS:
		return -1.0
	_last_bounce_by_id[id] = now_ms

	var impact_down_speed: float = maxf(
		absf(minf(0.0, rb.linear_velocity.y)),
		absf(minf(0.0, prev_vy))
	)
	var e: float = PhysicsLaws.elasticity
	var bounce_vy: float = clampf(
		base_bounce_speed + e * 11.5 + impact_down_speed * (0.25 + e * 0.75),
		base_bounce_speed,
		max_bounce_speed
	)

	var next_vel: Vector3 = Vector3(rb.linear_velocity.x, maxf(rb.linear_velocity.y, bounce_vy), 0.0)
	rb.linear_velocity = PhysicsLaws.clamp_linear_velocity(next_vel)
	rb.sleeping = false

	_animate_pad_squash()
	bounced.emit(bounce_vy, rb.global_position)
	return bounce_vy


func _on_bounce_area_body_entered(body: Node3D) -> void:
	if body is RigidBody3D:
		trigger_bounce(body as RigidBody3D)


func _animate_pad_squash() -> void:
	if _eraser_pad == null or not is_inside_tree():
		return
	if _pad_tween != null and _pad_tween.is_valid():
		_pad_tween.kill()
	_eraser_pad.scale = Vector3(1.1, 0.72, 1.05)
	_eraser_pad.position = _pad_rest_pos + Vector3(0.0, -0.06, 0.0)
	_pad_tween = create_tween().set_parallel(true)
	_pad_tween.tween_property(_eraser_pad, "scale", Vector3.ONE, 0.18).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	_pad_tween.tween_property(_eraser_pad, "position", _pad_rest_pos, 0.18).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
