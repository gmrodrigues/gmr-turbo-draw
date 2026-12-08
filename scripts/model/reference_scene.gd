extends RefCounted

const MAX_PARTS := 50
const SHAPES := ["box", "sphere", "cylinder", "capsule"]

static func starter() -> Dictionary:
	return {"camera": {"eye": [3.0, 2.2, 5.0], "target": [0.0, 0.0, 0.0], "size": 4.0, "fov": 75.0, "perspective": false},
		"light": {"rotation": [-42.0, -30.0, 0.0], "color": "fff1dd", "energy": 1.7},
		"parts": [{"id": 1, "parent": 0, "name": "Esfera", "shape": "sphere", "position": [0.0, 0.0, 0.0],
			"rotation": [0.0, 0.0, 0.0], "scale": [1.0, 1.0, 1.0], "color": "b86b4c",
			"opacity": 1.0, "roughness": 0.55}]}

static func valid(scene: Variant) -> bool:
	if not scene is Dictionary:
		return false
	var camera: Variant = scene.get("camera")
	if not camera is Dictionary or not _vector(camera.get("eye"), -128, 128) or not _vector(camera.get("target"), -128, 128):
		return false
	var distance := vec(camera.eye) - vec(camera.target)
	if distance.length_squared() < 0.01 or not _bounded(camera.get("size"), 0.1, 64.0) or not camera.get("perspective") is bool:
		return false
	if not _bounded(camera.get("fov", 75.0), 5.0, 120.0):
		return false
	var light: Variant = scene.get("light")
	if not light is Dictionary or not _vector(light.get("rotation"), -360, 360):
		return false
	if not _rgb(light.get("color")) or not _bounded(light.get("energy"), 0.0, 8.0):
		return false
	var parts: Variant = scene.get("parts")
	if not parts is Array or parts.size() > MAX_PARTS:
		return false
	var identifiers := {0: true}
	for part in parts:
		if not part is Dictionary or not _id(part.get("id"), 1) or not _id(part.get("parent"), 0):
			return false
		if identifiers.has(int(part.id)) or not identifiers.has(int(part.parent)):
			return false
		identifiers[int(part.id)] = true
		if not part.get("name") is String or part.name.is_empty() or part.name.length() > 128 or not part.get("shape") in SHAPES:
			return false
		if not _vector(part.get("position"), -64, 64) or not _vector(part.get("rotation"), -360, 360) or not _vector(part.get("scale"), 0.01, 32):
			return false
		if not _rgb(part.get("color")) or not _bounded(part.get("opacity"), 0.0, 1.0) or not _bounded(part.get("roughness"), 0.0, 1.0):
			return false
	return true

static func vec(value: Array) -> Vector3:
	return Vector3(value[0], value[1], value[2])

static func _vector(value: Variant, low: float, high: float) -> bool:
	if not value is Array or value.size() != 3:
		return false
	for component in value:
		if not _bounded(component, low, high):
			return false
	return true

static func _rgb(value: Variant) -> bool:
	return value is String and value.length() == 6 and Color.html_is_valid(value)

static func _id(value: Variant, low: int) -> bool:
	return _bounded(value, low, 2147483647) and value == floorf(value)

static func _bounded(value: Variant, low: float, high: float) -> bool:
	return (value is int or value is float) and is_finite(value) and value >= low and value <= high

static func normalized(scene: Dictionary) -> Dictionary:
	if scene.is_empty() or not valid(scene):
		return {}
	var parts := []
	for spec in scene.parts:
		parts.append({"id": int(spec.id), "parent": int(spec.parent), "name": spec.name,
			"shape": spec.shape, "position": _floats(spec.position), "rotation": _floats(spec.rotation),
			"scale": _floats(spec.scale), "color": spec.color.to_lower(), "opacity": float(spec.opacity),
			"roughness": float(spec.roughness)})
	return {"camera": {"eye": _floats(scene.camera.eye), "target": _floats(scene.camera.target),
		"size": float(scene.camera.size), "fov": float(scene.camera.get("fov", 75.0)), "perspective": scene.camera.perspective},
		"light": {"rotation": _floats(scene.light.rotation), "color": scene.light.color.to_lower(),
		"energy": float(scene.light.energy)}, "parts": parts}

static func _floats(values: Array) -> Array:
	return [float(values[0]), float(values[1]), float(values[2])]
