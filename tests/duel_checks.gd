extends RefCounted
## The duel's rules, checked headless (run by smoke.gd).

var fails := 0


func check(ok: bool, name: String, info := "") -> void:
	if ok:
		print("  ok   ", name)
	else:
		fails += 1
		print("  FAIL ", name, "  ", info)


func run() -> int:
	print("the duel")
	_puppets()
	_blade_hits()
	_hero()
	_bodies()
	_foes()
	_ranges()
	_rooms()
	_stealth()
	_whole()
	return fails


## The hero standing at p, facing the knight, doing nothing for n steps.
func _still(d: Duel, n: int) -> void:
	d.hero.cur = {"k": "wait", "label": "", "b": 0, "hit": false, "steps": []}
	for i in n:
		d.hero.cur["steps"].append({"ph": "wait"})


## Plays the knight's attack k through; returns the hero's health lost.
func _take(d: Duel, k: String) -> int:
	var hp := d.hero.hp
	d.knight.ang = (d.hero.pos - d.knight.pos).angle()
	d.start_attack(k)
	var n: int = d.knight.cur["steps"].size()
	if d.hero.idle():
		_still(d, n)
	for i in n:
		d.step()
	return hp - d.hero.hp


func _puppets() -> void:
	for k in ["knight", "hero"]:
		var path := String(Acts.DUEL_UNITS[k]["art"])
		check(not RigArt.get_rig(path).is_empty(), "the %s puppet loads" % k)
	var path := String(Acts.DUEL_UNITS["knight"]["art"])
	for a in ["sweep", "backhand", "overhead"]:
		var at: Dictionary = Acts.KNIGHT[a]
		check(RigArt.frames(path, a) == int(at["wind"]) + int(at["swing"]) + int(at["rec"]) + 1, "the %s clip has a frame a step" % a)
	var hp_art := String(Acts.DUEL_UNITS["hero"]["art"])
	for th in Acts.ITEMS:
		var it: Dictionary = Acts.ITEMS[th]
		if it.has("split"):
			continue
		var beast := ""  # (a beast's own: its puppet's)
		for b in Acts.BEASTS:
			if Acts.BEASTS[b]["jaws"] == th:
				beast = b
		var beetle := beast != ""
		var art := String(Acts.DUEL_UNITS[beast]["art"]) if beetle else hp_art
		check(beetle or RigArt.frames(art, String(it["key"]) + "_hold") == 1, "the hero can hold the %s" % th)
		if it.has("two"):
			check(RigArt.frames(hp_art, String(it["key"]) + "2_hold") == 1, "the hero can hold the %s in two hands" % th)
		var moves: Dictionary = it["does"].duplicate()
		for o in it.get("two", {}):
			moves["two " + o] = it["two"][o]
		for o in moves:
			var at: Dictionary = moves[o]
			var n := 1
			if at.has("wind"):
				n = int(at["wind"]) + int(at["swing"]) + int(at["rec"])
			elif at.has("reload"):
				n = int(at["reload"])
			check(RigArt.frames(art, String(at["clip"])) == n + 1, "the %s's %s clip has a frame a step" % [th, o])
	var d := Duel.new(1)
	# All of it, in every step it can hit and on his shoulder.
	for c in ["sweep", "backhand"]:
		for i in range(int(Acts.KNIGHT[c]["wind"]), int(Acts.KNIGHT[c]["wind"]) + int(Acts.KNIGHT[c]["swing"]) + 1):
			check(RigArt.pose(path, c, i)["blade"]["part"] == "blade", "%s: the whole blade at step %d" % [c, i])
	check(d.rest(d.knight)["blade"]["part"] == "blade", "the knight rests his sword on his shoulder")
	var poly: PackedVector2Array = d.blade(d.knight, RigArt.pose(path, "sweep", 8.0), Vector2.ZERO, 0.0)[0]
	var far := 0.0
	for q in poly:
		far = maxf(far, q.length())
	check(far > 38.0 and far < 50.0, "the greatsword's blade is its real length", str(far))
	var mid := RigArt.pose(path, "sweep", 5.5)
	var a5 := float(RigArt.pose(path, "sweep", 5.0)["grip"]["rot"])
	var a6 := float(RigArt.pose(path, "sweep", 6.0)["grip"]["rot"])
	check(is_equal_approx(float(mid["grip"]["rot"]), (a5 + a6) / 2.0), "between steps the clip is part way")
	check(String(RigArt.pose(path, "overhead", 3.0)["blade"]["part"]) != "blade", "raised overhead, the blade is seen short")


func _blade_hits() -> void:
	# Beside him, inside the sweep: hit once (not once a step).
	var d := Duel.new(1)
	d.hero.pos = d.knight.pos + Vector2(-26, 10)
	var lost := _take(d, "sweep")
	check(lost == int(Acts.KNIGHT["sweep"]["dmg"]), "the sweep hits a hero beside him, once", str(lost))
	# Out past the blade's tip: missed.
	d = Duel.new(1)
	d.hero.pos = d.knight.pos + Vector2(-60, 0)
	d.knight.ang = PI
	d.start_attack("sweep")
	_still(d, 12)
	var hp := d.hero.hp
	for i in 10:
		d.step()
	check(d.hero.hp == hp, "past the blade's tip, missed")
	# The overhead only hits ahead of him, not to the side.
	d = Duel.new(1)
	d.hero.pos = d.knight.pos + Vector2(-34, 0)
	check(_take(d, "overhead") == int(Acts.KNIGHT["overhead"]["dmg"]), "the overhead hits straight ahead")
	d = Duel.new(1)
	d.hero.pos = d.knight.pos + Vector2(-24, 18)
	var aim := (d.hero.pos - d.knight.pos).angle()
	d.knight.ang = aim + 0.9  # turned well away
	d.start_attack("overhead")
	d.knight.cur["steps"] = d.knight.cur["steps"].map(func(s):
		var e: Dictionary = s.duplicate()
		e.erase("track")
		return e)
	_still(d, 12)
	hp = d.hero.hp
	for i in 12:
		d.step()
	check(d.hero.hp == hp, "the overhead misses a hero off to his side")
	# Raised, the overhead's blade doesn't hit, even over the hero.
	d = Duel.new(1)
	d.hero.pos = d.knight.pos + Vector2(14, 0)  # behind him, where it's raised
	d.knight.ang = PI
	d.start_attack("overhead")
	d.knight.cur["steps"] = d.knight.cur["steps"].slice(0, 6)
	_still(d, 6)
	hp = d.hero.hp
	for i in 6:
		d.step()
	check(d.hero.hp == hp, "the raised blade doesn't hit")
	# A fast blade can't skip past: a whole sweep in one step still hits.
	d = Duel.new(1)
	d.hero.pos = d.knight.pos + Vector2(-30, 0)
	d.knight.ang = PI
	d.knight.cur = {"k": "test", "label": "", "b": 0, "hit": false, "steps": [
		{"ph": "act", "clip": "sweep", "frame": 3}, {"ph": "act", "clip": "sweep", "frame": 8, "live": true, "dmg": 10}]}
	_still(d, 2)
	d.step()
	d.step()
	check(d.hero.hp == d.hero.max_hp - 10, "a swing between two far apart steps still hits what it passes")


