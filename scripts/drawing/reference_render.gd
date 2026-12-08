extends RefCounted

const Scene = preload("res://scripts/model/reference_scene.gd")
const MAX_EXTENT := 2048
const TILE := 64

static func prepare_frame(document: Resource, frame: Resource, tree: SceneTree) -> bool:
	for layer in frame.layers.duplicate():
		if layer.reference_scene.is_empty() or not layer.visible or layer.opacity <= 0.0:
			continue
		if layer.reference_cache_dimensions == document.dimensions:
			continue
		var snapshot: Dictionary = layer.reference_scene.duplicate(true)
		var image := await render(snapshot, document.dimensions, tree)
		if not document.frames.has(frame):
			return false
		if not frame.layers.has(layer):
			continue
		if image == null:
			return false
		if snapshot != layer.reference_scene:
			return false
		var previous: Array = layer.reference_tiles.keys()
		layer.reference_tiles = split_tiles(image)
		layer.reference_cache_dimensions = document.dimensions
		previous.append_array(layer.reference_tiles.keys())
		document.reference_rendered.emit(previous, frame.id)
	return true

static func render(scene: Dictionary, dimensions: Vector2i, tree: SceneTree) -> Image:
	if DisplayServer.get_name() == "headless" or not Scene.valid(scene):
		return null
	var scale := minf(1.0, float(MAX_EXTENT) / maxi(dimensions.x, dimensions.y))
	var viewport := SubViewport.new()
	viewport.size = (Vector2(dimensions) * scale).round().max(Vector2(2, 2))
	viewport.transparent_bg = true
	viewport.own_world_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	tree.root.add_child(viewport)
	var model := Node3D.new()
	viewport.add_child(model)
	var environment := WorldEnvironment.new()
	environment.environment = Environment.new()
	environment.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.environment.ambient_light_color = Color("#d8e3fa")
	environment.environment.ambient_light_energy = 0.4
	model.add_child(environment)
	var camera := Camera3D.new()
	model.add_child(camera)
	camera.projection = Camera3D.PROJECTION_PERSPECTIVE if scene.camera.perspective else Camera3D.PROJECTION_ORTHOGONAL
	camera.size = scene.camera.size
	camera.fov = scene.camera.get("fov", 75.0)
	camera.position = Scene.vec(scene.camera.eye)
	var direction := (Scene.vec(scene.camera.target) - camera.position).normalized()
	camera.look_at(Scene.vec(scene.camera.target), Vector3.BACK if absf(direction.dot(Vector3.UP)) > 0.999 else Vector3.UP)
	camera.make_current()
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Scene.vec(scene.light.rotation)
	light.light_color = Color(scene.light.color)
	light.light_energy = scene.light.energy
	model.add_child(light)
	var nodes := {0: model}
	for part in scene.parts:
		var mesh := MeshInstance3D.new()
		match part.shape:
			"box": mesh.mesh = BoxMesh.new()
			"sphere": mesh.mesh = SphereMesh.new()
			"cylinder": mesh.mesh = CylinderMesh.new()
			"capsule": mesh.mesh = CapsuleMesh.new()
		var material := StandardMaterial3D.new()
		var color := Color(part.color)
		color.a = part.opacity
		material.albedo_color = color
		material.roughness = part.roughness
		if part.opacity < 1.0:
			material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mesh.material_override = material
		mesh.position = Scene.vec(part.position)
		mesh.rotation_degrees = Scene.vec(part.rotation)
		mesh.scale = Scene.vec(part.scale)
		nodes[int(part.parent)].add_child(mesh)
		nodes[int(part.id)] = mesh
	await RenderingServer.frame_post_draw
	var image := viewport.get_texture().get_image()
	tree.root.remove_child(viewport)
	viewport.queue_free()
	if image != null:
		image.convert(Image.FORMAT_RGBA8)
		for part in scene.parts:
			if part.opacity > 0.0 and part.opacity < 1.0:
				image = _straight_alpha(image)
				break
		if image.get_size() != dimensions:
			image.resize(dimensions.x, dimensions.y, Image.INTERPOLATE_NEAREST)
	return image

static func _straight_alpha(image: Image) -> Image:
	var rgba := image.get_data()
	var changed := false
	for alpha_index in range(3, rgba.size(), 4):
		var alpha := int(rgba[alpha_index])
		if alpha == 0 or alpha == 255:
			continue
		changed = true
		for channel in range(alpha_index - 3, alpha_index):
			rgba[channel] = mini(255, roundi(float(rgba[channel]) * 255.0 / alpha))
	if changed:
		return Image.create_from_data(image.get_width(), image.get_height(), false, Image.FORMAT_RGBA8, rgba)
	return image

static func split_tiles(image: Image) -> Dictionary:
	var keys: Dictionary = {}
	var used := image.get_used_rect()
	if not used.has_area():
		return keys
	for y in range(used.position.y / TILE, (used.end.y - 1) / TILE + 1):
		for x in range(used.position.x / TILE, (used.end.x - 1) / TILE + 1):
			var key := Vector2i(x, y)
			var source := Rect2i(key * TILE, Vector2i.ONE * TILE).intersection(Rect2i(Vector2i.ZERO, image.get_size()))
			var tile := Image.create(TILE, TILE, false, Image.FORMAT_RGBA8)
			tile.blit_rect(image, source, Vector2i.ZERO)
			if not tile.is_invisible():
				keys[key] = tile
	return keys
