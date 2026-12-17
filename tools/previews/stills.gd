extends SceneTree
## The real game, a step at a time: light, fog, outlines, warnings, numbers,
## at the game's pixels. One row of pictures per entry in ATTACKS, cropped
## round the enemy. Copy to tests/tmp.gd, change the set-up, then (not headless):
##   godot --path . --script res://tests/tmp.gd -- <out folder>
## and delete tests/tmp.gd after. Screen point of a world point p:
## (p - n.cam + n.VIEW.position) * (screen width / 384).
## (A whole screen at a set-up moment: the game's own flags instead, see the
## top of duel_main.gd, with --shot <file>@<secs> before the --.)

const ATTACKS := ["slash", "torch"]
const STEPS := 10
const W := 120  # crop, screen px
const Z := 2  # blown up

func _initialize() -> void:
	go()

func go() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	var sheet := Image.create(STEPS * (W * Z + 4), ATTACKS.size() * (W * Z + 4), false, Image.FORMAT_RGBA8)
	sheet.fill(Color.WHITE)
	for row in ATTACKS.size():
		var n = load("res://scenes/duel.tscn").instantiate()
		root.add_child(n)
		await process_frame
		n._start(true, true)  # TESTING
		for i in 3: await process_frame
		n.set_process(false)  # (steps only when told)
		var d: Duel = n.duel
		# The set-up: a torch soldier of the map's, the druid by the campfire.
		var s: Unit = null
		for u in d.units:
			if u.side == "enemy" and u.light == "torch":
				s = u
				break
		d.hero.endless = true
		d.hero.pos = Vector2(670, 150)
		d.hero.ang = 0.0
		d.hero.was = {}
		s.pos = Vector2(686, 150)
		s.ang = PI
		s.was = {}
		s.aware = true
		d._looked = []
		d._look()
		for i in STEPS:
			if i == 1:
				d.start_attack(ATTACKS[row], s)
			if i > 0:
				if d.hero.idle():
					d.plan("wait", d.hero.pos)
				d.step()
			n.u = 1.0
			n._camera(0.0)
			n.view.queue_redraw()
			for x in 3: await process_frame
			await RenderingServer.frame_post_draw
			var im: Image = root.get_viewport().get_texture().get_image()
			im.convert(Image.FORMAT_RGBA8)
			var k := float(im.get_width()) / 384.0
			var c: Vector2 = ((s.pos + Vector2(-6, 0) - n.cam + n.VIEW.position) * k).round()
			var cut := Image.create(W, W, false, Image.FORMAT_RGBA8)
			cut.blit_rect(im, Rect2i(int(c.x) - W / 2, int(c.y) - W / 2, W, W), Vector2i.ZERO)
			cut.resize(W * Z, W * Z, Image.INTERPOLATE_NEAREST)
			sheet.blit_rect(cut, Rect2i(0, 0, W * Z, W * Z), Vector2i(i * (W * Z + 4), row * (W * Z + 4)))
		n.queue_free()
		await process_frame
	sheet.save_png(out + "/stills.png")
	quit()