func _hero() -> void:
	# Rolling through the swing on the safe steps: no hit.
	var d := Duel.new(1)
	d.hero.pos = d.knight.pos + Vector2(-30, 0)
	d.knight.ang = PI
	d.start_attack("sweep")
	for i in 3:  # the wind-up
		_still(d, 1)
		d.step()
	check(d.plan("roll", d.hero.pos + Vector2(0, -50)), "the hero can roll")
	var hp := d.hero.hp
	d.step()
	d.step()
	check(d.hero.hp == hp, "rolling, the first steps are safe")
	# Waiting there instead: hit.
	d = Duel.new(1)
	d.hero.pos = d.knight.pos + Vector2(-30, 0)
	check(_take(d, "sweep") > 0, "standing there instead, hit")
	# Stamina: paid, and not enough means no.
	d = Duel.new(1)
	var st := d.stamina
	d.plan("roll", d.hero.pos + Vector2(20, 0))
	check(d.stamina == st - d.cost("roll"), "a roll costs stamina")
	d = Duel.new(1)
	d.stamina = d.cost("right:heavy") - 1
	check(not d.plan("right:heavy", d.knight.pos) and d.wiggle.has("stamina"), "too little stamina: no, and the bar wiggles")
	# The hero's swing hits the knight, once.
	d = Duel.new(1)
	d.hero.pos = d.knight.pos + Vector2(-14, 0)
	d.knight.cur = {"k": "wait", "label": "", "b": 0, "hit": false, "steps": []}
	for i in 12:
		d.knight.cur["steps"].append({"ph": "wait"})
	d.plan("right:light", d.knight.pos)
	for i in 7:
		d.step()
	check(d.knight.hp == d.knight.max_hp - int(Acts.ITEMS["longsword"]["does"]["light"]["dmg"]), "the light attack hits the knight once", str(d.knight.max_hp - d.knight.hp))
	# A bite of FRUIT: the health comes back after it, over steps; there are
	# only so many bites.
	d = Duel.new(1)
	d.hero.hp = 20
	d.knight.pos = Vector2(360, 160)
	check(d.bites == int(Acts.HERO["fruit"]) * int(Acts.HERO["bites"]), "he starts with his FRUIT's bites")
	d.plan("flask", d.hero.pos)
	var back := d.hero.max_hp * int(Acts.HERO["bite"]) / 100
	for i in int(Acts.HERO["drink"]) + 1:
		d.knight.cur = {"k": "wait", "label": "", "b": 0, "hit": false, "steps": [{"ph": "wait"}]}
		d.step()
	check(d.hero.hp > 20 and d.hero.hp < 20 + back and d.hero.idle(), "the bite eaten: some back, he's free", str(d.hero.hp))
	for i in int(Acts.HERO["fill"]):
		d.knight.cur = {"k": "wait", "label": "", "b": 0, "hit": false, "steps": [{"ph": "wait"}]}
		d.step()
	check(d.hero.hp == 20 + back and d.bites == int(Acts.HERO["fruit"]) * int(Acts.HERO["bites"]) - 1, "then all of it", str(d.hero.hp))
	d.bites = 0
	check(not d.plan("flask", d.hero.pos), "no bites left: no")
	# GUARD on, facing the swing: no damage, whatever he's doing. Turned
	# away: hit.
	for away in [false, true]:
		d = Duel.new(1)
		d.hero.pos = d.knight.pos + Vector2(-30, 0)
		d.knight.ang = PI
		d.start_attack("sweep")
		check(d.toggle_guard() and d.guard, "GUARD goes on")
		d.hero.ang = PI if away else 0.0
		hp = d.hero.hp
		for i in d.knight.cur["steps"].size():
			if d.hero.idle():
				_still(d, 1)
			d.step()
		if away:
			check(d.hero.hp < hp, "guarding the wrong way, hit")
		else:
			check(d.hero.hp == hp, "guarding toward the swing, no damage", str(hp - d.hero.hp))
	# From any distance he's hit at, either way round.
	for k in ["sweep", "backhand"]:
		for dist in range(16, 46, 2):
			for away in [false, true]:
				d = Duel.new(1)
				d.hero.pos = d.knight.pos + Vector2(-dist, 0)
				d.knight.ang = PI
				d.start_attack(k)
				d.toggle_guard()
				d.hero.ang = PI if away else 0.0
				hp = d.hero.hp
				for i in d.knight.cur["steps"].size():
					if d.hero.idle():
						_still(d, 1)
					d.step()
				check((d.hero.hp < hp) == away, "a %s from %d px, guarding %s" % [k, dist, "the wrong way: hit" if away else "toward it: blocked"])
	# An attack drops the guard, but a pike's LIGHT keeps it (and the shield
	# still blocks mid-thrust). Stamina comes back slower; a roll drops it.
	d = _armed("kite shield", "longsword")
	d.toggle_guard()
	d.plan("right:light", d.knight.pos)
	check(not d.guard, "a longsword attack drops GUARD")
	d = _armed("kite shield", "pike")
	d.toggle_guard()
	d.plan("right:heavy", d.knight.pos)
	check(not d.guard, "a pike's HEAVY drops GUARD")
	# A LIGHT steps forward a little; a pike's, with GUARD up, doesn't.
	d = _armed("kite shield", "longsword")
	var p0 := d.hero.pos
	d.plan("right:light", d.knight.pos)
	_until_free(d)
	check(is_equal_approx(d.hero.pos.distance_to(p0), 10.0), "a longsword LIGHT steps 10 px forward", str(d.hero.pos - p0))
	d = _armed("kite shield", "pike")
	p0 = d.hero.pos
	d.plan("right:light", d.knight.pos)
	_until_free(d)
	check(is_equal_approx(d.hero.pos.distance_to(p0), 4.0), "a pike LIGHT, no GUARD: 4 px forward", str(d.hero.pos - p0))
	d = _armed("kite shield", "pike")
	p0 = d.hero.pos
	d.toggle_guard()
	d.plan("right:light", d.knight.pos)
	_until_free(d)
	check(d.hero.pos == p0, "a pike LIGHT with GUARD up: stays put", str(d.hero.pos - p0))
	d = _armed("kite shield", "pike")
	d.hero.pos = d.knight.pos + Vector2(-30, 0)
	d.hero.ang = 0.0
	d.knight.ang = PI
	d.start_attack("sweep")
	d.toggle_guard()
	hp = d.hero.hp
	for i in d.knight.cur["steps"].size():
		if d.hero.idle():
			d.plan("right:light", d.knight.pos)
		d.step()
	check(d.guard, "a pike's LIGHT keeps GUARD on")
	check(d.hero.hp == hp, "thrusting with the guard up, the shield still blocks", str(hp - d.hero.hp))
	d.toggle_guard()
	d.toggle_guard()
	_until_free(d)
	d.stamina = 50
	_still(d, 1)
	d.step()
	check(d.stamina == 50 + int(Acts.HERO["guard_back"]), "guarding, stamina comes back slower", str(d.stamina))
	d.plan("roll", d.hero.pos + Vector2(-20, 0))
	check(not d.guard, "a roll drops GUARD")
	# Walking and waiting keep it; anything else drops it.
	for k in ["move", "wait", "flask", "left:swap"]:
		d = _armed("kite shield", "pike")
		d.toggle_guard()
		d.plan(k, d.hero.pos + Vector2(-20, 0))
		var keeps: bool = k in ["move", "wait"]
		check(d.guard == keeps, "%s %s GUARD" % [k, "keeps" if keeps else "drops"])
	d = _armed("crossbow", "longsword")
	check(not d.toggle_guard() and d.wiggle.has("guard"), "nothing to block with: GUARD wiggles")
	# LOCK: picked by where you tap; shots aim at it wherever you point,
	# swings where you point; walking, he faces it.
	d = _armed("longsword", "staff")
	var dummy := d._add("knight", d.hero.pos + Vector2(0, 60), 0.0)
	dummy.side = "enemy"
	check(d.enemy_at(d.knight.pos + Vector2(3, 0)) == d.knight and d.enemy_at(dummy.pos) == dummy, "a tap on an enemy picks it")
	check(d.enemy_at(d.hero.pos) == null, "a tap off them picks nothing")
	d.target = dummy
	var b := d.shape("right:bolt", d.hero.pos + Vector2(50, 0))
	check(is_equal_approx(float(b["steps"][0]["face"]), (dummy.pos - d.hero.pos).angle()), "locked on to the other: a shot aims at it")
	d.target = d.knight
	var a := d.shape("right:bolt", d.hero.pos + Vector2(0, -50))
	check(is_equal_approx(float(a["steps"][0]["face"]), (d.knight.pos - d.hero.pos).angle()), "locked on: a shot aims at him")
	var sw := d.shape("left:light", d.hero.pos + Vector2(0, -50))
	check(is_equal_approx(float(sw["steps"][0]["face"]), (d.knight.pos - d.hero.pos).angle()), "locked on: a swing aims at him too")
	d.plan("move", d.hero.pos + Vector2(0, 30))
	d.step()
	check(absf(angle_difference(d.hero.ang, (d.knight.pos - d.hero.pos).angle())) < 0.01, "locked on: walking, he faces him")
	dummy.hp = 0
	d.target = dummy
	d.step()
	check(d.target == null, "the one locked on to dies: LOCK lets go")
	_gear()
	# A walk stops when the knight starts an attack.
	d = Duel.new(1)
	d.hero.pos = d.knight.pos + Vector2(-60, 0)
	d.plan("move", d.hero.pos + Vector2(-100, 0))
	d.knight.ang = PI
	d.start_attack("sweep")
	d.knight.cur["b"] = 0
	d.step()
	check(d.hero.idle(), "a walk stops when the knight starts a swing")


