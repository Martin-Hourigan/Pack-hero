class_name DuelHud
extends Node2D
## What stays put on the screen: the title, the gear screen, and in the
## fight the two side columns either side of the view (main.VIEW): the
## bars, the buttons and menus, and how the fight ended.

var main = null

const STEAL := Color("#6fb7a8")  # the stamina bar
## The card mode's greens: the stamina bar, what's picked, the edges.
const LEAF := Color("#9fc862")
const LEAF_LIGHT := Color("#d3ecA4")
const MOSS := Color("#46562f")
const MOSS_DARK := Color("#222a18")
## Each kind of card's colour.
## A card's colour, by its group (Acts.CARDS "group", its tag).
const GROUP_COL := {"melee": Color("#e6dcbc"), "target": Color("#9fc862"), "area": Color("#6fb7a8"), "self": Color("#d9784a"), "weapon": Color("#b98f58")}
## An enemy spotting the hero: a ! in a circle flips up (s to flip up, s
## it stays), a small one over it if it's on the view and seen, else on
## the view's edge where it is, then a dot there while it's off the view
## and knows of him. PLACEHOLDER.
const ALERT_FLIP := 0.12
const ALERT_HOLD := 1.2
const ALERT_IN := 6.0  # px in from the view's edge

var card_y := {}  # card n -> where it's drawn: they slide to their place
var card_t := 0.0  # main.clock then
var now_y := {}  # card_y, for this frame

var known := {}  # the enemies that have spotted the hero
var alerts := {}  # enemy -> msec its ! flipped up
var known_in: Duel = null  # the fight they're from


func _draw() -> void:
	_screen()
	if main.settings_open:
		_settings()


func _screen() -> void:
	if main.mode == "title":
		_title()
		return
	if main.mode == "test":
		_test()
		return
	if main.mode == "class":
		_classes()
		return
	if main.mode == "gear":
		_gear()
		return
	var d: Duel = main.duel
	if d == null:
		return
	# The columns cover whatever of the world is past the view's sides.
	var r: Rect2 = main.VIEW
	draw_rect(Rect2(0, 0, r.position.x, 216), Pal.BG)
	draw_rect(Rect2(r.end.x, 0, 384 - r.end.x, 216), Pal.BG)
	draw_rect(Rect2(r.position.x - 1, 0, 1, 216), Pal.DARK)
	draw_rect(Rect2(r.end.x, 0, 1, 216), Pal.DARK)
	for p in main.dither_points()[0]:
		draw_rect(Rect2(p[0], Vector2.ONE), p[1])  # (under the controls)
	_bars(d)
	_alerts(d)
	if main.tutorial != null:
		_tutorial()
	if main.shows_day():
		_day(d)
	_tools(d)
	_stick(d)
	_holding()
	if d is CardDuel:
		_casting(d)
		_cards(d)
		_picker(d)
		_offer(d)
	_message(d)
	if d.result != "":
		_result(d)


## Casting something he can walk with: a pip over him for each step of it,
## lit as they're done.
func _casting(d: CardDuel) -> void:
	if not d.mid_cast():
		return
	var h := d.hero
	var p: Vector2 = h.pos if h.was.is_empty() else Vector2(h.was["pos"]).lerp(h.pos, main.u)
	var n: int = d.cast["act"]["steps"].size()
	var at := _px(p - main.cam + main.VIEW.position + Vector2(-(n * 4 - 1) / 2.0, -Duel._radius(h) - 12.0))
	draw_rect(Rect2(at - Vector2.ONE, Vector2(n * 4 + 1, 4)), Pal.BG)
	for i in n:
		draw_rect(Rect2(at + Vector2(4 * i, 0), Vector2(3, 2)), LEAF_LIGHT if i <= int(d.cast["b"]) else MOSS)


## Health and stamina atop the left column (the bites left on FRUIT); the knight's health
## (poise, burns) atop the right one when he's here.
func _bars(d: Duel) -> void:
	var h := d.hero
	var wx := _wig(d, "stamina")
	draw_rect(Rect2(4, 4, 76, 4), Pal.DARK)
	draw_rect(Rect2(4, 4, round(76.0 * maxf(h.hp, 0) / h.max_hp), 4), Pal.INK)
	if h.extra > 0:
		# Temporary health: over it, to the same scale.
		draw_rect(Rect2(4, 1, round(76.0 * h.extra / h.max_hp), 2), LEAF_LIGHT)
	draw_rect(Rect2(4 + wx, 10, 76, 2), Pal.DARK)
	draw_rect(Rect2(4 + wx, 10, round(76.0 * d.stamina / float(d.stamina_max)), 2), LEAF if main.cards else STEAL)
	# The relics he has: a gem each, in its rarity's colour.
	var rx := _wig(d, "relics")
	for i in d.relics.size():
		_gem(Vector2(80 - 6 * (d.relics.size() - i) + rx, 14), Color(Acts.RARITY[Acts.RELICS[d.relics[i]]["rarity"]]), 1.0)
	if d is CardDuel and d.map.has("boss"):
		var fs := "FLOOR %d" % (d as CardDuel).floor_n
		draw_rect(Rect2(302, 11, Pal.width(fs) + 4, 9), Color(Pal.BG, 0.7))  # (the dither faded behind it, in PORTRAIT)
		Pal.text(self, Vector2(304, 13), fs, Pal.DIM.lightened(0.25))
	var k := d.knight
	if k == null or not k.alive():
		return
	draw_rect(Rect2(304, 4, 76, 4), Pal.DARK)
	draw_rect(Rect2(304, 4, round(76.0 * maxf(k.hp, 0) / k.max_hp), 4), Pal.DIM)
	# Poise: how near he is to staggering.
	draw_rect(Rect2(304, 9, round(76.0 * minf(float(k.taken) / float(Acts.KNIGHT["poise"]), 1.0)), 1), Pal.INK.darkened(0.3))
	# Burning, poisoned: a pip each under his bar, as long as steps are left.
	var y := 12
	for b in k.burns:
		draw_rect(Rect2(380 - int(k.burns[b]) * 2, y, int(k.burns[b]) * 2, 1), Color(Acts.BURNS[b]["col"]))
		y += 2


