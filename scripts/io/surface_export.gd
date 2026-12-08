extends RefCounted

const Bake = preload("res://scripts/io/lighting_bake.gd")
const Surface = preload("res://scripts/drawing/surface_maps.gd")
const Store = preload("res://scripts/io/project_store.gd")
const TILE := 64

static func write_archive(document: Resource, path: String, job: Dictionary) -> String:
	var temporary := Store.temporary_path(path)
	var writer := ZIPPacker.new()
	if path.is_empty() or writer.open(temporary) != OK:
		return "Não foi possível iniciar o ZIP de iluminação."
	var manifest := {"format": "turbo-draw-surface", "version": 1, "width": document.dimensions.x,
		"height": document.dimensions.y, "fps": document.fps, "loop": document.loop,
		"normal_convention": "x-right,y-down,z-toward-viewer", "frames": []}
	var error := OK
	for frame in document.frames:
		if job.cancelled or error != OK:
			break
		var prefix := "frames/%d/" % frame.id
		var spec := {"id": frame.id, "duration_ticks": frame.duration_ticks, "base": prefix + "base.png", "layers": []}
		var base := await Bake.image_for_frame(document, frame, job.tree, false)
		if base == null:
			error = ERR_CANT_CREATE
			break
		error = Store._put(writer, spec.base, base.save_png_to_buffer())
		for layer in frame.layers:
			if job.cancelled or error != OK:
				break
			if not layer.visible or layer.opacity <= 0.0 or layer.paint_tiles.is_empty():
				continue
			var layer_prefix := "%slayer-%d/" % [prefix, layer.id]
			var layer_spec := {"id": layer.id, "name": layer.name, "paint_receives_light": layer.paint_receives_light,
				"line_receives_light": layer.line_receives_light}
			for channel in ["normal", "reflectance", "gloss"]:
				layer_spec[channel] = layer_prefix + channel + ".png"
				var image := layer_channel(layer, document.dimensions, channel)
				error = Store._put(writer, layer_spec[channel], image.save_png_to_buffer())
				var tree: SceneTree = job.tree
				await tree.process_frame
				if job.cancelled or error != OK:
					break
			spec.layers.append(layer_spec)
		manifest.frames.append(spec)
	if not job.cancelled and error == OK:
		error = Store._put(writer, "channels.json", JSON.stringify(manifest, "\t").to_utf8_buffer())
	var close_error := writer.close()
	if not job.cancelled and error == OK and close_error == OK and DirAccess.rename_absolute(temporary, path) == OK:
		return ""
	DirAccess.remove_absolute(temporary)
	return "Não foi possível concluir a exportação dos canais."

static func layer_channel(layer: Resource, dimensions: Vector2i, channel: String) -> Image:
	var output := Image.create(dimensions.x, dimensions.y, false, Image.FORMAT_RGBA8)
	for key in layer.paint_tiles:
		var paint: Image = layer.paint_tiles[key]
		var origin: Vector2i = key * TILE
		var extent := (dimensions - origin).min(Vector2i.ONE * TILE)
		for y in range(extent.y):
			for x in range(extent.x):
				var alpha: float = paint.get_pixel(x, y).a * layer.opacity
				if alpha <= 0.0:
					continue
				var point := origin + Vector2i(x, y)
				var color: Color
				match channel:
					"normal":
						var n := Surface.normal_at(layer, point, dimensions) * 0.5 + Vector3.ONE * 0.5
						color = Color(n.x, n.y, n.z, alpha)
					"reflectance":
						var strength := Surface.reflectance_at(layer, point, dimensions)
						var tint: Color = layer.specular_tint
						color = Color(tint.r * strength, tint.g * strength, tint.b * strength, alpha)
					_:
						var gloss: float = layer.specular_gloss
						color = Color(gloss, gloss, gloss, alpha)
				output.set_pixelv(point, color)
	return output
