extends Resource

enum Kind { AMBIENT, POINT, DIRECTIONAL }
const MAX_LIGHTS := 8
const MAX_COORDINATE := 32768.0
const MAX_DISTANCE := 32768.0
const MAX_INTENSITY := 4.0
const MAX_ID := 2147483647

var enabled := true:
	set(value):
		if enabled != value:
			enabled = value
			emit_changed()

var _lights: Array[Dictionary] = []
var _next_id := 1

func lights() -> Array[Dictionary]:
	return _lights.duplicate(true)

func add_light(kind: Kind, position := Vector2.ZERO) -> int:
	return _append({
		"kind": kind, "visible": true, "color": Color.WHITE, "intensity": 1.0,
		"position": position, "direction": Vector2(0.0, 1.0), "range": 512.0, "height": 128.0,
	})

func duplicate_light(identifier: int) -> int:
	var index := _find(identifier)
	return _append(_lights[index]) if index >= 0 else -1

func remove_light(identifier: int) -> bool:
	var index := _find(identifier)
	if index < 0:
		return false
	_lights.remove_at(index)
	emit_changed()
	return true

func update_light(identifier: int, parameters: Dictionary) -> bool:
	var index := _find(identifier)
	if index < 0:
		return false
	var previous := _lights[index]
	for field in parameters:
		if field == "id" or not previous.has(field):
			return false
	var updated := normalized_light(previous.merged(parameters, true))
	if updated.is_empty():
		return false
	if previous != updated:
		_lights[index] = updated
		emit_changed()
	return true

func has_visible_lights() -> bool:
	if enabled:
		for light in _lights:
			if light.visible and light.intensity > 0.0:
				return true
	return false

func copy() -> Resource:
	var result: Resource = get_script().new()
	result.enabled = enabled
	result._lights.assign(_lights.duplicate(true))
	result._next_id = _next_id
	return result

func to_archive() -> Dictionary:
	var entries := []
	for light in _lights:
		var spec := light.duplicate()
		spec.color = [light.color.r, light.color.g, light.color.b]
		spec.position = [light.position.x, light.position.y]
		spec.direction = [light.direction.x, light.direction.y]
		entries.append(spec)
	return {"enabled": enabled, "lights": entries}

func load_archive(value: Variant) -> bool:
	if not value is Dictionary or not value.get("enabled") is bool or not value.get("lights") is Array:
		return false
	if value.lights.size() > MAX_LIGHTS:
		return false
	var loaded: Array[Dictionary] = []
	var identifiers: Dictionary = {}
	var highest := 0
	for entry in value.lights:
		if not entry is Dictionary:
			return false
		var identifier: Variant = entry.get("id")
		var kind: Variant = entry.get("kind")
		if not _between(identifier, 1.0, MAX_ID) or identifier != floorf(identifier):
			return false
		if identifiers.has(int(identifier)) or not _between(kind, Kind.AMBIENT, Kind.DIRECTIONAL) or kind != floorf(kind):
			return false
		if not _components(entry.get("color"), 3, 0.0, 1.0):
			return false
		if not _components(entry.get("position"), 2, -MAX_COORDINATE, MAX_COORDINATE):
			return false
		if not _components(entry.get("direction"), 2, -1.0, 1.0):
			return false
		var light: Dictionary = entry.duplicate()
		light.id = int(identifier)
		light.kind = int(kind)
		light.color = Color(entry.color[0], entry.color[1], entry.color[2])
		light.position = Vector2(entry.position[0], entry.position[1])
		light.direction = Vector2(entry.direction[0], entry.direction[1])
		light = normalized_light(light)
		if light.is_empty():
			return false
		loaded.append(light)
		identifiers[light.id] = true
		highest = maxi(highest, light.id)
	_lights = loaded
	_next_id = highest + 1
	enabled = value.enabled
	return true

static func _components(value: Variant, count: int, low: float, high: float) -> bool:
	if not value is Array or value.size() != count:
		return false
	for component in value:
		if not _between(component, low, high):
			return false
	return true

func _append(specification: Dictionary) -> int:
	if _lights.size() >= MAX_LIGHTS or _next_id > MAX_ID:
		return -1
	var light := normalized_light(specification.merged({"id": _next_id}, true))
	if light.is_empty():
		return -1
	var identifier := _next_id
	_next_id += 1
	_lights.append(light)
	emit_changed()
	return identifier

func _find(identifier: int) -> int:
	for index in range(_lights.size()):
		if _lights[index].id == identifier:
			return index
	return -1

static func normalized_light(value: Dictionary) -> Dictionary:
	var identifier: Variant = value.get("id")
	var kind: Variant = value.get("kind")
	var visible: Variant = value.get("visible")
	var color: Variant = value.get("color")
	var position: Variant = value.get("position")
	var direction: Variant = value.get("direction")
	var intensity: Variant = value.get("intensity")
	var reach: Variant = value.get("range")
	var height: Variant = value.get("height")
	if not identifier is int or identifier < 1 or identifier > MAX_ID:
		return {}
	if not kind is int or kind < Kind.AMBIENT or kind > Kind.DIRECTIONAL or not visible is bool:
		return {}
	if not color is Color or not _between(color.r, 0.0, 1.0) or not _between(color.g, 0.0, 1.0) or not _between(color.b, 0.0, 1.0):
		return {}
	if not position is Vector2 or not position.is_finite() or maxf(absf(position.x), absf(position.y)) > MAX_COORDINATE:
		return {}
	if not direction is Vector2 or not direction.is_finite() or direction.is_zero_approx() or not is_finite(direction.length_squared()):
		return {}
	if not _between(intensity, 0.0, MAX_INTENSITY) or not _between(reach, 1.0, MAX_DISTANCE) or not _between(height, 1.0, MAX_DISTANCE):
		return {}
	return {"id": identifier, "kind": kind, "visible": visible,
		"color": Color(color.r, color.g, color.b), "intensity": float(intensity),
		"position": position, "direction": direction.normalized(), "range": float(reach), "height": float(height)}

static func _between(value: Variant, low: float, high: float) -> bool:
	return (value is int or value is float) and is_finite(value) and value >= low and value <= high
