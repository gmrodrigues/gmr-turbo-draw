extends RefCounted

const Document = preload("res://scripts/model/drawing_document.gd")
const Layer = preload("res://scripts/model/drawing_layer.gd")
const FORMAT := "gmr-turbo-draw"
const Blocker = preload("res://scripts/model/shadow_blocker.gd")
const BASE_VERSION := 6
const LIGHTING_VERSION := 7
const VERSION := 8
const ReferenceScene = preload("res://scripts/model/reference_scene.gd")
const MAX_ARCHIVE_BYTES := 256 * 1024 * 1024
const MAX_MANIFEST_BYTES := 4 * 1024 * 1024
const MAX_TILES := 16384
const PNG_SIGNATURE := [137, 80, 78, 71, 13, 10, 26, 10]

static func png_dimensions(bytes: PackedByteArray) -> Vector2i:
	if bytes.size() < 24:
		return Vector2i.ZERO
	for i in range(8):
		if bytes[i] != PNG_SIGNATURE[i]:
			return Vector2i.ZERO
	if bytes.slice(12, 16).get_string_from_ascii() != "IHDR":
		return Vector2i.ZERO
	var width := (int(bytes[16]) << 24) | (int(bytes[17]) << 16) | (int(bytes[18]) << 8) | int(bytes[19])
	var height := (int(bytes[20]) << 24) | (int(bytes[21]) << 16) | (int(bytes[22]) << 8) | int(bytes[23])
	if width < 1 or height < 1 or width > Document.MAX_DIMENSION or height > Document.MAX_DIMENSION:
		return Vector2i.ZERO
	return Vector2i(width, height)

static func _integer(value: Variant) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and float(value) == floorf(float(value))

static func _failure(message: String) -> Dictionary:
	return {"error": message}

# Bound decompression and decoded tile memory before ZIPReader reads any entry.
# Standard ZIP only: no encryption, multidisk or ZIP64. Never extract paths.
static func _zip_entries(path: String) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return _failure("Não foi possível ler o projeto.")
	var length := file.get_length()
	if length < 22 or length > MAX_ARCHIVE_BYTES:
		return _failure("Arquivo inválido ou maior que 256 MiB.")
	file.seek(maxi(0, length - 65557))
	var tail := file.get_buffer(mini(length, 65557))
	var end := -1
	for position in range(tail.size() - 22, -1, -1):
		if tail.decode_u32(position) == 0x06054b50 and position + 22 + tail.decode_u16(position + 20) == tail.size():
			end = position
			break
	if end < 0 or tail.decode_u16(end + 4) != 0 or tail.decode_u16(end + 6) != 0:
		return _failure("Arquivo .tdraw inválido.")
	var count := tail.decode_u16(end + 10)
	var size := tail.decode_u32(end + 12)
	var offset := tail.decode_u32(end + 16)
	if count < 1 or count > MAX_TILES + Document.MAX_FRAMES * (Document.MAX_LAYERS * 4 + 2) + 2 or tail.decode_u16(end + 8) != count or size > 8 * 1024 * 1024 or offset + size > length - tail.size() + end:
		return _failure("Estrutura ou limites do projeto inválidos.")
	file.seek(offset)
	var central := file.get_buffer(size)
	var position := 0
	var entries: Dictionary = {}
	var expanded := 0
	for i in range(count):
		if position + 46 > central.size() or central.decode_u32(position) != 0x02014b50:
			return _failure("Índice ZIP inválido.")
		var flags := central.decode_u16(position + 8)
		var method := central.decode_u16(position + 10)
		var compressed := central.decode_u32(position + 20)
		var uncompressed := central.decode_u32(position + 24)
		var name_length := central.decode_u16(position + 28)
		var extra_length := central.decode_u16(position + 30)
		var comment_length := central.decode_u16(position + 32)
		var entry_end := position + 46 + name_length + extra_length + comment_length
		if entry_end > central.size() or name_length == 0:
			return _failure("Entrada ZIP truncada.")
		var name := central.slice(position + 46, position + 46 + name_length).get_string_from_utf8()
		var limit := MAX_MANIFEST_BYTES if name == "manifest.json" else 128 * 1024
		if entries.has(name) or flags & 1 or method not in [0, 8] or uncompressed > limit or compressed > MAX_ARCHIVE_BYTES or central.decode_u32(position + 42) >= offset:
			return _failure("Entrada ZIP duplicada ou não suportada.")
		expanded += uncompressed
		if expanded > MAX_ARCHIVE_BYTES:
			return _failure("Projeto excede o limite de leitura.")
		entries[name] = uncompressed
		position = entry_end
	if position != central.size() or not entries.has("manifest.json"):
		return _failure("Manifesto ausente ou índice inválido.")
	return {"entries": entries}

