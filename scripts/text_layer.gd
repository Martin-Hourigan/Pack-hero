class_name TextLayer
extends Node2D
## The text in a font (Pal.font), on top of the game at finer pixels: k of
## its pixels to a screen pixel. Text under a later cover isn't drawn.

var k := 2.0


func _process(_dt: float) -> void:
	queue_redraw()


func _draw() -> void:
	if Pal.font == null:
		return
	# Only text drawn this frame or the one before (in case this is drawn
	# first): a node that's stopped drawing text shows none.
	var last := Engine.get_frames_drawn()
	var nodes := []
	for id in Pal.said.keys():
		var n = Pal.said[id]["node"]
		if not is_instance_valid(n) or not n.is_visible_in_tree() or int(Pal.said[id]["f"]) < last - 2:
			Pal.said.erase(id)
		else:
			nodes.append(n)
	nodes.sort_custom(func(a, b): return b.is_greater_than(a))
	var all := []
	for n in nodes:
		all.append_array(Pal.said[n.get_instance_id()]["list"])
	var shown := []
	for e in all:
		if e.has("cover"):
			var r: Rect2 = e["cover"]
			shown = shown.filter(func(t): return not r.has_point(t["at"] + Vector2(1, 2)))
		else:
			shown.append(e)
	var f: Dictionary = Pal.FONTS[Pal.font_k]
	for e in shown:
		var px := maxi(1, roundi(float(f["size"]) * int(e["scale"]) * k / 2.0))
		var at: Vector2 = e["at"] * k
		at = Vector2(roundf(at.x), roundf(at.y + px * float(f["cap"])))
		draw_string(Pal.font, at, e["s"], HORIZONTAL_ALIGNMENT_LEFT, -1, px, e["col"])
