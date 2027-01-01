class_name DuelView
extends Node2D
## Draws the world, moved by the camera (main.cam; main sets position):
## the map (floor, pillars, low walls, shrubs, doors, walls), the fog (never seen: blank; seen
## before: greyed), the enemies' coming swings (a ghost of the blade at
## each step still to come, the ground its hitting steps sweep over, and
## the steps left on each), what the hero's tool would do where you aim,
## the puppets (posed part way through the step being shown, main.u 0..1),
## shots, then sparks and numbers. Enemies, their swings and shots only
## show where the hero can see. The side columns are DuelHud.

var main = null

## The floor in sight: just lighter than the black it greys back to.
const FLOOR := Color("#161514")
const FLOOR_MOSS := Color("#13180f")  # the druid's
const GRASS := Color("#2f3b20")
## Shrubs (muted green, lighter leaves) and low walls (a lighter block than
## a pillar). PLACEHOLDER.
const SHRUB := Color("#2e3626")
const SHRUB_LEAF := Color("#4c5a3c")
const SHRUB_DRY := Color("#4a3a24")  # dried out by fire, about to catch
const SHRUB_DRY_LEAF := Color("#7a6238")
const LOW_WALL := Color("#3a3732")
const LOW_EDGE := Color("#8a8478")
## Where an enemy was last seen: its puppet in one flat colour. PLACEHOLDER.
const SKETCH := Color("#3a3732")
## LIGHT: what's in sight and dim or dark is drawn darker (the puppets
## aren't); torches, the campfire and the enemies' lanterns. PLACEHOLDER.
const DIM_SHADE := 0.4
const DARK_SHADE := 0.7
const FLAME := Color("#e0a050")
const FLAME_HOT := Color("#f2d08a")
const WOOD := Color("#5a4632")
## Someone in the dark: a light grey outline, filled the dark floor's
## colour. PLACEHOLDER.
const DARK_LINE := Color("#a29d92")
const DARK_FILL := Color("#070606")

## DAYLIGHT: what the sun lays on the ground, low and high; how dark
## someone's shadow is; the trees. PLACEHOLDER.
const SUN_LOW := Color(1.0, 0.62, 0.3, 0.17)
const SUN_HIGH := Color(1.0, 0.95, 0.78, 0.13)
const PERSON_SHADE := 0.5

var _tree_tex := {}  # [a tree's place, "canopy" or "trunk"] -> its ImageTexture
var _day_key := []  # what the shaders' sun was set from
var _sight_tex: ImageTexture
var _seen_tex: ImageTexture
var _light_tex: ImageTexture
var _solid_tex: ImageTexture
var _fog_key := []  # what the fog, light and walls were drawn from
var _ground_key := []  # what the room was drawn from
var _ground := Node2D.new()  # the room, drawn under the shade (only when a door changes)
var _shade := Node2D.new()  # the fog and the light, drawn under the rest (each step)
var _wall_lines := Node2D.new()  # the walls' edges, over the shade (each step)
var _dark := Node2D.new()  # who's in the dark, as outlines over them
var _edges: Array = []  # the walls' edges: [Rect2, square x, square y]
var _edges_of: Duel = null


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for c in [_ground, _shade, _wall_lines]:
		c.show_behind_parent = true
		add_child(c)
	_ground.draw.connect(func(): if _drawing(): _room(_ground, main.duel))
	_shade.draw.connect(func(): if _drawing(): _fog(main.duel))
	_wall_lines.draw.connect(func(): if _drawing(): _walls(main.duel))
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/shade.gdshader")
	m.set_shader_parameter("greyed", 0.65)
	m.set_shader_parameter("dim_shade", DIM_SHADE)
	m.set_shader_parameter("dark_shade", DARK_SHADE)
	m.set_shader_parameter("dark_far", Acts.DARK_SIGHT)
	m.set_shader_parameter("dim_far", Acts.DIM_SIGHT)
	_shade.material = m
	add_child(_dark)
	_dark.draw.connect(func(): if _drawing(): _outlines(main.duel))
	var dm := ShaderMaterial.new()
	dm.shader = preload("res://shaders/dark.gdshader")
	dm.set_shader_parameter("square_px", float(Acts.FOG))
	_dark.material = dm


func _process(_dt: float) -> void:
	for c in [_ground, _shade, _wall_lines]:
		c.visible = _drawing()
	if not _drawing():
		_ground_key = []
		_fog_key = []
		return
	var d: Duel = main.duel
	var gk := [d, d.doors.map(func(dr): return dr["open"]), d.shrubs.map(func(r): return int(d.dryness(r) * 8.0)),
		(d as CardDuel).chests.map(func(c): return c["open"]) if d is CardDuel else []]
	if gk != _ground_key:
		_ground_key = gk
		_ground.queue_redraw()
	var fk := [d, d.room_i, d.step_n, d is CardDuel and (d as CardDuel).flame.get("k", "") == "fire"]
	if fk != _fog_key:
		_fog_key = fk
		_fog_textures(d)
		_shade.queue_redraw()
		_wall_lines.queue_redraw()
	_sight(d)
	_dark.queue_redraw()
	_sun(d)
	var fl := _flash(d)
	_shade.material.set_shader_parameter("flash", fl)


## Tells the shader where the hero's looking from (where he's drawn, so what
## he sees slides along with him) and what he can't see past.
func _sight(d: Duel) -> void:
	var m: ShaderMaterial = _shade.material
	var o := d.area.position
	var mine := d.shrub_at(d.hero.pos)
	m.set_shader_parameter("hero", Vector2(_placed(d.hero)[0]) - o)
	m.set_shader_parameter("stops", Duel.CROUCH_SIGHT_STOPS if d.hero.crouch else Duel.SIGHT_STOPS)
	m.set_shader_parameter("mine", Vector4(mine.position.x - o.x, mine.position.y - o.y, mine.end.x - o.x, mine.end.y - o.y))
	m.set_shader_parameter("far", Acts.SHRUB_SIGHT if mine.has_area() else 100000.0)


## The newest blast's glow: where, how far, how strong.
func _flash(d: Duel) -> Vector4:
	if not d is CardDuel or (d as CardDuel).blasts.is_empty():
		return Vector4.ZERO
	var b: Dictionary = (d as CardDuel).blasts[-1]
	var t: float = (d.step_n - int(b["step"]) + main.u) / float(Acts.BLAST_STEPS)
	var at: Vector2 = b["at"]
	return Vector4(at.x, at.y, float(b["r"]) * float(Acts.BLAST_LIGHT["dim"]), clampf((1.0 - t) * 1.5, 0.0, 1.0))


## Tells the shaders where the sun is (and, when a door changes, what's in
## its way).
func _sun(d: Duel) -> void:
	var mats := [_shade.material, _dark.material]
	var key := [d, d.day]
	for m in mats:
		if key != _day_key and d.day != null:
			d.day.to_shader(m)
		m.set_shader_parameter("day", 0.0 if d.day == null else Daylight.strength(d.time))
		m.set_shader_parameter("off", Daylight.off(d.time))
	_day_key = key
	_shade.material.set_shader_parameter("sunlight", SUN_LOW.lerp(SUN_HIGH, smoothstep(0.15, 0.7, Daylight.up(d.time))))


