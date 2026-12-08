extends SubViewport

const Lighting = preload("res://scripts/model/drawing_lighting.gd")
const Surface = preload("res://scripts/drawing/lighting_surface.gdshader")
const TILE := 64
const MAX_EDGES := preload("res://scripts/model/shadow_blocker.gd").MAX_TOTAL_VERTICES

var _tiles: Dictionary = {}
var _images: Dictionary = {}
var _dirty: Dictionary = {}
var _lights: Array[Dictionary] = []
var _ambient := Vector3.ZERO
var _geometry := PackedVector4Array()
var _energy := PackedVector4Array()
var _light_count := 0
var revision := 0
var _frame: Resource
var _shadow_edges := PackedVector4Array()
var _shadow_styles := PackedVector4Array()
var _shadow_softness := PackedFloat32Array()
var _shadow_count := 0

func _init() -> void:
	transparent_bg = true
	disable_3d = true
	render_target_clear_mode = CLEAR_MODE_ALWAYS
	render_target_update_mode = UPDATE_DISABLED

func invalidate(keys: Array, damage := Rect2i()) -> void:
	for key in keys:
		if not _tiles.has(key):
			continue
		if not damage.has_area() or _dirty.get(key) == true:
			_dirty[key] = true
			continue
		var tile := Rect2i(key * TILE, Vector2i.ONE * TILE)
		var region := damage.intersection(tile)
		if not region.has_area():
			continue
		region.position -= tile.position
		var previous: Variant = _dirty.get(key, Rect2i())
		_dirty[key] = previous.merge(region) if previous.has_area() else region

func reset() -> void:
	for sprite in _tiles.values():
		remove_child(sprite)
		sprite.queue_free()
	_tiles.clear()
	_images.clear()
	_dirty.clear()
	_frame = null

func present(document: Resource, frame: Resource, keys: Array, view_size: Vector2, area: Rect2,
		offset: Vector2, zoom: float, force_sketches: bool, include_sketches := true) -> void:
	var changed := false
	if _frame != frame:
		reset()
		_frame = frame
		changed = true
	var next_size := Vector2i(view_size.ceil()).max(Vector2i.ONE)
	if next_size != size:
		size = next_size
		changed = true
	var next_lights: Array[Dictionary] = frame.lighting.lights()
	var lights_changed := next_lights != _lights
	if lights_changed:
		_lights = next_lights
		_pack_lights()
		changed = true
	var shadows_changed := _pack_blockers(frame)
	changed = changed or shadows_changed
	var visible: Dictionary = {}
	for key in keys:
		var pixel := offset + Vector2(key * TILE) * zoom
		if not Rect2(pixel, Vector2.ONE * TILE * zoom).intersects(area):
			continue
		visible[key] = true
		var sprite: Sprite2D = _tiles.get(key)
		if sprite == null or _dirty.has(key):
			var damage: Variant = _dirty.get(key)
			_dirty.erase(key)
			var existing: Array[Image] = []
			if _images.has(key):
				existing = _images[key]
			var images: Array[Image] = document.lighting_tile(key, frame.id, include_sketches, force_sketches,
				true, existing, damage if damage is Rect2i else Rect2i())
			if images.is_empty():
				visible.erase(key)
				continue
			if sprite == null:
				sprite = Sprite2D.new()
				sprite.centered = false
				sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
				var shader := ShaderMaterial.new()
				shader.shader = Surface
				shader.set_shader_parameter("tile_origin", Vector2(key * TILE))
				sprite.material = shader
				sprite.texture = ImageTexture.create_from_image(images[0])
				shader.set_shader_parameter("protected_ink", ImageTexture.create_from_image(images[1]))
				add_child(sprite)
				_tiles[key] = sprite
			else:
				sprite.texture.update(images[0])
				var ink: ImageTexture = sprite.material.get_shader_parameter("protected_ink")
				ink.update(images[1])
			_images[key] = images
			_apply_surfaces(sprite.material, images)
			_apply_lights(sprite.material)
			changed = true
		elif lights_changed or shadows_changed:
			_apply_lights(sprite.material)
		var magnification := Vector2.ONE * zoom
		if sprite.position != pixel or sprite.scale != magnification:
			sprite.position = pixel
			sprite.scale = magnification
			changed = true
	for key in _tiles.keys():
		if not visible.has(key):
			var sprite: Sprite2D = _tiles[key]
			remove_child(sprite)
			sprite.queue_free()
			_tiles.erase(key)
			_images.erase(key)
			_dirty.erase(key)
			changed = true
	if changed:
		revision += 1
		render_target_update_mode = UPDATE_ONCE

