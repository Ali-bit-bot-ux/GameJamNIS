class_name StarRow
extends Control

## Three drawn rating stars. The Web export font has no star glyphs, so they are polygons.

const STAR_COUNT: int = 3
const RADIUS: float = 17.0
const SPACING: float = 44.0
const FILLED: Color = Color("e0a021")
const EMPTY: Color = Color("cdbd9b")
const OUTLINE: Color = Color("6b4a12")

var stars: int = 0


func set_stars(value: int) -> void:
	stars = clampi(value, 0, STAR_COUNT)
	queue_redraw()


func _draw() -> void:
	var first_x: float = size.x * 0.5 - SPACING * float(STAR_COUNT - 1) * 0.5
	for i: int in range(STAR_COUNT):
		var points: PackedVector2Array = _star_points(Vector2(first_x + SPACING * float(i), size.y * 0.5))
		draw_colored_polygon(points, FILLED if i < stars else EMPTY)
		points.append(points[0])
		draw_polyline(points, OUTLINE, 2.0, true)


func _star_points(center: Vector2) -> PackedVector2Array:
	var points := PackedVector2Array()
	for k: int in range(10):
		var radius: float = RADIUS if k % 2 == 0 else RADIUS * 0.44
		var angle: float = -PI * 0.5 + float(k) * PI / 5.0
		points.append(center + Vector2(cos(angle), sin(angle)) * radius)
	return points
