extends RefCounted

const PerfTrace = preload("res://scripts/validation/performance_trace.gd")

const Document = preload("res://scripts/model/drawing_document.gd")
const PaintLoops = preload("res://scripts/drawing/paint_loops.gd")
var document: Resource
var layer: Resource
var frame_id: int
var broad_pressure := false
var sketch := false
var plane := "line"
var softness := 0.0
var smudge_drag := 0.0
var smoothing := false
var target_tiles: Dictionary
var selection: RefCounted
var color: Color
var diameter: float
var base_diameter: float
var original_pressure_mode: int
var opacity: float
var erase: bool
var previous: Vector2
var previous_pressure := 1.0
var pressure_mode := 0 # 0 off, 1 size, 2 opacity
var before: Dictionary = {}
var coverage: Dictionary = {}
var modified: Dictionary = {}
var modified_bounds := Rect2i()
var finishing := false
# Enabled only for freehand gestures; geometric outlines keep their own fill option.
var close_paint_loop := false
var paint_path := PackedVector2Array()
var paint_pressures := PackedFloat32Array()

func _init(target: Resource, point: Vector2, brush_color: Color, brush_size: float, brush_opacity: float, erasing: bool, mode: int, sketch_target := false, plane_target := "line", edge_softness := 0.0, drag := 0.0, smooth_edges := false) -> void:
	document = target
	layer = target.active_layer()
	sketch = sketch_target
	plane = "sketch" if sketch else plane_target
	softness = clampf(edge_softness, 0.0, 1.0)
	smudge_drag = clampf(drag, 0.0, 1.0)
	smoothing = smooth_edges
	target_tiles = layer.plane_tiles(plane)
	frame_id = target.active_frame_id
	selection = target.active_frame().selection
	previous = point
	color = brush_color
	base_diameter = clampf(brush_size, 1, 128)
	original_pressure_mode = mode
	opacity = clampf(brush_opacity, 0, 1) * (1.0 if smoothing or smudge_drag > 0.0 else color.a)
	set_erasing(erasing)

func set_erasing(value: bool) -> void:
	if value:
		close_paint_loop = false
	erase = value
	broad_pressure = (erase or (not smoothing and smudge_drag == 0.0)) and plane != "height" and (plane in ["paint", "shadow"] or erase)
	diameter = base_diameter * (4.0 if broad_pressure else 1.0)
	pressure_mode = 1 if broad_pressure else original_pressure_mode

func add_point(point: Vector2, pressure: float, first := false) -> void:
	if not layer.reference_scene.is_empty() or (not sketch and not layer.visible):
		return
	modified.clear()
	modified_bounds = Rect2i()
	var effective := clampf(pressure, 0.01, 1.0)
	if first:
		previous_pressure = effective
	if close_paint_loop and plane == "paint" and not erase:
		if paint_path.is_empty():
			paint_path.append(previous)
			paint_pressures.append(previous_pressure)
		if point != paint_path[-1] or not is_equal_approx(paint_pressures[-1], effective):
			paint_path.append(point)
			paint_pressures.append(effective)
	var raster_started := PerfTrace.begin()
	var segment := _clip_segment(previous, point)
	var smudging := smudge_drag > 0.0 and not erase
	var travel := point - previous
	if segment.size() == 2 and (not smudging or not travel.is_zero_approx()):
		var start: float = segment[0]
		var end: float = segment[1]
		var start_point := previous.lerp(point, start)
		var end_point := previous.lerp(point, end)
		var minimum_size := diameter
		if pressure_mode == 1:
			minimum_size *= _size_pressure(minf(previous_pressure, effective))
		var spacing := maxf(0.5, minimum_size * (0.1 if smudging else 0.2))
		var length := start_point.distance_to(end_point)
		var steps := maxi(1, ceili(length / spacing))
		var displacement := (end_point - start_point) / steps if smudging else Vector2.ZERO
		for i in range(1 if smudging else 0, steps + 1):
			var fraction := lerpf(start, end, float(i) / steps)
			_stamp(previous.lerp(point, fraction), lerpf(previous_pressure, effective, fraction), displacement)
	PerfTrace.end("rasterization", raster_started)
	previous = point
	previous_pressure = effective
	_emit_damage(modified.keys())

func _clip_segment(from: Vector2, to: Vector2) -> Array:
	var bounds := Rect2(Vector2.ZERO, Vector2(document.dimensions)).grow(diameter / 2.0 + 1)
	var delta := to - from
	var low := 0.0
	var high := 1.0
	var p := [-delta.x, delta.x, -delta.y, delta.y]
	var q := [from.x - bounds.position.x, bounds.end.x - from.x, from.y - bounds.position.y, bounds.end.y - from.y]
	for i in range(4):
		if is_zero_approx(p[i]):
			if q[i] < 0:
				return []
		else:
			var ratio: float = q[i] / p[i]
			if p[i] < 0:
				low = maxf(low, ratio)
			else:
				high = minf(high, ratio)
			if low > high:
				return []
	return [low, high]