## The time of day: a button (run / stop), a bar from midnight to midnight
## with the daytime lit, the sun (or the moon) on it, and the hour.
func _day(d: Duel) -> void:
	var r: Rect2 = main.DAY_BAR
	draw_rect(r, Color(0, 0, 0, 0.75))
	var c := Vector2(r.position.x + 10, r.position.y + 9)
	if main.day_runs:
		draw_rect(Rect2(c + Vector2(-3, -3), Vector2(2, 7)), Pal.INK)
		draw_rect(Rect2(c + Vector2(1, -3), Vector2(2, 7)), Pal.INK)
	else:
		for i in 4:
			draw_rect(Rect2(c + Vector2(-2 + i, -3 + i), Vector2(1, 7 - 2 * i)), Pal.INK)
	var t: Rect2 = main.DAY_TRACK
	draw_rect(t, Color("#33475a"))
	draw_rect(Rect2(t.position.x + t.size.x / 4.0, t.position.y, t.size.x / 2.0, t.size.y), Color("#b98f58"))
	draw_rect(Rect2(t.get_center().x, t.position.y - 2, 1, 6), Color("#b98f58"))
	var at := Vector2(round(t.position.x + t.size.x * d.time), t.position.y + 1)
	if Daylight.up(d.time) > 0.0:
		draw_rect(Rect2(at + Vector2(-3, -2), Vector2(7, 5)), Color("#f2d08a"))
		draw_rect(Rect2(at + Vector2(-2, -3), Vector2(5, 7)), Color("#f2d08a"))
	else:
		draw_rect(Rect2(at + Vector2(-2, -3), Vector2(3, 7)), Color("#a9bccb"))
		draw_rect(Rect2(at + Vector2(0, -3), Vector2(2, 2)), Color("#a9bccb"))
		draw_rect(Rect2(at + Vector2(0, 2), Vector2(2, 2)), Color("#a9bccb"))
	var mins := int(d.time * 1440.0)
	Pal.text(self, Vector2(277, r.position.y + 7), "%02d:%02d" % [mins / 60, mins % 60], Pal.DIM)


## Each enemy off the view that knows of the hero: a dot on the view's
## edge toward it, a ! in a circle when it's just spotted him.
func _alerts(d: Duel) -> void:
	var r: Rect2 = main.VIEW
	var now := Time.get_ticks_msec()
	var h: Vector2 = d.hero.pos - main.cam + r.position
	if known_in != d:
		# Whoever knows of him from the start doesn't flip up.
		known_in = d
		known.clear()
		alerts.clear()
		for f in d.foes:
			if f.aware:
				known[f] = true
	for f in d.foes:
		var p: Vector2 = f.pos - main.cam + r.position
		var off := not r.has_point(p)
		if not f.alive() or not f.aware:
			known.erase(f)
			alerts.erase(f)
			continue
		if not known.has(f):
			known[f] = true
			alerts[f] = now
		var age := (now - int(alerts.get(f, -100000))) / 1000.0
		var up := minf(age / ALERT_FLIP, 1.0)
		if not off:
			if age < ALERT_HOLD and d.sees(f):
				var q: Vector2 = f.pos
				if not f.was.is_empty() and main.u < 1.0:
					q = Vector2(f.was["pos"]).lerp(f.pos, main.u)
				_alert(_px(q - main.cam + r.position + Vector2(0, -Duel._radius(f) - 7)), up, 3)
			continue
		var at := _px(edge(h, p, r.grow(-ALERT_IN)))
		if age < ALERT_HOLD:
			_alert(at, up)
		else:
			draw_rect(Rect2(at - Vector2(1, 1), Vector2(3, 3)), Pal.DANGER)


## Where the line from c to p (outside r) leaves r.
static func edge(c: Vector2, p: Vector2, r: Rect2) -> Vector2:
	var v := p - c
	var t := 1.0
	for i in 2:
		if v[i] > 0.0:
			t = minf(t, (r.end[i] - c[i]) / v[i])
		elif v[i] < 0.0:
			t = minf(t, (r.position[i] - c[i]) / v[i])
	return (c + v * maxf(t, 0.0)).clamp(r.position, r.end)


## A ! in a circle (rad px) at `at`, `up` of the way flipped up (squashed
## flat at 0).
func _alert(at: Vector2, up: float, rad := 5) -> void:
	for y in range(-rad, rad + 1):
		var row := int(round(y * up))
		var w := int(floor(sqrt((rad + 0.5) * (rad + 0.5) - y * y)))
		draw_rect(Rect2(at.x - w, at.y + row, 2 * w + 1, 1), Pal.DANGER)
	if up >= 1.0:
		var big := 1 if rad >= 5 else 0
		draw_rect(Rect2(at.x, at.y - 2 - big, 1, 2 + 2 * big), Pal.BG)
		draw_rect(Rect2(at.x, at.y + 1 + big, 1, 1), Pal.BG)


## The thumbstick while it's held: its ring, and where it's pushed.
func _stick(d: Duel) -> void:
	if main.held != "walk" or not main.walk in main.STICKS or main.pressed_at == Vector2.INF or main.pad_held:
		return
	var c: Vector2 = main.pressed_at.round()
	var r: float = main.STICK_RUN
	var col: Color = (LEAF if main.cards else Pal.INK) if d.run else Pal.DIM
	for i in 32:
		draw_rect(Rect2((c + Vector2.from_angle(TAU * i / 32.0) * r).round(), Vector2.ONE), col)
	var k: Vector2 = (c + (main.hover - c).limit_length(r)).round()
	draw_rect(Rect2(k - Vector2(2, 2), Vector2(5, 5)), col)
	draw_rect(Rect2(k - Vector2(1, 1), Vector2(3, 3)), Pal.INK)


## HOLD TO CONFIRM: round where it's held, a ring filling (clockwise from
## the top) till it's done.
func _holding() -> void:
	if not (main.hold_confirm and main.touch and main.pressed_at != Vector2.INF and not main.dragged and main.hands_free() and main.holds_to_confirm()):
		return
	var f: float = (main.clock - main.pressed_t) / main.HOLD_CONFIRM_T
	if f < 0.2:
		return  # (a tap: nothing)
	var c: Vector2 = main.pressed_at.round()
	var n := 28
	for i in n:
		var on := float(i) / n < (f - 0.2) / 0.8
		draw_rect(Rect2((c + Vector2.from_angle(TAU * i / n - PI / 2.0) * 9.0).round(), Vector2.ONE), LEAF_LIGHT if on else Color(Pal.DIM, 0.5))