func _bodies() -> void:
	var d := Duel.new(1)
	d.hero.pos = d.knight.pos + Vector2(-30, 0)
	d.plan("move", d.knight.pos)
	for i in 10:
		d.knight.cur = {"k": "wait", "label": "", "b": 0, "hit": false, "steps": [{"ph": "wait"}]}
		d.step()
	check(d.hero.pos.distance_to(d.knight.pos) >= Duel._radius(d.hero) + Duel._radius(d.knight) - 0.01, "the hero can't walk through the knight")
	d = Duel.new(1)
	d.hero.pos = d.knight.pos + Vector2(-34, 0)
	d.knight.ang = PI
	d.start_attack("overhead")
	_still(d, 12)
	for i in 12:
		d.step()
	check(d.hero.pos.distance_to(d.knight.pos) >= Duel._radius(d.hero) + Duel._radius(d.knight) - 0.01, "his lunge pushes the hero aside")


## A room of these enemies (Acts.FOES), lined up at x 280.
func _room(ks: Array, gear := {"left": ["kite shield", "staff"], "right": ["longsword", "claymore"]}) -> Duel:
	var room := []
	for i in ks.size():
		room.append({"k": ks[i], "at": Vector2(280, 40 + 40 * i), "a": PI, "aware": true})
	return Duel.new(1, gear, {"area": Acts.ARENA, "start": Vector2(110, 92), "foes": room})


func _foes() -> void:
	for k in ["soldier", "spearman", "archer"]:
		var path := String(Acts.DUEL_UNITS[k]["art"])
		check(not RigArt.get_rig(path).is_empty(), "the %s puppet loads" % k)
		for a in Acts.FOES[k]["attacks"]:
			var at: Dictionary = Acts.FOES[k][a]
			check(RigArt.frames(path, String(at["clip"])) == int(at["wind"]) + int(at["swing"]) + int(at["rec"]) + 1, "the %s's %s clip has a frame a step" % [k, a])
	# A soldier walks in and cuts the hero (standing still).
	var d := _room(["soldier"])
	d.hero.pos = Vector2(200, 40)
	var hp := d.hero.hp
	for i in 60:
		if d.hero.idle():
			_still(d, 1)
		d.step()
	check(d.hero.hp < hp, "a soldier walks in and cuts you", str(hp - d.hero.hp))
	# A spearman's thrust reaches; an archer keeps away and shoots.
	for k in ["spearman", "archer"]:
		d = _room([k])
		d.hero.pos = Vector2(200, 40)
		hp = d.hero.hp
		for i in 80:
			if d.hero.idle():
				_still(d, 1)
			d.step()
		check(d.hero.hp < hp, "a %s hurts you" % k, str(hp - d.hero.hp))
	d = _room(["archer"])
	d.hero.pos = Vector2(260, 40)
	for i in 6:
		_still(d, 1)
		d.step()
	check(d.foes[0].pos.distance_to(d.hero.pos) > 20.0 + 6.0 * 0.5, "an archer backs away from you")
	# Up close it shoves you off, then it's the dagger; away again, the bow.
	d = _room(["archer"])
	var ar: Unit = d.foes[0]
	ar.pos = Vector2(280, 92)
	d.hero.pos = Vector2(266, 92)
	hp = d.hero.hp
	var off := 0.0
	for i in 14:
		_still(d, 1)
		d.step()
		off = maxf(off, d.hero.pos.distance_to(ar.pos))
	check(d.hero.hp < hp and off > 30.0, "an archer shoves you away", "%s %s" % [hp - d.hero.hp, off])
	check(ar.arm == "dagger" and not d.blade(ar, ar.pose, ar.pos, ar.ang).is_empty(), "and draws a dagger")
	hp = d.hero.hp
	for i in 20:
		_still(d, 1)
		d.step()
	check(d.hero.hp < hp, "which it stabs you with")
	d.hero.pos = ar.pos - Vector2(120, 0)
	for i in 12:
		_still(d, 1)
		d.step()
	check(ar.arm == "", "you're off again: its bow")
	ar.arm = "dagger"
	ar.cur = {}
	ar.last = ""
	d.hero.pos = ar.pos - Vector2(90, 0)
	var flew := false
	for i in 8:
		_still(d, 1)
		d.step()
		flew = flew or d.shots.any(func(s): return s["k"] == "thrown dagger")
	check(flew and ar.arm == "", "having thrown the dagger")
	# A shove blocked: no health, but stamina, and he's still pushed.
	d = _room(["archer"])
	ar = d.foes[0]
	ar.pos = Vector2(280, 92)
	d.hero.pos = Vector2(266, 92)
	d.hero.ang = 0.0
	d.toggle_guard()
	for i in 5:
		_still(d, 1)
		d.step()
	check(d.hero.hp == d.hero.max_hp and d.stamina <= d.stamina_max - 25 + 5 * int(Acts.HERO["guard_back"]) and d.hero.pos.x < 250.0,
		"a shove blocked: it takes stamina", "%s %s" % [d.stamina, d.hero.pos])
	# Dead: it falls, away from the blow, and drops its light, which burns on.
	d = _room(["soldier", "soldier"])
	var s1: Unit = d.foes[0]
	s1.pos = Vector2(250, 92)
	s1.ang = PI
	_still_foe(s1, 30)
	d.hero.pos = Vector2(232, 92)
	s1.hp = 1
	d.plan("right:light", s1.pos)
	_until_free(d)
	check(d.bodies.size() == 1 and d.bodies[0]["u"] == s1 and d.dropped.size() == 1, "a dead enemy: a body, and its lantern dropped")
	check(d.burning(d.dropped[0]) == 1.0 and d.settling(), "still burning, while it falls")
	d.fx(2.0)
	check(not d.settling(), "and then it's down")
	var lamp: Dictionary = d.dropped[0]
	lamp["breaks"] = false
	d.step_n += 400
	check(d.burning(lamp) == 1.0, "a lantern that doesn't break burns on")
	lamp["breaks"] = true
	check(d.burning(lamp) == 0.0, "one that did is out")
	lamp["step"] = d.step_n - int(Acts.DROPPED["lands"])
	check(d.burning(lamp) == 1.0 and d.lamp(lamp) == "spill", "after burning where it broke")
	# Enemies don't hurt each other: an archer shooting past a soldier.
	d = _room(["soldier", "archer"])
	d.foes[0].pos = Vector2(240, 40)
	d.foes[1].pos = Vector2(300, 40)
	d.hero.pos = Vector2(160, 40)
	for i in 40:
		_still(d, 1)
		d.step()
	check(d.foes[0].hp == d.foes[0].max_hp, "an enemy's arrow doesn't hurt another enemy")
	# One sweep hits two soldiers.
	d = _room(["soldier", "soldier"], {"left": ["kite shield", "staff"], "right": ["claymore", "longsword"]})
	d.hero.pos = Vector2(200, 92)
	d.foes[0].pos = Vector2(218, 84)
	d.foes[1].pos = Vector2(218, 100)
	for f in d.foes:
		_still_foe(f, 30)
	d.plan("right:light", Vector2(230, 92))
	_until_free(d)
	check(d.foes.all(func(f): return f.hp < f.max_hp), "one sweep hits both soldiers", str(d.foes.map(func(f): return f.hp)))
	# Enough damage staggers a soldier; all dead: won.
	d = _room(["soldier"])
	d.hero.pos = Vector2(262, 40)
	d.foes[0].taken = int(Acts.SOLDIER["poise"]) - 1
	_still_foe(d.foes[0], 30)
	d.plan("right:light", d.foes[0].pos)
	for i in 8:
		d.step()
		if d.foes[0].hp < d.foes[0].max_hp:
			break
	check(String(d.foes[0].cur.get("k", "")) == "stagger", "a soldier staggers")
	d.foes[0].hp = 1
	_still_foe(d.foes[0], 30)
	d.hero.cur = {}
	d.plan("right:light", d.foes[0].pos)
	_until_free(d)
	check(d.result == "win", "every enemy dead: won", d.result)


