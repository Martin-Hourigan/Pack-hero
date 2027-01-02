extends SceneTree
## The card mode's rules:
## godot --headless --path . --script res://tests/card_checks.gd

var fails := 0
var ran := false


func check(ok: bool, name: String, info := "") -> void:
	print("  ok   " if ok else "  FAIL ", name, "" if ok else "  " + info)
	if not ok:
		fails += 1


func _process(_dt: float) -> bool:
	if not ran:
		ran = true
		create_timer(30.0).timeout.connect(func(): quit(1))
		_run()
		_areas()
		_map()
		_cover()
		_throw()
		_hurl()
		_bow()
		_new_hand()
		_chests()
		_floors()
		_testing()
		_open_flames()
		_paces()
		_combos()
		_torch_swing()
		_runs()
		_day()
		_taps()
		_death()
		_beetle()
		_drake()
		_parts()
		print("DONE fails=%d" % fails)
		quit(1 if fails > 0 else 0)
	return false


## The shifter's parts.
func _parts() -> void:
	var d := _with(["plating", "wings"])
	d.endless_stamina = true
	_play(d, "card:100")
	check(d.has_part("plating") and d.plates == 3 and d.hero.pose["plating"]["vis"] and d.used.size() == 1, "PLATING: on him, 3 blocks")
	var front := d.hero.pos + Vector2.from_angle(d.hero.ang) * 4.0
	var back := d.hero.pos - Vector2.from_angle(d.hero.ang) * 4.0
	var n := 0
	for i in 4:
		if d.blocks(d.hero, front):
			n += 1
	check(n == 3 and d.plates == 0, "its blocks, without GUARD, then none", str(n))
	_play(d, "card:101")
	check(d.blocks(d.hero, back) and d.plates == 0 and not d.blocks(d.hero, front) and d.hero.pose["wings"]["part"] == "part_wings_plated", "and WINGS: plated wings stop one from behind, using none")
	d._new_fight()
	check(d.parts.is_empty() and not d.hero.pose["wings"]["vis"], "parts gone at the next fight")
	# WINGS: a jump over the knight, as far as aimed; then a plain roll till it's ready.
	d = _with([], Vector2(-18, 0))
	d.endless_stamina = true
	d._put_on("wings")
	d.hero.ang = 0.0
	var to := d.knight.pos + Vector2(30, 0)
	d.plan("roll", to)
	var safe := []
	for i in 6:
		safe.append(d.current(d.hero).get("safe", false))
		_one(d)
	check(d.hero.pos.distance_to(to) < 1.5 and safe.slice(0, 4) == [true, true, true, false], "WINGS: ROLL jumps over the knight to where it's aimed", str(d.hero.pos - to))
	d.plan("roll", d.hero.pos + Vector2(40, 0))
	check(not d.hero.cur.get("air", false), "then a plain roll till it's ready again")
	# HORNS: a roll into him rams him; both knocked back.
	d = _with([], Vector2(-14, 0))
	d.endless_stamina = true
	d._put_on("horns")
	var hp := d.knight.hp
	var kx := d.knight.pos.x
	d.plan("roll", d.knight.pos)
	_go(d)
	check(hp - d.knight.hp == int(Acts.PARTS["horns"]["dmg"]) and d.knight.pos.x > kx and d.knight.pos.x - d.hero.pos.x >= d._radius(d.hero) + d._radius(d.knight) + 20.0, "HORNS: a roll rams the first enemy, both knocked back", "%d %s %s %s" % [hp - d.knight.hp, kx, d.knight.pos.x, d.hero.pos.x])
	d.plan("roll", d.knight.pos)
	check(not d.hero.cur.get("ram", false), "then not again for a while")
	# SCALES, FUR; FANGS, TALONS.
	d = _with([])
	d._put_on("scales")
	d._put_on("fur")
	d.hero.burns = {"fire": 5, "poison": 5}
	_one(d)
	check(d.hero.burns.is_empty(), "SCALES: no fire on him; FUR: no poison")
	d._put_on("fangs")
	d._put_on("talons")
	check(d.spec("right:light") == Acts.CARD_DOES["talon swipe"] and d.spec("right:heavy") == Acts.CARD_DOES["chomp"] and d.hero.pose["claw_r"]["vis"], "TALONS: a claw swipe; FANGS: a bite")
	d.endless_stamina = true
	d.plan("right:light", d.knight.pos)
	_go(d)
	var again := d.shape("right:light", d.knight.pos)
	check(again["steps"][0]["clip"] == "talon_back" and again["blade"] == "claw_l", "TALONS: ATTACK again straight after, the left hand's swipe back")
	d.flame = {"n": 1, "k": "fire"}
	check(d.spec("right:light")["then"] == "talon_backhand" and not d.spec("right:light").has("then blade"), "TALONS with the left hand full: the right hand's backhand")
	d.flame = {}
	d.weapon = {"n": 1, "k": "saber"}
	check(d.spec("right:light") != Acts.CARD_DOES["talon swipe"], "not with a weapon card")
	check(d.is_drake() and d.part_form == "drake", "SCALES and FANGS: the drake's head")
	d._new_fight()
	check(not d.is_drake(), "till the next fight")
	d = _with([])
	d._put_on("horns")
	d._put_on("plating")
	var was := d.hero_kind()
	d._put_on("wings")
	check(was == "druid" and d.hero_kind() == "beetle" and d.parts.size() == 3, "HORNS, PLATING and WINGS: the beetle")
	d._new_fight()
	check(d.hero_kind() == "druid", "till the next fight")
	_full_drake()


## WINGS, SCALES, FANGS and TALONS: the full drake.
func _full_drake() -> void:
	var d := _with([], Vector2(-20, 0))
	d.endless_stamina = true
	for k in ["scales", "fangs", "talons", "wings"]:
		d._put_on(k)
	check(d.hero.kind == "drake" and not d.is_drake() and d.part_form == "full drake"
		and (d.deck + d.in_hand).all(func(c): return c["k"] in Acts.FULL_DRAKE["cards"]), "all four: the full drake, its own cards")
	check(d.spec("right:light")["clip"] == "chomp" and d.guard_spec().is_empty(), "its ATTACK the chomp; no block")
	check(d.shape("roll", d.hero.pos + Vector2(0, 40)).get("air", false), "ROLL: a jump")
	d.hero.burns["fire"] = 5
	d._shed()
	check(not d.hero.burns.has("fire"), "no fire on it")
	var aim := (d.knight.pos - d.hero.pos).angle()
	d.in_hand = [{"n": 90, "k": "tail slam"}]
	check(_play(d, "card:90") and absf(angle_difference(d.hero.ang, aim + PI)) < 0.01, "TAIL SLAM: facing away after")
	d.hero.ang = aim
	var far := d.hero.pos.distance_to(d.knight.pos)
	d.in_hand = [{"n": 91, "k": "wing beat"}]
	check(_play(d, "card:91") and d.hero.pos.distance_to(d.knight.pos) > far + 5.0, "WING BEAT: pushes back")
	d.shots = [{"k": "foe arrow", "p": d.hero.pos + Vector2.from_angle(d.hero.ang) * 20.0, "from": d.knight.pos, "ang": aim + PI, "left": 100.0, "by": d.knight}]
	d._deflect(Acts.ITEMS["drake jaws"]["does"]["wing beat"]["gust"])
	check(d.shots[0]["by"] == d.hero and absf(angle_difference(float(d.shots[0]["ang"]), aim)) < 0.01, "and turns shots back")
	d._new_fight()
	check(d.hero_kind() == "druid", "till the next fight")


## The hero by the knight, who stands still, with these cards in his hand.
const OWN := "sickle"  # (what the druid holds of his own)


func _with(hand: Array, off := Vector2(-18, 0)) -> CardDuel:
	var d := CardDuel.new(1)
	d.in_hand = []
	for i in hand.size():
		d.in_hand.append({"n": 100 + i, "k": hand[i]})
	d.hero.pos = d.knight.pos + off
	return d


func _play(d: CardDuel, k: String) -> bool:
	if not d.plan(k, d.knight.pos):
		return false
	_go(d)
	return true


## Till he's done (waiting, while he casts something he could walk with).
func _go(d: CardDuel) -> void:
	for i in 40:
		if d.hero.idle():
			if not d.mid_cast():
				return
			d.plan("wait", d.hero.pos)
		_one(d)


func _one(d: CardDuel) -> void:
	d.knight.cur = {"k": "wait", "b": 0, "steps": [{"ph": "wait"}, {"ph": "wait"}]}
	d.step()


func _all(d: CardDuel) -> int:
	return d.deck.size() + d.in_hand.size() + d.used.size() \
		+ (0 if d.weapon.is_empty() else 1) + (0 if d.flame.is_empty() else 1) + (0 if d.shield.is_empty() else 1)


