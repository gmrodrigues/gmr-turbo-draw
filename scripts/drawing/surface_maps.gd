extends RefCounted

const TILE := 64
const FLAT := Color(0.5, 0.5, 1.0)
const NEIGHBORS := [Vector2i.ZERO, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]

static func normal_at(layer: Resource, point: Vector2i, dimensions: Vector2i) -> Vector3:
	var imported := _pixel(layer.normal_tiles, point, dimensions)
	if imported.a > 0.0:
		var normal := Vector3(imported.r, imported.g, imported.b) * 2.0 - Vector3.ONE
		if not normal.is_zero_approx():
			return normal.normalized()
	var dx := _height(layer, point + Vector2i.RIGHT, dimensions) - _height(layer, point + Vector2i.LEFT, dimensions)
	var dy := _height(layer, point + Vector2i.DOWN, dimensions) - _height(layer, point + Vector2i.UP, dimensions)
	return Vector3(-dx * layer.relief_strength, -dy * layer.relief_strength, 2.0).normalized()

static func normal_tile(layer: Resource, key: Vector2i, dimensions: Vector2i) -> Image:
	var result := Image.create(TILE, TILE, false, Image.FORMAT_RGBA8)
	var origin := key * TILE
	for y in range(TILE):
		for x in range(TILE):
			var normal := normal_at(layer, origin + Vector2i(x, y), dimensions) * 0.5 + Vector3.ONE * 0.5
			result.set_pixel(x, y, Color(normal.x, normal.y, normal.z))
	return result

static func imported_tiles(image: Image, dimensions: Vector2i) -> Dictionary:
	if image == null or image.get_size() != dimensions:
		return {}
	var tiles := {}
	for y in range(0, dimensions.y, TILE):
		for x in range(0, dimensions.x, TILE):
			var origin := Vector2i(x, y)
			var bounds := Rect2i(origin, (dimensions - origin).min(Vector2i.ONE * TILE))
			var tile := Image.create(TILE, TILE, false, Image.FORMAT_RGBA8)
			var source := image.get_region(bounds)
			source.convert(Image.FORMAT_RGBA8)
			tile.blit_rect(source, Rect2i(Vector2i.ZERO, bounds.size), Vector2i.ZERO)
			if not tile.is_invisible():
				tiles[origin / TILE] = tile
	return tiles

static func has_normal_detail(layer: Resource, key: Vector2i) -> bool:
	if layer.normal_tiles.has(key):
		return true
	if layer.height_tiles.is_empty() or layer.relief_strength <= 0.0:
		return false
	for delta in NEIGHBORS:
		if layer.height_tiles.has(key + delta):
			return true
	return false

static func reflectance_at(layer: Resource, point: Vector2i, dimensions: Vector2i) -> float:
	var value := _pixel(layer.reflectance_tiles, point, dimensions)
	return lerpf(layer.specular_strength, value.r, value.a)

static func _height(layer: Resource, point: Vector2i, dimensions: Vector2i) -> float:
	var value := _pixel(layer.height_tiles, point.clamp(Vector2i.ZERO, dimensions - Vector2i.ONE), dimensions)
	return value.r * value.a

static func _pixel(tiles: Dictionary, point: Vector2i, dimensions: Vector2i) -> Color:
	if not Rect2i(Vector2i.ZERO, dimensions).has_point(point):
		return Color(0, 0, 0, 0)
	var tile: Image = tiles.get(point / TILE)
	return tile.get_pixelv(point % TILE) if tile != null else Color(0, 0, 0, 0)
