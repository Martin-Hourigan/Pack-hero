class_name FineScreen
extends Node
## The game at its own pixels (game, 384x216, scaled up whole), and on top
## the font text (TextLayer) at finer pixels: half a game pixel at 2x, 4x...
## of the screen, a little finer at 3x, 5x... Input goes on to the game.

var game := SubViewport.new()
var text := SubViewport.new()
var layer := TextLayer.new()
var _shows := []  # [the game's picture, the text's]


func _init() -> void:
	game.size = Vector2i(384, 216)
	game.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	text.transparent_bg = true
	text.add_child(layer)
	for vp in [game, text]:
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		var show := TextureRect.new()
		show.size = Vector2(384, 216)
		show.stretch_mode = TextureRect.STRETCH_SCALE
		show.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		show.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		show.mouse_filter = Control.MOUSE_FILTER_IGNORE
		show.add_child(vp)
		add_child(show)
		_shows.append(show)


func _ready() -> void:
	for i in 2:
		_shows[i].texture = [game, text][i].get_texture()
	var win := get_window()
	win.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	win.size_changed.connect(_resized)
	_resized()


func _exit_tree() -> void:
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT


func _resized() -> void:
	var win := get_window()
	var n := maxi(1, floori(minf(win.size.x / 384.0, win.size.y / 216.0)))
	var p := maxi(1, floori(n / 2.0))
	text.size = Vector2i(roundi(384.0 * n / p), roundi(216.0 * n / p))
	layer.k = text.size.x / 384.0


func _input(ev: InputEvent) -> void:
	game.push_input(ev, true)
	get_viewport().set_input_as_handled()