func _run() -> void:
	var d := CardDuel.new(1)
	check(d.in_hand.size() == 3 and _all(d) == Acts.DECK.size(), "dealt 3, the rest in the deck")

	d = _with([])
	var st0 := d.stamina
	d.plan("right:light", d.knight.pos)
	var busy := 0
	while not d.hero.idle() and busy < 30:
		_one(d)
		busy += 1
	var lt: Dictionary = Acts.ITEMS[OWN]["does"]["light"]
	var lt_steps := int(lt["wind"]) + int(lt["swing"]) + int(lt["rec"])
	check(st0 - d.stamina <= 2 * int(lt["st"]) and d.hero.cur.is_empty() and busy == lt_steps + int(Acts.CARD_STAMINA["wind"]) + int(Acts.CARD_STAMINA["rec"]) and d.cost("right:light") == 2 * int(lt["st"]), "his LIGHT: twice its stamina, winding up and recovering longer", "%d %d" % [d.cost("right:light"), busy])
	d = _with([])
	var hp := d.knight.hp
	var fill := int(Acts.ITEMS[OWN]["fill"])
	check(_play(d, "right:light") and d.knight.hp < hp and d.bar == fill and d.in_hand.is_empty(), "a LIGHT that hits fills the draw bar", "%d %d" % [d.bar, d.in_hand.size()])
	_play(d, "right:light")
	check(d.in_hand.size() == 1 and d.bar == 2 * fill - int(Acts.CARD_RULES["bar"]), "full: a card, what's past full stays in", "%d %d" % [d.bar, d.in_hand.size()])
	d.bar = 0
	d._light_hit(int(Acts.ITEMS["claymore"]["fill"]))
	check(d.in_hand.size() == 2 and d.bar == 0, "a greatsword's hit: a card each time")
	d.bar = 1
	d._hold_item("ice dagger")
	check(d.bar == 1, "a weapon swapped: the bar keeps what it has")
	d._light_hit(d.fill_of())
	check(d.bar == 2 and d.in_hand.size() == 2, "the dagger's hit: 1 more")
	d.relics = ["keen edge"]
	d._light_hit(d.fill_of())
	check(d.bar == 1 and d.in_hand.size() == 3, "KEEN EDGE: each hit 1 more")
	d.relics = ["hungry roots"]
	d.bar = 2
	d._light_hit(d.fill_of())
	check(d.bar == 0 and d.in_hand.size() == 5, "HUNGRY ROOTS: full, 1 more card")
	d = _with([], Vector2(-100, 0))
	_play(d, "right:light")
	check(d.in_hand.is_empty(), "one that misses doesn't")
	d = _with(["heavy", "heavy", "heavy", "heavy", "heavy"])
	d.bar = 2
	_play(d, "right:light")
	check(d.in_hand.size() == 5, "a full hand draws nothing")
	d = _with([])
	d.used = d.deck
	d.deck = []
	var had := d.used.size()
	d.bar = 2
	_play(d, "right:light")
	check(d.in_hand.size() == 1 and d.used.is_empty() and d.deck.size() == had - 1, "the used ones shuffled back in")

	d = _with(["heavy"])
	hp = d.knight.hp
	check(_play(d, "card:100") and d.in_hand.is_empty() and hp - d.knight.hp == int(Acts.ITEMS[OWN]["does"]["heavy"]["dmg"]), "HEAVY: his weapon's, then it's used, no card drawn", str(hp - d.knight.hp))
	check(not d.plan("card:100", d.knight.pos), "a used card can't be played")

	# The shield's a card.
	d = _with(["shield", "shield"])
	var shown := func() -> bool: return d.hero.pose["sh_l"]["vis"]
	check(d.item_key("left") == "empty" and not shown.call() and not d.toggle_guard(), "his left hand's empty: no GUARD")
	check(_play(d, "card:100") and d.item_key("left") == "kite shield" and shown.call() and d.guard, "OAKEN SHIELD: in his left hand, and up")
	d.hero.ang = (d.knight.pos - d.hero.pos).angle()
	hp = d.hero.hp
	d.start_attack("sweep", d.knight)
	for i in 20:
		if d.blocks_left < 5:
			break
		if d.hero.idle():
			d.hero.cur = d.shape("wait", d.hero.pos)
		d.step()
	check(d.blocks_left == 4 and d.hero.hp == hp, "it stops a sweep: 4 left", "%d, %d" % [d.blocks_left, d.hero.hp - hp])
	d.hero.cur = {}
	_play(d, "card:101")
	check(d.blocks_left == 5 and d.used.size() == 1, "another one's fresh, the old one's used")
	for i in 5:
		d._blocked(d.hero.pos)
	_play(d, "wait")
	check(d.item_key("left") == "empty" and not shown.call() and not d.guard and d.shield.is_empty() and d.used.size() == 2, "after 5 it breaks")

	# Arrows at it, and fire.
	for side in [0.0, PI]:
		d = CardDuel.new(1, Acts.DECK, {"area": Rect2(0, 0, 300, 160), "start": Vector2(60, 80), "foes": [{"k": "archer", "at": Vector2(160, 80)}]})
		d.in_hand = [{"n": 100, "k": "shield"}]
		d.plan("card:100", d.hero.pos)
		d.step()
		while d.mid_cast():
			d.plan("wait", d.hero.pos)
			d.step()
		d.hero.ang = side
		hp = d.hero.hp
		d.foes[0].ang = PI
		d._shoot("arrow", "", d.foes[0])
		for i in 8:
			d._fly()
		check((d.hero.hp == hp and d.blocks_left == 4) if side == 0.0 else (d.hero.hp < hp and d.blocks_left == 5), "an arrow: " + ("stopped by the shield, one hit of it gone" if side == 0.0 else "in the back, not"))
	for k in ["thorns", "roots"]:
		d = _with(["shield"], Vector2(-120, 0))
		_play(d, "card:100")
		d.areas.append({"k": k, "at": d.hero.pos, "left": 80, "fire": false})
		hp = d.hero.hp
		var from: Vector2 = d.hero.pos
		d.plan("move", from + Vector2(0, 16))
		_go(d)
		check(d.hero.hp == hp and d.hero.pos.distance_to(from) > 12.0 and d.blocks_left == 5, "his own %s don't hurt or hold him" % k)
		d.ignite(d.areas[0])
		for i in 7:
			_play(d, "wait")
		check(d.hero.hp < hp and d.blocks_left == 3, "alight, they burn him and the shield", "%d, %d" % [d.hero.hp - hp, d.blocks_left])
		for i in 20:
			_play(d, "wait")
		check(d.shield.is_empty() and d.item_key("left") == "empty", "stood in it, the shield's burnt up", str(d.blocks_left))
	# Fire and poison.
	for k in ["poison", "fire"]:
		d = CardDuel.new(1, [], {"area": Rect2(0, 0, 600, 160), "start": Vector2(20, 80), "foes": [{"k": "knight", "at": Vector2(200, 80)},
			{"k": "knight", "at": Vector2(212, 80)}, {"k": "soldier", "at": Vector2(400, 80), "a": 0.0}, {"k": "soldier", "at": Vector2(560, 80), "a": 0.0}]})
		var a: Unit = d.foes[0]
		a.burns[k] = 5
		d._burn()
		check(d.blasts.is_empty(), "%s alone: no blast" % k)
		a.burns = {"fire": 5, "poison": 5}
		hp = a.hp
		var hp2: int = d.foes[1].hp
		d._burn()
		check(d.blasts.size() == 1 and hp - a.hp >= 60 and hp2 - d.foes[1].hp == 60 and not a.burns.has("poison"), "poisoned and alight: goes up, and hurts who's by it")
		check(d.foes[2].heard == a.pos and d.foes[2].inspect and not d.foes[2].aware and d.foes[3].heard == Vector2.INF, "heard from 200 px, not 360; they go and look there")
		d.foes[1].burns = {"poison": 5}
		a.burns = {"fire": 5, "poison": 5}
		d.blasts = []
		d._burn()
		check(d.blasts.size() == 2, "one poisoned beside it goes up too")
	# A blast's light.
	d = CardDuel.new(1, Acts.DECK, Acts.MAP)
	d.foes = []
	d.units = [d.hero]
	d.time = 0.0
	d.hero.pos = Vector2(-100, 100)
	d.areas.append({"k": "poison cloud", "at": Vector2(60, 100), "left": 40, "fire": false})
	d.ignite(d.areas[0])
	d.areas = []
	d._light()
	var lit := [d.light_at(Vector2(60, 170)), d.light_at(Vector2(-60, 110))]
	d.step_n += 7
	d._light()
	lit += [d.light_at(Vector2(60, 110)), d.light_at(Vector2(-60, 110))]
	d.step_n += 3
	d._light()
	lit += [d.light_at(Vector2(60, 110))]
	check(lit == [2, 1, 2, 0, 0], "a cloud going off at night lights up a long way, then it shrinks away", str(lit))
	# The flame's light.
	d = CardDuel.new(1, Acts.DECK, Acts.MAP)
	d.time = 0.0
	d.in_hand = [{"n": 100, "k": "fire"}]
	d.foes[0].pos = d.hero.pos + Vector2(100, 0)
	check(d.light_at(d.hero.pos) == 0 and not d.spots(d.foes[0]), "at night: dark, not seen from 100 px")
	_play(d, "card:100")
	d.time = 0.0
	d.foes[0].pos = d.hero.pos + Vector2(100, 0)
	d.foes[0].ang = PI
	d._light()
	check(d.light_at(d.hero.pos) == 2 and d.light_at(d.hero.pos + Vector2(28, 0)) == 1 and d.spots(d.foes[0]), "a flame in his hand lights him up: seen")
	_play(d, "flame:blade")
	check(d.light_at(d.hero.pos) == 0, "gone with the flame")
	d.in_hand = [{"n": 101, "k": "poison"}]
	_play(d, "card:101")
	check(not d.flame.is_empty() and d.light_at(d.hero.pos) == 0, "poison gives no light")

	d = _with(["fire", "shield"])
	_play(d, "card:101")
	var n := d.step_n
	d.plan("card:100", d.hero.pos)
	for i in int(Acts.CARDS["fire"]["steps"]) - 1:
		_one(d)
		check(d.hero.idle() and d.mid_cast(), "free to walk")
		d.plan("wait", d.hero.pos)
	check(d.flame.is_empty() and d.in_hand.is_empty() and d.used.is_empty(), "FIRE: still calling it up, the card's out of his hand")
	_one(d)
	check(d.hero.idle() and d.step_n == n + int(Acts.CARDS["fire"]["steps"]) and d.flame.get("k", "") == "fire" and d.coat == "" and d.in_hand.is_empty(), "then a flame in his hand")
	check(not d.toggle_guard() and d.hero.pose.keys().filter(func(k): return String(k).begins_with("sh_")).all(func(k): return not d.hero.pose[k]["vis"]), "the shield's away: no GUARD")
	n = d.step_n
	check(_play(d, "flame:blade") and d.step_n - n == 3 and d.coat == "fire" and d.flame.is_empty() and d.used.size() == 1 and not d.shield.is_empty(), "onto the blade, 3 steps")
	check(d.toggle_guard() and d.toggle_guard(), "and the shield's back")
	d.plan("right:light", d.knight.pos)
	for i in 5:
		_one(d)
	check(d.knight.burns.has("fire") and d.coat == "", "the next hit burns him, and it's gone")

	for k in ["fire", "poison"]:
		d = _with([k, k], Vector2(-60, 0))
		_play(d, "card:100")
		check(not d.plan("card:101", d.hero.pos) and d.in_hand.size() == 1 and d.wiggle.has("flame"), k + ": one flame at a time")
		hp = d.knight.hp
		d.plan("flame:throw", d.knight.pos)
		for i in 9:
			_one(d)
		check(d.knight.hp < hp and d.knight.burns.has(k) and d.flame.is_empty() and d.used.size() == 1 and d.coat == "", k + ": thrown, it hits and burns him")
	d = _with(["fire"], Vector2(-60, 0))
	_play(d, "card:100")
	d.areas.append({"k": "roots", "at": d.knight.pos, "left": 40, "fire": false})
	_play(d, "flame:throw")
	for i in 5:
		_one(d)
	check(d.areas.any(func(a): return a["fire"]), "thrown fire lights roots")
	d = _with(["fire"])
	_play(d, "card:100")
	d.tick(9.5)
	check(not d.flame.is_empty(), "the flame's there after 9.5 s")
	d.tick(0.6)
	check(d.flame.is_empty() and d.used.size() == 1, "gone after 10")
	d = _with(["fire"])
	_play(d, "card:100")
	d.plan("flame:throw", d.knight.pos)
	_one(d)
	d._hurt(d.hero, d.knight, 10)
	_go(d)
	check(not d.flame.is_empty() and d.shots.is_empty(), "hit while throwing it: it's still in his hand")
	d = _with(["fire"])
	d.plan("card:100", d.hero.pos)
	_one(d)
	d._hurt(d.hero, d.knight, 10)
	_go(d)
	check(d.flame.is_empty() and d.in_hand.is_empty() and d.used.size() == 1 and not d.mid_cast(), "hit while calling it up: no flame, the card's used")
	d = _with(["fire"])
	_play(d, "card:100")
	d.plan("flame:blade", d.hero.pos)
	_one(d)
	d._hurt(d.hero, d.knight, 10)
	_go(d)
	check(not d.flame.is_empty() and d.coat == "", "hit while putting it on the blade: it's still in his hand")
	# The dagger's LIGHT steps in.
	d = _with(["ice dagger"], Vector2(-30, 0))
	_play(d, "card:100")
	hp = d.knight.hp
	var x := d.hero.pos.x
	_play(d, "right:light")
	check(d.numbers.any(func(e): return e["col"] == Color(Acts.DAMAGE["ice"])) and d.damage_type(d.knight) == "", "its damage is ice")
	check(d.hero.pos.x - x > 8.0 and d.knight.hp < hp, "the dagger's LIGHT steps in and hits from 30 px", "%.1f" % (d.hero.pos.x - x))

	# Every casting clip has a frame a step.
	var druid_art := String(Acts.DUEL_UNITS["druid"]["art"])
	for e in [[Acts.SUMMON["clip"], 6], [Acts.COAT["clip"], int(Acts.COAT["steps"])], [Acts.CARDS["fire"]["clip"], int(Acts.CARDS["fire"]["steps"])], [Acts.HAND_THROW["clip"], int(Acts.HAND_THROW["wind"]) + 1 + int(Acts.HAND_THROW["rec"])],
			[Acts.GROW["clip"], int(Acts.GROW["wind"]) + 1 + int(Acts.GROW["rec"])],
			[Acts.CARDS["wild shape"]["clip"], int(Acts.CARDS["wild shape"]["steps"])],
			[Acts.CARDS["poison darts"]["cast"]["clip"], int(Acts.CARDS["poison darts"]["cast"]["wind"]) + 2]]:
		check(RigArt.frames(druid_art, e[0]) == e[1] + 1, "%s has a frame a step" % e[0])
	for k in ["heavy bolt", "poison darts"]:
		d = _with([k], Vector2(-60, 0))
		n = d.step_n
		check(_play(d, "card:100") and d.readied.size() == 1 and d.readied[0]["k"] == k and int(d.readied[0]["n"]) != 100 and d.in_hand.is_empty() and d.used.size() == 1 \
			and d.step_n - n == int(Acts.CARDS[k]["steps"]), k + ": wound up: the card used, a READIED one in his hand")
		var st := d.stamina
		hp = d.knight.hp
		d.plan(d.hand_key(d.readied[0]), d.knight.pos)
		for i in int(Acts.CARD_RULES["wind"]) + int(Acts.CARD_STAMINA["wind"]):
			_one(d)
			check(d.shots.is_empty(), k + ": still casting")
		_one(d)
		check(d.shots.size() == (3 if k == "poison darts" else 1) and d.stamina >= st and d.readied.is_empty() and d.used.size() == 1, k + ": then shot (gone), nothing more to pay")
		for i in 10:
			_one(d)
		check(d.knight.hp < hp, k + ": it hits")
	d = _with(["heavy bolt", "poison darts", "poison darts"])
	for i in 3:
		d.stamina = 100
		_play(d, "card:%d" % (100 + i))
	check(d.readied.size() == 3 and d.hand().size() == 3, "as many READIED as he likes, in his hand")
	d.deck = [{"n": 1, "k": "heavy"}, {"n": 2, "k": "heavy"}, {"n": 3, "k": "heavy"}]
	for i in 3:
		d.draw_card()
	check(d.hand().size() == int(Acts.CARD_RULES["most"]), "they count in it: no more drawn past the most")
	d._hurt(d.hero, d.knight, 10)
	check(d.readied.size() == 3, "being hit doesn't lose them")
	_go(d)
	d.light_hits = int(Acts.CARD_RULES["new hand"])
	var owned := _all(d)
	check(d.new_hand() and d.readied.is_empty() and _all(d) == owned and not d.hand().any(func(c): return int(c["n"]) >= 100 and int(c["n"]) < 103 and c in d.readied), "NEW HAND: they're gone (not used)")
	d = _with(["heavy bolt"])
	d.plan("card:100", d.hero.pos)
	_one(d)
	d._hurt(d.hero, d.knight, 10)
	_go(d)
	check(d.in_hand.is_empty() and d.used.size() == 1 and d.readied.is_empty(), "hit while readying: not readied, the card's used")
	_casting()

	for k in ["greatsword", "saber", "pike", "ice dagger"]:
		d = _with([k, "heavy"])
		n = d.step_n
		var it: String = Acts.CARDS[k]["item"]
		check(_play(d, "card:100") and d.step_n - n == int(Acts.CARDS[k]["steps"]) and d.item_key("right") == it, k + ": held, once it's grown")
		check((d.hands().size() == 1) == (k == "greatsword"), k + ": both hands only for the greatsword")
		check(d.toggle_guard() == (k == "greatsword"), k + ": GUARD only if it blocks")
		hp = d.knight.hp
		d.stamina = 100
		_play(d, "card:101")
		var s: Dictionary = Acts.ITEMS[it]["two" if k == "greatsword" else "does"]["heavy"]
		check(hp - d.knight.hp == int(s["dmg"]), k + ": HEAVY is its own", str(hp - d.knight.hp))
		for i in 4:
			d.stamina = 100
			d.hero.pos = d.knight.pos + Vector2(-100, 0)
			check(d.item_key("right") == it and _play(d, "right:light"), k + ": swing %d" % (i + 2))
		check(d.item_key("right") == OWN and d.hands().size() == 2 and d.weapon.is_empty() \
			and d.used.any(func(c): return c["k"] == k), k + ": after 5 swings his own weapon's back")
	d = _with(["pike", "ice dagger"])
	_play(d, "card:100")
	_play(d, "card:101")
	check(d.item_key("right") == "ice dagger" and d.used.size() == 1, "another weapon card replaces it")

	# A long fight of anything: no card lost or doubled.
	var every: Array = Acts.CARDS.keys().filter(func(k): return Acts.BEASTS.values().all(func(b): return not k in b["cards"]))
	d = CardDuel.new(7, every)
	var played := {}
	for i in 3000:
		d.hero.hp = d.hero.max_hp
		d.knight.hp = d.knight.max_hp
		d.stamina = d.stamina_max  # (not what this is about)
		if d.hero.idle():
			d.new_hand()
			var ks := ["right:light", "right:light", "right:throw", "roll", "wait", "steer", "flame:throw", "flame:blade", "turn back"]
			for c in d.hand():
				ks.append(d.hand_key(c))
			var k: String = ks[d.rng.randi() % ks.size()]
			var c := d.card_of(k)
			if d.plan(k, d.knight.pos) and not c.is_empty():
				played[c["k"]] = true
		if d.hero.idle():
			d.hero.cur = d.shape("wait", d.hero.pos)
		if d.hero.cur.get("label", "") == "SHIFT BEETLE":
			d.knight.cur = {"k": "wait", "b": 0, "steps": [{"ph": "wait"}, {"ph": "wait"}]}  # (let him finish)
		d.step()
		if d.every_card().size() != every.size():
			check(false, "cards lost or doubled", "step %d: %d" % [i, d.every_card().size()])
			return
	check(every.all(func(k): return played.has(k)) and played.size() > every.size(), "3000 steps of anything: every card played, none lost", str(played.keys()))


