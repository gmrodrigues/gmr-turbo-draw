extends Resource

signal pixels_changed(keys: Array)
signal sketch_patch_changed(keys: Array, layer: Resource, frame_id: int)
signal paint_changed
signal lighting_changed
signal reference_rendered(keys: Array, frame_id: int)
signal reference_changed
signal surface_changed(keys: Array, frame_id: int)
signal history_changed
signal layers_changed
signal frames_changed
signal animation_changed
const Frame = preload("res://scripts/model/drawing_frame.gd")
const MAX_FRAMES := 240
const ReferenceScene = preload("res://scripts/model/reference_scene.gd")
const Layer = preload("res://scripts/model/drawing_layer.gd")
const Surface = preload("res://scripts/drawing/surface_maps.gd")
const TILE_SIZE := 64
const SKETCH_PREFIX_BLOCK := 8
const PerfTrace = preload("res://scripts/validation/performance_trace.gd")
const MAX_DIMENSION := 8192
const MAX_LAYERS := 128
const HISTORY_LIMIT := 50
const HISTORY_BYTES := 64 * 1024 * 1024
const Grid = preload("res://scripts/model/drawing_grid.gd")
var grid := Grid.new()
# Settings outside the undo history (grid) that still need saving.
var settings_modified := false
var dimensions := Vector2i(1920, 1080):
	set(value):
		dimensions = value
		if grid != null:
			grid.origin = (Vector2(value) / 2.0).floor()
# Ordered from bottom to top. Layer IDs remain stable across undo and redo.
var frames: Array[Resource] = []
var active_frame_id := 1
var next_frame_id := 2
var fps := 12
var loop := true
const DEFAULT_CURRENT_SKETCH_COLOR := Color("42cfff")
const DEFAULT_OTHER_SKETCH_COLOR := Color("ffb35c")
var current_sketch_color := DEFAULT_CURRENT_SKETCH_COLOR
var other_sketch_color := DEFAULT_OTHER_SKETCH_COLOR
var last_chosen_color := Color("293b69")
var show_all_sketches := true
var layers: Array[Resource]:
	get:
		return active_frame().layers
var active_layer_id: int:
	get:
		return active_frame().active_layer_id
	set(value):
		active_frame().active_layer_id = value
var next_layer_id := 2
var tiles: Dictionary:
	get:
		return active_layer().tiles
var undo_stack: Array[Dictionary] = []
var redo_stack: Array[Dictionary] = []
var history_bytes := 0
var state_id := 0
var saved_state_id := 0
var next_state_id := 1
var opacity_tables: Dictionary = {}

func _init() -> void:
	grid.origin = (Vector2(dimensions) / 2.0).floor()
	var frame := Frame.new()
	frame.layers.append(Layer.new())
	frames.append(frame)

func active_frame() -> Resource:
	return find_frame(active_frame_id)

func find_frame(identifier: int) -> Resource:
	for frame in frames:
		if frame.id == identifier:
			return frame
	return null

func select_frame(identifier: int) -> void:
	if find_frame(identifier) != null and active_frame_id != identifier:
		active_frame_id = identifier
		layers_changed.emit()
		frames_changed.emit()

func _frame_layers(identifier := -1) -> Array[Resource]:
	var frame := active_frame() if identifier < 0 else find_frame(identifier)
	return frame.layers if frame != null else []

static func validation_error(width_text: String, height_text: String) -> String:
	if not width_text.is_valid_int() or not height_text.is_valid_int():
		return "Use números inteiros para largura e altura."
	var width := width_text.to_float()
	var height := height_text.to_float()
	if width < 1 or height < 1 or width > MAX_DIMENSION or height > MAX_DIMENSION:
		return "Cada dimensão deve estar entre 1 e %d pixels." % MAX_DIMENSION
	return ""

func active_layer() -> Resource:
	return find_layer(active_layer_id)

func find_layer(identifier: int, frame_id := -1) -> Resource:
	for layer in _frame_layers(frame_id):
		if layer.id == identifier:
			return layer
	return null

func select_layer(identifier: int) -> void:
	if find_layer(identifier) != null and active_layer_id != identifier:
		active_layer_id = identifier
		layers_changed.emit()

func is_modified() -> bool:
	return state_id != saved_state_id or settings_modified

func mark_saved() -> void:
	saved_state_id = state_id
	settings_modified = false
	history_changed.emit()

# Grid changes are saved with the project but are not undoable edits.
func update_grid(values: Dictionary) -> String:
	var merged := grid.to_dictionary()
	merged.merge(values, true)
	if merged == grid.to_dictionary():
		return ""
	var error: String = grid.apply(merged, dimensions)
	if error.is_empty():
		settings_modified = true
		history_changed.emit()
	return error

func contains_pixel(point: Vector2i) -> bool:
	return point.x >= 0 and point.y >= 0 and point.x < dimensions.x and point.y < dimensions.y

func layer_pixel(layer: Resource, point: Vector2i) -> Color:
	if not contains_pixel(point):
		return Color.TRANSPARENT
	var key := Vector2i(point.x / TILE_SIZE, point.y / TILE_SIZE)
	if not layer.tiles.has(key):
		return Color.TRANSPARENT
	return layer.tiles[key].get_pixel(point.x % TILE_SIZE, point.y % TILE_SIZE)