## Everyone in the sun throws a shadow (only for looks).
func _person_shadows(d: Duel) -> void:
	if d.day == null or Daylight.strength(d.time) <= 0.0:
		return
	var o := Daylight.off(d.time) * float(Acts.DAY["person"])
	for u in _order(d):
		var p := _px(_placed(u)[0])
		var sun := d.day.value(p, d.time) - 1.0
		var room := d.day.room_of(p)
		if sun <= 0.0 or room < 0:
			continue
		var in_: Rect2 = d.day.rooms[room]["r"]
		var r := Duel._radius(u) * 0.9
		var q := Vector2(clampf(p.x + o, in_.position.x + r, in_.end.x - r), p.y)
		var pts := PackedVector2Array()
		var way := 1.0 if q.x >= p.x else -1.0
		for i in 9:
			pts.append(q + Vector2.from_angle(-PI / 2.0 + PI * i / 8.0) * Vector2(way, 1) * r)
		for i in 9:
			pts.append(p + Vector2.from_angle(PI / 2.0 + PI * i / 8.0) * Vector2(way, 1) * r)
		draw_colored_polygon(pts, Color(0, 0, 0, PERSON_SHADE * minf(sun, 1.0)))


## The trees' canopies, over everyone: thin, thinner still over the hero.
func _trees(d: Duel) -> void:
	var fl := _flash(d)
	for t in d.trees:
		var at: Vector2 = t["at"]
		var r := float(t["r"])
		var fog := 0  # seen if the ground by any side of its trunk is
		for side in [Vector2(0, 1), Vector2(0, -1), Vector2(1, 0), Vector2(-1, 0)]:
			var q := d.square(at + side * Acts.TRUNK)
			fog = maxi(fog, d.fog_at(q.x, q.y))
		if fog == 0:
			continue
		var b := 0.3 + 0.7 * (Daylight.strength(d.time) if d.day != null else 1.0)
		if fog == 1:
			b *= 0.4
		var under := d.hero.pos.distance_to(at) < r + 4.0
		var col := Color(b, b, b)
		if fl.w > 0.0 and fog == 2:
			var f := fl.w * clampf(1.0 - at.distance_to(Vector2(fl.x, fl.y)) / fl.z, 0.0, 1.0) * (1.0 - 0.8 * (Daylight.strength(d.time) if d.day != null else 0.0))
			col = Color(b + f * 0.9, b + f * 0.6, b + f * 0.25)
		col.a = 0.3 if under else 0.85
		draw_texture(_tree(t, "canopy"), _px(at) - Vector2.ONE * (TreeArt.CELL / 2), col)


## Tree t's picture k (TreeArt.of).
func _tree(t: Dictionary, k: String) -> ImageTexture:
	var key := [t["at"], k]
	if not _tree_tex.has(key):
		_tree_tex[key] = ImageTexture.create_from_image(TreeArt.of(t)[k])
	return _tree_tex[key]


## The windows: a pale line in the wall, where he can see.
func _openings(d: Duel) -> void:
	if d.day == null:
		return
	var s := Daylight.strength(d.time)
	for w in d.day.openings:
		var r: Rect2 = w["r"]
		var side := int(w["side"])
		if side == 0 or float(w["low"]) <= 0.0:
			continue  # (a skylight, a doorway)
		var q := d.square(r.get_center() - Vector2(side * 4, 0))
		var fog := d.fog_at(q.x, q.y)
		if fog == 0:
			continue
		var col := Color("#33475a").lerp(Color("#cfe3ea"), s)
		col.a = 1.0 if fog == 2 else 0.4
		draw_rect(Rect2(r.position.x if side > 0 else r.position.x - 2, r.position.y, 2, r.size.y), col)


func _drawing() -> bool:
	return main.mode == "duel" and main.duel != null


func _draw() -> void:
	if main.mode != "duel" or main.duel == null:
		return
	var d: Duel = main.duel
	_openings(d)
	_person_shadows(d)
	_flames(d)
	_bodies(d)
	if d is CardDuel:
		_areas(d)
	_ghosts(d)
	_preview(d)
	if d is CardDuel:
		_drawn_bow(d)
	_sketches(d)
	for u in _order(d):
		_unit(d, u)
		if u == d.hero and d is CardDuel:
			_enchanted(d)
		if u.burns.has("fire"):
			var left: float = (float(u.burns["fire"]) - main.u + 1.0) / float(Acts.BURNS["fire"]["steps"])
			FireArt.body(self, _px(_placed(u)[0]), Duel._radius(u), clampf(left, 0.0, 1.0), main.world, d.units.find(u) * 5)
	if d is CardDuel:
		_held(d)
	_trees(d)
	if d is CardDuel:
		_blasts(d)
		_breaths(d)
		_flare(d)
	_foe_bars(d)
	_hidden(d)
	_cones(d)
	_noise(d)
	_shots(d)
	_reticles(d)
	for s in d.sparks:
		draw_rect(Rect2(_px(s["p"]), Vector2.ONE * (2.0 if s["life"] / s["max"] > 0.5 else 1.0)), s["col"])
	for n in d.numbers:
		Pal.num(self, _px(n["p"]) - Vector2(Pal.num_width(n["s"]) / 2.0, 0), n["s"], n["col"])
	_guard(d)


## The floor's dots, the pillars, low walls, shrubs and the closed doors
## (the fog goes over them). The boss door is drawn in a dull red.
func _room(c: CanvasItem, d: Duel) -> void:
	for fl in d.floors:
		var a: Rect2 = fl
		var moss := d is CardDuel
		c.draw_rect(a, FLOOR_MOSS if moss else FLOOR)
		for x in range(int(a.position.x) + 8, int(a.end.x), 16):
			for y in range(int(a.position.y) + 8, int(a.end.y), 16):
				if moss:
					# Tufts of grass, here and there.
					var h := hash(Vector2i(x, y))
					var at := Vector2(x + h % 13 - 6, y + (h / 13) % 13 - 6).clamp(a.position + Vector2(1, 2), a.end - Vector2(4, 2))
					if h % 3 > 0:
						c.draw_rect(Rect2(at, Vector2(1, 2)), GRASS)
						c.draw_rect(Rect2(at + Vector2(2, -1), Vector2(1, 3)), GRASS)
					continue
				c.draw_rect(Rect2(x + ((y / 16) % 2) * 8, y, 1, 1), Pal.DARK)
	for pl in d.pillars:
		c.draw_rect(pl, Pal.DARK)
		c.draw_rect(Rect2(pl).grow(-0.5), Pal.DIM, false)
	for t in d.trees:
		c.draw_rect(Duel.trunk(t), FLOOR_MOSS if d is CardDuel else FLOOR)
		c.draw_texture(_tree(t, "trunk"), Vector2(t["at"]) - Vector2.ONE * (TreeArt.TRUNK_CELL / 2))
	for lw in d.low_walls:
		c.draw_rect(lw, LOW_WALL)
		c.draw_rect(Rect2(lw).grow(-0.5), LOW_EDGE, false)
	for sh in d.shrubs:
		var r: Rect2 = sh
		# A lumpy round, browning as fire dries it out.
		var t := d.dryness(r)
		var body := SHRUB.lerp(SHRUB_DRY, t)
		var leaf := SHRUB_LEAF.lerp(SHRUB_DRY_LEAF, t)
		for y in range(int(r.position.y), int(r.end.y)):
			var x0 := -1
			for x in range(int(r.position.x), int(r.end.x) + 1):
				var on := x < int(r.end.x) and Duel.in_shrub(r, Vector2(x + 0.5, y + 0.5))
				if on and x0 < 0:
					x0 = x
				elif not on and x0 >= 0:
					c.draw_rect(Rect2(x0, y, x - x0, 1), body)
					x0 = -1
		for x in range(int(r.position.x) + 2, int(r.end.x) - 1, 4):
			for y in range(int(r.position.y) + 2, int(r.end.y) - 1, 4):
				var p := Vector2(x + ((y / 4) % 2) * 2, y)
				if Duel.in_shrub(r, p + Vector2(0.5, 0.5)):
					c.draw_rect(Rect2(p, Vector2.ONE), leaf)
	if d is CardDuel:
		for ch in (d as CardDuel).chests:
			_chest(c, ch["at"], ch["open"])
	for dr in d.doors:
		if dr["open"]:
			continue
		var r: Rect2 = dr["rect"]
		c.draw_rect(r, Pal.DANGER_DIM if dr["boss"] else Pal.DARK)
		c.draw_rect(r.grow(-0.5), Pal.DANGER if dr["boss"] else Pal.DIM, false)


