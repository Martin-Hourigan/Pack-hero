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
		_taps()
		print("DONE fails=%d" % fails)
		quit(1 if fails > 0 else 0)
	return false


## The hero by the knight, who stands still, with these cards in his hand.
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


func _go(d: CardDuel) -> void:
	for i in 40:
		if d.hero.idle():
			return
		_one(d)


func _one(d: CardDuel) -> void:
	d.knight.cur = {"k": "wait", "b": 0, "steps": [{"ph": "wait"}, {"ph": "wait"}]}
	d.step()


func _all(d: CardDuel) -> int:
	return d.deck.size() + d.in_hand.size() + d.used.size() + d.readied.filter(func(c): return not c.is_empty()).size() \
		+ (0 if d.weapon.is_empty() else 1)


func _run() -> void:
	var d := CardDuel.new(1)
	check(d.in_hand.size() == 3 and _all(d) == Acts.DECK.size(), "dealt 3, the rest in the deck")

	d = _with([])
	var hp := d.knight.hp
	check(_play(d, "right:light") and d.knight.hp < hp and d.in_hand.size() == 1, "a LIGHT that hits draws one", str(d.in_hand.size()))
	d = _with([], Vector2(-100, 0))
	_play(d, "right:light")
	check(d.in_hand.is_empty(), "one that misses doesn't")
	d = _with(["heavy", "heavy", "heavy", "heavy", "heavy"])
	_play(d, "right:light")
	check(d.in_hand.size() == 5, "a full hand draws nothing")
	d = _with([])
	d.used = d.deck
	d.deck = []
	var had := d.used.size()
	_play(d, "right:light")
	check(d.in_hand.size() == 1 and d.used.is_empty() and d.deck.size() == had - 1, "the used ones shuffled back in")

	d = _with(["heavy"])
	hp = d.knight.hp
	check(_play(d, "card:100") and d.in_hand.is_empty() and hp - d.knight.hp == 55, "HEAVY: the longsword's, then it's used, no card drawn", str(hp - d.knight.hp))
	check(not d.plan("card:100", d.knight.pos), "a used card can't be played")

	d = _with(["fire"])
	var n := d.step_n
	check(d.plan("card:100", d.hero.pos) and d.hero.idle() and d.step_n == n and d.coat == "fire", "FIRE takes no step")
	d.plan("right:light", d.knight.pos)
	for i in 5:
		_one(d)
	check(d.knight.burns.has("fire") and d.coat == "", "the next hit burns him, and it's gone")

	for k in ["heavy bolt", "fire arrow", "heavy shot", "poison bolt"]:
		d = _with([k], Vector2(-60, 0))
		n = d.step_n
		check(_play(d, "card:100") and d.readied[0].get("k", "") == k and d.in_hand.is_empty() \
			and d.step_n - n == int(Acts.CARDS[k]["steps"]), k + ": readied, its wind-up paid")
		var st := d.stamina
		hp = d.knight.hp
		d.plan("ready:0", d.knight.pos)
		_one(d)
		_one(d)
		check(d.shots.size() == 1 and d.stamina >= st and d.readied[0].is_empty() and d.used.size() == 1, k + ": shot in 2 steps, nothing more to pay")
		for i in 10:
			_one(d)
		check(d.knight.hp < hp, k + ": it hits")
	d = _with(["heavy bolt", "fire arrow", "heavy shot"])
	_play(d, "card:100")
	d.stamina = 100
	_play(d, "card:101")
	d.stamina = 100
	check(not _play(d, "card:102") and d.wiggle.has("readied") and d.in_hand.size() == 1, "both slots full: no")
	d._hurt(d.hero, d.knight, 10)
	check(not d.readied[0].is_empty() and not d.readied[1].is_empty(), "being hit doesn't lose what's readied")
	d = _with(["heavy bolt"])
	d.plan("card:100", d.hero.pos)
	_one(d)
	d._hurt(d.hero, d.knight, 10)
	_go(d)
	check(d.in_hand.size() == 1 and d.readied[0].is_empty(), "hit while readying: not readied, the card's still in hand")

	for k in ["claymore", "pike", "dagger"]:
		d = _with([k, "heavy"])
		n = d.step_n
		check(_play(d, "card:100") and d.step_n - n == 1 and d.item_key("right") == k, k + ": held, 1 step")
		check((d.hands().size() == 1) == (k == "claymore"), k + ": the shield's away only for the claymore")
		check(d.toggle_guard() and d.guard, k + ": GUARD still works")
		hp = d.knight.hp
		d.stamina = 100
		_play(d, "card:101")
		var s: Dictionary = Acts.ITEMS[k]["two" if k == "claymore" else "does"]["heavy"]
		check(hp - d.knight.hp == int(s["dmg"]), k + ": HEAVY is its own", str(hp - d.knight.hp))
		for i in 4:
			d.stamina = 100
			d.hero.pos = d.knight.pos + Vector2(-100, 0)
			check(d.item_key("right") == k and _play(d, "right:light"), k + ": swing %d" % (i + 2))
		check(d.item_key("right") == "longsword" and d.hands().size() == 2 and d.weapon.is_empty() \
			and d.used.any(func(c): return c["k"] == k), k + ": after 5 swings the longsword's back")
	d = _with(["pike", "dagger"])
	_play(d, "card:100")
	_play(d, "card:101")
	check(d.item_key("right") == "dagger" and d.used.size() == 1, "another weapon card replaces it")

	# A long fight of anything: no card lost or doubled.
	d = CardDuel.new(7)
	var played := {}
	for i in 3000:
		d.hero.hp = d.hero.max_hp
		d.knight.hp = d.knight.max_hp
		if d.hero.idle():
			var ks := ["right:light", "right:light", "roll", "wait", "steer", "ready:0", "ready:1"]
			for c in d.in_hand:
				ks.append("card:%d" % int(c["n"]))
			var k: String = ks[d.rng.randi() % ks.size()]
			var c := d.card_of(k)
			if d.plan(k, d.knight.pos) and not c.is_empty():
				played[c["k"]] = true
		if d.hero.idle():
			d.hero.cur = d.shape("wait", d.hero.pos)
		d.step()
		if _all(d) != Acts.DECK.size():
			check(false, "cards lost or doubled", "step %d: %d" % [i, _all(d)])
			return
	check(played.size() == Acts.CARDS.size(), "3000 steps of anything: every card played, none lost", str(played.keys()))