func _still_foe(f: Unit, n: int) -> void:
	f.cur = {"k": "wait", "label": "", "b": 0, "struck": [], "steps": []}
	for i in n:
		f.cur["steps"].append({"ph": "wait"})


## Shots go their range and no further; the greatbow's is the farthest.
func _ranges() -> void:
	var most := ""
	for k in Acts.SHOTS:
		if most == "" or float(Acts.SHOTS[k]["range"]) > float(Acts.SHOTS[most]["range"]):
			most = k
	check(most.contains("great"), "the greatbow reaches the farthest", most)
	for k in ["arrow", "great arrow", "magic bolt"]:
		var d := _room(["soldier"])  # (off the line, standing still)
		_still_foe(d.foes[0], 60)
		d.hero.pos = Vector2(20, 92)
		d.hero.ang = 0.0
		d._shoot(k, "")
		var start: Vector2 = d.shots[0]["p"]
		var far := 0.0
		for i in 40:
			_still(d, 1)
			d.step()
			if d.shots.is_empty():
				break
			far = Vector2(d.shots[0]["p"]).distance_to(start)
		check(d.shots.is_empty() and far <= float(Acts.SHOTS[k]["range"]) + 0.01, "a %s goes its range, then it's gone" % k, str(far))


## The map: doors, the way round, pillars, sight, aggro, the boss door.
func _rooms() -> void:
	var m: Dictionary = Acts.MAP
	var d := Duel.new(1, Acts.HANDS, m)
	check(d.foes.size() == m["foes"].size() and d.hero.pos == Vector2(m["starts"][0]), "the map starts in the first area")
	for f in d.foes:
		_still_foe(f, 400)
	var a2: Rect2 = m["areas"][1]
	check(not d.can_see(a2.get_center()), "a closed door hides what's past it")
	var ear: Unit = d.foes[2]
	var ear_at := ear.pos
	ear.pos = Vector2(430, 100)
	d.hero.pos = Vector2(340, 100)
	d._hear(ear, 200.0)
	check(ear.heard == Vector2.INF and not ear.aware, "a closed door stops sound")
	ear.pos = ear_at
	# Walking into a door opens it (a step), and on through.
	d.hero.pos = Vector2(330, 100)
	var to := Vector2(a2.position.x + 30, 100)
	check(d.plan("move", to), "walking into the next area")
	var n := 0
	while not d.hero.idle() and n < 60:
		d.step()
		n += 1
	check(d.doors[0]["open"], "walking into a door opens it")
	check(d.hero.pos.distance_to(to) < 1.0, "and on through", str(d.hero.pos))
	check(d.can_see(Vector2(a2.position.x + 50, 90)), "through the open door, seen (near: it's dark in there)")
	# The archer's little room: it shoots out of the slit, and stays in.
	var slit: Unit = d.foes.filter(func(f): return f.holds)[0]
	check(d.route(d.hero, slit.pos + Vector2(12, 0)).size() > 1, "the archer's little room: in, by going round")
	slit.cur = {}
	slit.aware = true
	var shot := 0
	d.hero.pos = Vector2(220, 154)
	for i in 30:
		_still(d, 1)
		d.step()
		shot = maxi(shot, d.shots.filter(func(s): return s["by"] == slit and s["p"].x < 280.0).size())
	check(shot > 0, "it shoots out of its slit")
	d.hero.hp = d.hero.max_hp
	d.hero.pos = Vector2(220, 60)
	for i in 30:
		_still(d, 1)
		d.step()
	check(slit.pos.distance_to(slit.post) < 1.0, "and never comes out for you", str(slit.pos))
	d.hero.hp = d.hero.max_hp
	_still_foe(slit, 400)
	d.hero.pos = to
	d._look()
	# The way round a pillar.
	var pl: Rect2 = m["pillars"][0]
	d.hero.pos = Vector2(pl.position.x - 20, pl.get_center().y)
	var behind := Vector2(pl.end.x + 20, pl.get_center().y)
	d._look()
	check(not d.can_see(behind), "a pillar hides what's behind it")
	check(d.can_see(Vector2(pl.position.x - 20, pl.position.y - 4)), "and not what isn't")
	check(d.plan("move", behind), "walking to behind a pillar")
	n = 0
	while not d.hero.idle() and n < 60:
		d.step()
		n += 1
	check(d.hero.pos.distance_to(behind) < 1.0, "goes round it", str(d.hero.pos))
	# Enemies come for you once they see you within aggro range.
	var e: Unit = d.foes[2]
	for k in [["seen, too far", Vector2(0, -(Acts.AGGRO + 20.0)), false], ["near, behind the pillar", Vector2(-50, 0), false],
			["seen and near", Vector2(0, -(Acts.AGGRO - 20.0)), true]]:
		e.pos = behind + k[1]
		e.aware = false
		e.ang = (d.hero.pos - e.pos).angle()
		e.cur = {}
		_still(d, 1)
		d.step()
		check(e.aware == k[2], "an enemy %s: %s" % [k[0], "comes" if k[2] else "waits"])
		check(d.hidden_from(e) != k[2], "an enemy %s: %s" % [k[0], "spotted" if k[2] else "hidden from"])
	# One that's seen you finds its way round the pillar.
	e.pos = Vector2(pl.position.x - 20, pl.get_center().y)
	e.cur = {}
	var far := e.pos.distance_to(d.hero.pos)
	for i in 30:
		_still(d, 1)
		d.step()
	check(e.pos.distance_to(d.hero.pos) < far - 20.0, "an enemy comes round a pillar to you", str(e.pos))
	_hiding()
	_lighting()
	# What's been seen is remembered after dying; the doors close again.
	var seen_before := 0
	for b in d.memory[0]:
		seen_before += b
	var d2 := Duel.new(1, Acts.HANDS, m, 0, d.memory)
	var seen_after := 0
	for b in d2.memory[0]:
		seen_after += b
	check(seen_after >= seen_before and seen_before > 0, "what you've seen is remembered after dying")
	check(d2.doors.all(func(dr): return not dr["open"]), "dying: the doors close again")
	# The boss door: in, it shuts behind you; out, it won't open.
	d = Duel.new(1, Acts.HANDS, m)
	for f in d.foes:
		_still_foe(f, 400)
	var bd: Dictionary = d.doors.filter(func(dr): return dr["boss"])[0]
	var r: Rect2 = bd["rect"]
	d.hero.pos = Vector2(r.end.x + 10, r.get_center().y)
	check(d.plan("move", Vector2(r.position.x - 30, r.get_center().y)), "into the boss area")
	n = 0
	while not d.hero.idle() and n < 60:
		d.step()
		n += 1
	check(not bd["open"] and bd["shut"], "the boss door shuts behind you")
	d.plan("move", Vector2(r.end.x + 10, r.get_center().y))
	n = 0
	while not d.hero.idle() and n < 60:
		d.step()
		n += 1
	check(d.hero.pos.x < r.position.x and not bd["open"], "it doesn't open while the knight lives", str(d.hero.pos))
	check(d.result == "", "not won yet")
	d.knight.hp = 0
	_still(d, 1)
	d.step()
	check(d.result == "win", "the knight dead: won")


