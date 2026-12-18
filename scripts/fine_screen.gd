class_name FineScreen
extends Node
## The game at its own pixels (game, 384x216, scaled up whole), and on top
## the font text (TextLayer) at finer pixels: half a game pixel at 2x, 4x...
## of the screen, a little finer at 3x, 5x... Input goes on to the game.
##
## PORTRAIT (the phone held up, or picked in SETTINGS): the screen's 216x384.
## Menus are laid out for it (the game's that size too). The fight (cut) is
## still drawn as the 384x216 screen, with a shorter view (PIECES' first),
## and shown in three pieces: the view on top, the two columns side by side
## under it. A press is put back where it is on the 384x216 screen.

const LAND := Vector2i(384, 216)
const TALL := Vector2i(216, 384)
## The cut: [from (on the 384x216 screen), to (on the 216x384 one)].
const PIECES := [[Rect2(84, 24, 216, 168), Vector2(0, 0)],
	[Rect2(0, 0, 84, 216), Vector2(16, 168)],
	[Rect2(300, 0, 84, 216), Vector2(116, 168)]]

var game := SubViewport.new()
var text := SubViewport.new()
var layer := TextLayer.new()
var shows := Shows.new()
var portrait := false  # the screen's 216x384
var cut := false  # and the fight's being shown in pieces


## Draws the game's picture and the text's over it: whole, or cut.
class Shows extends Node2D:
	var fine
	func _process(_dt: float) -> void:
		queue_redraw()
	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, Vector2(fine.screen())), Pal.BG)  # (between the pieces)
		for vp in [fine.game, fine.text]:
			var tex: Texture2D = vp.get_texture()
			var k: float = float(vp.size.x) / float(fine.game.size.x)
			if not fine.cut:
				draw_texture_rect(tex, Rect2(Vector2.ZERO, Vector2(fine.game.size)), false)
				continue
			for pc in PIECES:
				var from: Rect2 = pc[0]
				draw_texture_rect_region(tex, Rect2(pc[1], from.size), Rect2(from.position * k, from.size * k))


func _init() -> void:
	game.size = LAND
	game.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	text.transparent_bg = true
	text.add_child(layer)
	for vp in [game, text]:
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		add_child(vp)
	shows.fine = self
	shows.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(shows)


func _ready() -> void:
	var win := get_window()
	win.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	win.size_changed.connect(_resized)
	_resized()


func _exit_tree() -> void:
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
	get_window().content_scale_size = LAND


## The screen's size now (what the game lays out for).
func screen() -> Vector2i:
	return TALL if portrait else LAND


## Portrait or not (from the window's shape), and cut or not (the fight).
func set_shape(tall: bool, in_fight: bool) -> void:
	if tall == portrait and (tall and in_fight) == cut:
		return
	portrait = tall
	cut = tall and in_fight
	get_window().content_scale_size = screen()
	game.size = LAND if cut or not tall else TALL
	_resized()


func _resized() -> void:
	var win := get_window()
	var s := Vector2(screen())
	var n := maxi(1, floori(minf(win.size.x / s.x, win.size.y / s.y)))
	var p := maxi(1, floori(n / 2.0))
	text.size = Vector2i(roundi(game.size.x * float(n) / p), roundi(game.size.y * float(n) / p))
	layer.k = float(text.size.x) / game.size.x


func _input(ev: InputEvent) -> void:
	if cut and (ev is InputEventMouse or ev is InputEventScreenTouch or ev is InputEventScreenDrag):
		ev = ev.duplicate()
		ev.position = back(ev.position)
	game.push_input(ev, true)
	get_viewport().set_input_as_handled()


## A point on the cut screen, on the 384x216 one (off it if it's on none).
static func back(p: Vector2) -> Vector2:
	for pc in PIECES:
		var at := Rect2(pc[1], Rect2(pc[0]).size)
		if at.has_point(p):
			return Rect2(pc[0]).position + (p - at.position)
	return Vector2(-100, -100)