static func read_project(path: String) -> Dictionary:
	var operation: Callable = read_project_interactive
	return operation.call(path, {})

static func read_project_interactive(path: String, job: Dictionary) -> Dictionary:
	var checked := _zip_entries(path)
	if checked.has("error"):
		return checked
	var reader := ZIPReader.new()
	if reader.open(path) != OK:
		return _failure("Não foi possível abrir o projeto.")
	var result := await _read_manifest(reader, checked.entries, job)
	reader.close()
	return result

static func _read_manifest(reader: ZIPReader, entries: Dictionary, job: Dictionary) -> Dictionary:
	var parser := JSON.new()
	if parser.parse(reader.read_file("manifest.json").get_string_from_utf8()) != OK or not parser.data is Dictionary:
		return _failure("Manifesto JSON inválido.")
	var data: Dictionary = parser.data
	if data.get("format") != FORMAT or not _integer(data.get("version")) or (data.version < 1 or data.version > VERSION):
		return _failure("Formato ou versão de projeto não suportado.")
	if not _integer(data.get("width")) or not _integer(data.get("height")) or data.width < 1 or data.height < 1 or data.width > Document.MAX_DIMENSION or data.height > Document.MAX_DIMENSION:
		return _failure("Dimensões do projeto inválidas.")
	var specifications: Array
	var active := 1
	var fps := 12
	var loop := true
	if data.version == 1:
		specifications = [{"id": 1, "duration_ticks": 1, "active_layer_id": data.get("active_layer_id"), "layers": data.get("layers")}]
	else:
		if not data.get("frames") is Array or data.frames.is_empty() or data.frames.size() > Document.MAX_FRAMES:
			return _failure("Quantidade de quadros inválida.")
		if not _integer(data.get("fps")) or data.fps < 1 or data.fps > 120 or not data.get("loop") is bool or not _integer(data.get("active_frame_id")) or data.active_frame_id < 1 or data.active_frame_id > 2147483647:
			return _failure("FPS, loop ou quadro ativo inválido.")
		specifications = data.frames
		fps = int(data.fps)
		loop = data.loop
		active = int(data.active_frame_id)
	var document := Document.new()
	document.dimensions = Vector2i(int(data.width), int(data.height))
	document.frames.clear()
	document.fps = fps
	document.loop = loop
	var legacy_grid: bool = data.version == 3 and data.has("grid") and not data.has("show_all_sketches")
	if data.version >= 3 and not legacy_grid:
		if not data.get("show_all_sketches") is bool:
			return _failure("Visibilidade global dos esboços inválida.")
		document.show_all_sketches = data.show_all_sketches
		for field in ["current_sketch_color", "other_sketch_color"]:
			var fallback: Color = Document.DEFAULT_CURRENT_SKETCH_COLOR if field == "current_sketch_color" else Document.DEFAULT_OTHER_SKETCH_COLOR
			var value: Variant = data.get(field, fallback.to_html(false))
			if not value is String or value.length() != 6:
				return _failure("Cor de esboço inválida.")
			for digit in value.to_lower():
				if digit not in "0123456789abcdef":
					return _failure("Cor de esboço inválida.")
			document.set(field, Color("#" + value))
	var selected: Variant = data.get("last_chosen_color", "293b69ff")
	if not selected is String or selected.length() != 8:
		return _failure("Última cor escolhida inválida.")
	for digit in selected.to_lower():
		if digit not in "0123456789abcdef":
			return _failure("Última cor escolhida inválida.")
	document.last_chosen_color = Color("#" + selected)
	var expected: Dictionary = {"manifest.json": true}
	var frame_ids: Dictionary = {}
	var layer_ids: Dictionary = {}
	var totals := {"tiles": 0}
	for spec in specifications:
		if not spec is Dictionary or not _integer(spec.get("id")) or spec.id < 1 or spec.id > 2147483647 or frame_ids.has(int(spec.id)):
			return _failure("Identificador de quadro inválido.")
		if not _integer(spec.get("duration_ticks")) or spec.duration_ticks < 1 or spec.duration_ticks > 600:
			return _failure("Duração do quadro inválida (1 a 600 exposições).")
		var frame := Document.Frame.new(int(spec.id))
		frame.duration_ticks = int(spec.duration_ticks)
		if data.version >= 7 and spec.has("lighting") and not frame.ensure_lighting().load_archive(spec.lighting):
			return _failure("Iluminação do quadro inválida.")
		if data.version >= 7 and spec.has("blockers"):
			if not spec.blockers is Array or spec.blockers.size() > Blocker.MAX_TOTAL_VERTICES / 3:
				return _failure("Quantidade de bloqueadores inválida.")
			var total_vertices := 0
			for entry in spec.blockers:
				var blocker := Blocker.new()
				if not blocker.load_archive(entry):
					return _failure("Bloqueador inválido.")
				total_vertices += blocker.vertices.size()
				if total_vertices > Blocker.MAX_TOTAL_VERTICES:
					return _failure("Limite de vértices de bloqueadores excedido.")
				frame.shadow_blockers.append(blocker)
		var prefix := "" if data.version == 1 else "frames/%d/" % frame.id
		var error := await _read_layers(spec, frame, document, reader, entries, expected, layer_ids, totals, prefix, 2 if legacy_grid else int(data.version), job)
		if not error.is_empty():
			return _failure(error)
		frame_ids[frame.id] = true
		document.next_frame_id = maxi(document.next_frame_id, frame.id + 1)
		document.frames.append(frame)
	if entries.size() != expected.size() or not frame_ids.has(active):
		return _failure("Quadro ativo ou conteúdo extra do arquivo inválido.")
	document.active_frame_id = active
	if data.version >= 6 or data.has("grid"):
		var grid_error: String = document.grid.apply(data.get("grid"), document.dimensions)
		if not grid_error.is_empty():
			return _failure(grid_error)
	return {"document": document}

