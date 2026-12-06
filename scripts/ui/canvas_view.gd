extends Control

signal cursor_moved(point: Vector2, inside: bool)
signal view_changed
signal sketch_override_changed(active: bool)
signal temporary_eraser_changed(active: bool)
signal color_picked(color: Color)
signal picker_changed(active: bool)
signal picker_sample(image: Image, color: Color, point: Vector2i)
signal input_sample(info: Dictionary)
signal stroke_finished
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
	finish_stroke()
	_set_alt(false)
	_set_escape(false)
	if document != null:
		document.pixels_changed.disconnect(_pixels_changed)
		document.layers_changed.disconnect(_layers_changed)
		document.frames_changed.disconnect(_layers_changed)
		document.animation_changed.disconnect(_animation_changed)
	document = value
	textures.clear()
	onion_textures.clear()
	dirty_tiles.clear()
	if document != null:
		document.pixels_changed.connect(_pixels_changed)
		document.layers_changed.connect(_layers_changed)
		document.frames_changed.connect(_layers_changed)
		document.animation_changed.connect(_animation_changed)
		_pixels_changed(document.composite_keys(preview_frame_id, true, ctrl_held))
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

func _layers_changed() -> void:
	if document == null:
		return
	textures.clear()
	onion_textures.clear()
	dirty_tiles.clear()
	_pixels_changed(document.composite_keys(preview_frame_id, true, ctrl_held))

func _animation_changed() -> void:
	onion_textures.clear()
	queue_redraw()

func show_frame(identifier: int) -> void:
	preview_frame_id = identifier
	_layers_changed()

func _pixels_changed(keys: Array) -> void:
	for key in keys:
		dirty_tiles[key] = true
	queue_redraw()

func _set_ctrl(value: bool) -> void:
	if ctrl_held == value:
		return
	ctrl_held = value
	if stroke != null:
		var point: Vector2 = stroke.previous
		finish_stroke()
		_start_stroke(point)
	_layers_changed()
	sketch_override_changed.emit(ctrl_held)

func _set_escape(value: bool) -> void:
	if escape_held == value:
		return
	escape_held = value
	if stroke != null:
		var point: Vector2 = stroke.previous
		finish_stroke()
		_start_stroke(point)
	temporary_eraser_changed.emit(escape_held)

func _tools_available() -> bool:
	if document == null or not editing_enabled:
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
	if value:
		_update_picker((get_local_mouse_position() - offset) / zoom, false)

func _update_picker(point: Vector2, choose: bool) -> void:
	picker_point = Vector2i(point.floor())
	if document == null:
		return
	var image := Image.create(48, 32, false, Image.FORMAT_RGBA8)
	var tile_cache: Dictionary = {}
	var color: Color = document.get_pixel(picker_point)
	for y in range(32):
		for x in range(48):
			var absolute := picker_point + Vector2i(x - 24, y - 16)
			var sample := Color.TRANSPARENT
			if document.contains_pixel(absolute):
				var key := Vector2i(absolute.x / 64, absolute.y / 64)
				if not tile_cache.has(key):
					tile_cache[key] = document.composite_tile(key)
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
	if stroke != null:
		var point: Vector2 = stroke.previous
		finish_stroke()
		_start_stroke(point)

func _erasing() -> bool:
	return eraser or escape_held or pen_inverted or side_button

func _start_stroke(point: Vector2) -> void:
	if document == null or not editing_enabled or alt_held:
		return
	if (ctrl_held or document.active_layer().visible) and Rect2(Vector2.ZERO, Vector2(document.dimensions)).has_point(point):
		stroke = Stroke.new(document, point, brush_color, brush_size, brush_opacity,
			_erasing(), pressure_mode, ctrl_held, "shadow" if tab_held else ("paint" if shift_held else "line"))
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
		elif event.button_index == MOUSE_BUTTON_LEFT and event.pressed and document != null and editing_enabled:
			var point: Vector2 = (event.position - offset) / zoom
			if shape_kind >= 0 and (ctrl_held or document.active_layer().visible) and Rect2(Vector2.ZERO, Vector2(document.dimensions)).has_point(point):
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
		_sample_motion(event)
		if not stroke_has_samples:
			stroke.set_erasing(_erasing())
		stroke.add_point((event.position - global_position - offset) / zoom, _effective_pressure(), not stroke_has_samples)
		stroke_has_samples = true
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
		finish_stroke()
		_set_ctrl(false)
		_set_alt(false)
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
	for key in dirty_tiles:
		var composite: Image = document.composite_tile(key, preview_frame_id, true, ctrl_held)
		if composite == null:
			textures.erase(key)
		elif textures.has(key):
			textures[key].update(composite)
		else:
			textures[key] = ImageTexture.create_from_image(composite)
	dirty_tiles.clear()
	for key in textures:
		var tile_rect := Rect2(offset + Vector2(key * Document.TILE_SIZE) * zoom, Vector2.ONE * Document.TILE_SIZE * zoom)
		if tile_rect.intersects(visible):
			draw_texture_rect(textures[key], tile_rect, false)
	if document.grid.visible and editing_enabled:
		_draw_grid(visible)
	draw_rect(page, Color("78859d"), false, 1.0)
	if shaping:
		_draw_shape_preview()
	elif hovering and editing_enabled and shape_kind >= 0 and document.grid.magnet:
		var marker := offset + snap_point(hover_point) * zoom
		draw_arc(marker, 5, 0, TAU, 16, Color("ff8a3d"), 2.0, true)

func _draw_onion(visible: Rect2) -> void:
	var index: int = document.frames.find(document.active_frame())
	for neighbor in [index - 1, index + 1]:
		if neighbor < 0 or neighbor >= document.frames.size():
			continue
		var frame: Resource = document.frames[neighbor]
		var tint := Color("ed6262") if neighbor < index else Color("519ce8")
		for key in document.composite_keys(frame.id):
			var rectangle := Rect2(offset + Vector2(key * Document.TILE_SIZE) * zoom, Vector2.ONE * Document.TILE_SIZE * zoom)
			if not rectangle.intersects(visible):
				continue
			var cache_key := Vector3i(frame.id, key.x, key.y)
			if not onion_textures.has(cache_key):
				var image: Image = document.composite_tile(key, frame.id)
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