## A chest: its wood, bands and lock; open, it's empty and its lid's back.
const CHEST := ["..##########..", ".#wwbwwwwbww#.", "#wwwbwwwwbwww#", "#wwwbwwwwbwww#", "#####bbbb#####",
	"#dddbdyydbddd#", "#dddbdyydbddd#", "#dddbddddbddd#", "##############"]
const CHEST_OPEN := ["##############", "#dddbddddbddd#", "##############", "#............#", "#............#",
	"#####bbbb#####", "#dddbddddbddd#", "#dddbddddbddd#", "##############"]
const CHEST_COL := {"#": Color("#2b1d10"), "w": Color("#a8733c"), "d": Color("#7d5229"), "b": Color("#d0a548"), "y": Color("#fff0b0"), ".": Color("#0a0705")}
func _chest(c: CanvasItem, at: Vector2, open: bool) -> void:
	var rows: Array = CHEST_OPEN if open else CHEST
	var o := (at - Vector2(7, 4)).round()
	for y in rows.size():
		for x in rows[y].length():
			if rows[y][x] == "." and not open:
				continue
			c.draw_rect(Rect2(o + Vector2(x, y), Vector2.ONE), CHEST_COL[rows[y][x]])


## What's grown on the ground, seen: flickering as it goes.
func _areas(d: CardDuel) -> void:
	for a in d.areas:
		if not d.can_see(a["at"]):
			continue
		var gone: bool = not a["fire"] and int(a["left"]) <= 8 and int(a["left"]) % 2 == 0
		if not gone:
			var key := int(a["at"].x) * 31 + int(a["at"].y)
			if a["fire"]:
				# How long it's burned, and has left, in steps.
				var left: float = float(a["left"]) - main.u
				var lit := float(Acts.AREA_FIRE) - 1.0 - left
				draw_area(self, _px(a["at"]), CardDuel.radius(a), a["k"], main.world, key, clampf(lit / 7.0, 0.0, 0.75))
				FireArt.ground(self, _px(a["at"]), CardDuel.radius(a), clampf((lit + 1.0) / 3.0, 0.3, 1.0), clampf((left + 0.8) / 5.0, 0.0, 1.0), main.world, key)
			else:
				draw_area(self, _px(a["at"]), CardDuel.radius(a), a["k"], main.world, key)


## An area k (Acts.AREAS), rad px round c, a pixel at a time, the same
## each time for the same key.
static func draw_area(ci: CanvasItem, c: Vector2, rad: float, k: String, clock: float, key: int, charred := 0.0) -> void:
	var rnd := RandomNumberGenerator.new()
	rnd.seed = key + 1
	var col := Color(Acts.AREAS[k]["col"]).lerp(FireArt.ASH, charred)
	var small := rad < 12.0
	match k:
		"roots", "vines":
			# Crooked roots out from the middle, a few leaves on them.
			var n := 7 if small else 13
			for i in n:
				var ang := TAU * i / n + rnd.randf_range(-0.2, 0.2)
				var p := c
				var far := rad * rnd.randf_range(0.75, 1.0)
				var shade := col.darkened(rnd.randf_range(0.0, 0.35))
				while p.distance_to(c) < far:
					ang += rnd.randf_range(-0.35, 0.35)
					ang = lerp_angle(ang, (p - c).angle() if p != c else ang, 0.15)
					p += Vector2.from_angle(ang)
					ci.draw_rect(Rect2(p.round(), Vector2.ONE * (2.0 if not small and p.distance_to(c) < far * 0.5 else 1.0)), shade)
				if i % 2 == 0:
					ci.draw_rect(Rect2(p.round(), Vector2(2, 1)), Color("#7fa650").lerp(FireArt.ASH, charred))
		"thorns":
			# Spikes up out of the ground.
			for i in (12 if small else 44):
				var p := (c + Vector2.from_angle(rnd.randf() * TAU) * rad * sqrt(rnd.randf())).round()
				ci.draw_rect(Rect2(p + Vector2(-1, 1), Vector2(3, 1)), Color("#4f6b34").lerp(FireArt.ASH, charred))
				ci.draw_rect(Rect2(p + Vector2(0, -2), Vector2(1, 3)), col)
				ci.draw_rect(Rect2(p + Vector2(0, -3), Vector2.ONE), Color("#e6dcbc").lerp(FireArt.ASH, charred))
		_:
			# A cloud: dots adrift, thick in the middle.
			for i in (36 if small else 260):
				var a := rnd.randf() * TAU + clock * rnd.randf_range(-0.5, 0.5)
				var p := (c + Vector2.from_angle(a) * rad * rnd.randf()).round()
				ci.draw_rect(Rect2(p, Vector2.ONE * (2.0 if i % 3 == 0 and not small else 1.0)), col.darkened(rnd.randf_range(0.0, 0.5)))
	if not small and charred <= 0.0:
		for i in range(0, 40, 2):
			ci.draw_rect(Rect2((c + Vector2.from_angle(TAU * i / 40) * rad).round(), Vector2.ONE), col.darkened(0.3))


## Roots round the enemies they hold.
func _held(d: CardDuel) -> void:
	for f in d.foes:
		if not f.alive() or not d.sees(f) or not d.is_held(f):
			continue
		var r := Duel._radius(f)
		for i in 5:
			var out := Vector2.from_angle(TAU * i / 5 + 0.4)
			for j in 6:
				var q: Vector2 = f.pos + out * (r + 2.0 - j) + out.orthogonal() * sin(j * 1.1 + i) * 1.5
				draw_rect(Rect2(_px(q), Vector2.ONE), Color("#a07a4c") if j < 4 else Color("#7fa650"))


## The torches and the campfire (where seen, now or before).
func _flames(d: Duel) -> void:
	var flick := int(main.world * 8.0) % 2
	for sh in d.afire:
		# A shrub burning: flames all over it.
		var r: Rect2 = sh
		var q := d.square(r.get_center())
		if d.fog_at(q.x, q.y) == 0:
			continue
		var i := 0
		for y in range(int(r.position.y) + 4, int(r.end.y) - 2, 7):
			for x in range(int(r.position.x) + 3 + (i % 2) * 3, int(r.end.x) - 2, 7):
				if Duel.in_shrub(r, Vector2(x, y)):
					FireArt.tongue(self, Vector2(x, y), 0.8, main.world, i % 4)
				i += 1
	for l in d.lights:
		var at := _px(l["at"])
		var q := d.square(l["at"])
		if d.fog_at(q.x, q.y) == 0:
			continue
		if l["k"] == "campfire":
			_campfire(at)
		else:
			draw_rect(Rect2(at.x, at.y, 1, 3), WOOD)
			draw_rect(Rect2(at.x - 1, at.y - 2, 3, 2), FLAME)
			draw_rect(Rect2(at.x, at.y - 2 - flick, 1, 1), FLAME_HOT)


