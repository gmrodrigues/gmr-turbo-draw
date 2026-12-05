extends Resource

var id := 1
var name := "Camada 1"
var visible := true
var opacity := 1.0
var tiles: Dictionary = {}
var sketch_tiles: Dictionary = {}
var sketch_visible := false
var sketch_opacity := 0.25

func _init(identifier := 1, title := "Camada 1") -> void:
	id = identifier
	name = title
