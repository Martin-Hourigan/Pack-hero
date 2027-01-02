class_name CardDuel
extends Duel
## The duel as a druid with cards (Acts.CARDS, Acts.DECK, Acts.CARD_RULES).
## Moving, ROLL, LIGHT (and BACKSTAB), GUARD, FLASK, LOCK, CROUCH and WAIT
## are always there (GUARD only with something to block with: his left hand's
## empty but for a shield card or a flame); the rest is cards. A LIGHT or BACKSTAB that hits draws
## one; used cards are shuffled back in when the deck runs out. A "ready"
## card, once wound up, is used, and a READIED card of it (temporary: a
## new n) is in his hand, counted in it, for CARD_RULES "keep" seconds of
## time moving (tick); shot, run out or NEW HAND: it's gone (not used). Some cards grow areas on the ground (Acts.AREAS), and fire sets
## those alight.
##
## Tools on top of Duel's: "card:N" (the card in hand whose n is N) and
## "ready:N" (shoot the READIED card whose n is N), "flame:throw"
## and "flame:blade" (the flame in his left hand: throw it, or put it on
## his weapon), "right:throw" (the weapon card he's holding, thrown and
## used). "offer:N" is the Nth thing offered (a chest he's opened, a room
## cleared: cards; the elite room, the boss: relics): take() it, or skip();
## he does nothing else until then.
##
## The run (Acts.RUN): on a map with a boss its areas are rooms, and
## clearing one offers cards; the elite room a relic too; the boss relics
## and cards, and then the floor's done (floor_done()): the next one is a
## new CardDuel with all_cards() and carry().
##
## CASTING: a card's used once it's started (cast), finished or not: hit, or
## stopped by doing something else, it's lost. One with "walk" leaves him
## free to walk or wait, and goes on a step with each step he does; the
## others hold him till they're done.
##
## TESTING: there's no deck: he always has one card, the one picked (pick),
## and it's there again once it's been used; rooms give relics but no cards.
##
## SHIFT BEETLE (Acts.BEETLE): for a while he's a beetle, with its own cards;
## the druid's are put aside (druid). "turn back" is the tool that ends it.
## The full drake (Acts.FULL_DRAKE, from a set of parts) is the same, as a
## drake (beast).
## SHIFT DRAKE (Acts.DRAKE): for a while he has a drake's head and tail
## (drake_left), keeping his cards; "turn back" ends that too.
## A shift card played goes into exile, not the used ones: it's back in the
## deck at the next fight he starts as himself.

var light_hits := 0  # LIGHTs that have hit since his last new hand
var bar := 0  # the draw bar
var kills := 0  # since GREEN BLOOD was taken
var marks := {}  # a mark relic -> the card key he picked for it (dealt first every fight)
var fight_room := -1  # the area whose fight started last (-1: none yet)
var fight_due := false  # a fight's started: the new hand once he's free
var moss := false  # SOFT MOSS: the first hit this fight is still to come
var bark := false  # HARD BARK: this fight's free block is still there
var bark_step := -1  # the step it was used (the rest of that hit is stopped too)
var sap_at := {}  # BURNING SAP's and STICKY SAP's field -> the step it can again: a card (or more) when it's CARD_RULES bar
var drawing := false  # he's holding the bow drawn (aim_bow, loose)
var drawn := 0  # steps he has, once it's all the way back

var deck: Array = []  # {n, k (Acts.CARDS)}: drawn from the back
var in_hand: Array = []
var used: Array = []
var parts := {}  # the shifter's parts on him this fight (Acts.PARTS; a part's card key -> true)
var plates := 0  # PLATING's blocks left this fight
var horn_at := 0  # HORNS: the step its ram works again from
var wing_at := 0  # WINGS: the step its jump works again from
var part_form := ""  # the form a set of parts made this fight ("" = none)
var _plate_hit := false  # the hit blocks() just stopped was PLATING's (or the plated wings'), not GUARD's
var exile: Array = []  # shift cards played: out of the deck till the next fight once he's himself again
var readied: Array = []  # the READIED cards in his hand ({"n", "k", "t": s it has left})
var weapon := {}  # the weapon card he's holding ({} = his own weapon)
var swings := 0  # swings it has left
var shield := {}  # the shield card in his left hand ({} = none)
var blocks_left := 0  # hits it'll still stop
var shield_burnt := 0  # steps it's been alight since it last lost one
var flame := {}  # the "hand" card burning in his left hand ({} = none), with "t" like a readied one
var coat := ""  # the Acts.BURNS entry his next melee hit puts on

## The card he's casting ({} = none): {k (its tool), card}, and if he can walk
## meanwhile act (the cast, as an action) and b (the step of it he's on);
## stopped: the shield he's growing has stopped its hit.
var cast := {}

var druid := {}  # as a beast: all of the druid's that's put aside (ASIDE) ({} = he's himself)
var beast := ""  # the beast he is (Acts.BEASTS) while druid isn't empty
var beetle_left := 0  # steps he's that beast for
var drake_left := 0  # steps he has the drake's head for (0 = he hasn't)
var testing := false
var endless_stamina := false  # (TESTING, in SETTINGS)
var picked := {"druid": "heavy", "beetle": "heavy snap", "drake": "heavy chomp"}  # TESTING: the card he has, as each
const ASIDE := ["deck", "in_hand", "used", "readied", "weapon", "swings", "shield", "blocks_left", "shield_burnt", "flame", "coat",
	"light_hits", "gear", "up", "grip"]

var chests: Array = []  # {at, open}
var offer: Array = []  # what's offered now: {n (-1), k (Acts.CARDS key, or Acts.RELICS with relic), relic, must (no SKIP)}
var rewards: Array = []  # offers still to come after it
var made := 0  # cards there have been: the next one's n
var floor_n := 1  # the run's floor
var slain := 0  # enemies killed this run (for the summary when he dies)
var rooms_before := 0  # rooms cleared on the floors before this one
var homes: Array = []  # each enemy (as foes): the area it started in (-1: none)
var cleared := {}  # area -> true: its reward's been given
var boss_down := false  # the boss is dead: his rewards, then the next floor

var areas: Array = []  # {k (Acts.AREAS), at, left (steps), fire (it's burning)}

const BREATH_STEPS := 7  # how long SHIFT DRAKE's breath is drawn (and lights, fire)
var breaths: Array = []  # {k, at (the mouth), ang, step, by}: SHIFT DRAKE's, lately (to draw)
var blasts: Array = []  # {at, r, step (when), cells, far}: gone off lately (to draw, and lighting things up)

var _not_blade := false  # what's hitting now is a shot or a blast, not his blade


## carry: from the last floor ({floor, relics, hp}; none: the run's start).
func _init(seed_ := 0, cards: Array = Acts.DECK, map_: Dictionary = KNIGHT_ROOM, first := 0, memory_ := {}, carry_ := {}) -> void:
	super(seed_, Acts.CARD_RULES["hands"], map_, first, memory_)
	floor_n = int(carry_.get("floor", 1))
	hard = pow(1.0 + float(Acts.RUN["harder"]), floor_n - 1)
	for f in foes:
		f.max_hp = roundi(f.max_hp * hard)
		f.hp = f.max_hp
		var home := -1
		for i in Array(map_.get("areas", [])).size():
			if Rect2(map_["areas"][i]).has_point(f.post):
				home = i
		homes.append(home)
	testing = carry_.get("testing", false)
	if testing:
		cards = []
		picked = Dictionary(carry_.get("picked", picked)).duplicate()
	fruit = int(carry_.get("fruit", fruit))
	kills = int(carry_.get("kills", 0))
	slain = int(carry_.get("slain", 0))
	rooms_before = int(carry_.get("rooms", 0))
	marks = Dictionary(carry_.get("marks", {})).duplicate()
	bites = bites_max()
	for r in carry_.get("relics", []):
		_gain(r)
	hero.hp = mini(int(carry_.get("hp", hero.max_hp)), hero.max_hp)
	for i in cards.size():
		deck.append({"n": i, "k": cards[i]})
	made = cards.size()
	for at in map_.get("chests", []):
		chests.append({"at": at, "open": false})
	_shuffle(deck)
	_marks_first()
	fight_room = room_at(hero.pos)  # (starting in one: its fight's hand is this one)
	_fight_boons()
	for i in int(Acts.CARD_RULES["deal"]) + int(boon("deal", 0)):
		draw_card()
	_again()


## TESTING: the card keys there are to pick from now.
func pickable() -> Array:
	var kind := hero_kind()
	return Acts.CARDS.keys().filter(func(k):
		for b in Acts.BEASTS:
			if k in Acts.BEASTS[b]["cards"]:
				return b == kind
		return kind == "druid")


## TESTING: card k's the one he has now.
func pick(k: String) -> void:
	picked[hero_kind()] = k
	in_hand = []
	_again()


## TESTING: his card's there again (unless he's still casting it).
func _again() -> void:
	if not testing:
		return
	deck = []
	used = []
	if in_hand.is_empty() and cast.is_empty():
		in_hand = [{"n": 0, "k": picked[hero_kind()]}]


func hero_kind() -> String:
	return "druid" if druid.is_empty() else beast


## Whether he has the drake's head now (SHIFT DRAKE).
func is_drake() -> bool:
	return drake_left > 0 and druid.is_empty()


## Whether he's shifted (beetle or drake), so he can TURN BACK.
func shifted() -> bool:
	return not druid.is_empty() or is_drake()


## SHIFT DRAKE: the drake's head and tail (again: the time starts over).
func _drake() -> void:
	var was := is_drake()
	drake_left = int(Acts.DRAKE["steps"])
	if not was:
		_changed_shape()


## He's beast `kind` now (Acts.BEASTS).
func _become(kind := "beetle") -> void:
	var b: Dictionary = Acts.BEASTS[kind]
	drake_left = 0
	for k in ASIDE:
		druid[k] = get(k)
	beast = kind
	deck = []
	for k in b["cards"]:
		deck.append({"n": made, "k": k})
		made += 1
	_shuffle(deck)
	in_hand = []
	used = []
	readied = []
	weapon = {}
	swings = 0
	shield = {}
	blocks_left = int(b["blocks"])
	flame = {}
	coat = ""
	light_hits = 0
	gear = {"left": ["empty", "empty"], "right": [b["jaws"], b["jaws"]]}
	up = {"left": 0, "right": 0}
	grip = "right"
	beetle_left = int(b["steps"])
	hero.extra = int(b["extra"])
	for i in int(Acts.CARD_RULES["deal"]):
		draw_card()
	_changed_shape()


# ---------------------------------------------------------------- parts

## Whether the shifter's part k is on him now (not as the beetle).
func has_part(k: String) -> bool:
	return parts.has(k) and druid.is_empty()


