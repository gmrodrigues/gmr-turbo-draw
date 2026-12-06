extends RefCounted

signal changed
const TILE := 64
var active := false
var tiles: Dictionary = {}
var revision := 0
var dirty: Dictionary = {}

func coverage(point: Vector2i) -> float:
	if point.x < 0 or point.y < 0:
		return 0.0
	var key := Vector2i(point.x / TILE, point.y / TILE)
	return tiles[key].get_pixel(point.x % TILE, point.y % TILE).r if tiles.has(key) else 0.0

func contains(point: Vector2i) -> bool:
	return not active or coverage(point) > 0

func clear() -> void:
	active = false
	tiles.clear()
	dirty.clear()
	notify()

func notify() -> void:
	revision += 1
	changed.emit()

func put(point: Vector2i, value: float) -> void:
	var key := Vector2i(point.x / TILE, point.y / TILE)
	if not tiles.has(key):
		if value <= 0:
			return
		tiles[key] = Image.create(TILE, TILE, false, Image.FORMAT_L8)
	tiles[key].set_pixel(point.x % TILE, point.y % TILE, Color(value, value, value))
	dirty[key] = true

func brush(from: Vector2, to: Vector2, diameter: float, dimensions: Vector2i, erase := false) -> void:
	if erase and not active:
		return
	active = true
	var radius := maxf(0.5, diameter / 2)
	var first := (from.min(to) - Vector2.ONE * (radius + 1)).floor().max(Vector2.ZERO)
	var last := (from.max(to) + Vector2.ONE * (radius + 1)).ceil().min(Vector2(dimensions - Vector2i.ONE))
	for y in range(int(first.y), int(last.y) + 1):
		for x in range(int(first.x), int(last.x) + 1):
			var point := Vector2(x + 0.5, y + 0.5)
			var nearest := Geometry2D.get_closest_point_to_segment(point, from, to) if from != to else from
			var amount := clampf(radius + 0.5 - point.distance_to(nearest), 0, 1)
			if amount > 0:
				var pixel := Vector2i(x, y)
				put(pixel, minf(coverage(pixel), 1 - amount) if erase else maxf(coverage(pixel), amount))
	notify()

func fill_polygon(points: PackedVector2Array, dimensions: Vector2i, erase := false) -> void:
	if points.size() < 3:
		return
	active = true
	var low := points[0].y
	var high := low
	for point in points:
		low = minf(low, point.y)
		high = maxf(high, point.y)
	for y in range(maxi(0, floori(low)), mini(dimensions.y, ceili(high))):
		var crossings: Array[float] = []
		for i in range(points.size()):
			var a := points[i]
			var b := points[(i + 1) % points.size()]
			if (a.y <= y + 0.5) != (b.y <= y + 0.5):
				crossings.append(a.x + (y + 0.5 - a.y) * (b.x - a.x) / (b.y - a.y))
		crossings.sort()
		for i in range(0, crossings.size() - 1, 2):
			for x in range(maxi(0, ceili(crossings[i] - 0.5)), mini(dimensions.x, ceili(crossings[i + 1] - 0.5))):
				put(Vector2i(x, y), 0.0 if erase else 1.0)
	notify()

func snapshot() -> Dictionary:
	var copy: Dictionary = {}
	for key in tiles:
		copy[key] = tiles[key].duplicate()
	return {"active": active, "tiles": copy}

func restore(state: Dictionary) -> void:
	active = state.active
	for key in tiles:
		dirty[key] = true
	tiles = state.tiles
	for key in tiles:
		dirty[key] = true
	notify()

func select_all(dimensions: Vector2i) -> void:
	active = true
	for y in range(ceili(float(dimensions.y) / TILE)):
		for x in range(ceili(float(dimensions.x) / TILE)):
			var key := Vector2i(x, y)
			var image := Image.create(TILE, TILE, false, Image.FORMAT_L8)
			image.fill_rect(Rect2i(Vector2i.ZERO, Vector2i(mini(TILE, dimensions.x - x * TILE), mini(TILE, dimensions.y - y * TILE))), Color.WHITE)
			tiles[key] = image
			dirty[key] = true
	notify()