## Taps on the real screen, from the title.
func _taps() -> void:
	var m = load("res://scenes/duel.tscn").instantiate()
	root.add_child(m)
	m.touch = true
	m._press(Vector2(192, 90))
	check(m.mode == "duel" and m.duel is CardDuel, "the title's big button: the cards")
	var d: CardDuel = m.duel
	d.in_hand = [{"n": 100, "k": "claymore"}, {"n": 101, "k": "fire"}, {"n": 102, "k": "heavy"}, {"n": 103, "k": "poison bolt"}]
	var tap := func(id: String):
		m.u = 1.0
		for b in m.card_buttons():
			if b[1] == id:
				m._press(Rect2(b[0]).get_center())
	tap.call("card:101")
	check(d.coat == "fire" and d.step_n == 0, "tap FIRE: on the blade, no step")
	tap.call("card:100")
	check(d.item_key("right") == "claymore" and d.step_n == 1, "tap CLAYMORE: held")
	tap.call("card:102")
	check(m.tool == "card:102" and d.in_hand.size() == 2, "tap HEAVY: picked, waiting to be aimed")
	tap.call("card:103")
	while not d.hero.idle():
		d.step()
	tap.call("ready:0")
	check(m.tool == "ready:0", "readied, and tapped: picked to aim")
	m.u = 1.0
	check(m.act(m.tool, d.knight.pos) and d.hero.cur["as"] == "crossbow", "and it's shot")
	m._to_title()
	m._press(Vector2(192, 122))
	check(m.mode == "gear" and not m.cards, "the smaller button: the weapons' gear screen")
	m.begin()
	check(not m.duel is CardDuel and m.card_buttons().is_empty(), "and the game as it was")
	m.free()