## Hiding: the cone, low walls, shrubs; enemies turn so far a step.
## LIGHT: lights, lanterns, shadows, the sun, and how far you're seen.
func _lighting() -> void:
	var m := {"area": Rect2(0, 0, 400, 200), "start": Vector2(40, 100), "dark": true,
		"pillars": [Rect2(160, 80, 20, 40)],
		"lights": [{"k": "torch", "at": Vector2(140, 100)}],
		"foes": [{"k": "soldier", "at": Vector2(360, 100), "a": PI}]}
	var d := Duel.new(1, Acts.HANDS, m)
	var e: Unit = d.foes[0]
	check(d.light_at(Vector2(140, 110)) == 2 and d.light_at(Vector2(140, 140)) == 1 and d.light_at(Vector2(40, 40)) == 0,
		"a torch: lit near, dim further, dark past that")
	check(d.light_at(Vector2(190, 100)) == 0, "a pillar throws a shadow")
	check(d.light_at(e.pos) == 2, "an enemy's lantern lights it")
	d.hero.pos = Vector2(300, 60)
	d._look()
	check(d.light_at(d.hero.pos) == 0 and not d.spots(e), "in the dark: not seen from 70 px")
	d.hero.pos = Vector2(330, 80)
	check(d.spots(e), "but seen near")
	d.hero.pos = Vector2(80, 100)
	e.pos = Vector2(260, 30)
	d._light()
	d._look()
	check(d.can_see(e.pos) and d.light_at(e.pos) == 2 and d.sees(e), "a lantern: you see it from far off")
	e.pos = Vector2(130, 60)
	d.foes.erase(e)
	d._light()
	d.foes.append(e)
	check(d.light_at(e.pos) == 1 and d.hero.pos.distance_to(e.pos) <= Acts.DIM_SIGHT and d.sees(e), "dim, and near enough: seen")
	m.erase("dark")
	m.erase("lights")
	m["sun"] = "morning"
	d = Duel.new(1, Acts.HANDS, m)
	check(d.light_at(Vector2(150, 100)) == 1 and d.light_at(Vector2(190, 100)) == 2 and d.light_at(Vector2(40, 40)) == 2,
		"the morning sun: a shadow on the far side of the pillar from it")
	m["sun"] = "noon"
	d = Duel.new(1, Acts.HANDS, m)
	check(d.light_at(Vector2(155, 100)) == 2, "noon: no shadows")


