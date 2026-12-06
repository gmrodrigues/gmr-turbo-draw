extends RefCounted

# Four-connected scanline flood, processed in bounded batches. The source is
# always the chosen sublayer; neither compositing nor hidden layers leak in.
const TILE := 64
var source: Dictionary
var dimensions: Vector2i
var target: Color
var restriction: RefCounted
var visited: Dictionary = {}
var pending: Array[Vector2i] = []
var spans := PackedInt32Array()
var staged: Dictionary = {}
var paint_index := 0
var tolerance := 0.02

func _init(tiles: Dictionary, bounds: Vector2i, seed: Vector2i, selection: RefCounted = null) -> void:
	source = tiles
	dimensions = bounds
	restriction = selection
	if seed.x >= 0 and seed.y >= 0 and seed.x < bounds.x and seed.y < bounds.y:
		target = pixel(seed)
		pending.append(seed)

func pixel(point: Vector2i) -> Color:
	var key := Vector2i(point.x / TILE, point.y / TILE)
	return source[key].get_pixel(point.x % TILE, point.y % TILE) if source.has(key) else Color.TRANSPARENT

func _eligible(point: Vector2i) -> bool:
	if point.x < 0 or point.y < 0 or point.x >= dimensions.x or point.y >= dimensions.y:
		return false
	var key := Vector2i(point.x / TILE, point.y / TILE)
	if visited.has(key) and visited[key].get_pixel(point.x % TILE, point.y % TILE).r > 0:
		return false
	if restriction != null and not restriction.contains(point):
		return false
	var color := pixel(point)
	if target.a <= tolerance and color.a <= tolerance:
		return true
	return absf(color.r - target.r) <= tolerance and absf(color.g - target.g) <= tolerance and absf(color.b - target.b) <= tolerance and absf(color.a - target.a) <= tolerance

func step(budget := 8192) -> bool:
	var count := 0
	while not pending.is_empty() and count < budget:
		var seed: Vector2i = pending.pop_back()
		if not _eligible(seed):
			continue
		var left := seed.x
		var right := seed.x
		while _eligible(Vector2i(left - 1, seed.y)):
			left -= 1
		while _eligible(Vector2i(right + 1, seed.y)):
			right += 1
		spans.append_array(PackedInt32Array([seed.y, left, right]))
		for x in range(left, right + 1):
			var key := Vector2i(x / TILE, seed.y / TILE)
			if not visited.has(key):
				visited[key] = Image.create(TILE, TILE, false, Image.FORMAT_L8)
			visited[key].set_pixel(x % TILE, seed.y % TILE, Color.WHITE)
		for y in [seed.y - 1, seed.y + 1]:
			var in_run := false
			for x in range(left, right + 1):
				var eligible := _eligible(Vector2i(x, y))
				if eligible and not in_run:
					pending.append(Vector2i(x, y))
				in_run = eligible
		count += right - left + 1
	return pending.is_empty()

# Stage edits away from the document. Cancelling a job cannot leave partial
# ink or a partial undo entry behind.
func paint_step(color: Color, opacity: float, erase: bool, budget := 8192) -> bool:
	var count := 0
	while paint_index < spans.size() and count < budget:
		var y := spans[paint_index]
		var left := spans[paint_index + 1]
		var right := spans[paint_index + 2]
		paint_index += 3
		for x in range(left, right + 1):
			var key := Vector2i(x / TILE, y / TILE)
			if not staged.has(key):
				staged[key] = source[key].duplicate() if source.has(key) else Image.create(TILE, TILE, false, Image.FORMAT_RGBA8)
			var local := Vector2i(x % TILE, y % TILE)
			var base: Color = staged[key].get_pixelv(local)
			var alpha: float = opacity * color.a * (restriction.coverage(Vector2i(x, y)) if restriction != null and restriction.active else 1.0)
			var result := Color(base.r, base.g, base.b, base.a * (1 - alpha)) if erase else base.blend(Color(color.r, color.g, color.b, alpha))
			staged[key].set_pixelv(local, Color.TRANSPARENT if result.a <= 0 else result)
		count += right - left + 1
	return paint_index >= spans.size()

func select_step(selection: RefCounted, erase: bool, budget := 8192) -> bool:
	var count := 0
	while paint_index < spans.size() and count < budget:
		var y := spans[paint_index]
		var left := spans[paint_index + 1]
		var right := spans[paint_index + 2]
		paint_index += 3
		for x in range(left, right + 1):
			var key := Vector2i(x / TILE, y / TILE)
			if not staged.has(key):
				staged[key] = selection.tiles[key].duplicate() if selection.tiles.has(key) else Image.create(TILE, TILE, false, Image.FORMAT_L8)
			staged[key].set_pixel(x % TILE, y % TILE, Color.BLACK if erase else Color.WHITE)
		count += right - left + 1
	return paint_index >= spans.size()