func _size_pressure(pressure: float) -> float:
	# Keep light strokes precise; reserve the broad footprint for firm pressure.
	return pressure * pressure if broad_pressure else pressure

func _stamp(center: Vector2, pressure: float, displacement: Vector2) -> void:
	var radius := maxf(0.5, diameter * (_size_pressure(pressure) if pressure_mode == 1 else 1.0) / 2.0)
	var strength := opacity * (pressure if pressure_mode == 2 else 1.0)
	if strength <= 0:
		return
	var minimum := Vector2i((center - Vector2.ONE * (radius + 1)).floor()).max(Vector2i.ZERO)
	var maximum := Vector2i((center + Vector2.ONE * (radius + 1)).ceil()).min(document.dimensions - Vector2i.ONE)
	var bounds := Rect2i(minimum, maximum - minimum + Vector2i.ONE)
	if not bounds.has_area():
		return
	modified_bounds = modified_bounds.merge(bounds) if modified_bounds.has_area() else bounds
	if smudge_drag > 0.0 and not erase:
		if not displacement.is_zero_approx():
			_smudge_stamp(bounds, center, radius, strength * 0.75, displacement)
		return
	var first_tile := minimum / Document.TILE_SIZE
	var last_tile := maximum / Document.TILE_SIZE
	for tile_y in range(first_tile.y, last_tile.y + 1):
		for tile_x in range(first_tile.x, last_tile.x + 1):
			var key := Vector2i(tile_x, tile_y)
			var origin := key * Document.TILE_SIZE
			var region := bounds.intersection(Rect2i(origin, Vector2i.ONE * Document.TILE_SIZE))
			_stamp_tile(key, region, center, radius, strength)

func _stamp_tile(key: Vector2i, region: Rect2i, center: Vector2, radius: float, strength: float) -> void:
	var selection_active: bool = selection.active
	var selection_tile: Image = selection.tiles.get(key) if selection_active else null
	if selection_active and selection_tile == null:
		return
	var origin := key * Document.TILE_SIZE
	var source: Image = before.get(key)
	var mask: Image = coverage.get(key)
	var target: Image = target_tiles.get(key)
	var changed := false
	var filtering := smoothing and not erase
	var page_end := Vector2i(document.dimensions) - Vector2i.ONE
	var outer_radius := radius + 0.5
	var feather := lerpf(1.0, maxf(1.0, outer_radius - radius * 0.2), softness)
	var inner_radius := outer_radius - feather
	var feather_mix := minf(1.0, feather - 1.0)
	for y in range(region.position.y, region.end.y):
		for x in range(region.position.x, region.end.x):
			var distance := (Vector2(x, y) + Vector2.ONE * 0.5).distance_to(center)
			var edge := clampf(outer_radius - distance, 0, 1)
			if feather_mix > 0.0:
				edge = lerpf(edge, 1.0 - smoothstep(inner_radius, outer_radius, distance), feather_mix)
			var alpha := edge * strength
			if alpha <= 0:
				continue
			var local := Vector2i(x, y) - origin
			if selection_tile != null:
				alpha *= selection_tile.get_pixelv(local).r
				if alpha <= 0:
					continue
			if mask != null and alpha <= mask.get_pixelv(local).r:
				continue
			var filtered: Color
			if filtering:
				var original: Image = target if mask == null else source
				var base := Color(0, 0, 0, 0) if original == null else original.get_pixelv(local)
				filtered = _smooth_pixel(Vector2i(x, y), base, alpha, page_end)
				if filtered.to_rgba32() == base.to_rgba32():
					continue
			if mask == null:
				if plane == "height" and erase and target == null:
					return
				_prepare_tile(key)
				source = before[key]
				mask = coverage[key]
				target = target_tiles[key]
			if filtering:
				target.set_pixelv(local, filtered)
			else:
				_blend_pixel(source, target, local, alpha)
			mask.set_pixelv(local, Color(alpha, 0, 0))
			changed = true
	if changed:
		modified[key] = true

func _smooth_pixel(point: Vector2i, base: Color, strength: float, page_end: Vector2i) -> Color:
	# Each pass samples the original pixels, including across tile boundaries.
	var average := Color(0, 0, 0, 0)
	for y in range(-1, 2):
		for x in range(-1, 2):
			var sample := (point + Vector2i(x, y)).clamp(Vector2i.ZERO, page_end)
			var key := sample / Document.TILE_SIZE
			var image: Image = before[key] if before.has(key) else target_tiles.get(key)
			if image != null:
				var weight := (2 if x == 0 else 1) * (2 if y == 0 else 1)
				average += _premultiply(image.get_pixelv(sample % Document.TILE_SIZE)) * weight
	return _unpremultiply(_premultiply(base).lerp(average / 16.0, strength))

