extends Resource

const Selection = preload("res://scripts/drawing/selection.gd")
const Lighting = preload("res://scripts/model/drawing_lighting.gd")
# Editing aid only; never serialized or included in exported artwork.
var selection := Selection.new()

var lighting: Resource
var shadow_blockers: Array[Resource] = []
var art_revision := 0
var id := 1
var duration_ticks := 1
var layers: Array[Resource] = []
var active_layer_id := 1

func _init(identifier := 1) -> void:
	id = identifier

func ensure_lighting() -> Resource:
	if lighting == null:
		lighting = Lighting.new()
	return lighting
