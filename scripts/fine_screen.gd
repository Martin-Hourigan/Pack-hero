class_name FineScreen
extends Node
## The game at its own pixels (game, 384x216, scaled up whole), and on top
## the font text (TextLayer) at finer pixels: half a game pixel at 2x, 4x...
## of the screen, a little finer at 3x, 5x... Input goes on to the game.
##
## PORTRAIT (the phone held up, or picked in SETTINGS): the screen's 216x384.
## Menus are laid out for it (the game's that size too). The fight (cut) is
## still drawn as the 384x216 screen, with a shorter view (PIECES' first),
## and shown in pieces: along the top the columns' tops (health, stamina;
## the floor) side by side and SETTINGS' cog, then the view, then the two
## columns side by side under it. A press is put back where it is on the
## 384x216 screen.

const LAND := Vector2i(384, 216)
const TALL := Vector2i(216, 384)
## The cut: [from (on the 384x216 screen), to (on the 216x384 one)].
const PIECES := [[Rect2(84, 24, 216, 168), Vector2(0, 20)],
	[Rect2(0, 20, 84, 196), Vector2(16, 188)],
	[Rect2(300, 20, 84, 196), Vector2(116, 188)],
	[Rect2(0, 0, 83, 20), Vector2(4, 0)],  # (not the columns' edge lines)
	[Rect2(301, 0, 83, 20), Vector2(92, 0)],
	[Rect2(282, 1, 18, 18), Vector2(196, 1)]]  # (the cog: drawn there, above the view, when cut: DuelMain.COG_CUT)

var game := SubViewport.new()
var text := SubViewport.new()
var layer := TextLayer.new()
var shows := Shows.new()
var portrait := false  # the screen's 216x384
var cut := false  # and the fight's being shown in pieces
var held_piece := -1  # the piece a press (the first finger) started on, till it's let go
var pad_finger := -1  # the finger on the thumbstick, till it's let go (-1: none; 0 is the mouse's too)
var stand_in := -1  # another finger pressed while the first's on the thumbstick: the mouse instead, till it's let go
## The game's thumbstick on the cut screen (between the pieces): pad.call(p, "down" / "move" / "up"),
## p on the cut screen; "down" says whether it's taken. overlay.call(shows) draws it, over the pieces
## (and over the text, cut or not).
var pad := Callable()
var overlay := Callable()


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
		if fine.overlay.is_valid():
			fine.overlay.call(self)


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
	var pointer: bool = ev is InputEventMouse or ev is InputEventScreenTouch or ev is InputEventScreenDrag
	var fingered: bool = ev is InputEventScreenTouch or ev is InputEventScreenDrag
	var finger: int = ev.index if fingered else 0
	var down: bool = (ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT) or ev is InputEventScreenTouch
	if pointer and pad.is_valid() and (fingered or not ev is InputEventMouseButton or ev.button_index == MOUSE_BUTTON_LEFT):
		# The thumbstick: whichever finger's on it (any, the rest still pressing buttons), cut or not.
		if pad_finger == finger:
			if down and not ev.pressed:
				pad_finger = -1
			pad.call(ev.position, ("down" if ev.pressed else "up") if down else "move")
			get_viewport().set_input_as_handled()
			return
		if down and ev.pressed and pad_finger < 0 and pad.call(ev.position, "down"):
			pad_finger = finger
			get_viewport().set_input_as_handled()
			return
	if fingered and finger > 0 and (stand_in == finger or (pad_finger == 0 and stand_in < 0 and ev is InputEventScreenTouch and ev.pressed)):
		# (the game only takes the first finger as the mouse: with that one on the thumbstick, this one is it, for buttons and aiming)
		var m: InputEventMouse
		if ev is InputEventScreenTouch:
			var b := InputEventMouseButton.new()
			b.button_index = MOUSE_BUTTON_LEFT
			b.pressed = ev.pressed
			b.button_mask = MOUSE_BUTTON_MASK_LEFT if ev.pressed else 0
			stand_in = finger if ev.pressed else -1
			m = b
		else:
			var mm := InputEventMouseMotion.new()
			mm.relative = ev.relative
			mm.button_mask = MOUSE_BUTTON_MASK_LEFT
			m = mm
		m.position = ev.position
		m.global_position = ev.position
		ev = m
		finger = 0
		down = ev is InputEventMouseButton
	if cut and pointer:
		ev = ev.duplicate()
		var first: bool = finger == 0
		if first and down and ev.pressed:
			held_piece = piece_of(ev.position)
		# (a press dragged off its piece goes on as if that piece went on: a thumbstick held down stays with it)
		ev.position = back(ev.position) if not first or held_piece < 0 else back_in(ev.position, held_piece)
		if first and down and not ev.pressed:
			held_piece = -1
	game.push_input(ev, true)
	get_viewport().set_input_as_handled()


## The piece a point on the cut screen is on (-1: none).
static func piece_of(p: Vector2) -> int:
	for i in PIECES.size():
		if Rect2(PIECES[i][1], Rect2(PIECES[i][0]).size).has_point(p):
			return i
	return -1


## A point on the cut screen, on the 384x216 one, as if piece i went on past its edges.
static func back_in(p: Vector2, i: int) -> Vector2:
	return Rect2(PIECES[i][0]).position + (p - Vector2(PIECES[i][1]))


## A point on the cut screen, on the 384x216 one (off it if it's on none).
static func back(p: Vector2) -> Vector2:
	for pc in PIECES:
		var at := Rect2(pc[1], Rect2(pc[0]).size)
		if at.has_point(p):
			return Rect2(pc[0]).position + (p - at.position)
	return Vector2(-100, -100)
