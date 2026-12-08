extends Control

const PerfTrace = preload("res://scripts/validation/performance_trace.gd")

signal cursor_moved(point: Vector2, inside: bool)
signal tool_mode_changed
signal view_changed
signal sketch_override_changed(active: bool)
signal temporary_eraser_changed(active: bool)
signal color_picked(color: Color)
signal picker_changed(active: bool)
signal picker_sample(image: Image, color: Color, point: Vector2i)
signal input_sample(info: Dictionary)
signal stroke_finished
const Region = preload("res://scripts/drawing/region.gd")
var area_held := false
var selection_held := false
var selection_drawing := false
var selection_path := PackedVector2Array()
var selection_travel := 0.0
var selection_start := Vector2.ZERO
var selection_subtract := false
var selection_before: Dictionary = {}
var last_selection_tap := -1000
var last_selection_point := Vector2.ZERO
var last_selection_before: Dictionary = {}
var bound_selection: RefCounted
var selection_textures: Dictionary = {}
var area_busy := false
var area_generation := 0
const Stroke = preload("res://scripts/drawing/stroke.gd")
const Shape = preload("res://scripts/drawing/shape.gd")
const Grid = preload("res://scripts/model/drawing_grid.gd")
# -1 draws freehand; otherwise a Shape.Kind placed by click and drag.
var shape_kind := -1
var shape_filled := false
var shaping := false
var shape_start := Vector2.ZERO
var shape_end := Vector2.ZERO
var shape_proportional := false
var shape_centered := false
var hover_point := Vector2.ZERO
var hovering := false
const Document = preload("res://scripts/model/drawing_document.gd")
var editing_enabled := true
var ctrl_held := false
var alt_held := false
var escape_held := false
var picker_dragging := false
var picker_point := Vector2i(-1, -1)
var shift_held := false
var tab_held := false
var preview_frame_id := -1
var onion_enabled := false
var onion_opacity := 0.25
var onion_textures: Dictionary = {}
var onion_context: Array = []
var brush_color := Color("293b69")
var brush_size := 20.0
var brush_opacity := 1.0
var eraser := false
var pressure_mode := 1
var pen_inverted := false
var side_button := false
var last_pressure := 0.0
var stroke: RefCounted
var stroke_has_samples := false
var stroke_pressure_seen := false
var textures: Dictionary = {}
var dirty_tiles: Dictionary = {}
var composite_images: Dictionary = {}
# Recent final-art tiles for the loupe, including misses over empty canvas.
const PICKER_CACHE_TILES := 64
var picker_tiles: Dictionary = {}
# Bound CPU images and GPU texture handles retained from playback.
const PREVIEW_CACHE_TILES := 512
var preview_cache: Dictionary = {}
var preview_cache_tiles := 0
const SKETCH_CACHE_TILES := 64
var sketch_prefix_cache: Dictionary = {}
var dirty_sketches: Dictionary = {}
var canvas_art_context: Array = []
var sketch_context: Dictionary = {}
const Blocker = preload("res://scripts/model/shadow_blocker.gd")
const Surface = preload("res://scripts/drawing/surface_maps.gd")
const ReferenceRender = preload("res://scripts/drawing/reference_render.gd")
const LightingView = preload("res://scripts/ui/lighting_view.gd")
const Lighting = preload("res://scripts/model/drawing_lighting.gd")
var lighting_view: SubViewport
var _reference_pending := false
var _reference_running := false
var _picker_lighting_revision := -1
var _picker_lighting_pixels: Image
var smudge_enabled := false
var smoothing_enabled := false
var smudge_size := 24.0
var smudge_strength := 0.65
var smudge_drag := 0.6
var brush_softness := 0.0
var relief_softness := 1.0
var relief_held := false
var normals_shortcut := false
var surface_channel := ""
var surface_level := 1.0
var surface_preview := false
var _surface_textures: Dictionary = {}
var editable_light_id := -1
var blocker_edit_index := -1
var blocker_drawing := false
var blocker_points := PackedVector2Array()
var blocker_alpha_preview: Array[PackedVector2Array] = []
var blocker_alpha_layer := -1
var _blocker_drag_frame: Resource
var _blocker_drag_index := -1
var _blocker_drag_vertex := -1
var _blocker_drag_origin := Vector2.ZERO
var _blocker_before: Array[Resource] = []
var _blocker_drag_changed := false
var _drag_light_frame: Resource
var _drag_light_before: Resource
var _drag_light: Dictionary = {}
const MIN_ZOOM := 0.05
const MAX_ZOOM := 16.0
var document: Resource
var zoom := 1.0
var offset := Vector2.ZERO
var fitting := true
var panning := false

func _ready() -> void:
	clip_contents = true
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_CROSS
	resized.connect(_on_resized)

func set_document(value: Resource) -> void:
	_finish_blocker_drag()
	cancel_blocker_outline()
	blocker_edit_index = -1
	_finish_light_drag()
	finish_stroke()
	_set_alt(false)
	_set_escape(false)
	if document != null:
		document.pixels_changed.disconnect(_pixels_changed)
		document.sketch_patch_changed.disconnect(_sketch_patch_changed)
		document.layers_changed.disconnect(_sync_layer_context)
		document.lighting_changed.disconnect(_lights_changed)
		document.reference_changed.disconnect(_reference_changed)
		document.reference_rendered.disconnect(_reference_rendered)
		document.surface_changed.disconnect(_surface_changed)
		document.frames_changed.disconnect(_sync_layer_context)
		document.animation_changed.disconnect(_animation_changed)
	document = value
	if lighting_view != null:
		remove_child(lighting_view)
		lighting_view.queue_free()
		lighting_view = null
		_picker_lighting_pixels = null
		_picker_lighting_revision = -1
	_clear_preview_cache()
	_bind_selection()
	textures.clear()
	composite_images.clear()
	picker_tiles.clear()
	sketch_prefix_cache.clear()
	dirty_sketches.clear()
	onion_textures.clear()
	onion_context.clear()
	dirty_tiles.clear()
	if document != null:
		document.pixels_changed.connect(_pixels_changed)
		document.sketch_patch_changed.connect(_sketch_patch_changed)
		document.layers_changed.connect(_sync_layer_context)
		document.lighting_changed.connect(_lights_changed)
		document.reference_changed.connect(_reference_changed)
		document.reference_rendered.connect(_reference_rendered)
		document.surface_changed.connect(_surface_changed)
		document.frames_changed.connect(_sync_layer_context)
		document.animation_changed.connect(_animation_changed)
		_layers_changed()
	else:
		canvas_art_context.clear()
		sketch_context.clear()
	fit_document()

func fit_document() -> void:
	fitting = true
	if document != null:
		var available := (size - Vector2(64, 64)).max(Vector2.ONE)
		var dimensions := Vector2(document.dimensions)
		zoom = clampf(minf(available.x / dimensions.x, available.y / dimensions.y), MIN_ZOOM, MAX_ZOOM)
		center_document()
	refresh()

func center_document() -> void:
	offset = (size - Vector2(document.dimensions) * zoom) / 2.0

func actual_size() -> void:
	if document == null:
		return
	fitting = false
	zoom = 1.0
	center_document()
	refresh()

func zoom_at(point: Vector2, factor: float) -> void:
	if document == null:
		return
	fitting = false
	var document_point := (point - offset) / zoom
	zoom = clampf(zoom * factor, MIN_ZOOM, MAX_ZOOM)
	offset = point - document_point * zoom
	refresh()

func pan(delta: Vector2) -> void:
	if document == null:
		return
	fitting = false
	offset += delta
	refresh()

func refresh() -> void:
	queue_redraw()
	view_changed.emit()

func _on_resized() -> void:
	if fitting:
		fit_document()
	else:
		refresh()

func _art_context() -> Array:
	var frame: Resource = document.active_frame() if preview_frame_id < 0 else document.find_frame(preview_frame_id)
	var context: Array = [frame]
	for layer in document._frame_layers(preview_frame_id):
		context.append([layer, layer.visible, layer.opacity, layer.paint_receives_light, layer.line_receives_light,
			layer.relief_strength, layer.specular_strength, layer.specular_tint, layer.specular_gloss])
	return context