func _wig(d: Duel, k: String) -> float:
	return round(sin(main.clock * 60.0) * 2.0) if d.wiggle.has(k) else 0.0


## The buttons down the sides (main.buttons(), main.toggle_buttons()), and
## a hand's menu when it's open. A hand's button, when its item has the
## tool, says which.
func _tools(d: Duel) -> void:
	for b in main.buttons():
		var id: String = b[1]
		if id.begins_with("tut"):
			continue  # (the tutorial's: _tutorial draws them)
		var hand := id.trim_prefix("hand:") if id.begins_with("hand:") else ""
		var picked: bool = main.tool == id or (hand != "" and main.hand_of(main.tool) == hand) or (id == "flask" and main.flask_ready)
		var col: Color = Pal.INK if picked or main.held == id or (hand != "" and main.menu == hand) else Pal.DIM
		if hand != "" and d.options(hand).has("backstab") and fmod(main.clock, 0.6) < 0.3:
			col = Pal.INK  # a BACKSTAB to do: it flickers
		if id == "right:backstab" and fmod(main.clock, 0.6) < 0.3:
			col = Pal.INK  # a BACKSTAB to do: it flickers
		if (id in ["roll", "right:light", "right:backstab", "right:throw"] and d.cost(id) > d.stamina) or (id == "flask" and d.bites <= 0):
			col = Pal.DIM.darkened(0.45)
		var r: Rect2 = b[0]
		r.position.x += _wig(d, id)
		var under: String = main.tool.split(":")[1].to_upper() if hand != "" and picked else ""
		if id == "move":
			under = "RUN" if d.run else "WALK"
		if id == "new hand":
			_new_hand(d, r, b[2])
			continue
		if id == "settings":
			_cog(r.position + Vector2(4, 4), col)
			continue
		_button(r, b[2], col, picked, under)
		if id == "flask":
			# The bites he has left: a dot each, at its right end.
			var fx := _wig(d, "fruit")
			var n := d.bites_max()
			for i in n:
				draw_rect(Rect2(r.end.x - 4 - 5 * (n - i) + fx, r.position.y + 6, 3, 4), Pal.DANGER if i < d.bites else Pal.DARK)
		if id == "turn back":
			# How long he's the beast (or has the drake's head) for still.
			var cd := d as CardDuel
			var left := clampf(cd.drake_left / float(Acts.DRAKE["steps"]) if cd.is_drake() else cd.beetle_left / float(Acts.BEASTS[cd.hero_kind()]["steps"]), 0.0, 1.0)
			draw_rect(Rect2(r.position + Vector2(1, r.size.y - 2), Vector2(roundf((r.size.x - 2) * left), 1)), Pal.DANGER if left < 0.2 else LEAF)
		if id in ["right:light", "right:backstab"] and d is CardDuel:
			_light(d, r, "THROW" if d.throws(id) else String(b[2]), col)
	for b in main.menu_buttons():
		var id: String = b[1]
		if id.begins_with("head"):
			draw_rect(b[0], Pal.BG)
			Pal.cover(self, b[0])
			Pal.text(self, Rect2(b[0]).position + Vector2(2, 3), b[2], Pal.DIM)
			continue
		var sp := d.spec(id)
		var no: bool = d.cost(id) > d.stamina or d.casts_left(id) == 0 \
			or (sp.get("loaded", false) and not d.is_loaded(main.hand_of(id)))
		_button(b[0], b[2], Pal.DIM.darkened(0.45) if no else Pal.INK, main.tool == id or id == "walk:" + main.walk)
	for b in main.toggle_buttons():
		var id: String = b[1]
		var on: bool = main.toggled(id) or (id == "lock" and main.picking and fmod(main.clock, 0.6) < 0.3)
		var col: Color = Pal.INK if on else (Pal.DIM if main.can_toggle(id) else Pal.DIM.darkened(0.45))
		var r: Rect2 = b[0]
		r.position.x += _wig(d, id)
		var label: String = b[2]
		if id == "quick lock":
			# A crosshair, lit while it's locked on (or picking)
			draw_rect(r, Color(Pal.BG, 0.6))
			_lock(r.position + Vector2(2, 2), col)
			continue
		if id == "guard" and d is CardDuel and (d.guard_spec().get("hand", "") == "left" or not d.druid.is_empty()):
			label += " %d" % d.blocks_left  # hits the shield has left
		_button(r, label, col, on)
	var s := str(d.step_n)
	# (PORTRAIT with THUMBSTICK BOTTOM: over REDRAW, which is in the corner)
	Pal.text(self, Vector2(380 - Pal.width(s), 185 if main.walk == "pad" and main.cut() else 204), s, Pal.DARK.lightened(0.2))


## QUICK LOCK's crosshair (11x11) at p (on the 16 px button: its middle at the button's).
const LOCK := [".....#.....", ".....#.....", "...#####...", "..#.....#..", "..#.....#..", "###.....###", "..#.....#..", "..#.....#..", "...#####...", ".....#.....", ".....#....."]
func _lock(p: Vector2, col: Color) -> void:
	for y in LOCK.size():
		for x in LOCK[y].length():
			if LOCK[y][x] == "#":
				draw_rect(Rect2(p + Vector2(x, y), Vector2.ONE), col)


## SETTINGS' cog (9 px across) at p.
const COG := ["...###...", ".#######.", ".#######.", "####.####", "###...###", "####.####", ".#######.", ".#######.", "...###..."]
func _cog(p: Vector2, col: Color) -> void:
	for y in COG.size():
		for x in COG[y].length():
			if COG[y][x] == "#":
				draw_rect(Rect2(p + Vector2(x, y), Vector2.ONE), col)


## NEW HAND: a pip for each LIGHT that's hit; all of them, and it's lit.
func _new_hand(d: CardDuel, r: Rect2, label: String) -> void:
	var ready := d.can_new_hand()
	_button(r, "", LEAF, ready)
	Pal.text(self, r.position + Vector2(round((r.size.x - Pal.width(label)) / 2.0), 4), label,
		(LEAF_LIGHT if fmod(main.clock, 1.0) < 0.5 else LEAF) if ready else Pal.DIM.darkened(0.3))
	var n := int(Acts.CARD_RULES["new hand"])
	var x: float = r.position.x + round((r.size.x - n * 7 + 2) / 2.0)
	for i in n:
		draw_rect(Rect2(x + 7 * i, r.end.y - 6, 5, 2), LEAF if i < d.light_hits else MOSS_DARK)


