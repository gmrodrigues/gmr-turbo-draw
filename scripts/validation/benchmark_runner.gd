extends Node

const Document = preload("res://scripts/model/drawing_document.gd")
const Stroke = preload("res://scripts/drawing/stroke.gd")
const PaintLoops = preload("res://scripts/drawing/paint_loops.gd")
const Store = preload("res://scripts/io/project_store.gd")
const PerfTrace = preload("res://scripts/validation/performance_trace.gd")
var app: Control

func _ready() -> void:
	if DisplayServer.get_name() != "headless" and not OS.has_feature("web"):
		get_tree().root.unfocusable = true
	call_deferred("run")

func rss() -> Dictionary:
	var result := {}
	if OS.get_name() == "Linux":
		var output: Array = []
		if OS.execute("cat", ["/proc/%d/status" % OS.get_process_id()], output) == 0:
			for line in str(output[0]).split("\n"):
				if line.begins_with("VmRSS:") or line.begins_with("VmHWM:"):
					var fields: PackedStringArray = line.split("\t", false)
					result[line.get_slice(":", 0)] = int(fields[-1].strip_edges().get_slice(" ", 0)) * 1024
	result["godot_static_bytes"] = OS.get_static_memory_usage()
	if OS.has_feature("web"):
		var wasm_bytes: Variant = JavaScriptBridge.eval("window.turboDrawBenchWasmBytes?.() ?? null", true)
		if wasm_bytes is float or wasm_bytes is int:
			result["wasm_linear_memory_bytes"] = int(wasm_bytes)
	return result

func stats(values: Array) -> Dictionary:
	var ordered := values.duplicate()
	ordered.sort()
	return {"samples_ms": values, "median_ms": ordered[ordered.size() / 2],
		"p50_ms": percentile(ordered, 0.50), "p95_ms": percentile(ordered, 0.95),
		"p99_ms": percentile(ordered, 0.99), "max_ms": ordered[-1]}

func percentile(ordered: Array, fraction: float) -> float:
	return ordered[ceili(ordered.size() * fraction) - 1]

