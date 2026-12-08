extends "res://scripts/validation/benchmark_runner.gd"

const Lights = preload("res://scripts/model/drawing_lighting.gd")
const Blocker = preload("res://scripts/model/shadow_blocker.gd")
const PAGE := Vector2i(1024, 768)
const SAMPLES := 100
const WARMUP := 20

func run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("O benchmark integrado requer renderização.")
		get_tree().quit(1)
		return
	app = load("res://scenes/main.tscn").instantiate()
	get_tree().root.add_child(app)
	await draw_frame()
	var document := _fixture()
	app.install_document(document, "")
	app.canvas.fit_document()
	await draw_frame()
	var report := {"revision": OS.get_environment("TURBO_DRAW_BENCH_REVISION"),
		"display": DisplayServer.get_name(), "renderer": RenderingServer.get_video_adapter_name(),
		"browser": "", "viewport": [get_tree().root.size.x, get_tree().root.size.y],
		"page": [PAGE.x, PAGE.y], "samples": SAMPLES, "warmup": WARMUP, "cases": {}}
	var frame: Resource = document.active_frame()
	for configuration in [[0, 0], [1, 4], [4, 16], [8, 32]]:
		_setup(frame, configuration[0], configuration[1])
		app.canvas.queue_redraw()
		await draw_frame()
		report.cases["%d-luzes-%d-arestas" % configuration] = await _measure(document, frame, configuration[0])
	if OS.has_feature("web"):
		var browser: JavaScriptObject = JavaScriptBridge.get_interface("window")
		report.revision = str(browser.turboDrawBenchRevision)
		report.browser = str(browser.navigator.userAgent)
		browser.turboDrawBenchReport = JSON.stringify(report)
	else:
		var path := OS.get_environment("TURBO_DRAW_BENCH_REPORT")
		var file := FileAccess.open(path, FileAccess.WRITE)
		if file == null:
			push_error("Caminho de relatório inválido.")
			get_tree().quit(1)
			return
		file.store_string(JSON.stringify(report, "\t"))
		print("BENCH_RESULT: ", path)
		get_tree().quit()

func _fixture() -> Resource:
	var document := Document.new()
	document.dimensions = PAGE
	var base := document.active_layer()
	var paint := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	paint.fill(Color(0.7, 0.45, 0.22, 0.85))
	for y in range(12):
		for x in range(16):
			base.paint_tiles[Vector2i(x, y)] = paint
	var upper := document.add_layer()
	upper.opacity = 0.8
	upper.specular_strength = 0.4
	upper.specular_gloss = 0.45
	var height := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	height.fill_rect(Rect2i(14, 14, 36, 36), Color(0.8, 0.8, 0.8))
	var highlight := paint.duplicate()
	highlight.fill(Color(0.3, 0.65, 0.85, 0.7))
	for key in [Vector2i(7, 5), Vector2i(8, 5), Vector2i(7, 6), Vector2i(8, 6)]:
		upper.paint_tiles[key] = highlight
		upper.height_tiles[key] = height
	return document

func _setup(frame: Resource, light_count: int, edges: int) -> void:
	frame.lighting = null
	frame.shadow_blockers.clear()
	if light_count == 0:
		return
	var lights: Resource = frame.ensure_lighting()
	for index in range(light_count):
		var kind := Lights.Kind.DIRECTIONAL if index % 4 == 3 else Lights.Kind.POINT
		var id: int = lights.add_light(kind, Vector2(250 + (index % 4) * 150, 280 + (index / 4) * 220))
		lights.update_light(id, {"range": 600.0, "intensity": 0.7})
	for index in range(edges / 4):
		var origin := Vector2(220 + (index % 4) * 120, 280 + (index / 4) * 120)
		var blocker := Blocker.new()
		blocker.softness = 2.0
		blocker.set_outline(PackedVector2Array([origin, origin + Vector2(20, 0),
			origin + Vector2(20, 48), origin + Vector2(0, 48)]))
		frame.shadow_blockers.append(blocker)

func _measure(document: Resource, frame: Resource, light_count: int) -> Dictionary:
	var display_times := []
	var input_times := []
	app.canvas.brush_color = Color("#d18f4a")
	app.canvas.brush_size = 5.0
	app.canvas.brush_opacity = 0.6
	app.canvas.shift_held = true
	app.canvas._start_stroke(Vector2(478, 360))
	var stroke: RefCounted = app.canvas.stroke
	for index in range(WARMUP + SAMPLES):
		var begin := Time.get_ticks_usec()
		var phase := float(index) * 0.11
		if light_count > 0:
			frame.lighting.update_light(1, {"position": Vector2(480 + sin(phase) * 180, 332)})
		stroke.add_point(Vector2(480 + sin(phase) * 38, 360 + cos(phase) * 24), 0.5, index == 0)
		app.canvas.queue_redraw()
		var input_finished := Time.get_ticks_usec()
		await RenderingServer.frame_post_draw
		if index >= WARMUP:
			input_times.append((input_finished - begin) / 1000.0)
			display_times.append((Time.get_ticks_usec() - begin) / 1000.0)
	app.canvas.stroke_has_samples = true
	app.canvas.finish_stroke()
	app.canvas.shift_held = false
	document.undo()
	return {"input": stats(input_times), "frame": stats(display_times), "memory": rss()}