## A campfire at `at`: a ring of stones round ash and logs, burning.
const STONES := [Color("#8d877b"), Color("#746e64"), Color("#9c968a"), Color("#67625a")]
func _campfire(at: Vector2) -> void:
	draw_circle(at, 7.0, FireArt.ASH)
	for i in 12:
		if not _near(i):
			_stone(at, i)
	for s in [[Vector2(-5, 2), Vector2(5, -2)], [Vector2(-4, -3), Vector2(4, 3)], [Vector2(0, 5), Vector2(1, -4)]]:
		draw_line(at + s[0], at + s[1], WOOD.darkened(0.25), 2.0)
		draw_rect(Rect2(at + s[0] - Vector2(0.5, 0.5), Vector2(2, 2)), Color("#c79a63"))
	for i in 5:
		draw_rect(Rect2(_px(at + Vector2.from_angle(i * 2.4) * 3.0), Vector2.ONE), FireArt.RED.lerp(FireArt.ORANGE, 0.5 + 0.5 * sin(main.world * 5.0 + i)))
	FireArt.tongue(self, at + Vector2(-3, 1), 0.5, main.world, 1)
	FireArt.tongue(self, at + Vector2(3, 1), 0.5, main.world, 3)
	FireArt.tongue(self, at + Vector2(0, 2), 1.0, main.world, 2)
	for i in 12:
		if _near(i):
			_stone(at, i)  # (the near ones are in front of the flames)


## Stone i of a campfire's ring is on the near (lower) side.
func _near(i: int) -> bool:
	return i >= 1 and i <= 5


func _stone(at: Vector2, i: int) -> void:
	var p := _px(at + Vector2.from_angle(TAU * i / 12.0) * 7.5)
	var col: Color = STONES[i % 4]
	var w := 4.0 if i % 3 == 0 else 3.0
	draw_rect(Rect2(p - Vector2(2, 1), Vector2(w, 3)), col.darkened(0.45))
	draw_rect(Rect2(p - Vector2(2, 2), Vector2(w, 3)), col)
	draw_rect(Rect2(p - Vector2(2, 2), Vector2(w - 1, 1)), col.lightened(0.25))


## The dead, lying where they fell (seen), and the lights they dropped.
const DEAD_SHADE := 0.3
func _bodies(d: Duel) -> void:
	for b in d.bodies:
		var f: Unit = b["u"]
		if not d.can_see(f.pos):
			continue
		var at := _lying(d, b)
		RigArt.draw(self, d.art(f), at[0], {"pose": at[1], "shade": DEAD_SHADE * at[2], "hide": NO_TORCH})  # (it's dropped)
		if f.burns.has("fire"):
			FireArt.body(self, _px(f.pos), Duel._radius(f) + 2.0, float(f.burns["fire"]) / float(Acts.BURNS["fire"]["steps"]), main.world, d.units.find(f) * 5)
	for i in d.dropped.size():
		var l: Dictionary = d.dropped[i]
		if not d.can_see(l["at"]):
			continue
		var t := clampf(float(d.bodies[i]["t"]) / float(Acts.FALL["over"]), 0.0, 1.0)
		var left := d.burning(l)
		_lamp(_px(Vector2(l["from"]).lerp(l["at"], t)), d.lamp(l), left, i)


## Body b now: [where it's drawn, its pose, how far over it is (0 to 1)].
func _lying(d: Duel, b: Dictionary) -> Array:
	var f: Unit = b["u"]
	var t := clampf(float(b["t"]) / Duel.fall_time(b), 0.0, 1.0)
	t = 1.0 - (1.0 - t) * (1.0 - t) if b["clip"] == "fallen" else t * t
	var s := float(f.data()["scale"])
	return [Transform2D(lerp_angle(float(b["from"]), float(b["ang"]), t), Vector2(s, s), 0.0, _px(f.pos)),
		RigArt.blend(b["pose"], RigArt.pose(d.art(f), b["clip"], 0.0), t), t]


## What an enemy carries, at p: a lantern, or a torch; `left` (1 to 0) of it
## still to burn.
func _lamp(p: Vector2, k: String, left: float, key: int) -> void:
	if k == "torch":
		draw_rect(Rect2(p, Vector2(1, 4)), WOOD)
		if left > 0.0:
			FireArt.tongue(self, p + Vector2(0, 1), 0.34, main.world, key)  # (the smallest flame)
		return
	if k == "spill":
		# A broken lantern: burning oil, then only the bits of it.
		draw_circle(p, 4.0, Color(FireArt.ASH, 0.6))
		for o in [Vector2(-3, 1), Vector2(2, 2), Vector2(1, -2)]:
			draw_rect(Rect2(p + o, Vector2.ONE), Pal.DIM)
		draw_rect(Rect2(p, Vector2(2, 1)), Pal.DARK.lightened(0.15))
		for i in 4:
			FireArt.tongue(self, p + [Vector2(-4, 0), Vector2(4, 0), Vector2(0, -1), Vector2(1, 4)][i], (0.8 if i == 2 else 0.55) * left, main.world, key + i)
		return
	draw_rect(Rect2(p, Vector2(2, 2)), FLAME.lerp(Pal.DARK, 1.0 - left))
	draw_rect(Rect2(p, Vector2.ONE), FLAME_HOT.lerp(Pal.DIM, 1.0 - left))


## Never seen: blank. Seen before but not now: greyed. In sight: darker
## where it's dim or dark, dithered at the edges (shaders/shade.gdshader).
func _fog(d: Duel) -> void:
	if _sight_tex != null:
		_shade.draw_texture_rect(_sight_tex, Rect2(d.area.position, Vector2(d.fog_size) * Acts.FOG), false)


## The squares in sight, seen and how lit, straight into the shader's
## textures (one byte a square).
func _fog_textures(d: Duel) -> void:
	var n := d.fog_size
	var imgs := [d.sight, d.memory[d.room_i], d.light, d.solid].map(
		func(b): return Image.create_from_data(n.x, n.y, false, Image.FORMAT_L8, b))
	if _sight_tex == null or _sight_tex.get_size() != Vector2(n):
		_sight_tex = ImageTexture.create_from_image(imgs[0])
		_seen_tex = ImageTexture.create_from_image(imgs[1])
		_light_tex = ImageTexture.create_from_image(imgs[2])
		_solid_tex = ImageTexture.create_from_image(imgs[3])
	else:
		_sight_tex.update(imgs[0])
		_seen_tex.update(imgs[1])
		_light_tex.update(imgs[2])
		_solid_tex.update(imgs[3])
	var m: ShaderMaterial = _shade.material
	m.set_shader_parameter("sight", _sight_tex)
	m.set_shader_parameter("seen", _seen_tex)
	m.set_shader_parameter("light", _light_tex)
	m.set_shader_parameter("solid", _solid_tex)
	m.set_shader_parameter("square_px", float(Acts.FOG))
	m.set_shader_parameter("squares", Vector2(n))


## The walls: a line along every edge between wall and floor, as seen as
## the wall square behind it.
func _walls(d: Duel) -> void:
	if _edges_of != d:
		_edges_of = d
		_edges = []
		var f := float(Acts.FOG)
		var n := d.fog_size
		for y in n.y:
			for x in n.x:
				if d.solid[y * n.x + x] != Duel.WALL:
					continue
				var o := d.area.position + Vector2(x, y) * f
				for e in [[Vector2i(1, 0), Rect2(o.x + f - 1, o.y, 1, f)], [Vector2i(-1, 0), Rect2(o.x, o.y, 1, f)],
						[Vector2i(0, 1), Rect2(o.x, o.y + f - 1, f, 1)], [Vector2i(0, -1), Rect2(o.x, o.y, f, 1)]]:
					var q: Vector2i = Vector2i(x, y) + e[0]
					if q.x >= 0 and q.y >= 0 and q.x < n.x and q.y < n.y and d.solid[q.y * n.x + q.x] != Duel.WALL:
						_edges.append([e[1], x, y])
	for e in _edges:
		var c := _wall_col(d.fog_at(e[1], e[2]))
		if c.a > 0.0:
			_wall_lines.draw_rect(e[0], c)


