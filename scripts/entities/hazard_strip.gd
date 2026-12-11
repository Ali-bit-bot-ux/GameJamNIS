class_name HazardStrip
extends Area3D

## Textbook red-ink hazard strip that respawns HeroBall at its last checkpoint on entry.

signal hazard_touched(pos: Vector3)

var _bar_material: StandardMaterial3D = null
var _pulse_time: float = 0.0

@onready var _hazard_bar: MeshInstance3D = get_node_or_null("HazardBar") as MeshInstance3D


func _ready() -> void:
	collision_layer = 32
	collision_mask = 2
	if _hazard_bar != null:
		var mat: Material = _hazard_bar.get_surface_override_material(0)
		if mat is StandardMaterial3D:
			_bar_material = (mat as StandardMaterial3D).duplicate() as StandardMaterial3D
			_bar_material.emission_enabled = true
			_bar_material.emission = Color(0.95, 0.16, 0.14, 1.0)
			_bar_material.emission_energy_multiplier = 0.35
			_hazard_bar.set_surface_override_material(0, _bar_material)
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	if _bar_material != null:
		_pulse_time += delta * 3.5
		_bar_material.emission_energy_multiplier = 0.28 + 0.16 * (0.5 + 0.5 * sin(_pulse_time))


func _on_body_entered(body: Node3D) -> void:
	if body is HeroBall:
		var hero := body as HeroBall
		hazard_touched.emit(hero.global_position)
		hero.out_of_bounds_triggered.emit(hero.global_position)
		hero.respawn_at_checkpoint()