func get_pixel(point: Vector2i, frame_id := -1) -> Color:
	if not contains_pixel(point):
		return Color.TRANSPARENT
	var key := Vector2i(point.x / TILE_SIZE, point.y / TILE_SIZE)
	var local := Vector2i(point.x % TILE_SIZE, point.y % TILE_SIZE)
	return _composite_pixel(_tile_sources(key, frame_id, false, false), local)

# Keep premultiplied painting and protected ink contributions separately.
# Every upper source occludes both; shadows modify only surviving painting.
func _composite_pixel(sources: Array, local: Vector2i) -> Color:
	var state := _composite_state(sources, local)
	return _state_color(state)

func _state_color(state: Array[Vector4]) -> Color:
	var total := state[0] + state[1]
	if total.w <= 0:
		return Color.TRANSPARENT
	return Color(total.x / total.w, total.y / total.w, total.z / total.w, total.w)

func _composite_state(sources: Array, local: Vector2i, paint := Vector4.ZERO, ink := Vector4.ZERO) -> Array[Vector4]:
	for source in sources:
		var color: Color = source.image.get_pixelv(local)
		color.a *= source.opacity
		if color.a <= 0:
			continue
		if source.kind == "shadow":
			if paint.w > 0:
				var base := Color(paint.x / paint.w, paint.y / paint.w, paint.z / paint.w, paint.w)
				var shaded := _shade_color(base, color, 1.0)
				paint = Vector4(shaded.r, shaded.g, shaded.b, 1.0) * paint.w
			continue
		if source.tint != null:
			color = Color(source.tint.r, source.tint.g, source.tint.b, color.a)
		paint *= 1.0 - color.a
		ink *= 1.0 - color.a
		var contribution := Vector4(color.r, color.g, color.b, 1.0) * color.a
		if source.kind == "paint":
			paint += contribution
		else:
			ink += contribution
	return [paint, ink]

func _tile_sources(key: Vector2i, frame_id: int, include_sketches: bool, force_sketches: bool, lighting := false, include_references := true) -> Array:
	var sources: Array = []
	for layer in _frame_layers(frame_id):
		if not layer.reference_scene.is_empty():
			if include_references and layer.visible and layer.opacity > 0 and layer.reference_tiles.has(key):
				sources.append({"kind": "reference", "image": layer.reference_tiles[key], "opacity": layer.opacity, "tint": null})
			continue
		if layer.visible and layer.opacity > 0:
			for kind in ["paint", "shadow"]:
				var plane: Dictionary = layer.plane_tiles(kind)
				if plane.has(key):
					var source := {"kind": kind, "image": plane[key], "opacity": layer.opacity, "tint": null}
					if lighting and kind == "paint":
						source["receives_light"] = layer.paint_receives_light
						source["layer"] = layer
					sources.append(source)
		if include_sketches and sketch_is_visible(layer, force_sketches) and layer.sketch_tiles.has(key):
			sources.append({"kind": "sketch", "layer_id": layer.id, "image": layer.sketch_tiles[key], "opacity": sketch_opacity_for_layer(layer, frame_id), "tint": sketch_color_for_layer(layer, frame_id)})
		if layer.visible and layer.opacity > 0 and layer.tiles.has(key):
			var source := {"kind": "line", "image": layer.tiles[key], "opacity": layer.opacity, "tint": null}
			if lighting:
				source["receives_light"] = layer.line_receives_light
			sources.append(source)
	return sources

# Two premultiplied planes after normal layer occlusion and artistic shadows.
func lighting_tile(key: Vector2i, frame_id := -1, include_sketches := true, force_sketches := false,
		include_surfaces := false, existing: Array[Image] = [], damage := Rect2i()) -> Array[Image]:
	var sources := _tile_sources(key, frame_id, include_sketches, force_sketches, true)
	if sources.is_empty():
		return []
	var groups: Array[Resource] = []
	var normal_detail: Array[bool] = []
	if include_surfaces:
		for source in sources:
			if source.kind != "paint" or not source.receives_light:
				continue
			var layer: Resource = source.layer
			var detailed := Surface.has_normal_detail(layer, key)
			if detailed or layer.specular_strength > 0.0 or layer.reflectance_tiles.has(key):
				source["surface_index"] = groups.size()
				groups.append(layer)
				normal_detail.append(detailed)
	var region := Rect2i(0, 0, TILE_SIZE, TILE_SIZE)
	var columns := mini(16, groups.size())
	var rows := ceili(float(groups.size()) / columns) if columns > 0 else 0
	var atlas_size := Vector2i(columns, rows) * TILE_SIZE
	var images: Array[Image] = []
	var reusable := damage.has_area() and existing.size() == (2 if columns == 0 else 5)
	if reusable and columns > 0:
		reusable = existing[2].get_size() == atlas_size
	if reusable:
		images = existing
		region = region.intersection(damage)
	else:
		for extent in [Vector2i.ONE * TILE_SIZE, Vector2i.ONE * TILE_SIZE]:
			images.append(Image.create(extent.x, extent.y, false, Image.FORMAT_RGBA8))
		if columns > 0:
			for index in range(3):
				images.append(Image.create(atlas_size.x, atlas_size.y, false, Image.FORMAT_RGBA8))
	var origin := key * TILE_SIZE
	var offsets: Array[Vector2i] = []
	for index in range(groups.size()):
		var cell := Vector2i(index % columns, index / columns) * TILE_SIZE
		offsets.append(cell)
		if reusable:
			images[2].fill_rect(Rect2i(region.position + cell, region.size), Color(0, 0, 0, 0))
	for y in range(region.position.y, region.end.y):
		for x in range(region.position.x, region.end.x):
			var local := Vector2i(x, y)
			var parts := _lighting_state(sources, local, groups.size())
			var lit := parts[0]
			var bypass := parts[1]
			images[0].set_pixelv(local, Color(lit.x, lit.y, lit.z, lit.w))
			images[1].set_pixelv(local, Color(bypass.x, bypass.y, bypass.z, bypass.w))
			var point := origin + local
			for index in range(groups.size()):
				var art := parts[index + 2]
				if art.w <= 0.0:
					continue
				var pixel := local + offsets[index]
				var group := groups[index]
				var normal := Vector3(0.5, 0.5, 1.0)
				if normal_detail[index]:
					normal = Surface.normal_at(group, point, dimensions) * 0.5 + Vector3.ONE * 0.5
				var reflect := Surface.reflectance_at(group, point, dimensions)
				images[2].set_pixelv(pixel, Color(art.x, art.y, art.z, art.w))
				images[3].set_pixelv(pixel, Color(normal.x, normal.y, normal.z))
				var tint: Color = group.specular_tint
				images[4].set_pixelv(pixel, Color(tint.r * reflect, tint.g * reflect, tint.b * reflect, group.specular_gloss))
	return images

