extends Resource

var id := 1
var name := "Camada 1"
var visible := true
var opacity := 1.0
var tiles: Dictionary = {}
var paint_tiles: Dictionary = {}
var shadow_tiles: Dictionary = {}
var sketch_tiles: Dictionary = {}
var sketch_visible := true
var sketch_opacity := 0.25

func _init(identifier := 1, title := "Camada 1") -> void:
	id = identifier
	name = title

func plane_tiles(plane: String) -> Dictionary:
	match plane:
		"paint": return paint_tiles
		"shadow": return shadow_tiles
		"sketch": return sketch_tiles
	return tiles
