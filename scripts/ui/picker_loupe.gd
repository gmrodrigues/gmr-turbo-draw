extends VBoxContainer

var image_view: TextureRect
var readout: Label

func _ready() -> void:
	var title := Label.new()
	title.text = "CONTA-GOTAS · 4×"
	title.add_theme_font_size_override("font_size", 13)
	add_child(title)
	image_view = TextureRect.new()
	image_view.custom_minimum_size = Vector2(192, 128)
	image_view.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	image_view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image_view.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	add_child(image_view)
	readout = Label.new()
	readout.add_theme_font_size_override("font_size", 13)
	add_child(readout)
	hide()

func update_sample(image: Image, color: Color, point: Vector2i) -> void:
	image_view.texture = ImageTexture.create_from_image(image)
	readout.text = "#%s · %d, %d" % [color.to_html(false), point.x, point.y] if color.a > 0 else "Transparente · %d, %d" % [point.x, point.y]
