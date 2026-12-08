extends RefCounted

const Document = preload("res://scripts/model/drawing_document.gd")
const Store = preload("res://scripts/io/project_store.gd")

static func read_png_layer(path: String, dimensions: Vector2i) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {"error": "Não foi possível ler o PNG."}
	if file.get_length() > Store.MAX_ARCHIVE_BYTES or Store.png_dimensions(file.get_buffer(24)) == Vector2i.ZERO:
		return {"error": "PNG inválido ou acima dos limites (8192 px por dimensão e 256 MiB)."}
	file.seek(0)
	var image := Image.new()
	if image.load_png_from_buffer(file.get_buffer(file.get_length())) != OK:
		return {"error": "Não foi possível decodificar o PNG."}
	image.convert(Image.FORMAT_RGBA8)
	var tiles: Dictionary = {}
	var width := mini(image.get_width(), dimensions.x)
	var height := mini(image.get_height(), dimensions.y)
	for y in range(0, height, Document.TILE_SIZE):
		for x in range(0, width, Document.TILE_SIZE):
			var tile := Image.create(Document.TILE_SIZE, Document.TILE_SIZE, false, Image.FORMAT_RGBA8)
			tile.blit_rect(image, Rect2i(x, y, mini(Document.TILE_SIZE, width - x), mini(Document.TILE_SIZE, height - y)), Vector2i.ZERO)
			if not tile.is_invisible():
				tiles[Vector2i(x / Document.TILE_SIZE, y / Document.TILE_SIZE)] = tile
	return {"tiles": tiles, "name": path.get_file().get_basename().left(128)}

static func export_png(document: Resource, path: String) -> String:
	return write_png(document.composite_image(), path)

static func write_png(image: Image, path: String) -> String:
	if path.is_empty() or not DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(path.get_base_dir())):
		return "A pasta de destino não existe. Escolha um local para exportar."
	var temp := Store.temporary_path(path)
	var error := image.save_png(temp)
	if error == OK:
		error = DirAccess.rename_absolute(temp, path)
	if error != OK:
		DirAccess.remove_absolute(temp)
		return "Não foi possível exportar o PNG. Verifique a pasta e as permissões."
	return ""