func draw_frame() -> void:
	await get_tree().process_frame
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if OS.has_feature("web"):
		var query: String = JavaScriptBridge.eval("new URLSearchParams(location.search).get('scenario') || 'reference'", true)
		args = PackedStringArray([query])
		if JavaScriptBridge.eval("new URLSearchParams(location.search).has('stages')", true):
			args.append("--stages")
	var scenario := args[0] if not args.is_empty() else "reference"
	var specs := {"small": [512, 1, 1, false], "reference": [1024, 8, 12, false],
		"large_sparse": [4096, 16, 24, false], "max_sparse": [8192, 1, 1, false], "dense": [1024, 8, 1, true]}
	if not specs.has(scenario):
		push_error("Cenário desconhecido"); get_tree().quit(1); return
	print("BENCH_START: ", scenario)
	var spec: Array = specs[scenario]
	var document := Document.new()
	document.dimensions = Vector2i(spec[0], spec[0])
	for index in range(1, spec[1]):
		document.add_layer()
	for index in range(1, spec[2]):
		document.add_frame()
	var tile_count := 0
	for frame in document.frames:
		for layer_index in range(frame.layers.size()):
			var layer: Resource = frame.layers[layer_index]
			layer.opacity = 0.65 if layer_index % 2 else 1.0
			var count: int = (spec[0] / 64) * (spec[0] / 64) if spec[3] else 8
			for index in range(count):
				var key := Vector2i(index % (spec[0] / 64), index / (spec[0] / 64))
				var image := Image.create(64, 64, false, Image.FORMAT_RGBA8)
				image.fill(Color(float(layer_index + 1) / (spec[1] + 1), float(frame.id % 7) / 7, 0.4, 0.7))
				layer.tiles[key] = image
				tile_count += 1
	document.undo_stack.clear(); document.redo_stack.clear(); document.history_bytes = 0
	document.select_frame(document.frames[0].id)
	app = load("res://scenes/main.tscn").instantiate()
	get_tree().root.add_child(app)
	await get_tree().process_frame
	app.install_document(document, "")
	await draw_frame()
	var baseline := rss()
	var stroke := Stroke.new(document, Vector2(64, 64), Color.BLACK, 20, 1.0, false, 0)
	var updates: Array = []
	var presentations: Array = []
	for index in range(65):
		var begin := Time.get_ticks_usec()
		stroke.add_point(Vector2(64 + index * 6, 64), 1, index == 0)
		var after_pixels := Time.get_ticks_usec()
		await draw_frame()
		if index >= 5:
			updates.append((after_pixels - begin) / 1000.0)
			presentations.append((Time.get_ticks_usec() - after_pixels) / 1000.0)
	stroke.finish()
	var transitions: Array = []
	for index in range(12):
		var begin := Time.get_ticks_usec()
		if spec[3] and index > 0:
			app.canvas._layers_changed()
		else:
			app.canvas.show_frame(document.frames[index % document.frames.size()].id)
		await draw_frame()
		transitions.append((Time.get_ticks_usec() - begin) / 1000.0)
	app.canvas.show_frame(-1)
	var path := "user://benchmark.tdraw"
	var begin := Time.get_ticks_usec()
	var error: String = Store.save_project(document, path)
	var save_ms := (Time.get_ticks_usec() - begin) / 1000.0
	begin = Time.get_ticks_usec()
	var loaded: Dictionary = Store.read_project(path)
	var load_ms := (Time.get_ticks_usec() - begin) / 1000.0
	var result := {"revision": OS.get_environment("TURBO_DRAW_BENCH_REVISION"), "scenario": scenario, "dimensions": [spec[0], spec[0]], "layers_per_frame": spec[1], "frames": spec[2],
		"fixture_tiles": tile_count, "fixture_pixel_bytes": tile_count * 16384, "baseline_memory": baseline, "final_memory": rss(),
		"stroke_update": stats(updates), "presentation_after_update": stats(presentations), "frame_change": stats(transitions),
		"save_ms": save_ms, "load_ms": load_ms, "history_bytes": document.history_bytes,
		"save_error": error, "load_error": loaded.get("error", ""), "godot": Engine.get_version_info().string,
		"display": DisplayServer.get_name(), "gpu": RenderingServer.get_video_adapter_name(),
		"cpu": OS.get_processor_name(), "os": OS.get_version(), "viewport": [get_tree().root.size.x, get_tree().root.size.y],
		"utc": Time.get_datetime_string_from_system(true)}
	if "--stages" in args:
		result["stages"] = await measure_stages(document)
	if "--sketch-cpu" in args:
		result["sketch_cpu"] = measure_sketch_cpu(document)
	if "--raster-cpu" in args:
		result["raster_cpu"] = measure_raster_cpu()
	if "--invalidation-cpu" in args:
		result["invalidation_cpu"] = measure_invalidation_cpu(document)
	if "--contour-cpu" in args:
		result["contour_cpu"] = measure_contour_cpu()
	if OS.has_feature("web"):
		var browser: JavaScriptObject = JavaScriptBridge.get_interface("window")
		result["revision"] = str(browser.turboDrawBenchRevision)
		result["browser"] = str(browser.navigator.userAgent)
		browser.turboDrawBenchReport = JSON.stringify(result)
		print("BENCH_RESULT: ", scenario)
		return
	var output := OS.get_environment("TURBO_DRAW_BENCH_REPORT")
	if output.is_empty(): output = "user://benchmark-%s.json" % scenario
	var file := FileAccess.open(output, FileAccess.WRITE)
	if file == null:
		push_error("Não foi possível gravar relatório"); get_tree().quit(1); return
	file.store_string(JSON.stringify(result, "\t")); file.close()
	print("BENCH_RESULT: ", output)
	get_tree().quit(0 if error.is_empty() and not loaded.has("error") else 1)

