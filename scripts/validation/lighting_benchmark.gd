extends "res://scripts/validation/benchmark_runner.gd"

const SIZE := Vector2i(1024, 768)
const ART := Rect2i(32, 32, 960, 704)
const STRIPE := Rect2i(200, 95, 640, 48)
const INK := Color(0.15, 0.42, 0.7, 1.0)
var target: SubViewport
var surface: TextureRect
var paint: ImageTexture
var material: ShaderMaterial

func run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("O ensaio de iluminação requer um renderizador gráfico.")
		get_tree().quit(1)
		return
	target = SubViewport.new()
	target.size = SIZE
	target.transparent_bg = true
	target.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(target)
	var presentation := TextureRect.new()
	presentation.texture = target.get_texture()
	presentation.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	presentation.size = Vector2(SIZE)
	add_child(presentation)
	surface = TextureRect.new()
	target.add_child(surface)
	var base := Image.create(SIZE.x, SIZE.y, false, Image.FORMAT_RGBA8)
	base.fill_rect(ART, Color(0.38 / 0.75, 0.19 / 0.75, 0.10 / 0.75, 0.75))
	base.fill_rect(STRIPE, INK)
	paint = ImageTexture.create_from_image(base)
	surface.texture = paint
	var result := {
		"revision": OS.get_environment("TURBO_DRAW_BENCH_REVISION"),
		"display": DisplayServer.get_name(), "renderer": RenderingServer.get_video_adapter_name(),
		"godot": Engine.get_version_info().string, "cpu": OS.get_processor_name(),
		"viewport": [SIZE.x, SIZE.y], "warmup": 20, "repetitions": 100, "cases": {}
	}
	result.cases.disabled = await measure_case(0)
	create_surface()
	for count in [1, 4, 8]:
		result.cases[str(count)] = await measure_case(count)
	var rendered := target.get_texture().get_image()
	var protected: Color = rendered.get_pixel(210, 120)
	var uncovered: Color = rendered.get_pixel(1, 1)
	var painted: Color = rendered.get_pixel(100, 300)
	result["pixels"] = {"protected": protected.to_html(), "transparent": uncovered.to_html(), "paint": painted.to_html()}
	var valid := protected.a > 0.99 and absf(protected.r - 0.15) < 0.02 and uncovered.a < 0.01 and absf(painted.a - 0.75) < 0.02
	result["passed"] = valid
	if OS.has_feature("web"):
		var browser: JavaScriptObject = JavaScriptBridge.get_interface("window")
		result["revision"] = str(browser.turboDrawBenchRevision)
		result["browser"] = str(browser.navigator.userAgent)
		browser.turboDrawBenchReport = JSON.stringify(result)
	else:
		var report := OS.get_environment("TURBO_DRAW_BENCH_REPORT")
		var file := FileAccess.open(report, FileAccess.WRITE)
		if file == null:
			push_error("Caminho inválido para relatório.")
			get_tree().quit(1)
			return
		file.store_string(JSON.stringify(result, "\t"))
		var capture := OS.get_environment("TURBO_DRAW_LIGHTING_CAPTURE")
		if not capture.is_empty():
			rendered.save_png(capture)
		print("BENCH_RESULT: ", report)
		get_tree().quit(0 if valid else 1)

func create_surface() -> void:
	var base := Image.create(SIZE.x, SIZE.y, false, Image.FORMAT_RGBA8)
	base.fill_rect(ART, Color(0.38, 0.19, 0.10, 0.75))
	var ink := Image.create(SIZE.x, SIZE.y, false, Image.FORMAT_RGBA8)
	base.fill_rect(STRIPE, Color(0.0, 0.0, 0.0, 0.0))
	ink.fill_rect(STRIPE, INK)
	paint.update(base)
	var normal := Image.create(SIZE.x, SIZE.y, false, Image.FORMAT_RGBA8)
	normal.fill(Color(0.5, 0.5, 1.0))
	normal.fill_rect(Rect2i(110, 200, 350, 400), Color(0.68, 0.46, 0.96))
	var reflect := Image.create(SIZE.x, SIZE.y, false, Image.FORMAT_RGBA8)
	reflect.fill_rect(Rect2i(110, 200, 350, 400), Color(0.35, 0.65, 0.0))
	var mask := Image.create(SIZE.x, SIZE.y, false, Image.FORMAT_L8)
	mask.fill(Color.WHITE)
	mask.fill_rect(Rect2i(530, 210, 100, 460), Color(0.12, 0.12, 0.12))
	material = ShaderMaterial.new()
	material.shader = preload("res://scripts/validation/lighting_prototype.gdshader")
	material.set_shader_parameter("document_size", Vector2(SIZE))
	material.set_shader_parameter("protected_ink", ImageTexture.create_from_image(ink))
	material.set_shader_parameter("normal_height", ImageTexture.create_from_image(normal))
	material.set_shader_parameter("reflectance", ImageTexture.create_from_image(reflect))
	material.set_shader_parameter("transmission", ImageTexture.create_from_image(mask))
	material.set_shader_parameter("use_surface", true)
	material.set_shader_parameter("use_shadow", true)
	surface.material = material

func measure_case(count: int) -> Dictionary:
	var geometry := PackedVector4Array()
	var energy := PackedVector4Array()
	geometry.resize(8)
	energy.resize(8)
	for index in range(8):
		geometry[index] = Vector4(270 + (index % 4) * 180, 230 + (index / 4) * 200, 540, 220)
		energy[index] = Vector4(1.0, 0.85, 0.62, 0.65)
	if count > 0:
		material.set_shader_parameter("light_count", count)
		material.set_shader_parameter("light_energy", energy)
	var elapsed: Array = []
	for sample in range(120):
		var began := Time.get_ticks_usec()
		if count > 0:
			geometry[0].x = 320 + sin(sample * 0.05) * 130
			material.set_shader_parameter("light_geometry", geometry)
		await RenderingServer.frame_post_draw
		if sample >= 20:
			elapsed.append((Time.get_ticks_usec() - began) / 1000.0)
	return {"frame_interval": stats(elapsed), "memory": rss(),
		"texture_bytes": SIZE.x * SIZE.y * (4 if count == 0 else 17)}