## LIGHT's button, with cards: under it the weapon it swings, the swings a
## weapon card has left, in the colour of what's on the blade.
func _light(d: CardDuel, r: Rect2, label: String, col: Color) -> void:
	var s := d.weapon_name()
	if not d.weapon.is_empty():
		s += " %d" % d.swings
	draw_rect(r.grow(-1), Pal.BG)
	Pal.cover(self, r.grow(-1))
	var up := 0 if d.testing else 1  # (room for the draw bar)
	Pal.text(self, r.position + Vector2(round((r.size.x - Pal.width(label)) / 2.0), 4 - up), label, col)
	Pal.text(self, r.position + Vector2(round((r.size.x - Pal.width(s)) / 2.0), 10 - up), s,
		Pal.DIM if d.coat == "" else Color(Acts.BURNS[d.coat]["col"]))
	if d.testing:
		return
	# (the draw bar: a pip for each it's filled)
	var n := int(Acts.CARD_RULES["bar"])
	var x: float = r.position.x + round((r.size.x - n * 7 + 2) / 2.0)
	for i in n:
		draw_rect(Rect2(x + 7 * i, r.end.y - 3, 5, 2), LEAF if i < d.bar else MOSS_DARK)


## His hand of cards. A card: its picture, its name, its group's tag and
## the steps it takes, the stamina it takes. A READIED one says so, and a
## line under its name is the time it has left (red over its last second).
const LAST := 1.0
func _cards(d: CardDuel) -> void:
	for b in main.card_buttons():
		var id: String = b[1]
		var r: Rect2 = b[0]
		var c := d.card_of(id)
		var on: bool = main.tool == id
		if id.begins_with("flame:"):
			r.position.x += _wig(d, "flame")
			var fc := Color(Acts.BURNS[CardDuel.data(c)["coat"]]["col"])
			_button(r, b[2], fc.lightened(0.35) if on else fc, on)
			var last := float(c.get("t", LAST)) / LAST
			if last < 1.0:
				draw_rect(r.grow(-0.5), Pal.DANGER, false)
				draw_rect(Rect2(r.position + Vector2(0, r.size.y), Vector2(ceilf(r.size.x * last), 2)), Pal.DANGER)
			continue
		_hand_card(d, id, c, r, on or int(c["n"]) == main.front)
	card_y = now_y
	now_y = {}
	card_t = main.clock
	if d.testing:
		return
	if main.walk == "pad":
		if main.land_pad() and main.can_confirm() or main.picks():
			return  # (CONFIRM's there; or none)
		# (the deck's count and the used cards' in REDRAW's ends, away from the thumbstick)
		var nh: Rect2 = main.new_hand_at()
		Pal.text(self, nh.position + Vector2(3, 4), str(d.deck.size()), Pal.DIM)
		var u := str(d.used.size())
		Pal.text(self, Vector2(nh.end.x - 3 - Pal.width(u), nh.position.y + 4), u, Pal.DIM)
		return
	Pal.text(self, Vector2(304, 184), "DECK %d" % d.deck.size(), Pal.DIM)
	var s := "USED %d" % d.used.size()
	Pal.text(self, Vector2(380 - Pal.width(s), 184), s, Pal.DIM)


## One of his cards, at p: its name along the top (all that shows with
## another over it), its picture, what it does and costs.
func _hand_card(d: CardDuel, id: String, c: Dictionary, br: Rect2, on: bool) -> void:
	var p := br.position
	var n := int(c["n"])
	var y: float = card_y.get(n, p.y + 30.0)  # (a new one slides up)
	y = lerpf(p.y, y, exp(-18.0 * minf(main.clock - card_t, 0.1)))
	now_y[n] = y
	var lines: Array = main.card_text(id)
	var size: Vector2 = main.CARD_AT.size + Vector2(0, br.size.y - main.CARD_AT.size.y) if not lines.is_empty() else main.CARD_AT.size
	_card_face(d, id, c, Vector2(p.x, roundf(y)), size, on, d.hand().find(c) + 1)
	for i in lines.size():
		# Picked: what it does, under the rest.
		Pal.text(self, Vector2(p.x + 5, roundf(y) + main.CARD_AT.size.y + 7 * i), lines[i], Pal.INK.darkened(0.15))
	if id.begins_with("ready:"):
		# READIED: the time it has left, under its name (in its shot's colour; red at the end)
		var t := float(c.get("t", 0.0))
		var w: float = main.CARD_AT.size.x - 6.0
		var col := Color(Acts.SHOTS[d.spec(id)["shot"]]["col"]) if t > LAST else Pal.DANGER
		draw_rect(Rect2(Vector2(p.x + 3, roundf(y) + 13), Vector2(ceilf(w * clampf(t / float(Acts.CARD_RULES["keep"]), 0.0, 1.0)), 2)), col)


## A relic's gem: 5 px across (times sc), its top left at p.
const GEM := [".###.", "##.##", "#####", ".###.", "..#.."]
func _gem(p: Vector2, col: Color, sc: float) -> void:
	for y in GEM.size():
		for x in 5:
			if GEM[y][x] == "#":
				draw_rect(Rect2(p + Vector2(x, y) * sc, Vector2(sc, sc)), col if y > 0 or x != 2 else col.lightened(0.5))


## What's offered (a chest, a room cleared, the elite room, the boss): the
## cards or relics, and SKIP.
func _offer(d: CardDuel) -> void:
	if d.offer.is_empty() or d.settling():
		return
	var v: Rect2 = main.VIEW
	draw_rect(v, Color(0, 0, 0, 0.7))
	for b in main.offer_buttons():
		var id: String = b[1]
		var r: Rect2 = b[0]
		if id == "skip":
			_button(r, b[2], Pal.INK)
			continue
		var i := int(id.trim_prefix("offer:"))
		var on: bool = main.chosen == i
		if d.offer[i].has("mark"):
			if i == 0:
				var title := String(Acts.RELICS[d.offer[i]["mark"]]["name"]) + ": PICK A CARD"
				Pal.text(self, Vector2(v.position.x + 6, v.position.y + 6), title, Pal.INK)
			var ck := String(d.offer[i]["k"])
			_button(r, ("%d " % (i + 1) if main.show_keys() and i < 9 else "") + String(Acts.CARDS[ck]["name"]), GROUP_COL[Acts.CARDS[ck]["group"]], on)
			continue
		if d.offer[i].get("fruit", false):
			_button(r, ("%d " % (i + 1) if main.show_keys() else "") + "+1 FRUIT", Pal.DANGER, on)
			continue
		var p := r.position - Vector2(0, 4 if on else 0)
		if d.offer[i].get("relic", false):
			var t: Dictionary = Acts.RELICS[d.offer[i]["k"]]
			_relic_face(String(t["name"]), String(t["does"]), Color(Acts.RARITY[t["rarity"]]), p, r.size, on, i + 1)
		else:
			_card_face(d, id, d.offer[i], p, r.size, on, i + 1)


