extends RefCounted

# Allow a small hand-drawn gap without closing visibly open contours.
const GAP := 2.0

static func radius(pressure: float, diameter: float) -> float:
	return maxf(0.5, diameter * pressure * pressure / 2.0)

static func extract(raw: PackedVector2Array, pressures: PackedFloat32Array, diameter: float) -> Array[PackedVector2Array]:
	var loops: Array[PackedVector2Array] = []
	if raw.size() < 3:
		return loops
	var indices := simplify(raw, pressures, diameter)
	var points := PackedVector2Array()
	var force := PackedFloat32Array()
	var bounds: Array[Rect2] = []
	var lengths := PackedFloat64Array([0.0])
	for index in indices:
		points.append(raw[index])
		force.append(pressures[index])
	for i in range(points.size() - 1):
		bounds.append(Rect2(points[i], Vector2.ZERO).expand(points[i + 1]).grow(maxf(radius(force[i], diameter), radius(force[i + 1], diameter)) + GAP))
		lengths.append(lengths[-1] + points[i].distance_to(points[i + 1]))
	var first_segment := 0
	for end in range(2, points.size() - 1):
		for start in range(first_segment, end - 1):
			if not bounds[start].intersects(bounds[end], true):
				continue
			var pair := closest(points[start], points[start + 1], points[end], points[end + 1])
			var a := pair[0]
			var b := pair[1]
			var t := clampf(points[start].distance_to(a) / maxf(0.001, points[start].distance_to(points[start + 1])), 0, 1)
			var u := clampf(points[end].distance_to(b) / maxf(0.001, points[end].distance_to(points[end + 1])), 0, 1)
			var reach := radius(lerpf(force[start], force[start + 1], t), diameter) + radius(lerpf(force[end], force[end + 1], u), diameter) + GAP
			if a.distance_to(b) > reach:
				continue
			var travel := points[start + 1].distance_to(a) + lengths[end] - lengths[start + 1] + points[end].distance_to(b)
			if travel < maxf(12.0, reach * 3.0):
				continue # Adjacent brush footprints on an ordinary bend are not a loop.
			var polygon := PackedVector2Array([a])
			for i in range(start + 1, end + 1):
				polygon.append(points[i])
			polygon.append(b)
			var area := 0.0
			for i in range(polygon.size()):
				area += polygon[i].cross(polygon[(i + 1) % polygon.size()])
			if absf(area) < 18.0:
				continue
			loops.append(polygon)
			# Preserve a closed loop even if the pen then continues into a tail.
			first_segment = end
			break
	return loops

static func closest(a: Vector2, b: Vector2, c: Vector2, d: Vector2) -> PackedVector2Array:
	var ab := b - a
	var cd := d - c
	var cross := ab.cross(cd)
	if absf(cross) > 0.000001:
		var t := (c - a).cross(cd) / cross
		var u := (c - a).cross(ab) / cross
		if t >= 0 and t <= 1 and u >= 0 and u <= 1:
			var hit := a + ab * t
			return PackedVector2Array([hit, hit])
	var candidates := [
		PackedVector2Array([a, Geometry2D.get_closest_point_to_segment(a, c, d)]),
		PackedVector2Array([b, Geometry2D.get_closest_point_to_segment(b, c, d)]),
		PackedVector2Array([Geometry2D.get_closest_point_to_segment(c, a, b), c]),
		PackedVector2Array([Geometry2D.get_closest_point_to_segment(d, a, b), d])]
	var best: PackedVector2Array = candidates[0]
	for candidate in candidates:
		if candidate[0].distance_squared_to(candidate[1]) < best[0].distance_squared_to(best[1]):
			best = candidate
	return best

# Douglas-Peucker retains shape and pressure changes while reducing redundant
# tablet samples before segment comparisons and polygon rasterization.
static func simplify(points: PackedVector2Array, pressures: PackedFloat32Array, diameter: float) -> Array[int]:
	var keep: Dictionary = {0: true}
	keep[points.size() - 1] = true
	var pending := [Vector2i(0, points.size() - 1)]
	while not pending.is_empty():
		var span: Vector2i = pending.pop_back()
		var best := 1.0
		var split := -1
		var delta := points[span.y] - points[span.x]
		for i in range(span.x + 1, span.y):
			var t := clampf((points[i] - points[span.x]).dot(delta) / maxf(0.000001, delta.length_squared()), 0, 1)
			var error := points[i].distance_to(points[span.x] + delta * t) / 0.5
			var expected := lerpf(pressures[span.x], pressures[span.y], t)
			error = maxf(error, absf(radius(pressures[i], diameter) - radius(expected, diameter)) / 0.5)
			if error > best:
				best = error
				split = i
		if split >= 0:
			keep[split] = true
			pending.append(Vector2i(span.x, split))
			pending.append(Vector2i(split, span.y))
	var result: Array[int] = []
	for i in keep: result.append(i)
	result.sort()
	return result
