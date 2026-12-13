class_name Daylight
extends RefCounted
## The sun over a map: how much of it reaches each point at a time of day.
## Time t: 0 midnight, 0.25 sunrise, 0.5 noon, 0.75 sunset. The sun comes up
## in the east (right), goes straight overhead and sets in the west (left),
## so a shadow is whatever throws it stretched left or right by its height
## times off(t): long early and late, nothing at noon.
##
## Rooms are outside (map "outside") or have a roof. Outside it's all in
## the sun but for shadows. Under a roof it's dark but for what comes in
## through skylights (map "skylights", holes in the roof: the patch slides
## across the floor) and windows (map "windows", in the east and west
## walls: sun when it's on that side), and a little glow round those by day.
##
## shaders/sun.gdshaderinc works out the same thing for each pixel: change
## both together. Numbers: Acts.DAY.

var rooms: Array = []  # {r (Rect2), out, boxes (those in it)}
var boxes: Array = []  # {r, h (px high), room}: what throws a shadow
var canopies: Array = []  # {at, r, room}
var openings: Array = []  # {r, low, high (px up), side (0 roof, 1 east wall, -1 west wall), room}


func _init(map: Dictionary, floors: Array, pillars: Array, low_walls: Array, shrubs: Array, doors: Array) -> void:
	var day: Dictionary = Acts.DAY
	for i in floors.size():
		rooms.append({"r": floors[i], "out": i in map["outside"]})
	for i in rooms.size():
		if rooms[i]["out"]:
			# The buildings either side.
			var r: Rect2 = rooms[i]["r"]
			boxes.append({"r": Rect2(r.position.x - 4, r.position.y, 4, r.size.y), "h": day["wall"], "room": i})
			boxes.append({"r": Rect2(r.end.x, r.position.y, 4, r.size.y), "h": day["wall"], "room": i})
	for p in pillars:
		_box(p, day["wall"])
	for p in low_walls:
		_box(p, day["low"])
	for p in shrubs:
		_box(p, day["low"])
	for dr in doors:
		if not dr["open"]:
			_box(dr["rect"], day["wall"])
	for i in rooms.size():
		rooms[i]["boxes"] = boxes.filter(func(b): return b["room"] == i)
	for t in map.get("trees", []):
		canopies.append({"at": t["at"], "r": t["r"], "room": room_of(t["at"])})
	for s in map.get("skylights", []):
		openings.append({"r": s, "low": day["roof"], "high": day["roof"], "side": 0, "room": room_of(Rect2(s).get_center())})
	for w in map.get("windows", []):
		var east: bool = w["side"] == "east"
		openings.append({"r": Rect2(w["at"], Vector2(0, w["len"])), "low": 0.0 if w.get("doorway", false) else day["sill"],
			"high": day["top"], "side": 1 if east else -1,
			"room": room_of(Vector2(w["at"]) + Vector2(-2 if east else 2, float(w["len"]) / 2.0))})


func _box(r: Rect2, h: float) -> void:
	boxes.append({"r": r, "h": h, "room": room_of(r.get_center())})


## The room p is in (-1 = none).
func room_of(p: Vector2) -> int:
	for i in rooms.size():
		if Rect2(rooms[i]["r"]).has_point(p):
			return i
	return -1


## How far up the sun is: 0 or less at night, 1 at noon.
static func up(t: float) -> float:
	return sin((t - 0.25) * TAU)


## How strong the day is: 0 at night, up to 1 in the early morning.
static func strength(t: float) -> float:
	return smoothstep(0.0, float(Acts.DAY["dawn"]), up(t))


## Px a shadow goes to the right for each px up what throws it is.
static func off(t: float) -> float:
	var most := float(Acts.DAY["longest"])
	return clampf(-cos((t - 0.25) * TAU) / maxf(up(t), 0.001), -most, most)


## How much p is inside r stretched from `a` to `b` px along (soft edged).
static func cover(p: Vector2, r: Rect2, a: float, b: float) -> float:
	var x0 := r.position.x + minf(a, b)
	var x1 := r.end.x + maxf(a, b)
	var d := minf(minf(p.x - x0, x1 - p.x), minf(p.y - r.position.y, r.end.y - p.y))
	return clampf(d / float(Acts.DAY["soft"]) + 0.5, 0.0, 1.0)