## Casting: what he can do meanwhile, and what stops it.
func _casting() -> void:
	for k in Acts.CARDS:
		var t: Dictionary = Acts.CARDS[k]
		if not t.get("walk", false):
			continue
		var d := _with([k], Vector2(-100, 0))
		var from := d.hero.pos
		d.plan("card:100", from)
		_one(d)
		d.toggle_run()
		check(d.mid_cast() and d.in_hand.is_empty() and not d.run, k + ": started, out of his hand, no running")
		var n := 1
		while d.mid_cast() and n < 20:
			d.plan("steer", from + Vector2(-100, 0))
			_one(d)
			n += 1
		check(n == int(t["steps"]) and d.hero.pos.distance_to(from) > 5.0, k + ": cast as he walks, no slower", "%d, %.1f" % [n, d.hero.pos.distance_to(from)])
		check(not d.flame.is_empty() or not d.readied.is_empty() or not d.weapon.is_empty() or not d.shield.is_empty(), k + ": and he's got it")
		for what in ["roll", "right:light", "flask", "card:101", "guard"]:
			d = _with([k, "heavy"], Vector2(-100, 0))
			d.stamina = 100
			d.blocks_left = 5
			d.shield = {"n": 90, "k": "shield"}
			d.gear["left"] = ["kite shield", "kite shield"]
			d.plan("card:100", d.hero.pos)
			_one(d)
			d.stamina = 100
			if what == "guard":
				d.toggle_guard()
			else:
				d.plan(what, d.knight.pos)
			check(not d.mid_cast() and d.used.any(func(c): return c["n"] == 100), "%s: %s stops it, the card's used" % [k, what])
			_go(d)
			check(d.flame.is_empty() and d.readied.is_empty() and d.weapon.is_empty() and d.item_key("right") == OWN, k + ": and he hasn't got it")
		d = _with([k, "heavy"], Vector2(-100, 0))
		d.plan("card:100", d.hero.pos)
		_one(d)
		d.stamina = 0
		check(not d.plan("card:101", d.knight.pos) and d.mid_cast() and d.in_hand.size() == 1, k + ": too tired for another, still casting")
	# The shield, half grown: one hit for nothing.
	for at in [1, 2, 3]:
		for how in ["front", "behind", "twice", "arrow"]:
			var d := _with(["shield"], Vector2(-40, 0))
			d.plan("card:100", d.hero.pos)
			for i in at:
				if i > 0:
					d.plan("wait", d.hero.pos)
				_one(d)
			d.hero.ang = PI if how == "behind" else 0.0
			var hp := d.hero.hp
			for i in (2 if how == "twice" else 1):
				if how == "arrow":
					d._shoot("arrow", "", d.knight)
					d.shots[-1]["p"] = d.hero.pos + Vector2(12, 0)
					d.shots[-1]["ang"] = PI
					d._fly()
				elif d.blocks(d.hero, d.hero.pos + Vector2(5, 0)):
					d._blocked(d.hero.pos + Vector2(5, 0))
				else:
					d._hurt(d.hero, d.knight, 10)
			var stops: bool = at >= 2 and how in ["front", "arrow"]
			check((d.hero.hp == hp) == stops, "the shield at step %d, hit %s: %s" % [at, how, "stopped" if stops else "not"])
			_go(d)
			if stops:
				check(d.blocks_left == 5 and d.guard and not d.shield.is_empty(), "and all 5 hits are left, GUARD up")
			else:
				check(d.shield.is_empty() and d.used.size() == 1 and not d.guard, "and it's lost")
	for k in ["roots", "wild shape"]:
		var d := _with([k, "heavy"], Vector2(-60, 0))
		d.plan("card:100", d.knight.pos)
		_one(d)
		check(not d.plan("roll", d.knight.pos) and not d.plan("steer", d.knight.pos) and d.in_hand.size() == 1, k + ": held to it, the card's out of his hand")


## Dying on a run: the summary, RETRY, CLASS SELECT, MAIN MENU.
func _death() -> void:
	var m = load("res://scenes/duel.tscn").instantiate()
	root.add_child(m)
	m.klass = "shifter"
	m._start(true)
	var d: CardDuel = m.duel
	d.slain = 3
	d.hero.hp = 0
	_one(d)
	var at := func(id: String) -> Vector2: return Rect2(m.end_buttons().filter(func(b): return b[1] == id)[0][0]).get_center()
	var rows: Dictionary = {}
	for r in d.summary():
		rows[r[0]] = r[1]
	check(m.summed() and rows["FLOOR"] == 1 and rows["ENEMIES SLAIN"] == 3 and rows["CARDS"] == Acts.CLASSES["shifter"]["deck"].size(), "dead: the summary", str(rows))
	m._press(at.call("end:retry"))
	check(m.duel != d and m.duel.result == "" and m.klass == "shifter", "RETRY: a new run, the same class")
	m.duel.hero.hp = 0
	_one(m.duel)
	m._press(at.call("end:class"))
	check(m.mode == "class" and m.duel == null, "CLASS SELECT")
	m._start(true)
	m.duel.hero.hp = 0
	_one(m.duel)
	m._press(at.call("end:title"))
	check(m.mode == "title", "MAIN MENU")
	m.queue_free()


## Taps on the real screen, from the title.
func _taps() -> void:
	var m = load("res://scenes/duel.tscn").instantiate()
	root.add_child(m)
	m.touch = true
	m._press(Vector2(192, 90))
	check(m.mode == "class", "the title's big button: the class pick")
	var cb := func(k: String) -> Vector2: return Rect2(m.class_buttons().filter(func(b): return b[1] == "class:" + k)[0][0]).get_center()
	m._press(cb.call("shifter"))
	check(m.mode == "duel" and m.klass == "shifter" and _all(m.duel) == Acts.CLASSES["shifter"]["deck"].size() and not (m.duel.deck + m.duel.in_hand).any(func(c): return c["k"] in ["shield", "wild shape"]), "SHIFTER: its own deck")
	m.mode = "class"
	m._press(cb.call("classless"))
	check(m.mode == "duel" and m.duel is CardDuel and _all(m.duel) == Acts.DECK.size(), "CLASSLESS: the deck as before")
	var d: CardDuel = m.duel
	d.in_hand = [{"n": 100, "k": "greatsword"}, {"n": 101, "k": "fire"}, {"n": 102, "k": "heavy"}, {"n": 103, "k": "poison darts"}]
	var tap := func(id: String):
		m.u = 1.0
		for b in m.card_buttons():
			if b[1] == id:
				m._press(Rect2(b[0]).get_center())
	check(m.card_stack()[-1] == 103, "the newest card's in front")
	tap.call("card:101")
	check(m.card_stack() == [100, 102, 103, 101] and d.flame.is_empty(), "tap FIRE: to the front, not played yet")
	tap.call("card:101")
	check(d.mid_cast() and d.flame.is_empty(), "tapped again: calling it up")
	_go(d)
	var n := d.step_n
	check(d.flame.get("k", "") == "fire" and not m.toggle_buttons().any(func(b): return b[1] == "guard"), "in his hand: THROW and BLADE where GUARD was")
	tap.call("flame:throw")
	check(m.tool == "flame:throw" and d.step_n == n, "tap THROW: picked to aim")
	tap.call("flame:blade")
	_go(d)
	n = d.step_n
	check(d.coat == "fire" and m.toggle_buttons().any(func(b): return b[1] == "guard"), "tap BLADE: on the weapon, GUARD's back")
	tap.call("card:100")
	tap.call("card:100")
	check(m.tool == "move" and d.mid_cast(), "tap BONE GREATSWORD: growing it, and MOVE's picked")
	_go(d)
	check(d.item_key("right") == "claymore" and d.step_n == n + int(Acts.CARDS["greatsword"]["steps"]), "then it's held")
	tap.call("card:102")
	check(m.tool == "card:102" and d.in_hand.size() == 2, "tap HEAVY: picked, waiting to be aimed")
	tap.call("card:103")
	check(m.tool == "move" and d.in_hand.size() == 2, "tap another: HEAVY isn't picked any more")
	tap.call("card:103")
	_go(d)
	var rk: String = d.hand_key(d.readied[0])
	tap.call(rk)
	tap.call(rk)
	check(m.tool == rk, "READIED, tapped (to the front, then again): picked to aim")
	m.u = 1.0
	check(m.act(m.tool, d.knight.pos) and d.hero.cur["as"] == "crossbow", "and it's shot")
	check(m.day_runs, "the day runs by itself")
	m._press(Vector2(m.DAY_TRACK.get_center().x, 207))
	check(m.day_runs and m.held != "day", "not testing: no day bar")
	m.held = ""
	m.pressed_at = Vector2.INF
	m.testing = true
	m._press(Vector2(m.DAY_TRACK.get_center().x, 207))
	check(not m.day_runs and absf(d.time - 0.5) < 0.01 and m.held == "day", "the bar tapped in the middle: noon, and it stops")
	m._press(Vector2(92, 207))
	check(m.day_runs, "its button runs it again")
	m.testing = false
	m.held = ""
	while not d.hero.idle():
		d.step()
	check(d.result == "", "(still fighting)")
	m.u = 1.0
	var was: float = m.day_t
	d._sparks(d.hero.pos, 1, Color.WHITE)
	d._number(d.hero.pos, "1", Color.WHITE)
	var still := [m.world, d.sparks[-1].duplicate(), d.numbers[-1].duplicate()]
	m._process(0.05)
	check(d.hero.idle() and m.day_t == was, "the day stands still while the game waits for you")
	check(still == [m.world, d.sparks[-1], d.numbers[-1]], "so do the fires, sparks and numbers")
	m.u = 0.0
	m._process(0.05)
	check(m.day_t > was, "and goes on while the characters move")
	check(m.world > still[0] and d.sparks[-1] != still[1] and d.numbers[-1] != still[2], "and so do they")
	m.u = 1.0
	m._to_title()
	m._press(Rect2(m.title_buttons().filter(func(b): return b[1] == "weapons")[0][0]).get_center())
	check(m.mode == "gear" and not m.cards, "the smaller button: the weapons' gear screen")
	m.begin()
	check(not m.duel is CardDuel and m.card_buttons().is_empty(), "and the game as it was")
	m.free()


## A spell grown at the knight's feet.
func _grown(k: String, more := []) -> CardDuel:
	var d := _with([k] + more, Vector2(-60, 0))
	_play(d, "card:100")
	return d


## The knight walks at the hero for n steps.
func _chase(d: CardDuel, n: int) -> void:
	for i in n:
		var to := d.knight.pos.move_toward(d.hero.pos, 3.0)
		d.knight.cur = {"k": "walk", "b": 0, "steps": [{"ph": "move", "to": to}, {"ph": "move", "to": to}]}
		if d.hero.idle():
			d.hero.cur = d.shape("wait", d.hero.pos)
		d.step()


func _areas() -> void:
	var d := _grown("roots")
	check(d.areas.size() == 1 and d.used.size() == 1 and d.in_hand.is_empty(), "ROOTS grow, the card's used")
	var p := d.knight.pos
	_chase(d, 5)
	check(d.knight.pos == p, "roots hold the knight")
	_chase(d, 60)
	check(d.areas.is_empty() and d.knight.pos != p, "they go, and he's off")
	d = _with(["roots"], Vector2(-60, 0))
	d.areas.append({"k": "roots", "at": d.hero.pos, "left": 40, "fire": false})
	p = d.hero.pos
	d.plan("steer", p + Vector2(-50, 0))
	_one(d)
	check(d.hero.pos != p, "they don't hold the druid")

	d = _grown("roots", ["bow"])
	d.stamina = 100
	_play(d, "card:101")
	d.areas[0]["left"] = 40
	d.coat = "fire"
	d.plan("right:light", d.knight.pos)
	for i in 14:
		_one(d)
	check(d.areas.size() == 1 and d.areas[0]["fire"], "a burning arrow sets roots on fire")
	p = d.knight.pos
	_chase(d, 4)
	check(d.knight.pos == p and int(d.knight.burns.get("fire", 0)) > 0, "still held, and burning")
	for i in 14:
		_one(d)
	check(d.areas.is_empty(), "burnt up")
	d = _with(["fire"])
	d.areas.append({"k": "thorns", "at": d.knight.pos, "left": 80, "fire": false})
	_play(d, "card:100")
	_play(d, "flame:blade")
	_play(d, "right:light")
	check(d.areas[0]["fire"] and d.hero.burns.has("fire"), "FIRE on the blade lights what he's standing in, and the druid too")

	d = _grown("thorns")
	var hp := d.knight.hp
	for i in 3:
		_one(d)
	check(d.knight.hp == hp, "standing still in THORNS: nothing")
	_chase(d, 3)
	check(d.knight.hp == hp - 12, "moving in them: hurt every step", str(hp - d.knight.hp))

	d = _grown("poison cloud")
	_one(d)
	check(d.knight.burns.has("poison") and not d.hero.burns.has("poison"), "POISON CLOUD poisons him")
	d.areas.append({"k": "roots", "at": Vector2(d.areas[0]["at"]) + Vector2(40, 0), "left": 40, "fire": false})
	d.knight.burns["fire"] = 3
	hp = d.knight.hp
	var held := d.in_hand.size()
	_one(d)
	check(hp - d.knight.hp >= 60 and d.areas.size() == 1 and d.areas[0]["fire"] and d.in_hand.size() == held, "fire blows it up, and lights the roots beside it")

	d = _with(["roots"], Vector2(-60, 0))
	d.plan("card:100", d.knight.pos)
	_one(d)
	d._hurt(d.hero, d.knight, 10)
	_go(d)
	check(d.areas.is_empty() and d.in_hand.is_empty() and d.used.size() == 1, "hit while growing it: nothing grows, the card's used")
	check(d.spot(d.hero.pos + Vector2(500, 0)).distance_to(d.hero.pos) <= Acts.AREA_RANGE, "no further than its range")

	# The time limit.
	d = _with(["heavy bolt"], Vector2(-60, 0))
	_play(d, "card:100")
	d.tick(9.5)
	check(not d.readied.is_empty(), "READIED: still there after 9.5 s")
	d.tick(0.6)
	check(d.readied.is_empty() and d.used.size() == 1, "gone after 10")