func _smudge_stamp(bounds: Rect2i, center: Vector2, radius: float, strength: float, displacement: Vector2) -> void:
	if target_tiles.is_empty():
		return
	var pickup := -displacement * smudge_drag
	var origin := Vector2i(pickup.floor())
	var fraction := pickup - Vector2(origin)
	var positions: Array[Vector2i] = []
	var colors := PackedColorArray()
	var page_end := Vector2i(document.dimensions) - Vector2i.ONE
	var radius_with_edge := radius + 0.5
	for y in range(bounds.position.y, bounds.end.y):
		for x in range(bounds.position.x, bounds.end.x):
			var point := Vector2i(x, y)
			var distance := (Vector2(point) + Vector2(0.5, 0.5)).distance_to(center)
			var amount := strength * (1.0 - smoothstep(radius * 0.25, radius_with_edge, distance))
			if selection.active:
				amount *= selection.coverage(point)
			if amount <= 0.0:
				continue
			var base := _smudge_pixel(point)
			var premultiplied := _premultiply(base)
			var source := _smudge_sample(point + origin, fraction, page_end)
			if source.is_equal_approx(premultiplied):
				continue
			var mixed := premultiplied.lerp(source, amount)
			var result := _unpremultiply(mixed)
			if result.to_rgba32() != base.to_rgba32():
				positions.append(point)
				colors.append(result)
	# Commit together so every pixel in the stamp samples the same state.
	for index in range(positions.size()):
		var point := positions[index]
		var key := point / Document.TILE_SIZE
		if not before.has(key):
			_prepare_tile(key)
		target_tiles[key].set_pixelv(point % Document.TILE_SIZE, colors[index])
		modified[key] = true

func _smudge_sample(origin: Vector2i, fraction: Vector2, page_end: Vector2i) -> Color:
	var upper := _premultiply(_smudge_pixel(origin.clamp(Vector2i.ZERO, page_end)))
	if fraction.x > 0.0:
		upper = upper.lerp(_premultiply(_smudge_pixel((origin + Vector2i.RIGHT).clamp(Vector2i.ZERO, page_end))), fraction.x)
	if fraction.y <= 0.0:
		return upper
	var lower := _premultiply(_smudge_pixel((origin + Vector2i.DOWN).clamp(Vector2i.ZERO, page_end)))
	if fraction.x > 0.0:
		lower = lower.lerp(_premultiply(_smudge_pixel((origin + Vector2i.ONE).clamp(Vector2i.ZERO, page_end))), fraction.x)
	return upper.lerp(lower, fraction.y)

func _smudge_pixel(point: Vector2i) -> Color:
	var image: Image = target_tiles.get(point / Document.TILE_SIZE)
	return Color(0, 0, 0, 0) if image == null else image.get_pixelv(point % Document.TILE_SIZE)

static func _premultiply(value: Color) -> Color:
	return Color(value.r * value.a, value.g * value.a, value.b * value.a, value.a)

static func _unpremultiply(value: Color) -> Color:
	if value.a <= 0.0:
		return Color(0, 0, 0, 0)
	return Color(value.r / value.a, value.g / value.a, value.b / value.a, value.a)