func _sketch_context() -> Dictionary:
	var context := {}
	for layer in document._frame_layers(preview_frame_id):
		if document.sketch_is_visible(layer, ctrl_held):
			context[layer] = [document.sketch_color_for_layer(layer, preview_frame_id),
				document.sketch_opacity_for_layer(layer, preview_frame_id)]
	return context

func _sync_layer_context() -> void:
	_surface_textures.clear()
	_request_reference_render()
	if document == null:
		return
	_clear_preview_cache()
	if _art_context() != canvas_art_context:
		_layers_changed()
		return
	var next := _sketch_context()
	for layer in document._frame_layers(preview_frame_id):
		if next.get(layer) == sketch_context.get(layer):
			continue
		if lighting_view != null:
			lighting_view.invalidate(layer.sketch_tiles.keys())
		for key in layer.sketch_tiles:
			sketch_prefix_cache.erase(key)
			dirty_sketches.erase(Vector3i(layer.id, key.x, key.y))
			dirty_tiles[key] = true
	sketch_context = next
	_bind_selection()
	queue_redraw()

func _layers_changed(mark_dirty := true) -> void:
	_request_reference_render()
	_bind_selection()
	if document == null:
		return
	canvas_art_context = _art_context()
	sketch_context = _sketch_context()
	if lighting_view != null:
		lighting_view.reset()
	textures.clear()
	composite_images.clear()
	picker_tiles.clear()
	sketch_prefix_cache.clear()
	dirty_sketches.clear()
	dirty_tiles.clear()
	if mark_dirty:
		_pixels_changed(document.composite_keys(preview_frame_id, true, ctrl_held), true)
	else:
		queue_redraw()

func set_surface_channel(channel: String, preview: bool) -> void:
	finish_stroke()
	surface_channel = channel
	surface_preview = preview
	_surface_textures.clear()
	tool_mode_changed.emit()
	queue_redraw()

func _surface_changed(keys: Array, frame_id: int) -> void:
	var visible_frame: int = document.active_frame_id if preview_frame_id < 0 else preview_frame_id
	if frame_id != visible_frame:
		return
	var affected: Dictionary = {}
	for key in keys:
		for direction in Surface.NEIGHBORS:
			affected[key + direction] = true
	for key in affected:
		_surface_textures.erase(key)
	if lighting_view != null:
		lighting_view.invalidate(affected.keys())
	queue_redraw()

func _reference_changed() -> void:
	_clear_preview_cache()
	_layers_changed()

func _reference_rendered(keys: Array, frame_id: int) -> void:
	var shown: int = document.active_frame_id if preview_frame_id < 0 else preview_frame_id
	if shown == frame_id:
		_pixels_changed(keys)

func _request_reference_render() -> void:
	if document == null or DisplayServer.get_name() == "headless":
		return
	var frame: Resource = document.active_frame() if preview_frame_id < 0 else document.find_frame(preview_frame_id)
	if frame == null or not document.frame_has_references(frame):
		return
	_reference_pending = true
	if not _reference_running:
		_reference_running = true
		_prepare_references.call_deferred()

func _prepare_references() -> void:
	while _reference_pending and document != null:
		_reference_pending = false
		var target := document
		var frame: Resource = target.active_frame() if preview_frame_id < 0 else target.find_frame(preview_frame_id)
		if frame != null:
			await ReferenceRender.prepare_frame(target, frame, get_tree())
	_reference_running = false

func _lights_changed() -> void:
	queue_redraw()

func _animation_changed() -> void:
	_clear_preview_cache()
	_sync_onion_context()
	queue_redraw()

func _clear_preview_cache() -> void:
	preview_cache.clear()
	preview_cache_tiles = 0

func show_frame(identifier: int) -> void:
	if preview_frame_id == identifier and identifier >= 0:
		return
	if preview_frame_id >= 0 and dirty_sketches.is_empty() and composite_images.size() <= PREVIEW_CACHE_TILES:
		while preview_cache_tiles + composite_images.size() > PREVIEW_CACHE_TILES or preview_cache.size() >= 12:
			var oldest: int = preview_cache.keys()[0]
			preview_cache_tiles -= preview_cache[oldest].images.size()
			preview_cache.erase(oldest)
		preview_cache[preview_frame_id] = {"images": composite_images, "textures": textures, "dirty": dirty_tiles}
		preview_cache_tiles += composite_images.size()
		composite_images = {}
		textures = {}
		dirty_tiles = {}
	preview_frame_id = identifier
	if preview_cache.has(identifier):
		var cached: Dictionary = preview_cache[identifier]
		preview_cache_tiles -= cached.images.size()
		preview_cache.erase(identifier)
		_layers_changed(false)
		composite_images = cached.images
		textures = cached.textures
		dirty_tiles = cached.dirty
	else:
		_layers_changed()

func _sketch_patch_changed(keys: Array, layer: Resource, frame_id: int) -> void:
	_clear_preview_cache()
	var shown: int = document.active_frame_id if preview_frame_id < 0 else preview_frame_id
	if frame_id != shown or not document.sketch_is_visible(layer, ctrl_held):
		return
	if lighting_view != null:
		lighting_view.invalidate(keys)
	for key in keys:
		var prefix: Dictionary = sketch_prefix_cache.get(key, {})
		if not prefix.is_empty() and prefix.layer == layer and layer.sketch_tiles.has(key):
			dirty_sketches[Vector3i(layer.id, key.x, key.y)] = true
		else:
			if prefix.get("layer") != layer:
				sketch_prefix_cache.erase(key)
			dirty_tiles[key] = true
	queue_redraw()

func _pixels_changed(keys: Array, invalidate_all := false) -> void:
	if lighting_view != null:
		if not invalidate_all and stroke != null and stroke.modified_bounds.has_area():
			for key in keys:
				var damage: Rect2i = stroke.modified_bounds if stroke.before.get(key) != null else Rect2i()
				lighting_view.invalidate([key], damage)
		else:
			lighting_view.invalidate(keys)
	if not invalidate_all and not keys.is_empty():
		_clear_preview_cache()
	if not invalidate_all and stroke != null and stroke.plane == "sketch":
		for key in keys:
			var cache_key := Vector3i(stroke.layer.id, key.x, key.y)
			var damage: Variant = true
			if stroke.modified_bounds.has_area():
				var tile := Rect2i(key * Document.TILE_SIZE, Vector2i.ONE * Document.TILE_SIZE)
				damage = stroke.modified_bounds.intersection(tile)
				damage.position -= tile.position
			if dirty_sketches.has(cache_key):
				var old: Variant = dirty_sketches[cache_key]
				damage = old.merge(damage) if old is Rect2i and damage is Rect2i else true
			dirty_sketches[cache_key] = damage
		queue_redraw()
		return
	for key in keys:
		picker_tiles.erase(key)
		sketch_prefix_cache.erase(key)
	var partial: bool = not invalidate_all and stroke != null and stroke.modified_bounds.has_area()
	var affected := Rect2i()
	if partial:
		affected = stroke.modified_bounds
		if stroke.plane == "shadow":
			var side := maxi(affected.size.x, affected.size.y)
			affected = Rect2i(affected.position - (Vector2i(side, side) - affected.size) / 2, Vector2i(side, side))
	for key in keys:
		if not partial or (dirty_tiles.has(key) and dirty_tiles[key] is bool):
			dirty_tiles[key] = true
		else:
			var tile := Rect2i(key * Document.TILE_SIZE, Vector2i.ONE * Document.TILE_SIZE)
			var region := affected.intersection(tile)
			if region.has_area():
				region.position -= tile.position
				dirty_tiles[key] = dirty_tiles[key].merge(region) if dirty_tiles.has(key) else region
	queue_redraw()

func _set_ctrl(value: bool) -> void:
	if ctrl_held == value:
		return
	ctrl_held = value
	if stroke != null:
		var point: Vector2 = stroke.previous
		finish_stroke()
		_start_stroke(point)
	# Ctrl changes only visibility now; visible references retain their opacity.
	if document != null and not document.show_all_sketches:
		for layer in document._frame_layers(preview_frame_id):
			if not layer.sketch_visible:
				_clear_preview_cache()
				_layers_changed()
				break
	queue_redraw()
	sketch_override_changed.emit(ctrl_held)
	tool_mode_changed.emit()