## On the whole map.
func _map() -> void:
	var d := CardDuel.new(1, Acts.DECK, Acts.MAP)
	check(d.foes.size() == Acts.MAP["foes"].size() and d.hero.kind == "druid", "the whole map, as the druid")
	var f: Unit = d.foes[0]
	f.ang = 0.0
	d.hero.pos = f.pos + Vector2(-12, 0)
	f.aware = false
	var n := d.in_hand.size()
	d.bar = 2
	check(d.plan("right:backstab", f.pos), "BACKSTAB's there")
	for i in 12:
		d.step()
	check(f.hp < f.max_hp and d.in_hand.size() == n + 1, "and draws a card")
	for k in d.hero.pose:
		if d.hero.pose[k]["vis"] and not d.hero.pose[k].has("part"):
			check(false, "a part missing", k)


## The dagger's last swing throws it.
func _throw() -> void:
	for how in ["right:light", "card:101"]:
		var d := _with(["ice dagger", "heavy"], Vector2(-70, 0))
		_play(d, "card:100")
		check(not d.throws("right:light"), "the dagger: not thrown while it has swings left")
		d.swings = 1
		d.coat = "fire"
		d.stamina = 100
		var hp := d.knight.hp
		var n := d.in_hand.size()
		d.plan(how, d.knight.pos)
		var empty := false
		for i in 12:
			_one(d)
			if d.hero.cur.get("threw", false):
				empty = d.hero.pose.keys().filter(func(k): return String(k).begins_with("dg_")).all(func(k): return not d.hero.pose[k]["vis"])
		check(d.knight.hp < hp and empty, how + ", its last: thrown, and it hits from 70 px, his hand empty", str(hp - d.knight.hp))
		check(d.item_key("right") == OWN and d.used.any(func(c): return c["k"] == "ice dagger") and d.coat == "", "his own weapon back, the card's used")
		check(d.in_hand.size() == (n if how == "right:light" else n - 1) and d.light_hits == (1 if how == "right:light" else 0), "a LIGHT thrown draws no card (but counts), a HEAVY neither", str(d.in_hand.size()))
	var d := _with(["pike"])
	_play(d, "card:100")
	d.swings = 1
	check(not d.throws("right:light"), "only the dagger")
	d = _with(["ice dagger"], Vector2(-70, 0))
	_play(d, "card:100")
	d.swings = 1
	d.coat = "fire"
	d.areas.append({"k": "roots", "at": d.knight.pos + Vector2(-30, 0), "left": 40, "fire": false})
	_play(d, "right:light")
	for i in 3:
		_one(d)
	check(d.areas.any(func(a): return a["fire"]), "thrown with fire on it, it lights what it flies over")


## THROW: the weapon card he's holding, any time.
func _hurl() -> void:
	var d := _with([])
	check(not d.plan("right:throw", d.knight.pos), "his own weapon isn't thrown")
	for k in ["greatsword", "saber", "pike", "ice dagger", "bow"]:
		var sp: Dictionary = Acts.SHOTS[Acts.CARDS[k]["hurl"]]
		for far in [false, true]:
			d = _with([k], Vector2(-float(sp["range"]) - (50.0 if far else -5.0), 0))
			_play(d, "card:100")
			d.stamina = 100
			var hp := d.knight.hp
			var n := d.in_hand.size()
			var s: Dictionary = Acts.ITEMS[Acts.CARDS[k]["item"]]["two" if k == "greatsword" else "does"]["light"]
			d.plan("right:throw", d.knight.pos)
			var turned := 0.0
			var ang := d.hero.ang
			for i in 20:
				_one(d)
				turned += absf(angle_difference(ang, d.hero.ang))
				ang = d.hero.ang
			check(hp - d.knight.hp == (0 if far else (20 if k == "bow" else int(s["dmg"]))), k + (": too far" if far else ": thrown, a LIGHT's damage"), str(hp - d.knight.hp))
			check(d.item_key("right") == OWN and d.used.size() == 1 and d.in_hand.size() == n, "it's used, no card drawn")
			check((turned > 6.0) == (k == "greatsword") and absf(ang) < 0.01, "only the greatsword's spun round first", "%.1f" % turned)
	d = _with(["greatsword"], Vector2(-40, 0))
	_play(d, "card:100")
	d.stamina = 100
	d.plan("right:throw", d.knight.pos)
	_one(d)
	d._hurt(d.hero, d.knight, 5)
	_go(d)
	check(d.item_key("right") == "claymore" and d.swings == 5 and d.shots.is_empty(), "hit while spinning: still in his hands")


## The bow: a weapon card; LIGHT shoots it, held drawn it's harder; HEAVY
## swings it.
func _bow() -> void:
	var did := []
	for hold in [0, 4, 14, 30]:
		var d := _with(["bow"], Vector2(-60, 0))
		_play(d, "card:100")
		check(d.item_key("right") == "druid bow" and d.hands().size() == 1, "OAKEN BOW: in both hands")
		d.drawing = hold > 0
		d.plan("right:light", d.knight.pos + Vector2(0, 60 if hold > 0 else 0))
		var n := d.step_n
		for i in hold:
			_one(d)
			d.aim_bow(d.knight.pos)
		check(d.shots.is_empty(), "held %d steps: not shot yet" % hold)
		d.loose()
		var hp := d.knight.hp
		while d.shots.is_empty() and d.step_n - n < 60:
			_one(d)
		check(d.step_n - n == maxi(hold + 1, 10 + int(Acts.CARD_STAMINA["wind"])), "shot after its wind-up, or when he lets go", str(d.step_n - n))
		for i in 12:
			_one(d)
		did.append(hp - d.knight.hp)
		check(d.item_key("right") == OWN and d.used.size() == 1 and d.in_hand.size() == 0 and d.light_hits == 1 and d.bar == int(Acts.ITEMS["druid bow"]["fill"]) and d.hero.idle(), "one shot and it's gone, his own weapon back; it hit: the bow's fill in the bar")
	check(did[0] == 50 and did[1] == 50 and did[2] > 50 and did[2] < 100 and did[3] == 100, "harder the longer, up to twice, where it's aimed by then", str(did))
	# LIGHT BOW: two shots, then it's gone.
	var lb := _with(["light bow"], Vector2(-60, 0))
	_play(lb, "card:100")
	check(lb.item_key("right") == "light bow" and lb.swings == 2 and lb.draws_bow("right:light"), "LIGHT BOW: in both hands, two shots")
	for shot in 2:
		lb.stamina = 100
		var hp := lb.knight.hp
		_play(lb, "right:light")
		for i in 12:
			_one(lb)
		check(hp - lb.knight.hp == int(Acts.SHOTS["light arrow"]["dmg"]) and lb.in_hand.is_empty(), "LIGHT BOW: shot %d hits, no card drawn" % (shot + 1), str(hp - lb.knight.hp))
		check(lb.item_key("right") == ("light bow" if shot == 0 else OWN), "still held after the first, gone after the second")
	var d := _with(["bow", "heavy"], Vector2(-60, 0))
	_play(d, "card:100")
	d.drawing = true
	d.plan("right:light", d.knight.pos)
	_one(d)
	d._hurt(d.hero, d.knight, 5)
	_one(d)
	check(not d.drawing and d.shots.is_empty(), "hit while drawing: not shot")
	_go(d)
	check(d.item_key("right") == "druid bow" and d.swings == 1, "and he still has the bow")
	d.hero.pos = d.knight.pos + Vector2(-18, 0)
	d.stamina = 100
	var hp := d.knight.hp
	d.plan("card:101", d.knight.pos)
	_one(d)
	check(d.hero.pose["bow_swung"]["vis"] and not d.hero.pose["bow"]["vis"], "HEAVY: the bow swung")
	_go(d)
	check(hp - d.knight.hp == 40 and d.shots.is_empty() and not d.hero.pose["bow_swung"]["vis"] and d.hero.pose["bow"]["vis"], "it hits, nothing's shot", str(hp - d.knight.hp))
	check(d.item_key("right") == "druid bow" and d.swings == 1, "and its shot's still there")
	# It knocks them away, and he steps back out of it, safe.
	d = _with(["bow", "heavy"])
	_play(d, "card:100")
	d.stamina = 100
	var gap := d.hero.pos.distance_to(d.knight.pos)
	var kx := d.knight.pos.x
	var x := d.hero.pos.x
	d.plan("card:101", d.knight.pos)
	var safe := 0
	for i in 9 + int(Acts.CARD_STAMINA["wind"]) + int(Acts.CARD_STAMINA["rec"]):
		if d.current(d.hero).get("safe", false):
			safe += 1
		_one(d)
	check(absf(d.knight.pos.x - kx - 20.0) < 1.5 and absf(x - d.hero.pos.x - 24.0) < 1.5 and safe == 2 and d.hero.idle(),
		"HEAVY with the bow: he's knocked 20 px off, the druid 24 back, safe for those 2 steps", "%.1f, %.1f, %d" % [d.knight.pos.x - kx, x - d.hero.pos.x, safe])
	# An enemy's blade through him then does nothing.
	var took := {true: 0, false: 0}
	for dodging in [true, false]:
		for at in 14:
			d = _with(["bow", "heavy"], Vector2(-34, 0))
			_play(d, "card:100")
			d.stamina = 100
			if dodging:
				d.plan("card:101", d.knight.pos + Vector2(-100, 0))  # (away from him: back into his reach)
				for i in 6 + int(Acts.CARD_STAMINA["wind"]):
					_one(d)
			d.knight.cur = {}
			d.start_attack("sweep", d.knight)
			d.knight.cur["b"] = at
			var hp0: int = d.hero.hp
			for i in 2:
				d.step()
			took[dodging] += hp0 - d.hero.hp
	check(took[true] == 0 and took[false] > 0, "a sweep during those steps misses, standing there it hits", str(took))
	# Fire on it goes with the arrow.
	d = _with(["bow"], Vector2(-60, 0))
	_play(d, "card:100")
	d.coat = "fire"
	d.plan("right:light", d.knight.pos)
	for i in 14:
		if not d.knight.burns.has("fire"):
			_one(d)
	check(d.coat == "" and d.knight.burns.has("fire"), "FIRE on the bow: a burning arrow")
	# By mouse and by touch.
	for touch in [false, true]:
		var m = load("res://scenes/duel.tscn").instantiate()
		root.add_child(m)
		m.touch = touch
		m.begin()
		d = m.duel
		d.in_hand = [{"n": 100, "k": "bow"}]
		_play(d, "card:100")
		m.tool = "right:light"
		check(m.buttons().any(func(b): return b[1] == "right:light" and "HEAVY SHOT" in b[2]), "LIGHT's button is HEAVY SHOT")
		m._camera(0.0)
		if touch:
			m.hover = Vector2(250, 60)
			m.aimed = true
		m._press(Vector2(250, 60))
		check(m.held == "draw" and d.drawing, "pressed: he draws it")
		for i in 14:
			m._step()
		check(d.drawn == 7 - int(Acts.CARD_STAMINA["wind"]) and d.shots.is_empty(), "held: still drawn", str(d.drawn))
		var up := InputEventMouseButton.new()
		up.button_index = MOUSE_BUTTON_LEFT
		m._unhandled_input(up)
		m._step()
		check(m.held == "" and d.shots.size() + d.gone.size() > 0, "let go: shot")
		m.free()


## Chests: walked up to, they open; a card from one, or none.
func _chests() -> void:
	var map := {"area": Rect2(0, 0, 300, 160), "start": Vector2(60, 80), "foes": [{"k": "archer", "at": Vector2(290, 10)}], "chests": [Vector2(100, 80), Vector2(60, 140)]}
	var d := CardDuel.new(1, Acts.DECK, map)
	d.foes[0].hp = 100000
	d.in_hand = []
	var all := _all(d)
	for i in 20:
		if d.offer.is_empty() and d.hero.idle():
			d.plan("move", Vector2(100, 80))
		d.step()
	var ks := {}
	for c in d.offer:
		ks[c["k"]] = true
	check(d.offer.size() == 3 and ks.size() == 3 and d.chests[0]["open"] and not d.chests[1]["open"], "a chest walked up to: three different cards")
	check(d.hero.idle() and not d.plan("wait", d.hero.pos), "he does nothing until one's chosen")
	var k: String = d.offer[1]["k"]
	var n := d.take(1)
	check(d.in_hand.size() == 1 and d.in_hand[0] == {"n": n, "k": k} and _all(d) == all + 1 and d.offer.is_empty(), "taken: in his hand")
	d.step()
	check(d.offer.is_empty(), "an open chest stays open")
	d.hero.pos = Vector2(60, 130)
	d.step()
	for i in 5 - d.in_hand.size():
		d.draw_card()
	all = _all(d)
	k = d.offer[0]["k"]
	d.take(0)
	check(d.in_hand.size() == 5 and d.deck[-1]["k"] == k and _all(d) == all + 1, "his hand full: on top of the deck")
	d.chests[0]["open"] = false
	d.hero.pos = Vector2(100, 90)
	d.step()
	d.skip()
	check(d.offer.is_empty() and _all(d) == all + 1 and d.plan("wait", d.hero.pos), "skipped: no card, and on he goes")
	# On the screen: the first room cleared.
	var m = load("res://scenes/duel.tscn").instantiate()
	root.add_child(m)
	m.touch = true
	m.begin()
	d = m.duel
	for j in d.foes.size():
		if d.homes[j] == 0:
			d.foes[j].hp = 0
	m.held = "wait"
	m.u = 1.0
	m._step()
	check(m.offering() and m.held == "", "on the screen: the room's cards, nothing held any more")
	check(m.offer_buttons().is_empty(), "but not till they're all down")
	_settle(m)
	var at: Vector2 = Rect2(m.offer_buttons()[2][0]).get_center()
	var had := d.in_hand.size()
	m._press(at)
	check(m.chosen == 2 and d.in_hand.size() == had, "a card tapped: picked")
	m._press(at)
	check(d.in_hand.size() == had + 1 and m.card_stack()[-1] == d.in_hand[-1]["n"], "again: taken, in front of his hand")
	m.free()