func _wall_col(fog: int) -> Color:
	return [Color(0, 0, 0, 0), Pal.DARK, Pal.DIM][fog]


## A small health bar over the smaller enemies (seen), once hurt.
func _foe_bars(d: Duel) -> void:
	for f in d.foes:
		if f != d.knight and f.alive() and f.hp < f.max_hp and d.sees(f):
			var at := _px(f.pos + Vector2(-5, -11))
			draw_rect(Rect2(at, Vector2(10, 1)), Pal.DARK)
			draw_rect(Rect2(at, Vector2(round(10.0 * f.hp / f.max_hp), 1)), Pal.DIM)


## Each enemy out of sight, sketched where it was last seen.
func _sketches(d: Duel) -> void:
	for f in d.foes:
		if f.alive() and not f.sketch.is_empty() and not d.sees(f):
			var s := float(f.data()["scale"])
			RigArt.draw(self, d.art(f), Transform2D(float(f.sketch["ang"]), Vector2(s, s), 0.0, _px(f.sketch["pos"])),
				{"pose": f.sketch["pose"], "all": SKETCH, "hide": _hide(f)})


## HIDDEN (crouching): a shut eye over each enemy (seen) the hero is
## hidden from.
func _hidden(d: Duel) -> void:
	if not d.hero.crouch:
		return
	for f in d.foes:
		if d.hidden_from(f) and d.sees(f):
			var at := _px(f.pos + Vector2(-2, -Duel._radius(f) - 6))
			draw_rect(Rect2(at, Vector2(1, 1)), Pal.DIM)
			draw_rect(Rect2(at + Vector2(4, 0), Vector2(1, 1)), Pal.DIM)
			draw_rect(Rect2(at + Vector2(1, 1), Vector2(3, 1)), Pal.DIM)


## CROUCH: the start of each enemy's cone (seen) it spots the hero in.
func _cones(d: Duel) -> void:
	if not d.hero.crouch:
		return
	for f in d.foes:
		if f.alive() and d.sees(f):
			var r := Duel._radius(f)
			for s in [-1, 1]:
				var w := Vector2.from_angle(f.ang + s * deg_to_rad(Acts.CONE / 2.0))
				_dots(f.pos + w * (r + 2.0), f.pos + w * (r + 18.0), Pal.DIM)


## SOUND (crouching, running, or with an enemy in sight that hasn't spotted
## him): how far the hero's noise goes as he walks, dotted rings where it's
## low, medium and loud from.
func _noise(d: Duel) -> void:
	if not d.hero.crouch and not d.run and not d.foes.any(func(f): return d.hidden_from(f) and d.sees(f)):
		return
	var h := d.hero
	var p := h.pos
	if not h.was.is_empty() and main.u < 1.0:
		p = Vector2(h.was["pos"]).lerp(h.pos, main.u)
	var n := d.noise(d.run, true)
	for i in 3:
		var r := n - i * Acts.NOISE_BAND
		if r <= Duel._radius(h):
			break
		var dots := maxi(int(TAU * r / 4.0), 8)
		for j in dots:
			draw_rect(Rect2(_px(p + Vector2.from_angle(TAU * j / dots) * r).round(), Vector2.ONE), Pal.DIM.darkened(0.3 * (2 - i)))


## Every enemy's swing still to come: the ground each hitting step sweeps
## (the next one brightest), the blade where each step leaves it, and on
## each hitting step the steps left.
func _ghosts(d: Duel) -> void:
	for k in d.foes:
		if k.alive() and d.sees(k):
			_ghost(d, k)


func _ghost(d: Duel, k: Unit) -> void:
	if k.idle() or String(k.cur["k"]) in ["walk", "stagger"] or main.u < 1.0 or not Duel._threat(k.cur):
		return
	var tr := d.trace(k)
	var first := -1
	for e in tr:
		if e["live"]:
			if first < 0:
				first = int(e["n"])
			var col := Pal.DANGER_DIM if int(e["n"]) == first else Pal.DANGER_DIM.darkened(0.45)
			for h in e["swept"]:
				if h.size() >= 3:
					draw_colored_polygon(h, col)
	for e in tr:
		var col := Pal.DARK
		if e["live"]:
			col = Pal.DANGER if int(e["n"]) == first else Pal.DANGER.darkened(0.35)
		for poly in d.blade(k, e["pose"], e["pos"], e["ang"], e["blade"]):
			_outline(poly, col)
	var labels := []
	for e in tr:
		if not e["live"]:
			continue
		var polys := d.blade(k, e["pose"], e["pos"], e["ang"], e["blade"])
		if polys.is_empty():
			continue
		var tip := _far(polys[0], e["pos"])
		if labels.any(func(q): return q.distance_to(tip) < 6.0):
			continue  # a step whose blade ends where an earlier one does: that one's number shows
		labels.append(tip)
		var s := str(e["n"])
		var at := _px(tip + (tip - Vector2(e["pos"])).normalized() * 5.0) - Vector2(Pal.num_width(s) / 2.0 - 0.5, 2)
		draw_rect(Rect2(at - Vector2(1, 1), Vector2(Pal.num_width(s) + 1, 7)), Pal.BG)
		Pal.num(self, at, s, Pal.INK if int(e["n"]) == first else Pal.DIM)


## What the picked tool would do where the mouse is.
func _preview(d: Duel) -> void:
	var h := d.hero
	if not h.idle() or main.u < 1.0 or d.result != "":
		return
	if main.picking or (main.touch and not main.aimed):
		return
	var a: Dictionary = d.shape(main.tool_k(), main.aim())
	if a.is_empty():
		return
	var sp := d.spec(main.tool)
	if sp.has("shot") and Acts.SHOTS[sp["shot"]].has("wedge"):
		# (SHIFT DRAKE's breath: the wedge it'd fill)
		var ang := float(a.get("aim", a["steps"][0]["face"]))
		var at := d.shot_from(d.hero, ang)
		var half := deg_to_rad(float(Acts.SHOTS[sp["shot"]]["wedge"])) / 2.0
		var far := float(Acts.SHOTS[sp["shot"]]["range"])
		var col := Pal.INK.darkened(0.45)
		for e in [-half, half]:
			for i in range(0, int(far), 3):
				draw_rect(Rect2(_px(at + Vector2.from_angle(ang + e) * i), Vector2.ONE), col)
		var n := int(2.0 * half * far / 3.0)
		for j in n + 1:
			draw_rect(Rect2(_px(at + Vector2.from_angle(ang - half + 2.0 * half * j / n) * far), Vector2.ONE), col)
		return
	if sp.has("shot"):
		for off in CardDuel.fan(sp["shot"]):
			_shot_path(d, String(sp["shot"]), float(a.get("aim", a["steps"][0]["face"])) + off, int(sp["wind"]))
		return
	if sp.has("area"):
		# Where it'd grow, and the steps until it does.
		for st in a["steps"]:
			if st.has("grow"):
				var at: Vector2 = st["grow"]["at"]
				var rad := (d as CardDuel).area_r(sp["area"])
				_dots(h.pos, at, Pal.INK.darkened(0.6))
				for i in 48:
					draw_rect(Rect2(_px(at + Vector2.from_angle(TAU * i / 48) * rad), Vector2.ONE), Pal.INK.darkened(0.2))
				var s := str(int(sp["steps"]) + 1)
				Pal.num(self, _px(at) - Vector2(Pal.num_width(s) / 2.0, 2), s, Pal.INK)
		return
	var tr := d.trace(h, a)
	if tr.is_empty():
		return
	var dim := Pal.INK.darkened(0.8)
	for e in tr:
		for poly in e["swept"]:
			if poly.size() >= 3:
				draw_colored_polygon(poly, dim)
	for e in tr:
		if e["live"]:
			for poly in d.blade(h, e["pose"], e["pos"], e["ang"], e["blade"]):
				_outline(poly, Pal.INK.darkened(0.45))
	var end: Vector2 = tr[tr.size() - 1]["pos"]
	if end.distance_to(h.pos) > 1.0:
		var from := h.pos
		for e in tr:
			_dots(from, e["pos"], Pal.INK.darkened(0.4))
			from = e["pos"]
		_ring(end, Duel._radius(h), Pal.INK.darkened(0.3))
	# Where he's safe from hits (a roll, a step back).
	for e in tr:
		if a["steps"][int(e["n"]) - 1].get("safe", false):
			_ring(e["pos"], Duel._radius(h), Pal.INK.darkened(0.6))


