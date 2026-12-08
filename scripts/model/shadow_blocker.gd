extends Resource

const MAX_VERTICES := 32
const MAX_TOTAL_VERTICES := 32
const MAX_COORDINATE := 32768.0
const MAX_SOFTNESS := 24.0

var vertices := PackedVector2Array()
var source_layer_id := -1
var visible := true
var opacity := 1.0
var tint := Color.BLACK
var softness := 0.0

func set_outline(points: PackedVector2Array) -> bool:
	if not valid_outline(points):
		return false
	vertices = points.duplicate()
	emit_changed()
	return true

func update_vertex(index: int, point: Vector2) -> bool:
	if index < 0 or index >= vertices.size():
		return false
	var next := vertices.duplicate()
	next[index] = point
	return set_outline(next)

func insert_vertex(after: int, point: Vector2) -> bool:
	if after < 0 or after >= vertices.size() or vertices.size() >= MAX_VERTICES:
		return false
	var next := vertices.duplicate()
	next.insert(after + 1, point)
	return set_outline(next)

func remove_vertex(index: int) -> bool:
	if index < 0 or index >= vertices.size() or vertices.size() <= 3:
		return false
	var next := vertices.duplicate()
	next.remove_at(index)
	return set_outline(next)

func translate(delta: Vector2) -> bool:
	var next := vertices.duplicate()
	for index in range(next.size()):
		next[index] += delta
	return set_outline(next)

func copy() -> Resource:
	var result: Resource = get_script().new()
	result.vertices = vertices.duplicate()
	result.source_layer_id = source_layer_id
	result.visible = visible
	result.opacity = opacity
	result.tint = tint
	result.softness = softness
	return result

func to_archive() -> Dictionary:
	var outline := []
	for point in vertices:
		outline.append([point.x, point.y])
	return {"vertices": outline, "source_layer_id": source_layer_id, "visible": visible, "opacity": opacity,
		"tint": [tint.r, tint.g, tint.b], "softness": softness}

func load_archive(value: Variant) -> bool:
	if not value is Dictionary or not value.get("visible") is bool:
		return false
	if not _bounded(value.get("opacity"), 0.0, 1.0) or not _bounded(value.get("softness"), 0.0, MAX_SOFTNESS):
		return false
	var source: Variant = value.get("source_layer_id", -1)
	if not _bounded(source, -1, 2147483647) or source != floorf(source) or source == 0:
		return false
	var rgb: Variant = value.get("tint")
	if not rgb is Array or rgb.size() != 3:
		return false
	for channel in rgb:
		if not _bounded(channel, 0.0, 1.0):
			return false
	var outline: Variant = value.get("vertices")
	if not outline is Array or outline.size() < 3 or outline.size() > MAX_VERTICES:
		return false
	var points := PackedVector2Array()
	for point in outline:
		if not point is Array or point.size() != 2:
			return false
		if not _bounded(point[0], -MAX_COORDINATE, MAX_COORDINATE) or not _bounded(point[1], -MAX_COORDINATE, MAX_COORDINATE):
			return false
		points.append(Vector2(point[0], point[1]))
	if not valid_outline(points):
		return false
	vertices = points
	source_layer_id = int(source)
	visible = value.visible
	opacity = value.opacity
	tint = Color(rgb[0], rgb[1], rgb[2])
	softness = value.softness
	return true

static func _bounded(value: Variant, low: float, high: float) -> bool:
	return (value is float or value is int) and is_finite(value) and value >= low and value <= high

static func alpha_outlines(layer: Resource, dimensions: Vector2i, threshold: float, epsilon: float) -> Array[PackedVector2Array]:
	var empty: Array[PackedVector2Array] = []
	if not layer.visible or layer.opacity <= 0.0 or not _bounded(threshold, 0.0, 1.0) or not _bounded(epsilon, 0.0, 24.0):
		return empty
	const TILE_SIZE := 64
	var keys: Dictionary = {}
	for plane in [layer.paint_tiles, layer.tiles]:
		for key in plane:
			keys[key] = true
	var bounds := Rect2i()
	var page := Rect2i(Vector2i.ZERO, dimensions)
	for key in keys:
		var tile := Rect2i(key * TILE_SIZE, Vector2i.ONE * TILE_SIZE).intersection(page)
		if tile.has_area():
			bounds = bounds.merge(tile) if bounds.has_area() else tile
	if not bounds.has_area():
		return empty
	var alpha := BitMap.new()
	alpha.create(bounds.size)
	for key in keys:
		var paint: Image = layer.paint_tiles.get(key)
		var line: Image = layer.tiles.get(key)
		var origin: Vector2i = key * TILE_SIZE
		var region := Rect2i(origin, Vector2i.ONE * TILE_SIZE).intersection(page)
		for y in range(region.position.y, region.end.y):
			for x in range(region.position.x, region.end.x):
				var point := Vector2i(x, y)
				var local := point - origin
				var painted := paint.get_pixelv(local).a if paint != null else 0.0
				var drawn := line.get_pixelv(local).a if line != null else 0.0
				if (drawn + painted * (1.0 - drawn)) * layer.opacity > threshold:
					alpha.set_bitv(point - bounds.position, true)
	var polygons := alpha.opaque_to_polygons(Rect2i(Vector2i.ZERO, bounds.size), epsilon)
	for index in range(polygons.size()):
		var points := polygons[index]
		for vertex in range(points.size()):
			points[vertex] += Vector2(bounds.position)
		polygons[index] = points
	return polygons

static func valid_outline(points: PackedVector2Array) -> bool:
	if points.size() < 3 or points.size() > MAX_VERTICES:
		return false
	for index in range(points.size()):
		var point := points[index]
		if not point.is_finite() or maxf(absf(point.x), absf(point.y)) > MAX_COORDINATE:
			return false
		if point.distance_squared_to(points[(index + 1) % points.size()]) < 0.0001:
			return false
	for index in range(points.size()):
		for other in range(index + 2, points.size()):
			if index == 0 and other == points.size() - 1:
				continue
			if Geometry2D.segment_intersects_segment(points[index], points[(index + 1) % points.size()],
					points[other], points[(other + 1) % points.size()]) != null:
				return false
	# Triangulation rejects collapsed outlines and supports concave silhouettes.
	return not Geometry2D.triangulate_polygon(points).is_empty()