func _lighting_state(sources: Array, local: Vector2i, group_count := 0) -> Array[Vector4]:
	var groups: Array[Vector4] = []
	groups.resize(group_count)
	groups.fill(Vector4.ZERO)
	var lit_paint := Vector4.ZERO
	var protected_paint := Vector4.ZERO
	var lit_line := Vector4.ZERO
	var protected_ink := Vector4.ZERO
	for source in sources:
		var color: Color = source.image.get_pixelv(local)
		color.a *= source.opacity
		if color.a <= 0.0:
			continue
		if source.kind == "shadow":
			var paint := lit_paint + protected_paint
			if paint.w > 0.0:
				var original := Color(paint.x / paint.w, paint.y / paint.w, paint.z / paint.w, paint.w)
				var shaded := _shade_color(original, color, 1.0)
				if original.v > 0.0:
					var ratio := shaded.v / original.v
					var multiplier := Vector4(ratio, ratio, ratio, 1.0)
					lit_paint *= multiplier
					protected_paint *= multiplier
					for index in range(group_count):
						groups[index] *= multiplier
				else:
					var gray := Vector4(shaded.v, shaded.v, shaded.v, 1.0)
					lit_paint = gray * lit_paint.w
					protected_paint = gray * protected_paint.w
					for index in range(group_count):
						groups[index] = gray * groups[index].w
			continue
		var remaining := 1.0 - color.a
		lit_paint *= remaining
		protected_paint *= remaining
		lit_line *= remaining
		protected_ink *= remaining
		for index in range(group_count):
			groups[index] *= remaining
		if source.tint != null:
			color = Color(source.tint.r, source.tint.g, source.tint.b, color.a)
		var contribution := Vector4(color.r, color.g, color.b, 1.0) * color.a
		if source.kind == "paint":
			if source.receives_light:
				lit_paint += contribution
				if source.has("surface_index"):
					groups[source.surface_index] += contribution
			else:
				protected_paint += contribution
		elif source.get("receives_light", false):
			lit_line += contribution
		else:
			protected_ink += contribution
	var flat := lit_paint + lit_line
	for group in groups:
		flat -= group
	var result: Array[Vector4] = [flat, protected_paint + protected_ink]
	result.append_array(groups)
	return result

func sketch_opacity_for_layer(layer: Resource, frame_id := -1) -> float:
	var frame := active_frame() if frame_id < 0 else find_frame(frame_id)
	return layer.sketch_opacity if frame != null and layer.id == frame.active_layer_id else 0.5

# Prefix states preserve protected ink and painting separately, including all
# lower shadows. Editing a sketch only evaluates its own source and the suffix.
func prepare_sketch_tile(key: Vector2i, layer_id: int, frame_id := -1, force := false) -> Dictionary:
	var sources := _tile_sources(key, frame_id, true, force)
	var slot := -1
	for i in range(sources.size()):
		if sources[i].kind == "sketch" and sources[i].layer_id == layer_id:
			slot = i
			break
	if slot < 0:
		return {}
	var paint := Image.create(TILE_SIZE, TILE_SIZE, false, Image.FORMAT_RGBAF)
	var ink := Image.create(TILE_SIZE, TILE_SIZE, false, Image.FORMAT_RGBAF)
	var ready_blocks := PackedByteArray()
	var blocks_per_axis := TILE_SIZE / SKETCH_PREFIX_BLOCK
	ready_blocks.resize(blocks_per_axis * blocks_per_axis)
	return {"layer": find_layer(layer_id, frame_id), "key": key, "paint": paint, "ink": ink,
		"prefix": sources.slice(0, slot), "ready_blocks": ready_blocks,
		"suffix": sources.slice(slot), "empty": Image.create(TILE_SIZE, TILE_SIZE, false, Image.FORMAT_RGBA8)}