# Measure processing independently of the frame clock and compositor.
func measure_sketch_cpu(document: Resource) -> Dictionary:
	var canvas: Control = app.canvas
	var visible := Rect2(Vector2.ZERO, canvas.size)
	var paint := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	paint.fill(Color(0.3, 0.5, 0.7, 0.65))
	var shadow := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	shadow.fill(Color(0.2, 0.2, 0.2, 0.3))
	for key in [Vector2i(0, 0), Vector2i(1, 0)]:
		for layer in document.layers:
			layer.paint_tiles[key] = paint
			layer.shadow_tiles[key] = shadow
			layer.tiles[key] = paint
	document.select_layer(document.layers[document.layers.size() / 2].id)
	canvas.zoom = 1.0
	canvas.offset = Vector2.ZERO
	canvas.brush_size = 5
	canvas._set_ctrl(true)
	var locations := [Vector2(29, 31), Vector2(31, 31), Vector2(87, 31)]
	var samples := {"cold_contact": [], "warm_contact": [], "cold_adjacent_tile": []}
	var adjacent_tile_ready := true
	for repeat in range(35):
		canvas._layers_changed()
		canvas._update_composites(visible)
		canvas._start_stroke(locations[0])
		for index in range(locations.size()):
			var began := Time.get_ticks_usec()
			canvas.stroke.add_point(locations[index], 0.5, index == 0)
			canvas._update_composites(visible)
			if repeat >= 5:
				samples[samples.keys()[index]].append((Time.get_ticks_usec() - began) / 1000.0)
		adjacent_tile_ready = adjacent_tile_ready and canvas.sketch_prefix_cache.has(Vector2i(1, 0))
		canvas.stroke_has_samples = true
		canvas.finish_stroke()
		document.undo()
	canvas._set_ctrl(false)
	var result := {"adjacent_tile_ready": adjacent_tile_ready}
	for stage in samples:
		result[stage] = stats(samples[stage])
	return result

# Compare RGBA and image allocations that are owned by a gesture.
func measure_raster_cpu() -> Dictionary:
	var cases := {"fine": ["line", 5, false], "wide_paint": ["paint", 28, false],
		"eraser": ["line", 28, true], "shadow": ["shadow", 28, false]}
	var results := {}
	var seed := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	seed.fill(Color(0.2, 0.45, 0.65, 0.65))
	for workload in cases:
		var spec: Array = cases[workload]
		var times: Array = []
		var allocated_bytes := 0
		var sample_hash := ""
		for repeat in range(35):
			var document := Document.new()
			document.dimensions = Vector2i(256, 256)
			var tiles: Dictionary = document.active_layer().plane_tiles(spec[0])
			for key in [Vector2i(1, 1), Vector2i(2, 1)]:
				tiles[key] = seed.duplicate()
			var origin := Vector2(91, 103)
			var stroke := Stroke.new(document, origin, Color(0.8, 0.1, 0.6), spec[1], 0.7, spec[2], 1, false, spec[0])
			for index in range(8):
				var started := Time.get_ticks_usec()
				stroke.add_point(origin + Vector2(7 * index, 2 * index), 0.35 + 0.08 * (index % 7), index == 0)
				if repeat >= 5:
					times.append((Time.get_ticks_usec() - started) / 1000.0)
			if repeat == 34:
				for key in stroke.coverage:
					var mask: Image = stroke.coverage[key]
					var snapshot: Image = stroke.before[key]
					var destination: Image = tiles[key]
					allocated_bytes += mask.get_data().size()
					allocated_bytes += (snapshot if snapshot != null else destination).get_data().size()
			stroke.finish()
			if repeat == 34:
				var bytes := PackedByteArray()
				var keys: Array = tiles.keys()
				keys.sort()
				for key in keys:
					bytes.append_array(tiles[key].get_data())
				var context := HashingContext.new()
				context.start(HashingContext.HASH_SHA256)
				context.update(bytes)
				sample_hash = context.finish().hex_encode()
		results[workload] = {"pixel_sha256": sample_hash, "working_image_bytes": allocated_bytes,
			"rasterization_and_signal": stats(times), "warmup_repetitions": 5, "measured_repetitions": 30}
	return results

