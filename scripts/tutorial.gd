class_name Tutorial
extends RefCounted
## TUTORIAL: a room with a training dummy, and one thing to do at a time,
## said over the top of the view (STEPS). Each is done once he's done it
## (or NEXT, on the ones that only show something; SKIP on the rest). A step with a card
## puts it in his hand, and back again if it's used before it's done.
## The dummy's health comes back, and his never runs out.

const ROOM := {"area": Rect2(12, 12, 300, 158), "start": Vector2(90, 92), "sun": "noon",
	"foes": [{"k": "dummy", "at": Vector2(190, 92), "a": PI, "light": "none"}]}
const DECK := ["heavy", "heavy", "heavy", "heavy", "heavy", "heavy"]

## k, what's said (PC / phone where they differ), card (put in his hand).
const STEPS := [
	{"k": "walk", "pc": "CLICK AND HOLD ON THE GROUND TO WALK TOWARD IT", "phone": "HOLD A FINGER ON THE GROUND TO WALK TOWARD IT"},
	{"k": "ways", "pc": "DIFFERENT WAYS THAT YOU CAN CONTROL PLAYER MOVEMENT. TRY THEM ALL TO FIND YOUR PREFERENCE (ALSO IN SETTINGS)", "phone": "DIFFERENT WAYS THAT YOU CAN CONTROL PLAYER MOVEMENT. TRY THEM ALL TO FIND YOUR PREFERENCE (ALSO IN SETTINGS)"},
	{"k": "run", "pc": "WITH WALK SELECTED, CLICKING WALK AGAIN WILL TOGGLE TO RUN. THEN RUN A BIT", "phone": "WITH WALK SELECTED, TAPPING WALK AGAIN WILL TOGGLE TO RUN. THEN RUN A BIT"},
	{"k": "look", "pc": "DRAG WITH THE RIGHT BUTTON TO LOOK AROUND", "phone": "DRAG A SECOND FINGER TO LOOK AROUND"},
	{"k": "light", "pc": "PICK ATTACK, THEN CLICK THE DUMMY", "phone": "PICK ATTACK, TAP THE DUMMY TO AIM, THEN CONFIRM"},
	{"k": "draw", "pc": "HITS FILL THE BAR UNDER ATTACK. FULL, IT DRAWS A CARD. HIT IT TWICE MORE", "phone": "HITS FILL THE BAR UNDER ATTACK. FULL, IT DRAWS A CARD. HIT IT TWICE MORE"},
	{"k": "roll", "pc": "PICK ROLL, THEN CLICK WHERE TO ROLL. IT DODGES HITS", "phone": "PICK ROLL, THEN TAP WHERE TO ROLL. IT DODGES HITS"},
	{"k": "guard", "card": "shield", "pc": "PLAY THE OAKEN SHIELD CARD, THEN GUARD: HOLD THE SHIELD UP", "phone": "PLAY THE OAKEN SHIELD CARD, THEN TAP GUARD: HOLD THE SHIELD UP"},
	{"k": "wait", "pc": "TIME ONLY MOVES WITH EACH ACTION. HOLD WAIT TO LET IT PASS", "phone": "TIME ONLY MOVES WITH EACH ACTION. HOLD WAIT TO LET IT PASS"},
	{"k": "flask", "pc": "HURT: CLICK FRUIT TWICE TO EAT AND HEAL", "phone": "HURT: TAP FRUIT TWICE TO EAT AND HEAL"},
	{"k": "spells", "pc": "SPELLS: PICK A KIND TO PRACTISE, OR NEXT TO MOVE ON", "phone": "SPELLS: PICK A KIND TO PRACTISE, OR NEXT TO MOVE ON"},
	{"k": "lock", "pc": "LOCK, THEN CLICK THE DUMMY: ATTACKS AIM AT IT", "phone": "TAP LOCK, THEN THE DUMMY: ATTACKS AIM AT IT"},
	{"k": "crouch", "pc": "CROUCH: HELPS SNEAKING BY REDUCING NOISE, AND ALLOWS HIDING BEHIND LOW COVER", "phone": "TAP CROUCH: HELPS SNEAKING BY REDUCING NOISE, AND ALLOWS HIDING BEHIND LOW COVER"},
	{"k": "new hand", "pc": "ENOUGH ATTACKS HAVE HIT: REDRAW SWAPS THE WHOLE HAND", "phone": "ENOUGH ATTACKS HAVE HIT: REDRAW SWAPS THE WHOLE HAND"},
	{"k": "end", "pc": "THAT'S ALL OF IT", "phone": "THAT'S ALL OF IT"},
]
## The steps that only show something: NEXT ends them (the rest: SKIP).
const SHOWN := ["ways", "spells", "end"]
## A line for each way to walk (the "ways" step).
const WAYS := {"hold": "HOLD DOWN TO WALK TOWARD THE SPOT; LET GO TO STOP",
	"to": "TAP A SPOT TO WALK THERE",
	"step": "TAP: ONE STEP TOWARD IT",
	"stick": "HELD DOWN: A THUMBSTICK WHERE YOU PRESSED",
	"auto": "PUSH THE THUMBSTICK FAR TO RUN",
	"pad": "THE THUMBSTICK AT THE BOTTOM: PUSH IT FAR TO RUN (HELD UP TALL)"}
