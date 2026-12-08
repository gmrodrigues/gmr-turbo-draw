extends VBoxContainer

const PerfTrace = preload("res://scripts/validation/performance_trace.gd")

signal color_selected(color: Color)
const Clusters = preload("res://scripts/drawing/color_clusters.gd")
var document: Resource
var latest := Color("293b69")
var dominant: Array[Color] = []
var grid: GridContainer
var timer: Timer
var paint_sources: Array = []

func _ready() -> void:
	var title := Label.new()
	title.text = "Última + dominantes"
	title.add_theme_font_size_override("font_size", 13)
	add_child(title)
	grid = GridContainer.new()
	grid.columns = 4
	add_child(grid)
	timer = Timer.new()
	timer.one_shot = true
	timer.wait_time = 0.3
	timer.timeout.connect(refresh)
	add_child(timer)
	_render()

func set_document(value: Resource) -> void:
	if document != null:
		document.paint_changed.disconnect(schedule)
		document.layers_changed.disconnect(_sources_changed)
	document = value
	if document != null:
		document.paint_changed.connect(schedule)
		document.layers_changed.connect(_sources_changed)
		latest = document.last_chosen_color
	refresh()

func _visible_paint_sources() -> Array:
	var sources: Array = []
	if document != null:
		for layer in document.layers:
			if layer.visible and layer.opacity > 0 and not layer.paint_tiles.is_empty():
				sources.append([layer, layer.opacity])
	return sources

func _sources_changed() -> void:
	if _visible_paint_sources() != paint_sources:
		schedule()

func schedule() -> void:
	timer.start()

func choose(color: Color) -> void:
	latest = color
	if document != null:
		document.last_chosen_color = color
	_render()

func refresh() -> void:
	timer.stop()
	paint_sources = _visible_paint_sources()
	var extraction_started := PerfTrace.begin()
	dominant = Clusters.extract(document, 8) if document != null else []
	PerfTrace.end("palette_extraction", extraction_started)
	_render()

func _render() -> void:
	for child in grid.get_children():
		grid.remove_child(child)
		child.queue_free()
	_swatch(latest, "Última cor escolhida")
	var added := 0
	for color in dominant:
		if Clusters.distance(color, latest) < 0.001:
			continue
		_swatch(color, "Cor dominante · k-means")
		added += 1
		if added == 7:
			break

func _swatch(color: Color, title: String) -> void:
	var item := Button.new()
	item.custom_minimum_size = Vector2(30, 24)
	item.tooltip_text = "%s · #%s" % [title, color.to_html(false)]
	var fill := StyleBoxFlat.new()
	fill.bg_color = color
	fill.set_border_width_all(2)
	fill.border_color = Color("e3e7ef") if grid.get_child_count() == 0 else Color("566075")
	item.add_theme_stylebox_override("normal", fill)
	item.add_theme_stylebox_override("hover", fill)
	item.add_theme_stylebox_override("pressed", fill)
	item.pressed.connect(func(): color_selected.emit(color))
	grid.add_child(item)