## A relic offered, at p: its name, its gem, what it does.
func _relic_face(title: String, does: String, col: Color, p: Vector2, size: Vector2, on: bool, num: int) -> void:
	var r := Rect2(p, size)
	_card_shape(r.grow(1), Pal.BG)
	_card_shape(r, LEAF_LIGHT if on else col.darkened(0.3))
	_card_shape(r.grow(-1), Color("#1a2114"))
	var x := r.position.x + 5
	if main.show_keys():
		Pal.text(self, Vector2(x, r.position.y + 5), str(num), Pal.DIM)
		x += 6
	Pal.text(self, Vector2(x, r.position.y + 5), title, Pal.INK)
	_gem(Vector2(r.get_center().x - 7.5, r.position.y + 15), col, 3.0)
	var lines := _wrap(does, r.size.x - 8)
	for i in lines.size():
		Pal.text(self, Vector2(r.position.x + 4, r.position.y + 34 + 7 * i), lines[i], Pal.DIM)


## Text s in lines no wider than w px.
static func _wrap(s: String, w: float) -> Array:
	var out := []
	var line := ""
	for word in s.split(" "):
		var more := word if line == "" else line + " " + word
		if line != "" and Pal.width(more) > w:
			out.append(line)
			line = word
		else:
			line = more
	if line != "":
		out.append(line)
	return out


## Card c (tool id) at p.
const BOOT := ["###...", "###...", "###...", "####..", "######", "######"]
func _card_face(d: CardDuel, id: String, c: Dictionary, p: Vector2, size: Vector2, on: bool, num: int) -> void:
	var r := Rect2(p, size)
	var t := CardDuel.data(c)
	var no := d.cost(id) > d.stamina
	var col: Color = GROUP_COL[t["group"]]
	var edge := LEAF_LIGHT if on else (MOSS_DARK if no else MOSS)
	# Its corners cut; a dark line round it, off the card behind.
	_card_shape(r.grow(1), Pal.BG)
	_card_shape(r, edge)
	_card_shape(r.grow(-1), Color("#1a2114"))
	draw_rect(Rect2(r.position + Vector2(2, 2), Vector2(2, 12)), col.darkened(0.65 if no else 0.2))
	# Its rarity: a line along the bottom.
	if t.has("rarity"):
		draw_rect(Rect2(r.position + Vector2(3, r.size.y - 2), Vector2(r.size.x - 6, 1)), Color(Acts.RARITY[t["rarity"]]).darkened(0.5 if no else 0.0))
	var x := r.position.x + 6
	if main.show_keys():
		Pal.text(self, Vector2(x, r.position.y + 5), str(num), Pal.DIM)
		x += 6
	var lines := [String(t["name"])]
	if Pal.width(lines[0]) > r.end.x - x - 2:
		lines = Array(lines[0].split(" "))
	for i in lines.size():
		Pal.text(self, Vector2(x, r.position.y + (5 if lines.size() == 1 else 2 + 6 * i)), lines[i], Pal.DIM.darkened(0.45) if no else Pal.INK)
	var pic := Rect2(r.position + Vector2(3, 16), Vector2(r.size.x - 6, 39))
	draw_rect(pic, MOSS_DARK.darkened(0.45))
	draw_rect(Rect2(pic.position, Vector2(pic.size.x, 1)), col.darkened(0.6))
	draw_rect(Rect2(pic.position + Vector2(0, pic.size.y - 1), Vector2(pic.size.x, 1)), col.darkened(0.6))
	_card_icon(d, c, pic)
	var under := "%s %d" % ["READIED" if id.begins_with("ready:") else String(t["group"]).to_upper(), d.steps_of(id)]
	Pal.text(self, r.position + Vector2(5, 59), under, col.darkened(0.6 if no else 0.1))
	if t.get("walk", false) and not id.begins_with("ready:"):
		# Cast while he walks: a boot.
		var at := Vector2(r.position.x + 9 + ceilf(Pal.width(under)), r.position.y + 58)
		for y in BOOT.size():
			for bx in BOOT[y].length():
				if BOOT[y][bx] == "#":
					draw_rect(Rect2(at + Vector2(bx, y), Vector2.ONE), LEAF.darkened(0.5) if no else LEAF_LIGHT)
	if d.cost(id) > 0:
		var st := str(d.cost(id))
		Pal.text(self, Vector2(r.end.x - 4 - Pal.width(st), r.position.y + 59), st, LEAF.darkened(0.5) if no else LEAF)


func _card_shape(r: Rect2, col: Color) -> void:
	Pal.cover(self, r)
	draw_rect(Rect2(r.position + Vector2(1, 0), r.size - Vector2(2, 0)), col)
	draw_rect(Rect2(r.position + Vector2(0, 1), r.size - Vector2(0, 2)), col)


