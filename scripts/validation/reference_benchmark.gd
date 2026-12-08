extends "res://scripts/validation/benchmark_runner.gd"

const Reference = preload("res://scripts/model/reference_scene.gd")
const Render = preload("res://scripts/drawing/reference_render.gd")
const SIZE := Vector2i(1024, 768)
const WARMUP := 5
const MEASURED := 24

func run() -> void:
	var report := {"revision": OS.get_environment("TURBO_DRAW_BENCH_REVISION"), "display": DisplayServer.get_name(),
		"renderer": RenderingServer.get_video_adapter_name(), "size": [SIZE.x, SIZE.y],
		"warmup": WARMUP, "samples": MEASURED, "cases": {}}
	for count in [0, 1, 10, 50]:
		var scene := Reference.starter()
		var prototype: Dictionary = scene.parts[0]
		scene.parts.clear()
		scene.camera.size = 13.0
		for index in range(count):
			var part := prototype.duplicate(true)
			part.id = index + 1
			part.shape = Reference.SHAPES[index % Reference.SHAPES.size()]
			part.position = [float(index % 10) - 4.5, 0.0, float(index / 10) - 2.0]
			part.scale = [0.7, 0.7, 0.7]
			scene.parts.append(part)
		var samples := []
		for repeat in range(WARMUP + MEASURED):
			scene.camera.eye[0] = 3.0 + sin(repeat * 0.1)
			var begin := Time.get_ticks_usec()
			var image := await Render.render(scene, SIZE, get_tree())
			if image == null:
				push_error("Não foi possível renderizar a cena de medição.")
				get_tree().quit(1)
				return
			if repeat >= WARMUP:
				samples.append((Time.get_ticks_usec() - begin) / 1000.0)
		report.cases[str(count)] = {"render_readback": stats(samples), "memory": rss()}
	if OS.has_feature("web"):
		var browser: JavaScriptObject = JavaScriptBridge.get_interface("window")
		report.revision = str(browser.turboDrawBenchRevision)
		report["browser"] = str(browser.navigator.userAgent)
		browser.turboDrawBenchReport = JSON.stringify(report)
	else:
		var file := FileAccess.open(OS.get_environment("TURBO_DRAW_BENCH_REPORT"), FileAccess.WRITE)
		if file == null:
			push_error("Caminho de relatório inválido.")
			get_tree().quit(1)
			return
		file.store_string(JSON.stringify(report, "\t"))
		print("BENCH_RESULT: referências 3D")
		get_tree().quit()