## Till everyone's down and the words have gone.
func _settle(m) -> void:
	for i in 100:
		if not m.duel.settling():
			return
		m._process(0.05)


## Running where it's cleared, walking into where it isn't.
func _paces() -> void:
	var d := CardDuel.new(1, Acts.DECK, Acts.MAP)
	d.step()
	check(not d.run, "the first room: walking")
	d.hero.pos = Vector2(300, 100)
	_clear(d, 0)
	check(d.run, "cleared: running")
	d.skip()
	d.toggle_run()
	d.step()
	check(not d.run, "told to walk, he walks")
	d.toggle_crouch()
	d.step()
	check(not d.run, "crouching: no running")
	d.toggle_crouch()
	d.step()
	check(d.run, "up again: running")
	d.plan("move", Vector2(440, 100))
	var slow := 0.0
	for i in 40:
		d.step()
		if not d.run:
			slow = d.hero.pos.x
			break
	check(slow > 359.0 and slow < 372.0 and not d.doors[0]["open"], "walking again a few steps before the next door", str(slow))
	d.step()
	check(is_equal_approx(d.hero.pos.x, slow + 4.0), "the same walk, slower", str(d.hero.pos.x))
	for f in d.foes:
		f.pos = Vector2(820, 600) if d.homes[d.foes.find(f)] == 1 else f.pos
	for i in 40:
		d.step()
	check(d.hero.pos.x > 430.0 and not d.run, "and on into it, walking", str(d.hero.pos))


## LIGHT straight after LIGHT: the swing back.
func _combos() -> void:
	var d := _with([], Vector2(60, 0))
	for it in [["longsword", "ls"], ["claymore", "cm2"]]:
		d._hold_item(it[0])
		d.endless_stamina = true
		var at := d.hero.pos + Vector2(40, 0)
		var clips := []
		for i in 3:
			clips.append(d.shape("right:light", at)["steps"][0]["clip"])
			_play(d, "right:light")
		check(clips == [it[1] + "_light", it[1] + "_back", it[1] + "_light"], it[0] + ": one way, then back, then again", str(clips))
		_play(d, "wait")
		check(d.shape("right:light", at)["steps"][0]["clip"] == it[1] + "_light", "after a WAIT: the first swing")
		_play(d, "right:light")
		_play(d, "wait")
		check(d.shape("right:light", at)["steps"][0]["clip"] == it[1] + "_light", "a step between: no swing back")


## A soldier's torch swung into him sets him burning; its sword doesn't.
func _torch_swing() -> void:
	var d := CardDuel.new(1, [], {"area": Rect2(0, 0, 300, 160), "start": Vector2(60, 80), "foes": [{"k": "soldier", "at": Vector2(160, 80), "light": "torch"}]})
	var s: Unit = d.foes[0]
	for k in ["torch", "slash"]:
		d.hero.burns = {}
		d.hero.pos = s.pos + Vector2(float(Acts.SOLDIER["reach"]), 0)
		d.hero.was = {}
		s.ang = 0.0
		s.cur = {}
		d.start_attack(k, s)
		var burnt := false
		for i in 12:
			if s.idle():
				break
			d.plan("wait", d.hero.pos)
			d.step()
			burnt = burnt or d.hero.burns.has("fire")
		check(burnt == (k == "torch"), "a soldier's %s: %s" % [k, "burning" if k == "torch" else "not burning"], "hp %d burns %s" % [d.hero.hp, d.hero.burns])


## TESTING: one card, picked from the list, there again once it's used.
func _testing() -> void:
	var m = load("res://scenes/duel.tscn").instantiate()
	root.add_child(m)
	m._start(true, true)
	var d: CardDuel = m.duel
	check(d.in_hand.size() == 1 and d.deck.is_empty(), "TESTING: one card, no deck")
	var tap := func(id: String):
		for b in m.pick_buttons():
			if b[1] == id:
				m._press(Rect2(b[0]).get_center())
	tap.call("pick")
	var all := []
	for s in m.pick_sections():
		tap.call("pick sec:" + s[0])
		all.append_array(m.pick_buttons().filter(func(b): return String(b[1]).begins_with("pick:")).map(func(b): return String(b[1]).trim_prefix("pick:")))
	all.sort()
	var want := d.pickable()
	want.sort()
	check(m.pick_open and all == want and "roots" in want and not "spit" in want, "its list: all the druid's, a kind at a time")
	tap.call("pick sec:AREAS")
	tap.call("pick:roots")
	check(not m.pick_open and d.in_hand[0]["k"] == "roots" and m.tool == "card:0", "one picked: it's his, ready to aim")
	for i in 2:
		d.stamina = 100
		d.plan("card:0", d.hero.pos + Vector2(30, 0))
		_go(d)
	check(d.areas.size() == 2 and d.in_hand.size() == 1 and d.used.is_empty(), "used twice, and still there")
	d.pick("wild shape")
	d.stamina = 100
	d.plan("card:0", d.hero.pos)
	_go(d)
	check(not d.druid.is_empty() and d.in_hand[0]["k"] == "heavy snap" and "spit" in d.pickable(), "the beetle: its own list")
	d.plan("turn back", d.hero.pos)
	_go(d)
	check(d.in_hand.size() == 1 and d.in_hand[0]["k"] == "wild shape", "and back")
	m.open_settings()
	for b in m.settings_buttons():
		if String(b[1]).begins_with("endless:"):
			m._settings_tap(b[1])
	m.settings_open = false
	d._hurt(d.hero, d.foes[0], 50)
	d.stamina = 10
	d.step()
	check(d.hero.hp == d.hero.max_hp and d.stamina == d.stamina_max, "SETTINGS: endless health and stamina")
	_clear(d, 0)
	check(d.offer.is_empty(), "a room cleared: no cards offered")
	m.free()


## Open flames and what's grown; aiming it, locked on.
func _open_flames() -> void:
	var room := func(light: String) -> CardDuel:
		var d := CardDuel.new(1, Acts.DECK, {"area": Rect2(0, 0, 400, 200), "start": Vector2(40, 100),
			"lights": [{"k": "campfire", "at": Vector2(200, 100)}],
			"foes": [{"k": "soldier", "at": Vector2(320, 100), "light": light}]})
		d.foes[0].cur = d._act("stagger", range(60).map(func(_i): return {"ph": "stagger"}))
		return d
	var grow := func(d: CardDuel, k: String, at: Vector2):
		d.areas.append({"k": k, "at": at, "left": 40, "fire": false})
		d.plan("wait", d.hero.pos)
		d.step()
	for k in ["roots", "thorns"]:
		var d: CardDuel = room.call("lantern")
		grow.call(d, k, Vector2(180, 100))
		check(d.areas[0]["fire"], "a campfire lights %s" % k)
	var d: CardDuel = room.call("lantern")
	grow.call(d, "poison cloud", Vector2(220, 100))
	check(d.blasts.size() == 1, "and blows up a poison cloud")
	check(not d._in_arena(d.hero, Vector2(206, 100)), "nobody walks through it")
	d = room.call("lantern")
	grow.call(d, "poison cloud", d.foes[0].pos)
	check(d.blasts.is_empty() and d.foes[0].burns.has("poison"), "a lantern doesn't light a poison cloud")
	d = room.call("torch")
	grow.call(d, "poison cloud", d.foes[0].pos)
	check(d.blasts.size() >= 1, "a torch held in it does")
	d = room.call("torch")
	d.foes[0].hp = 1000
	d.foes[0].burns["poison"] = 5
	d.plan("wait", d.hero.pos)
	d.step()
	check(d.blasts.size() == 1, "and poisoned, whoever's holding one goes up")
	for k in ["roots", "thorns"]:
		d = room.call("torch")
		grow.call(d, k, d.foes[0].pos)
		for i in 3:
			d.plan("wait", d.hero.pos)
			d.step()
		check(not d.areas[0]["fire"], "%s: too low for a torch held to light" % k)
		d.foes[0].burns["fire"] = 5
		d.plan("wait", d.hero.pos)
		d.step()
		check(d.areas[0]["fire"], "%s: but its holder burning lights them" % k)
		d = CardDuel.new(1, Acts.DECK, {"area": Rect2(0, 0, 400, 200), "start": Vector2(40, 100),
			"foes": [{"k": "soldier", "at": Vector2(320, 100), "light": "torch"}, {"k": "soldier", "at": Vector2(380, 180)}]})
		d.foes[0].hp = 0
		d.plan("wait", d.hero.pos)
		d.step()
		grow.call(d, k, Vector2(d.dropped[0]["at"]) + Vector2(8, 0) if not d.dropped.is_empty() else d.foes[0].pos)
		for i in 6:
			d.plan("wait", d.hero.pos)
			d.step()
		check(not d.dropped.is_empty() and d.areas[0]["fire"], "%s: a torch dropped (its holder dead) lights them" % k)
	d = room.call("lantern")
	d.dropped.append({"k": "lantern", "from": Vector2(100, 50), "at": Vector2(100, 50), "step": d.step_n - 4, "breaks": true})
	grow.call(d, "thorns", Vector2(110, 50))
	check(d.areas[0]["fire"], "a lantern breaking lights thorns")
	d = room.call("lantern")
	d.flame = {"n": 9, "k": "fire", "t": 10.0}
	grow.call(d, "poison cloud", d.hero.pos)
	check(d.blasts.size() == 1 and d.hero.hp < d.hero.max_hp, "a flame in his hand sets off a poison cloud he's in")
	d = _with(["roots"], Vector2(-60, 0))
	d.target = d.knight
	check(not d.auto_aims("card:100") and d.auto_aims("right:light"), "locked on: areas aren't aimed at it, a swing is")
	var at := d.hero.pos + Vector2(0, 30)
	d.plan("card:100", at)
	_go(d)
	check(Vector2(d.areas[0]["at"]).distance_to(at) < 2.5, "it grows where it's aimed", str(d.areas[0]["at"]))


## Kills the enemies that started in area i.
func _clear(d: CardDuel, i: int) -> void:
	for j in d.foes.size():
		if d.homes[j] == i:
			d.foes[j].hp = 0
	d.step()