func _set_escape(value: bool) -> void:
	if escape_held == value:
		return
	escape_held = value
	if stroke != null:
		var point: Vector2 = stroke.previous
		finish_stroke()
		_start_stroke(point)
	temporary_eraser_changed.emit(escape_held)
	if relief_held:
		tool_mode_changed.emit()

func _tools_available() -> bool:
	if document == null or not editing_enabled or area_busy:
		return false
	var focus := get_viewport().gui_get_focus_owner()
	if focus is LineEdit or focus is TextEdit:
		return false
	for popup in get_tree().root.find_children("*", "Window", true, false):
		if popup.visible and (popup is AcceptDialog or popup is Popup) and not popup.is_ancestor_of(self):
			return false
	return true

func _set_alt(value: bool) -> void:
	value = value and _tools_available()
	if alt_held == value:
		return
	finish_stroke()
	alt_held = value
	picker_dragging = false
	mouse_default_cursor_shape = Control.CURSOR_CROSS
	picker_changed.emit(value)
	tool_mode_changed.emit()
	if value:
		_update_picker((get_local_mouse_position() - offset) / zoom, false)

func _lit_picker_pixels() -> Image:
	var channel_preview := normals_shortcut or (surface_preview and not _active_surface_channel().is_empty())
	if lighting_view == null or DisplayServer.get_name() == "headless" or channel_preview:
		_picker_lighting_pixels = null
		_picker_lighting_revision = -1
		return null
	if _picker_lighting_revision != lighting_view.revision:
		_picker_lighting_pixels = lighting_view.get_texture().get_image()
		_picker_lighting_revision = lighting_view.revision
	return _picker_lighting_pixels

func _sample_lit(image: Image, point: Vector2i) -> Color:
	var spot := Vector2i(to_screen(Vector2(point) + Vector2(0.5, 0.5)).floor())
	if Rect2i(Vector2i.ZERO, image.get_size()).has_point(spot):
		return image.get_pixelv(spot)
	return Color.TRANSPARENT

func _update_picker(point: Vector2, choose: bool) -> void:
	var picker_started := PerfTrace.begin()
	picker_point = Vector2i(point.floor())
	if document == null:
		return
	var image := Image.create(48, 32, false, Image.FORMAT_RGBA8)
	var tile_cache: Dictionary = {}
	var sample_started := PerfTrace.begin()
	var illuminated := _lit_picker_pixels()
	var color: Color = _sample_lit(illuminated, picker_point) if illuminated != null else document.get_pixel(picker_point)
	PerfTrace.end("picker_sample", sample_started)
	for y in range(32):
		for x in range(48):
			var absolute := picker_point + Vector2i(x - 24, y - 16)
			var sample := Color.TRANSPARENT
			if document.contains_pixel(absolute) and illuminated != null:
				sample = _sample_lit(illuminated, absolute)
			elif document.contains_pixel(absolute):
				var key := Vector2i(absolute.x / 64, absolute.y / 64)
				if not tile_cache.has(key):
					if not picker_tiles.has(key):
						if picker_tiles.size() >= PICKER_CACHE_TILES:
							picker_tiles.erase(picker_tiles.keys()[0])
						picker_tiles[key] = document.composite_tile(key)
						PerfTrace.count("picker_tile_compositions")
					tile_cache[key] = picker_tiles[key]
				if tile_cache[key] != null:
					sample = tile_cache[key].get_pixel(absolute.x % 64, absolute.y % 64)
			var background := Color("a0a7b4") if (x / 4 + y / 4) % 2 == 0 else Color("d0d4dc")
			image.set_pixel(x, y, background.blend(sample))
	# A one-source-pixel crosshair remains crisp at the fixed 4x display scale.
	for i in range(-3, 4):
		if absi(i) > 1:
			image.set_pixel(24 + i, 16, Color.WHITE)
			image.set_pixel(24, 16 + i, Color.BLACK)
	picker_sample.emit(image, color, picker_point)
	PerfTrace.end("picker", picker_started)
	if choose and document.contains_pixel(picker_point) and color.a > 0:
		brush_color = Color(color.r, color.g, color.b, 1)
		color_picked.emit(brush_color)

func _set_plane_modifier(value: bool, shadow: bool) -> void:
	if (tab_held if shadow else shift_held) == value:
		return
	if shadow:
		tab_held = value
	else:
		shift_held = value
	tool_mode_changed.emit()
	if stroke != null:
		var point: Vector2 = stroke.previous
		finish_stroke()
		_start_stroke(point)

func _set_relief_shortcut(value: bool) -> void:
	if relief_held == value:
		return
	var active_stroke := stroke != null
	var point := Vector2.ZERO
	if active_stroke:
		point = stroke.previous
	finish_stroke()
	relief_held = value
	_surface_textures.clear()
	if active_stroke:
		_start_stroke(point)
	tool_mode_changed.emit()
	queue_redraw()

func _active_surface_channel() -> String:
	if relief_held or ((smudge_enabled or smoothing_enabled) and (normals_shortcut or surface_channel == "normal")):
		return "height"
	return surface_channel

func get_brush_softness() -> float:
	return relief_softness if _active_surface_channel() == "height" else brush_softness

func set_brush_softness(value: float) -> void:
	if _active_surface_channel() == "height":
		relief_softness = value
	else:
		brush_softness = value

func _display_surface_channel() -> String:
	if normals_shortcut:
		return "normal"
	return "height" if relief_held else surface_channel

func set_normals_shortcut(value: bool) -> void:
	if normals_shortcut == value:
		return
	normals_shortcut = value
	_surface_textures.clear()
	tool_mode_changed.emit()
	queue_redraw()

func _erasing() -> bool:
	return (eraser and not relief_held) or escape_held or pen_inverted or side_button

func _start_stroke(point: Vector2) -> void:
	if document == null or not editing_enabled or alt_held or area_busy or not document.active_layer().reference_scene.is_empty():
		return
	if (ctrl_held or document.active_layer().visible) and Rect2(Vector2.ZERO, Vector2(document.dimensions)).has_point(point):
		var channel := _active_surface_channel()
		var erasing := _erasing()
		var smudging := smudge_enabled and not erasing
		var smoothing := smoothing_enabled and not erasing
		var size_px := smudge_size if smudging else brush_size
		var opacity := smudge_strength if smudging else brush_opacity
		var drag := smudge_drag if smudging else 0.0
		if not channel.is_empty():
			if channel == "normal" or not document.active_layer().visible:
				return
			var value := Color(surface_level, surface_level, surface_level)
			stroke = Stroke.new(document, point, value, size_px, opacity,
				erasing, pressure_mode, false, channel, get_brush_softness(), drag, smoothing)
		else:
			stroke = Stroke.new(document, point, brush_color, size_px, opacity,
				erasing, pressure_mode, ctrl_held, "shadow" if tab_held else ("paint" if shift_held else "line"),
				get_brush_softness(), drag, smoothing)
		stroke.close_paint_loop = not (smudge_enabled or smoothing_enabled or erasing)
		stroke_has_samples = false

func _effective_pressure() -> float:
	# A pen returning to zero is lifting; only mouse-only strokes use full pressure.
	return last_pressure if last_pressure > 0 or stroke_pressure_seen else 1.0