func _hiding() -> void:
	var box := Rect2(90, 6, 204, 204)
	check(DuelHud.edge(Vector2(192, 108), Vector2(400, 108), box) == Vector2(294, 108)
		and DuelHud.edge(Vector2(192, 108), Vector2(192, -50), box) == Vector2(192, 6),
		"off the view: its mark sits on the edge toward it")
	var m := {"area": Rect2(0, 0, 300, 200), "start": Vector2(40, 100),
		"shrubs": [Rect2(100, 80, 32, 40)], "low walls": [Rect2(200, 60, 8, 80)],
		"foes": [{"k": "soldier", "at": Vector2(250, 100), "a": PI}]}
	var d := Duel.new(1, Acts.HANDS, m)
	var e: Unit = d.foes[0]
	d.hero.pos = Vector2(170, 100)
	check(d.spots(e), "seen over a low wall, away from it")
	e.ang = 0.0
	check(not d.spots(e), "behind an enemy, outside its cone: not seen")
	e.ang = PI
	d.hero.pos = Vector2(192, 100)
	check(d.spots(e), "standing up against a low wall: seen")
	d.toggle_crouch()
	check(not d.spots(e), "crouching up against it: hidden")
	d._look()
	check(not d.sees(e) and not d.can_see(Vector2(230, 100)), "crouching behind it you see nothing past it")
	d.hero.pos = Vector2(180, 100)
	check(d.spots(e), "crouching a little way back: seen")
	d.toggle_crouch()
	d.hero.pos = Vector2(150, 100)
	d.toggle_crouch()
	var walk := d.shape("move", Vector2(170, 100))
	check(walk["steps"][0]["to"].distance_to(d.hero.pos) == Acts.HERO["crouch_walk"], "crouching: slower walking")
	_still(d, 0)
	d.hero.cur = {}
	check(d.plan("wait", d.hero.pos) and d.hero.crouch, "waiting: still crouching")
	d.hero.cur = {}
	check(d.plan("roll", Vector2(170, 100)) and not d.hero.crouch, "anything else: up")
	d.hero.cur = {}
	d.hero.pos = Vector2(192, 100)
	check(not d.fits(Duel._radius(d.hero), Vector2(204, 100)) and d.open_at(Vector2(204, 100)), "a low wall: no walking through, shots go over")
	check(d.fits(Duel._radius(d.hero), Vector2(116, 100)) and d.open_at(Vector2(116, 100)), "a shrub: walking and shots go through")
	# In a shrub.
	d.hero.pos = Vector2(116, 100)
	e.pos = Vector2(160, 100)
	check(not d.spots(e), "in a shrub: hidden")
	e.pos = Vector2(136, 100)
	check(d.spots(e), "but not from one touching it")
	d._look()
	check(d.can_see(Vector2(145, 100)) and not d.can_see(Vector2(180, 100)), "from in a shrub you see only so far")
	# An enemy in a shrub.
	e.pos = Vector2(116, 100)
	d.hero.pos = Vector2(60, 100)
	d._look()
	check(not d.sees(e) and d.enemy_at(e.pos) == null, "an enemy in a shrub: hidden, can't be picked")
	d.hero.pos = Vector2(96, 100)
	d._look()
	check(d.sees(e), "touching the shrub: seen")
	# Over shrubs, standing; not crouching.
	d.hero.pos = Vector2(60, 100)
	e.pos = Vector2(150, 100)
	e.ang = PI
	d._look()
	check(d.sees(e) and d.can_see(Vector2(150, 100)), "standing: you see over a shrub")
	e.pos = Vector2(138, 100)
	e.crouch = true
	check(not d.sees(e), "but not someone crouching just past it")
	e.crouch = false
	e.pos = Vector2(170, 100)
	d._look()
	d._sketches()
	d.toggle_crouch()
	check(not d.sees(e) and not d.can_see(Vector2(170, 100)), "crouching: a shrub blocks your sight")
	check(e.sketch.pos == Vector2(170, 100), "a sketch where it was last seen")
	e.pos = Vector2(230, 30)
	d.toggle_crouch()
	check(e.sketch.is_empty() or e.sketch.pos != Vector2(170, 100), "seeing the spot it's left: the sketch goes")
	e.pos = Vector2(250, 100)
	# Sound.
	check(d.noise() == 30.0, "noise: the longsword and kite shield added up", str(d.noise()))
	d.toggle_crouch()
	check(d.noise() == 15.0, "crouching: half")
	check(d.noise(false, true) == 15.0, "and his steps make none")
	d.toggle_crouch()
	check(d.noise(false, true) == 30.0 + float(Acts.HERO["walk_noise"]), "walking upright: his steps too")
	check(Duel.heard(40, 5) == "medium" and Duel.heard(40, 15) == "low" and Duel.heard(40, 45) == "" and Duel.heard(100, 30) == "loud",
		"40 noise: 10 px medium, then 30 low; past 60, loud in the middle")
	e.pos = Vector2(250, 100)
	e.ang = 0.0
	e.aware = false
	d.hero.pos = Vector2(230, 30)
	d._hear(e, 30.0)
	check(e.heard == Vector2.INF and not e.aware, "out of earshot: nothing")
	d._hear(e, 100.0)
	check(e.heard != Vector2.INF and not e.inspect and not e.aware, "low: it turns to it")
	d._hear(e, 110.0)
	check(e.inspect and not e.aware, "medium: it goes to look")
	d.hero.pos = Vector2(40, 100)  # gone, out of its sight
	var was := e.pos.distance_to(e.heard)
	var stood := e.pos
	for i in Acts.HEAR_LOOK:
		_still(d, 1)
		d.step()
	check(e.pos == stood and absf(angle_difference(e.ang, (e.heard - e.pos).angle())) < 0.2, "first it turns and looks, where it stands", str(e.pos))
	for i in 4:
		_still(d, 1)
		d.step()
	check(e.pos.distance_to(e.heard) < was - 4.0 and absf(angle_difference(e.ang, (e.heard - e.pos).angle())) < 0.2,
		"and walks there, facing it", str(e.pos))
	check(not e.aware, "(not having spotted him)")
	d.hero.pos = Vector2(230, 30)
	e.pos = Vector2(250, 100)
	d._hear(e, 150.0)
	check(e.inspect and e.rush and not e.aware, "loud: it goes over at its full walk, not spotting him")
	e.rush = false
	e.aware = false
	e.heard = Vector2.INF
	e.inspect = false
	e.cur = {}
	# Steering: a step straight toward where it's held.
	d.hero.cur = {}
	d.hero.pos = Vector2(60, 150)
	d.toggle_crouch()
	check(d.plan("steer", Vector2(60, 10)) and d.hero.cur["steps"].size() == 1 and d.hero.crouch, "steering: one step, still crouching")
	d.step()
	check(d.hero.pos.distance_to(Vector2(60, 148)) < 0.1, "a crouching step toward it", str(d.hero.pos))
	d.toggle_crouch()
	d.hero.cur = {}
	d.hero.pos = Vector2(60, 190)
	d.plan("steer", Vector2(100, 260))
	d.step()
	check(d.hero.pos.x > 60.5 and d.hero.pos.y <= 195.0, "into a wall at a slant: slides along it", str(d.hero.pos))
	d.hero.cur = {}
	# Turning.
	e.pos = Vector2(250, 100)
	e.ang = 0.0
	e.cur = d._act("walk", [{"ph": "move", "to": e.pos, "face": PI}])
	_still(d, 1)
	d.step()
	check(is_equal_approx(absf(angle_difference(0.0, e.ang)), deg_to_rad(float(Acts.SOLDIER["turn"]))), "an enemy turns only so far a step", str(rad_to_deg(e.ang)))


