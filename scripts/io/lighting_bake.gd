extends RefCounted

const ReferenceRender = preload("res://scripts/drawing/reference_render.gd")
const LightView = preload("res://scripts/ui/lighting_view.gd")
const CHUNK := 1024

static func frame_is_lit(frame: Resource) -> bool:
	return frame.lighting != null and frame.lighting.has_visible_lights()

static func image_for_frame(document: Resource, frame: Resource, tree: SceneTree, illuminated := true) -> Image:
	if document.frame_has_references(frame) and not await ReferenceRender.prepare_frame(document, frame, tree):
		return null
	if not illuminated or not frame_is_lit(frame):
		return document.composite_image(frame.id)
	if DisplayServer.get_name() == "headless":
		return null
	var target := LightView.new()
	tree.root.add_child(target)
	var output := Image.create(document.dimensions.x, document.dimensions.y, false, Image.FORMAT_RGBA8)
	var keys: Array = document.composite_keys(frame.id)
	for y in range(0, document.dimensions.y, CHUNK):
		for x in range(0, document.dimensions.x, CHUNK):
			var origin := Vector2i(x, y)
			var extent: Vector2i = (document.dimensions - origin).min(Vector2i.ONE * CHUNK)
			var target_size := extent.max(Vector2i(2, 2))
			target.present(document, frame, keys, Vector2(target_size), Rect2(Vector2.ZERO, Vector2(extent)),
				-Vector2(origin), 1.0, false, false)
			await RenderingServer.frame_post_draw
			var pixels := target.get_texture().get_image()
			if pixels == null or pixels.get_size() != target_size:
				tree.root.remove_child(target)
				target.queue_free()
				return null
			output.blit_rect(pixels, Rect2i(Vector2i.ZERO, extent), origin)
	tree.root.remove_child(target)
	target.queue_free()
	return output