## The run: rooms cleared give cards, the elite room a relic, the boss
## relics and cards, then the next floor is harder.
func _floors() -> void:
	var d := CardDuel.new(1, Acts.DECK, Acts.MAP)
	check(d.chests.is_empty(), "no chests on the map")
	check(d.homes.count(0) > 0 and d.homes.count(1) > 0 and d.homes.count(2) > 0, "each room has its enemies")
	_clear(d, 0)
	check(d.offer.size() == 3 and d.offer.all(func(o): return not o.get("relic", false) and Acts.CARDS[o["k"]]["rarity"] == "common"),
		"the first room cleared: three cards", str(d.offer))
	d.take(0)
	d.step()
	check(d.offer.is_empty(), "only once")
	_clear(d, 1)
	check(d.message["s"] == "ELITE SLAIN", "the elite room: says so")
	check(d.offer.size() == 1 and d.offer[0]["relic"] and d.offer[0]["must"] and d.rewards.size() == 1, "the elite room: a relic, then cards")
	var r: String = d.offer[0]["k"]
	check(Acts.RELICS[r]["rarity"] in ["common", "uncommon"], "a common or uncommon one", r)
	d.skip()
	check(d.offer.size() == 1, "it can't be skipped")
	check(d.take(0) == -1 and d.relics == [r] and d.offer.size() == 3 and d.rewards.is_empty(), "taken: his; then the cards")
	d.skip()
	d.knight.hp = 0
	d.step()
	check(d.result == "" and d.boss_down and d.offer.size() == 4 and d.offer.slice(0, 3).all(func(o): return o["relic"] and Acts.RELICS[o["k"]]["rarity"] == "rare") and d.offer[3].get("fruit", false),
		"the boss dead: a choice of three rare relics, or a FRUIT", str(d.offer))
	for i in 3:
		d.step()
	check(d.result == "" and d.offer.size() == 4, "steps on: still not won, the rewards still there")
	check(not d.floor_done(), "not done yet")
	var r2: String = d.offer[1]["k"]
	d.take(1)
	check(d.offer.size() == 3 and not d.offer[0].get("relic", false), "then cards (no rare ones yet: commons)")
	var cards := d.every_card().size()
	d.take(0)
	check(d.floor_done() and d.relics == [r, r2], "then the floor's done")
	d.hero.hp = 77
	var d2 := CardDuel.new(1, d.all_cards(), Acts.MAP, 0, {}, d.carry())
	check(d2.floor_n == 2 and d2.every_card().size() == cards + 1 and d2.relics == [r, r2], "the next floor: his cards and relics")
	check(d2.hero.hp == mini(77, d2.hero.max_hp) and d2.bites == d2.bites_max(), "his health carried over, the bites full")
	check(d2.knight.max_hp == roundi(600 * 1.15) and d2.knight.hp == d2.knight.max_hp, "enemies 15% more health", str(d2.knight.max_hp))
	var d3 := CardDuel.new(1, Acts.DECK, Acts.MAP, 0, {}, {"floor": 3})
	check(d3.knight.max_hp == roundi(600 * 1.15 * 1.15), "and more again on the one after")
	d2.hero.hp = 500
	d2.hero.max_hp = 500
	d2._hurt(d2.hero, d2.foes[0], 100)
	check(d2.hero.hp == 385, "and 15% more damage", str(d2.hero.hp))
	# Relics.
	d = CardDuel.new(1, Acts.DECK, Acts.MAP, 0, {}, {"relics": ["oak heart", "wind seed"]})
	check(d.hero.max_hp == 240 and d.hero.hp == 240 and d.stamina_max == int(Acts.HERO["stamina"]) + 25, "OAK HEART, WIND SEED")
	# A FRUIT from the boss: its bites, kept on the next floor.
	d = CardDuel.new(1, Acts.DECK, Acts.MAP)
	d.offer = [{"n": -1, "k": "fruit", "fruit": true}]
	var b0 := d.bites
	d.take(0)
	check(d.fruit == 2 and d.bites == b0 + int(Acts.HERO["bites"]), "a FRUIT taken: its bites")
	d.bites = 0
	d2 = CardDuel.new(1, Acts.DECK, Acts.MAP, 0, {}, d.carry())
	check(d2.fruit == 2 and d2.bites == 2 * int(Acts.HERO["bites"]), "the next floor: both, full")
	d._gain("thick rind")
	check(d.bites == 2 and d.bites_max() == 2 * (int(Acts.HERO["bites"]) + 1), "THICK RIND: a bite more a FRUIT", str(d.bites))
	var mx := d.hero.max_hp
	check(d.bite()["hp"] == mx * int(Acts.HERO["bite"]) / 100 and d.bite()["left"] == int(Acts.HERO["fill"]), "a bite")
	d._gain("sweet pulp")
	check(d.bite()["hp"] == mx * (int(Acts.HERO["bite"]) + 10) / 100, "SWEET PULP: more")
	var again := false
	for i in 200:
		again = again or d._relic_offer({"common": 1}, 1).any(func(o): return o["k"] == "sweet pulp")
	d._gain("sweet pulp")
	check(again and d.bite()["hp"] == mx * (int(Acts.HERO["bite"]) + 20) / 100, "offered again, and twice as much")
	var third := false
	for i in 200:
		third = third or d._relic_offer({"common": 1}, 1).any(func(o): return o["k"] == "sweet pulp")
	check(not third, "not a third time")
	d._gain("slow honey")
	check(d.bite()["hp"] == 2 * (mx * (int(Acts.HERO["bite"]) + 20) / 100) and d.bite()["left"] == 71, "SLOW HONEY: twice, slower")
	# A fight: walking into a room with enemies still in it, his hand and
	# the played cards back and a new hand (a marked one first); the rest
	# carries on. A cleared room doesn't.
	d = CardDuel.new(1, Acts.DECK, Acts.MAP)
	var room := -1
	for i in Acts.MAP["areas"].size():
		if i != d.fight_room and d.room_live(i):
			room = i
			break
	d.offer = []
	d._gain("chosen blow")
	check(d.offer.size() == 1 and d.offer[0]["k"] == "heavy" and d.offer[0]["must"], "CHOSEN BLOW: pick one of his MELEE cards", str(d.offer))
	d.take(0)
	check(d.marks == {"chosen blow": "heavy"} and d.mark_keys("chosen shot").is_empty(), "marked; CHOSEN SHOT: none he could pick")
	var all := d.every_card().size()
	d.used.append_array(d.in_hand)
	d.in_hand = []
	d.hero.pos = Rect2(Acts.MAP["areas"][room]).get_center()
	for f in d.foes:
		f.aware = false
	d.bar = 2
	d.light_hits = 4
	d.weapon = {"n": 98, "k": "ice dagger"}
	d.swings = 3
	d.step()
	check(d.weapon.get("n", -1) == 98, "a weapon of a card carries on")
	d.weapon = {}
	d.swings = 0
	check(d.fight_room == room and d.in_hand.size() == int(Acts.CARD_RULES["deal"]) and d.in_hand[0]["k"] == "heavy" and d.used.is_empty()
		and d.every_card().size() == all and d.bar == 2 and d.light_hits == 4, "into a fight: a new hand, the marked card first; the bar as it was", str(d.in_hand))
	for j in d.foes.size():
		if d.homes[j] == room:
			d.foes[j].hp = 0
	var held2 := d.in_hand.duplicate()
	d.fight_room = -1
	d.step()
	check(d.in_hand == held2, "a room with none left: nothing")
	# GREEN BLOOD: every second kill a bite, counted on across floors.
	d = CardDuel.new(1, Acts.DECK, Acts.MAP, 0, {}, {"relics": ["green blood"]})
	d.bites = 0
	d.foes[1].hp = 1
	d.foes[1].burns["fire"] = 1
	d.step()
	check(d.bites == 0 and d.kills == 1, "GREEN BLOOD: one kill, nothing yet")
	d2 = CardDuel.new(1, Acts.DECK, Acts.MAP, 0, {}, d.carry())
	d2.bites = 0
	d2.foes[1].hp = 1
	d2.foes[1].burns["fire"] = 1
	d2.step()
	check(d2.bites == 1, "the second, on the next floor: a bite back")
	# REACTIVE SHELL: a hit he takes draws.
	d = CardDuel.new(1, Acts.DECK, Acts.MAP, 0, {}, {"relics": ["reactive shell"]})
	var held := d.in_hand.size()
	d._hurt(d.hero, d.foes[0], 5)
	check(d.in_hand.size() == held + 1, "REACTIVE SHELL: hit, a card")
	d._gain("heartwood")
	check(d.most() == int(Acts.CARD_RULES["most"]) + 2, "HEARTWOOD: 2 more held")
	# SHRUB FIRE: only outside; fire on one long enough and it catches, burns,
	# spreads, and is gone.
	check(Acts.MAP["shrubs"].all(func(r): return Acts.MAP["outside"].any(func(i): return Rect2(Acts.MAP["areas"][i]).encloses(r))), "shrubs only outside")
	d = CardDuel.new(1, Acts.DECK, Acts.MAP, 0, {}, {})
	var sr: Rect2 = d.shrubs[0]
	check(not d.in_shrub(sr, sr.position + Vector2(0.5, 0.5)) and d.in_shrub(sr, sr.get_center()), "a shrub's not a box")
	d.areas.append({"k": "roots", "at": sr.get_center(), "left": 999, "fire": true, "r": 6.0})
	for i in int(Acts.SHRUB_FIRE["dry"]) - 1:
		d._shrub_fire()
	check(not d.afire.has(sr), "fire on it: not at once")
	d._shrub_fire()
	check(d.afire.has(sr), "long enough: it catches")
	d.areas = []
	d.foes[0].pos = sr.get_center()
	d._shrub_fire()
	check(d.foes[0].burns.has("fire") and d.dry.has(d.shrubs[1]), "anyone in it alight, the next one drying")
	for i in int(Acts.SHRUB_FIRE["burn"]):
		d._shrub_fire()
	check(not sr in d.shrubs and d.shrub_at(sr.get_center()) == Rect2(), "burnt: gone")
	# Darkness: in his line of sight, dark ground only near him.
	d.day = null
	d.light.fill(0)
	d._see()
	var h := d.square(d.hero.pos)
	var near_ok := true
	var far_hid := true
	var any_far := false
	for i in d.view.size():
		if d.view[i] == 0:
			continue
		var dd := Vector2(i % d.fog_size.x - h.x, i / d.fog_size.x - h.y).length() * Acts.FOG
		if dd <= Acts.DARK_SIGHT - Acts.FOG:
			near_ok = near_ok and d.sight[i] == 1
		elif dd > Acts.DARK_SIGHT + Acts.FOG:
			any_far = true
			far_hid = far_hid and d.sight[i] == 0
	check(near_ok and far_hid and any_far, "dark: only near him")
	# The commons.
	d = CardDuel.new(1, Acts.DECK, Acts.MAP, 0, {}, {"relics": ["soft moss", "hard bark", "seed pouch"]})
	check(d.in_hand.size() == int(Acts.CARD_RULES["deal"]) + 1, "SEED POUCH: a card more")
	var hpm := d.hero.hp
	d._hurt(d.hero, d.foes[0], 10)
	d._hurt(d.hero, d.foes[0], 10)
	check(hpm - d.hero.hp == 15, "SOFT MOSS: the first hit half", str(hpm - d.hero.hp))
	d.shield = {"k": "shield"}
	d.blocks_left = 5
	d.gear["left"] = ["kite shield", "kite shield"]
	d.guard = true
	var g0: Dictionary = d.guarding(d.hero)
	check(not g0.is_empty() and float(g0.get("cut", 0.0)) == 0.0 and g0.get("arrows", false), "HARD BARK: GUARD stops it all, arrows too", str(g0))
	d._blocked(d.hero.pos)
	check(d.blocks_left == 5 and not d.bark, "used before the shield's")
	d.step_n += 1
	check(d.guarding(d.hero) == d.guard_spec(), "once")
	d._new_fight()
	check(d.moss and d.bark, "back for the next fight")
	d._new_fight()
	check(d.bark, "(one, not two)")
	d = CardDuel.new(1, Acts.DECK, Acts.MAP, 0, {}, {"relics": ["light feet", "tough skin", "hearty meal", "clean cut", "green shoot"]})
	check(d.cost("roll") == int(Acts.CARD_STAMINA["times"]) * int(Acts.HERO["roll"]["st"]) - 10, "LIGHT FEET")
	d._hurt(d.hero, d.foes[0], 1)
	check(d.hero.cur["steps"].size() == int(Acts.HERO["hurt"]) - 1, "TOUGH SKIN")
	d.bar = 0
	d._hurt(d.foes[1], d.hero, 1)
	var b1 := d.bar
	d._hurt(d.foes[1], d.hero, 1)
	check(b1 == 1 and d.bar == 1, "GREEN SHOOT: only the first hit", "%d %d" % [b1, d.bar])
	d.foes[1].hp = 1
	d.foes[1].burns["fire"] = 1
	d.step()
	check(d.bar == 2, "CLEAN CUT: a kill, 1", str(d.bar))
	d.hero.cur = {}
	d.stamina = 0
	d.mends = []
	d.hero.cur = d._act("drink", [{"ph": "drink", "bite": true}])
	d.step()
	check(d.stamina == d.stamina_max, "HEARTY MEAL: a bite, all the stamina")
	d = CardDuel.new(1, Acts.DECK, Acts.MAP, 0, {}, {"relics": ["still water", "bark guard"]})
	d.stamina = 0
	d.plan("wait", d.hero.pos)
	d.step()
	check(d.stamina == 2 * int(Acts.HERO["stamina_back"]), "STILL WATER: WAIT, twice", str(d.stamina))
	d.stamina = 0
	d.guard = true
	d.step()
	check(d.stamina == int(Acts.HERO["stamina_back"]), "BARK GUARD: full speed with GUARD", str(d.stamina))
	d = CardDuel.new(1, Acts.DECK, Acts.MAP, 0, {}, {"relics": ["shade leaf"]})
	var sf: Unit = d.foes[0]
	sf.aware = false
	d.hero.pos = sf.pos + Vector2.from_angle(sf.ang) * 40.0
	d.step()
	check(not sf.aware, "SHADE LEAF: not on first sight")
	for i in 3:
		d.step()
	check(sf.aware, "a little later, it has")
	# BURNING SAP and STICKY SAP: his blade's hit, then not for a while.
	d = CardDuel.new(1, Acts.DECK, Acts.MAP, 0, {}, {"relics": ["burning sap", "sticky sap"]})
	var f: Unit = d.foes[1]
	d._hurt(f, d.hero, 1)
	check(f.burns.has("fire") and f.sticky, "BURNING SAP, STICKY SAP: alight, slowed")
	f.burns = {}
	f.sticky = false
	d._hurt(f, d.hero, 1)
	check(not f.burns.has("fire") and not f.sticky, "not again so soon")
	d.step_n += 71
	d._hurt(f, d.hero, 1)
	check(f.burns.has("fire") and f.sticky, "5 seconds on: again")
	var tk := ""
	for k2 in Acts.SHOTS:
		if Acts.SHOTS[k2].get("thrown", false):
			tk = k2
			break
	f.burns = {}
	f.sticky = false
	d.step_n += 71
	d.flying = {"k": tk, "coat": ""}
	d._hurt(f, d.hero, 1)
	d.flying = {}
	check(f.burns.has("fire") and f.sticky, "a throw too", tk)
	var k := String(d.foe_data(f)["attacks"][0])
	d.start_attack(k, f)
	var atk: Dictionary = d.foe_data(f)[k]
	check(d.attack_steps(atk).size() + int(atk.get("hold", 0)) + int(atk["wind"]) == f.cur["steps"].size() and not f.sticky, "its next wind-up twice as long")
	# ROLLING THORN: through an enemy, hitting it once.
	d = CardDuel.new(1, Acts.DECK, Acts.MAP, 0, {}, {"relics": ["rolling thorn"]})
	f = d.foes[1]
	d.bar = 0
	d.hero.pos = f.pos + Vector2(-14, 0)
	f.cur = d._act("stagger", range(20).map(func(_i): return {"ph": "stagger"}))
	f.ang = PI  # (facing him: not from behind)
	f.aware = true
	var hp0 := f.hp
	d.plan("roll", f.pos + Vector2(40, 0))
	for i in int(Acts.HERO["roll"]["steps"]):
		d.step()
	check(d.hero.pos.x > f.pos.x and f.hp == hp0 - int(Acts.ITEMS[OWN]["does"]["light"]["dmg"]) and d.bar == d.fill_of(),
		"ROLLING THORN: through it, hit once as a LIGHT", "%s %s %d" % [d.hero.pos, f.pos, f.hp])
	# With a bow: its shot's damage, no shot used.
	d = CardDuel.new(1, Acts.DECK, Acts.MAP, 0, {}, {"relics": ["rolling thorn"]})
	d.weapon = {"n": 99, "k": "bow"}
	d.gear["right"][d.up["right"]] = "druid bow"
	d.swings = 1
	f = d.foes[1]
	d.hero.pos = f.pos + Vector2(-14, 0)
	f.cur = d._act("stagger", range(20).map(func(_i): return {"ph": "stagger"}))
	f.ang = PI
	f.aware = true
	hp0 = f.hp
	d.plan("roll", f.pos + Vector2(40, 0))
	for i in int(Acts.HERO["roll"]["steps"]):
		d.step()
	check(f.hp == hp0 - int(Acts.SHOTS["heavy arrow"]["dmg"]) and d.swings == 1, "with a bow: its shot's damage, no shot used", str(hp0 - f.hp))
	d = CardDuel.new(1, Acts.DECK, Acts.MAP)
	var loud := d.noise(true)
	d._gain("moss soles")
	check(is_equal_approx(d.noise(true), loud - float(Acts.HERO["run_noise"]) / 2.0), "MOSS SOLES: running half as loud")
	var far := d.spot(d.hero.pos + Vector2(300, 0)).distance_to(d.hero.pos)
	d._gain("far branch")
	d._gain("deep soil")
	check(d.spot(d.hero.pos + Vector2(300, 0)).distance_to(d.hero.pos) > far + 10.0, "FAR BRANCH: areas further off")
	check(is_equal_approx(d.area_r("roots"), float(Acts.AREAS["roots"]["r"]) * 1.25), "DEEP SOIL: wider")
	d = _with(["shield"])
	d._gain("ironbark")
	_play(d, "card:100")
	check(d.blocks_left == int(Acts.CARDS["shield"]["blocks"]) + 2, "IRONBARK: two more hits", str(d.blocks_left))
	d = _with([])
	var plain := d.hit_times(d.knight)
	d._gain("briar grip")
	check(is_equal_approx(d.hit_times(d.knight), plain * 1.2), "BRIAR GRIP: 20% harder")
	d = _with(["poison darts"], Vector2(-90, 0))
	d._gain("split seed")
	_play(d, "card:100")
	d.plan(d.hand_key(d.readied[0]), d.knight.pos)
	var most := 0
	for i in 8:
		_one(d)
		most = maxi(most, d.shots.size() + d.gone.size())
	check(most == 2 * CardDuel.fan("poison dart").size(), "SPLIT SEED: two of each shot", str(most))
	d = _with(["fire"], Vector2(-90, 0))
	d._gain("split seed")
	_play(d, "card:100")
	d.plan("flame:throw", d.knight.pos)
	most = 0
	for i in 8:
		_one(d)
		most = maxi(most, d.shots.size() + d.gone.size())
	check(most == 2 and d.flame.is_empty(), "and two flames thrown (one card)", str(most))
	d = CardDuel.new(1, Acts.DECK, Acts.MAP, 0, {}, {"relics": ["bloom"]})
	d.hero.hp = 100
	_clear(d, 0)
	check(d.hero.hp == 150, "BLOOM: a room cleared heals")
	d = CardDuel.new(1, Acts.DECK, Acts.MAP, 0, {}, {"relics": ["quick sap"]})
	d.deck.append_array(range(10).map(func(i): return {"n": 200 + i, "k": "roots"}))
	d.light_hits = int(Acts.CARD_RULES["new hand"])
	d.new_hand()
	check(d.in_hand.size() == mini(int(Acts.CARD_RULES["fresh"]) + 2, int(Acts.CARD_RULES["most"])), "QUICKSAP: a new hand draws more (as many as he can hold)")
	d = CardDuel.new(1, Acts.DECK, Acts.MAP)
	var was := d.all_cards()
	d._gain("wild graft")
	var now := d.all_cards()
	var changed := 0
	for i in was.size():
		if was[i] != now[i]:
			changed += 1
	check(changed == was.filter(func(k): return Acts.CARDS[k].get("rarity", "") == "common").size(), "WILD GRAFT: every common card changed (no uncommons yet: other commons)", str(now))
	# On the screen: the boss's rewards, then the next floor.
	var m = load("res://scenes/duel.tscn").instantiate()
	root.add_child(m)
	m.touch = true
	m.begin()
	m.duel.knight.hp = 0
	m.held = "wait"
	m.u = 1.0
	m._step()
	check(m.duel.message["s"] == "BOSS SLAIN" and m.offer_buttons().is_empty(), "the boss dead: the words first")
	_settle(m)
	check(m.duel.message.is_empty(), "which fade away")
	check(m.offering() and m.offer_buttons().size() == 5, "on the screen: three relics, a FRUIT above them, and SKIP")
	for t in 4:  # (a relic, a card; a CHOSEN relic's card to pick as well)
		if not m.offering():
			break
		var at: Vector2 = Rect2(m.offer_buttons()[0][0]).get_center()
		m._press(at)
		m._press(at)
	check(m.duel.floor_n == 2 and not m.offering() and m.duel.relics.size() == 1, "taken a relic and a card: the next floor", str(m.duel.floor_n))
	m.free()


