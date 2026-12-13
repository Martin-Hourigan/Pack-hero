class_name TreeArt
extends RefCounted
## What each tree looks like, worked out from where it stands (so it's the
## same every time, and no two alike): its canopy's outline (which the
## shade follows, daylight.gd), the branches and leaves in it, its trunk and
## roots. The shadow on the ground (shaders/sun.gdshaderinc) is cut from the
## same drawing.

const CELL := 81  # px across a canopy's picture (its middle is the trunk's)
const TRUNK_CELL := 21
const BARK := Color("#5a4632")
## Each tree's leaves are one of these: shaded, middling, light.
const LEAVES := [
	[Color("#34452a"), Color("#465c34"), Color("#5c7740")],
	[Color("#2c4230"), Color("#3b5a3d"), Color("#4f7550")],
	[Color("#404525"), Color("#57602e"), Color("#727c3c")],
]

static var _made := {}  # tree key -> {canopy, shadow, trunk} (Images)
static var _shapes := {}  # tree key -> its outline's waves


static func _key(t: Dictionary) -> Vector3:
	return Vector3(t["at"].x, t["at"].y, t["r"])


static func _rnd(t: Dictionary, more: int) -> RandomNumberGenerator:
	var rnd := RandomNumberGenerator.new()
	rnd.seed = hash(Vector3i(_key(t))) + more
	return rnd


## How far tree t's canopy reaches at angle a, px: round, pushed in and out
## by a few waves (the first leans it off the trunk).
static func reach(t: Dictionary, a: float) -> float:
	var k := _key(t)
	if not _shapes.has(k):
		var rnd := _rnd(t, 1)
		var w := []
		for wave in [[1, 0.1], [2, 0.12], [3, 0.1], [5, 0.07]]:
			w.append([wave[0], rnd.randf_range(0.4, 1.0) * float(wave[1]), rnd.randf() * TAU])
		_shapes[k] = w
	var out := 1.0
	for w in _shapes[k]:
		out += float(w[1]) * sin(float(w[0]) * a + float(w[2]))
	return minf(float(t["r"]) * out, CELL / 2.0 - 1.0)


## Tree t's pictures: canopy; shadow (red: leaves or a branch, green: a
## branch); trunk.
static func of(t: Dictionary) -> Dictionary:
	var k := _key(t)
	if not _made.has(k):
		_made[k] = _make(t)
	return _made[k]


static func _make(t: Dictionary) -> Dictionary:
	var rnd := _rnd(t, 2)
	var mid := Vector2.ONE * (CELL / 2)
	var leaves := Image.create_empty(CELL, CELL, false, Image.FORMAT_RGBA8)
	var shadow := Image.create_empty(CELL, CELL, false, Image.FORMAT_RG8)
	var cols: Array = LEAVES[rnd.randi() % LEAVES.size()]
	# Boughs out from the trunk, each forking once or twice.
	var n := rnd.randi_range(4, 6)
	var turn := rnd.randf() * TAU
	for i in n:
		var a := turn + TAU * i / n + rnd.randf_range(-0.3, 0.3)
		_branch(leaves, shadow, t, mid, a, reach(t, a) * rnd.randf_range(0.8, 1.0), rnd.randi_range(1, 2), true, rnd)
	# Leaves in clumps, with small gaps the boughs show through.
	var big := rnd.randi_range(2, 3)
	var r := float(t["r"])
	for i in int(r * r * rnd.randf_range(0.11, 0.135) * (2.0 if big == 2 else 1.4)):
		var a := rnd.randf() * TAU
		var c := mid + Vector2.from_angle(a) * maxf(reach(t, a) - big, 0.0) * sqrt(rnd.randf())
		var col: Color = cols[rnd.randi() % cols.size()]
		for x in range(-big, big + 1):
			for y in range(-big, big + 1):
				var p := (c + Vector2(x, y)).round()
				var v := p - mid
				if absi(x) + absi(y) <= big and v.length() <= reach(t, v.angle()):
					leaves.set_pixelv(Vector2i(p), col if y < big - 1 else col.darkened(0.25))
					shadow.set_pixelv(Vector2i(p), Color(1.0, shadow.get_pixelv(Vector2i(p)).g, 0.0))
	return {"canopy": leaves, "shadow": shadow, "trunk": _trunk(t)}


## A branch from `from` going `a` for `far` px, bending, with `forks` off it.
static func _branch(leaves: Image, shadow: Image, t: Dictionary, from: Vector2, a: float, far: float, forks: int, thick: bool, rnd: RandomNumberGenerator) -> void:
	var p := from
	var mid := Vector2.ONE * (CELL / 2)
	var bend := rnd.randf_range(-0.05, 0.05)
	var at := range(forks).map(func(_i): return int(far * rnd.randf_range(0.3, 0.7)))
	for i in int(far):
		p += Vector2.from_angle(a)
		a += bend + rnd.randf_range(-0.12, 0.12)
		if (p - mid).length() > reach(t, (p - mid).angle()):
			return
		for w in (2 if thick and i < far * 0.6 else 1):
			var q := Vector2i((p + Vector2.from_angle(a + PI / 2.0) * w).round())
			leaves.set_pixelv(q, BARK if w == 0 else BARK.darkened(0.25))
			shadow.set_pixelv(q, Color(1.0, 1.0, 0.0))
		if i in at:
			_branch(leaves, shadow, t, p, a + rnd.randf_range(0.5, 0.9) * (1.0 if rnd.randf() < 0.5 else -1.0), (far - i) * 0.8, 0, false, rnd)


## The trunk from above: lumpy, with roots running out along the ground.
static func _trunk(t: Dictionary) -> Image:
	var rnd := _rnd(t, 3)
	var img := Image.create_empty(TRUNK_CELL, TRUNK_CELL, false, Image.FORMAT_RGBA8)
	var mid := Vector2.ONE * (TRUNK_CELL / 2)
	var bark := BARK.lightened(rnd.randf_range(0.0, 0.1))
	var n := rnd.randi_range(3, 6)
	var turn := rnd.randf() * TAU
	for i in n:
		var a := turn + TAU * i / n + rnd.randf_range(-0.35, 0.35)
		var p := mid
		for j in rnd.randi_range(6, 9):
			p += Vector2.from_angle(a)
			a += rnd.randf_range(-0.2, 0.2)
			img.set_pixelv(Vector2i(p.round()), bark.darkened(0.2))
	var r := Acts.TRUNK / 2.0
	var waves := [[2, rnd.randf_range(0.3, 0.9), rnd.randf() * TAU], [3, rnd.randf_range(0.2, 0.6), rnd.randf() * TAU]]
	for x in TRUNK_CELL:
		for y in TRUNK_CELL:
			var v := Vector2(x, y) - mid
			var out := r
			for w in waves:
				out += float(w[1]) * sin(float(w[0]) * v.angle() + float(w[2]))
			if v.length() <= out:
				img.set_pixel(x, y, bark.darkened(0.15) if v.length() > out - 1.2 else (bark.lightened(0.18) if v.length() < out * 0.5 else bark))
	return img


## All the trees' shadows side by side, for the shaders.
static func shadows(trees: Array) -> Image:
	var img := Image.create_empty(CELL * maxi(trees.size(), 1), CELL, false, Image.FORMAT_RG8)
	for i in trees.size():
		img.blit_rect(of(trees[i])["shadow"], Rect2i(0, 0, CELL, CELL), Vector2i(i * CELL, 0))
	return img