func _sample_motion(event: InputEventMouseMotion) -> void:
	last_pressure = event.pressure
	if stroke != null and event.pressure > 0:
		stroke_pressure_seen = true
	pen_inverted = event.pen_inverted
	input_sample.emit({"kind": "motion", "pressure": event.pressure,
		"tilt_x": event.tilt.x, "tilt_y": event.tilt.y,
		"inverted": event.pen_inverted, "contact": bool(event.button_mask & MOUSE_BUTTON_MASK_LEFT)})

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			stroke_pressure_seen = false
		if event.pressed:
			grab_focus()
		_set_ctrl(event.ctrl_pressed or ctrl_held)
		_set_alt(event.alt_pressed or alt_held)
		_set_plane_modifier(event.shift_pressed or shift_held, false)
		input_sample.emit({"kind": "button", "button": event.button_index, "pressed": event.pressed})
		if event.button_index == MOUSE_BUTTON_RIGHT:
			side_button = event.pressed
			accept_event()
		elif event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
			if stroke == null and not shaping:
				zoom_at(event.position, 1.15)
			accept_event()
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
			if stroke == null and not shaping:
				zoom_at(event.position, 1.0 / 1.15)
			accept_event()
		elif event.button_index == MOUSE_BUTTON_MIDDLE:
			finish_stroke()
			panning = event.pressed
			accept_event()
		elif event.button_index == MOUSE_BUTTON_LEFT and event.pressed and alt_held:
			picker_dragging = true
			_update_picker((event.position - offset) / zoom, true)
			accept_event()
		elif event.button_index == MOUSE_BUTTON_LEFT and event.pressed and document != null and editing_enabled and not area_busy:
			var point: Vector2 = (event.position - offset) / zoom
			if relief_held:
				_start_stroke(point)
			elif selection_held and document.contains_pixel(Vector2i(point.floor())):
				if event.double_click or (Time.get_ticks_msec() - last_selection_tap < 350 and point.distance_to(last_selection_point) * zoom < 12):
					if not last_selection_before.is_empty():
						bound_selection.restore(last_selection_before)
					last_selection_before = {}
					last_selection_tap = -1000
					_run_area(point, true)
				else:
					_begin_selection(point)
			elif not document.active_layer().reference_scene.is_empty():
				pass
			elif not surface_channel.is_empty():
				_start_stroke(point)
			elif area_held:
				_run_area(point, false)
			elif shape_kind >= 0 and (ctrl_held or document.active_layer().visible) and Rect2(Vector2.ZERO, Vector2(document.dimensions)).has_point(point):
				_begin_shape(point, event)
			else:
				_start_stroke(point)
			accept_event()
	elif event is InputEventMouseMotion:
		_sample_motion(event)
		_hover((event.position - offset) / zoom)
		if panning:
			pan(event.relative)
			accept_event()

func _notification_mouse_exit() -> void:
	hovering = false
	cursor_moved.emit(hover_point, false)
	queue_redraw()

func _hover(point: Vector2) -> void:
	hover_point = point
	hovering = true
	cursor_moved.emit(point, document != null and Rect2(Vector2.ZERO, Vector2(document.dimensions)).has_point(point))
	if document != null and (document.grid.visible or (document.grid.magnet and shape_kind >= 0)):
		queue_redraw()

func snap_point(point: Vector2) -> Vector2:
	if document == null or not document.grid.magnet:
		return point
	return document.grid.snap(point)

func _begin_shape(point: Vector2, _event: InputEventWithModifiers) -> void:
	shaping = true
	shape_start = snap_point(point)
	shape_end = shape_start
	queue_redraw()

func _update_shape(point: Vector2, _event: InputEventWithModifiers) -> void:
	shape_end = snap_point(point)
	queue_redraw()

func current_shape() -> PackedVector2Array:
	return Shape.points(shape_kind, shape_start, shape_end, shape_proportional, shape_centered)

func cancel_shape() -> void:
	if shaping:
		shaping = false
		queue_redraw()

func _commit_shape() -> void:
	if not shaping:
		return
	shaping = false
	if document != null and Shape.draw(document, shape_kind, current_shape(), brush_color, brush_size, brush_opacity, _erasing(), shape_filled, ctrl_held, "shadow" if tab_held else ("paint" if shift_held else "line")):
		stroke_finished.emit()
	queue_redraw()

func finish_stroke() -> void:
	_finish_blocker_drag()
	_finish_light_drag()
	area_generation += 1
	if area_busy:
		area_busy = false
		tool_mode_changed.emit()
	_finish_selection()
	cancel_shape()
	if stroke == null:
		return
	if not stroke_has_samples:
		stroke.add_point(stroke.previous, _effective_pressure(), true)
	stroke.finish()
	stroke = null
	stroke_has_samples = false
	stroke_finished.emit()

func _input(event: InputEvent) -> void:
	if not relief_held and (_blocker_input(event) or _light_input(event)):
		get_viewport().set_input_as_handled()
		return
	if area_busy and event is InputEventKey and event.keycode == KEY_ESCAPE and event.pressed:
		finish_stroke()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and (event.keycode == KEY_CAPSLOCK or event.physical_keycode == KEY_CAPSLOCK):
		if event.pressed and not event.echo and _tools_available():
			set_normals_shortcut(not normals_shortcut)
			get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and (event.keycode == KEY_Q or event.physical_keycode == KEY_Q):
		if not event.echo:
			var was_held := relief_held
			_set_relief_shortcut(event.pressed and _tools_available()
				and not event.ctrl_pressed and not event.alt_pressed and not event.meta_pressed)
			if was_held or relief_held:
				get_viewport().set_input_as_handled()
		elif relief_held:
			get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.keycode in [KEY_A, KEY_S] and not event.echo:
		var available: bool = _tools_available() and not event.ctrl_pressed and not event.alt_pressed and not event.meta_pressed
		var value: bool = event.pressed and available
		if event.keycode == KEY_A:
			if area_held != value:
				if not area_busy:
					finish_stroke()
				area_held = value
		else:
			if selection_held != value:
				if not area_busy:
					finish_stroke()
				selection_held = value
		tool_mode_changed.emit()
		if value:
			get_viewport().set_input_as_handled()
	if selection_drawing:
		if event is InputEventMouseMotion:
			if event.button_mask & MOUSE_BUTTON_MASK_LEFT:
				_sample_motion(event)
				_extend_selection((event.position - global_position - offset) / zoom)
			else:
				_finish_selection()
			get_viewport().set_input_as_handled()
			return
		elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
			_finish_selection()
			get_viewport().set_input_as_handled()
			return
	if shaping and event is InputEventKey and event.keycode == KEY_ESCAPE and event.pressed:
		cancel_shape()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey:
		if event.keycode == KEY_ESCAPE or event.physical_keycode == KEY_ESCAPE:
			var was_erasing := escape_held
			_set_escape(event.pressed and _tools_available())
			if escape_held or was_erasing:
				get_viewport().set_input_as_handled()
		var is_shift: bool = event.keycode == KEY_SHIFT or event.physical_keycode == KEY_SHIFT
		_set_plane_modifier(event.pressed if is_shift else event.shift_pressed, false)
		if event.keycode == KEY_TAB or event.physical_keycode == KEY_TAB:
			_set_plane_modifier(event.pressed, true)
			if has_focus():
				get_viewport().set_input_as_handled()
		var is_control: bool = event.keycode == KEY_CTRL or event.physical_keycode == KEY_CTRL
		_set_ctrl(event.pressed if is_control else event.ctrl_pressed)
		var is_alt: bool = event.keycode == KEY_ALT or event.physical_keycode == KEY_ALT
		_set_alt(event.pressed if is_alt else event.alt_pressed)
	elif event is InputEventMouse:
		if event.shift_pressed:
			_set_plane_modifier(true, false)
		if event.ctrl_pressed:
			_set_ctrl(true)
		if event.alt_pressed:
			_set_alt(true)
	if shaping and not alt_held:
		if event is InputEventMouseMotion:
			if not (event.button_mask & MOUSE_BUTTON_MASK_LEFT):
				_commit_shape()
			else:
				_sample_motion(event)
				var point: Vector2 = (event.position - global_position - offset) / zoom
				_hover(point)
				_update_shape(point, event)
			get_viewport().set_input_as_handled()
			return
		elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
			_update_shape((event.position - global_position - offset) / zoom, event)
			_commit_shape()
			get_viewport().set_input_as_handled()
			return
	if alt_held and event is InputEventMouseMotion:
		_update_picker((event.position - global_position - offset) / zoom, picker_dragging)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and stroke != null:
		if not (event.button_mask & MOUSE_BUTTON_MASK_LEFT):
			finish_stroke()
			stroke_pressure_seen = false
			last_pressure = 0
			return
		var input_started := PerfTrace.begin()
		_sample_motion(event)
		PerfTrace.end("motion_sampling", input_started)
		if not stroke_has_samples:
			stroke.set_erasing(_erasing())
		stroke.add_point((event.position - global_position - offset) / zoom, _effective_pressure(), not stroke_has_samples)
		stroke_has_samples = true
		PerfTrace.end("motion_dispatch", input_started)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and not event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			picker_dragging = false
			if stroke != null:
				finish_stroke()
			stroke_pressure_seen = false
			last_pressure = 0
			panning = false
		elif event.button_index == MOUSE_BUTTON_MIDDLE:
			panning = false
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			side_button = false

