extends SceneTree
## Puppets at the game's own size (1 px = 1 px), one picture per half step,
## for a GIF (tools/previews/gif.py blows them up with square pixels). No
## light, fog or outlines: for those, stills.gd.
## Copy to tests/tmp.gd, change CLIPS, then (not headless):
##   godot --path . --script res://tests/tmp.gd -- <out folder>
##   python tools/previews/gif.py <out folder> <name>.gif
## and delete tests/tmp.gd after.

const RIG := "res://art/soldier.rig.json"
const SIZE := Vector2i(120, 60)
## [clip, where (facing up), its last frame]; "" = the rest pose.
const CLIPS := [["slash", Vector2(38, 34), 8], ["torch", Vector2(84, 34), 7]]
const PICTURES := 32  # half steps
const LEAD := 3.0  # steps of rest pose before the clips start

class P extends Node2D:
	var t := 0.0
	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, Vector2(SIZE)), Color("#34332a"))
		for c in CLIPS:
			var s := t - LEAD
			var at := func(x: float) -> Dictionary:
				var f := int(x)
				var on: bool = f > 0 and f <= int(c[2])
				return RigArt.pose(RIG, c[0] if on else "", float(f) if on else 0.0)
			var pose := RigArt.blend(at.call(floorf(s)), at.call(floorf(s) + 1), s - floorf(s))
			var xf := Transform2D(-PI / 2, Vector2.ONE, 0.0, c[1])
			RigArt.draw(self, RIG, xf, {"pose": pose})
			# (a carried torch's flame, as duel_view draws it)
			FireArt.tongue(self, RigArt.point(RIG, "torch_tip", xf, {"pose": pose}).round() + Vector2(0, 1), 0.34, t * 0.15, 1)

func _initialize() -> void:
	go()

func go() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	var v := SubViewport.new()
	v.size = SIZE
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var p := P.new()
	v.add_child(p)
	root.add_child(v)
	for i in PICTURES:
		p.t = i * 0.5
		p.queue_redraw()
		for x in 2: await process_frame
		await RenderingServer.frame_post_draw
		v.get_texture().get_image().save_png("%s/%02d.png" % [out, i])
	quit()