## The bow he's holding drawn: where it'd go, and round him how far it's
## drawn (lit up when that's all the way).
func _drawn_bow(d: CardDuel) -> void:
	if not d.drawing or not d.hero.cur.get("drawn", false):
		return
	var at := _placed(d.hero)
	var full := (d.power() - 1.0) / (float(Acts.DRAW["times"]) - 1.0)
	var col := Pal.INK if full < 1.0 else (FireArt.YELLOW if fmod(main.world, 0.2) < 0.1 else FireArt.WHITE)
	_shot_path(d, String(d.spec(d.hero.cur["k"])["shot"]), at[1], d.steps_to_shot(), Pal.INK.darkened(0.45 * (1.0 - full)))
	for i in 24:
		var lit := i < roundi(full * 24.0)
		draw_rect(Rect2(_px(Vector2(at[0]) + Vector2.from_angle(-PI / 2.0 + TAU * i / 24.0) * 12.0), Vector2.ONE * (2.0 if lit else 1.0)), col if lit else Pal.DARK.lightened(0.15))


## The units drawn: the hero and the enemies he sees, back to front.
func _order(d: Duel) -> Array:
	var order: Array = d.units.filter(func(u): return u.alive() and (u == d.hero or d.sees(u)))
	order.sort_custom(func(a, b): return a.pos.y < b.pos.y)
	return order


## Where u's drawn now: [pos, angle, pose] (part way through the step).
func _placed(u: Unit) -> Array:
	var t: float = main.u
	var was: Dictionary = u.was
	var p := u.pos
	var a := u.ang
	var pose := u.pose
	if not was.is_empty() and t < 1.0:
		p = Vector2(was["pos"]).lerp(u.pos, t)
		a = lerp_angle(float(was["ang"]), u.ang, t)
		pose = RigArt.blend(was["pose"], u.pose, t)
	if String(u.cur.get("k", "")) == "stagger":
		a += sin(main.world * 30.0) * 0.12  # reeling
	p.y -= lift(u)
	return [p, a, pose]


## px up off the ground u's drawn (a WINGS jump: an arc over its steps).
const JUMP_UP := 7.0
func lift(u: Unit) -> float:
	var d = main.duel
	if not (d is CardDuel) or u != d.hero or not d.airborne():
		return 0.0
	var f := clampf((float(u.cur["b"]) - 1.0 + main.u) / float(u.cur["steps"].size()), 0.0, 1.0)
	return sin(PI * f) * JUMP_UP


## Everyone drawn, again as a light grey outline filled dark, shown only
## on the pixels that are dark (shaders/dark.gdshader): half in the dark,
## half of them is outline.
func _outlines(d: Duel) -> void:
	var m: ShaderMaterial = _dark.material
	m.set_shader_parameter("light", _light_tex)
	m.set_shader_parameter("squares", Vector2(d.fog_size))
	m.set_shader_parameter("origin", d.area.position)
	for u in _order(d):
		if u.flash >= 0.5:
			continue
		var at := _placed(u)
		var s := float(u.data()["scale"])
		for e in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
			RigArt.draw(_dark, d.art(u), Transform2D(at[1], Vector2(s, s), 0.0, _px(at[0]) + e), {"pose": at[2], "all": DARK_LINE, "hide": _hide(u)})
		RigArt.draw(_dark, d.art(u), Transform2D(at[1], Vector2(s, s), 0.0, _px(at[0])), {"pose": at[2], "all": DARK_FILL, "hide": _hide(u)})
	for b in d.bodies:
		if d.can_see(b["u"].pos):
			var at := _lying(d, b)
			for o in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
				RigArt.draw(_dark, d.art(b["u"]), (at[0] as Transform2D).translated(o), {"pose": at[1], "all": DARK_LINE.darkened(0.4), "hide": NO_TORCH})
			RigArt.draw(_dark, d.art(b["u"]), at[0], {"pose": at[1], "all": DARK_FILL, "hide": NO_TORCH})
	if d is CardDuel:
		_in_hand(_dark, d)  # (over his outline)


## The torch in a puppet's hand shows only on one carrying it.
const NO_TORCH := {"torch": true}
func _hide(u: Unit) -> Dictionary:
	return {} if u.light == "torch" else NO_TORCH


func _unit(d: Duel, u: Unit) -> void:
	var at := _placed(u)
	if lift(u) > 0.5:
		# (in the air: his shadow on the ground under him)
		var g := _px(Vector2(at[0]) + Vector2(0, lift(u)))
		for q in [Rect2(-3, -1, 7, 3), Rect2(-2, -2, 5, 5)]:
			draw_rect(Rect2(g + q.position, q.size), Color(0, 0, 0, 0.35))
	var p: Vector2 = at[0]
	var a: float = at[1]
	var pose: Dictionary = at[2]
	var s := float(u.data()["scale"])
	var o := {"pose": pose, "hide": _hide(u)}
	if u.flash >= 0.5:
		o["all"] = Color.WHITE
	var xf := Transform2D(a, Vector2(s, s), 0.0, _px(p))
	RigArt.draw(self, d.art(u), xf, o)
	if u.side == "enemy" and u.light == "torch":
		# Its torch is in its puppet (the other hand): the flame at the end.
		FireArt.tongue(self, _px(RigArt.point(d.art(u), "torch_tip", xf, {"pose": pose})) + Vector2(0, 1), 0.34, main.world, d.units.find(u))
	elif u.side == "enemy" and u.light != "none":
		# Its lantern, at its side.
		_lamp(_px(p + Vector2.from_angle(a + PI / 2.0) * (Duel._radius(u) + 1.5)), u.light, 1.0, d.units.find(u))


## Blasts, where he can see, and how far each is heard (a ring going out).
func _blasts(d: CardDuel) -> void:
	for b in d.blasts:
		if not d.can_see(b["at"]):
			continue
		var t: float = (d.step_n - int(b["step"]) + main.u) / float(Acts.BLAST_STEPS)
		var at := _px(b["at"])
		if t < 0.5:
			var r := Acts.BLAST_NOISE * t * 2.0
			var dots := maxi(int(TAU * r / 6.0), 8)
			for j in dots:
				draw_rect(Rect2(_px(at + Vector2.from_angle(TAU * j / dots) * r), Vector2.ONE), Pal.DIM.darkened(t))
		FireArt.blast(self, at, b["r"], t, int(at.x) * 31 + int(at.y))