## A drop: a "hand" card's picture, coloured as its flame.
const DROP := ["...#...", "...#...", "..###..", "..###..", ".#####.", "#######", "#######", "#######", ".#####."]
func _card_icon(d: CardDuel, c: Dictionary, r: Rect2) -> void:
	var t := CardDuel.data(c)
	if t.has("coat"):
		var sc := 3.0 if r.size.x > 30.0 else 1.0
		var at := (r.get_center() - Vector2(3.5, 4.5) * sc).round()
		for y in DROP.size():
			for x in 7:
				if DROP[y][x] == "#":
					draw_rect(Rect2(at + Vector2(x, y) * sc, Vector2(sc, sc)), Color(Acts.BURNS[t["coat"]]["col"]))
		return
	if t.has("pic"):
		_beetle(t, r)
		return
	if t.get("form", "") == "drake":
		# The drake's head.
		var path := String(Acts.DUEL_UNITS["druid"]["art"])
		var sc := 3.0 if r.size.x > 30.0 else 1.0
		var pose := RigArt.pose(path, "", 0.0)
		pose["head"]["part"] = "drake_head"
		RigArt.draw(self, path, Transform2D(0.0, Vector2(sc, sc), 0.0, (r.get_center() - Vector2(1, 0) * sc).round()), {"pose": pose, "only": ["head"]})
		return
	if t.has("area"):
		var mid := r.get_center().round()
		DuelView.draw_area(self, mid, 16.0 if r.size.x > 30.0 else 8.0, t["area"], 0.0, 7)
		return
	var his := d.item_key("right") if d.druid.is_empty() else String(d.druid["gear"]["right"][0])
	_icon(String(t["item"]) if t.has("item") else his, r)


## The beast whose card t is as its picture: CHARGE with lines behind it,
## SPIT with what it spits, the drake's smaller (it's longer).
func _beetle(t: Dictionary, r: Rect2) -> void:
	var drake: bool = Acts.FULL_DRAKE["cards"].any(func(k): return Acts.CARDS[k] == t)
	var path := String(Acts.DUEL_UNITS["drake" if drake else "beetle"]["art"])
	var sc := (1.5 if drake else 2.5) if r.size.x > 30.0 else (0.5 if drake else 1.0)
	var at := r.get_center().round() - Vector2(2, 0) * sc
	var does := String(t.get("does", ""))
	if does == "charge":
		at.x += 4 * sc
		for i in 3:
			draw_rect(Rect2(at + Vector2(-13.0 - 2.0 * (i % 2), 3.0 * (i - 1)) * sc, Vector2(5.0 * sc, 1)), MOSS)
	elif does == "spit":
		at.x -= 4 * sc
		draw_circle(at + Vector2(15, 0) * sc, 1.5 * sc, Color(Acts.SHOTS["spit"]["col"]))
	RigArt.draw(self, path, Transform2D(0.0, Vector2(sc, sc), 0.0, at), {"pose": RigArt.pose(path, String(t["pic"][0]), float(t["pic"][1]))})


## A button; `under` is a second, dimmer line below the label.
func _button(r: Rect2, label: String, col: Color, picked := false, under := "") -> void:
	draw_rect(r, Pal.BG)
	Pal.cover(self, r)
	var edge_col := col if picked else Pal.DARK
	if main.cards:
		edge_col = LEAF if picked else MOSS_DARK
	draw_rect(r.grow(-0.5), edge_col, false)
	var y: float = round(r.size.y / 2.0) - (5.0 if under != "" else 2.0)
	Pal.text(self, r.position + Vector2(round((r.size.x - Pal.width(label)) / 2.0), y), label, col)
	if under != "":
		Pal.text(self, r.position + Vector2(round((r.size.x - Pal.width(under)) / 2.0), y + 6.0), under, Pal.DIM)


func _result(d: Duel) -> void:
	var r: Rect2 = main.VIEW
	if main.summed():
		_summary(d as CardDuel)
		return
	draw_rect(Rect2(r.position.x, 80, r.size.x, 40), Color(0, 0, 0, 0.85))
	var s: String = Acts.SLAIN["boss"] if d.result == "win" else "YOU FALL"
	var w := Pal.width(s, 2)
	var mid := r.get_center().x
	Pal.text(self, Vector2(mid - w / 2.0, 88), s, Pal.INK if d.result == "win" else Pal.DANGER, 2)
	Pal.text(self, Vector2(mid - Pal.width("SPACE") / 2.0, 104), "SPACE", Pal.DIM)


## He's died on a run: YOU FALL, how far he got, and what next.
func _summary(d: CardDuel) -> void:
	var r: Rect2 = main.VIEW
	var mid := r.get_center().x
	var top := r.position.y + r.size.y / 2.0 - 78.0
	draw_rect(Rect2(r.position.x, top - 8, r.size.x, 170), Color(0, 0, 0, 0.88))
	var s := "YOU FALL"
	Pal.text(self, Vector2(round(mid - Pal.width(s, 2) / 2.0), top), s, Pal.DANGER, 2)
	var c: String = Acts.CLASSES[main.klass]["name"]
	Pal.text(self, Vector2(round(mid - Pal.width(c) / 2.0), top + 18), c, Pal.DIM)
	var y := top + 32
	for row in d.summary():
		Pal.text(self, Vector2(mid - 56, y), row[0], Pal.DIM)
		var n := str(row[1])
		Pal.text(self, Vector2(mid + 56 - Pal.width(n), y), n, Pal.INK)
		y += 9
	for b in main.end_buttons():
		_button(b[0], b[2], LEAF if b[1] == "end:retry" else Pal.DIM)


## Words in the middle of the view, over the fight: up, a while, and away.
func _message(d: Duel) -> void:
	if d.message.is_empty():
		return
	var t := float(d.message["t"])
	var a := minf(t / float(Acts.SLAIN["in"]), 1.0)
	a = minf(a, (float(Acts.SLAIN["in"]) + float(Acts.SLAIN["stay"]) + float(Acts.SLAIN["out"]) - t) / float(Acts.SLAIN["out"]))
	a = clampf(a, 0.0, 1.0)
	var r: Rect2 = main.VIEW
	for i in 4:  # (soft at its top and bottom)
		draw_rect(Rect2(r.position.x, 84 + i * 2, r.size.x, 36 - i * 4), Color(0, 0, 0, 0.3 * a))
	var s := String(d.message["s"])
	var big := 2 if Pal.width(s, 2) <= r.size.x - 8 else 1
	Pal.text(self, Vector2(r.get_center().x - Pal.width(s, big) / 2.0, 102 - 5 * big), s, Color(Pal.INK, a), big)