func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT:
		_notification_mouse_exit()
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_finish_light_drag()
		finish_stroke()
		area_held = false
		selection_held = false
		tool_mode_changed.emit()
		_set_ctrl(false)
		_set_alt(false)
		_set_relief_shortcut(false)
		_set_escape(false)
		_set_plane_modifier(false, false)
		_set_plane_modifier(false, true)
		panning = false
		side_button = false
		last_pressure = 0.0
		stroke_pressure_seen = false

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("171c26"))
	if document == null:
		return
	var page := Rect2(offset, Vector2(document.dimensions) * zoom)
	draw_rect(Rect2(page.position + Vector2(5, 7), page.size), Color(0, 0, 0, 0.3))
	# Only paint visible squares; cost depends on viewport, not document dimensions.
	var visible := page.intersection(Rect2(Vector2.ZERO, size))
	var tile := 16.0
	var start := ((visible.position - offset) / tile).floor()
	var end := ((visible.end - offset) / tile).ceil()
	for y in range(int(start.y), int(end.y)):
		for x in range(int(start.x), int(end.x)):
			var square := Rect2(offset + Vector2(x, y) * tile, Vector2.ONE * tile).intersection(page)
			var color := Color("d6d8de") if (x + y) % 2 == 0 else Color("b8bdc8")
			draw_rect(square, color)
	if onion_enabled and editing_enabled:
		_draw_onion(visible)
	if (normals_shortcut or not _draw_surface_channel(visible)) and not _draw_lighting(visible):
		_update_composites(visible)
		for key in textures:
			var tile_rect := Rect2(offset + Vector2(key * Document.TILE_SIZE) * zoom, Vector2.ONE * Document.TILE_SIZE * zoom)
			if tile_rect.intersects(visible):
				draw_texture_rect(textures[key], tile_rect, false)
	if normals_shortcut:
		_draw_surface_channel(visible)
	if document.grid.visible and editing_enabled:
		_draw_grid(visible)
	if editing_enabled:
		_draw_selection(visible)
		_draw_light_handle()
		_draw_blocker_outline()
	draw_rect(page, Color("78859d"), false, 1.0)
	if shaping:
		_draw_shape_preview()
	elif hovering and editing_enabled and shape_kind >= 0 and document.grid.magnet:
		var marker := offset + snap_point(hover_point) * zoom
		draw_arc(marker, 5, 0, TAU, 16, Color("ff8a3d"), 2.0, true)

func cancel_blocker_outline() -> void:
	if blocker_drawing or not blocker_alpha_preview.is_empty():
		blocker_drawing = false
		blocker_points.clear()
		blocker_alpha_preview.clear()
		blocker_alpha_layer = -1
		queue_redraw()

func accept_blocker_outline() -> bool:
	if (not blocker_drawing and blocker_alpha_preview.is_empty()) or not editing_enabled or document == null:
		return false
	var frame: Resource = document.active_frame()
	var outlines: Array[PackedVector2Array] = []
	if blocker_drawing:
		outlines.append(blocker_points)
	else:
		outlines = blocker_alpha_preview
	var additions: Array[Resource] = []
	var total := 0
	for item in frame.shadow_blockers:
		total += item.vertices.size()
	for outline in outlines:
		total += outline.size()
		var blocker := Blocker.new()
		if total > Blocker.MAX_TOTAL_VERTICES or not blocker.set_outline(outline):
			return false
		blocker.source_layer_id = -1 if blocker_drawing else blocker_alpha_layer
		additions.append(blocker)
	var before: Array[Resource] = document.blocker_snapshot(frame)
	frame.shadow_blockers.append_array(additions)
	blocker_edit_index = frame.shadow_blockers.size() - 1
	cancel_blocker_outline()
	document.record_blocker_change(frame, before)
	return true

func _selected_blocker() -> Resource:
	if document == null:
		return null
	var frame: Resource = document.active_frame()
	if blocker_edit_index < 0 or blocker_edit_index >= frame.shadow_blockers.size():
		return null
	return frame.shadow_blockers[blocker_edit_index]

func _draw_blocker_outline() -> void:
	if not blocker_alpha_preview.is_empty():
		for outline in blocker_alpha_preview:
			var preview := PackedVector2Array()
			for point in outline:
				preview.append(to_screen(point))
			preview.append(preview[0])
			draw_polyline(preview, Color("a5eddd"), 2.0, true)
		return
	var blocker := _selected_blocker()
	var outline := blocker_points
	if not blocker_drawing:
		if blocker == null:
			return
		outline = blocker.vertices
	var screen := PackedVector2Array()
	for point in outline:
		screen.append(to_screen(point))
	if not blocker_drawing and not screen.is_empty():
		screen.append(screen[0])
	if screen.size() > 1:
		draw_polyline(screen, Color("ffa7ca"), 2.0, true)
	for point in screen:
		draw_circle(point, 4.0, Color("ffa7ca"))

func _blocker_input(event: InputEvent) -> bool:
	if (blocker_drawing or not blocker_alpha_preview.is_empty()) and event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		cancel_blocker_outline()
		return true
	if not event is InputEventMouse or document == null:
		return false
	var point: Vector2 = event.position - global_position
	var local := (point - offset) / zoom
	if _blocker_drag_frame != null:
		if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
			var source := _blocker_before[_blocker_drag_index]
			var next: PackedVector2Array = source.vertices.duplicate()
			if _blocker_drag_vertex >= 0:
				next[_blocker_drag_vertex] += local - _blocker_drag_origin
			else:
				for index in range(next.size()):
					next[index] += local - _blocker_drag_origin
			var blocker: Resource = _blocker_drag_frame.shadow_blockers[_blocker_drag_index]
			if next != blocker.vertices and blocker.set_outline(next):
				_blocker_drag_changed = next != source.vertices
				queue_redraw()
			return true
		if (event is InputEventMouseMotion
			or (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed)):
			_finish_blocker_drag()
			return true
		return false
	if not event is InputEventMouseButton or not event.pressed or not _tools_available():
		return false
	if not Rect2(Vector2.ZERO, size).has_point(point):
		return false
	if blocker_drawing:
		if event.button_index == MOUSE_BUTTON_RIGHT:
			accept_blocker_outline()
			return true
		if event.button_index == MOUSE_BUTTON_LEFT:
			if blocker_points.size() >= 3 and to_screen(blocker_points[0]).distance_to(point) <= 10.0:
				accept_blocker_outline()
			elif blocker_points.size() < Blocker.MAX_VERTICES and document.contains_pixel(Vector2i(local.floor())):
				blocker_points.append(local)
				queue_redraw()
			return true
		return false
	var blocker := _selected_blocker()
	if blocker == null or event.alt_pressed or event.ctrl_pressed or stroke != null:
		return false
	var vertex := -1
	for index in range(blocker.vertices.size()):
		if to_screen(blocker.vertices[index]).distance_to(point) <= 9.0:
			vertex = index
			break
	var frame: Resource = document.active_frame()
	if event.button_index == MOUSE_BUTTON_RIGHT and vertex >= 0:
		var before: Array[Resource] = document.blocker_snapshot(frame)
		if blocker.remove_vertex(vertex):
			document.record_blocker_change(frame, before)
		return true
	if event.button_index != MOUSE_BUTTON_LEFT:
		return false
	if event.double_click and vertex < 0:
		var total := 0
		for item in frame.shadow_blockers:
			total += item.vertices.size()
		if total < Blocker.MAX_TOTAL_VERTICES:
			for edge in range(blocker.vertices.size()):
				var a: Vector2 = blocker.vertices[edge]
				var b: Vector2 = blocker.vertices[(edge + 1) % blocker.vertices.size()]
				var nearest := Geometry2D.get_closest_point_to_segment(local, a, b)
				if nearest.distance_to(local) * zoom <= 9.0:
					var before: Array[Resource] = document.blocker_snapshot(frame)
					if blocker.insert_vertex(edge, nearest):
						document.record_blocker_change(frame, before)
					return true
	if vertex < 0 and not (event.shift_pressed and Geometry2D.is_point_in_polygon(local, blocker.vertices)):
		return false
	_blocker_drag_frame = frame
	_blocker_before = document.blocker_snapshot(frame)
	_blocker_drag_index = blocker_edit_index
	_blocker_drag_vertex = vertex
	_blocker_drag_origin = local
	_blocker_drag_changed = false
	return true

