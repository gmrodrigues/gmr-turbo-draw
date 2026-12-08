extends RefCounted

# Enabled by validation harnesses only. Stage timings can overlap.
static var enabled := false
static var timings: Dictionary = {}
static var counts: Dictionary = {}

static func begin() -> int:
	return Time.get_ticks_usec() if enabled else -1

static func end(stage: String, started: int) -> void:
	if started < 0:
		return
	if not timings.has(stage):
		timings[stage] = []
	timings[stage].append((Time.get_ticks_usec() - started) / 1000.0)

static func count(metric: String, amount := 1) -> void:
	if enabled:
		counts[metric] = counts.get(metric, 0) + amount

static func reset() -> void:
	timings.clear()
	counts.clear()