## RUN: further a step than walking, for stamina, until it's gone.
func _runs() -> void:
	for way in ["move", "steer"]:
		var d := CardDuel.new(1, Acts.DECK, {"area": Rect2(0, 0, 900, 160), "start": Vector2(40, 80), "foes": [{"k": "archer", "at": Vector2(890, 10)}]})
		d.foes[0].cur = d._act("stagger", range(200).map(func(_i): return {"ph": "stagger"}))
		d.foes[0].aware = true
		d.toggle_guard()
		d.toggle_run()
		d.plan(way, Vector2(800, 80))
		d.step()
		var r := d.run_st()
		check(is_equal_approx(d.hero.pos.x, 48.0) and d.stamina == 100 - r, "running (%s): 8 px for %d stamina" % [way, r], "%s %d" % [d.hero.pos, d.stamina])
		for i in 24:
			if d.hero.idle():
				d.plan(way, Vector2(800, 80))
			d.step()
		# (running till too little's left, then walking, getting it back)
		var runs := 100 / r
		var walks := 25 - runs
		var back := int(Acts.HERO["stamina_back"])
		check(is_equal_approx(d.hero.pos.x, 40.0 + runs * 8.0 + walks * 4.0) and d.stamina == 100 - runs * r + walks * back and not d.run, "until it's gone (%s)" % way, "%s %d" % [d.hero.pos, d.stamina])
		var st := d.stamina
		var px := d.hero.pos.x
		if d.hero.idle():
			d.plan(way, Vector2(800, 80))
		d.step()
		check(is_equal_approx(d.hero.pos.x, px + 4.0) and d.stamina == st + back, "then he walks, getting it back (%s)" % way, "%s %d" % [d.hero.pos, d.stamina])
	var free := CardDuel.new(1, Acts.DECK, {"area": Rect2(0, 0, 900, 160), "start": Vector2(40, 80), "foes": [{"k": "archer", "at": Vector2(890, 10)}]})
	free.foes[0].cur = free._act("stagger", range(200).map(func(_i): return {"ph": "stagger"}))
	free.stamina = 50
	free.toggle_run()
	free.plan("move", Vector2(800, 80))
	for i in 40:
		free.step()
	check(is_equal_approx(free.hero.pos.x, 360.0) and free.stamina == 100 and free.run, "no enemy about: running's free", "%s %d" % [free.hero.pos, free.stamina])
	var d := CardDuel.new(1)
	var quiet := d.noise()
	d.hero.cur = d._act("move", [{"ph": "move", "to": d.hero.pos, "run": true}])
	check(d.noise() == quiet + float(Acts.HERO["walk_noise"]) + float(Acts.HERO["run_noise"]), "running: louder", "%s %s" % [quiet, d.noise()])
	d.hero.cur = {}
	d.toggle_crouch()
	d.toggle_run()
	check(d.run and not d.hero.crouch, "RUN: he stands up")
	d.toggle_crouch()
	check(not d.run, "CROUCH: no more running")
	var m = load("res://scenes/duel.tscn").instantiate()
	root.add_child(m)
	m.touch = true
	m.begin()
	var tap := func(list: Array, id: String):
		for b in list:
			if b[1] == id:
				m._press(Rect2(b[0]).get_center())
	tap.call(m.buttons(), "move")
	check(m.duel.run and m.menu == "", "MOVE tapped again: RUN")
	tap.call(m.buttons(), "move")
	check(not m.duel.run, "and again: WALK")
	tap.call(m.buttons(), "settings")
	check(m.settings_open, "SETTINGS tapped: its screen")
	var t0: float = m.world
	m.held = "wait"
	m._process(0.1)
	check(m.world == t0, "the fight waits under it")
	tap.call(m.settings_buttons(), "walk:to")
	tap.call(m.settings_buttons(), "back")
	check(m.walk == "to" and not m.settings_open, "SETTINGS: how he walks, then BACK")
	m.touch = false
	m.typed = true
	check(m.buttons().any(func(b): return String(b[2]).begins_with("W ")), "keys used: the key letters show")
	m.typed = false
	check(not m.buttons().any(func(b): return String(b[2]).begins_with("W ")), "the screen touched: they don't")
	tap.call(m.buttons(), "settings")
	tap.call(m.settings_buttons(), "keys:on")
	m.settings_open = false
	check(m.keys == "on" and m.buttons().any(func(b): return String(b[2]).begins_with("W ")), "SETTINGS: key letters ON")
	tap.call(m.buttons(), "settings")
	tap.call(m.settings_buttons(), "keys:off")
	m.settings_open = false
	m.typed = true
	check(not m.buttons().any(func(b): return String(b[2]).begins_with("W ")), "SETTINGS: key letters OFF")
	m.keys = "auto"
	m.touch = true
	tap.call(m.buttons(), "settings")
	tap.call(m.settings_buttons(), "nums:font")
	check(m.nums == "font" and not Pal.nums_block, "SETTINGS: world numbers in the font")
	tap.call(m.settings_buttons(), "nums:blocky")
	m.settings_open = false
	Pal.use("metamorphous")
	check(Pal.title("OAKEN SHIELD") == "Oaken Shield" and Pal.width("OAKEN SHIELD") > 0, "a font: each word a capital, measured in it")
	Pal.use("")
	# THUMBSTICK: the way it's pushed, not toward the finger.
	for way in ["stick", "auto"]:
		m.begin()
		m.walk = way
		var h: Vector2 = m.duel.hero.pos
		var p: Vector2 = m.VIEW.get_center() + Vector2(0, 50)  # (below him)
		m._press(p)
		m.hover = p + Vector2(10, 0)
		m.u = 1.0
		m._steer()
		check(m.held == "walk" and is_equal_approx(m.duel.hero.pos.x - h.x, 4.0) and absf(m.duel.hero.pos.y - h.y) < 0.01, "%s: pushed right, he walks right" % way, str(m.duel.hero.pos - h))
		m.hover = p + Vector2(30, 0)
		m.u = 1.0
		h = m.duel.hero.pos
		m._steer()
		var ran: float = m.duel.hero.pos.x - h.x
		check(is_equal_approx(ran, 8.0 if way == "auto" else 4.0), "%s: pushed far: %s" % [way, "runs" if way == "auto" else "still walks"], str(ran))
		m.held = ""
		m._let_go_walk()
	# THUMBSTICK BOTTOM (LANDSCAPE): the right column's, whatever tool's picked.
	m.begin()
	m.walk = "pad"
	m.tool = "right:light"
	var h0: Vector2 = m.duel.hero.pos
	m.u = 1.0
	m._press(m.PAD_LAND)
	m.pad_at = m.PAD_LAND + Vector2(10, 0)
	m.u = 1.0
	m._steer()
	check(m.held == "walk" and m.pad_held and m.duel.hero.pos.x > h0.x and m.tool == "right:light", "THUMBSTICK BOTTOM: pushed right, he walks right", str(m.duel.hero.pos - h0))
	var up := InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_LEFT
	m._unhandled_input(up)
	check(m.held == "" and not m.pad_held and m.duel.hero.idle(), "let go: he stops")
	check(not m.buttons().any(func(b): return b[1] == "new hand" and Rect2(b[0]).has_point(m.PAD_LAND)), "NEW HAND out of its way")
	m.walk = "hold"
	# MAIN MENU is in SETTINGS.
	tap.call(m.buttons(), "settings")
	tap.call(m.settings_buttons(), "menu")
	check(m.mode == "title" and not m.settings_open, "SETTINGS: MAIN MENU")
	# Locked on: the first tap shows it, the next (anywhere) does it, at him.
	m.begin()
	var d2: CardDuel = m.duel
	d2.target = d2.foes[0]
	m.tool = "right:light"
	m._tap_view(m.VIEW.position + Vector2(10, 10))
	check(m.aimed and d2.hero.idle(), "locked on: a tap shows the strike")
	m._tap_view(m.VIEW.position + Vector2(200, 150))
	check(not d2.hero.idle() and absf(angle_difference(float(d2.hero.cur["steps"][0]["face"]), (d2.foes[0].pos - d2.hero.pos).angle())) < 0.01, "the next, anywhere: done, at him")
	# CONFIRM while he's still busy: done once he's free.
	for i in 25:
		m._process(0.02)  # (near the end of it: a press is kept WANT_T)
	var st: int = d2.stamina
	m.aimed = true
	m._do_aimed()
	check(not m.wanted.is_empty(), "CONFIRM while he's busy: kept")
	for i in 40:
		if m.wanted.is_empty():
			break
		m._process(0.02)
	check(m.wanted.is_empty() and d2.stamina < st and not d2.hero.idle(), "then done once he can", str(d2.stamina))
	m.free()


func _new_hand() -> void:
	var d := _with(["heavy", "fire"])
	for i in 7:
		check(not d.new_hand() and d.light_hits == i, "%d LIGHTs that hit: no new hand yet" % i)
		d.stamina = 100
		d.knight.hp = d.knight.max_hp
		d.hero.pos = d.knight.pos + Vector2(-18, 0)
		_play(d, "right:light")
	d.in_hand = [{"n": 100, "k": "heavy"}]
	for i in 5:
		d.deck.append({"n": 200 + i, "k": "roots"})
	var all := _all(d)
	check(d.new_hand() and d.in_hand.size() == 5 and _all(d) == all and d.used.any(func(c): return c["n"] == 100) and d.light_hits == 0, "7: the old hand's used, five new ones")


