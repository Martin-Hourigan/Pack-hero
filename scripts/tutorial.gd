class_name Tutorial
extends RefCounted
## TUTORIAL: a room with a training dummy, and one thing to do at a time,
## said over the top of the view (STEPS). Each is done once he's done it
## (or NEXT, on the ones that only show something). A step with a card
## puts it in his hand, and back again if it's used before it's done.
## The dummy's health comes back, and his never runs out.

const ROOM := {"area": Rect2(12, 12, 300, 158), "start": Vector2(90, 92), "sun": "noon",
	"foes": [{"k": "dummy", "at": Vector2(190, 92), "a": PI, "light": "none"}]}
const DECK := ["heavy", "heavy", "heavy", "heavy", "heavy", "heavy"]

## k, what's said (PC / phone where they differ), card (put in his hand).
const STEPS := [
	{"k": "walk", "pc": "CLICK AND HOLD ON THE GROUND: HE WALKS TOWARD IT", "phone": "HOLD A FINGER ON THE GROUND: HE WALKS TOWARD IT"},
	{"k": "ways", "pc": "WAYS TO WALK (ALSO IN SETTINGS). PICK ONE AND TRY IT", "phone": "WAYS TO WALK (ALSO IN SETTINGS). PICK ONE AND TRY IT"},
	{"k": "run", "pc": "MOVE AGAIN: HE RUNS, USING STAMINA. WALK A BIT", "phone": "TAP MOVE AGAIN: HE RUNS, USING STAMINA. WALK A BIT"},
	{"k": "look", "pc": "DRAG WITH THE RIGHT BUTTON TO LOOK AROUND", "phone": "DRAG A SECOND FINGER TO LOOK AROUND"},
	{"k": "light", "pc": "PICK LIGHT, THEN CLICK THE DUMMY", "phone": "PICK LIGHT, TAP THE DUMMY TO AIM, THEN CONFIRM"},
	{"k": "draw", "pc": "A LIGHT THAT HITS DRAWS A CARD. HIT IT TWICE MORE", "phone": "A LIGHT THAT HITS DRAWS A CARD. HIT IT TWICE MORE"},
	{"k": "heavy", "card": "heavy", "pc": "CLICK THE HEAVY CARD, THEN THE DUMMY", "phone": "TAP THE HEAVY CARD, AIM AT THE DUMMY, CONFIRM"},
	{"k": "roll", "pc": "PICK ROLL, THEN CLICK WHERE TO ROLL. IT DODGES HITS", "phone": "PICK ROLL, THEN TAP WHERE TO ROLL. IT DODGES HITS"},
	{"k": "shield", "card": "shield", "pc": "PLAY THE OAKEN SHIELD CARD", "phone": "PLAY THE OAKEN SHIELD CARD"},
	{"k": "guard", "pc": "GUARD: HOLD THE SHIELD UP", "phone": "TAP GUARD: HOLD THE SHIELD UP"},
	{"k": "wait", "pc": "TIME ONLY MOVES WHEN HE DOES SOMETHING. HOLD WAIT", "phone": "TIME ONLY MOVES WHEN HE DOES SOMETHING. HOLD WAIT"},
	{"k": "flask", "pc": "HE'S HURT: DRINK A FLASK", "phone": "HE'S HURT: DRINK A FLASK"},
	{"k": "roots", "card": "roots", "pc": "GROW ENTANGLING ROOTS UNDER THE DUMMY", "phone": "GROW ENTANGLING ROOTS UNDER THE DUMMY"},
	{"k": "fire", "card": "fire", "pc": "PLAY FIRE, THEN THROW IT AT THE ROOTS", "phone": "PLAY FIRE, THEN THROW IT AT THE ROOTS"},
	{"k": "lock", "pc": "LOCK, THEN CLICK THE DUMMY: ATTACKS AIM AT IT", "phone": "TAP LOCK, THEN THE DUMMY: ATTACKS AIM AT IT"},
	{"k": "crouch", "pc": "CROUCH: QUIETER, HARDER TO SPOT, SLOWER", "phone": "TAP CROUCH: QUIETER, HARDER TO SPOT, SLOWER"},
	{"k": "new hand", "pc": "ENOUGH LIGHTS HAVE HIT: NEW HAND SWAPS YOUR WHOLE HAND", "phone": "ENOUGH LIGHTS HAVE HIT: NEW HAND SWAPS YOUR WHOLE HAND"},
	{"k": "end", "pc": "THAT'S ALL OF IT", "phone": "THAT'S ALL OF IT"},
]
## The steps that only show something: NEXT ends them.
const SHOWN := ["ways", "end"]
## A line for each way to walk (the "ways" step).
const WAYS := {"hold": "HELD DOWN: HE WALKS TOWARD IT UNTIL LET GO",
	"to": "TAP A SPOT: HE WALKS THERE",
	"step": "TAP: ONE STEP TOWARD IT",
	"stick": "HELD DOWN: A THUMBSTICK WHERE YOU PRESSED",
	"auto": "THE THUMBSTICK: PUSHED FAR, HE RUNS"}