func _prepare_sketch_region(cache: Dictionary, bounds: Rect2i) -> void:
	var started := PerfTrace.begin()
	var first := bounds.position / SKETCH_PREFIX_BLOCK
	var last := (bounds.end - Vector2i.ONE) / SKETCH_PREFIX_BLOCK
	var blocks_per_axis := TILE_SIZE / SKETCH_PREFIX_BLOCK
	var ready: PackedByteArray = cache.ready_blocks
	var built := 0
	for block_y in range(first.y, last.y + 1):
		for block_x in range(first.x, last.x + 1):
			var index := block_y * blocks_per_axis + block_x
			if ready[index]:
				continue
			var origin := Vector2i(block_x, block_y) * SKETCH_PREFIX_BLOCK
			for y in range(origin.y, origin.y + SKETCH_PREFIX_BLOCK):
				for x in range(origin.x, origin.x + SKETCH_PREFIX_BLOCK):
					var state := _composite_state(cache.prefix, Vector2i(x, y))
					cache.paint.set_pixel(x, y, Color(state[0].x, state[0].y, state[0].z, state[0].w))
					cache.ink.set_pixel(x, y, Color(state[1].x, state[1].y, state[1].z, state[1].w))
			ready[index] = 1
			built += 1
	if built > 0:
		cache.ready_blocks = ready
		PerfTrace.count("sketch_prefix_pixels", built * SKETCH_PREFIX_BLOCK * SKETCH_PREFIX_BLOCK)
		PerfTrace.end("sketch_prefix_region", started)

func update_sketch_tile(result: Image, cache: Dictionary, region: Rect2i) -> void:
	var layer: Resource = cache.layer
	cache.suffix[0].image = layer.sketch_tiles.get(cache.key, cache.empty)
	var bounds := region.intersection(Rect2i(0, 0, TILE_SIZE, TILE_SIZE))
	if not bounds.has_area():
		return
	_prepare_sketch_region(cache, bounds)
	for y in range(bounds.position.y, bounds.end.y):
		for x in range(bounds.position.x, bounds.end.x):
			var paint: Color = cache.paint.get_pixel(x, y)
			var ink: Color = cache.ink.get_pixel(x, y)
			var state := _composite_state(cache.suffix, Vector2i(x, y), Vector4(paint.r, paint.g, paint.b, paint.a), Vector4(ink.r, ink.g, ink.b, ink.a))
			result.set_pixel(x, y, _state_color(state))

func _shade_color(base: Color, tone: Color, opacity: float) -> Color:
	if base.a <= 0 or tone.a <= 0:
		return base
	return Color.from_hsv(base.h, base.s, lerpf(base.v, tone.v, tone.a * opacity), base.a)

func sketch_is_visible(layer: Resource, force := false) -> bool:
	return force or show_all_sketches or layer.sketch_visible

func frame_has_references(frame: Resource) -> bool:
	for layer in frame.layers:
		if layer.visible and layer.opacity > 0.0 and not layer.reference_scene.is_empty():
			return true
	return false

func composite_keys(frame_id := -1, include_sketches := false, force_sketches := false, include_references := true) -> Array:
	var keys: Dictionary = {}
	for layer in _frame_layers(frame_id):
		if layer.visible and layer.opacity > 0:
			if include_references:
				for key in layer.reference_tiles:
					keys[key] = true
			for plane in [layer.paint_tiles, layer.tiles, layer.shadow_tiles]:
				for key in plane:
					keys[key] = true
		if include_sketches and sketch_is_visible(layer, force_sketches):
			for key in layer.sketch_tiles:
				keys[key] = true
	return keys.keys()

func _blend_tile(result: Image, source: Image, opacity: float, tint: Variant = null) -> Image:
	if result == null:
		result = Image.create(source.get_width(), source.get_height(), false, Image.FORMAT_RGBA8)
	if opacity < 1 or tint != null:
		var data := source.get_data()
		var alpha := _opacity_table(opacity)
		if tint == null:
			for index in range(3, data.size(), 4):
				data[index] = alpha[data[index]]
		else:
			var tint_image := Image.create(1, 1, false, Image.FORMAT_RGBA8)
			tint_image.fill(tint)
			var rgb := tint_image.get_data()
			for index in range(0, data.size(), 4):
				data[index] = rgb[0]
				data[index + 1] = rgb[1]
				data[index + 2] = rgb[2]
				data[index + 3] = alpha[data[index + 3]]
		source = Image.create_from_data(source.get_width(), source.get_height(), false, Image.FORMAT_RGBA8, data)
	result.blend_rect(source, Rect2i(Vector2i.ZERO, source.get_size()), Vector2i.ZERO)
	return result

func _opacity_table(opacity: float) -> PackedByteArray:
	if not opacity_tables.has(opacity):
		# Generate the table through Image so attenuation uses the same RGBA8
		# quantization as the compositor's per-pixel implementation.
		var raw := PackedByteArray()
		raw.resize(256)
		for value in range(256):
			raw[value] = value
		var image := Image.create_from_data(256, 1, false, Image.FORMAT_L8, raw)
		var scaled := Image.create(256, 1, false, Image.FORMAT_RGBA8)
		for value in range(256):
			scaled.set_pixel(value, 0, Color(0, 0, 0, image.get_pixel(value, 0).r * opacity))
		var data := scaled.get_data()
		for value in range(256):
			raw[value] = data[value * 4 + 3]
		if opacity_tables.size() >= 32:
			opacity_tables.erase(opacity_tables.keys()[0])
		opacity_tables[opacity] = raw
	return opacity_tables[opacity]