static func _read_layers(frame_spec: Dictionary, frame: Resource, document: Resource, reader: ZIPReader, entries: Dictionary, expected: Dictionary, ids: Dictionary, totals: Dictionary, prefix: String, version: int, job: Dictionary) -> String:
	if not frame_spec.get("layers") is Array or frame_spec.layers.is_empty() or frame_spec.layers.size() > Document.MAX_LAYERS:
		return "Quantidade de camadas inválida."
	var local_ids: Dictionary = {}
	for spec in frame_spec.layers:
		if not spec is Dictionary or not _integer(spec.get("id")) or spec.id < 1 or spec.id > 2147483647 or ids.has(int(spec.id)):
			return "Identificador de camada inválido."
		if not spec.get("name") is String or spec.name.strip_edges().is_empty() or spec.name.length() > 128 or not spec.get("visible") is bool:
			return "Nome ou visibilidade de camada inválidos."
		if not (spec.get("opacity") is float or spec.get("opacity") is int) or not is_finite(spec.opacity) or spec.opacity < 0 or spec.opacity > 1 or not spec.get("tiles") is Array:
			return "Opacidade ou blocos de camada inválidos."
		var layer := Layer.new(int(spec.id), spec.name)
		layer.visible = spec.visible
		layer.opacity = float(spec.opacity)
		ids[layer.id] = true
		local_ids[layer.id] = true
		document.next_layer_id = maxi(document.next_layer_id, layer.id + 1)
		var base := prefix + "layers/%d/" % layer.id
		var error := await _read_tiles(spec.tiles, layer.tiles, document, reader, entries, expected, totals, base, job)
		if not error.is_empty():
			return error
		if version >= 3:
			if not spec.get("sketch_visible") is bool or not spec.get("sketch_tiles") is Array:
				return "Metadados de esboço inválidos."
			layer.sketch_visible = spec.sketch_visible
			var opacity: Variant = spec.get("sketch_opacity", 0.4)
			if not (opacity is float or opacity is int) or not is_finite(float(opacity)) or opacity < 0 or opacity > 1:
				return "Opacidade de esboço inválida."
			layer.sketch_opacity = float(opacity)
			error = await _read_tiles(spec.sketch_tiles, layer.sketch_tiles, document, reader, entries, expected, totals, base + "sketch/", job)
			if not error.is_empty():
				return error
		if version >= 4:
			for plane in ["paint", "shadow"]:
				var field: String = plane + "_tiles"
				if not spec.get(field) is Array:
					return "Subcamada inválida."
				error = await _read_tiles(spec[field], layer.plane_tiles(plane), document, reader, entries, expected, totals, base + plane + "/", job)
				if not error.is_empty():
					return error
		if version >= 7:
			for field in ["paint_receives_light", "line_receives_light"]:
				if spec.has(field):
					if not spec[field] is bool:
						return "Política de iluminação da camada inválida."
					layer.set(field, spec[field])
			for plane in Document.Layer.SURFACE_PLANES:
				var field: String = plane + "_tiles"
				if not spec.has(field):
					continue
				if not spec[field] is Array:
					return "Mapa de superfície inválido."
				error = await _read_tiles(spec[field], layer.plane_tiles(plane), document, reader, entries, expected, totals, base + plane + "/", job)
				if not error.is_empty():
					return error
			if spec.has("surface") and not _read_surface(layer, spec.surface):
				return "Material da camada inválido."
		if version >= 8 and spec.has("reference_scene"):
			if not ReferenceScene.valid(spec.reference_scene) or not layer.tiles.is_empty() or not layer.paint_tiles.is_empty() or not layer.shadow_tiles.is_empty() or not layer.sketch_tiles.is_empty():
				return "Cena de referência 3D inválida."
			for plane in Document.Layer.SURFACE_PLANES:
				if not layer.plane_tiles(plane).is_empty():
					return "Mapas 2D não pertencem à cena 3D."
			layer.replace_reference(spec.reference_scene)
		frame.layers.append(layer)
	if not _integer(frame_spec.get("active_layer_id")) or frame_spec.active_layer_id < 1 or frame_spec.active_layer_id > 2147483647 or not local_ids.has(int(frame_spec.active_layer_id)):
		return "Camada ativa inválida."
	frame.active_layer_id = int(frame_spec.active_layer_id)
	return ""