## The "spells" step's checklist: each kind of card, its button, the card
## put in his hand for it, and what's said. Ticked once that card's left
## his hand (played).
const SPELLS := [
	["melee", "MELEE", "heavy", "MELEE: A BIG SWING AT AN ENEMY. TRY IT ON THE DUMMY (E.G. HEAVY)"],
	["area", "AREA", "roots", "AREA SPELLS GROW WHERE YOU AIM. TRY IT ON THE DUMMY (E.G. ENTANGLING ROOTS)"],
	["hand", "ON THE HAND", "fire", "ON THE HAND: SWING IT, OR THROW IT AT ROOTS TO LIGHT THEM (E.G. FIRE)"],
	["ready", "READIED", "heavy bolt", "READIED: GOES INTO THE Z / X SLOTS, TO USE FROM THERE LATER (E.G. HEAVY BOLT)"],
	["weapon", "WEAPON", "saber", "WEAPON: SUMMONS ONE FOR A FEW SWINGS, THEN THROW IT (E.G. BONE SABER)"],
	["shield", "SHIELD", "shield", "SHIELD: RAISES A SHIELD THAT BLOCKS HITS (E.G. OAKEN SHIELD)"],
	["ranged", "RANGED", "vine shot", "RANGED: AIM AT AN ENEMY AND IT FIRES STRAIGHT AWAY (E.G. VINE SHOT, WHICH HOLDS IT IN VINES)"],
	["shape", "SHAPE", "wild shape", "SHAPE: TURN INTO A BEAST WITH ITS OWN CARDS, THEN TURN BACK (E.G. SHIFT BEETLE)"]]

var i := 0  # the step he's on
var from := Vector2.ZERO  # where he was when it started
var hits := 0  # LIGHT hits when it started
var did := {}  # what he's done in this step (action keys seen)
var bites := 0
var steps_at := 0  # the fight's step when it started
var spell := ""  # the kind picked on the "spells" step ("" = none yet)
var practised := {}  # kinds of spell ticked
var given := {}  # (the "spells" step) kind of card -> the number of the one put in his hand
var had_shield := false  # (the guard step: the shield there last frame)


func step_k() -> String:
	return String(STEPS[i]["k"])


func say(touch: bool) -> String:
	return String(STEPS[i]["phone" if touch else "pc"])


## The line under it: the way to walk, or the kind of spell picked.
func more(walk: String) -> String:
	match step_k():
		"ways":
			return String(WAYS.get(walk, ""))
		"spells":
			for sp in SPELLS:
				if sp[0] == spell:
					return String(sp[3])
	return ""


## A kind of spell picked: its card in his hand.
func pick_spell(d: CardDuel, k: String) -> void:
	spell = k
	_card(d)


## The card the step puts in his hand.
func _card_k() -> String:
	if step_k() == "spells":
		for sp in SPELLS:
			if sp[0] == spell:
				return String(sp[2])
		return ""
	return String(STEPS[i].get("card", ""))


## Whether this step's ended with NEXT.
func shown() -> bool:
	return step_k() in SHOWN


## Sets the step up.
func begin(d: CardDuel) -> void:
	from = d.hero.pos
	hits = d.light_hits
	did = {}
	steps_at = d.step_n
	bites = d.bites
	match step_k():
		"flask":
			d.hero.hp = int(d.hero.max_hp * 0.5)
			if d.bites <= 0:
				d.bites = 1
			bites = d.bites
		"guard":
			had_shield = not d.shield.is_empty()
			d.guard = false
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
	if step_k() == "guard" and not had_shield and not d.shield.is_empty():
		d.guard = false  # (the shield came up as it grew: put down, to try GUARD)
	had_shield = not d.shield.is_empty()
	if not d.cast.is_empty() and d.cast.has("card"):
		did["played " + String(d.cast["card"]["k"])] = true  # (cast while walking: not his action)
	if step_k() == "spells" and d.druid.is_empty():
		for sp in SPELLS:
			var n = given.get(sp[2])
			if (n != null and not d.in_hand.any(func(c): return int(c["n"]) == int(n))) or did.has("played " + String(sp[2])) or (sp[0] == "melee" and did.has("right:heavy")):
				practised[sp[0]] = true
				given.erase(sp[2])
	if not d.hero.idle():
		return false
	if _is_done(m):
		next(d)
		return true
	_card(d)
	return false


func next(d: CardDuel) -> void:
	if not d.druid.is_empty():
		d._turn_back()  # (out of the beast's shape for what's next)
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
		"roll":
			return did.has("roll")
		"guard":
			return d.guard and not d.shield.is_empty()
		"wait":
			return d.step_n - steps_at >= 4
		"flask":
			return d.bites < bites
		"lock":
			return d.target != null
		"crouch":
			return d.hero.crouch
		"new hand":
			return d.light_hits == 0
	return false


## The step's card in his hand (back again once it's used, till it's done).
func _card(d: CardDuel) -> void:
	var k := _card_k()
	if k == "" or not d.druid.is_empty():
		return  # (none, or he's the beast: its own cards)
	if d.in_hand.any(func(c): return c["k"] == k) or not d.cast.is_empty():
		return
	if k == "shield" and not d.shield.is_empty():
		return
	if k == "fire" and not d.flame.is_empty():
		return
	if k == "saber" and not d.weapon.is_empty():
		return
	if d.in_hand.size() >= int(Acts.CARD_RULES["most"]):
		var keep: Array = given.values()
		var j := 0
		while j < d.in_hand.size() - 1 and int(d.in_hand[j]["n"]) in keep:
			j += 1
		d.in_hand.remove_at(j)  # (not one put there for another kind, if it can help it)
	if step_k() == "spells":
		given[k] = d.made
	d.in_hand.append({"n": d.made, "k": k})
	d.made += 1


## The kind of card number n (wherever it is now).
func _kind(d: CardDuel, n: int) -> String:
	for c in d.in_hand + d.used + d.deck + d.readied + [d.shield, d.flame, d.weapon, d.cast.get("card", {})]:
		if not c.is_empty() and int(c["n"]) == n:
			return String(c["k"])
	return ""