func fill_polygon(points: PackedVector2Array) -> void:
	if not layer.reference_scene.is_empty() or (not sketch and not layer.visible) or points.size() < 3:
		return
	modified.clear()
	var bounds := Rect2(points[0], Vector2.ZERO)
	for point in points:
		bounds = bounds.expand(point)
	var x0 := maxi(0, floori(bounds.position.x))
	var x1 := mini(document.dimensions.x - 1, ceili(bounds.end.x))
	var y0 := maxi(0, floori(bounds.position.y))
	var y1 := mini(document.dimensions.y - 1, ceili(bounds.end.y))
	modified_bounds = Rect2i(x0, y0, maxi(0, x1 - x0 + 1), maxi(0, y1 - y0 + 1))
	if not modified_bounds.has_area():
		return
	var edges: Array[int] = []
	var low_y := PackedFloat64Array()
	var high_y := PackedFloat64Array()
	low_y.resize(points.size())
	high_y.resize(points.size())
	for i in range(points.size()):
		var a := points[i]
		var b := points[(i + 1) % points.size()]
		if a.y != b.y:
			low_y[i] = minf(a.y, b.y)
			high_y[i] = maxf(a.y, b.y)
			edges.append(i)
	edges.sort_custom(func(a: int, b: int): return low_y[a] < low_y[b])
	var active_edges: Array[int] = []
	var next_edge := 0
	const SAMPLES := 4
	for y in range(y0, y1 + 1):
		var row := PackedFloat32Array()
		row.resize(x1 - x0 + 1)
		for sample in range(SAMPLES):
			var scan := y + (sample + 0.5) / SAMPLES
			while next_edge < edges.size() and low_y[edges[next_edge]] <= scan:
				var edge := edges[next_edge]
				if high_y[edge] > scan:
					active_edges.append(edge)
				next_edge += 1
			var crossings: Array[float] = []
			for index in range(active_edges.size() - 1, -1, -1):
				var edge := active_edges[index]
				if high_y[edge] <= scan:
					active_edges.remove_at(index)
					continue
				var a := points[edge]
				var b := points[(edge + 1) % points.size()]
				crossings.append(a.x + (scan - a.y) / (b.y - a.y) * (b.x - a.x))
			crossings.sort()
			for k in range(0, crossings.size() - 1, 2):
				var left := clampf(crossings[k], x0, x1 + 1)
				var right := clampf(crossings[k + 1], x0, x1 + 1)
				if right <= left:
					continue
				var first := floori(left)
				var last := floori(right)
				if first == last:
					row[first - x0] += (right - left) / SAMPLES
					continue
				row[first - x0] += (first + 1 - left) / SAMPLES
				for x in range(first + 1, mini(last, x1 + 1)):
					row[x - x0] += 1.0 / SAMPLES
				if last <= x1:
					row[last - x0] += (right - last) / SAMPLES
		for x in range(x0, x1 + 1):
			var cover := minf(row[x - x0], 1.0)
			if cover > 0.001:
				_paint_pixel(x, y, cover * opacity)
	_emit_damage(modified.keys())

func _paint_pixel(x: int, y: int, alpha: float) -> void:
	if selection.active:
		alpha *= selection.coverage(Vector2i(x, y))
		if alpha <= 0:
			return
	var key := Vector2i(x / Document.TILE_SIZE, y / Document.TILE_SIZE)
	var local := Vector2i(x % Document.TILE_SIZE, y % Document.TILE_SIZE)
	if not coverage.has(key):
		_prepare_tile(key)
	var mask: Image = coverage[key]
	if alpha <= mask.get_pixelv(local).r:
		return
	mask.set_pixelv(local, Color(alpha, 0, 0))
	_blend_pixel(before[key], target_tiles[key], local, alpha)
	modified[key] = true

func _prepare_tile(key: Vector2i) -> void:
	before[key] = target_tiles[key].duplicate() if target_tiles.has(key) else null
	coverage[key] = Image.create(Document.TILE_SIZE, Document.TILE_SIZE, false, Image.FORMAT_RF)
	if not target_tiles.has(key):
		target_tiles[key] = Image.create(Document.TILE_SIZE, Document.TILE_SIZE, false, Image.FORMAT_RGBA8)

func _blend_pixel(source: Image, target: Image, local: Vector2i, alpha: float) -> void:
	var base := Color.TRANSPARENT if source == null else source.get_pixelv(local)
	var result: Color
	if erase:
		result = Color(base.r, base.g, base.b, base.a * (1.0 - alpha))
		if result.a <= 0:
			result = Color.TRANSPARENT
	else:
		result = base.blend(Color(color.r, color.g, color.b, alpha))
	target.set_pixelv(local, result)


func finish() -> void:
	var finish_started := PerfTrace.begin()
	finishing = true
	if close_paint_loop and plane == "paint" and not erase and paint_path.size() >= 3:
		var closure_started := PerfTrace.begin()
		var polygons := PaintLoops.extract(paint_path, paint_pressures, diameter)
		PerfTrace.end("closure_detection", closure_started)
		for polygon in polygons:
			fill_polygon(polygon)
	var changed_before: Dictionary = {}
	var after: Dictionary = {}
	var removed: Array = []
	for key in before:
		var image: Image = target_tiles[key]
		if image.is_invisible():
			target_tiles.erase(key)
			removed.append(key)
			if before[key] == null:
				continue
		elif before[key] != null and image.get_data() == before[key].get_data():
			continue
		changed_before[key] = before[key]
		after[key] = target_tiles[key].duplicate() if target_tiles.has(key) else null
	document.record_stroke(changed_before, after, layer.id, frame_id, sketch, plane)
	# Stamps and polygon fills already queued their damage. Only a structural
	# change needs another notification at the end of the gesture.
	if not removed.is_empty():
		modified_bounds = Rect2i()
		_emit_damage(removed)
	PerfTrace.count("history_tiles", after.size())
	PerfTrace.end("stroke_finish", finish_started)

func _emit_damage(keys: Array) -> void:
	if plane in Document.Layer.SURFACE_PLANES:
		document.surface_changed.emit(keys, frame_id)
	else:
		document.pixels_changed.emit(keys)
