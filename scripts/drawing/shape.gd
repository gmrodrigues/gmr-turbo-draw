extends RefCounted

# Geometric shapes drawn by drag. Geometry is pure; rasterization reuses Stroke
# so color, opacity, clipping, erasing and history behave like freehand strokes.
const Stroke = preload("res://scripts/drawing/stroke.gd")
enum Kind { LINE, RECTANGLE, SQUARE, RHOMBUS, TRIANGLE, CIRCLE, ELLIPSE }
const NAMES := ["Reta", "Retângulo", "Quadrado", "Losango", "Triângulo", "Círculo", "Elipse"]
const KEYS := [KEY_L, KEY_R, KEY_Q, KEY_D, KEY_T, KEY_C, KEY_O]
const KEY_LABELS := ["L", "R", "Q", "D", "T", "C", "O"]

static func closed(kind: int) -> bool:
	return kind != Kind.LINE

static func _direction(value: float) -> float:
	return -1.0 if value < 0 else 1.0

# Proportional option: line snaps to 45°, square box for rhombus and ellipse,
# equilateral triangle. Square and circle are always regular.
# Centered option: the drag start is the center instead of a corner or endpoint.
static func points(kind: int, start: Vector2, end: Vector2, proportional := false, centered := false) -> PackedVector2Array:
	var delta := end - start
	if kind == Kind.LINE:
		if proportional and delta.length() > 0:
			delta = Vector2.from_angle(snappedf(delta.angle(), PI / 4)) * delta.length()
		return PackedVector2Array([start - delta if centered else start, start + delta])
	if proportional or kind == Kind.SQUARE or kind == Kind.CIRCLE:
		var side := maxf(absf(delta.x), absf(delta.y))
		var height := side * sqrt(3.0) / 2.0 if kind == Kind.TRIANGLE else side
		delta = Vector2(side * _direction(delta.x), height * _direction(delta.y))
	var box := Rect2(start - delta.abs(), delta.abs() * 2) if centered else Rect2(start, delta).abs()
	var a := box.position
	var b := box.end
	var middle := box.get_center()
	match kind:
		Kind.RECTANGLE, Kind.SQUARE:
			return PackedVector2Array([a, Vector2(b.x, a.y), b, Vector2(a.x, b.y)])
		Kind.RHOMBUS:
			return PackedVector2Array([Vector2(middle.x, a.y), Vector2(b.x, middle.y), Vector2(middle.x, b.y), Vector2(a.x, middle.y)])
		Kind.TRIANGLE:
			return PackedVector2Array([Vector2(middle.x, a.y), b, Vector2(a.x, b.y)])
	var radius := box.size / 2.0
	var count := clampi(ceili(PI * (radius.x + radius.y) / 2.0), 24, 720)
	var result := PackedVector2Array()
	for i in range(count):
		result.append(middle + Vector2.from_angle(TAU * i / count) * radius)
	return result

static func extent(shape: PackedVector2Array) -> float:
	if shape.is_empty():
		return 0.0
	var bounds := Rect2(shape[0], Vector2.ZERO)
	for point in shape:
		bounds = bounds.expand(point)
	return maxf(bounds.size.x, bounds.size.y)

static func area(shape: PackedVector2Array) -> float:
	var total := 0.0
	for i in range(shape.size()):
		total += shape[i].cross(shape[(i + 1) % shape.size()])
	return absf(total) / 2.0

# Rasterizes one shape as a single history operation. Returns false when the
# drag is too small to define a shape.
static func draw(document: Resource, kind: int, shape: PackedVector2Array, color: Color, size: float, opacity: float, erase: bool, filled: bool, sketch := false, plane := "line") -> bool:
	if shape.size() < 2 or extent(shape) < 1.0 or (not sketch and not document.active_layer().visible):
		return false
	var stroke := Stroke.new(document, shape[0], color, size, opacity, erase, 0, sketch, plane)
	if filled and closed(kind):
		stroke.fill_polygon(shape)
	else:
		stroke.add_point(shape[0], 1.0, true)
		for i in range(1, shape.size()):
			stroke.add_point(shape[i], 1.0)
		if closed(kind):
			stroke.add_point(shape[0], 1.0)
	stroke.finish()
	return true