func _finish_blocker_drag() -> void:
	if _blocker_drag_frame == null:
		return
	var frame := _blocker_drag_frame
	_blocker_drag_frame = null
	if _blocker_drag_changed and document != null:
		document.record_blocker_change(frame, _blocker_before)
	_blocker_before = []

func _selected_light() -> Dictionary:
	if document == null or editable_light_id < 0:
		return {}
	var lighting: Resource = document.active_frame().lighting
	if lighting != null:
		for light in lighting.lights():
			if light.id == editable_light_id and light.kind != Lighting.Kind.AMBIENT:
				return light
	return {}

func _visible_light_handles() -> Array[Dictionary]:
	var handles: Array[Dictionary] = []
	if not normals_shortcut:
		var selected := _selected_light()
		if not selected.is_empty():
			handles.append(selected)
		return handles
	if document != null and document.active_frame().lighting != null:
		for light in document.active_frame().lighting.lights():
			if light.visible and light.kind != Lighting.Kind.AMBIENT:
				handles.append(light)
	return handles

func _light_handle(light: Dictionary) -> Vector2:
	var anchor := to_screen(light.position)
	if light.kind == Lighting.Kind.DIRECTIONAL:
		return anchor + Vector2(light.direction) * 35.0
	return anchor

func _draw_light_handle() -> void:
	for light in _visible_light_handles():
		var point := _light_handle(light)
		if light.kind == Lighting.Kind.DIRECTIONAL:
			draw_line(to_screen(light.position), point, Color("ffd176"), 2.0, true)
		draw_circle(point, 7.0, Color("26222c"))
		draw_arc(point, 7.0, 0.0, TAU, 20, Color("ffd176"), 2.0, true)
		draw_circle(point, 2.0, Color("ffd176"))

func _light_input(event: InputEvent) -> bool:
	if not event is InputEventMouse:
		return false
	var point: Vector2 = event.position - global_position
	if not _drag_light.is_empty():
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
			_finish_light_drag()
			return true
		if event is InputEventMouseMotion:
			if not (event.button_mask & MOUSE_BUTTON_MASK_LEFT):
				_finish_light_drag()
				return true
			var edit: Dictionary
			if _drag_light.kind == Lighting.Kind.DIRECTIONAL:
				var direction := point - to_screen(_drag_light.position)
				if direction.is_zero_approx():
					return true
				edit = {"direction": direction.normalized()}
			else:
				var limit := Vector2.ONE * Lighting.MAX_COORDINATE
				edit = {"position": ((point - offset) / zoom).clamp(-limit, limit)}
			_drag_light_frame.lighting.update_light(_drag_light.id, edit)
			queue_redraw()
			return true
		return false
	if not event is InputEventMouseButton or event.button_index != MOUSE_BUTTON_LEFT or not event.pressed:
		return false
	if stroke != null or shaping or selection_drawing or event.alt_pressed or event.ctrl_pressed or event.shift_pressed:
		return false
	if not Rect2(Vector2.ZERO, size).has_point(point) or not _tools_available():
		return false
	var light := {}
	var nearest := 11.0
	for candidate in _visible_light_handles():
		var distance := _light_handle(candidate).distance_to(point)
		if distance <= nearest:
			nearest = distance
			light = candidate
	if light.is_empty():
		return false
	_drag_light = light
	_drag_light_frame = document.active_frame()
	_drag_light_before = _drag_light_frame.lighting.copy()
	return true

func _finish_light_drag() -> void:
	if _drag_light.is_empty():
		return
	var frame := _drag_light_frame
	var before := _drag_light_before
	_drag_light.clear()
	_drag_light_frame = null
	_drag_light_before = null
	if document != null:
		document.record_lighting_change(frame, before)

func _draw_surface_channel(visible: Rect2) -> bool:
	var channel := _display_surface_channel()
	if not editing_enabled or not (normals_shortcut or surface_preview) or channel.is_empty():
		return false
	var layer: Resource = document.active_layer()
	var tint := Color(1, 1, 1, 0.5 if normals_shortcut else 1.0)
	var flat := Color(Surface.FLAT, tint.a)
	if not layer.visible:
		if normals_shortcut:
			draw_rect(visible, flat)
		return true
	var keys: Dictionary = {}
	for plane in [layer.paint_tiles, layer.height_tiles, layer.normal_tiles, layer.reflectance_tiles]:
		for key in plane:
			keys[key] = true
	if channel == "normal":
		for key in layer.height_tiles:
			for delta in Surface.NEIGHBORS:
				keys[key + delta] = true
	if normals_shortcut and visible.has_area():
		var span := Document.TILE_SIZE * zoom
		var first := Vector2i(((visible.position - offset) / span).floor())
		var last := Vector2i(((visible.end - offset) / span).ceil())
		for y in range(first.y, last.y):
			for x in range(first.x, last.x):
				var key := Vector2i(x, y)
				if not keys.has(key):
					var rect := Rect2(offset + Vector2(key) * span, Vector2.ONE * span)
					draw_rect(rect.intersection(visible), flat)
	for key in keys:
		var origin: Vector2i = key * Document.TILE_SIZE
		var rectangle := Rect2(to_screen(Vector2(origin)), Vector2.ONE * Document.TILE_SIZE * zoom)
		if not rectangle.intersects(visible):
			continue
		if not _surface_textures.has(key):
			var image: Image
			if channel == "normal":
				image = Surface.normal_tile(layer, key, document.dimensions)
			else:
				image = Image.create(Document.TILE_SIZE, Document.TILE_SIZE, false, Image.FORMAT_RGBA8)
				var source: Image = layer.plane_tiles(channel).get(key)
				for y in range(Document.TILE_SIZE):
					for x in range(Document.TILE_SIZE):
						var color := source.get_pixel(x, y) if source != null else Color(0, 0, 0, 0)
						var value := color.r * color.a
						if channel == "reflectance":
							value = lerpf(layer.specular_strength, color.r, color.a)
						image.set_pixel(x, y, Color(value, value, value))
			_surface_textures[key] = ImageTexture.create_from_image(image)
		var cropped := rectangle.intersection(Rect2(offset, Vector2(document.dimensions) * zoom))
		draw_texture_rect_region(_surface_textures[key], cropped,
			Rect2((cropped.position - rectangle.position) / zoom, cropped.size / zoom), tint)
	return true

func _draw_lighting(visible: Rect2) -> bool:
	var frame: Resource = document.active_frame() if preview_frame_id < 0 else document.find_frame(preview_frame_id)
	if frame == null or frame.lighting == null or not frame.lighting.has_visible_lights():
		if lighting_view != null:
			remove_child(lighting_view)
			lighting_view.queue_free()
			lighting_view = null
			_picker_lighting_pixels = null
			_picker_lighting_revision = -1
		return false
	if lighting_view == null:
		lighting_view = LightingView.new()
		add_child(lighting_view)
	var keys: Array = document.composite_keys(frame.id, true, ctrl_held)
	lighting_view.present(document, frame, keys, size, visible, offset, zoom, ctrl_held)
	draw_texture(lighting_view.get_texture(), Vector2.ZERO)
	return true

func _sync_onion_context() -> void:
	if document == null:
		return
	var next: Array = []
	var index: int = document.frames.find(document.active_frame())
	for neighbor in [index - 1, index + 1]:
		if neighbor < 0 or neighbor >= document.frames.size():
			next.append(null)
			continue
		var frame: Resource = document.frames[neighbor]
		var sources: Array = [frame, frame.art_revision]
		for layer in frame.layers:
			sources.append([layer, layer.visible, layer.opacity])
		next.append(sources)
	if next != onion_context:
		onion_context = next
		onion_textures.clear()