## Part k put on him for the rest of the fight (again: nothing new).
func _put_on(k: String) -> void:
	if parts.has(k):
		return
	parts[k] = true
	if k == "plating":
		plates = int(Acts.PARTS["plating"]["blocks"])
	hero.pose = rest(hero) if hero.idle() else hero.pose
	for i in 2:
		_sparks(hero.pos, 6, Color(["#7fa650", "#6b4a2f"][i]))
	_part_forms(k)


## Part k finishing a set (Acts.FORMS): its form, for the rest of the fight.
func _part_forms(k: String) -> void:
	for f in Acts.FORMS:
		if not druid.is_empty() or not Acts.FORMS[f].has(k) or Acts.FORMS[f].any(func(k): return not parts.has(k)):
			continue
		if f in ["beetle", "full drake"]:
			_become("drake" if f == "full drake" else f)  # (the drake's head, if he had it, gone into it)
			beetle_left = 1 << 30
		elif not is_drake():
			drake_left = 1 << 30
			_changed_shape()
		else:
			continue
		part_form = f


## The form a set of parts made is over (a new fight).
func _end_part_form() -> void:
	if part_form in ["beetle", "full drake"] and not druid.is_empty():
		_turn_back()
	elif part_form == "drake" and is_drake():
		drake_left = 0
		_changed_shape()
	part_form = ""


## SCALES (and the full drake): no fire on him; FUR: no poison.
func _shed() -> void:
	if has_part("scales") or hero_kind() == "drake":
		hero.burns.erase("fire")
	if has_part("fur"):
		hero.burns.erase("poison")


## Whether he's in the air (a WINGS jump).
func airborne() -> bool:
	return hero != null and hero.cur.get("air", false) and not hero.idle()


## HORNS: rolling into an enemy, the first one's hit and pushed, he's
## knocked back, and the roll's over.
func _ram() -> void:
	if not hero.cur.get("ram", false) or hero.cur.get("rammed", false) or hero.idle():
		return
	var h: Dictionary = Acts.PARTS["horns"]
	for v in foes:
		if v.alive() and hero.pos.distance_to(v.pos) <= _radius(hero) + _radius(v) + 1.5:
			hero.cur["rammed"] = true
			horn_at = step_n + int(h["cool"])
			var way: Vector2 = (v.pos - hero.pos).normalized()
			_hurt(v, hero, int(h["dmg"]))
			if v.alive():
				_walk(v, v.pos + way * float(h["push"]))
			_walk(hero, hero.pos - way * float(h["back"]))
			hero.cur = {}  # (the roll's over)
			hero.pose = rest(hero)
			return


## ROLL with parts: WINGS ready, a jump; HORNS ready, a ram.
func _part_roll(at: Vector2) -> Dictionary:
	if has_part("wings") and step_n >= wing_at:
		return _jump(at)
	var r := super.shape("roll", at)
	if has_part("horns") and step_n >= horn_at and not r.is_empty():
		r["ram"] = true
	return r


## WINGS' jump toward `at`.
func _jump(at: Vector2) -> Dictionary:
	var w: Dictionary = Acts.PARTS["wings"]
	var way: float = (at - hero.pos).angle() if at.distance_to(hero.pos) > 1.0 else hero.ang
	var far := clampf(at.distance_to(hero.pos), float(w["min"]), float(w["max"]))
	var from := hero.pos
	var land := _landing(from, from + Vector2.from_angle(way) * far)
	var n := int(w["steps"])
	var steps := []
	for i in range(1, n + 1):
		steps.append({"ph": "roll", "clip": "roll", "frame": 4.0 * i / n, "face": way,
			"to": from.lerp(land, float(i) / n), "safe": i <= int(w["safe"])})
	var a := _act("roll", steps)
	a["air"] = true
	wing_at = step_n + int(w["cool"])
	return a


## Where a jump from `from` toward `to` comes down: the furthest point along
## it he fits (clear of walls, low walls and everyone), none: where he is.
func _landing(from: Vector2, to: Vector2) -> Vector2:
	var r := _radius(hero)
	var n := ceili(from.distance_to(to))
	for i in range(n, 0, -1):
		var p := from.lerp(to, float(i) / n)
		if fits(r, p) and not units.any(func(v): return v != hero and v.alive() and p.distance_to(v.pos) < r + _radius(v)) \
				and _air_clear(from, p):
			return p
	return from


## Whether the way from a to b is clear for a jump: over low walls and
## everyone, not through walls, pillars or closed doors.
func _air_clear(a: Vector2, b: Vector2) -> bool:
	var n := ceili(a.distance_to(b) / 2.0)
	for i in range(n + 1):
		var p := a.lerp(b, float(i) / maxi(n, 1))
		if not on_floor(p):
			return false
		for pl in pillars + hearths:
			if Rect2(pl).has_point(p):
				return false
		for dr in doors:
			if not dr["open"] and Rect2(dr["rect"]).has_point(p):
				return false
	return true


## The druid again, with all he'd put aside; the beetle's cards are gone.
func _turn_back() -> void:
	for k in ASIDE:
		set(k, druid[k])
	druid = {}
	beast = ""
	hero.extra = 0
	_changed_shape()


func _changed_shape() -> void:
	guard = false
	drawing = false
	hero.kind = hero_kind()
	# (the beetle's wider: off a wall he was right up against)
	var r := _radius(hero)
	var from := hero.pos
	for i in 160:
		var p := from + Vector2.from_angle(i * 2.4) * i * 0.1
		if fits(r, p):
			hero.pos = p
			break
	hero.pose = rest(hero)
	if not hero.was.is_empty():
		hero.was["pose"] = hero.pose  # (another puppet: nothing to blend from)
	for i in 3:
		_sparks(hero.pos, 8, Color(["#7fa650", "#5f8a3a", "#6b4a2f"][i]))



## What he calls the weapon he's holding.
func weapon_name() -> String:
	return Acts.DRUID_NAMES.get(item_key("right"), item("right")["name"])