## SHIFT DRAKE's breath: a wave of fire rolling out of the mouth across the
## wedge: solid wavering streams, flames billowing out along them and a
## wall of flame at the front. It rolls out to its reach, then comes away
## from the mouth and burns out at the far end; none past a wall.
const BREATH_STREAMS := 5
func _breaths(d: CardDuel) -> void:
	for b in d.breaths:
		var sp: Dictionary = Acts.SHOTS[b["k"]]
		var t: float = (d.step_n - int(b["step"]) + main.u) / float(CardDuel.BREATH_STEPS)
		if t >= 1.0:
			continue
		var at: Vector2 = b["at"]
		var half := deg_to_rad(float(sp["wedge"])) / 2.0
		var far := float(sp["range"])
		var cols: Array = [FireArt.POISON[0], FireArt.POISON[1], FireArt.POISON[2], FireArt.POISON[3]] \
			if sp["burn"] == "poison" else [FireArt.WHITE, FireArt.YELLOW, FireArt.ORANGE, FireArt.RED]
		var sd := int(b["step"]) * 13
		var licks := []  # [where, size, key]: drawn over the streams
		for i in BREATH_STREAMS:
			var a: float = float(b["ang"]) - half + 2.0 * half * (i + 0.5) / BREATH_STREAMS
			a += sin(sd + i * 2.3) * half / BREATH_STREAMS * 0.6
			var f := Vector2.from_angle(a)
			var side := f.orthogonal()
			# (each its own length: the middle ones furthest)
			var reach := far * (0.85 + 0.15 * cos(float(i - 2) / BREATH_STREAMS * PI)) * (0.92 + 0.08 * sin(sd + i * 5.1))
			var head := reach * clampf(t / 0.3, 0.0, 1.0)
			var tail := reach * clampf((t - 0.55) / 0.45, 0.0, 1.0)
			var end := head
			var r := tail
			while r <= head:
				var u := r / far
				var q := at + f * r + side * sin(r * 0.4 - main.world * 18.0 + i * 1.7) * (0.3 + 1.2 * u)
				if d._walled(at, q, a, b["by"]):
					end = r
					break
				if d.can_see(q):
					# (a bright middle, a darker edge; widening, going red as it dies)
					var k := mini(int(u * 1.5 + t * 1.8), 2)
					var w := 2.0 if u < 0.25 else 3.0
					var pq := _px(q).round()
					draw_rect(Rect2(pq - Vector2.ONE * floorf(w / 2.0), Vector2.ONE * w), cols[k + 1])
					draw_rect(Rect2(pq, Vector2.ONE), cols[k])
				r += 1.0
			# (flames billowing out along it, and the front)
			for j in 3:
				var rr: float = tail + (end - tail) * fmod(j / 3.0 + t * 2.0 + i * 0.37, 1.0)
				licks.append([at + f * rr, (0.45 + 0.45 * rr / far) * (1.0 - 0.6 * t), i * 7 + j + sd])
			if t < 0.6:
				licks.append([at + f * end, 0.85 * (1.0 - t), i * 11 + sd])
		for l in licks:
			if d.can_see(l[0]):
				FireArt.tongue(self, _px(l[0]) + Vector2(0, 3), l[1], main.world, l[2], sp["burn"])


## SHIFT DRAKE with no weapon card: nothing drawn on him for what he's put
## on; a flare at the claw or the snout as a strike with it happens (over
## everyone, as it's where it hits).
func _flare(d: CardDuel) -> void:
	if not d.is_drake() or not d.weapon.is_empty():
		return
	var fl := d.flaring()
	var b := int(d.hero.cur.get("b", 0))
	var ph := String(d.hero.cur["steps"][b - 1].get("ph", "")) if fl != "" else ""
	if fl != "":
		# (where the strike ends up, not where the swing is now)
		var c := _px(d.hero.pos)
		var tip := c
		var top: Dictionary = d.hero.pose if ph == "act" else Dictionary(d.hero.was.get("pose", d.hero.pose))
		for poly in d.blade(d.hero, top, c, d.hero.ang, String(d.hero.cur.get("blade", "claw_r"))):
			var far := _far(poly, c)
			if far.distance_to(c) > tip.distance_to(c):
				tip = far
		var t: float = main.u if ph == "act" else 1.0 + main.u
		var cols: Array = FireArt.POISON if fl == "poison" else [FireArt.WHITE, FireArt.YELLOW, FireArt.ORANGE, FireArt.RED]
		# (a burst out from the tip, then dying away)
		for i in 8:
			var r := 1.0 + 4.0 * minf(t, 1.0) + 1.5 * maxf(t - 1.0, 0.0)
			if t > 1.6:
				break
			var q := tip + Vector2.from_angle(TAU * i / 8.0 + i * 0.4) * r * (0.7 + 0.3 * (i % 3))
			draw_rect(Rect2(q.round(), Vector2.ONE), cols[mini(int(t * 2.0), 3)])
		if t < 1.2:
			FireArt.tongue(self, tip + Vector2(0, 2), 0.5 * (1.2 - t) + 0.2, main.world, 5, fl)


## The flame in his left hand, and what's on his blade.
func _enchanted(d: CardDuel) -> void:
	_in_hand(self, d)
	var at := _placed(d.hero)
	var s := float(d.hero.data()["scale"])
	var root := Transform2D(at[1], Vector2(s, s), 0.0, _px(at[0]))
	if d.coat != "" and d.cast.get("act", {}).get("hand", "") != "right" and not (d.is_drake() and d.weapon.is_empty()):
		var it := d.item("right")
		var from := RigArt.point(d.art(d.hero), "hand_r", root, {"pose": at[2]})
		var tip := from
		var node := Duel.node_of(String(it["blade"]), it, "right")
		if node == "bow_swung" and not at[2][node]["vis"]:
			# The bow: on the arrow's head.
			var head := RigArt.point(d.art(d.hero), "arrow", root, {"pose": at[2]})
			for poly in d.blade(d.hero, at[2], _px(at[0]), at[1], "arrow"):
				var far := _far(poly, _px(at[0]))
				if far.distance_to(_px(at[0])) > head.distance_to(_px(at[0])):
					head = far
			FireArt.tongue(self, _px(head) + Vector2(0, 2), 0.5, main.world, 1, d.coat)
			node = ""
		for poly in (d.blade(d.hero, at[2], _px(at[0]), at[1], node) if node != "" else []):
			var far := _far(poly, from)
			if far.distance_to(from) > tip.distance_to(from):
				tip = far
		var n := clampi(int(from.distance_to(tip) / 5.0), 2, 6)
		# Being put on: only as far along as his hand is.
		var along: float = main.u if _coating(d) else 1.0
		for i in (n if node != "" else 0):
			if (i + 1.0) / n > along:
				break
			FireArt.tongue(self, _px(from.lerp(tip, (i + 1.0) / n)) + Vector2(0, 2), 0.4, main.world, i, d.coat)


## Whether his hand's running along his weapon now, setting it alight.
func _coating(d: CardDuel) -> bool:
	return String(d.hero.cur.get("k", "")) == "flame:blade" and int(d.hero.cur["b"]) == int(Acts.COAT["steps"])