func _draw_onion(visible: Rect2) -> void:
	_sync_onion_context()
	var index: int = document.frames.find(document.active_frame())
	for neighbor in [index - 1, index + 1]:
		if neighbor < 0 or neighbor >= document.frames.size():
			continue
		var frame: Resource = document.frames[neighbor]
		var tint := Color("ed6262") if neighbor < index else Color("519ce8")
		for key in document.composite_keys(frame.id, false, false, false):
			var rectangle := Rect2(offset + Vector2(key * Document.TILE_SIZE) * zoom, Vector2.ONE * Document.TILE_SIZE * zoom)
			if not rectangle.intersects(visible):
				continue
			var cache_key := Vector3i(frame.id, key.x, key.y)
			if not onion_textures.has(cache_key):
				var image: Image = document.composite_tile(key, frame.id, false, false, false)
				for y in range(Document.TILE_SIZE):
					for x in range(Document.TILE_SIZE):
						var alpha := image.get_pixel(x, y).a
						image.set_pixel(x, y, Color(tint.r, tint.g, tint.b, alpha))
				onion_textures[cache_key] = ImageTexture.create_from_image(image)
			draw_texture_rect(onion_textures[cache_key], rectangle, false, Color(1, 1, 1, onion_opacity))

func to_screen(point: Vector2) -> Vector2:
	return offset + point * zoom

func _draw_shape_preview() -> void:
	var shape := current_shape()
	if shape.size() < 2:
		return
	var screen := PackedVector2Array()
	for point in shape:
		screen.append(to_screen(point))
	var erasing := _erasing()
	var color := Color(1, 1, 1, 0.85) if erasing else Color(brush_color, maxf(0.2, brush_color.a * brush_opacity))
	if shape_filled and Shape.closed(shape_kind) and not erasing and Shape.area(shape) * zoom * zoom > 1.0:
		draw_colored_polygon(screen, color)
	else:
		if Shape.closed(shape_kind):
			screen.append(screen[0])
		draw_polyline(screen, color, maxf(1.0, brush_size * zoom), true)
	var guide := screen.duplicate()
	if Shape.closed(shape_kind) and guide[-1] != guide[0]:
		guide.append(guide[0])
	draw_polyline(guide, Color(0.1, 0.12, 0.2, 0.7), 1.0, true)
	draw_arc(to_screen(shape_start), 4, 0, TAU, 12, Color("ff8a3d"), 2.0, true)

# Grid lines stay at least MIN_GAP screen pixels apart by skipping steps when
# zoomed out, so drawing cost depends on the viewport, not the document.
const MIN_GAP := 8.0
const GRID_COLOR := Color(0.16, 0.24, 0.5, 0.45)
const AXIS_COLOR := Color(0.85, 0.2, 0.2, 0.9)

func _draw_grid(visible: Rect2) -> void:
	var grid = document.grid
	var area := Rect2((visible.position - offset) / zoom, visible.size / zoom)
	var origin: Vector2 = grid.origin
	if grid.mode == Grid.Mode.CARTESIAN:
		for axis in [0, 1]:
			var step: float = grid.spacing[axis]
			while step * zoom < MIN_GAP:
				step *= 2
			var first := ceili((area.position[axis] - origin[axis]) / step)
			var last := floori((area.end[axis] - origin[axis]) / step)
			for k in range(first, last + 1):
				var value: float = origin[axis] + k * step
				var a := Vector2(value, area.position.y) if axis == 0 else Vector2(area.position.x, value)
				var b := Vector2(value, area.end.y) if axis == 0 else Vector2(area.end.x, value)
				draw_line(to_screen(a), to_screen(b), AXIS_COLOR if is_zero_approx(value - origin[axis]) else GRID_COLOR, 1.0)
	else:
		var step: float = grid.radius_step
		while step * zoom < MIN_GAP:
			step *= 2
		var far := 0.0
		for corner in [area.position, area.end, Vector2(area.position.x, area.end.y), Vector2(area.end.x, area.position.y)]:
			far = maxf(far, origin.distance_to(corner))
		var near := 0.0 if area.has_point(origin) else origin.distance_to(origin.clamp(area.position, area.end))
		for k in range(maxi(1, ceili(near / step)), floori(far / step) + 1):
			_draw_clipped_circle(origin, k * step, area)
		var angle_step: float = grid.angle_step
		for k in range(ceili(360.0 / angle_step)):
			var angle := deg_to_rad(k * angle_step)
			var tip := origin + Vector2(cos(angle), -sin(angle)) * far
			var clipped := _clip(origin, tip, area)
			if not clipped.is_empty():
				draw_line(to_screen(clipped[0]), to_screen(clipped[1]), AXIS_COLOR if k == 0 else GRID_COLOR, 1.0)
	if area.grow(1).has_point(origin):
		var center := to_screen(origin)
		draw_line(center - Vector2(6, 0), center + Vector2(6, 0), AXIS_COLOR, 2.0)
		draw_line(center - Vector2(0, 6), center + Vector2(0, 6), AXIS_COLOR, 2.0)

func _draw_clipped_circle(center: Vector2, radius: float, area: Rect2) -> void:
	var count := clampi(ceili(TAU * radius * zoom / MIN_GAP), 16, 256)
	var run := PackedVector2Array()
	for i in range(count + 1):
		var point := center + Vector2.from_angle(TAU * i / count) * radius
		if area.has_point(point):
			run.append(to_screen(point))
		else:
			if run.size() >= 2:
				draw_polyline(run, GRID_COLOR, 1.0, true)
			run.clear()
	if run.size() >= 2:
		draw_polyline(run, GRID_COLOR, 1.0, true)

func _clip(from: Vector2, to: Vector2, area: Rect2) -> Array:
	var delta := to - from
	var low := 0.0
	var high := 1.0
	var p := [-delta.x, delta.x, -delta.y, delta.y]
	var q := [from.x - area.position.x, area.end.x - from.x, from.y - area.position.y, area.end.y - from.y]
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
	return [from.lerp(to, low), from.lerp(to, high)]

func current_plane() -> String:
	return "sketch" if ctrl_held else ("shadow" if tab_held else ("paint" if shift_held else "line"))

func _bind_selection() -> void:
	var next: RefCounted = document.active_frame().selection if document != null else null
	if next == bound_selection:
		return
	area_generation += 1
	area_busy = false
	selection_drawing = false
	selection_path.clear()
	last_selection_before = {}
	last_selection_tap = -1000
	if bound_selection != null:
		bound_selection.changed.disconnect(_selection_changed)
	bound_selection = next
	selection_textures.clear()
	if bound_selection != null:
		bound_selection.changed.connect(_selection_changed)
		for key in bound_selection.tiles:
			bound_selection.dirty[key] = true
	_selection_changed()

func _selection_changed() -> void:
	if bound_selection == null or not bound_selection.active:
		selection_textures.clear()
	queue_redraw()
	tool_mode_changed.emit()

func _begin_selection(point: Vector2) -> void:
	finish_stroke()
	selection_before = bound_selection.snapshot()
	selection_drawing = true
	selection_start = point
	selection_path = PackedVector2Array([point])
	selection_travel = 0
	selection_subtract = _erasing()
	bound_selection.brush(point, point, brush_size, document.dimensions, selection_subtract)
	queue_redraw()

func _extend_selection(point: Vector2) -> void:
	var previous := selection_path[-1]
	selection_travel += previous.distance_to(point)
	bound_selection.brush(previous, point, brush_size, document.dimensions, selection_subtract)
	if previous.distance_to(point) >= 0.5:
		selection_path.append(point)
	queue_redraw()

func _finish_selection() -> void:
	if not selection_drawing:
		return
	selection_drawing = false
	var closing_radius := maxf(2, 8 / zoom)
	if selection_path.size() >= 4 and selection_travel > closing_radius * 4 and selection_path[-1].distance_to(selection_start) <= closing_radius:
		bound_selection.fill_polygon(selection_path, document.dimensions, selection_subtract)
	if selection_travel * zoom < 6:
		last_selection_tap = Time.get_ticks_msec()
		last_selection_point = selection_start
		last_selection_before = selection_before
	else:
		last_selection_tap = -1000
		last_selection_before = {}
	queue_redraw()