func measure_invalidation_cpu(document: Resource) -> Dictionary:
	var canvas: Control = app.canvas
	var visible := Rect2(Vector2.ZERO, canvas.size)
	canvas.zoom = 1.0
	canvas.offset = Vector2.ZERO
	var sketch := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	sketch.fill(Color(0.55, 0.2, 0.1, 0.5))
	document.active_layer().sketch_tiles[Vector2i.ZERO] = sketch
	canvas._layers_changed()
	canvas._update_composites(visible)
	var artifact: Image = canvas.composite_images.get(Vector2i(1, 0))
	var retained := 0
	var values := {"color": [], "opacity": []}
	var damaged := {"color": 0, "opacity": 0}
	var memory_before := rss()
	for repeat in range(30):
		for event in values:
			var started := Time.get_ticks_usec()
			if event == "color":
				document.set_sketch_color(Color.BLUE if repeat % 2 else Color.GREEN, true)
			else:
				document.set_sketch_opacity(0.3 if repeat % 2 else 0.8)
			var scheduled: int = canvas.dirty_tiles.size()
			canvas._update_composites(visible)
			if repeat >= 5:
				values[event].append((Time.get_ticks_usec() - started) / 1000.0)
				damaged[event] += scheduled
				if artifact != null and canvas.composite_images.get(Vector2i(1, 0)) == artifact:
					retained += 1
	return {"color": stats(values.color), "opacity": stats(values.opacity), "queued_tiles": damaged,
		"unaffected_tile_retained": retained, "memory_before": memory_before, "memory_after": rss(),
		"warmup_repetitions": 5, "measured_repetitions": 25}

func measure_contour_cpu() -> Dictionary:
	var results := {}
	for workload in ["dense", "long", "self_intersection"]:
		var points := PackedVector2Array()
		var pressures := PackedFloat32Array()
		var point_count := 180 if workload == "dense" else 540
		for index in range(point_count):
			var angle := TAU * index / (point_count - 1)
			var point := Vector2.from_angle(angle) * (44.0 + sin(angle * 13.0) * 4.0)
			if workload == "long":
				point = Vector2(index * 2, 24.0 * sin(angle * 35.0))
			elif workload == "self_intersection":
				point = Vector2(105.0 * sin(angle), 85.0 * sin(angle * 2.0))
			points.append(Vector2(130, 130) + point)
			pressures.append(0.3 + (index % 7) * 0.1)
		var detection: Array = []
		var finalization: Array = []
		var candidates: Array = []
		var result_polygons := ""
		var memory_before := rss()
		for repeat in range(25):
			var document := Document.new()
			document.dimensions = Vector2i(1400, 300)
			var stroke := Stroke.new(document, points[0], Color.BLUE, 5, 0.65, false, 1, false, "paint")
			stroke.close_paint_loop = true
			for index in range(points.size()):
				stroke.add_point(points[index], pressures[index], index == 0)
			var started := Time.get_ticks_usec()
			stroke.finish()
			var finish_ms := (Time.get_ticks_usec() - started) / 1000.0
			PerfTrace.reset()
			PerfTrace.enabled = true
			started = Time.get_ticks_usec()
			var loops := PaintLoops.extract(points, pressures, stroke.diameter)
			var detect_ms := (Time.get_ticks_usec() - started) / 1000.0
			PerfTrace.enabled = false
			if repeat >= 5:
				detection.append(detect_ms)
				finalization.append(finish_ms)
				candidates.append(PerfTrace.counts.get("closure_candidates", 0))
				result_polygons = var_to_str(loops).sha256_text()
		results[workload] = {"detection": stats(detection), "finalization": stats(finalization),
			"candidates": candidates, "polygons_sha256": result_polygons, "memory_before": memory_before,
			"memory_after": rss(), "warmup_repetitions": 5, "measured_repetitions": 20}
	return results