## Arrows at someone behind a low wall.
func _cover() -> void:
	for crouched in [true, false]:
		for near in [true, false]:
			var d := CardDuel.new(1, Acts.DECK, {"area": Rect2(0, 0, 300, 160), "start": Vector2(90 if near else 60, 80),
				"low walls": [Rect2(100, 60, 8, 40)], "foes": [{"k": "archer", "at": Vector2(180, 80)}]})
			d.hero.crouch = crouched
			var hp: int = d.hero.hp
			d.foes[0].ang = PI
			d._shoot("arrow", "", d.foes[0])
			for i in 8:
				d._fly()
			check((d.hero.hp == hp) == (crouched and near), "an arrow: %s, %s the wall" % ["crouching" if crouched else "standing", "just behind" if near else "well back from"])
	# The beetle's low, standing too.
	var d := CardDuel.new(1, Acts.DECK, {"area": Rect2(0, 0, 300, 160), "start": Vector2(90, 80),
		"low walls": [Rect2(100, 60, 8, 40)], "foes": [{"k": "archer", "at": Vector2(180, 80)}]})
	d._become()
	var hp: int = d.hero.hp + d.hero.extra
	d.foes[0].ang = PI
	check(not d.sees_body(d.foes[0], d.hero), "the beetle: hidden just behind a low wall")
	d._shoot("arrow", "", d.foes[0])
	for i in 8:
		d._fly()
	check(d.hero.hp + d.hero.extra == hp, "the beetle: an arrow, just behind the wall")


## The sun, shadows, skylights and windows.
func _day() -> void:
	var d := CardDuel.new(1, Acts.DECK, Acts.MAP)
	var at := func(p: Vector2, t: float) -> int:
		d.time = t
		return d.light_at(p)
	var open := Vector2(160, 104)  # the first room's grass
	check(at.call(open, 0.0) == 0 and at.call(open, 0.5) == 2, "outside: dark at midnight, lit at noon")
	var left := Vector2(168, 131)  # either side of the low wall
	var right := Vector2(200, 131)
	check(at.call(left, 0.33) == 1 and at.call(right, 0.33) == 2, "in the morning its shadow's to the left")
	check(at.call(left, 0.67) == 2 and at.call(right, 0.67) == 1, "in the afternoon to the right")
	check(at.call(left, 0.5) == 2 and at.call(right, 0.5) == 2, "none at noon")
	check(at.call(Vector2(80, 62), 0.5) == 1, "but under a tree it's shady")
	var wide := func(t: float) -> int:
		d.time = t
		return range(190, 250).filter(func(x): return d.light_at(Vector2(x, 148)) == 1).size()
	check(wide.call(0.7) > wide.call(0.62) and wide.call(0.62) > wide.call(0.54), "longer the lower the sun")
	var sky := Vector2(512, 80)  # under the second room's skylight
	check(at.call(sky, 0.5) == 2 and at.call(sky, 0.0) == 0 and at.call(Vector2(540, 20), 0.5) == 0, "a skylight at noon; the rest of the room's dark")
	check(at.call(Vector2(512 - 40, 80), 0.36) == 2 and at.call(Vector2(512 + 40, 80), 0.64) == 2, "its patch slides across the floor")
	var win := Vector2(810, 204)  # inside the east window
	check(at.call(win, 0.32) == 2 and at.call(win, 0.68) < 2, "an east window: sun in the morning only")
	check(at.call(Vector2(460, 196), 0.68) == 2 and at.call(Vector2(460, 196), 0.32) < 2, "a west one: the evening only")
	check(at.call(Vector2(535, 80), 0.5) == 2 and at.call(Vector2(535, 80), 0.36) == 0, "nothing's left where it was")
	# Up to the first enemies at noon: in the open, then under the trees.
	d.time = 0.5
	var seen_at := func(y: float) -> float:
		for x in range(-136, 240, 2):
			d.hero.pos = Vector2(x, y)
			if d.foes.any(func(e): return d.spots(e)):
				return x
		return 240.0
	check(seen_at.call(100.0) > -136.0 + 60.0, "at noon they don't see him where he starts", str(seen_at.call(100.0)))
	check(seen_at.call(60.0) >= 170.0, "under the trees they don't until he's close", str(seen_at.call(60.0)))
	# Hiding in it.
	var f: Unit = d.foes[0]
	f.pos = Vector2(300, 131)
	f.ang = PI
	d.hero.pos = right
	d.time = 0.5
	check(d.spots(f), "in the sun he's seen from 100 px")
	d.time = 0.67
	check(not d.spots(f), "in a shadow he isn't")
	var w := Duel.new(1, Acts.HANDS, Acts.MAP)
	check(w.day != null and Duel.new(1).day == null, "the weapons mode has it too; a lone room doesn't")


## WILD SHAPE: the beetle and back.
func _beetle() -> void:
	var d := _with(["wild shape", "shield", "fire"], Vector2(-60, 0))
	var had := _all(d)
	var left := d.in_hand.filter(func(c): return c["k"] != "wild shape")
	check(Acts.DECK.count("wild shape") == 1, "one WILD SHAPE in the deck")
	check(_play(d, "card:100") and d.hero.kind == "beetle" and d.in_hand.size() == 3, "WILD SHAPE: a beetle, with 3 cards")
	check((d.deck + d.in_hand).all(func(c): return c["k"] in Acts.BEETLE["cards"]) and _all(d) == 8, "only the beetle's cards")
	check(d.every_card().size() == had and not d.all_cards().has("spit"), "the druid's deck is still his", str(d.every_card().size()))
	d.offer = [{"n": -1, "k": "thorns"}]
	d.take(0)
	check(d.druid["in_hand"].size() == 3 and d.in_hand.size() == 3, "a card he takes waits with them")
	# Its temporary health goes first.
	var own := d.hero.hp
	check(d.hero.extra == 100, "100 temporary health")
	d._chip(d.hero, 30)
	check(d.hero.extra == 70 and d.hero.hp == own, "a hit comes off that")
	d._chip(d.hero, 80)
	check(d.hero.extra == 0 and d.hero.hp == own - 10, "what's over comes off his own")
	d.hero.extra = 50
	# Its attacks.
	for c in [["heavy snap", -18, 75], ["charge", -60, 40], ["spit", -60, 35]]:
		d.in_hand = [{"n": 900, "k": c[0]}]
		d.hero.pos = d.knight.pos + Vector2(c[1], 0)
		d.knight.ang = PI
		d.knight.aware = true
		d.stamina = 100
		d.beetle_left = 100
		var hp := d.knight.hp
		var x := d.knight.pos.x
		_play(d, "card:900")
		for i in 6:
			_one(d)
		check(hp - d.knight.hp == c[2] and d.in_hand.is_empty(), "%s hits for %d" % [c[0], c[2]], str(hp - d.knight.hp))
		check((d.knight.pos.x > x) == (c[0] == "charge"), "and pushes him only if it's CHARGE")
	d.hero.pos = d.knight.pos + Vector2(-18, 0)
	var held := d.in_hand.size()
	d.bar = 1
	_play(d, "right:light")
	check(d.in_hand.size() == held + 1, "LIGHT swipes, and fills the bar 2: draws")
	check(d.shape("right:light", d.knight.pos)["steps"][0]["clip"] == "swipe_back", "LIGHT again: the swipe back")
	# Its block: 3 hits, any side.
	check(d.toggle_guard() and d.hero.pose["shell"]["part"] == "shell_open" and d.hero.pose["wing_l"]["part"] == "wing_l", "GUARD: the wing cases are up")
	d.hero.ang = PI
	check(d.blocks(d.hero, d.knight.pos), "it stops a hit from behind")
	var hp2 := d.hero.hp
	d.start_attack("sweep", d.knight)
	for i in 12:
		if d.hero.idle():
			d.hero.cur = d.shape("wait", d.hero.pos)
		d.step()
		if d.blocks_left < 3:
			break
	check(d.blocks_left == 2 and d.hero.hp == hp2, "it stops all of a sweep, one block gone", "%d %d" % [d.blocks_left, hp2 - d.hero.hp])
	d._blocked(d.hero.pos)
	d._blocked(d.hero.pos)
	_play(d, "wait")
	check(not d.guard and not d.toggle_guard(), "after 3 there's no more")
	# Back.
	check(_play(d, "turn back") and d.hero.kind == "druid" and d.druid.is_empty(), "TURN BACK: the druid")
	check(d.hero.extra == 0, "the temporary health's gone")
	check(left.all(func(c): return c in d.in_hand) and d.in_hand.size() == 3 and _all(d) == had and d.exile.size() == 1 and d.item_key("right") == OWN, "with his own hand and weapon (SHIFT BEETLE in exile)")
	check(not d.plan("turn back", d.hero.pos), "nothing to turn back from now")
	d.in_hand = [{"n": 950, "k": "wild shape"}]
	d.stamina = 100
	_play(d, "card:950")
	d.knight.pos = d.hero.pos + Vector2(70, 0)
	for i in int(Acts.BEETLE["steps"]) - 1:
		_play(d, "wait")
	check(d.hero.kind == "beetle", "still a beetle a step before the end")
	_play(d, "wait")
	check(d.hero.kind == "druid", "then he isn't")

## SHIFT DRAKE: the head and tail, his own cards, claws, chomp, breath.
func _drake() -> void:
	var d := _with(["shift drake", "fire", "heavy"])
	check(_play(d, "card:100") and d.is_drake() and d.hero.kind == "druid" and d.in_hand.size() == 2, "SHIFT DRAKE: his own cards still")
	check(d.exile.size() == 1 and not d.used.any(func(c): return c["k"] == "shift drake"), "SHIFT DRAKE in exile, not used")
	d._new_fight()
	check(d.exile.size() == 1, "a fight while still a drake: still in exile")
	d.drake_left = 0
	d._new_fight()
	check(d.exile.is_empty() and d.every_card().any(func(c): return c["k"] == "shift drake"), "the next fight as himself: back in the deck")
	d = _with(["shift drake", "fire", "heavy"])
	_play(d, "card:100")
	check(d.hero.pose["head"]["part"] == "drake_head" and d.hero.pose["tail"]["vis"] and d.hero.pose["claw_r"]["vis"] and not d.hero.pose["dg_blade_r"]["vis"], "the drake's head, tail and claws")
	d.knight.ang = PI
	d.knight.aware = true
	for c in [["right:light", 15], ["card:102", 30]]:
		d.stamina = 100
		var hp := d.knight.hp
		_play(d, c[0])
		check(hp - d.knight.hp == c[1], "%s: %d" % ["claw swipe" if c[0] == "right:light" else "chomp", c[1]], str(hp - d.knight.hp))
	_play(d, "card:101")
	d.hero.pos = d.knight.pos + Vector2(-30, 0)
	var hp2 := d.knight.hp
	check(d.plan("flame:throw", d.knight.pos), "BREATHE")
	var shot := false
	var burnt := false
	var burns := 0
	for i in 8:
		_one(d)
		shot = shot or not (d.shots + d.gone).is_empty()
		if d.knight.burns.has("fire"):
			burnt = true
			burns += 1
		d.knight.burns = {}
	var hurt := hp2 - d.knight.hp
	check(not shot and d.flame.is_empty() and burnt and burns == 1 and hurt == 13 + int(Acts.BURNS["fire"]["dmg"]), "a wedge, no shots: hurt him once, alight", str(hurt))
	d.flame = {"n": 998, "k": "fire"}
	d.hero.pos = d.knight.pos + Vector2(-60, 0)
	hp2 = d.knight.hp
	d.plan("flame:throw", d.knight.pos)
	_go(d)
	check(d.knight.hp == hp2, "out of its reach: nothing", str(hp2 - d.knight.hp))
	d.hero.pos = d.knight.pos + Vector2(-18, 0)
	for c in [["fire", "right:light"], ["poison", "right:heavy"]]:
		d.flame = {"n": 997, "k": c[0]}
		d.stamina = 100
		d.knight.burns = {}
		var on := d.plan("flame:blade", d.hero.pos)
		_go(d)
		var put := d.coat
		d.plan(c[1], d.knight.pos)
		var got := false
		for i in 20:
			if d.hero.idle():
				break
			_one(d)
			got = got or d.knight.burns.has(c[0])
		check(on and put == c[0] and got and d.coat == "", "%s on him: the %s puts it on" % [c[0], "claw swipe" if c[1] == "right:light" else "chomp"], "%s %s %s" % [on, put, d.knight.burns])
	d.weapon = {"n": 999, "k": "saber"}
	d._hold_item(Acts.CARDS["saber"]["item"])
	check(d.spec("right:light").get("blade", "") != "claw_r", "with a weapon card: its own attack")
	check(d.plan("turn back", d.hero.pos), "TURN BACK")
	_go(d)
	check(not d.is_drake() and d.hero.pose["head"]["part"] == "helm" and not d.hero.pose["tail"]["vis"], "himself again")
	# A strike with something on it reaches further (here: the dagger).
	var miss := 0
	for off in range(14, 50):
		var dd := _with([], Vector2(-off, 0))
		var h := dd.knight.hp
		_play(dd, "right:light")
		if dd.knight.hp == h:
			miss = off
			break
	var dc := _with([], Vector2(-(miss + 2), 0))
	dc.coat = "fire"
	var hc := dc.knight.hp
	_play(dc, "right:light")
	check(miss > 0 and dc.knight.hp < hc, "with fire on it, a strike reaches further", "missed from %d" % miss)
	# Their light, at night.
	for what in ["breath", "strike", "weapon strike"]:
		d = CardDuel.new(1, Acts.DECK, Acts.MAP)
		for f in d.foes:
			f.pos = d.hero.pos + Vector2(3000, 0)
		d.drake_left = 0 if what == "weapon strike" else 100
		d.flame = {"n": 997, "k": "fire"}
		d.hero.ang = 0.0
		if what != "breath":
			d.plan("flame:blade", d.hero.pos)
			_go(d)
		var spot := d.hero.pos + (Vector2(45, 0) if what == "breath" else Vector2.ZERO)
		d.time = 0.0
		d._light()
		var dark := d.light_at(spot)
		var bright := 0
		d.plan("flame:throw" if what == "breath" else "right:light", d.hero.pos + Vector2(40, 0))
		for i in 10:
			d.time = 0.0
			d.step()
			bright = maxi(bright, d.light_at(spot))
		check(dark < 2 and bright == 2, "a fire %s lights up" % what, "%d %d" % [dark, bright])
	d = _with(["shift drake"])
	_play(d, "card:100")
	d.drake_left = 1
	_one(d)
	check(not d.is_drake(), "it runs out")
