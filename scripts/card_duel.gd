class_name CardDuel
extends Duel
## The duel with cards (Acts.CARDS, Acts.DECK, Acts.CARD_RULES). Moving,
## ROLL, LIGHT, GUARD, FLASK, LOCK, CROUCH and WAIT are always there; the
## rest is cards. A LIGHT that hits draws one; used cards are shuffled back
## in when the deck runs out.
##
## Tools on top of Duel's: "card:N" (the card in hand whose n is N) and
## "ready:0" / "ready:1" (shoot what's readied in that slot).

var deck: Array = []  # {n, k (Acts.CARDS)}: drawn from the back
var in_hand: Array = []
var used: Array = []
var readied: Array = []  # a slot each: its card ({} = empty)
var weapon := {}  # the weapon card he's holding ({} = his own weapon)
var swings := 0  # swings it has left
var coat := ""  # the Acts.BURNS entry his next melee hit puts on

var _flying := false  # the shots are hitting now, not the blades


func _init(seed_ := 0, cards: Array = Acts.DECK) -> void:
	super(seed_, Acts.CARD_RULES["hands"])
	for i in cards.size():
		deck.append({"n": i, "k": cards[i]})
	_shuffle(deck)
	for i in int(Acts.CARD_RULES["readied"]):
		readied.append({})
	for i in int(Acts.CARD_RULES["deal"]):
		draw_card()


