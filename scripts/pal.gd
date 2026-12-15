class_name Pal
extends RefCounted
## Colours and the 3x5 pixel font. Black ground, bone white, one muted
## orange for danger, a muted colour per hunter.

const BG := Color("#000000")
const INK := Color("#e8e2d0")
const DIM := Color("#6a655c")
const DARK := Color("#2a2826")
const DANGER := Color("#d9784a")
const DANGER_DIM := Color("#5c3424")
const POISON := Color("#8e5c8e")
const HUNTERS := [Color("#6fb7a8"), Color("#d8c27a"), Color("#a89bd0"), Color("#8fb46a")]

# 3x5 glyphs, rows top to bottom, "#" = lit.
const FONT := {
	"A": ".#.#.#####.##.#", "B": "##.#.###.#.###.", "C": ".###..#..#...##", "D": "##.#.##.##.###.",
	"E": "####..##.#..###", "F": "####..##.#..#..", "G": ".###..#.##.#.##", "H": "#.##.#####.##.#",
	"I": "###.#..#..#.###", "J": "..#..#..##.#.#.", "K": "#.##.###.#.##.#", "L": "#..#..#..#..###",
	"M": "#.########.##.#", "N": "##.#.##.##.##.#", "O": ".#.#.##.##.#.#.", "P": "##.#.###.#..#..",
	"Q": ".#.#.##.###..##", "R": "##.#.###.#.##.#", "S": ".###...#...###.", "T": "###.#..#..#..#.",
	"U": "#.##.##.##.####", "V": "#.##.##.##.#.#.", "W": "#.##.########.#", "X": "#.##.#.#.#.##.#",
	"Y": "#.##.#.#..#..#.", "Z": "###..#.#.#..###", "0": "####.##.##.####", "1": ".#.##..#..#.###",
	"2": "##...#.#.#..###", "3": "##...#.#...###.", "4": "#.##.####..#..#", "5": "####..##...###.",
	"6": ".###..####.####", "7": "###..#.#..#..#.", "8": "####.#####.####", "9": "####.####..###.",
	".": ".............#.", ":": "....#.....#....", "-": "......###......", "/": "..#..#.#.#..#..",
	"?": "##...#.#.....#.", ">": "#...#...#.#.#..", "<": "..#.#.#...#...#", "+": "....#.###.#....", " ": "...............",
}


# M and W don't read at 3 wide, so they're 5.
const WIDE := {"M": "#...###.###.#.##...##...#", "W": "#...##...##.#.###.###...#"}


## FONTS (SETTINGS): text in a font instead of the pixel font, drawn finer
## on top (TextLayer). Each word starts with a capital. size: px at half a
## screen pixel; cap: how much of that a capital's height is.
const FONTS := {
	"metamorphous": {"name": "METAMORPHOUS", "file": "res://fonts/Metamorphous-Regular.ttf", "size": 11, "cap": 0.75},
	"eagle lake": {"name": "EAGLE LAKE", "file": "res://fonts/EagleLake-Regular.ttf", "size": 9, "cap": 0.77},
	"grenze": {"name": "GRENZE", "file": "res://fonts/Grenze.ttf", "size": 12, "cap": 0.61},
}
static var font: FontFile = null  # none: the pixel font
static var font_k := ""
static var said := {}  # a node's id -> {node, f: the frame, list: its text and covers}


## The font in use: k in FONTS, or "" for the pixel font.
static func use(k: String) -> void:
	font_k = k if FONTS.has(k) else ""
	font = null
	said = {}
	if font_k != "":
		font = (load(FONTS[font_k]["file"]) as FontFile).duplicate()
		font.antialiasing = TextServer.FONT_ANTIALIASING_NONE
		font.hinting = TextServer.HINTING_NONE
		font.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
		font.generate_mipmaps = false


## Each word starting with a capital, the rest small.
static func title(s: String) -> String:
	var out := []
	for w in s.split(" "):
		out.append(w.substr(0, 1).to_upper() + w.substr(1).to_lower())
	return " ".join(out)


## Noted for the TextLayer: e {at (on the screen), s, col, scale} or
## {cover: a rect that hides the text under it}.
static func _note(ci: CanvasItem, e: Dictionary) -> void:
	var id := ci.get_instance_id()
	var f := Engine.get_frames_drawn()
	if not said.has(id) or said[id]["f"] != f:
		said[id] = {"node": ci, "f": f, "list": []}
	said[id]["list"].append(e)


## r hides the font text drawn under it (by ci, before).
static func cover(ci: CanvasItem, r: Rect2) -> void:
	if font != null:
		var t := ci.get_global_transform_with_canvas()
		_note(ci, {"cover": Rect2(t * r.position, r.size)})


## Draws text in the pixel font (4 px a letter, 6 for M and W). Returns the
## width.
static func text(ci: CanvasItem, at: Vector2, s: String, col: Color, scale := 1) -> int:
	if font != null:
		_note(ci, {"at": ci.get_global_transform_with_canvas() * at, "s": title(s), "col": col, "scale": scale})
		return width(s, scale)
	return block(ci, at, s, col, scale)


## A number in the world (damage, attack order, steps): blocky, unless
## SETTINGS says in the font.
static var nums_block := true


static func num(ci: CanvasItem, at: Vector2, s: String, col: Color) -> int:
	return block(ci, at, s, col) if nums_block else text(ci, at, s, col)


static func num_width(s: String) -> int:
	return block_width(s) if nums_block else width(s)


## Always the pixel font, whatever the font.
static func block(ci: CanvasItem, at: Vector2, s: String, col: Color, scale := 1) -> int:
	var x := int(at.x)
	var y := int(at.y)
	for ch in s.to_upper():
		var w := 5 if WIDE.has(ch) else 3
		var g: String = WIDE[ch] if WIDE.has(ch) else _glyph(ch)
		for i in w * 5:
			if g[i] == "#":
				ci.draw_rect(Rect2(x + (i % w) * scale, y + (i / w) * scale, scale, scale), col)
		x += (w + 1) * scale
	return x - int(at.x)


static func width(s: String, scale := 1) -> int:
	if font != null:
		return ceili(font.get_string_size(title(s), HORIZONTAL_ALIGNMENT_LEFT, -1, int(FONTS[font_k]["size"]) * scale).x / 2.0)
	return block_width(s, scale)


static func block_width(s: String, scale := 1) -> int:
	var n := 0
	for ch in s.to_upper():
		n += 6 if WIDE.has(ch) else 4
	return n * scale


static func _glyph(ch: String) -> String:
	return FONT.get(ch, FONT["?"])