func _shuffle(a: Array) -> void:
	for i in range(a.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t = a[i]
		a[i] = a[j]
		a[j] = t


## Takes the next card into his hand (full, or none left anywhere: nothing).
func draw_card() -> void:
	if testing:
		return
	if hand().size() >= most():
		return
	if deck.is_empty():
		deck = used
		used = []
		_shuffle(deck)
	if not deck.is_empty():
		in_hand.append(deck.pop_back())


## His hand: the cards in it, then the READIED ones.
func hand() -> Array:
	return in_hand + readied


## The tool that plays (or shoots) card c of his hand.
func hand_key(c: Dictionary) -> String:
	return ("ready:%d" if c in readied else "card:%d") % int(c["n"])


## He's reached a chest: it opens.
func _open(c: Dictionary) -> void:
	c["open"] = true
	if String(hero.cur.get("k", "")) == "move":
		hero.cur = {}
	_offer_now(_card_offer(Acts.RUN["room"]))


## Offer o: now, or after what's offered already. He stops walking.
func _offer_now(o: Array) -> void:
	if o.is_empty():
		return
	if String(hero.cur.get("k", "")) == "move":
		hero.cur = {}
	if offer.is_empty():
		offer = o
	else:
		rewards.append(o)


## A rarity rolled from weights w (Acts.RUN).
func _roll(w: Dictionary) -> String:
	var total := 0
	for k in w:
		total += int(w[k])
	var at := rng.randi_range(1, maxi(total, 1))
	for k in w:
		at -= int(w[k])
		if at <= 0:
			return k
	return w.keys()[0]


## The rarities to look in for rarity r: it, then down, then up.
static func _from(r: String) -> Array:
	var i := Acts.RARITIES.find(r)
	var out := [r]
	for j in range(i - 1, -1, -1):
		out.append(Acts.RARITIES[j])
	for j in range(i + 1, Acts.RARITIES.size()):
		out.append(Acts.RARITIES[j])
	return out


## Every card he has, wherever it is.
func every_card() -> Array:
	var my := druid  # (a beetle's: the druid's)
	if my.is_empty():
		my = {}
		for k in ASIDE:
			my[k] = get(k)
	var out: Array = my["deck"] + my["in_hand"] + my["used"] + exile
	for c in [my["weapon"], my["shield"], my["flame"], cast.get("card", {})]:  # (not the READIED: they're not his to keep)
		if not c.is_empty():
			out.append(c)
	return out


## The card keys there are of rarity r that could be offered (a unique one
## he has can't), not counting `but`.
func _cards_of(r: String, but: Array) -> Array:
	var have := every_card().map(func(c): return c["k"])
	var out := []
	for k in Acts.CARDS:
		if Acts.CARDS[k].get("rarity", "") == r and not k in but and not (r == "unique" and k in have):
			out.append(k)
	return out


## Acts.RUN pick different cards, each's rarity rolled from weights w.
func _card_offer(w: Dictionary) -> Array:
	if testing:
		return []
	var ks := []
	for i in int(Acts.RUN["pick"]):
		for r in _from(_roll(w)):
			var can := _cards_of(r, ks)
			if not can.is_empty():
				ks.append(can[rng.randi_range(0, can.size() - 1)])
				break
	return ks.map(func(k): return {"n": -1, "k": k})


## n relics he hasn't got, each's rarity rolled from weights w.
func _relic_offer(w: Dictionary, n: int) -> Array:
	var ks := []
	for i in n:
		for r in _from(_roll(w)):
			var can := Acts.RELICS.keys().filter(func(k): return Acts.RELICS[k]["rarity"] == r and relics.count(k) < int(Acts.RELICS[k].get("levels", 1)) and not k in ks and not (Acts.RELICS[k].has("mark") and mark_keys(k).is_empty()))
			if not can.is_empty():
				ks.append(can[rng.randi_range(0, can.size() - 1)])
				break
	return ks.map(func(k): return {"n": -1, "k": k, "relic": true})


## Takes what's offered i: a card into his hand, or if that's full on top
## of the deck (returns its n); a relic (-1).
func take(i: int) -> int:
	var o: Dictionary = offer[i]
	_next_offer()
	if o.has("mark"):
		marks[o["mark"]] = o["k"]
		return -1
	if o.get("relic", false):
		_gain(o["k"])
		wiggle["relics"] = 0.4
		return -1
	if o.get("fruit", false):
		fruit += 1
		bites += bites_each()
		wiggle["fruit"] = 0.4
		return -1
	var c := {"n": made, "k": o["k"]}
	made += 1
	var hand: Array = in_hand if druid.is_empty() else druid["in_hand"]  # (a beetle's: for when he's himself)
	if hand.size() < most():
		hand.append(c)
	else:
		(deck if druid.is_empty() else druid["deck"]).append(c)
	return int(c["n"])


func skip() -> void:
	if not offer.is_empty() and offer[0].get("must", false):
		return
	_next_offer()


func _next_offer() -> void:
	offer = [] if rewards.is_empty() else rewards.pop_front()


# ---------------------------------------------------------------- fights

## The area p's in (-1: none, a hall).
func room_at(p: Vector2) -> int:
	var rs: Array = map.get("areas", [])
	for i in rs.size():
		if Rect2(rs[i]).has_point(p):
			return i
	return -1


## Whether area i has an enemy of its own still alive.
func room_live(i: int) -> bool:
	for j in foes.size():
		if homes[j] == i and foes[j].alive():
			return true
	return false


## Walked into a room with enemies still in it: a fight starts. Its new
## hand once he's free (not mid-swing or casting); as the beetle, none.
func _fight_check() -> void:
	if testing or not map.has("areas"):
		return
	var i := room_at(hero.pos)
	if i >= 0 and i != fight_room and room_live(i):
		fight_room = i
		fight_due = druid.is_empty()
	if fight_due and cast.is_empty() and offer.is_empty() and (hero.idle() or String(hero.cur.get("k", "")) == "move"):
		fight_due = false
		_new_fight()


## A fight's new hand: the cards in his hand and those played back in the
## deck, shuffled, the marked ones dealt first. (Everything else carries
## on: READIED cards, a weapon, shield or flame he holds, a shift, the
## draw bar.)
func _new_fight() -> void:
	_end_part_form()
	if not shifted():
		deck.append_array(exile)  # (the shift cards back)
		exile = []
	deck.append_array(in_hand)
	deck.append_array(used)
	in_hand = []
	used = []
	_shuffle(deck)
	_marks_first()
	for i in int(Acts.CARD_RULES["deal"]) + int(boon("deal", 0)):
		draw_card()
	_fight_boons()
	parts = {}
	plates = 0
	horn_at = 0
	wing_at = 0
	if hero.idle():
		hero.pose = rest(hero)


## SOFT MOSS and HARD BARK, back for a fight (one each, never more).
func _fight_boons() -> void:
	moss = boon("first hit", 0) > 0
	bark = boon("free block", 0) > 0


## The marked cards to the back of the deck (drawn first).
func _marks_first() -> void:
	var moved := 0
	for k in marks.values():
		for j in range(deck.size() - 1 - moved, -1, -1):
			if deck[j]["k"] == k:
				deck.append(deck.pop_at(j))
				moved += 1
				break


## The card keys he could pick for mark relic r (of its group).
func mark_keys(r: String) -> Array:
	var g := String(Acts.RELICS[r]["mark"])
	var out := []
	for c in every_card():
		if not c["k"] in out and (g == "" or Acts.CARDS[c["k"]]["group"] == g):
			out.append(c["k"])
	return out


## The most cards his hand holds.
func most() -> int:
	return int(Acts.CARD_RULES["most"]) + int(boon("most", 0))


## Relic r is his: what it adds, and (once) what it does to the deck.
## (Taken, a relic's added to bites: a FRUIT's are counted when it's taken.)
func _gain(r: String) -> void:
	relics.append(r)
	var t: Dictionary = Acts.RELICS[r]
	hero.max_hp += int(t.get("hp", 0))
	hero.hp += int(t.get("hp", 0))
	stamina_max += int(t.get("stamina", 0))
	stamina += int(t.get("stamina", 0))
	bites += fruit * int(t.get("bites", 0))
	if t.has("first hit"):
		moss = true
	if t.has("free block"):
		bark = true
	if t.has("mark") and not marks.has(r):
		# (first: which card it's for)
		var pick := mark_keys(r).map(func(k): return {"n": -1, "k": k, "mark": r, "must": true})
		if not pick.is_empty():
			if not offer.is_empty():
				rewards.push_front(offer)
			offer = pick
	if t.get("graft", false):
		for c in every_card():
			if Acts.CARDS[c["k"]].get("rarity", "") != "common":
				continue
			var can := _cards_of("uncommon", [])
			if can.is_empty():
				can = _cards_of("common", [c["k"]])
			if not can.is_empty():
				c["k"] = can[rng.randi_range(0, can.size() - 1)]


## Whether the boss is dead and all he gave has been taken: the floor's done.
func floor_done() -> bool:
	return boss_down and offer.is_empty()


## What goes on to the next floor (CardDuel's carry_).
func carry() -> Dictionary:
	return {"floor": floor_n + 1, "relics": relics.duplicate(), "hp": hero.hp, "fruit": fruit, "kills": kills, "slain": slain, "rooms": rooms_before + cleared.size(), "marks": marks.duplicate(), "testing": testing, "picked": picked}


## The run so far, for the screen when he dies: [label, number].
func summary() -> Array:
	return [["FLOOR", floor_n], ["ROOMS CLEARED", rooms_before + cleared.size()], ["ENEMIES SLAIN", slain],
		["CARDS", every_card().size()], ["CHARMS", relics.size()]]


## The keys of every card he has (the next floor's deck).
func all_cards() -> Array:
	return every_card().map(func(c): return c["k"])


## Whether he's hit enough for a new hand.
func can_new_hand() -> bool:
	return light_hits >= int(Acts.CARD_RULES["new hand"])


## His whole hand used, and a new one drawn. Takes no step.
func new_hand() -> bool:
	if not hero.idle() or result != "" or not offer.is_empty():
		return false
	if testing or not can_new_hand():
		wiggle["new hand"] = 0.4
		return false
	light_hits = 0
	used.append_array(in_hand)
	in_hand = []
	readied = []  # (gone)
	for i in int(Acts.CARD_RULES["fresh"]) + int(boon("draws", 0)):
		draw_card()
	return true


## A LIGHT of his has hit: it fills the draw bar `fill` (and KEEN EDGE's),
## and each time that's full, cards (the rest stays in). 0: from afar, it
## only counts for REDRAW.
func _light_hit(fill: int) -> void:
	light_hits = mini(light_hits + 1, int(Acts.CARD_RULES["new hand"]))
	if fill <= 0:
		return
	_fill(fill + int(boon("fill", 0)))


## n more in the draw bar, and cards each time it's full.
func _fill(n: int) -> void:
	bar += n
	var full := int(Acts.CARD_RULES["bar"])
	while bar >= full:
		bar -= full
		for i in int(Acts.CARD_RULES["draw"]) + int(boon("hit draws", 0)):
			draw_card()


## What a hit with what's in his right hand puts in the draw bar.
func fill_of() -> int:
	return int(item("right").get("fill", 2))


static func data(card: Dictionary) -> Dictionary:
	return Acts.CARDS[card["k"]]


## The card tool k plays or shoots ({} = none).
func card_of(k: String) -> Dictionary:
	if k.begins_with("card:"):
		for c in in_hand:
			if int(c["n"]) == int(k.trim_prefix("card:")):
				return c
		if cast.get("k", "") == k:
			return cast["card"]
	elif k.begins_with("ready:"):
		for c in readied:
			if int(c["n"]) == int(k.trim_prefix("ready:")):
				return c
	elif k.begins_with("offer:"):
		return offer[int(k.trim_prefix("offer:"))]
	elif k.begins_with("flame:"):
		return flame
	return {}


func mid_cast() -> bool:
	return cast.has("act")


## What he was casting is stopped: its card's used all the same.
func _lose_cast() -> void:
	used.append(cast["card"])
	cast = {}


## Whether the shield he's growing is big enough to stop a hit (just one).
func half_shield() -> bool:
	if not mid_cast() or data(cast["card"])["kind"] != "shield" or cast.get("stopped", false) or not flame.is_empty():
		return false
	return (int(cast["b"]) + 1.0) / cast["act"]["steps"].size() >= float(data(cast["card"])["stops from"])


func guarding(v: Unit) -> Dictionary:
	var g: Dictionary = super(v)
	if v == hero and half_shield():
		g = Acts.ITEMS[data(cast["card"])["item"]]["does"]["block"]
	if v == hero and not g.is_empty() and (bark or bark_step == step_n):
		g = g.duplicate()
		g["cut"] = 0.0  # HARD BARK: the whole hit
		g["arrows"] = true
	if v == hero and (_plate_hit or (g.is_empty() and _plated())):
		return PLATE_BLOCK
	return g


## PLATING's block: the whole hit, arrows too, from any side.
const PLATE_BLOCK := {"block": 360.0, "cut": 0.0, "arrows": true}


## Whether PLATING could stop a hit now (blocks left, or the plated wings).
func _plated() -> bool:
	return has_part("plating") and not current(hero).get("safe", false) and (plates > 0 or has_part("wings"))


## GUARD's block first; then PLATING: the plated wings stop one from behind
## (none used), GUARD up stops one without using any, else one's used.
func blocks(v: Unit, at: Vector2) -> bool:
	_plate_hit = false
	if v != hero:
		return super(v, at)
	if guarding(v) != PLATE_BLOCK and super(v, at):
		return true
	if not _plated():
		return false
	var behind := absf(angle_difference(v.ang, (at - v.pos).angle())) > PI / 2.0
	if (has_part("wings") and behind) or plates > 0:
		_plate_hit = true
		if not (has_part("wings") and behind) and not guard:
			plates -= 1
			wiggle["guard"] = 0.4
		return true
	return false


## GUARD up stops a cast.
func toggle_guard() -> bool:
	if half_shield():
		return false  # (it's up already)
	if mid_cast() and not guard and not guard_spec().is_empty():
		_lose_cast()
	return super()


## No running while he casts.
func toggle_run() -> bool:
	if mid_cast():
		wiggle["move"] = 0.4
		return false
	return super()


## Casting as he walks, or stands: the cast's pose.
func rest(u: Unit) -> Dictionary:
	if u == hero and hero != null and mid_cast() and int(cast["b"]) >= 0:
		return pose_for(u, cast["act"]["steps"][int(cast["b"])], cast["act"])
	return super(u)


## No GUARD with a flame in his left hand.
func guard_spec() -> Dictionary:
	if not druid.is_empty() and blocks_left <= 0:
		return {}  # (the beetle's blocks are gone)
	return super() if flame.is_empty() else {}


func backstab_target() -> Unit:
	return super() if druid.is_empty() else null


## A beast's pose: its legs going while it moves, the beetle's wing cases up
## with GUARD, and clip k on top.
func _beast_pose(k: String, f: float) -> Dictionary:
	var path := String(Acts.DUEL_UNITS[hero_kind()]["art"])
	var out := RigArt.pose(path, "", 0.0)
	if hero != null and String(current(hero).get("ph", "")) in ["move", "roll"]:
		_over(out, RigArt.track_pose(path, "walk", step_n * 2 % 8), false)
	if guard:
		_over(out, RigArt.track_pose(path, "guard", 1.0), false)
	if k != "":
		_over(out, RigArt.track_pose(path, k, f), false)
	return out


func blade(u: Unit, pose: Dictionary, p: Vector2, a: float, node := "blade") -> Array:
	if node in ["drake jaws", "drake tail"]:
		var polys := []
		for n in (["head", "jaw"] if node == "drake jaws" else ["tail1", "tail2"]):
			polys.append_array(super(u, pose, p, a, n))
		return polys
	if not node in ["jaws", "front"]:
		return super(u, pose, p, a, node)
	var out := []
	for n in ["mand_l", "mand_r", "head"] + (["shell"] if node == "front" else []):  # (the two claws and the head between them; a charge rams with the shell too)
		out.append_array(super(u, pose, p, a, n))
	return out


## A beast's attack a (tool k): WING BEAT's gust on its swing steps (the
## push on the first), TAIL SLAM's turn once it's done.
func _beast_marks(a: Dictionary, k: String) -> void:
	if a.is_empty() or not k.begins_with("right:"):
		return
	var s := spec(k)
	var first := true
	for st in a["steps"]:
		if s.has("gust") and st.get("ph", "") == "act":
			st["gust"] = s["gust"]
			st["push gust"] = first
			first = false
	if s.get("turn", false):
		a["turn away"] = true


## Whether p is in front of the hero in gust g (its wedge and range).
func _in_gust(g: Dictionary, p: Vector2) -> bool:
	return hero.pos.distance_to(p) <= float(g["range"]) \
		and absf(angle_difference(hero.ang, (p - hero.pos).angle())) <= deg_to_rad(float(g["wedge"])) / 2.0


## WING BEAT: enemies' shots in front turned back (his now).
func _deflect(g: Dictionary) -> void:
	for s in shots:
		if s["by"] != hero and _in_gust(g, s["p"]):
			s["by"] = hero
			s["ang"] = float(s["ang"]) + PI
			s["from"] = s["p"]
			s["left"] = float(Acts.SHOTS[s["k"]]["range"])


## WING BEAT: everyone in front pushed away.
func _gust_push(g: Dictionary) -> void:
	for v in foes:
		if v.alive() and _in_gust(g, v.pos):
			_walk(v, v.pos + (v.pos - hero.pos).normalized() * float(g["push"]))


## The full drake breathes from its mouth, well ahead of its middle.
func shot_from(u: Unit, ang: float, p := Vector2.INF) -> Vector2:
	if u == hero and hero != null and hero_kind() == "drake" and p == Vector2.INF:
		return u.pos + Vector2.from_angle(ang) * float(Acts.FULL_DRAKE["mouth"])
	return super(u, ang, p)


## The shield's away while there's a flame in that hand.
func hero_pose(k: String, f: float, mirror: bool, parts := {}) -> Dictionary:
	if not druid.is_empty():
		return _beast_pose(k, f)
	var out := super(k, f, mirror, parts)
	if is_drake():
		# The drake's head and tail; with no weapon card, claws for his dagger.
		if out["head"]["part"] == "helm":  # (the chomp turns it on its side)
			out["head"]["part"] = "drake_head"
		out["head"]["pos"] = Vector2(out["head"]["pos"]) + Vector2(float(Acts.DRAKE["head forward"]), 0.0)
		out["tail"]["vis"] = true
		if weapon.is_empty():
			out["claw_r"]["vis"] = true
			for n in Acts.ITEMS[item_key("right")]["nodes"]:
				if out.has(n + "_r"):
					out[n + "_r"]["vis"] = false
	_parts_pose(out)
	# The bow swung: gripped by its end.
	out["bow_swung"]["vis"] = is_bow(item_key("right")) and k.begins_with("qs_")
	if out["bow_swung"]["vis"]:
		for n in ["bow", "bow_string", "arrow"]:
			out[n]["vis"] = false
	var busy: bool = not flame.is_empty() or (hero != null and hero.cur.get("left hand", false)) or cast.get("act", {}).get("left hand", false)
	if busy and Acts.ITEMS[held("left")].get("does", {}).has("block"):
		for n in Acts.ITEMS[held("left")]["nodes"]:
			if out.has(n + "_l"):
				out[n + "_l"]["vis"] = false
	return out


## The shifter's parts on his puppet; FANGS' bite (the drake's chomp) with
## his own head, not the drake's.
func _parts_pose(out: Dictionary) -> void:
	if not is_drake() and String(out["head"]["part"]).begins_with("drake_head"):
		out["head"]["part"] = "helm"
		out["jaw"]["vis"] = false
	for k in ["wings", "scales", "fur", "plating", "horns", "fangs"]:
		out[k]["vis"] = has_part(k)
	if has_part("wings") and has_part("plating"):
		out["wings"]["part"] = "part_wings_plated"
	if has_part("talons") and weapon.is_empty():
		out["claw_r"]["vis"] = true
		out["claw_r"]["part"] = "part_talons"  # (shaded dark to the tips; the drake's own are plain)
		out["claw_l"]["vis"] = held("left") == "empty" and flame.is_empty()
		for n in Acts.ITEMS[item_key("right")]["nodes"]:
			if out.has(n + "_r"):
				out[n + "_r"]["vis"] = false


## The flame's gone from his hand (its card used).
func _spend_flame() -> void:
	used.append(flame)
	flame = {}
	_light()
	hero.pose = rest(hero) if hero.idle() else pose_for(hero, current(hero), hero.cur)


## Whether tool k is a card you aim (the others just happen).
func aimed_card(k: String) -> bool:
	var c := card_of(k)
	return not c.is_empty() and k != "flame:blade" and (k.begins_with("ready:") or k == "flame:throw" or data(c)["kind"] in ["attack", "area"])


## Whether tool k would throw the weapon card he's holding: its last swing.
func throws(k: String) -> bool:
	return swings == 1 and not weapon.is_empty() and data(weapon).has("throw") and k in ["right:light", "right:heavy"]


func spec(k: String) -> Dictionary:
	var c := card_of(k)
	if k == "right:throw":
		if weapon.is_empty():
			return {}
		# (a bow's is its swing, let go of)
		var hurl: Dictionary = super("right:heavy" if item("right")["hands"] == 2 else "right:light").duplicate()
		hurl["shot"] = data(weapon)["hurl"]
		hurl["live"] = []
		hurl["wind"] = int(data(weapon).get("spin", hurl["wind"]))
		hurl.erase("lunge")
		hurl.erase("keeps guard")
		hurl.erase("back")
		return hurl
	if c.is_empty():
		if weapon.is_empty() and k == "right:light" and has_part("talons"):
			if held("left") == "empty" and flame.is_empty():
				return Acts.CARD_DOES["talon swipe"]  # TALONS
			var one: Dictionary = Acts.CARD_DOES["talon swipe"].duplicate()
			one["then"] = "talon_backhand"  # (the left hand's full: the right hand swipes back itself)
			one.erase("then blade")
			return one
		if is_drake() and weapon.is_empty() and k in ["right:light", "right:heavy"]:
			return Acts.CARD_DOES[Acts.DRAKE[k.trim_prefix("right:")]]
		if weapon.is_empty() and k == "right:heavy" and has_part("fangs"):
			return Acts.CARD_DOES["chomp"]  # FANGS
		if k.begins_with("right:") and Acts.CARD_DOES.has(k.trim_prefix("right:")):
			return Acts.CARD_DOES[k.trim_prefix("right:")]
		if not throws(k):
			return super(k)
		var th: Dictionary = super(k).duplicate()
		th["shot"] = data(weapon)["throw"][k.trim_prefix("right:")]
		th["live"] = []  # (the blade's in the air, not on his arm)
		th.erase("lunge")
		return th
	var t := data(c)
	if k.begins_with("flame:"):
		var fl: Dictionary = Acts.HAND_THROW.duplicate()
		if k == "flame:throw":
			fl["shot"] = t["throw"]
			if is_drake():
				fl = Acts.DRAKE["breath"].duplicate()
				fl["shot"] = t["breath"]
		return fl
	if k.begins_with("ready:"):
		var s: Dictionary = Acts.ITEMS[t["item"]]["does"][t["does"]].duplicate()
		s["wind"] = int(Acts.CARD_RULES["wind"])
		s.merge(t.get("cast", {}), true)
		s["st"] = 0  # (paid for when it was readied)
		s.erase("casts")
		s.erase("loaded")
		if t.has("shot"):
			s["shot"] = t["shot"]
		return s
	if t["kind"] != "attack":
		return t
	if not druid.is_empty() and not t.has("does"):
		return Acts.ITEMS["longsword"]["does"]["heavy"]  # (a druid's card, offered to the beetle)
	return spec("right:" + String(t.get("does", "heavy")))


## Steps tool k takes (a card's number).
func steps_of(k: String) -> int:
	var t := data(card_of(k))
	if k.begins_with("ready:"):
		var r := spec(k)  # (READIED: its shot)
		return int(r["wind"]) + int(r["swing"]) + int(r["rec"])
	match t["kind"]:
		"attack":
			var s := spec(k)
			return int(s["wind"]) + int(s["swing"]) + int(s["rec"])
		"hand", "ready", "area", "shape", "part", "weapon", "shield":
			return int(t["steps"])
	return 0


func shape(k: String, at: Vector2) -> Dictionary:
	if k == "turn back":
		return {} if not shifted() else _act(k, [{"ph": "change", "turn back": true}])
	var c := card_of(k)
	if k == "roll" and druid.is_empty():
		return _part_roll(at)
	if k == "roll" and hero_kind() == "drake" and step_n >= wing_at:
		return _jump(at)  # (the full drake's roll)
	if c.is_empty():
		var b := super(k, at)
		if not druid.is_empty():
			_beast_marks(b, k)
		if k == "right:throw" and not b.is_empty() and data(weapon).has("spin"):
			_spin(b)
		return b
	var t := data(c)
	if k.begins_with("ready:"):
		return _shot(k, t, at)
	if k == "flame:blade":
		return _coating(k)
	if k == "flame:throw":
		return _throwing(k, at)
	match t["kind"]:
		"attack":
			return super("right:" + String(t.get("does", "heavy")), at)
		"shape", "part":
			var sh := []
			for i in int(t["steps"]):
				sh.append({"ph": "wind", "clip": t["clip"], "frame": i + 1})
			sh[sh.size() - 1][t["kind"]] = c
			var turn := _act(k, sh)
			turn["label"] = t["name"]
			return turn
		"hand":
			var fl := []
			for i in int(t["steps"]):
				fl.append({"ph": "wind", "clip": t["clip"], "frame": i + 1, "mirror": true})
			fl[fl.size() - 1]["flame"] = c
			var call := _act(k, fl)
			call["label"] = t["name"]
			call["left hand"] = true  # (no shield in it meanwhile)
			return call
		"ready":
			return _readying(k, c, t)
		"area":
			return _growing(k, c, t, at)
		"weapon", "shield":
			return _summoning(k, t)
	return {}


## THROW's wind-up made a spin: the blade held straight out, once round to
## where it's aimed, then let go.
func _spin(a: Dictionary) -> void:
	var n := int(data(weapon)["spin"])
	var to := float(a["steps"][0]["face"])
	a["aim"] = to
	for i in a["steps"].size():
		var st: Dictionary = a["steps"][i]
		st["clip"] = "cm2_light"
		st["frame"] = 5 if i < n else mini(6 + i - n, 9)
		if i < n:
			st["face"] = to + TAU * (n - 1 - i) / n


## Whether tool k shoots the bow he's holding (which can be held drawn).
func draws_bow(k: String) -> bool:
	return k == "right:light" and is_bow(item_key("right"))


## Whether item th is one of the druid's bows (held in his left, shot with
## LIGHT, swung with HEAVY).
static func is_bow(th: String) -> bool:
	return th in ["druid bow", "light bow"]


## The step he shoots on.
func _shoots_on() -> int:
	return int(spec("right:light")["wind"]) + int(Acts.CARD_STAMINA["wind"])


## Steps until it's shot, if he let go now.
func steps_to_shot() -> int:
	return _shoots_on() - int(hero.cur["b"])


## The bow being drawn turns to `at`.
func aim_bow(at: Vector2) -> void:
	if not drawing or not hero.cur.get("drawn", false):
		return
	if target != null:
		at = target.pos
	if at.distance_to(hero.pos) > 0.5:
		hero.cur["steps"][int(hero.cur["b"])]["face"] = (at - hero.pos).angle()


## Let go: it's shot next step, or once it's all the way back.
func loose() -> void:
	if drawing and hero.cur.get("drawn", false) and drawn > 0:
		hero.cur["b"] = _shoots_on()
	drawing = false


## How many times its damage a bow drawn this long does.
func power() -> float:
	return lerpf(1.0, float(Acts.DRAW["times"]), clampf((drawn - 1.0) / float(Acts.DRAW["steps"]), 0.0, 1.0))


## Throwing the flame at `at`, with the left hand (a drake: breathing it).
func _throwing(k: String, at: Vector2) -> Dictionary:
	if target != null:
		at = target.pos
	var steps := []
	for st in attack_steps(Acts.DRAKE["breath"] if is_drake() else Acts.HAND_THROW):
		st.erase("track")
		st["mirror"] = not is_drake()
		if st["ph"] == "act":
			st["shoot"] = data(flame)["breath" if is_drake() else "throw"]
		steps.append(st)
	steps[0]["face"] = (at - hero.pos).angle() if at.distance_to(hero.pos) > 0.5 else hero.ang
	var a := _act(k, steps)
	a["label"] = "BREATHE" if is_drake() else "THROW"
	a["left hand"] = true  # (no shield in it meanwhile)
	return a


## Putting the flame on his weapon.
func _coating(k: String) -> Dictionary:
	var steps := []
	for i in range(1, int(Acts.COAT["steps"]) + 1):
		var st := {"ph": "change"}
		if not is_bow(item_key("right")):
			st.merge({"clip": Acts.COAT["clip"], "frame": i})
		steps.append(st)
	steps[steps.size() - 1]["coat"] = data(flame)["coat"]
	steps.append({"ph": "change"})
	var a := _act(k, steps)
	a["label"] = "BLADE"
	a["left hand"] = true  # (no shield in it meanwhile)
	return a


## Winding up a "ready" card: at the last step it's in a slot.
func _readying(k: String, c: Dictionary, t: Dictionary) -> Dictionary:
	var mirror: bool = int(Acts.ITEMS[t["item"]]["hands"]) == 1
	var steps := []
	var n := int(t["steps"])
	var last_f := RigArt.frames(art(hero), String(t["clip"])) - 1 if t.has("cast") else n
	for i in range(1, n + 1):
		steps.append({"ph": "reload", "clip": t["clip"], "frame": float(last_f * i) / n, "mirror": mirror})
	var last: Dictionary = steps[steps.size() - 1]
	last["ready"] = c
	if t["item"] == "crossbow":
		last["reload"] = "left0"
	var a := _act(k, steps)
	a["label"] = t["name"]
	a["as"] = t["item"]
	_parts(a, t)
	return a


## Growing weapon or shield card t in his hand: held at the last step.
func _summoning(k: String, t: Dictionary) -> Dictionary:
	var steps := []
	var n := int(t["steps"])
	var left: bool = t["kind"] == "shield"
	var clip := String(Acts.ITEMS[t["item"]]["does"]["block"]["clip"] if left else Acts.SUMMON["clip"])
	var full := RigArt.frames(art(hero), clip) - 1
	for i in range(1, n + 1):
		steps.append({"ph": "wind", "clip": clip, "frame": float(full * i) / n,
			"mirror": left or is_bow(t["item"]), "done": float(i) / n})  # (the bow's in his left)
	steps[n - 1]["change"] = ["left" if left else "right", k]
	var a := _act(k, steps)
	a["label"] = t["name"]
	a["summons"] = t["item"]
	a["hand"] = "left" if left else "right"
	return a


## Summoning: the old weapon shrinking, then the new one growing.
func _summon_pose(u: Unit, st: Dictionary, a: Dictionary) -> Dictionary:
	var done := float(st["done"])
	var shrink := float(Acts.SUMMON["shrink"])
	var h := String(a["hand"])
	var was := [gear[h], grip, up[h]]
	var big := 1.0 - done / shrink
	if done >= shrink:
		if h == "left":
			gear[h] = [a["summons"], a["summons"]]
			grip = ""
		else:
			_hold_item(a["summons"])
		up[h] = 0
		big = (done - shrink) / (1.0 - shrink)
	var out := super.pose_for(u, st, a)
	out["hand_l" if h == "left" or is_bow(item_key("right")) else "hand_r"]["grow"] = maxf(big, 0.05)
	gear[h] = was[0]
	grip = was[1]
	up[h] = was[2]
	return out


## Growing an area at `at` (as near it as he can): GROW's clip, its wind-up
## in the card's `steps` steps.
## (Locked on or not, it's aimed by hand.)
func _growing(k: String, c: Dictionary, t: Dictionary, at: Vector2) -> Dictionary:
	at = spot(at)
	var wind := int(t["steps"])
	var full := int(Acts.GROW["wind"])
	var steps := []
	for i in range(1, wind + 1):
		steps.append({"ph": "wind", "clip": Acts.GROW["clip"], "frame": float(full * i) / wind, "mirror": true})
	steps.append({"ph": "act", "clip": Acts.GROW["clip"], "frame": full + 1, "mirror": true, "grow": {"k": t["area"], "at": at}, "card": c})
	for i in int(Acts.GROW["rec"]):
		steps.append({"ph": "rec", "clip": Acts.GROW["clip"], "frame": full + 2 + i, "mirror": true})
	steps[0]["face"] = (at - hero.pos).angle() if at.distance_to(hero.pos) > 0.5 else hero.ang
	var a := _act(k, steps)
	a["label"] = t["name"]
	a["as"] = "staff"
	return a


## Where an area aimed at `at` would grow: in range, this side of a wall.
func spot(at: Vector2) -> Vector2:
	var to := hero.pos + (at - hero.pos).limit_length(Acts.AREA_RANGE * boon("reach", 1.0))
	var out := hero.pos
	for i in range(1, ceili(hero.pos.distance_to(to) / 2.0) + 1):
		var q := hero.pos.move_toward(to, 2.0 * i)
		if not open_at(q):
			break
		out = q
	return out


## Shooting a readied one: the end of its wind-up, then the shot.
func _shot(k: String, t: Dictionary, at: Vector2) -> Dictionary:
	if target != null:
		at = target.pos
	var s: Dictionary = Acts.ITEMS[t["item"]]["does"][t["does"]]
	if t.has("cast"):
		s = s.merged(t["cast"], true)
	var steps := attack_steps(s).slice(0 if t.has("cast") else int(s["wind"]) - int(Acts.CARD_RULES["wind"]))
	for st in steps:
		st.erase("track")
		st["mirror"] = int(Acts.ITEMS[t["item"]]["hands"]) == 1
		if st.has("shoot"):
			st["empties"] = card_of(k)
			if t.has("shot"):
				st["shoot"] = t["shot"]
			if t["item"] == "crossbow":
				st["unload"] = "left0"
	steps[0]["face"] = (at - hero.pos).angle() if at.distance_to(hero.pos) > 0.5 else hero.ang
	var a := _act(k, steps)
	a["label"] = t["name"]
	a["as"] = t["item"]
	_parts(a, t)
	return a


func _parts(a: Dictionary, t: Dictionary) -> void:
	var s: Dictionary = Acts.ITEMS[t["item"]]["does"][t["does"]]
	if s.has("parts"):
		a["parts"] = s["parts"]


## An action with "as" (an Acts.ITEMS key) is done holding that instead:
## a one-handed item in the left hand.
func pose_for(u: Unit, st: Dictionary, a: Dictionary) -> Dictionary:
	if u == hero and a.has("summons") and st.has("done"):
		return _summon_pose(u, st, a)
	if u == hero and a.get("threw", false):
		var empty := super(u, st, a)
		for n in Acts.ITEMS[item_key("right")]["nodes"] + ["bow_swung"]:
			for side in ["", "_r", "_l"]:
				if empty.has(n + side):
					empty[n + side] = empty[n + side].duplicate()
					empty[n + side]["vis"] = false
		return empty
	if u != hero or not a.has("as"):
		return super(u, st, a)
	var was := [gear, up, grip]
	var two: bool = int(Acts.ITEMS[a["as"]]["hands"]) == 2
	gear = {"left": [a["as"], a["as"]], "right": was[0]["right"]}
	up = {"left": 0, "right": was[1]["right"]}
	grip = "left" if two else ""
	var out := super(u, st, a)
	gear = was[0]
	up = was[1]
	grip = was[2]
	return out


func cost(k: String) -> int:
	var c := int(Acts.CARD_STAMINA["times"]) * (super(k) if card_of(k).is_empty() else int(spec(k).get("st", 0)))
	if k == "roll":
		c = maxi(c - int(boon("roll st", 0)), 0)  # LIGHT FEET
	return c


func run_st() -> int:
	return int(Acts.CARD_STAMINA["times"]) * super()


## Anything but walking or waiting stops what he's casting.
func plan(k: String, at: Vector2) -> bool:
	if not offer.is_empty():
		return false
	if cast.is_empty() or k in ["move", "steer", "wait"]:
		return _plan(k, at)
	var was := cast
	cast = {}
	if not _plan(k, at):
		cast = was  # (he can't do that: still casting)
		return false
	used.append(was["card"])
	return true


func _plan(k: String, at: Vector2) -> bool:
	if not _plan_one(k, at):
		return false
	_stand_after()
	return true


## An attack or a shot winds up and recovers longer (CARD_STAMINA wind / rec):
## its first wind-up step and its last step each held that many more steps.
func _stand_after() -> void:
	var steps: Array = hero.cur.get("steps", [])
	if not steps.any(func(s): return s.has("live") or s.has("shoot")):
		return
	var first := 0
	for i in steps.size():
		if steps[i].get("ph", "") == "wind":
			first = i
			break
	var start: Dictionary = steps[first].duplicate()
	for e in ["live", "shoot", "fwd", "dmg", "push", "drains", "burn", "safe"]:
		start.erase(e)
	start["ph"] = "wind"
	for i in int(Acts.CARD_STAMINA["wind"]):
		steps.insert(first, start.duplicate())
	var end: Dictionary = steps[-1]
	for i in int(Acts.CARD_STAMINA["rec"]):
		steps.append({"ph": "rec", "clip": end.get("clip", ""), "frame": end.get("frame", 0), "mirror": end.get("mirror", false)})


func _plan_one(k: String, at: Vector2) -> bool:
	var c := card_of(k)
	if c.is_empty():
		if k.begins_with("card:") or k.begins_with("ready:"):
			return false
		var ok := super.plan(k, at)
		if ok:
			drawn = 0
			if draws_bow(k):
				hero.cur["drawn"] = true
			else:
				drawing = false
		if ok and k in ["right:light", "right:backstab"]:
			_swung()
		return ok
	if not hero.idle() or result != "":
		return false
	if cost(k) > stamina:
		wiggle["stamina"] = 0.4
		return false
	var t := data(c)
	if not k.begins_with("ready:") and not k.begins_with("flame:"):
		match t["kind"]:
			"attack":
				if not super.plan("right:" + String(t.get("does", "heavy")), at):
					return false
				_swung()
				_use(c)
				return true
			"hand":
				if not flame.is_empty():
					wiggle["flame"] = 0.4
					return false
	stamina -= cost(k)
	guard = false
	hero.crouch = false
	hero.cur = shape(k, at)
	drawing = false
	if k.begins_with("card:"):
		in_hand.erase(c)
		cast = {"k": k, "card": c}
		if t.get("walk", false):
			cast["act"] = hero.cur
			cast["b"] = -1
			hero.cur = _act(k, [{"ph": "cast"}])
			hero.cur["label"] = t["name"]
			run = false
	if t.get("item", "") == "crossbow":
		loaded["left0"] = k.begins_with("ready:")  # (how it's drawn)
	return true


## Card c goes from his hand (or what he was casting) to the used ones.
func _use(c: Dictionary) -> void:
	in_hand.erase(c)
	cast = {}
	used.append(c)


## A swing of the weapon card's (the bow's only go when it's shot).
func _swung() -> void:
	if not weapon.is_empty() and not is_bow(item_key("right")):
		swings -= 1


## He holds item th in his right hand (both, if it's the claymore or the bow).
func _hold_item(th: String) -> void:
	gear["right"] = [th, th]
	grip = "right" if th == "claymore" or int(Acts.ITEMS[th]["hands"]) == 2 else ""


func _change(h: String, what: String) -> void:
	var c := card_of(what)
	if c.is_empty():
		super(h, what)
		return
	cast = {}
	if data(c)["kind"] == "shield":
		if not shield.is_empty():
			used.append(shield)
		shield = c  # (it's used once it breaks)
		blocks_left = int(data(c)["blocks"]) + int(boon("blocks", 0))
		shield_burnt = 0
		gear["left"] = [data(c)["item"], data(c)["item"]]
		guard = guard_spec().get("hand", "") == "left"  # (it's up already)
		return
	if not weapon.is_empty():
		used.append(weapon)
	weapon = c  # (it's used once its swings are)
	swings = int(data(c)["swings"])
	_hold_item(data(c)["item"])


func step() -> void:
	if result != "":
		return
	_plate_hit = false
	var st := current(hero)
	if mid_cast() and not hero.idle() and String(hero.cur["k"]) != "hurt":
		# The cast goes on with whatever he's doing; its last step does it.
		cast["b"] = int(cast["b"]) + 1
		if int(cast["b"]) == cast["act"]["steps"].size() - 1:
			var last: Dictionary = cast["act"]["steps"][-1]
			for e in ["ready", "reload", "flame", "change"]:
				if last.has(e):
					st[e] = last[e]
	blasts = blasts.filter(func(b): return step_n - int(b["step"]) < Acts.BLAST_STEPS)
	if coat != "" and String(hero.cur.get("k", "")) in ["right:light", "right:heavy", "right:backstab"] and not hero.cur.has("flare"):
		hero.cur["flare"] = coat  # (lit, and drawn, as it strikes: the coat is gone once it hits)
	breaths = breaths.filter(func(b): return step_n - int(b["step"]) < BREATH_STEPS)
	var up := foes.filter(func(f): return f.alive())
	if st.has("gust"):
		_deflect(st["gust"])
	var doing: Dictionary = hero.cur
	super()
	if st.get("push gust", false) and hero.alive():
		_gust_push(st["gust"])
	if doing.get("turn away", false) and int(doing["b"]) >= doing["steps"].size():
		# TAIL SLAM done: he's facing the way it left him (away).
		hero.ang = wrapf(hero.ang + PI, -PI, PI)
		hero.pose = rest(hero)
		hero.was = {}
	_roll_hits()
	_fight_check()
	slain += up.filter(func(f): return not f.alive()).size()
	# GREEN BLOOD: every second kill (by anything), a bite back.
	for f in up:
		if not f.alive() and boon("kill fill", 0) > 0:
			_fill(int(boon("kill fill", 0)))  # CLEAN CUT
	var every := int(boon("kill bite", 0))
	if every > 0:
		for f in up:
			if not f.alive():
				kills += 1
				if kills % every == 0:
					bites = mini(bites + 1, bites_max())
					wiggle["fruit"] = 0.4
	if drawing:
		if hero.cur.get("drawn", false):
			if int(hero.cur["b"]) == _shoots_on():
				hero.cur["b"] = _shoots_on() - 1  # (all the way back, and held)
				drawn += 1
		else:
			drawing = false  # hit
	if st.has("ready"):
		cast = {}
		used.append(st["ready"])
		readied.append({"n": made, "k": st["ready"]["k"], "t": float(Acts.CARD_RULES["keep"])})
		made += 1
	if st.has("coat"):
		coat = st["coat"]
		var as_is := hero.pose  # (his hand's still at the tip)
		_spend_flame()
		hero.pose = as_is
	if st.has("flame"):
		cast = {}
		flame = st["flame"]
		flame["t"] = float(Acts.CARD_RULES["keep"])
		_light()
	if st.has("grow"):
		areas.append({"k": st["grow"]["k"], "at": st["grow"]["at"], "left": int(Acts.AREAS[st["grow"]["k"]]["steps"]), "fire": false,
			"r": area_r(st["grow"]["k"])})
		_use(st["card"])
	# Hit: what he was casting is lost.
	if not cast.is_empty() and (not hero.alive() or String(hero.cur.get("k", "")) == "hurt" or (not mid_cast() and hero.idle())):
		if not (st.has("shape") or st.has("part")) or not hero.alive():
			_lose_cast()
	if st.has("empties"):
		readied.erase(st["empties"])
	if st.has("part") and hero.alive():
		_use(st["part"])
		_put_on(String(data(st["part"])["part"]))
	_ram()
	if st.has("shape") and hero.alive():
		_use(st["shape"])
		if not testing:
			used.erase(st["shape"])
			exile.append(st["shape"])  # (not to be drawn again while he's shifted)
		if data(st["shape"]).get("form", "") == "drake":
			_drake()
		else:
			_become()
	elif is_drake():
		drake_left -= 1
		if hero.alive() and (st.has("turn back") or (drake_left <= 0 and hero.idle())):
			drake_left = 0
			_changed_shape()
		elif drake_left <= 0:
			drake_left = 1  # (ends once he's done what he's doing)
	elif not druid.is_empty():
		beetle_left -= 1
		if guard and guard_spec().is_empty():
			guard = false  # its last block's gone
			hero.pose = rest(hero)
		if hero.alive() and (st.has("turn back") or (beetle_left <= 0 and hero.idle())):
			_turn_back()
	if druid.is_empty() and hero.idle() and hero.pose["bow_swung"]["vis"]:
		hero.pose = rest(hero)  # (swung: back in his left hand)
	# The shield's stopped its last hit: it breaks.
	if not shield.is_empty() and blocks_left <= 0:
		used.append(shield)
		shield = {}
		gear["left"] = Acts.CARD_RULES["hands"]["left"].duplicate()
		if guard_spec().is_empty():
			guard = false
		_sparks(hero.pos + Vector2.from_angle(hero.ang) * 6.0, 14, Color("#8a6540"))
		hero.pose = rest(hero) if hero.idle() else pose_for(hero, current(hero), hero.cur)
	# Its last swing done (or stopped): his own weapon back.
	if not weapon.is_empty() and swings <= 0 and not String(hero.cur.get("k", "")).begins_with("right:"):
		used.append(weapon)
		weapon = {}
		_hold_item(Acts.CARD_RULES["hands"]["right"][0])
		if guard_spec().is_empty():
			guard = false
		if hero.idle():
			hero.pose = rest(hero)
	# A chest he's walked up to (not in the middle of something).
	if result == "" and offer.is_empty() and (hero.idle() or String(hero.cur.get("k", "")) == "move"):
		for c in chests:
			if not c["open"] and hero.pos.distance_to(c["at"]) <= _radius(hero) + float(Acts.CHEST["r"]):
				_open(c)
				break
	if map.has("boss"):
		_rooms()
		_pace()
	_again()
	if endless_stamina:
		stamina = stamina_max


## The run's rooms: one whose enemies are all dead gives its reward; the
## boss dead, his (the fight is never won, then or after: the floor goes on
## to the next once his rewards are taken).
func _rooms() -> void:
	if result == "lose":
		return
	if result == "win":
		result = ""
	var dead := func(i: int) -> bool:
		var mine := range(foes.size()).filter(func(j): return homes[j] == i)
		return not mine.is_empty() and not mine.any(func(j): return foes[j].alive())
	for i in Array(map["areas"]).size():
		if cleared.has(i) or i == int(map["boss"]) or not dead.call(i):
			continue
		cleared[i] = true
		_heal_room()
		if i == int(map.get("elite", -1)):
			_say(Acts.SLAIN["elite"])
			var r := _relic_offer(Acts.RUN["elite relic"], 1)
			if not r.is_empty():
				r[0]["must"] = true
				_offer_now(r)
		_offer_now(_card_offer(Acts.RUN["room"]))
	var boss_dead := not knight.alive() if knight != null else foes.all(func(f): return not f.alive())
	if not boss_down and boss_dead:
		boss_down = true
		_say(Acts.SLAIN["boss"])
		_heal_room()
		# A FRUIT, one more choice (shown above the relics).
		_offer_now(_relic_offer(Acts.RUN["boss relic"], int(Acts.RUN["pick"])) + [{"n": -1, "k": "fruit", "fruit": true}])
		_offer_now(_card_offer(Acts.RUN["boss cards"]))


## Whether p is in a room that's cleared, or a passage with only those at
## its ends.
func clear_at(p: Vector2) -> bool:
	var done := func(i: int) -> bool: return boss_down if i == int(map["boss"]) else cleared.has(i)
	var rooms: Array = map["areas"]
	for i in rooms.size():
		if Rect2(rooms[i]).has_point(p):
			return done.call(i)
	for h in map["halls"]:
		if Rect2(h).has_point(p):
			return range(rooms.size()).all(func(i): return not Rect2(rooms[i]).grow(1).intersects(h) or done.call(i))
	return false


## Where it's cleared he runs, till he's told to walk; on the way into a
## room that isn't (from the start of its passage, a few steps before the
## door) he's walking again.
func _pace() -> void:
	if not hero.alive():
		return
	var was := run
	if not clear_at(hero.pos):
		if easy:
			run = false
		easy = false
	elif hero.crouch or guard or mid_cast():
		easy = false  # (once he's done with that, he runs again)
	elif not easy and free_run():
		easy = true
		run = true
	# The rest of a walk he's on goes at the new pace.
	if run != was and String(hero.cur.get("k", "")) == "move":
		hero.cur = shape("move", hero.cur["steps"][-1]["to"])


## BLOOM: health back for a room cleared.
func _heal_room() -> void:
	var h := int(boon("heal", 0))
	if h > 0 and hero.alive():
		hero.hp = mini(hero.hp + h, hero.max_hp)
		_number(hero.pos + Vector2(0, -10), "+%d" % h, Pal.INK)


func _blocked(at: Vector2) -> void:
	super(at)
	if _plate_hit:
		return  # (PLATING's: no shield or bark used)
	if bark:
		bark = false  # (before the shield's)
		bark_step = step_n
		wiggle["guard"] = 0.4
		if half_shield():
			cast["stopped"] = true
		return
	if bark_step == step_n:
		return  # (the same hit)
	if half_shield():
		cast["stopped"] = true  # (not one of its hits)
		return
	if not druid.is_empty():
		blocks_left -= 1
	elif not shield.is_empty() and guard_spec().get("hand", "") == "left":
		blocks_left -= 1


## dt seconds of time moving: what's readied, and the flame in his hand,
## runs out (not one being shot or thrown).
func tick(dt: float) -> void:
	if not flame.is_empty() and not String(hero.cur.get("k", "")).begins_with("flame:"):
		flame["t"] = float(flame["t"]) - dt
		if flame["t"] <= 0.0:
			_spend_flame()
	for c in readied.duplicate():
		if String(hero.cur.get("k", "")) == hand_key(c):
			continue
		c["t"] = float(c["t"]) - dt
		if c["t"] <= 0.0:
			readied.erase(c)


func _shoot(k: String, unload: String, u: Unit = null) -> void:
	super(k, unload, u)
	var s: Dictionary = shots.pop_back()
	if s["by"] == hero and hero.cur.get("drawn", false):
		s["power"] = power()
		swings -= 1
		s["coat"] = coat  # (what's on it goes with the arrow)
		coat = ""
		s["light"] = true
		s["fill"] = fill_of()
	if s["by"] == hero and Acts.SHOTS[k].get("flame", false):
		_spend_flame()
	if Acts.SHOTS[k].has("wedge"):
		shots.pop_back()
		_breathe(k, s["by"])
		return
	if s["by"] == hero and Acts.SHOTS[k].get("thrown", false):
		s["coat"] = coat
		coat = ""
		s["light"] = hero.cur["k"] == "right:light"
		hero.cur["threw"] = true
		swings = 0
		hero.pose = pose_for(hero, current(hero), hero.cur)
	var offs := fan(k)
	var sp := boon("split", 0.0)
	if s["by"] == hero and sp > 0.0:
		var two := []  # (SPLIT SEED)
		for off in offs:
			two.append_array([off - deg_to_rad(sp) / 2.0, off + deg_to_rad(sp) / 2.0])
		offs = two
	for off in offs:
		var one := s.duplicate()
		one["ang"] = float(s["ang"]) + off
		one["p"] = shot_from(s["by"], one["ang"])
		one["from"] = one["p"]
		shots.append(one)


## SHIFT DRAKE's breath k from u's mouth: a wedge of it ahead, everyone in
## it (and not behind a wall from the mouth) hurt and set burning at once,
## and what's growing in it set alight (fire).
func _breathe(k: String, u: Unit) -> void:
	var sp: Dictionary = Acts.SHOTS[k]
	var b := {"k": k, "at": shot_from(u, u.ang), "ang": u.ang, "step": step_n, "by": u}
	breaths.append(b)
	var was := _not_blade
	var fl := flying
	_not_blade = true
	flying = {"k": k}
	for v in units:
		if v.side == u.side or not v.alive():
			continue
		var p := in_wedge(b, v)
		if p == Vector2.INF:
			continue
		if guarding(v).get("arrows", false) and blocks(v, p):
			_blocked(p)
			continue
		_hurt(v, u, int(sp["dmg"]))
		if v.alive():
			v.burns[sp["burn"]] = int(Acts.BURNS[sp["burn"]]["steps"])
	_not_blade = was
	flying = fl
	if sp["burn"] == "fire":
		for a in areas:
			if in_wedge(b, null, a["at"], radius(a)) != Vector2.INF:
				ignite(a)


## Where breath b reaches v (or the round of r px at p): the nearest of it
## inside the wedge, nothing in the way from the mouth; INF: it doesn't.
func in_wedge(b: Dictionary, v: Unit, p := Vector2.ZERO, r := 0.0) -> Vector2:
	var sp: Dictionary = Acts.SHOTS[b["k"]]
	var half := deg_to_rad(float(sp["wedge"])) / 2.0
	var at: Vector2 = b["at"]
	var rounds: Array = [[p, r]] if v == null else v.body()
	for c in rounds:
		var to: Vector2 = c[0] - at
		var d := to.length()
		var off := absf(angle_difference(float(b["ang"]), to.angle()))
		# (the near edge of the round, and how far round it reaches sideways)
		var near := maxf(d - float(c[1]), 0.0)
		var side := asin(clampf(float(c[1]) / maxf(d, 0.01), 0.0, 1.0))
		if near > float(sp["range"]) or off > half + side:
			continue
		var q: Vector2 = at + to.normalized() * near if d > 0.01 else at
		if _walled(at, q, float(b["ang"]), b["by"]):
			continue
		return q
	return Vector2.INF


## Whether a wall, a pillar or a closed door (or a low wall someone low is
## just behind) is between a and q.
func _walled(a: Vector2, q: Vector2, ang: float, by: Unit) -> bool:
	for i in range(1, 9):
		var x := a.lerp(q, i / 8.0)
		if not open_at(x) or covered(x, ang, by):
			return true
	return false


## The angles shot k goes off at, round where it's aimed (a fan of darts).
static func fan(k: String) -> Array:
	var sp: Dictionary = Acts.SHOTS[k]
	var n := int(sp.get("fan", 1))
	return range(n).map(func(i): return deg_to_rad(float(sp.get("spread", 0.0))) * (i - (n - 1) / 2.0))


func _fly() -> void:
	_not_blade = true
	super()
	_not_blade = false
	for s in shots + gone:
		if Acts.SHOTS[s["k"]].get("burn", s.get("coat", "")) == "fire":
			for a in areas:
				var near := Geometry2D.get_closest_point_to_segment(a["at"], s["from"], s["p"])
				if near.distance_to(a["at"]) <= radius(a):
					ignite(a)


func damage_type(by: Unit) -> String:
	if by == hero and not _not_blade:
		return String(item("right").get("type", ""))
	return super(by)


func _hurt(v: Unit, by: Unit, d: int) -> void:
	if v == hero and by != hero and moss:
		moss = false
		d = roundi(d * boon("first hit", 1.0))  # SOFT MOSS
	super(v, by, d)
	if by == hero and v != hero and not v.touched:
		v.touched = true
		if boon("first fill", 0) > 0:
			_fill(int(boon("first fill", 0)))  # GREEN SHOOT
	if v == hero and by != hero and hero.alive():
		for i in int(boon("hurt draws", 0)):
			draw_card()  # REACTIVE SHELL
	var ens := String(Acts.SHOTS.get(String(flying.get("k", "")), {}).get("ensnare", ""))
	if ens != "" and v.alive():
		# (vines round the one it hit, holding it)
		areas.append({"k": ens, "at": v.pos, "left": int(Acts.AREAS[ens]["steps"]), "fire": false, "r": area_r(ens), "only": v})
	if by == hero and flying.has("coat"):
		# The weapon he threw: the same as a hit with it in his hand.
		if flying["coat"] != "":
			v.burns[flying["coat"]] = int(Acts.BURNS[flying["coat"]]["steps"])
		if flying.get("light", false):
			_light_hit(int(flying.get("fill", 0)))  # (thrown: only REDRAW's)
		if Acts.SHOTS.get(String(flying.get("k", "")), {}).get("thrown", false):
			_sap(v)  # (a throw: the saps too)
		return
	if by != hero or _not_blade:
		return
	_sap(v)
	if coat != "":
		v.burns[coat] = int(Acts.BURNS[coat]["steps"])
		coat = ""
	if String(hero.cur.get("k", "")) in ["right:light", "right:backstab"] and not hero.cur.has("drew"):
		hero.cur["drew"] = true  # (once a swing)
		_light_hit(fill_of())


## BURNING SAP and STICKY SAP: v, hit by his blade, set alight / its next
## wind-up twice as long, if they're ready.
func _sap(v: Unit) -> void:
	if not v.alive():
		return
	for f in ["sap fire", "sap stick"]:
		var wait := int(boon(f, 0))
		if wait <= 0 or step_n < int(sap_at.get(f, 0)):
			continue
		sap_at[f] = step_n + wait
		if f == "sap fire":
			v.burns["fire"] = int(Acts.BURNS["fire"]["steps"])
		else:
			v.sticky = true


## ROLLING THORN: every enemy he's rolled through, once a roll, hit as his
## LIGHT would (a bow: its shot's damage, undrawn, using no shot).
func _roll_hits() -> void:
	if not rolls_through():
		return
	var light: Dictionary = item("right").get("does", {}).get("light", {})
	var dmg := int(light.get("dmg", Acts.SHOTS.get(String(light.get("shot", "")), {}).get("dmg", 0)))
	if dmg <= 0:
		return
	var done: Array = hero.cur.get("thorned", [])
	for v in foes:
		if v.alive() and not v in done and hero.pos.distance_to(v.pos) < _radius(hero) + _radius(v):
			done.append(v)
			_hurt(v, hero, roundi(dmg * hit_times(v)))  # (the saps too)
			_light_hit(fill_of())
	hero.cur["thorned"] = done


## A shot that hit no one: VINE SHOT's vines where it ended, for the
## nearest enemy in them (or the first to come in).
func _landed(s: Dictionary) -> void:
	var ens := String(Acts.SHOTS[s["k"]].get("ensnare", ""))
	if ens != "" and s["by"] == hero:
		areas.append({"k": ens, "at": s["p"], "left": int(Acts.AREAS[ens]["steps"]), "fire": false, "r": area_r(ens), "only": null})


# ---------------------------------------------------------------- areas

static func radius(a: Dictionary) -> float:
	return float(a.get("r", Acts.AREAS[a["k"]]["r"]))


## How big an area k he grows now is (px round).
func area_r(k: String) -> float:
	return float(Acts.AREAS[k]["r"]) * boon("wider", 1.0)


## BRIAR GRIP: his melee hits harder.
func hit_times(v: Unit) -> float:
	return super(v) * boon("hits", 1.0)


## Whether u's middle is in area a.
func inside(a: Dictionary, u: Unit) -> bool:
	return u.alive() and u.pos.distance_to(a["at"]) <= radius(a) and not (u == hero and airborne())


## Whether roots hold enemy u where it is (vines: only the one they've got).
func is_held(u: Unit) -> bool:
	return u.side == "enemy" and areas.any(func(a): return Acts.AREAS[a["k"]].get("holds", false) and inside(a, u) \
		and (not a.has("only") or a["only"] == u))


## (Held by roots: no moving. In the air, a WINGS jump: straight there, over
## bodies and low walls.)
func _walk(u: Unit, to: Vector2) -> void:
	if u == hero and airborne():
		u.pos = to
	elif not is_held(u):
		super(u, to)


func lunge(u: Unit, st: Dictionary) -> float:
	return 0.0 if is_held(u) else super(u, st)


## Area a catches fire (one with a blast goes off).
func ignite(a: Dictionary) -> void:
	if a["fire"]:
		return
	a["fire"] = true
	a["left"] = Acts.AREA_FIRE
	var blast := int(Acts.AREAS[a["k"]].get("blast", 0))
	if blast <= 0:
		return
	a["left"] = 1
	for u in units:
		if u != hero and inside(a, u):
			u.burns.erase("poison")  # (it goes up with the rest of the cloud)
	_explode(a["at"], radius(a), blast)


## A blast r px round `at`: hurts everyone in it, lights what's growing
## there, sets off anyone poisoned, and is heard a long way off.
func _explode(at: Vector2, r: float, dmg: int) -> void:
	var b := {"at": at, "r": r, "step": step_n}
	_flash(b)
	blasts.append(b)
	var was := _not_blade
	var fl := flying
	_not_blade = true
	flying = {}
	for u in units:
		if u.alive() and u.pos.distance_to(at) <= r:
			_hurt(u, hero, dmg)
			if u != hero and u.alive() and u.burns.has("poison"):
				u.burns["fire"] = int(Acts.BURNS["fire"]["steps"])
	_not_blade = was
	flying = fl
	for a in areas:
		if at.distance_to(a["at"]) < r + radius(a):
			ignite(a)
	for f in foes:
		if f.alive() and not f.aware:
			_hear(f, Acts.BLAST_NOISE, at)
	for i in 16:
		_sparks(at + Vector2.from_angle(rng.randf() * TAU) * r * 0.5 * sqrt(rng.randf()), 2, FireArt.YELLOW if i % 2 == 0 else FireArt.ORANGE)
	shake_amt = maxf(shake_amt, 5.0)


## Every square blast b can light (`cells`) and how far off each is (`far`):
## worked out once, as it's big.
func _flash(b: Dictionary) -> void:
	var dim: float = b["r"] * Acts.BLAST_LIGHT["dim"]
	var at: Vector2 = b["at"]
	var got := PackedByteArray()
	got.resize(fog_size.x * fog_size.y)
	_shine(got, at, {"lit": dim, "dim": dim})
	var cells := PackedInt32Array()
	var far := PackedFloat32Array()
	var p0 := square(at - Vector2(dim, dim))
	var p1 := square(at + Vector2(dim, dim))
	for y in range(p0.y, p1.y + 1):
		for x in range(p0.x, p1.x + 1):
			var i := y * fog_size.x + x
			if got[i] > 0:
				cells.append(i)
				far.append((area.position + (Vector2(x, y) + Vector2(0.5, 0.5)) * Acts.FOG).distance_to(at))
	b["cells"] = cells
	b["far"] = far


## Enemies that are poisoned and alight go up, and so on through whoever
## that catches.
func _combust() -> void:
	var more := true
	while more:
		more = false
		for f in foes:
			if f.alive() and f.burns.has("poison") and f.burns.has("fire"):
				f.burns.erase("poison")
				_explode(f.pos, float(Acts.COMBUST["r"]), int(Acts.COMBUST["dmg"]))
				more = true


## The open flames on the ground and the walls (campfires, torches, ones
## dropped that still burn): {at, r}.
## SHRUB FIRE: and a burning area over it, the flame in his hand in it, a
## fire breath reaching it, a torch or campfire touching it.
func _heated(r: Rect2) -> bool:
	if super(r):
		return true
	for a in areas:
		if a["fire"] and r.grow(radius(a)).has_point(a["at"]):
			return true
	if flame.get("k", "") == "fire" and in_shrub(r, hero.pos):
		return true
	for b in breaths:
		if Acts.SHOTS[b["k"]].get("burn", "") == "fire" and in_wedge(b, null, r.get_center(), minf(r.size.x, r.size.y) / 2.0) != Vector2.INF:
			return true
	for f in flames():
		if r.grow(float(f["r"])).has_point(f["at"]):
			return true
	return false


func flames() -> Array:
	var out := []
	for l in lights + dropped.filter(func(x): return burning(x) > 0.0):
		var t: Dictionary = Acts.LIGHTS[lamp(l)]
		if t.has("flame"):
			out.append({"at": l["at"], "r": float(t["flame"])})
	return out


## Whether u's carrying an open flame (a torch, not a lantern; him, the
## flame in his hand): poison catches from it.
func torch_in(u: Unit) -> bool:
	if u == hero:
		return not flame.is_empty() and data(flame)["coat"] == "fire"
	return u.side == "enemy" and u.alive() and Acts.LIGHTS[u.light].has("flame")


## A step of every area, before the burns do their damage.
func _burn() -> void:
	for a in areas:
		if a.has("only") and a["only"] == null:
			# (vines with no one yet: the nearest enemy in them)
			var near: Unit = null
			for f in foes:
				if inside(a, f) and (near == null or f.pos.distance_to(a["at"]) < near.pos.distance_to(a["at"])):
					near = f
			a["only"] = near
	var open := flames() if not areas.is_empty() or foes.any(func(f): return f.burns.has("poison")) else []
	for a in areas:
		# (a torch held: too high for roots and thorns, it lights only a poison cloud)
		if units.any(func(u): return inside(a, u) and u.burns.has("fire")) \
				or open.any(func(l): return Vector2(a["at"]).distance_to(l["at"]) < radius(a) + float(l["r"])) \
				or (Acts.AREAS[a["k"]].get("burn", "") == "poison" and units.any(func(u): return torch_in(u) and inside(a, u))):
			ignite(a)
	var lit := areas.filter(func(a): return a["fire"])
	while not lit.is_empty():
		var a: Dictionary = lit.pop_back()
		for b in areas:
			if not b["fire"] and Vector2(a["at"]).distance_to(b["at"]) < radius(a) + radius(b):
				ignite(b)
				lit.append(b)
	for a in areas:
		var t: Dictionary = Acts.AREAS[a["k"]]
		for u in units:
			if not inside(a, u):
				continue
			if a["fire"]:
				u.burns["fire"] = int(Acts.BURNS["fire"]["steps"])
				if u != hero:
					_alarm(u)
			elif u != hero:
				if t.has("burn"):
					u.burns[t["burn"]] = int(Acts.BURNS[t["burn"]]["steps"])
				if t.has("dmg") and u.pos.distance_to(u.was.get("pos", u.pos)) > 0.5:
					u.hp -= int(t["dmg"])
					_number(u.pos + Vector2(0, -12), str(int(t["dmg"])), Color(t["col"]))
					_alarm(u)
		a["left"] = int(a["left"]) - 1
	for f in foes:
		if f.alive() and f.burns.has("poison") and (torch_in(f) \
				or open.any(func(l): return f.pos.distance_to(l["at"]) < _radius(f) + float(l["r"]) + 1.0)):
			f.burns["fire"] = int(Acts.BURNS["fire"]["steps"])
	_combust()
	areas = areas.filter(func(a): return int(a["left"]) > 0)
	_shed()
	if hero.burns.has("fire") and not shield.is_empty() and flame.is_empty():
		shield_burnt += 1
		if shield_burnt >= Acts.SHIELD_BURN:
			shield_burnt = 0
			blocks_left -= 1
			wiggle["guard"] = 0.4
	super()


func reach_more(u: Unit) -> float:
	return float(Acts.COAT["reach"]) if u == hero and hero.cur.get("flare", "") != "" else 0.0


## What a strike with something put on it has on it, while it strikes (the
## step shown and the one after): "" if none.
func flaring() -> String:
	var fl := String(hero.cur.get("flare", ""))
	var b := int(hero.cur.get("b", 0))
	var steps: Array = hero.cur.get("steps", [])
	if fl == "" or b < 1 or b - 1 >= steps.size():
		return ""
	# (the step being shown is the one before `b`)
	if steps[b - 1].get("ph", "") == "act" or (steps[b - 1].get("ph", "") == "rec" and b >= 2 and steps[b - 2].get("ph", "") == "act"):
		return fl
	return ""


## What's burning lights up round it: ground, blasts, fire in his hand, a
## fire strike as it strikes, a fire breath (not poison).
func _light() -> void:
	super()
	if not flame.is_empty() and data(flame)["coat"] == "fire":
		_shine(light, hero.pos, Acts.LIGHTS["flame"])
	if flaring() == "fire":
		_shine(light, hero.pos, Acts.LIGHTS["flame"])
	for b in breaths:
		if Acts.SHOTS[b["k"]]["burn"] == "fire":
			# (out along the wedge, dying down with it)
			var s := 1.0 - float(step_n - int(b["step"])) / BREATH_STEPS
			var l: Dictionary = Acts.LIGHTS["breath"]
			_shine(light, b["at"] + Vector2.from_angle(float(b["ang"])) * float(Acts.SHOTS[b["k"]]["range"]) * 0.5,
				{"lit": float(l["lit"]) * s, "dim": float(l["dim"]) * s})
	for b in blasts:
		var full := int(Acts.BLAST_LIGHT["full"])
		var s := clampf(float(Acts.BLAST_STEPS - step_n + int(b["step"])) / (Acts.BLAST_STEPS - full), 0.0, 1.0)
		var lit: float = b["r"] * Acts.BLAST_LIGHT["lit"] * s
		var dim: float = b["r"] * Acts.BLAST_LIGHT["dim"] * s
		var cells: PackedInt32Array = b["cells"]
		var far: PackedFloat32Array = b["far"]
		for j in cells.size():
			if far[j] <= lit:
				light[cells[j]] = 2
			elif far[j] <= dim:
				light[cells[j]] = maxi(light[cells[j]], 1)
	for a in areas:
		if a["fire"]:
			_shine(light, a["at"], Acts.LIGHTS["campfire"])