func _shuffle(a: Array) -> void:
	for i in range(a.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t = a[i]
		a[i] = a[j]
		a[j] = t


## Takes the next card into his hand (full, or none left anywhere: nothing).
func draw_card() -> void:
	if in_hand.size() >= int(Acts.CARD_RULES["most"]):
		return
	if deck.is_empty():
		deck = used
		used = []
		_shuffle(deck)
	if not deck.is_empty():
		in_hand.append(deck.pop_back())


static func data(card: Dictionary) -> Dictionary:
	return Acts.CARDS[card["k"]]


## The card tool k plays or shoots ({} = none).
func card_of(k: String) -> Dictionary:
	if k.begins_with("card:"):
		for c in in_hand:
			if int(c["n"]) == int(k.trim_prefix("card:")):
				return c
	elif k.begins_with("ready:"):
		return readied[int(k.trim_prefix("ready:"))]
	return {}


## Whether tool k is a card you aim (the others just happen).
func aimed_card(k: String) -> bool:
	var c := card_of(k)
	return not c.is_empty() and (k.begins_with("ready:") or data(c)["kind"] == "attack")


func spec(k: String) -> Dictionary:
	var c := card_of(k)
	if c.is_empty():
		return super(k)
	var t := data(c)
	if k.begins_with("ready:"):
		var s: Dictionary = Acts.ITEMS[t["item"]]["does"][t["does"]].duplicate()
		s["wind"] = int(Acts.CARD_RULES["wind"])
		s["st"] = 0  # (paid for when it was readied)
		s.erase("casts")
		s.erase("loaded")
		return s
	return super("right:heavy") if t["kind"] == "attack" else t


## Steps tool k takes (a card's number).
func steps_of(k: String) -> int:
	var t := data(card_of(k))
	match t["kind"]:
		"attack":
			var s := spec(k)
			return int(s["wind"]) + int(s["swing"]) + int(s["rec"])
		"ready":
			return int(t["steps"])
		"weapon":
			return 1
	return 0


func shape(k: String, at: Vector2) -> Dictionary:
	var c := card_of(k)
	if c.is_empty():
		return super(k, at)
	var t := data(c)
	if k.begins_with("ready:"):
		return _shot(k, t, at)
	match t["kind"]:
		"attack":
			return super("right:heavy", at)
		"ready":
			return _readying(k, c, t)
		"weapon":
			var a := _act(k, [{"ph": "change", "change": ["right", k]}])
			a["label"] = t["name"]
			return a
	return {}


## Winding up a "ready" card: at the last step it's in a slot.
func _readying(k: String, c: Dictionary, t: Dictionary) -> Dictionary:
	var mirror: bool = int(Acts.ITEMS[t["item"]]["hands"]) == 1
	var steps := []
	for i in range(1, int(t["steps"]) + 1):
		steps.append({"ph": "reload", "clip": t["clip"], "frame": i, "mirror": mirror})
	var last: Dictionary = steps[steps.size() - 1]
	last["ready"] = c
	if t["item"] == "crossbow":
		last["reload"] = "left0"
	var a := _act(k, steps)
	a["label"] = t["name"]
	a["as"] = t["item"]
	_parts(a, t)
	return a


## Shooting a readied one: the end of its wind-up, then the shot.
func _shot(k: String, t: Dictionary, at: Vector2) -> Dictionary:
	if target != null:
		at = target.pos
	var s: Dictionary = Acts.ITEMS[t["item"]]["does"][t["does"]]
	var steps := attack_steps(s).slice(int(s["wind"]) - int(Acts.CARD_RULES["wind"]))
	for st in steps:
		st.erase("track")
		st["mirror"] = int(Acts.ITEMS[t["item"]]["hands"]) == 1
		if st.has("shoot"):
			st["empties"] = int(k.trim_prefix("ready:"))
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
	return super(k) if card_of(k).is_empty() else int(spec(k).get("st", 0))


func plan(k: String, at: Vector2) -> bool:
	var c := card_of(k)
	if c.is_empty():
		if k.begins_with("card:") or k.begins_with("ready:"):
			return false
		var ok := super(k, at)
		if ok and k == "right:light":
			_swung()
		return ok
	if not hero.idle() or result != "":
		return false
	if cost(k) > stamina:
		wiggle["stamina"] = 0.4
		return false
	var t := data(c)
	if not k.begins_with("ready:"):
		match t["kind"]:
			"attack":
				if not super("right:heavy", at):
					return false
				_swung()
				_use(c)
				return true
			"instant":
				stamina -= cost(k)
				coat = t["coat"]
				_use(c)
				return true
			"ready":
				if _free_slot() < 0:
					wiggle["readied"] = 0.4
					return false
	stamina -= cost(k)
	guard = false
	hero.crouch = false
	hero.cur = shape(k, at)
	if t.get("item", "") == "crossbow":
		loaded["left0"] = k.begins_with("ready:")  # (how it's drawn)
	return true


## The first empty READY slot (-1 = full).
func _free_slot() -> int:
	for i in readied.size():
		if readied[i].is_empty():
			return i
	return -1


## Card c goes from his hand to the used ones.
func _use(c: Dictionary) -> void:
	in_hand.erase(c)
	used.append(c)


## A swing of the weapon card's.
func _swung() -> void:
	if not weapon.is_empty():
		swings -= 1


## He holds item th in his right hand (both, if it's the claymore).
func _hold_item(th: String) -> void:
	gear["right"] = [th, th]
	grip = "right" if th == "claymore" else ""


func _change(h: String, what: String) -> void:
	var c := card_of(what)
	if c.is_empty():
		super(h, what)
		return
	if not weapon.is_empty():
		used.append(weapon)
	in_hand.erase(c)
	weapon = c  # (it's used once its swings are)
	swings = int(data(c)["swings"])
	_hold_item(data(c)["item"])


func step() -> void:
	if result != "":
		return
	var st := current(hero)
	super()
	if st.has("ready"):
		in_hand.erase(st["ready"])
		readied[_free_slot()] = st["ready"]
	if st.has("empties"):
		used.append(readied[int(st["empties"])])
		readied[int(st["empties"])] = {}
	# Its last swing done (or stopped): his own weapon back.
	if not weapon.is_empty() and swings <= 0 and not String(hero.cur.get("k", "")).begins_with("right:"):
		used.append(weapon)
		weapon = {}
		_hold_item(Acts.CARD_RULES["hands"]["right"][0])
		if guard_spec().is_empty():
			guard = false
		if hero.idle():
			hero.pose = rest(hero)


func _fly() -> void:
	_flying = true
	super()
	_flying = false


func _hurt(v: Unit, by: Unit, d: int) -> void:
	super(v, by, d)
	if by != hero or _flying:
		return
	if coat != "":
		v.burns[coat] = int(Acts.BURNS[coat]["steps"])
		coat = ""
	if String(hero.cur.get("k", "")) == "right:light" and not hero.cur.has("drew"):
		hero.cur["drew"] = true  # (once a swing)
		for i in int(Acts.CARD_RULES["draw"]):
			draw_card()