var i := 0  # the step he's on
var from := Vector2.ZERO  # where he was when it started
var hits := 0  # LIGHT hits when it started
var did := {}  # what he's done in this step (action keys seen)
var flasks := 0
var steps_at := 0  # the fight's step when it started


func step_k() -> String:
	return String(STEPS[i]["k"])


func say(touch: bool) -> String:
	return String(STEPS[i]["phone" if touch else "pc"])


## Whether this step's ended with NEXT.
func shown() -> bool:
	return step_k() in SHOWN


## Sets the step up.
func begin(d: CardDuel) -> void:
	from = d.hero.pos
	hits = d.light_hits
	did = {}
	steps_at = d.step_n
	flasks = d.flasks
	match step_k():
		"flask":
			d.hero.hp = int(d.hero.max_hp * 0.5)
			if d.flasks <= 0:
				d.flasks = 1
			flasks = d.flasks
		"guard":
			d.guard = false  # (the shield came up as it grew: put down, to try)
		"light":
			while d.in_hand.size() > 2:
				d.deck.append(d.in_hand.pop_back())  # (room in his hand for what's drawn)
		"new hand":
			d.light_hits = int(Acts.CARD_RULES["new hand"])
	_card(d)


## Every frame: the dummy healed, him kept alive, his card there, and on to
## the next step once this one's done. True when it moved on.
func tick(m) -> bool:
	var d: CardDuel = m.duel
	for f in d.foes:
		f.hp = f.max_hp
	d.hero.hp = maxi(d.hero.hp, 1 if step_k() == "flask" else 20)
	var k := String(d.hero.cur.get("k", ""))
	if k != "":
		did[k] = true
		if k.begins_with("card:"):
			did["played " + _kind(d, int(k.trim_prefix("card:")))] = true
	if not d.hero.idle():
		return false
	if _is_done(m):
		next(d)
		return true
	_card(d)
	return false


func next(d: CardDuel) -> void:
	if i < STEPS.size() - 1:
		i += 1
		begin(d)


func _is_done(m) -> bool:
	var d: CardDuel = m.duel
	match step_k():
		"walk":
			return d.hero.pos.distance_to(from) > 30.0
		"run":
			return d.run and d.hero.pos.distance_to(from) > 24.0
		"look":
			return m.pan.length() > 30.0
		"light":
			return d.light_hits > hits
		"draw":
			return d.light_hits >= hits + 2
		"heavy":
			return did.has("right:heavy")  # (the card plays as his HEAVY)
		"roots":
			return d.areas.any(func(a): return a["k"] == "roots")
		"roll":
			return did.has("roll")
		"shield":
			return not d.shield.is_empty()
		"guard":
			return d.guard
		"wait":
			return d.step_n - steps_at >= 4
		"flask":
			return d.flasks < flasks
		"fire":
			return d.areas.any(func(a): return a["fire"])
		"lock":
			return d.target != null
		"crouch":
			return d.hero.crouch
		"new hand":
			return d.light_hits == 0
	return false


## The step's card in his hand (back again once it's used, till it's done).
func _card(d: CardDuel) -> void:
	var k := String(STEPS[i].get("card", ""))
	if k == "":
		return
	if d.in_hand.any(func(c): return c["k"] == k) or not d.cast.is_empty():
		return
	if k == "roots" and d.areas.any(func(a): return a["k"] == "roots"):
		return  # (grown: the next step's for it)
	if k == "shield" and not d.shield.is_empty():
		return
	if k == "fire" and not d.flame.is_empty():
		return
	if d.in_hand.size() >= int(Acts.CARD_RULES["most"]):
		d.in_hand.pop_front()
	d.in_hand.append({"n": d.made, "k": k})
	d.made += 1


## The kind of card number n (wherever it is now).
func _kind(d: CardDuel, n: int) -> String:
	for c in d.in_hand + d.used + d.deck + [d.shield, d.flame, d.weapon]:
		if not c.is_empty() and int(c["n"]) == n:
			return String(c["k"])
	return ""
