extends Resource

const Selection = preload("res://scripts/drawing/selection.gd")
# Editing aid only; never serialized or included in exported artwork.
var selection := Selection.new()

var id := 1
var duration_ticks := 1
var layers: Array[Resource] = []
var active_layer_id := 1

func _init(identifier := 1) -> void:
	id = identifier
