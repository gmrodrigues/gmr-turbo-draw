extends "res://scripts/model/drawing_document.gd"

var composed_pixels := 0

func _composite_pixel(sources: Array, local: Vector2i) -> Color:
	composed_pixels += 1
	return super._composite_pixel(sources, local)

var prefix_builds := 0
var suffix_pixels := 0

func prepare_sketch_tile(key: Vector2i, layer_id: int, frame_id := -1, force := false) -> Dictionary:
	prefix_builds += 1
	return super.prepare_sketch_tile(key, layer_id, frame_id, force)

func update_sketch_tile(result: Image, cache: Dictionary, region: Rect2i) -> void:
	suffix_pixels += region.get_area()
	super.update_sketch_tile(result, cache, region)