func measure_stages(document: Resource) -> Dictionary:
	var canvas: Control = app.canvas
	var tile := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	tile.fill(Color(0.35, 0.65, 0.15, 0.7))
	for layer in document.layers:
		for key in layer.tiles:
			layer.paint_tiles[key] = tile.duplicate()
	document.active_layer().sketch_tiles[Vector2i(1, 1)] = tile.duplicate()
	document.active_layer().shadow_tiles[Vector2i(1, 1)] = tile.duplicate()
	if document.layers.size() > 1:
		document.select_layer(document.layers[document.layers.size() / 2].id)
	document.layers_changed.emit()
	canvas.zoom = 1.0
	canvas.offset = Vector2.ZERO
	var result := {}
	for workload in ["fine", "wide_paint", "eraser", "shadow", "sketch", "selection", "closed_contour", "picker", "palette"]:
		print("BENCH_STAGE: ", workload)
		result[workload] = await measure_workload(canvas, document, workload)
	return result

func measure_workload(canvas: Control, document: Resource, workload: String) -> Dictionary:
	var selection: RefCounted = document.active_frame().selection
	selection.clear()
	if workload == "selection":
		selection.fill_polygon(PackedVector2Array([Vector2(55, 65), Vector2(130, 65),
			Vector2(130, 100), Vector2(55, 100)]), document.dimensions, false)
	canvas.brush_size = 28 if workload in ["wide_paint", "eraser", "shadow"] else 5
	canvas._set_ctrl(workload == "sketch")
	canvas._set_plane_modifier(workload in ["wide_paint", "closed_contour"], false)
	canvas._set_plane_modifier(workload == "shadow", true)
	canvas._set_escape(workload == "eraser")
	var origin := Vector2(68, 83)
	var samples := 180 if workload == "closed_contour" else 5
	var series := {"first_contact": [], "warm_contact": [], "finish_with_redraw": []}
	PerfTrace.reset()
	var before := rss()
	for repeat in range(25):
		PerfTrace.enabled = repeat >= 5
		if workload in ["picker", "palette"]:
			var stage := "picker_dispatch" if workload == "picker" else "palette_refresh"
			for index in range(samples):
				var started := PerfTrace.begin()
				if workload == "picker":
					canvas._update_picker(origin + Vector2(index, 0), false)
				else:
					app.color_history.refresh()
				PerfTrace.end(stage, started)
			continue
		var state: int = document.state_id
		canvas.stroke_pressure_seen = false
		canvas._start_stroke(origin)
		for index in range(samples):
			var point := origin + Vector2(index * 6, 0)
			if workload == "closed_contour":
				var angle := TAU * index / (samples - 1)
				point = origin + Vector2(55, 55) + Vector2.from_angle(angle) * (44.0 + sin(angle * 13.0) * 4.0)
			var event := InputEventMouseMotion.new()
			event.position = canvas.global_position + canvas.offset + point * canvas.zoom
			event.button_mask = MOUSE_BUTTON_MASK_LEFT
			event.pressure = 0.3 + (index % 7) * 0.1
			var started := PerfTrace.begin()
			canvas._input(event)
			await draw_frame()
			if started >= 0:
				var stage := "first_contact" if index == 0 else "warm_contact"
				series[stage].append((Time.get_ticks_usec() - started) / 1000.0)
		var started := PerfTrace.begin()
		canvas.finish_stroke()
		await draw_frame()
		if started >= 0:
			series.finish_with_redraw.append((Time.get_ticks_usec() - started) / 1000.0)
		PerfTrace.enabled = false
		if document.state_id != state:
			document.undo()
		await draw_frame()
	PerfTrace.enabled = false
	var stages := {}
	for stage in PerfTrace.timings:
		stages[stage] = stats(PerfTrace.timings[stage])
	for stage in series:
		if not series[stage].is_empty():
			stages[stage] = stats(series[stage])
	return {"stages": stages, "counts": PerfTrace.counts.duplicate(), "memory_before": before,
		"memory_after": rss(), "warmup_repetitions": 5, "measured_repetitions": 20}
