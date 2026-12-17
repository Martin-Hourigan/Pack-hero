extends SceneTree
## The druid swinging what he holds, at the game's own size, side by side (one
## per COLS entry: item, tool, x), with the poses the game gives (CardDuel
## shape + pose_for, so held items look right) and its lunges. Copy to
## tests/tmp.gd, change COLS, run as gif.gd, then tools/previews/gif.py.
const SIZE := Vector2i(170, 66)
const BASE := 30
## [item, tool, x]
const COLS := [["ice dagger", "right:light", 16], ["stone dagger", "right:light", 46], ["stone dagger", "right:heavy", 78],
	["light bow", "right:light", 110], ["light bow", "right:heavy", 145]]
const PICTURES := 36
const LEAD := 2

var acts := []

class P extends Node2D:
	var t := 0.0
	var m
	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, Vector2(SIZE)), Color("#34332a"))
		var path := String(Acts.DUEL_UNITS["druid"]["art"])
		for c in m.acts.size():
			var poses: Array = m.acts[c][0]
			var ys: Array = m.acts[c][1]
			var i := int(floorf(t))
			var f := t - floorf(t)
			var a := mini(i, poses.size() - 1)
			var b := mini(i + 1, poses.size() - 1)
			var pose := RigArt.blend(poses[a], poses[b], f)
			var y := lerpf(ys[a], ys[b], f)
			var xf := Transform2D(-PI / 2, Vector2.ONE, 0.0, Vector2(COLS[c][2], BASE - y).round())
			RigArt.draw(self, path, xf, {"pose": pose})

func _initialize() -> void:
	go()

func go() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	for col in COLS:
		var d := CardDuel.new(1)
		d.hero.pos = Vector2(0, 0)
		d.hero.ang = -PI / 2
		if col[0] != "stone dagger":
			d.weapon = {"n": 999, "k": col[0]}
			d.swings = 2
			d._hold_item(Acts.CARDS[col[0]]["item"])
		var a: Dictionary = d.shape(col[1], Vector2(0, -60))
		var rest := d.rest(d.hero)
		var poses := []
		var ys := []
		var y := 0.0
		for i in LEAD:
			poses.append(rest)
			ys.append(0.0)
		d.hero.cur = a
		for j in a["steps"].size():
			var st: Dictionary = a["steps"][j]
			a["b"] = j
			poses.append(d.pose_for(d.hero, st, a))
			y += float(st.get("fwd", 0.0)) - float(st.get("back", 0.0))
			ys.append(y)
		while poses.size() < PICTURES / 2 + 1:
			poses.append(rest)
			ys.append(y)
		acts.append([poses, ys])
	var v := SubViewport.new()
	v.size = SIZE
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var p := P.new()
	p.m = self
	v.add_child(p)
	root.add_child(v)
	for i in PICTURES:
		p.t = i * 0.5
		p.queue_redraw()
		for x in 2: await process_frame
		await RenderingServer.frame_post_draw
		v.get_texture().get_image().save_png("%s/%02d.png" % [out, i])
	quit()
