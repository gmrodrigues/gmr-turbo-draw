extends SceneTree

const Document = preload("res://scripts/model/drawing_document.gd")
const Surface = preload("res://scripts/drawing/surface_maps.gd")
const Stroke = preload("res://scripts/drawing/stroke.gd")
const Export = preload("res://scripts/io/surface_export.gd")
const Store = preload("res://scripts/io/project_store.gd")
const Blocker = preload("res://scripts/model/shadow_blocker.gd")
const Lighting = preload("res://scripts/model/drawing_lighting.gd")
var checks := 0
var failures := 0

func verify(condition: bool, label: String) -> void:
	checks += 1
	if not condition:
		failures += 1
	print("%s %s" % ["PASS" if condition else "FAIL", label])

func sample(color: Color) -> Image:
	var image := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	image.fill(color)
	return image

func _initialize() -> void:
	var document := Document.new()
	var frame := document.active_frame()
	verify(frame.lighting == null, "Quadro comum não aloca luzes")
	var lighting: Resource = frame.ensure_lighting()
	var point: int = lighting.add_light(Lighting.Kind.POINT, Vector2(30.0, 25.0))
	var directional: int = lighting.add_light(Lighting.Kind.DIRECTIONAL)
	verify(point > 0 and directional > point and lighting.has_visible_lights(), "Luzes possuem identidade estável")
	verify(lighting.update_light(directional, {"direction": Vector2(4.0, 0.0)}), "Atualiza direção documental")
	verify(lighting.lights()[1].direction == Vector2.RIGHT, "Direção normalizada")
	verify(not lighting.update_light(point, {"intensity": NAN}), "Rejeita intensidade inválida")
	var copy: Resource = lighting.copy()
	verify(copy.remove_light(point) and lighting.lights().size() == 2, "Cópia não compartilha a lista de luzes")
	verify(lighting.duplicate_light(point) > directional, "Duplicação gera outra identidade")
	lighting.enabled = false
	verify(not lighting.has_visible_lights(), "Desligar suspende iluminação")

	var lower := document.active_layer()
	lower.paint_tiles[Vector2i.ZERO] = sample(Color(0.8, 0.4, 0.2, 0.8))
	var top := document.add_layer()
	top.opacity = 0.8
	top.paint_receives_light = false
	top.paint_tiles[Vector2i.ZERO] = sample(Color(0.2, 0.6, 0.7, 0.4))
	top.shadow_tiles[Vector2i.ZERO] = sample(Color(0.1, 0.1, 0.1, 0.4))
	top.tiles[Vector2i.ZERO] = sample(Color(0.1, 0.2, 0.3, 0.5))
	var baseline := document.get_pixel(Vector2i.ZERO)
	var sides := document.lighting_tile(Vector2i.ZERO)
	var receiver := sides[0].get_pixel(0, 0)
	var bypass := sides[1].get_pixel(0, 0)
	verify(receiver.a > 0.0 and bypass.a > receiver.a, "Traço e tinta optante ficam protegidos após oclusão")
	var sum := receiver + bypass
	verify(absf(sum.a - baseline.a) < 0.01 and absf(sum.r / sum.a - baseline.r) < 0.015,
		"Soma das contribuições mantém alfa e sombra artística")
	top.line_receives_light = true
	var opt_in := document.lighting_tile(Vector2i.ZERO)
	verify(opt_in[0].get_pixel(0, 0).a > receiver.a, "Traço só recebe após opção explícita")
	top.visible = false
	var hidden := document.lighting_tile(Vector2i.ZERO)
	verify(hidden[1].get_pixel(0, 0).a == 0.0, "Camada oculta não contribui com traço protegido")
	var duplicated := document.add_frame(true)
	verify(duplicated.lighting != frame.lighting and duplicated.lighting.lights() == frame.lighting.lights(),
		"Duplicar quadro mantém luzes independentes")
	var project_path := "user://lighting-model.tdraw"
	verify(Store.save_project(document, project_path).is_empty(), "Projeto grava luzes e receptores")
	var read := Store.read_project(project_path)
	verify(not read.has("error") and read.document.active_frame().lighting.lights() == duplicated.lighting.lights()
		and read.document.active_layer().line_receives_light and not read.document.active_layer().paint_receives_light,
		"Reabrir preserva luzes, receptores e quadro")
	var broken: Dictionary = lighting.to_archive()
	broken.lights.append(broken.lights[0])
	verify(not lighting.load_archive(broken), "Rejeita identificador duplicado no arquivo")
	var blocker := Blocker.new()
	var concave := PackedVector2Array([Vector2(0, 0), Vector2(20, 0), Vector2(20, 20),
		Vector2(10, 10), Vector2(0, 20)])
	verify(blocker.set_outline(concave), "Aceita bloqueador côncavo")
	verify(not blocker.update_vertex(0, Vector2(20, 0)) and blocker.vertices == concave,
		"Rejeita segmento colapsado sem alterar contorno válido")
	verify(blocker.translate(Vector2(50, 20)) and blocker.vertices[0] == Vector2(50, 20),
		"Move bloqueador em coordenadas do documento")
	verify(blocker.copy().vertices == blocker.vertices, "Cópia conserva geometria editável")
	var alpha := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	alpha.fill_rect(Rect2i(3, 4, 24, 28), Color(0.2, 0.8, 0.4, 0.75))
	var layer := document.active_layer()
	layer.visible = true
	layer.paint_tiles.clear()
	layer.tiles.clear()
	layer.opacity = 0.8
	layer.paint_tiles[Vector2i(1, 1)] = alpha
	var outlined := Blocker.alpha_outlines(layer, document.dimensions, 0.5, 1.0)
	verify(outlined.size() == 1 and Blocker.valid_outline(outlined[0]) and outlined[0][0].x >= 64.0,
		"Contorno por alfa mantém o deslocamento do bloco")
	verify(Blocker.alpha_outlines(layer, document.dimensions, 0.8, 1.0).is_empty(),
		"Alfa parcial e opacidade não superam limiar elevado")
	layer.visible = false
	verify(Blocker.alpha_outlines(layer, document.dimensions, 0.1, 1.0).is_empty(),
		"Camada oculta não gera bloqueador por alfa")
	var before := document.blocker_snapshot(duplicated)
	duplicated.shadow_blockers.append(blocker)
	document.record_blocker_change(duplicated, before)
	document.undo()
	verify(duplicated.shadow_blockers.is_empty(), "Undo remove bloqueador recém-aplicado")
	document.redo()
	verify(duplicated.shadow_blockers.size() == 1, "Redo recupera bloqueador")
	verify(Store.save_project(document, project_path).is_empty(), "Projeto grava bloqueadores")
	read = Store.read_project(project_path)
	verify(not read.has("error") and read.document.active_frame().shadow_blockers[0].vertices == blocker.vertices,
		"Reabrir conserva contorno do bloqueador")
	var relief_doc := Document.new()
	relief_doc.dimensions = Vector2i(128, 64)
	var relief_layer := relief_doc.active_layer()
	for x in range(2):
		var height := Image.create(64, 64, false, Image.FORMAT_RGBA8)
		for column in range(64):
			var level := (x * 64 + column) / 127.0
			height.fill_rect(Rect2i(column, 0, 1, 64), Color(level, level, level))
		relief_layer.height_tiles[Vector2i(x, 0)] = height
		relief_layer.paint_tiles[Vector2i(x, 0)] = sample(Color(0.5, 0.2, 0.1, 0.75))
	var left := Surface.normal_at(relief_layer, Vector2i(63, 20), relief_doc.dimensions)
	var right := Surface.normal_at(relief_layer, Vector2i(64, 20), relief_doc.dimensions)
	verify(left.x < -0.01 and left.distance_to(right) < 0.01, "Normais usam vizinhos sem costura entre blocos")
	var artwork := relief_doc.composite_image().get_data()
	var brush := Stroke.new(relief_doc, Vector2(68, 20), Color.WHITE, 7, 1.0, false, 1, false, "reflectance")
	brush.add_point(Vector2(69, 20), 1.0, true)
	brush.finish()
	verify(Surface.reflectance_at(relief_layer, Vector2i(68, 20), relief_doc.dimensions) > 0.9
		and relief_doc.composite_image().get_data() == artwork, "Pincel de reflexo não altera arte")
	relief_doc.undo()
	verify(relief_layer.reflectance_tiles.is_empty(), "Undo restaura mapa de reflexo")
	relief_doc.redo()
	var normal_png := Image.create(128, 64, false, Image.FORMAT_RGBA8)
	normal_png.fill(Color(0.9, 0.5, 0.8))
	verify(Surface.imported_tiles(normal_png, Vector2i(64, 64)).is_empty(), "Importar exige alinhamento dimensional")
	relief_doc.replace_surface(relief_layer, "normal", Surface.imported_tiles(normal_png, relief_doc.dimensions))
	var imported := Surface.normal_at(relief_layer, Vector2i(68, 20), relief_doc.dimensions)
	verify(imported.x > 0.7, "Normais importadas conservam convenção dos eixos")
	var atlas := relief_doc.lighting_tile(Vector2i(1, 0), -1, false, false, true)
	verify(atlas.size() == 5 and atlas[2].get_pixel(4, 20).a > 0.7 and atlas[0].get_pixel(4, 20).a == 0.0,
		"Atlas guarda contribuição e material da própria camada")
	verify(Store.save_project(relief_doc, project_path).is_empty(), "Salva mapas de superfície")
	read = Store.read_project(project_path)
	var from_disk: Resource = read.document.active_layer() if not read.has("error") else null
	verify(from_disk != null and from_disk.height_tiles.size() == 2 and from_disk.normal_tiles.size() == 2
		and from_disk.reflectance_tiles.size() == 1, "Reabre mapas independentes por camada")
	var channel := Export.layer_channel(relief_layer, relief_doc.dimensions, "normal")
	verify(channel.get_size() == relief_doc.dimensions and channel.get_pixel(68, 20).r > 0.8,
		"Mapa exportado preserva alinhamento")
	var copied_frame := relief_doc.add_frame(true)
	var cloned_layer: Resource = copied_frame.layers[0]
	cloned_layer.height_tiles[Vector2i.ZERO].fill(Color.BLACK)
	verify(relief_layer.height_tiles[Vector2i.ZERO].get_pixel(40, 20).r > 0.2,
		"Duplicar quadro copia mapas sem compartilhar imagens mutáveis")
	var untouched := relief_doc.add_frame(false)
	verify(untouched.layers[0].height_tiles.is_empty() and untouched.layers[0].normal_tiles.is_empty(),
		"Quadro novo inicia com mapas vazios")
	var raised := Stroke.new(relief_doc, Vector2(30, 25), Color.WHITE, 8, 1.0, false, 1, false, "height")
	raised.add_point(Vector2(30, 25), 1.0, true)
	raised.finish()
	verify(untouched.layers[0].height_tiles[Vector2i.ZERO].get_pixel(30, 25).a > 0.99,
		"Pincel de relevo preenche altura sem exigir tinta na camada")
	var erase_height := Stroke.new(relief_doc, Vector2(30, 25), Color.WHITE, 48, 1.0, true, 1, false, "height")
	erase_height.add_point(Vector2(30, 25), 1.0, true)
	erase_height.finish()
	verify(untouched.layers[0].height_tiles.is_empty() and untouched.layers[0].paint_tiles.is_empty(),
		"Borracha de relevo limpa altura sem produzir pixels de pintura")
	print("RESULT LIGHTING MODEL: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