func sketch_color_for_layer(layer: Resource, frame_id := -1) -> Color:
	var frame := active_frame() if frame_id < 0 else find_frame(frame_id)
	return current_sketch_color if frame != null and layer.id == frame.active_layer_id else other_sketch_color

func composite_tile(key: Vector2i, frame_id := -1, include_sketches := false, force_sketches := false,
		include_references := true) -> Image:
	var sources := _tile_sources(key, frame_id, include_sketches, force_sketches, false, include_references)
	if sources.is_empty():
		return null
	# Retain the native image blending path when no shadow needs separation.
	var has_shadow := false
	for source in sources:
		has_shadow = has_shadow or source.kind == "shadow"
	var result: Image
	if not has_shadow:
		for source in sources:
			result = _blend_tile(result, source.image, source.opacity, source.tint)
		return result
	result = Image.create(TILE_SIZE, TILE_SIZE, false, Image.FORMAT_RGBA8)
	_compose_rect(result, sources, Rect2i(0, 0, TILE_SIZE, TILE_SIZE))
	return result

# Update a cached tile in place. Pixels outside this rectangle stay untouched.
func update_composite_tile(result: Image, key: Vector2i, region: Rect2i, frame_id := -1, include_sketches := false, force_sketches := false) -> void:
	var bounds := region.intersection(Rect2i(0, 0, TILE_SIZE, TILE_SIZE))
	if not bounds.has_area():
		return
	var sources := _tile_sources(key, frame_id, include_sketches, force_sketches)
	for source in sources:
		if source.kind == "shadow":
			_compose_rect(result, sources, bounds)
			return
	var patch: Image
	for source in sources:
		patch = _blend_tile(patch, source.image.get_region(bounds), source.opacity, source.tint)
	if patch == null:
		result.fill_rect(bounds, Color.TRANSPARENT)
	else:
		result.blit_rect(patch, Rect2i(Vector2i.ZERO, bounds.size), bounds.position)

func _compose_rect(result: Image, sources: Array, bounds: Rect2i) -> void:
	for y in range(bounds.position.y, bounds.end.y):
		for x in range(bounds.position.x, bounds.end.x):
			result.set_pixel(x, y, _composite_pixel(sources, Vector2i(x, y)))

func composite_image(frame_id := -1) -> Image:
	var image := Image.create(dimensions.x, dimensions.y, false, Image.FORMAT_RGBA8)
	for key in composite_keys(frame_id):
		var source := composite_tile(key, frame_id)
		if source != null:
			image.blit_rect(source, Rect2i(0, 0, TILE_SIZE, TILE_SIZE), key * TILE_SIZE)
	return image

func _layer_snapshot() -> Dictionary:
	var entries: Array = []
	for layer in layers:
		entries.append({"layer": layer, "name": layer.name, "visible": layer.visible, "opacity": layer.opacity, "sketch_visible": layer.sketch_visible, "sketch_opacity": layer.sketch_opacity,
			"paint_receives_light": layer.paint_receives_light, "line_receives_light": layer.line_receives_light,
			"relief_strength": layer.relief_strength, "specular_strength": layer.specular_strength,
			"specular_tint": layer.specular_tint, "specular_gloss": layer.specular_gloss})
	return {"entries": entries, "active": active_layer_id, "frame": active_frame()}

func _restore_layers(snapshot: Dictionary) -> void:
	var frame: Resource = snapshot.frame
	frame.layers.clear()
	for entry in snapshot.entries:
		var layer: Resource = entry.layer
		layer.name = entry.name
		layer.visible = entry.visible
		layer.opacity = entry.opacity
		layer.sketch_visible = entry.sketch_visible
		layer.sketch_opacity = entry.sketch_opacity
		layer.paint_receives_light = entry.paint_receives_light
		layer.line_receives_light = entry.line_receives_light
		layer.relief_strength = entry.relief_strength
		layer.specular_strength = entry.specular_strength
		layer.specular_tint = entry.specular_tint
		layer.specular_gloss = entry.specular_gloss
		frame.layers.append(layer)
	frame.active_layer_id = snapshot.active
	layers_changed.emit()
	animation_changed.emit()

func _record_layers(before: Dictionary, cost := 512) -> void:
	_record({"kind": "layers", "before": before, "after": _layer_snapshot(), "bytes": cost})
	layers_changed.emit()
	animation_changed.emit()

func set_light_reception(paint: bool, enabled: bool) -> void:
	var layer := active_layer()
	if not layer.reference_scene.is_empty():
		return
	var field := "paint_receives_light" if paint else "line_receives_light"
	if layer.get(field) != enabled:
		var before := _layer_snapshot()
		layer.set(field, enabled)
		_record_layers(before)
		lighting_changed.emit()

func set_surface_properties(properties: Dictionary) -> void:
	var layer := active_layer()
	if not layer.reference_scene.is_empty():
		return
	var before := _layer_snapshot()
	var changed := false
	for field in ["relief_strength", "specular_strength", "specular_tint", "specular_gloss"]:
		if not properties.has(field):
			continue
		var value: Variant = properties[field]
		if field == "specular_tint":
			if not value is Color:
				continue
			value = Color(value.to_html(false))
		else:
			if not (value is int or value is float) or not is_finite(value):
				continue
			value = clampf(value, 0.0, 32.0 if field == "relief_strength" else 1.0)
		if layer.get(field) != value:
			layer.set(field, value)
			changed = true
	if changed:
		_record_layers(before)

