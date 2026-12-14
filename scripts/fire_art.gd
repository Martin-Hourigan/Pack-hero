class_name FireArt
extends RefCounted
## Fire: tongues of flame, each a short loop of pictures worked out once
## (they sway, rise and drop, and throw off licks), and what's burning:
## a patch of ground, someone alight. `clock` is the characters' time, so
## it all stands still when they do.

const FRAMES := 12
const RATE := 13.0  # pictures a second
const KINDS := 4  # different tongues of each size
const SIZES := {"big": Vector2i(11, 18), "small": Vector2i(7, 11), "tiny": Vector2i(5, 8)}
## Poison burns the same way, in these instead of white, yellow, orange, red.
const POISON := [Color("#ecd2f0"), Color("#b98cc0"), Color("#8e5c8e"), Color("#553058")]
const WHITE := Color("#fff0b8")
const YELLOW := Color("#f4c252")
const ORANGE := Color("#e07f36")
const RED := Color("#a63a24")
const ASH := Color("#140c09")
const SMOKE := Color("#4a4642")

static var _made := {}  # [size, kind, what] -> its pictures


static func _tongue(size: String, kind: int, what: String) -> Array:
	var key := [size, kind, what]
	if not _made.has(key):
		var all := []
		for f in FRAMES:
			all.append(ImageTexture.create_from_image(_picture(SIZES[size], float(f) / FRAMES, kind, POISON if what == "poison" else [WHITE, YELLOW, ORANGE, RED])))
		_made[key] = all
	return _made[key]


## One picture, t (0 to 1) of the way round the loop.
static func _picture(size: Vector2i, t: float, kind: int, cols: Array) -> Image:
	var img := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
	var ph := TAU * t
	var v := kind * 1.7
	var mid := (size.x - 1) / 2.0
	var top := 0.7 + 0.16 * sin(ph + v) + 0.07 * sin(2.0 * ph + 2.3 * v)
	for y in size.y:
		var h := float(size.y - 1 - y) / (size.y - 1)
		var q := h / top
		if q > 1.0:
			continue
		var sway := size.x * h * (0.2 * sin(ph - h * 4.5 + v) + 0.08 * sin(2.0 * ph - h * 8.0 + 2.0 * v))
		var wide := mid * (pow(1.0 - q, 0.8) * (0.65 + 1.1 * q) + 0.1 * sin(ph - h * 9.0 + v))
		for x in size.x:
			var d := absf(x - mid - sway) / maxf(wide, 0.6)
			if d > 1.0:
				continue
			var heat := (1.0 - 0.7 * d) * (1.0 - 0.72 * q)
			img.set_pixel(x, y, cols[0 if heat > 0.72 else (1 if heat > 0.5 else (2 if heat > 0.28 else 3))])
	# A lick that's come off the top.
	var up := fposmod(t + kind * 0.37, 1.0)
	if up < 0.7:
		var at := Vector2(mid + size.x * 0.22 * sin(ph - 4.5 + v), (size.y - 1) * (1.0 - top - up * 0.3))
		for o in ([Vector2.ZERO, Vector2(0, 1)] if up < 0.4 else [Vector2.ZERO]):
			var p := Vector2i((at + o).round())
			if p.x >= 0 and p.y >= 0 and p.x < size.x and p.y < size.y:
				img.set_pixelv(p, cols[2 if up < 0.4 else 3])
	return img


## A tongue standing at `base`, `s` big (1 = full; under a third: nothing),
## of "fire" or "poison".
static func tongue(ci: CanvasItem, base: Vector2, s: float, clock: float, key: int, what := "fire") -> void:
	if s < 0.33:
		return
	var size := "big" if s >= 0.75 else ("small" if s >= 0.45 else "tiny")
	var all := _tongue(size, posmod(key, KINDS), what)
	var tex: ImageTexture = all[int(clock * RATE + posmod(key * 7, FRAMES)) % FRAMES]
	ci.draw_texture(tex, (base - Vector2(SIZES[size].x / 2, SIZES[size].y - 1)).round())


## Sparks going up off `at`, spread over `wide` px.
static func _embers(ci: CanvasItem, at: Vector2, wide: float, n: int, high: float, clock: float, key: int) -> void:
	var rnd := RandomNumberGenerator.new()
	rnd.seed = key + 5
	for i in n:
		var from := at + Vector2.from_angle(rnd.randf() * TAU) * wide * sqrt(rnd.randf())
		var up := fposmod(clock * rnd.randf_range(0.7, 1.3) + rnd.randf(), 1.0)
		var p := from + Vector2(sin(up * 7.0 + rnd.randf() * TAU) * 2.5, -4.0 - up * high)
		if up < 0.8:
			ci.draw_rect(Rect2(p.round(), Vector2.ONE), YELLOW if up < 0.3 else (ORANGE if up < 0.55 else RED))