static func _read_surface(layer: Resource, value: Variant) -> bool:
	if not value is Dictionary:
		return false
	for field in ["relief_strength", "specular_strength", "specular_gloss"]:
		var number: Variant = value.get(field)
		var limit := 32.0 if field == "relief_strength" else 1.0
		if not (number is int or number is float) or not is_finite(number) or number < 0.0 or number > limit:
			return false
	var tint: Variant = value.get("specular_tint")
	if not tint is String or tint.length() != 6 or not Color.html_is_valid(tint):
		return false
	layer.relief_strength = value.relief_strength
	layer.specular_strength = value.specular_strength
	layer.specular_gloss = value.specular_gloss
	layer.specular_tint = Color(tint)
	return true

static func _read_tiles(specifications: Array, target: Dictionary, document: Resource, reader: ZIPReader, entries: Dictionary, expected: Dictionary, totals: Dictionary, prefix: String, job: Dictionary) -> String:
	for tile in specifications:
		if not job.is_empty() and Time.get_ticks_usec() >= job.deadline:
			if not await _checkpoint(job, totals.tiles):
				return "Operação cancelada."
		totals.tiles += 1
		if totals.tiles > MAX_TILES or not tile is Dictionary or not _integer(tile.get("x")) or not _integer(tile.get("y")):
			return "Blocos inválidos ou acima do limite de 16384."
		if tile.x < 0 or tile.y < 0 or tile.x >= ceili(float(document.dimensions.x) / Document.TILE_SIZE) or tile.y >= ceili(float(document.dimensions.y) / Document.TILE_SIZE):
			return "Bloco fora das dimensões do documento."
		var key := Vector2i(int(tile.x), int(tile.y))
		var name := prefix + "%d_%d.png" % [key.x, key.y]
		if tile.get("file") != name or not entries.has(name) or expected.has(name):
			return "Caminho de bloco ausente, duplicado ou inválido."
		expected[name] = true
		var directory := name.get_base_dir()
		while not directory.is_empty():
			if entries.has(directory + "/"):
				expected[directory + "/"] = true
			directory = directory.get_base_dir()
		var bytes := reader.read_file(name)
		if bytes.size() != entries[name] or png_dimensions(bytes) != Vector2i(Document.TILE_SIZE, Document.TILE_SIZE):
			return "PNG de bloco inválido."
		var image := Image.new()
		if image.load_png_from_buffer(bytes) != OK:
			return "Falha ao decodificar um bloco PNG."
		image.convert(Image.FORMAT_RGBA8)
		var remaining: Vector2i = document.dimensions - key * Document.TILE_SIZE
		if remaining.x < Document.TILE_SIZE:
			for y in range(mini(remaining.y, Document.TILE_SIZE)):
				for x in range(remaining.x, Document.TILE_SIZE):
					if image.get_pixel(x, y).a != 0:
						return "Bloco contém pixels fora da página."
		if remaining.y < Document.TILE_SIZE:
			for y in range(remaining.y, Document.TILE_SIZE):
				for x in range(Document.TILE_SIZE):
					if image.get_pixel(x, y).a != 0:
						return "Bloco contém pixels fora da página."
		if not image.is_invisible():
			target[key] = image
	return ""