func replace_surface(layer: Resource, plane: String, tiles: Dictionary) -> void:
	if not Layer.SURFACE_PLANES.has(plane) or not layers.has(layer) or not layer.reference_scene.is_empty():
		return
	var previous: Dictionary = layer.plane_tiles(plane)
	var before := previous.duplicate()
	var after := tiles.duplicate()
	for key in previous:
		if not after.has(key):
			after[key] = null
	for key in tiles:
		if not before.has(key):
			before[key] = null
	if before.is_empty():
		return
	apply_patch(after, layer.id, active_frame_id, false, plane)
	record_stroke(before, after, layer.id, active_frame_id, false, plane)

func record_lighting_change(frame: Resource, before: Resource) -> void:
	var after: Resource = frame.lighting.copy() if frame.lighting != null else null
	if before == null and after == null:
		return
	if before != null and after != null and before.to_archive() == after.to_archive():
		return
	_record({"kind": "lighting", "frame": frame, "before": before, "after": after, "bytes": 4096})
	lighting_changed.emit()

func blocker_snapshot(frame: Resource) -> Array[Resource]:
	var copies: Array[Resource] = []
	for blocker in frame.shadow_blockers:
		copies.append(blocker.copy())
	return copies

func record_blocker_change(frame: Resource, before: Array[Resource]) -> void:
	var after := blocker_snapshot(frame)
	_record({"kind": "blockers", "frame": frame, "before": before, "after": after, "bytes": 4096})
	lighting_changed.emit()

func add_reference_layer() -> Resource:
	var layer := add_layer("Referência 3D", {}, ReferenceScene.starter())
	return layer

func duplicate_reference_layer() -> Resource:
	var layer := active_layer()
	if layer.reference_scene.is_empty():
		return null
	return add_layer((layer.name + " (cópia)").left(128), {}, layer.reference_scene, layer.visible, layer.opacity)

func change_reference(scene: Dictionary) -> bool:
	var layer := active_layer()
	if layer.reference_scene.is_empty() or not ReferenceScene.valid(scene):
		return false
	if layer.reference_scene != scene:
		var before: Dictionary = layer.reference_scene.duplicate(true)
		layer.replace_reference(scene)
		_record({"kind": "reference", "layer": layer, "before": before, "after": scene.duplicate(true),
			"bytes": JSON.stringify(before).length() + JSON.stringify(scene).length()})
		reference_changed.emit()
	return true

func add_layer(title := "", imported: Dictionary = {}, reference: Dictionary = {},
		layer_visible := true, layer_opacity := 1.0) -> Resource:
	if layers.size() >= MAX_LAYERS:
		return null
	if not reference.is_empty() and (not imported.is_empty() or not ReferenceScene.valid(reference)):
		return null
	var before := _layer_snapshot()
	if next_layer_id > 2147483647:
		next_layer_id = 1
	while _layer_id_exists(next_layer_id):
		next_layer_id += 1
	var layer := Layer.new(next_layer_id, title if not title.strip_edges().is_empty() else "Camada %d" % next_layer_id)
	layer.replace_reference(reference)
	layer.visible = layer_visible
	layer.opacity = layer_opacity
	next_layer_id += 1
	layer.tiles = imported
	layers.append(layer)
	active_layer_id = layer.id
	_record_layers(before, _tile_bytes(imported) + 512)
	return layer

func rename_layer(title: String) -> bool:
	var cleaned := title.strip_edges()
	if cleaned.is_empty() or cleaned.length() > 128:
		return false
	if active_layer().name != cleaned:
		var before := _layer_snapshot()
		active_layer().name = cleaned
		_record_layers(before)
	return true

func set_layer_visible(value: bool) -> void:
	if active_layer().visible != value:
		var before := _layer_snapshot()
		active_layer().visible = value
		_record_layers(before)

func set_sketch_visible(value: bool) -> void:
	if active_layer().sketch_visible != value:
		var before := _layer_snapshot()
		active_layer().sketch_visible = value
		_record_layers(before)

func set_sketch_opacity(value: float) -> void:
	if not is_finite(value):
		return
	value = clampf(value, 0, 1)
	if not is_equal_approx(active_layer().sketch_opacity, value):
		var before := _layer_snapshot()
		active_layer().sketch_opacity = value
		_record_layers(before)

func set_sketch_color(value: Color, current: bool) -> void:
	if not is_finite(value.r) or not is_finite(value.g) or not is_finite(value.b):
		return
	value = Color(clampf(value.r, 0, 1), clampf(value.g, 0, 1), clampf(value.b, 0, 1), 1)
	if value.is_equal_approx(current_sketch_color if current else other_sketch_color):
		return
	var before := _frames_snapshot()
	if current:
		current_sketch_color = value
	else:
		other_sketch_color = value
	_record_frames(before)

func set_all_sketches_visible(value: bool) -> void:
	if show_all_sketches != value:
		var before := _frames_snapshot()
		show_all_sketches = value
		_record_frames(before)

func set_layer_opacity(value: float) -> void:
	if not is_finite(value):
		return
	value = clampf(value, 0, 1)
	if not is_equal_approx(active_layer().opacity, value):
		var before := _layer_snapshot()
		active_layer().opacity = value
		_record_layers(before)