## TESTING: the card he has, its list of the others when it's open.
func _picker(d: CardDuel) -> void:
	if not d.testing:
		return
	var list: Array = main.pick_buttons()
	for b in list:
		if b[1] == "pick panel":
			var pr: Rect2 = b[0]
			draw_rect(pr.grow(1.0), Pal.BG)
			draw_line(Vector2(pr.get_center().x, pr.position.y), Vector2(pr.get_center().x, pr.end.y), MOSS_DARK)
			draw_rect(pr.grow(0.5), LEAF, false)
			Pal.cover(self, pr.grow(1.0))  # (the card's text under it)
	for b in list:
		var id: String = b[1]
		var r: Rect2 = b[0]
		if id == "pick":
			_button(r, b[2], LEAF_LIGHT if main.pick_open else Pal.INK, main.pick_open)
			for i in 3:
				draw_rect(Rect2(r.end.x - 9 + i, r.get_center().y - 1 + i, 5 - 2 * i, 1), LEAF)
			continue
		if id.begins_with("pick sec:"):
			var s := id.trim_prefix("pick sec:")
			var open: bool = main.pick_sec == s
			if open:
				draw_rect(r.grow(-0.5), Color(MOSS_DARK, 0.9))
				for i in 3:
					draw_rect(Rect2(r.end.x - 7 + i, r.get_center().y - 2 + i, 1, 5 - 2 * i), LEAF)
			Pal.text(self, r.position + Vector2(5.0, round(r.size.y / 2.0) - 2.0), s, LEAF_LIGHT if open else LEAF)
			continue
		if not id.begins_with("pick:"):
			continue
		var k := id.trim_prefix("pick:")
		var col: Color = GROUP_COL[Acts.CARDS[k]["group"]]
		var on: bool = k == d.picked[d.hero_kind()]
		if on:
			draw_rect(r.grow(-0.5), Color(col, 0.35))
		Pal.text(self, r.position + Vector2(11.0, round(r.size.y / 2.0) - 2.0), b[2], col.lightened(0.3) if on else col)


const ICON_W := 48.0  # px an item's picture on its gear screen line


func _gear() -> void:
	Pal.text(self, Vector2(52 - Pal.width("LEFT") / 2.0, 42), "LEFT", Pal.DIM)
	Pal.text(self, Vector2(332 - Pal.width("RIGHT") / 2.0, 42), "RIGHT", Pal.DIM)
	var sel: String = "slot:" + main.slot
	var held := String(main.slot)
	var in_slot: String = main.gear[held.left(-1)][int(held.right(1))]
	var list: Rect2 = main.LIST
	# The list first, then what's past its top and bottom covered.
	for b in main.gear_buttons():
		var id: String = b[1]
		var r: Rect2 = b[0]
		if id == "head:":
			Pal.text(self, Vector2(r.position.x + 2, r.position.y + 4), String(b[2]), Pal.DIM)
		elif id.begins_with("item:"):
			var on := id == "item:" + in_slot
			var over: bool = r.has_point(main.hover) and list.has_point(main.hover)
			var line := Rect2(r.position.x, r.position.y + 1, r.size.x, r.size.y - 2)
			draw_rect(line.grow(-0.5), Pal.INK if on else (Pal.DIM if over else Pal.DARK), false)
			_icon(String(b[2]), Rect2(line.position, Vector2(ICON_W, line.size.y)), true)
			Pal.text(self, Vector2(line.position.x + ICON_W + 4, line.position.y + floorf(line.size.y / 2.0) - 3), Acts.ITEMS[b[2]]["name"], Pal.INK if on else Pal.DIM)
	draw_rect(Rect2(list.position.x - 12, 0, list.size.x + 24, list.position.y), Pal.BG)
	draw_rect(Rect2(list.position.x - 12, list.end.y, list.size.x + 24, 216 - list.end.y), Pal.BG)
	draw_rect(Rect2(list.position.x - 3, list.position.y, 1, list.size.y), Pal.DARK)
	draw_rect(Rect2(list.end.x + 2, list.position.y, 1, list.size.y), Pal.DARK)
	var most: float = main.gear_scroll_max()
	if most > 0.0:
		var bar := list.size.y * list.size.y / (list.size.y + most)
		draw_rect(Rect2(list.end.x + 2, roundf(list.position.y + (list.size.y - bar) * main.gear_scroll / most), 1, roundf(bar)), Pal.DIM)
	for b in main.gear_buttons():
		var id: String = b[1]
		var r: Rect2 = b[0]
		if id.begins_with("slot:"):
			var on := id == sel
			var over: bool = r.has_point(main.hover)
			draw_rect(r, Pal.BG)
			draw_rect(r.grow(-0.5), Pal.INK if on else (Pal.DIM if over else Pal.DARK), false)
			_icon(String(b[2]), r)
		elif not id.begins_with("item:") and id != "head:":
			_button(r, b[2], Pal.INK if b[1] != "back" else Pal.DIM, b[1] == "fight")


## Item th drawn in r from the hero's puppet, as big as whole pixels let
## it fit; long ones (over 14 px) lie corner to corner, unless flat (then
## tall ones lie on their side: _icon_lying).
func _icon(th: String, r: Rect2, flat := false) -> void:
	var it: Dictionary = Acts.ITEMS[th]
	var path := String(Acts.DUEL_UNITS["druid" if main.cards and main.mode == "duel" else "hero"]["art"])
	var only := []
	for n in it["nodes"]:
		only.append(Duel.node_of(n, it, "right"))
	var pose := {}
	for n in it.get("look", {}):
		pose[n] = {"part": it["look"][n]}
	var room := r.size.x - 6.0
	var ang := 0.0
	var box := _icon_box(path, only, pose, Transform2D.IDENTITY)
	if box.size.x > 14.0 and not flat:
		ang = -PI / 4.0
		box = _icon_box(path, only, pose, Transform2D(ang, Vector2.ZERO))
	elif flat and box.size.y > box.size.x:
		_icon_lying(path, only, pose, r)
		return
	var sc := clampf(floorf(minf(room / box.size.x, (r.size.y - 6.0) / box.size.y)), 1.0, 3.0)
	var t := Transform2D(ang, Vector2(sc, sc), 0.0, Vector2.ZERO)
	box = _icon_box(path, only, pose, t)
	t.origin = (r.get_center() - box.get_center()).round()
	RigArt.draw(self, path, Transform2D.IDENTITY, {"only": only, "pose": pose, "world": {"hand_r": t, "hand_l": t}})


