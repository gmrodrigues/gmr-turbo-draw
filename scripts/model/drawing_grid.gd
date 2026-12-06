extends RefCounted

# Grid settings persisted with the project. Drawing the grid and the snap
# indicator belongs to CanvasView; nothing here touches pixels.
# Coordinates are relative to the origin, in document pixels, with Y pointing up
# and angles counterclockwise from +X, like a math plot.
enum Mode { CARTESIAN, POLAR }
const MODE_NAMES := ["cartesian", "polar"]
const MIN_STEP := 2.0
const MAX_STEP := 1024.0
const MIN_ANGLE := 1.0
const MAX_ANGLE := 90.0
var mode := Mode.CARTESIAN
var visible := false
var magnet := false
var spacing := Vector2(32, 32)
var origin := Vector2.ZERO
var radius_step := 32.0
var angle_step := 15.0

func snap(point: Vector2) -> Vector2:
	if mode == Mode.CARTESIAN:
		return origin + ((point - origin) / spacing).round() * spacing
	var relative := point - origin
	var radius := roundf(relative.length() / radius_step) * radius_step
	if radius == 0:
		return origin
	var degrees := fposmod(rad_to_deg(atan2(-relative.y, relative.x)), 360.0)
	var snapped_degrees := snappedf(degrees, angle_step)
	# Compare against the zero-degree ray across the circular seam too.
	if snapped_degrees >= 360.0 or 360.0 - degrees < absf(snapped_degrees - degrees):
		snapped_degrees = 0.0
	var angle := deg_to_rad(snapped_degrees)
	return origin + Vector2(cos(angle), -sin(angle)) * radius

# Returns (x, y) or (r, θ in degrees 0..360) for a document point.
func coordinates(point: Vector2) -> Vector2:
	var relative := Vector2(point.x - origin.x, origin.y - point.y)
	if mode == Mode.CARTESIAN:
		return relative
	return Vector2(relative.length(), fposmod(rad_to_deg(atan2(relative.y, relative.x)), 360.0))

func describe(point: Vector2) -> String:
	var value := coordinates(point)
	if mode == Mode.CARTESIAN:
		return "x %.0f · y %.0f" % [value.x, value.y]
	return "r %.1f · θ %.1f°" % [value.x, value.y]

func to_dictionary() -> Dictionary:
	return {"mode": MODE_NAMES[mode], "visible": visible, "magnet": magnet,
		"spacing_x": spacing.x, "spacing_y": spacing.y, "origin_x": origin.x, "origin_y": origin.y,
		"radius_step": radius_step, "angle_step": angle_step}

static func _number(value: Variant, low: float, high: float) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and float(value) >= low and float(value) <= high

# Validates every field before applying any of them. Returns an error message
# or an empty string. The origin must lie on the page.
func apply(data: Variant, dimensions: Vector2i) -> String:
	if not data is Dictionary or not data.get("mode") in MODE_NAMES or not data.get("visible") is bool or not data.get("magnet") is bool:
		return "Modo, visibilidade ou ímã da grade inválidos."
	for field in ["spacing_x", "spacing_y", "radius_step"]:
		if not _number(data.get(field), MIN_STEP, MAX_STEP):
			return "Espaçamento da grade inválido (%d a %d px)." % [MIN_STEP, MAX_STEP]
	if not _number(data.get("angle_step"), MIN_ANGLE, MAX_ANGLE):
		return "Passo angular da grade inválido (%d a %d°)." % [MIN_ANGLE, MAX_ANGLE]
	if not _number(data.get("origin_x"), 0, dimensions.x) or not _number(data.get("origin_y"), 0, dimensions.y):
		return "Origem da grade fora da página."
	mode = MODE_NAMES.find(data.mode)
	visible = data.visible
	magnet = data.magnet
	spacing = Vector2(float(data.spacing_x), float(data.spacing_y))
	origin = Vector2(float(data.origin_x), float(data.origin_y))
	radius_step = float(data.radius_step)
	angle_step = float(data.angle_step)
	return ""