## Ground burning, rad px round c: `spread` (0 to 1) how far out from the
## middle it's got, `left` (1 to 0) how much is left in it.
static func ground(ci: CanvasItem, c: Vector2, rad: float, spread: float, left: float, clock: float, key: int) -> void:
	var rnd := RandomNumberGenerator.new()
	rnd.seed = key + 9
	# Scorched, ragged at the edge, with embers glowing in it.
	for i in 70:
		var out := sqrt((i + 0.5) / 70.0)
		if out > spread:
			break
		var p := (c + Vector2.from_angle(i * 2.4 + key) * rad * out).round()
		ci.draw_rect(Rect2(p - Vector2(3, 2), Vector2(rnd.randi_range(5, 7), rnd.randi_range(3, 5))), Color(ASH, 0.55))
		if i % 3 == 0:
			ci.draw_rect(Rect2(p, Vector2(2, 1)), RED.lerp(ORANGE, 0.5 + 0.5 * sin(clock * 5.0 + i)) * Color(1, 1, 1, 0.35 + 0.65 * left))
	var n := int(rad * 0.85)
	var spots := []
	for i in n:
		var out := sqrt((i + 0.5) / n)
		var at := c + Vector2.from_angle(i * 2.4 + key * 0.7 + rnd.randf_range(-0.3, 0.3)) * rad * 0.95 * out
		# Just caught: small; then full; the outside dies down first.
		var s := clampf((spread - out) * 3.0 + 0.35, 0.0, 1.0) * clampf(left * 1.8 - out * 0.5 + 0.2, 0.0, 1.0)
		spots.append([at, s * rnd.randf_range(0.62, 1.15), i + key])
	spots.sort_custom(func(a, b): return a[0].y < b[0].y)
	for sp in spots:
		if spread >= Vector2(sp[0]).distance_to(c) / rad:
			tongue(ci, sp[0], sp[1], clock, sp[2])
	_embers(ci, c, rad * 0.8 * spread, int(16 * left) + 2, 26.0, clock, key)
	if left < 0.8:
		# Smoke as it goes out.
		for i in 14:
			var up := fposmod(clock * rnd.randf_range(0.4, 0.7) + rnd.randf(), 1.0)
			var p := c + Vector2.from_angle(rnd.randf() * TAU) * rad * 0.8 * rnd.randf() + Vector2(sin(up * 5.0 + i) * 3.0, -up * 24.0)
			ci.draw_rect(Rect2(p.round(), Vector2.ONE * (2.0 if up < 0.6 else 1.0)), Color(SMOKE, 0.6 * (1.0 - up) * (1.0 - left)))


## A blast rad px round c, `t` (0 to 1) of the way through: a flash, a ball
## of fire rolling outward, then smoke going up.
static func blast(ci: CanvasItem, c: Vector2, rad: float, t: float, key: int) -> void:
	if t >= 1.0:
		return
	var rnd := RandomNumberGenerator.new()
	rnd.seed = key + 13
	var out := 1.0 - pow(1.0 - minf(t * 2.2, 1.0), 3.0)
	if t < 0.14:
		ci.draw_circle(c.round(), rad * (0.45 + out * 0.6), WHITE)
	var n := int(rad * 2.2)
	for i in n:
		var far := sqrt(rnd.randf())
		var a := rnd.randf() * TAU
		var late := rnd.randf_range(-0.12, 0.12) + far * 0.14  # the edge cools first
		var p := c + Vector2.from_angle(a) * rad * far * out + Vector2(0, -t * t * rnd.randf_range(6.0, 22.0))
		var heat := t + late
		var r := rnd.randf_range(2.0, 4.5) * (0.5 + out * 0.6) * clampf(1.5 - t * 1.4, 0.0, 1.0)
		if r < 0.6:
			continue
		var col := WHITE if heat < 0.12 else (YELLOW if heat < 0.26 else (ORANGE if heat < 0.42 else (RED if heat < 0.56 else Color(SMOKE, 0.75 * (1.0 - t)))))
		ci.draw_circle(p.round(), r, col)
	# The shock going out along the ground.
	if t < 0.45:
		var ring := rad * (0.6 + t * 2.4)
		for i in 44:
			ci.draw_rect(Rect2((c + Vector2.from_angle(TAU * i / 44) * ring).round(), Vector2.ONE), Color(YELLOW, 1.0 - t * 2.0))
	for i in 26:
		var a := rnd.randf() * TAU
		var v := rnd.randf_range(0.7, 1.7)
		if t < rnd.randf_range(0.4, 0.95):
			ci.draw_rect(Rect2((c + Vector2.from_angle(a) * rad * v * out + Vector2(0, t * t * 10.0)).round(), Vector2.ONE), YELLOW if t < 0.3 else ORANGE)


## Someone r px round alight at p: `left` (1 to 0) how much longer.
static func body(ci: CanvasItem, p: Vector2, r: float, left: float, clock: float, key: int) -> void:
	var n := clampi(int(r * 0.8), 3, 8)
	var spots := []
	for i in n:
		spots.append([p + Vector2.from_angle(i * 2.4 + key) * r * (0.35 + 0.5 * float(i % 3) / 2.0), i])
	spots.sort_custom(func(a, b): return a[0].y < b[0].y)
	for sp in spots:
		if float(sp[1]) < n * (0.4 + 0.8 * left):
			tongue(ci, sp[0] + Vector2(0, 2), 0.85 if r > 9.0 and sp[1] % 2 == 0 and left > 0.5 else 0.5, clock, int(sp[1]) + key)
	_embers(ci, p, r, 5, 18.0, clock, key)
