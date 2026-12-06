extends RefCounted

# Bounded, deterministic, alpha-weighted RGB k-means over visible paint sublayers of the active frame.
const MAX_TILES := 128
const MAX_SAMPLES := 8192
const MAX_BINS := 512
const ITERATIONS := 8

static func distance(a: Color, b: Color) -> float:
	return Vector3(a.r - b.r, a.g - b.g, a.b - b.b).length_squared()

static func extract(document: Resource, count := 7) -> Array[Color]:
	var colors: Array[Color] = []
	var paint_layers: Array[Resource] = []
	var paint_keys: Dictionary = {}
	for layer in document.layers:
		if not layer.visible or layer.opacity <= 0:
			continue
		paint_layers.append(layer)
		for key in layer.paint_tiles:
			paint_keys[key] = true
	var keys: Array = paint_keys.keys()
	if keys.is_empty() or count < 1:
		return colors
	keys.sort_custom(func(a: Vector2i, b: Vector2i): return a.y < b.y or (a.y == b.y and a.x < b.x))
	var tile_count := mini(MAX_TILES, keys.size())
	var spacing := maxi(1, ceili(sqrt(float(tile_count * 4096) / MAX_SAMPLES)))
	var histogram: Dictionary = {}
	for index in range(tile_count):
		var key: Vector2i = keys[index * keys.size() / tile_count]
		# Compose only paint: ink, sketches and shadows cannot alter the palette.
		var image := Image.create(64, 64, false, Image.FORMAT_RGBA8)
		for layer in paint_layers:
			if not layer.paint_tiles.has(key):
				continue
			var source: Image = layer.paint_tiles[key]
			if layer.opacity < 1.0:
				source = source.duplicate()
				for y in range(64):
					for x in range(64):
						var pixel := source.get_pixel(x, y)
						pixel.a *= layer.opacity
						source.set_pixel(x, y, pixel)
			image.blend_rect(source, Rect2i(0, 0, 64, 64), Vector2i.ZERO)
		var offset_x := posmod(key.x * 17 + key.y * 7, spacing)
		var offset_y := posmod(key.x * 11 + key.y * 19, spacing)
		for y in range(offset_y, 64, spacing):
			for x in range(offset_x, 64, spacing):
				if not document.contains_pixel(key * 64 + Vector2i(x, y)):
					continue
				var color := image.get_pixel(x, y)
				if color.a <= 0.01:
					continue
				var bin_id := (int(color.r * 31) << 10) | (int(color.g * 31) << 5) | int(color.b * 31)
				if not histogram.has(bin_id):
					histogram[bin_id] = {"sum": Vector3.ZERO, "weight": 0.0, "id": bin_id}
				histogram[bin_id].sum += Vector3(color.r, color.g, color.b) * color.a
				histogram[bin_id].weight += color.a
	var bins: Array = histogram.values()
	bins.sort_custom(func(a: Dictionary, b: Dictionary): return a.weight > b.weight or (a.weight == b.weight and a.id < b.id))
	if bins.is_empty():
		return colors
	bins.resize(mini(MAX_BINS, bins.size()))
	for bin in bins:
		var value: Vector3 = bin.sum / bin.weight
		bin["color"] = Color(value.x, value.y, value.z)
	colors.append(bins[0].color)
	# Weighted farthest-first initialization avoids random palette changes.
	while colors.size() < mini(count, bins.size()):
		var best := -1.0
		var candidate: Color
		for bin in bins:
			var nearest := INF
			for center in colors:
				nearest = minf(nearest, distance(bin.color, center))
			var score: float = nearest * bin.weight
			if score > best:
				best = score
				candidate = bin.color
		if best <= 0.000001:
			break
		colors.append(candidate)
	var weights: Array[float] = []
	for iteration in range(ITERATIONS):
		var sums: Array[Vector3] = []
		sums.resize(colors.size())
		sums.fill(Vector3.ZERO)
		weights.resize(colors.size())
		weights.fill(0.0)
		for bin in bins:
			var nearest := 0
			var best := INF
			for i in range(colors.size()):
				var difference := distance(bin.color, colors[i])
				if difference < best:
					best = difference
					nearest = i
			sums[nearest] += Vector3(bin.color.r, bin.color.g, bin.color.b) * bin.weight
			weights[nearest] += bin.weight
		var movement := 0.0
		for i in range(colors.size()):
			if weights[i] <= 0:
				continue
			var value := sums[i] / weights[i]
			var color := Color(value.x, value.y, value.z)
			movement += distance(colors[i], color)
			colors[i] = color
		if movement < 0.000001:
			break
	var order: Array = range(colors.size())
	order.sort_custom(func(a: int, b: int): return weights[a] > weights[b] or (weights[a] == weights[b] and a < b))
	var result: Array[Color] = []
	for i in order:
		if weights[i] > 0:
			result.append(colors[i])
	return result
