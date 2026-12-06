extends RefCounted

const Document = preload("res://scripts/model/drawing_document.gd")
var document: Resource
var layer: Resource
var frame_id: int
var broad_pressure := false
var sketch := false
var plane := "line"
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
var paint_start_radius := 0.5
var paint_end_radius := 0.5

func _init(target: Resource, point: Vector2, brush_color: Color, brush_size: float, brush_opacity: float, erasing: bool, mode: int, sketch_target := false, plane_target := "line") -> void:
	document = target
	layer = target.active_layer()
	sketch = sketch_target
	plane = "sketch" if sketch else plane_target
	target_tiles = layer.plane_tiles(plane)
	frame_id = target.active_frame_id
	selection = target.active_frame().selection
	previous = point
	color = brush_color
	base_diameter = clampf(brush_size, 1, 128)
	original_pressure_mode = mode
	opacity = clampf(brush_opacity, 0, 1) * color.a
	set_erasing(erasing)

func set_erasing(value: bool) -> void:
	if value:
		close_paint_loop = false
	erase = value
	broad_pressure = plane in ["paint", "shadow"] or erase
	diameter = base_diameter * (4.0 if broad_pressure else 1.0)
	pressure_mode = 1 if broad_pressure else original_pressure_mode

func add_point(point: Vector2, pressure: float, first := false) -> void:
	if not sketch and not layer.visible:
		return
	modified.clear()
	modified_bounds = Rect2i()
	var effective := clampf(pressure, 0.01, 1.0)
	if first:
		previous_pressure = effective
	if close_paint_loop and plane == "paint" and not erase:
		var radius := maxf(0.5, diameter * _size_pressure(effective) / 2.0)
		if paint_path.is_empty():
			paint_path.append(previous)
			paint_start_radius = maxf(0.5, diameter * _size_pressure(previous_pressure) / 2.0)
		if point != paint_path[-1]:
			paint_path.append(point)
		paint_end_radius = radius
	var segment := _clip_segment(previous, point)
	if segment.size() == 2:
		var start: float = segment[0]
		var end: float = segment[1]
		var start_point := previous.lerp(point, start)
		var end_point := previous.lerp(point, end)
		var minimum_size := diameter
		if pressure_mode == 1:
			minimum_size *= _size_pressure(minf(previous_pressure, effective))
		var spacing := maxf(0.5, minimum_size * 0.2)
		var steps := maxi(1, ceili(start_point.distance_to(end_point) / spacing))
		for i in range(steps + 1):
			var fraction := lerpf(start, end, float(i) / steps)
			_stamp(previous.lerp(point, fraction), lerpf(previous_pressure, effective, fraction))
	previous = point
	previous_pressure = effective
	document.pixels_changed.emit(modified.keys())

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

func _stamp(center: Vector2, pressure: float) -> void:
	var radius := maxf(0.5, diameter * (_size_pressure(pressure) if pressure_mode == 1 else 1.0) / 2.0)
	var strength := opacity * (pressure if pressure_mode == 2 else 1.0)
	if strength <= 0:
		return
	var minimum := Vector2i((center - Vector2.ONE * (radius + 1)).floor()).max(Vector2i.ZERO)
	var maximum := Vector2i((center + Vector2.ONE * (radius + 1)).ceil()).min(document.dimensions - Vector2i.ONE)
	var bounds := Rect2i(minimum, maximum - minimum + Vector2i.ONE)
	if bounds.has_area():
		modified_bounds = modified_bounds.merge(bounds) if modified_bounds.has_area() else bounds
	for y in range(minimum.y, maximum.y + 1):
		for x in range(minimum.x, maximum.x + 1):
			var alpha := clampf(radius + 0.5 - (Vector2(x, y) + Vector2.ONE * 0.5).distance_to(center), 0, 1) * strength
			if alpha > 0:
				_paint_pixel(x, y, alpha)

func fill_polygon(points: PackedVector2Array) -> void:
	if (not sketch and not layer.visible) or points.size() < 3:
		return
	modified.clear()
	var bounds := Rect2(points[0], Vector2.ZERO)
	for point in points:
		bounds = bounds.expand(point)
	var x0 := maxi(0, floori(bounds.position.x))
	var x1 := mini(document.dimensions.x - 1, ceili(bounds.end.x))
	var y0 := maxi(0, floori(bounds.position.y))
	var y1 := mini(document.dimensions.y - 1, ceili(bounds.end.y))
	const SAMPLES := 4
	for y in range(y0, y1 + 1):
		if x0 > x1:
			break
		var row := PackedFloat32Array()
		row.resize(x1 - x0 + 1)
		for sample in range(SAMPLES):
			var scan := y + (sample + 0.5) / SAMPLES
			var crossings: Array[float] = []
			for i in range(points.size()):
				var a := points[i]
				var b := points[(i + 1) % points.size()]
				if (a.y <= scan) != (b.y <= scan):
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
	document.pixels_changed.emit(modified.keys())

func _paint_pixel(x: int, y: int, alpha: float) -> void:
	if selection.active:
		alpha *= selection.coverage(Vector2i(x, y))
		if alpha <= 0:
			return
	var key := Vector2i(x / Document.TILE_SIZE, y / Document.TILE_SIZE)
	var local := Vector2i(x % Document.TILE_SIZE, y % Document.TILE_SIZE)
	if not coverage.has(key):
		before[key] = target_tiles[key].duplicate() if target_tiles.has(key) else null
		coverage[key] = Image.create(Document.TILE_SIZE, Document.TILE_SIZE, false, Image.FORMAT_RF)
		if not target_tiles.has(key):
			target_tiles[key] = Image.create(Document.TILE_SIZE, Document.TILE_SIZE, false, Image.FORMAT_RGBA8)
	var mask: Image = coverage[key]
	if alpha <= mask.get_pixelv(local).r:
		return
	mask.set_pixelv(local, Color(alpha, 0, 0))
	var base: Color = Color.TRANSPARENT if before[key] == null else before[key].get_pixelv(local)
	var result: Color
	if erase:
		result = Color(base.r, base.g, base.b, base.a * (1.0 - alpha))
		if result.a <= 0:
			result = Color.TRANSPARENT
	else:
		result = base.blend(Color(color.r, color.g, color.b, alpha))
	target_tiles[key].set_pixelv(local, result)
	modified[key] = true


func finish() -> void:
	finishing = true
	if close_paint_loop and plane == "paint" and not erase and paint_path.size() >= 3:
		# Touching brush footprints close the contour even when their centers differ.
		if paint_path[0].distance_to(paint_path[-1]) <= paint_start_radius + paint_end_radius:
			fill_polygon(paint_path)
	var changed_before: Dictionary = {}
	var after: Dictionary = {}
	for key in before:
		var image: Image = target_tiles[key]
		if image.is_invisible():
			target_tiles.erase(key)
			if before[key] == null:
				continue
		elif before[key] != null and image.get_data() == before[key].get_data():
			continue
		changed_before[key] = before[key]
		after[key] = target_tiles[key].duplicate() if target_tiles.has(key) else null
	document.record_stroke(changed_before, after, layer.id, frame_id, sketch, plane)
	document.pixels_changed.emit(before.keys())