## Looking, going back, yelling, patrols, being sensed near, BACK ATTACKS.
func _stealth() -> void:
	# (The hero out of its sight, behind a closed door.)
	var m := {"areas": [Rect2(0, 0, 300, 200), Rect2(400, 0, 200, 200)], "halls": [Rect2(300, 80, 100, 40)],
		"doors": [{"rect": Rect2(340, 80, 8, 40)}], "start": Vector2(500, 100),
		"foes": [{"k": "soldier", "at": Vector2(250, 100), "a": PI}]}
	var d := Duel.new(1, Acts.HANDS, m)
	var e: Unit = d.foes[0]
	e.heard = Vector2(250, 40)
	for i in 3:
		_still(d, 1)
		d.step()
	check(absf(angle_difference(e.ang, -PI / 2.0)) < 0.05 and e.pos == e.post and not e.aware, "a low sound: it turns to it, where it stands", str(rad_to_deg(e.ang)))
	for i in Acts.LOOK_STEPS + 3:
		_still(d, 1)
		d.step()
	check(e.heard == Vector2.INF and absf(angle_difference(e.ang, PI)) < 0.05, "it looks a while, then turns back to how it stood", str(rad_to_deg(e.ang)))
	e.heard = Vector2(200, 100)
	e.inspect = true
	_still(d, 1)
	d.step()
	check(is_equal_approx(e.pos.distance_to(e.post), float(Acts.SOLDIER["walk"]) * Acts.CALM_WALK), "a medium sound: it walks over at half its walk", str(e.pos))
	e.rush = true
	var p0 := e.pos
	_still(d, 1)
	d.step()
	check(is_equal_approx(e.pos.distance_to(p0), float(Acts.SOLDIER["walk"])), "loud: at its full walk", str(e.pos - p0))
	for i in 60:
		_still(d, 1)
		d.step()
	check(e.pos.distance_to(e.post) < 0.5 and not e.aware, "having looked, it goes back to its post", str(e.pos))
	# Yelling: when hit before it's spotted him, every enemy near enough
	# that hears it knows; not through a closed door.
	m = {"areas": [Rect2(0, 0, 300, 200), Rect2(400, 0, 200, 200)], "halls": [Rect2(300, 80, 100, 40)],
		"doors": [{"rect": Rect2(340, 80, 8, 40)}], "start": Vector2(30, 100),
		"foes": [{"k": "soldier", "at": Vector2(250, 100)}, {"k": "soldier", "at": Vector2(250, 170)},
			{"k": "soldier", "at": Vector2(410, 100)}, {"k": "soldier", "at": Vector2(30, 180)}]}
	d = Duel.new(1, Acts.HANDS, m)
	d._hurt(d.foes[0], d.hero, 1)
	check(d.foes[0].aware and d.foes[1].aware, "hit from hiding, it yells: the one nearby knows")
	check(not d.foes[2].aware, "not through a closed door")
	check(not d.foes[3].aware, "not past the yell's reach")
	d = Duel.new(1, Acts.HANDS, m)
	d._hurt(d.foes[0], d.hero, 1000)
	check(not d.foes[1].aware, "killed at once: no yell")
	# A patrol: round its points, waiting at each.
	m = {"area": Rect2(0, 0, 300, 200), "start": Vector2(30, 100),
		"foes": [{"k": "soldier", "at": Vector2(250, 160), "a": -PI / 2.0, "patrol": [Vector2(250, 160), Vector2(250, 100)]}]}
	d = Duel.new(1, Acts.HANDS, m)
	e = d.foes[0]
	var top := 999.0
	for i in 50:
		_still(d, 1)
		d.step()
		top = minf(top, e.pos.y)
	check(is_equal_approx(top, 100.0) and e.pos.y > 101.0 and not e.aware, "it walks its patrol and back", str(top, " ", e.pos))
	# Near, all round.
	m = {"area": Rect2(0, 0, 300, 200), "start": Vector2(30, 100),
		"foes": [{"k": "soldier", "at": Vector2(150, 100), "a": 0.0}]}
	d = Duel.new(1, Acts.HANDS, m)
	e = d.foes[0]
	d.hero.pos = Vector2(130, 100)
	check(d.spots(e), "standing near behind it: noticed")
	d.toggle_crouch()
	check(not d.spots(e), "crouching: not")
	d.hero.pos = Vector2(100, 100)
	d.toggle_crouch()
	check(not d.spots(e), "further back, standing: not")
	# FROM BEHIND: more; more again if it hadn't noticed him.
	var quiet := {"left": ["staff", "bow"], "right": ["longsword", "claymore"]}
	var ls := int(Acts.ITEMS["longsword"]["does"]["light"]["dmg"])
	for t in [[false, 1.5, "crouching, unnoticed: the sneak bonus too"], [true, 1.25, "mid-fight, it busy: just from behind"]]:
		d = Duel.new(1, quiet, m)
		e = d.foes[0]
		e.hp = 1000
		d.hero.pos = e.pos - Vector2(16, 0)
		if t[0]:
			e.aware = true
			_still_foe(e, 30)
		else:
			d.toggle_crouch()
		d.plan("right:light", e.pos)
		check(d.hero.crouch != t[0], "(a melee attack keeps him crouching)")
		_until_free(d)
		check(1000 - e.hp == roundi(ls * t[1]), "a LIGHT from behind, " + t[2], str(1000 - e.hp))
	d = Duel.new(1, quiet, m)
	e = d.foes[0]
	e.hp = 1000
	e.ang = PI
	e.aware = true
	_still_foe(e, 30)
	d.hero.pos = e.pos - Vector2(16, 0)
	d.plan("right:light", e.pos)
	_until_free(d)
	check(1000 - e.hp == ls, "from the front: no bonus", str(1000 - e.hp))
	# BACKSTAB: in the menu only when it can be done.
	for t in [["longsword", 2.0], ["dagger", 3.0]]:
		d = Duel.new(1, {"left": ["staff", "bow"], "right": [t[0], "claymore"]}, m)
		e = d.foes[0]
		e.hp = 1000
		d.hero.pos = e.pos - Vector2(30, 0)
		d.toggle_crouch()
		check(not d.options("right").has("backstab"), "too far: no BACKSTAB (%s)" % t[0])
		d.hero.pos = e.pos - Vector2(14, 0)
		check(d.options("right").keys()[0] == "backstab", "close behind: BACKSTAB, first in the menu (%s)" % t[0])
		check(d.plan("right:backstab", d.hero.pos) and d.hero.crouch, "doing it, still crouching")
		var stopped := 0
		for i in 30:
			d.step()
			if String(e.cur.get("k", "")) == "stagger":
				stopped += 1
		var dmg := int(Acts.ITEMS[t[0]]["does"]["light"]["dmg"])
		check(1000 - e.hp == roundi(dmg * t[1]), "a BACKSTAB: %d times the LIGHT (%s)" % [t[1], t[0]], str(1000 - e.hp))
		check(stopped >= int(Acts.BACKSTAB["hold"]) + 2, "it's held from the start, and after", str(stopped))
	d = Duel.new(1, quiet, m)
	e = d.foes[0]
	d.hero.pos = e.pos + Vector2(14, 0)
	check(not d.options("right").has("backstab"), "in front of it: no BACKSTAB")
	e.aware = true
	d.hero.pos = e.pos - Vector2(14, 0)
	check(not d.options("right").has("backstab"), "it's noticed him: no BACKSTAB")
	check(not d.options("left").has("backstab"), "not with a staff")
	var k := d.add_foe("knight", d.hero.pos + Vector2(14, 0), 0.0)
	e.pos = Vector2(250, 30)
	check(not d.options("right").has("backstab"), "not on the knight")


## Whole fights, the hero pressing light attacks: they end.
func _whole() -> void:
	var ended := 0
	for s in 3:
		var d := Duel.new(s + 1)
		for i in 3000:
			if d.result != "":
				break
			if d.hero.idle():
				if d.hero.pos.distance_to(d.knight.pos) > 22.0:
					d.plan("move", d.knight.pos)
				elif not d.plan("right:light", d.knight.pos):
					d.plan("wait", d.hero.pos)
			d.step()
		if d.result != "":
			ended += 1
	check(ended == 3, "3 whole fights end")


## Gear with these held in the left and right hands (second slots: a
## staff, a longsword).
func _kit(left: String, right: String, left2 := "staff", right2 := "longsword") -> Dictionary:
	return {"left": [left, left2], "right": [right, right2]}


## A duel with this gear, the knight standing still far off (or at `at`).
func _armed(left: String, right: String, at := Vector2(-80, 0), left2 := "staff", right2 := "longsword") -> Duel:
	var d := Duel.new(1, _kit(left, right, left2, right2))
	d.knight.pos = d.hero.pos + at.abs()
	d.knight.ang = PI
	_still_knight(d, 60)
	return d


func _still_knight(d: Duel, n: int) -> void:
	d.knight.cur = {"k": "wait", "label": "", "b": 0, "hit": false, "steps": []}
	for i in n:
		d.knight.cur["steps"].append({"ph": "wait"})


## Plays until the hero is free again (at most n steps).
func _until_free(d: Duel, n := 40) -> void:
	for i in n:
		d.step()
		if d.hero.idle():
			return


