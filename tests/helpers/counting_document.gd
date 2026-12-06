extends "res://scripts/model/drawing_document.gd"

var composed_pixels := 0

func _composite_pixel(sources: Array, local: Vector2i) -> Color:
	composed_pixels += 1
	return super._composite_pixel(sources, local)