func move_layer(direction: int) -> void:
	var index := layers.find(active_layer())
	var destination := clampi(index + direction, 0, layers.size() - 1)
	if destination != index:
		var before := _layer_snapshot()
		var layer: Resource = layers.pop_at(index)
		layers.insert(destination, layer)
		_record_layers(before)

func delete_layer() -> bool:
	if layers.size() == 1:
		return false
	var before := _layer_snapshot()
	var index := layers.find(active_layer())
	var cost := _tile_bytes(active_layer().tiles) + _tile_bytes(active_layer().sketch_tiles) + _tile_bytes(active_layer().paint_tiles) + _tile_bytes(active_layer().shadow_tiles) + 512
	for plane in Layer.SURFACE_PLANES:
		cost += _tile_bytes(active_layer().plane_tiles(plane))
	active_layer().invalidate_reference()
	layers.remove_at(index)
	active_layer_id = layers[mini(index, layers.size() - 1)].id
	_record_layers(before, cost)
	return true

func _tile_bytes(patch: Dictionary) -> int:
	var cost := 0
	for image in patch.values():
		if image != null:
			cost += image.get_data().size()
	return cost

func apply_patch(patch: Dictionary, identifier: int, frame_id := -1, sketch := false, plane := "line") -> void:
	var layer := find_layer(identifier, frame_id)
	if layer == null or not layer.reference_scene.is_empty():
		return
	var target: Dictionary = layer.plane_tiles("sketch" if sketch else plane)
	for key in patch:
		if patch[key] == null:
			target.erase(key)
		else:
			target[key] = patch[key].duplicate()
	if not sketch and plane in Layer.SURFACE_PLANES:
		surface_changed.emit(patch.keys(), active_frame_id if frame_id < 0 else frame_id)
		return
	if not sketch:
		var frame := active_frame() if frame_id < 0 else find_frame(frame_id)
		frame.art_revision += 1
	if sketch:
		sketch_patch_changed.emit(patch.keys(), layer, active_frame_id if frame_id < 0 else frame_id)
	else:
		pixels_changed.emit(patch.keys())
	if not sketch and plane == "paint" and layer.visible and layer.opacity > 0 and frame_id in [-1, active_frame_id]:
		paint_changed.emit()
	animation_changed.emit()

func record_stroke(before: Dictionary, after: Dictionary, identifier := -1, frame_id := -1, sketch := false, plane := "line") -> void:
	if before.is_empty():
		return
	var target_frame := active_frame_id if frame_id < 0 else frame_id
	var target_layer := active_layer_id if identifier < 0 else identifier
	_record({"kind": "stroke", "sketch": sketch, "plane": plane, "frame": target_frame, "layer": target_layer,
		"before": before, "after": after, "bytes": _tile_bytes(before) + _tile_bytes(after)})
	if not sketch and plane in Layer.SURFACE_PLANES:
		return
	if not sketch:
		var frame := find_frame(target_frame)
		if frame != null:
			frame.art_revision += 1
	if not sketch and plane == "paint" and target_frame == active_frame_id:
		var layer := find_layer(target_layer)
		if layer != null and layer.visible and layer.opacity > 0:
			paint_changed.emit()
	animation_changed.emit()

func _record(entry: Dictionary) -> void:
	for future in redo_stack:
		history_bytes -= future.bytes
	redo_stack.clear()
	entry["before_state"] = state_id
	state_id = next_state_id
	next_state_id += 1
	entry["after_state"] = state_id
	undo_stack.append(entry)
	history_bytes += entry.bytes
	while undo_stack.size() > HISTORY_LIMIT or history_bytes > HISTORY_BYTES:
		history_bytes -= undo_stack.pop_front().bytes
	history_changed.emit()

func _apply_entry(entry: Dictionary, phase: String) -> void:
	if entry.kind == "layers":
		_restore_layers(entry[phase])
	elif entry.kind == "frames":
		_restore_frames(entry[phase])
	elif entry.kind == "lighting":
		var saved: Resource = entry[phase]
		entry.frame.lighting = saved.copy() if saved != null else null
		lighting_changed.emit()
	elif entry.kind == "reference":
		entry.layer.replace_reference(entry[phase])
		reference_changed.emit()
	elif entry.kind == "blockers":
		var frame: Resource = entry.frame
		frame.shadow_blockers.clear()
		for blocker in entry[phase]:
			frame.shadow_blockers.append(blocker.copy())
		lighting_changed.emit()
	else:
		apply_patch(entry[phase], entry.layer, entry.frame, entry.sketch, entry.get("plane", "line"))

func undo() -> void:
	if undo_stack.is_empty():
		return
	var entry: Dictionary = undo_stack.pop_back()
	_apply_entry(entry, "before")
	state_id = entry.before_state
	redo_stack.append(entry)
	history_changed.emit()

func redo() -> void:
	if redo_stack.is_empty():
		return
	var entry: Dictionary = redo_stack.pop_back()
	_apply_entry(entry, "after")
	state_id = entry.after_state
	undo_stack.append(entry)
	history_changed.emit()

func _layer_id_exists(identifier: int) -> bool:
	for frame in frames:
		if find_layer(identifier, frame.id) != null:
			return true
	return false

func _frames_snapshot() -> Dictionary:
	var entries: Array = []
	for frame in frames:
		entries.append({"frame": frame, "duration": frame.duration_ticks})
	return {"entries": entries, "active": active_frame_id, "fps": fps, "loop": loop, "show_all_sketches": show_all_sketches, "current_sketch_color": current_sketch_color, "other_sketch_color": other_sketch_color}

