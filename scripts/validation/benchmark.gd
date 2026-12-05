extends SceneTree

const Document = preload("res://scripts/model/drawing_document.gd")
const Stroke = preload("res://scripts/drawing/stroke.gd")
const Store = preload("res://scripts/io/project_store.gd")
var app: Control

func _initialize() -> void:
	if DisplayServer.get_name() != "headless":
		root.unfocusable = true
	call_deferred("run")

func rss() -> Dictionary:
	var result := {}
	var output: Array = []
	OS.execute("cat", ["/proc/%d/status" % OS.get_process_id()], output)
	for line in str(output[0]).split("\n"):
		if line.begins_with("VmRSS:") or line.begins_with("VmHWM:"):
			result[line.get_slice(":", 0)] = int(line.split("\t", false)[-1].strip_edges().get_slice(" ", 0)) * 1024
	result["godot_static_bytes"] = OS.get_static_memory_usage()
	return result

func stats(values: Array) -> Dictionary:
	var ordered := values.duplicate()
	ordered.sort()
	return {"samples_ms": values, "median_ms": ordered[ordered.size() / 2],
		"p95_ms": ordered[mini(ordered.size() - 1, ceili(ordered.size() * 0.95) - 1)], "max_ms": ordered[-1]}

func draw_frame() -> void:
	await process_frame
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw

func run() -> void:
	var args := OS.get_cmdline_user_args()
	var scenario := args[0] if not args.is_empty() else "reference"
	var specs := {"small": [512, 1, 1, false], "reference": [1024, 8, 12, false],
		"large_sparse": [4096, 16, 24, false], "max_sparse": [8192, 1, 1, false], "dense": [1024, 8, 1, true]}
	if not specs.has(scenario):
		push_error("Cenário desconhecido"); quit(1); return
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
	root.add_child(app)
	await process_frame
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
	var result := {"scenario": scenario, "dimensions": [spec[0], spec[0]], "layers_per_frame": spec[1], "frames": spec[2],
		"fixture_tiles": tile_count, "fixture_pixel_bytes": tile_count * 16384, "baseline_memory": baseline, "final_memory": rss(),
		"stroke_update": stats(updates), "presentation_after_update": stats(presentations), "frame_change": stats(transitions),
		"save_ms": save_ms, "load_ms": load_ms, "history_bytes": document.history_bytes,
		"save_error": error, "load_error": loaded.get("error", ""), "godot": Engine.get_version_info().string,
		"display": DisplayServer.get_name(), "gpu": RenderingServer.get_video_adapter_name(),
		"cpu": OS.get_processor_name(), "os": OS.get_version(), "viewport": [root.size.x, root.size.y],
		"utc": Time.get_datetime_string_from_system(true)}
	var output := OS.get_environment("TURBO_DRAW_BENCH_REPORT")
	if output.is_empty(): output = "user://benchmark-%s.json" % scenario
	var file := FileAccess.open(output, FileAccess.WRITE)
	if file == null:
		push_error("Não foi possível gravar relatório"); quit(1); return
	file.store_string(JSON.stringify(result, "\t")); file.close()
	print("BENCH_RESULT: ", output)
	quit(0 if error.is_empty() and not loaded.has("error") else 1)