## How much p is in shadow.
func shade(p: Vector2, room: int, o: float) -> float:
	var s := 0.0
	for b in rooms[room]["boxes"]:
		s = maxf(s, cover(p, b["r"], 0.0, o * float(b["h"])))
	for c in canopies:
		if c["room"] == room:
			var v := p - Vector2(c["at"]) - Vector2(o * float(Acts.DAY["canopy"]), 0)
			var d := TreeArt.reach(c, v.angle()) - v.length()
			s = maxf(s, clampf(d / float(Acts.DAY["soft"]) + 0.5, 0.0, 1.0))
	return s


## The daylight at p at time t: 0 dark, 1 dim (a shadow by day), 2 in the
## sun, and anything between.
func value(p: Vector2, t: float) -> float:
	var day := strength(t)
	var room := room_of(p)
	if day <= 0.0 or room < 0:
		return 0.0
	var o := off(t)
	var sh := shade(p, room, o)
	if rooms[room]["out"]:
		return day * (2.0 - sh)
	var v := 0.0
	for w in openings:
		if w["room"] != room:
			continue
		var r: Rect2 = w["r"]
		var side := int(w["side"])
		if side == 0 or side * o < 0.0:
			v = maxf(v, 2.0 * cover(p, r, o * float(w["low"]), o * float(w["high"])) * (1.0 - sh)) if side == 0 \
				else maxf(v, 2.0 * _beam(p, w, o) * (1.0 - sh))
		if side == 0:
			r.position.x += o * float(w["low"])  # (a skylight's glow goes with its patch)
		var near := p.clamp(r.position, r.end).distance_to(p)
		v = maxf(v, clampf((float(Acts.DAY["glow"]) - near) / 8.0 + 0.5, 0.0, 1.0))
	return v * day


## How much p is in the sun through window w: from under its bottom edge to
## under its top one.
static func _beam(p: Vector2, w: Dictionary, o: float) -> float:
	var r: Rect2 = w["r"]
	var a := r.position.x + o * float(w["low"])
	var b := r.position.x + o * float(w["high"])
	return cover(p, Rect2(minf(a, b), r.position.y, absf(b - a), r.size.y), 0.0, 0.0)


## The same as light_at's: 0 dark, 1 dim, 2 lit.
func level(p: Vector2, t: float) -> int:
	var v := value(p, t)
	return 2 if v >= 1.5 else (1 if v >= 0.5 else 0)


## Everything the shaders need that only changes with the doors: the shapes
## in a small texture (shaders/sun.gdshaderinc says which row is which).
func to_shader(m: ShaderMaterial) -> void:
	var rows := [rooms.map(func(r): return _v4(r["r"])), rooms.map(func(r): return Vector4(1.0 if r["out"] else 0.0, 0, 0, 0)),
		boxes.map(func(b): return _v4(b["r"])), boxes.map(func(b): return Vector4(b["h"], b["room"], 0, 0)),
		canopies.map(func(c): return Vector4(c["at"].x, c["at"].y, c["r"], c["room"])),
		openings.map(func(w): return _v4(w["r"])), openings.map(func(w): return Vector4(w["low"], w["high"], w["side"], w["room"]))]
	var wide := 1
	for row in rows:
		wide = maxi(wide, row.size())
	var data := PackedFloat32Array()
	for row in rows:
		for i in wide:
			var v: Vector4 = row[i] if i < row.size() else Vector4.ZERO
			data.append_array([v.x, v.y, v.z, v.w])
	var img := Image.create_from_data(wide, rows.size(), false, Image.FORMAT_RGBAF, data.to_byte_array())
	m.set_shader_parameter("shapes", ImageTexture.create_from_image(img))
	m.set_shader_parameter("counts", Vector4i(rooms.size(), boxes.size(), canopies.size(), openings.size()))
	m.set_shader_parameter("leaves", ImageTexture.create_from_image(TreeArt.shadows(canopies)))
	m.set_shader_parameter("leaf_cell", TreeArt.CELL)
	m.set_shader_parameter("canopy_up", float(Acts.DAY["canopy"]))
	m.set_shader_parameter("soft", float(Acts.DAY["soft"]))
	m.set_shader_parameter("glow", float(Acts.DAY["glow"]))


static func _v4(r: Rect2) -> Vector4:
	return Vector4(r.position.x, r.position.y, r.end.x, r.end.y)