func _restore_frames(snapshot: Dictionary) -> void:
	frames.clear()
	for entry in snapshot.entries:
		entry.frame.duration_ticks = entry.duration
		frames.append(entry.frame)
	active_frame_id = snapshot.active
	fps = snapshot.fps
	loop = snapshot.loop
	show_all_sketches = snapshot.show_all_sketches
	current_sketch_color = snapshot.current_sketch_color
	other_sketch_color = snapshot.other_sketch_color
	layers_changed.emit()
	frames_changed.emit()
	animation_changed.emit()

func _record_frames(before: Dictionary, cost := 512) -> void:
	_record({"kind": "frames", "before": before, "after": _frames_snapshot(), "bytes": cost})
	layers_changed.emit()
	frames_changed.emit()
	animation_changed.emit()

func add_frame(duplicate_pixels := false) -> Resource:
	if frames.size() >= MAX_FRAMES:
		return null
	var before := _frames_snapshot()
	if next_frame_id > 2147483647:
		next_frame_id = 1
	while find_frame(next_frame_id) != null:
		next_frame_id += 1
	var frame := Frame.new(next_frame_id)
	next_frame_id += 1
	var source := active_frame()
	frame.duration_ticks = source.duration_ticks
	if duplicate_pixels:
		if source.lighting != null:
			frame.lighting = source.lighting.copy()
		for blocker in source.shadow_blockers:
			frame.shadow_blockers.append(blocker.copy())
	var cost := 512
	var copied_layer_ids: Dictionary = {}
	for original in source.layers:
		if next_layer_id > 2147483647:
			next_layer_id = 1
		while _layer_id_exists(next_layer_id):
			next_layer_id += 1
		var layer := Layer.new(next_layer_id, original.name)
		next_layer_id += 1
		layer.visible = original.visible
		layer.opacity = original.opacity
		layer.sketch_visible = original.sketch_visible
		layer.sketch_opacity = original.sketch_opacity
		layer.paint_receives_light = original.paint_receives_light
		layer.line_receives_light = original.line_receives_light
		layer.relief_strength = original.relief_strength
		layer.specular_tint = original.specular_tint
		layer.specular_strength = original.specular_strength
		layer.specular_gloss = original.specular_gloss
		if duplicate_pixels:
			layer.replace_reference(original.reference_scene)
			for key in original.tiles:
				layer.tiles[key] = original.tiles[key].duplicate()
			for plane in ["sketch", "paint", "shadow"] + Layer.SURFACE_PLANES:
				for key in original.plane_tiles(plane):
					layer.plane_tiles(plane)[key] = original.plane_tiles(plane)[key].duplicate()
			for plane in Layer.SURFACE_PLANES:
				cost += _tile_bytes(layer.plane_tiles(plane))
			cost += _tile_bytes(layer.tiles) + _tile_bytes(layer.sketch_tiles) + _tile_bytes(layer.paint_tiles) + _tile_bytes(layer.shadow_tiles)
		frame.layers.append(layer)
		copied_layer_ids[original.id] = layer.id
		if original.id == source.active_layer_id:
			frame.active_layer_id = layer.id
	for blocker in frame.shadow_blockers:
		if blocker.source_layer_id >= 0 and copied_layer_ids.has(blocker.source_layer_id):
			blocker.source_layer_id = copied_layer_ids[blocker.source_layer_id]
	var index := frames.find(source)
	frames.insert(index + 1, frame)
	active_frame_id = frame.id
	_record_frames(before, cost)
	return frame

func delete_frame() -> bool:
	if frames.size() == 1:
		return false
	var before := _frames_snapshot()
	var index := frames.find(active_frame())
	var cost := 512
	for layer in layers:
		layer.invalidate_reference()
		cost += _tile_bytes(layer.tiles) + _tile_bytes(layer.sketch_tiles) + _tile_bytes(layer.paint_tiles) + _tile_bytes(layer.shadow_tiles)
		for plane in Layer.SURFACE_PLANES:
			cost += _tile_bytes(layer.plane_tiles(plane))
	frames.remove_at(index)
	active_frame_id = frames[mini(index, frames.size() - 1)].id
	_record_frames(before, cost)
	return true

func move_frame(direction: int) -> void:
	var index := frames.find(active_frame())
	var destination := clampi(index + direction, 0, frames.size() - 1)
	if destination != index:
		var before := _frames_snapshot()
		var frame: Resource = frames.pop_at(index)
		frames.insert(destination, frame)
		_record_frames(before)

func set_duration(ticks: int) -> void:
	ticks = clampi(ticks, 1, 600)
	if active_frame().duration_ticks != ticks:
		var before := _frames_snapshot()
		active_frame().duration_ticks = ticks
		_record_frames(before)

func set_fps(value: int) -> void:
	value = clampi(value, 1, 120)
	if fps != value:
		var before := _frames_snapshot()
		fps = value
		_record_frames(before)

func set_loop(value: bool) -> void:
	if loop != value:
		var before := _frames_snapshot()
		loop = value
		_record_frames(before)

func total_ticks() -> int:
	var ticks := 0
	for frame in frames:
		ticks += frame.duration_ticks
	return ticks

func frame_at_tick(tick: float) -> Resource:
	var boundary := 0
	for frame in frames:
		boundary += frame.duration_ticks
		if tick < boundary:
			return frame
	return frames[-1]
