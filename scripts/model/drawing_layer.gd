extends Resource

const SURFACE_PLANES := ["height", "normal", "reflectance"]
const ReferenceScene = preload("res://scripts/model/reference_scene.gd")

var id := 1
var name := "Camada 1"
var visible := true
var opacity := 1.0
var paint_receives_light := true
var line_receives_light := false
var tiles: Dictionary = {}
var paint_tiles: Dictionary = {}
var shadow_tiles: Dictionary = {}
var sketch_tiles: Dictionary = {}
var reference_scene: Dictionary = {}
var reference_tiles: Dictionary = {}
var reference_cache_dimensions := Vector2i.ZERO
var height_tiles: Dictionary = {}
var normal_tiles: Dictionary = {}
var reflectance_tiles: Dictionary = {}
var relief_strength := 4.0
var specular_tint := Color.WHITE
var specular_strength := 0.0
var specular_gloss := 0.5
var sketch_visible := true
var sketch_opacity := 0.4

func _init(identifier := 1, title := "Camada 1") -> void:
	id = identifier
	name = title

func plane_tiles(plane: String) -> Dictionary:
	match plane:
		"paint": return paint_tiles
		"shadow": return shadow_tiles
		"sketch": return sketch_tiles
		"height": return height_tiles
		"normal": return normal_tiles
		"reflectance": return reflectance_tiles
	return tiles

func replace_reference(scene: Dictionary) -> void:
	if reference_scene == scene:
		return
	reference_scene = ReferenceScene.normalized(scene)
	invalidate_reference()

func invalidate_reference() -> void:
	reference_tiles.clear()
	reference_cache_dimensions = Vector2i.ZERO