func clear_selection() -> void:
	finish_stroke()
	selection_path.clear()
	last_selection_before = {}
	last_selection_tap = -1000
	if bound_selection != null:
		bound_selection.clear()

func _area_valid(generation: int, doc: Resource, frame_id: int, layer_id: int, state: int, revision: int) -> bool:
	return is_inside_tree() and generation == area_generation and document == doc and doc.active_frame_id == frame_id and doc.active_layer_id == layer_id and doc.state_id == state and bound_selection.revision == revision and editing_enabled

func _run_area(point: Vector2, select: bool) -> void:
	if not _tools_available() or not document.contains_pixel(Vector2i(point.floor())):
		return
	var doc := document
	var layer: Resource = doc.active_layer()
	var plane := current_plane()
	if not select and plane != "sketch" and not layer.visible:
		return
	if select and _erasing() and not bound_selection.active:
		return
	finish_stroke()
	var generation := area_generation
	var frame_id: int = doc.active_frame_id
	var state: int = doc.state_id
	var revision: int = bound_selection.revision
	var region := Region.new(layer.plane_tiles(plane), doc.dimensions, Vector2i(point.floor()), null if select else bound_selection)
	var erase := _erasing()
	var color := brush_color
	var opacity := brush_opacity
	area_busy = true
	tool_mode_changed.emit()
	while not region.step():
		await get_tree().process_frame
		if not _area_valid(generation, doc, frame_id, layer.id, state, revision):
			_end_area(generation)
			return
	if select:
		while not region.select_step(bound_selection, erase):
			await get_tree().process_frame
			if not _area_valid(generation, doc, frame_id, layer.id, state, revision):
				_end_area(generation)
				return
		for key in region.staged:
			bound_selection.tiles[key] = region.staged[key]
			bound_selection.dirty[key] = true
		bound_selection.active = true
		bound_selection.notify()
	else:
		while not region.paint_step(color, opacity, erase):
			await get_tree().process_frame
			if not _area_valid(generation, doc, frame_id, layer.id, state, revision):
				_end_area(generation)
				return
		var before: Dictionary = {}
		var after: Dictionary = {}
		var target: Dictionary = layer.plane_tiles(plane)
		for key in region.staged:
			var image: Image = region.staged[key]
			if target.has(key) and image.get_data() == target[key].get_data():
				continue
			if image.is_invisible() and not target.has(key):
				continue
			before[key] = target[key].duplicate() if target.has(key) else null
			after[key] = null if image.is_invisible() else image.duplicate()
			target.erase(key)
			if not image.is_invisible():
				target[key] = image
		doc.record_stroke(before, after, layer.id, frame_id, plane == "sketch", plane)
		doc.pixels_changed.emit(before.keys())
		if not before.is_empty():
			stroke_finished.emit()
	_end_area(generation)

func _end_area(generation: int) -> void:
	if generation == area_generation:
		area_busy = false
		tool_mode_changed.emit()

func _draw_selection(visible: Rect2) -> void:
	if bound_selection == null:
		return
	for key in bound_selection.dirty.keys():
		var tile_rect := Rect2(offset + Vector2(key * 64) * zoom, Vector2.ONE * 64 * zoom)
		if not tile_rect.intersects(visible):
			continue
		bound_selection.dirty.erase(key)
		if not bound_selection.tiles.has(key):
			selection_textures.erase(key)
			continue
		var mask: Image = bound_selection.tiles[key]
		var overlay := Image.create(64, 64, false, Image.FORMAT_RGBA8)
		for y in range(64):
			for x in range(64):
				var amount := mask.get_pixel(x, y).r
				if amount > 0:
					overlay.set_pixel(x, y, Color(0.1, 0.85, 1, amount * 0.28))
		selection_textures[key] = ImageTexture.create_from_image(overlay)
	if bound_selection.active:
		for key in selection_textures:
			var rect := Rect2(offset + Vector2(key * 64) * zoom, Vector2.ONE * 64 * zoom)
			if rect.intersects(visible):
				draw_texture_rect(selection_textures[key], rect, false)
	if selection_held and not selection_path.is_empty():
		var start := offset + selection_start * zoom
		draw_arc(start, 7, 0, TAU, 24, Color("ffb35c"), 2, true)
		draw_line(start - Vector2(4, 0), start + Vector2(4, 0), Color.WHITE)
		draw_line(start - Vector2(0, 4), start + Vector2(0, 4), Color.WHITE)

func _update_composites(visible: Rect2) -> void:
	for key in dirty_tiles.keys():
		var tile_rect := Rect2(offset + Vector2(key * Document.TILE_SIZE) * zoom, Vector2.ONE * Document.TILE_SIZE * zoom)
		if not tile_rect.intersects(visible):
			continue
		var damage: Variant = dirty_tiles[key]
		if damage is Rect2i and composite_images.has(key):
			var composition_started := PerfTrace.begin()
			document.update_composite_tile(composite_images[key], key, damage, preview_frame_id, true, ctrl_held)
			PerfTrace.end("composition", composition_started)
			PerfTrace.count("composed_pixels", damage.get_area())
			_update_texture(key, composite_images[key])
		else:
			var composition_started := PerfTrace.begin()
			var composite: Image = document.composite_tile(key, preview_frame_id, true, ctrl_held)
			PerfTrace.end("composition", composition_started)
			PerfTrace.count("full_tile_compositions")
			if not dirty_sketches.is_empty():
				for cache_key in dirty_sketches.keys():
					if cache_key.y == key.x and cache_key.z == key.y:
						dirty_sketches.erase(cache_key)
			if composite == null:
				textures.erase(key)
				composite_images.erase(key)
			else:
				composite_images[key] = composite
				_update_texture(key, composite)
		dirty_tiles.erase(key)
	_update_sketches(visible)

func _update_sketches(visible: Rect2) -> void:
	for cache_key in dirty_sketches.keys():
		var key := Vector2i(cache_key.y, cache_key.z)
		var tile_rect := Rect2(offset + Vector2(key * Document.TILE_SIZE) * zoom, Vector2.ONE * Document.TILE_SIZE * zoom)
		if not tile_rect.intersects(visible):
			continue
		var cache: Dictionary = sketch_prefix_cache.get(key, {})
		if cache.is_empty() or cache.layer.id != cache_key.x:
			var cache_started := PerfTrace.begin()
			cache = document.prepare_sketch_tile(key, cache_key.x, preview_frame_id, ctrl_held)
			if not sketch_prefix_cache.has(key) and sketch_prefix_cache.size() >= SKETCH_CACHE_TILES:
				sketch_prefix_cache.erase(sketch_prefix_cache.keys()[0])
			sketch_prefix_cache[key] = cache
			PerfTrace.end("sketch_cache_preparation", cache_started)
			PerfTrace.count("sketch_cache_rebuilds")
		var image: Image = composite_images.get(key)
		var damage: Variant = dirty_sketches[cache_key]
		var bounds := Rect2i(0, 0, Document.TILE_SIZE, Document.TILE_SIZE)
		if image == null:
			image = Image.create(Document.TILE_SIZE, Document.TILE_SIZE, false, Image.FORMAT_RGBA8)
		if damage is Rect2i:
			bounds = damage.intersection(bounds)
		var composition_started := PerfTrace.begin()
		if cache.is_empty():
			document.update_composite_tile(image, key, bounds, preview_frame_id, true, ctrl_held)
		else:
			document.update_sketch_tile(image, cache, bounds)
		PerfTrace.end("composition", composition_started)
		PerfTrace.count("composed_pixels", bounds.get_area())
		composite_images[key] = image
		_update_texture(key, image)
		dirty_sketches.erase(cache_key)

func _update_texture(key: Vector2i, image: Image) -> void:
	var upload_started := PerfTrace.begin()
	if textures.has(key):
		textures[key].update(image)
	else:
		textures[key] = ImageTexture.create_from_image(image)
	PerfTrace.end("texture_submission", upload_started)
	PerfTrace.count("texture_bytes", image.get_width() * image.get_height() * 4)