## The flame in his left hand, or the one he's calling up: small at first,
## growing till it's called, and again as he draws back to throw it.
func _in_hand(ci: CanvasItem, d: CardDuel) -> void:
	var what := ""
	var big := 0.5
	var k := String(d.hero.cur.get("k", ""))
	var b: float = float(d.hero.cur.get("b", 0)) - 1.0 + main.u
	if not d.cast.is_empty() and CardDuel.data(d.cast["card"])["kind"] == "hand":
		var t := CardDuel.data(d.cast["card"])
		var on: float = float(d.cast["b"]) + main.u if d.mid_cast() else b
		what = t["coat"]
		big = lerpf(0.25, 0.55, clampf(on / int(t["steps"]), 0.0, 1.0))
	elif not d.flame.is_empty():
		what = CardDuel.data(d.flame)["coat"]
		if k == "flame:throw":
			big = lerpf(0.5, 1.0, clampf(b / int(Acts.HAND_THROW["wind"]), 0.0, 1.0))
	elif _coating(d) and main.u < 1.0:
		what = d.coat
	if what == "" or k == "flask":
		return  # (not while that hand's got the flask)
	var at := _placed(d.hero)
	var s := float(d.hero.data()["scale"])
	var hand := RigArt.point(d.art(d.hero), "hand_l", Transform2D(at[1], Vector2(s, s), 0.0, _px(at[0])), {"pose": at[2]})
	FireArt.tongue(ci, _px(hand) + Vector2(0, 2), big, main.world, 2, what)


## LOCK: a reticle on the enemy locked on to; picking one, the mouse is a
## reticle (on the phone every enemy's pulses instead).
func _reticles(d: Duel) -> void:
	if d.target != null:
		_reticle(d.target.pos, Duel._radius(d.target) + 3.0, Pal.INK)
	if not main.picking:
		return
	var pulse: float = 1.0 + round(sin(main.clock * 8.0) + 1.0)
	for u in d.units:
		if u.side == "enemy" and u.alive():
			_reticle(u.pos, Duel._radius(u) + 2.0 + pulse, Pal.INK if d.enemy_at(main.aim()) == u else Pal.DIM)
	if not main.touch:
		_reticle(main.aim(), 3.0, Pal.INK)


## Four corner ticks round c, r px out.
func _reticle(c: Vector2, r: float, col: Color) -> void:
	var p := _px(c)
	for sx in [-1, 1]:
		for sy in [-1, 1]:
			var q := p + Vector2(sx, sy) * r
			draw_rect(Rect2(q.x - (2 if sx > 0 else 0), q.y, 3, 1), col)
			draw_rect(Rect2(q.x, q.y - (2 if sy > 0 else 0), 1, 3), col)


## GUARD up: the front it stops hits from, round the hero.
func _guard(d: Duel) -> void:
	var g := d.guarding(d.hero)
	if g.is_empty() or float(g["block"]) >= 360.0:  # (the beetle's wing cases show it)
		return
	var h := d.hero
	var a := h.ang
	var p := h.pos
	if not h.was.is_empty() and main.u < 1.0:
		a = lerp_angle(float(h.was["ang"]), h.ang, main.u)
		p = Vector2(h.was["pos"]).lerp(h.pos, main.u)
	var half := deg_to_rad(float(g["block"])) / 2.0
	draw_arc(_px(p), Duel._radius(h) + 4.0, a - half, a + half, 16, Pal.INK.darkened(0.5))


## Arrows, bolts and spells in flight (between where they were and are).
func _shots(d: Duel) -> void:
	var t: float = main.u
	for s in d.shots + d.gone:
		var sp: Dictionary = Acts.SHOTS[s["k"]]
		var col := Color(sp["col"])
		var p: Vector2 = Vector2(s["from"]).lerp(s["p"], t)
		if (d.gone.has(s) and t >= 1.0) or not d.can_see(p):
			continue
		var f := Vector2.from_angle(float(s["ang"]))
		if sp.get("thrown", false):
			# End over end, what's on the blade trailing behind it.
			var a: float = float(s["ang"]) + (0.0 if sp.get("straight", false) else -main.world * 28.0)
			var e := Vector2.from_angle(a)
			var long: float = sp.get("long", 9.0)
			if s.get("coat", "") != "":
				FireArt.tongue(self, _px(p - f * 4.0) + Vector2(0, 3), 0.5, main.world, 3, s["coat"])
			var grip := Color(sp.get("grip", "#4a86ad"))
			var mid: Vector2 = p + e * long * (0.25 if sp.get("straight", false) else -0.2)
			draw_line(_px(p - e * long * 0.5), _px(mid), grip, 2.0)
			draw_line(_px(mid), _px(p + e * long * 0.5), col, 3.0 if long > 12.0 and not sp.get("straight", false) else 2.0)
		elif sp.get("flame", false):
			# A ball of it, flames streaming back off it.
			for i in [3, 2, 1]:
				FireArt.tongue(self, _px(p - f * (4.0 * i)) + Vector2(0, 3), 0.6 - 0.08 * i, main.world, i, sp["burn"])
			draw_circle(_px(p), float(sp["r"]) + 0.5, col)
			draw_circle(_px(p), float(sp["r"]) - 1.0, FireArt.POISON[0] if sp["burn"] == "poison" else FireArt.WHITE)
		elif float(sp["r"]) >= 2.0:
			draw_circle(_px(p), float(sp["r"]), col)
		else:
			if s.get("coat", "") != "":
				FireArt.tongue(self, _px(p - f * 3.0) + Vector2(0, 3), 0.6, main.world, 3, s["coat"])
			draw_line(_px(p - f * float(sp.get("long", 5.0))), _px(p), col)


## Where a shot would go from the hero aimed `ang`: a mark where it'll be
## each step, up to where it'd reach an enemy or its range ends.
func _shot_path(d: Duel, k: String, ang: float, wind: int, col := Pal.INK.darkened(0.45)) -> void:
	var sp: Dictionary = Acts.SHOTS[k]
	var f := Vector2.from_angle(ang)
	var p := d.shot_from(d.hero, ang)
	var k_at: Array = []
	for e in d.foes:
		if e.alive() and d.sees(e):
			k_at.append_array(e.body())
	var left := float(sp["range"])
	for i in ceili(left / float(sp["speed"])):
		var q := p + f * minf(float(sp["speed"]), left)
		left -= float(sp["speed"])
		var hit := false
		for n in 12:
			var x := p.lerp(q, (n + 1) / 12.0)
			for c in k_at:
				if x.distance_to(c[0]) <= float(c[1]) + float(sp["r"]):
					hit = true
					q = x
			if hit or not d.open_at(x) or d.covered(x, ang, d.hero, true):
				q = x
				break
		_dots(p, q, col)
		draw_rect(Rect2(_px(q) - Vector2.ONE, Vector2(2, 2)), col)
		if hit:
			var s := str(wind + i + 1)
			Pal.num(self, _px(q + Vector2(-1, -18)), s, Pal.INK)
			return
		if not d.open_at(q) or d.covered(q, ang, d.hero, true):
			return
		p = q


# ---------------------------------------------------------------- helpers

func _px(p: Vector2) -> Vector2:
	return Vector2(round(p.x), round(p.y))


func _outline(poly: PackedVector2Array, col: Color) -> void:
	if poly.size() < 2:
		return
	var ring := poly.duplicate()
	ring.append(poly[0])
	draw_polyline(ring, col)


func _far(poly: PackedVector2Array, from: Vector2) -> Vector2:
	var best := from
	for q in poly:
		if q.distance_to(from) > best.distance_to(from):
			best = q
	return best


func _ring(c: Vector2, r: float, col: Color) -> void:
	draw_arc(_px(c), r, 0.0, TAU, 16, col)


func _dots(a: Vector2, b: Vector2, col: Color) -> void:
	var n := int(a.distance_to(b) / 4.0)
	for i in range(1, n):
		draw_rect(Rect2(_px(a.lerp(b, float(i) / n)), Vector2.ONE), col)