func _gear() -> void:
	# Every item, in either hand, one- or two-handed, in every form, does
	# everything in its menu.
	for th in Acts.gear_items():
		for h in ["left", "right"]:
			var kit := _kit("kite shield", "longsword")
			kit[h][0] = th
			var d := _armed(kit["left"][0], kit["right"][0])
			for form in 3:
				for hand in d.hands():
					for o in d.options(hand):
						if o == "block":
							continue  # GUARD's
						check(not d.shape(hand + ":" + o, d.knight.pos).is_empty(), "%s in the %s hand (%s): %s" % [th, h, d.item_key(hand), o])
				var hand0: String = d.hands()[0] if h in d.hands() else h
				var change := ""
				for c in ["two hands", "transform"]:
					if d.options(hand0).has(c):
						change = c
				if change == "" or form == 2:
					break
				check(d.plan(hand0 + ":" + change, d.hero.pos), "%s: %s" % [th, change])
				_until_free(d)
	var d0 := Duel.new(1, _kit("bow", "longsword"))
	check(d0.hands() == ["left"], "a two-handed item takes both hands", str(d0.hands()))
	# SWAP: a step, then the other slot's item is held.
	var d := _armed("kite shield", "longsword", Vector2(-80, 0), "staff", "claymore")
	check(d.plan("right:swap", d.hero.pos), "swap")
	_until_free(d)
	check(d.held("right") == "claymore" and d.hands().size() == 2, "swapped: the claymore, in one hand")
	var one := d.cost("right:light")
	var one_dmg := int(d.spec("right:light")["dmg"])
	check(d.two_tool() == "right:two hands", "2H: the right hand's item")
	d.plan(d.two_tool(), d.hero.pos)
	_until_free(d)
	check(d.hands() == ["right"] and d.options("right").has("block"), "in two hands: one button, and it can block")
	check(d.cost("right:light") < one and int(d.spec("right:light")["dmg"]) > one_dmg, "one-handed, the claymore costs more and hits less")
	check(d.two_tool() == "right:one hand", "2H again: let go")
	d.plan(d.two_tool(), d.hero.pos)
	_until_free(d)
	check(d.hands().size() == 2, "back to one hand")
	d.plan("right:swap", d.hero.pos)
	_until_free(d)
	check(d.held("right") == "longsword", "swapped back")
	# A two-handed longsword blocks half a swing, and isn't knocked back.
	d = Duel.new(1, _kit("kite shield", "longsword"))
	d.grip = "right"
	d.toggle_guard()
	d.hero.pos = d.knight.pos + Vector2(-30, 0)
	d.hero.ang = 0.0
	d.knight.ang = PI
	d.start_attack("sweep")
	var hp := d.hero.hp
	for i in d.knight.cur["steps"].size():
		if d.hero.idle():
			_still(d, 1)
		d.step()
		check(String(d.hero.cur.get("k", "")) != "hurt", "a weapon block: not knocked back")
	check(hp - d.hero.hp == roundi(int(Acts.KNIGHT["sweep"]["dmg"]) * 0.5), "a weapon block stops half", str(hp - d.hero.hp))
	# The quarterstaff turns into a bow and back.
	d = _armed("kite shield", "quarterstaff", Vector2(150, 0))
	check(d.hands() == ["right"] and d.options("right").has("light"), "the quarterstaff takes both hands")
	d.plan("right:transform", d.hero.pos)
	_until_free(d)
	check(d.item_key("right") == "quarterstaff bow", "transformed: a bow")
	check(d.plan("right:arrow", d.knight.pos), "it shoots")
	_until_free(d)
	for i in 10:
		d.step()
	check(d.knight.hp < d.knight.max_hp, "the arrow hits")
	d.plan("right:transform", d.hero.pos)
	_until_free(d)
	check(d.item_key("right") == "quarterstaff", "and back to a staff")
	d = _armed("kite shield", "quarterstaff", Vector2(16, 0))
	d.plan("right:light", d.knight.pos)
	_until_free(d)
	check(d.knight.hp < d.knight.max_hp, "the quarterstaff's strike hits")
	# The greatspear thrusts from further off, and separates.
	d = _armed("kite shield", "greatspear", Vector2(26, 0))
	d.plan("right:light", d.knight.pos)
	_until_free(d)
	check(d.knight.hp < d.knight.max_hp, "the greatspear's thrust reaches", str(d.knight.hp))
	d.plan("right:transform", d.hero.pos)
	_until_free(d)
	check(d.hands().size() == 2 and d.item_key("left") == "spear staff" and d.item_key("right") == "shortsword", "separated: staff left, shortsword right")
	check(d.options("left").has("transform") and not d.options("left").has("swap"), "both halves can transform; swap's in the spear's hand")
	check(d.plan("left:bolt", d.knight.pos), "the spear staff casts")
	_until_free(d)
	d.knight.pos = d.hero.pos + Vector2(14, 0)
	var was := d.knight.hp
	d.plan("right:light", d.knight.pos)
	_until_free(d)
	check(d.knight.hp < was, "the shortsword stabs")
	d.plan("left:transform", d.hero.pos)
	_until_free(d)
	check(d.hands() == ["right"] and d.item_key("right") == "greatspear", "joined back: the greatspear")
	# The claymore's swing hits; so does the longsword in the left hand.
	for lr in [["kite shield", "claymore", "right:light"], ["longsword", "staff", "left:light"]]:
		var dl := _armed(lr[0], lr[1], Vector2(18, 0))
		dl.plan(lr[2], dl.knight.pos)
		_until_free(dl)
		check(dl.knight.hp < dl.knight.max_hp, "%s with %s / %s hits" % [lr[2], lr[0], lr[1]], str(dl.knight.hp))
	# An arrow flies its speed a step and hits the knight far off.
	d = _armed("bow", "bow", Vector2(150, 0))
	check(d.plan("right:arrow", d.knight.pos), "the bow shoots")
	for i in int(Acts.ITEMS["bow"]["does"]["arrow"]["wind"]) + 1:
		d.step()
	check(d.shots.size() == 1, "the arrow is in the air")
	var p0: Vector2 = d.shots[0]["p"]
	d.step()
	check(d.shots.is_empty() or is_equal_approx(Vector2(d.shots[0]["p"]).distance_to(p0), float(Acts.SHOTS["arrow"]["speed"])), "it flies its speed a step")
	_until_free(d)
	for i in 10:
		d.step()
	check(d.knight.max_hp - d.knight.hp == int(Acts.SHOTS["arrow"]["dmg"]), "the arrow hits the knight", str(d.knight.max_hp - d.knight.hp))
	# Fire burns for steps after.
	d = _armed("bow", "bow", Vector2(60, 0))
	d.plan("right:fire arrow", d.knight.pos)
	for i in 10:
		d.step()
	var after := d.knight.hp
	check(d.knight.burns.has("fire"), "a fire arrow sets him burning")
	d.step()
	check(d.knight.hp < after, "burning hurts every step")
	# Crossbow: shoots when loaded, not again until reloaded.
	d = _armed("crossbow", "longsword", Vector2(60, 0))
	check(d.plan("left:poison bolt", d.knight.pos), "the loaded crossbow shoots")
	_until_free(d)
	check(not d.is_loaded("left"), "then it's empty")
	check(not d.plan("left:bolt", d.knight.pos) and d.wiggle.has("hand:left"), "empty: can't shoot, the hand wiggles")
	check(d.plan("left:reload", d.knight.pos), "reload")
	_until_free(d)
	check(d.is_loaded("left") and d.plan("left:bolt", d.knight.pos), "loaded again, it shoots")
	for i in 6:
		d.step()
	check(d.knight.burns.has("poison"), "the poison bolt poisoned him")
	# Enough hits and the knight staggers: his swing stops.
	d = _armed("kite shield", "claymore", Vector2(18, 0))
	d.start_attack("overhead")
	d.knight.taken = int(Acts.KNIGHT["poise"]) - 1
	d.plan("right:light", d.knight.pos)
	for i in 12:
		d.step()
		if d.knight.hp < d.knight.max_hp:
			break
	check(String(d.knight.cur.get("k", "")) == "stagger", "enough hits: he staggers, his swing stopped", str(d.knight.cur.get("k", "")))
	d = Duel.new(1)
	d.knight.taken = 50
	d.hero.pos = Vector2(30, 30)
	for i in int(Acts.KNIGHT["calm"]) + 1:
		_still_knight(d, 1)
		d.step()
	check(d.knight.taken == 0, "left alone a while, his poise comes back")
	# Staff: casts run out.
	d = _armed("kite shield", "staff", Vector2(60, 0))
	var c := d.casts_left("right:bolt")
	check(d.plan("right:bolt", d.knight.pos) and d.casts_left("right:bolt") == c - 1, "a cast uses one up")
	_until_free(d)
	d.casts["staff:heavy bolt"] = 0
	check(not d.plan("right:heavy bolt", d.knight.pos), "none left: no")