func _pack_lights() -> void:
	_ambient = Vector3.ZERO
	_geometry.resize(Lighting.MAX_LIGHTS)
	_energy.resize(Lighting.MAX_LIGHTS)
	_light_count = 0
	for light in _lights:
		if not light.visible or light.intensity <= 0.0:
			continue
		var color: Color = light.color
		if light.kind == Lighting.Kind.AMBIENT:
			_ambient += Vector3(color.r, color.g, color.b) * light.intensity
			continue
		var position: Vector2 = light.position if light.kind == Lighting.Kind.POINT else light.direction
		var reach: float = light.range if light.kind == Lighting.Kind.POINT else 0.0
		_geometry[_light_count] = Vector4(position.x, position.y, reach, light.height)
		_energy[_light_count] = Vector4(color.r, color.g, color.b, light.intensity)
		_light_count += 1

func _pack_blockers(frame: Resource) -> bool:
	var layer_opacity: Dictionary = {}
	for layer in frame.layers:
		if layer.visible:
			layer_opacity[layer.id] = layer.opacity
	var edges := PackedVector4Array()
	var styles := PackedVector4Array()
	var softness := PackedFloat32Array()
	for blocker in frame.shadow_blockers:
		var points: PackedVector2Array = blocker.vertices
		var opacity: float = blocker.opacity
		if blocker.source_layer_id >= 0:
			opacity *= layer_opacity.get(blocker.source_layer_id, 0.0)
		if not blocker.visible or opacity <= 0.0 or points.size() + edges.size() > MAX_EDGES:
			continue
		var color: Color = blocker.tint
		for index in range(points.size()):
			var a := points[index]
			var b := points[(index + 1) % points.size()]
			edges.append(Vector4(a.x, a.y, b.x, b.y))
			styles.append(Vector4(color.r, color.g, color.b, opacity))
			softness.append(blocker.softness)
	var count := edges.size()
	edges.resize(MAX_EDGES)
	styles.resize(MAX_EDGES)
	softness.resize(MAX_EDGES)
	if edges == _shadow_edges and styles == _shadow_styles and softness == _shadow_softness and count == _shadow_count:
		return false
	_shadow_edges = edges
	_shadow_styles = styles
	_shadow_softness = softness
	_shadow_count = count
	return true

func _apply_surfaces(shader: ShaderMaterial, images: Array[Image]) -> void:
	var names := ["surface_colors", "surface_normals", "surface_materials"]
	shader.set_shader_parameter("surface_grid", images[2].get_size() / TILE if images.size() > 2 else Vector2i.ZERO)
	for index in range(names.size()):
		var parameter: String = names[index]
		if images.size() <= 2:
			shader.set_shader_parameter(parameter, null)
			continue
		var image := images[index + 2]
		var texture: ImageTexture = shader.get_shader_parameter(parameter)
		if texture == null or texture.get_size() != Vector2(image.get_size()):
			shader.set_shader_parameter(parameter, ImageTexture.create_from_image(image))
		else:
			texture.update(image)

func _apply_lights(shader: ShaderMaterial) -> void:
	shader.set_shader_parameter("ambient", _ambient)
	shader.set_shader_parameter("light_count", _light_count)
	shader.set_shader_parameter("geometry", _geometry)
	shader.set_shader_parameter("energy", _energy)
	shader.set_shader_parameter("blocker_edge_count", _shadow_count)
	shader.set_shader_parameter("blocker_edges", _shadow_edges)
	shader.set_shader_parameter("blocker_style", _shadow_styles)
	shader.set_shader_parameter("blocker_softness", _shadow_softness)