## A tall item (a bow) drawn flat in r: on its side, a quarter turn (which
## keeps its pixels square), its arrow as it is, along it, below.
func _icon_lying(path: String, only: Array, pose: Dictionary, r: Rect2) -> void:
	var bow := []
	var arrow := []
	for n in only:
		(arrow if "arrow" in String(n) else bow).append(n)
	var sc := 1.0
	var t := Transform2D()
	var b1 := Rect2()
	var a1 := Rect2()
	var w := 0.0
	var h := 0.0
	for i in 2:  # (sized at 1, then at the size that fits)
		t = Transform2D(-PI / 2.0, Vector2(sc, sc), 0.0, Vector2.ZERO)
		b1 = _icon_box(path, bow, pose, t)
		a1 = _icon_box(path, arrow, pose, Transform2D(0.0, Vector2(sc, sc), 0.0, Vector2.ZERO)) if not arrow.is_empty() else Rect2()
		w = maxf(b1.size.x, a1.size.x)
		h = b1.size.y + (a1.size.y + sc if not arrow.is_empty() else 0.0)
		if i == 0:
			sc = clampf(floorf(minf((r.size.x - 6.0) / w, (r.size.y - 6.0) / h)), 1.0, 3.0)
	var top := (r.get_center() - Vector2(w, h) / 2.0).round()
	t.origin = (Vector2(top.x + (w - b1.size.x) / 2.0, top.y) - b1.position).round()
	RigArt.draw(self, path, Transform2D.IDENTITY, {"only": bow, "pose": pose, "world": {"hand_r": t, "hand_l": t}})
	if not arrow.is_empty():
		var u := Transform2D(0.0, Vector2(sc, sc), 0.0, (Vector2(top.x + (w - a1.size.x) / 2.0, top.y + b1.size.y + sc) - a1.position).round())
		RigArt.draw(self, path, Transform2D.IDENTITY, {"only": arrow, "pose": pose, "world": {"hand_r": u, "hand_l": u}})


## The box an icon's shapes cover, its hand placed by t.
func _icon_box(path: String, only: Array, pose: Dictionary, t: Transform2D) -> Rect2:
	var box := Rect2()
	var first := true
	for e in RigArt.geometry(path, Transform2D.IDENTITY, {"only": only, "pose": pose, "world": {"hand_r": t, "hand_l": t}}):
		for poly in e["polys"]:
			for q in poly:
				if first:
					box = Rect2(q, Vector2.ZERO)
					first = false
				else:
					box = box.expand(q)
	return box


## SETTINGS: a screen of its own, over everything. A row's name on the left,
## its choices on the right, the one made lit; under FONT a line in it.
func _settings() -> void:
	var s: Vector2 = main.screen()
	draw_rect(Rect2(Vector2.ZERO, s), Pal.BG)
	Pal.cover(self, Rect2(Vector2.ZERO, s))
	var t := "SETTINGS"
	Pal.text(self, Vector2(round((s.x - Pal.width(t, 2)) / 2.0), 8), t, Pal.INK, 2)
	for b in main.settings_buttons():
		var id: String = b[1]
		var r: Rect2 = b[0]
		if id == "sample":
			Pal.text(self, r.position, "OAKEN SHIELD  ENTANGLING ROOTS  SWING 11" if r.size.x > 220.0 else "OAKEN SHIELD  SWING 11", Pal.DIM)
			continue
		if id.begins_with("head:"):
			Pal.text(self, r.position + Vector2(0, 5 if r.size.y > 12.0 else 1), b[2], LEAF)
			continue
		var on: bool = main.set_on(id)
		_button(r, b[2], Pal.INK if on or id in ["back", "menu"] else Pal.DIM, on)


## TUTORIAL: what to do now, over the top of the view (a line on what the
## WALK picked does, on the ways to walk), and its buttons (lit: the WALK).
func _tutorial() -> void:
	var r: Rect2 = main.tut_box()
	draw_rect(r, Color(Pal.BG, 0.85))
	draw_rect(r, Pal.DARK, false)
	var lines: Array = main.tutorial_lines()
	var said: int = _wrap(main.tutorial.say(main.touch), main.TUT_AT.size.x - 8.0).size()
	for j in lines.size():
		Pal.text(self, r.position + Vector2(4, 3 + 8 * j), lines[j], LEAF if j >= said else Pal.INK)
	for b in main.tutorial_buttons():
		var id: String = b[1]
		var on: bool = id == "tutwalk:" + main.walk or id == "tutspell:" + main.tutorial.spell
		_button(b[0], b[2], Pal.INK if on or id == "tut:next" else Pal.DIM, on)
		if id.begins_with("tutspell:") and main.tutorial.practised.has(id.trim_prefix("tutspell:")):
			# (practised: a tick at its right end)
			var at: Vector2 = b[0].position + Vector2(b[0].size.x - 9, 9)
			for q in [Vector2(0, 0), Vector2(1, 1), Vector2(2, 2), Vector2(3, 1), Vector2(4, 0), Vector2(5, -1), Vector2(6, -2)]:
				draw_rect(Rect2(at + q, Vector2(1, 1)), LEAF)


## The class pick before a run (the one Space starts lit).
func _classes() -> void:
	var t := "CLASS"
	var s: Vector2 = main.screen()
	Pal.text(self, Vector2(round((s.x - Pal.width(t, 2)) / 2.0), 16 + (s.y - 216.0) / 2.0), t, Pal.INK, 2)
	for b in main.class_buttons():
		var on: bool = b[1] == "class:" + main.klass
		_button(b[0], b[2], LEAF if on else (Pal.INK if b[1] == "back" else Pal.DIM), on)


## TESTING's toggles before it starts, each lit when on.
func _test() -> void:
	var t := "TESTING"
	var s: Vector2 = main.screen()
	Pal.text(self, Vector2(round((s.x - Pal.width(t, 2)) / 2.0), 16 + (s.y - 216.0) / 2.0), t, Pal.INK, 2)
	for b in main.test_buttons():
		var on: bool = main.test_on(b[1])
		_button(b[0], b[2], LEAF if b[1] == "test:start" else (Pal.INK if on or b[1] == "back" else Pal.DIM), on)


func _title() -> void:
	for b in main.title_buttons():
		var col := Pal.DIM
		if b[1] == "cards":
			col = LEAF
		elif b[1] == "update" and main.update_state in ["new", "downloading", "ready", "download_failed"]:
			col = Pal.INK
		_button(b[0], b[2], col)
	Pal.text(self, Vector2(4, main.screen().y - 13), "V" + Update.current(), Pal.DARK.lightened(0.2))


func _px(p: Vector2) -> Vector2:
	return Vector2(round(p.x), round(p.y))