static func temporary_path(path: String) -> String:
	return path + ".tmp-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()]

static func _put(writer: ZIPPacker, path: String, bytes: PackedByteArray) -> Error:
	var error := writer.start_file(path)
	if error != OK:
		return error
	error = writer.write_file(bytes)
	var closing := writer.close_file()
	return error if error != OK else closing

static func _checkpoint(job: Dictionary, tiles: int) -> bool:
	job.tiles = tiles
	job.update.call()
	var tree: SceneTree = job.tree
	await tree.process_frame
	job.deadline = Time.get_ticks_usec() + 6000
	return not job.cancelled

static func save_project(document: Resource, path: String) -> String:
	var operation: Callable = save_project_interactive
	return operation.call(document, path, {})

static func save_project_interactive(document: Resource, path: String, job: Dictionary) -> String:
	if path.is_empty():
		return "Escolha um caminho para salvar."
	var data := {"format": FORMAT, "version": BASE_VERSION, "width": document.dimensions.x, "height": document.dimensions.y,
		"last_chosen_color": document.last_chosen_color.to_html(true), "grid": document.grid.to_dictionary(), "active_frame_id": document.active_frame_id, "fps": document.fps, "loop": document.loop, "show_all_sketches": document.show_all_sketches, "current_sketch_color": document.current_sketch_color.to_html(false), "other_sketch_color": document.other_sketch_color.to_html(false), "frames": []}
	var count := 0
	for frame in document.frames:
		var frame_spec := {"id": frame.id, "duration_ticks": frame.duration_ticks, "active_layer_id": frame.active_layer_id, "layers": []}
		if frame.lighting != null:
			frame_spec.lighting = frame.lighting.to_archive()
			data.version = maxi(data.version, LIGHTING_VERSION)
		if not frame.shadow_blockers.is_empty():
			frame_spec.blockers = []
			for blocker in frame.shadow_blockers:
				frame_spec.blockers.append(blocker.to_archive())
			data.version = maxi(data.version, LIGHTING_VERSION)
		for layer in frame.layers:
			var spec := {"id": layer.id, "name": layer.name, "visible": layer.visible, "opacity": layer.opacity, "sketch_visible": layer.sketch_visible, "sketch_opacity": layer.sketch_opacity, "tiles": [], "sketch_tiles": [], "paint_tiles": [], "shadow_tiles": []}
			if not layer.paint_receives_light:
				spec.paint_receives_light = false
				data.version = maxi(data.version, LIGHTING_VERSION)
			if layer.line_receives_light:
				spec.line_receives_light = true
				data.version = maxi(data.version, LIGHTING_VERSION)
			for key in layer.tiles:
				count += 1
				spec.tiles.append({"x": key.x, "y": key.y, "file": "frames/%d/layers/%d/%d_%d.png" % [frame.id, layer.id, key.x, key.y]})
			for key in layer.sketch_tiles:
				count += 1
				spec.sketch_tiles.append({"x": key.x, "y": key.y, "file": "frames/%d/layers/%d/sketch/%d_%d.png" % [frame.id, layer.id, key.x, key.y]})
			for plane in ["paint", "shadow"]:
				for key in layer.plane_tiles(plane):
					count += 1
					spec[plane + "_tiles"].append({"x": key.x, "y": key.y, "file": "frames/%d/layers/%d/%s/%d_%d.png" % [frame.id, layer.id, plane, key.x, key.y]})
			if layer.relief_strength != 4.0 or layer.specular_strength != 0.0 or layer.specular_gloss != 0.5 or layer.specular_tint != Color.WHITE:
				spec.surface = {"relief_strength": layer.relief_strength, "specular_strength": layer.specular_strength,
					"specular_gloss": layer.specular_gloss, "specular_tint": layer.specular_tint.to_html(false)}
				data.version = maxi(data.version, LIGHTING_VERSION)
			for plane in Document.Layer.SURFACE_PLANES:
				var tiles: Dictionary = layer.plane_tiles(plane)
				if not tiles.is_empty():
					var field := "%s_tiles" % plane
					spec[field] = []
					data.version = maxi(data.version, LIGHTING_VERSION)
					for key in tiles:
						count += 1
						spec[field].append({"x": key.x, "y": key.y, "file": "frames/%d/layers/%d/%s/%d_%d.png" % [frame.id, layer.id, plane, key.x, key.y]})
			if not layer.reference_scene.is_empty():
				spec.reference_scene = layer.reference_scene
				data.version = VERSION
			frame_spec.layers.append(spec)
		data.frames.append(frame_spec)
	if count > MAX_TILES:
		return "Projeto excede 16384 blocos; o documento atual foi preservado."
	var temp := temporary_path(path)
	var writer := ZIPPacker.new()
	if writer.open(temp) != OK:
		return "Não foi possível gravar nesse local. Verifique a pasta e as permissões."
	var error := _put(writer, "manifest.json", JSON.stringify(data).to_utf8_buffer())
	var written := 0
	if not job.is_empty():
		job.total = count
	for frame in document.frames:
		if error != OK:
			break
		for layer in frame.layers:
			if error != OK:
				break
			for plane in ["line", "sketch", "paint", "shadow"] + Document.Layer.SURFACE_PLANES:
				if error != OK:
					break
				var prefix := "frames/%d/layers/%d/" % [frame.id, layer.id]
				if plane != "line":
					prefix += plane + "/"
				var tiles: Dictionary = layer.plane_tiles(plane)
				for key in tiles:
					if not job.is_empty() and Time.get_ticks_usec() >= job.deadline:
						if not await _checkpoint(job, written):
							error = ERR_SKIP
							break
					error = _put(writer, prefix + "%d_%d.png" % [key.x, key.y], tiles[key].save_png_to_buffer())
					if error != OK:
						break
					written += 1
	var closing := writer.close()
	if error == OK:
		error = closing
	if error == OK:
		if not job.is_empty():
			job.phase = "Verificando projeto"
			if Time.get_ticks_usec() >= job.deadline and not await _checkpoint(job, 0):
				DirAccess.remove_absolute(temp)
				return "Operação cancelada."
		var verified := await read_project_interactive(temp, job)
		if verified.has("error"):
			DirAccess.remove_absolute(temp)
			return "Falha ao conferir o projeto gravado: " + verified.error
	if error == OK and not job.is_empty() and job.cancelled:
		error = ERR_SKIP
	if error == OK:
		error = DirAccess.rename_absolute(temp, path)
	if error != OK:
		DirAccess.remove_absolute(temp)
		return "Falha ao salvar o projeto. O arquivo anterior e o documento foram preservados."
	return ""
