extends Node2D
## Through the map to the big knight: as a druid with cards (card_duel.gd,
## the main mode), or as the hero with weapons (duel.gd); and the way to the
## raptor fight kept from Pack-free (scenes/main.tscn).
##
## Title: Space the cards, W the weapons, R the raptor (not on the phone:
## its controls are keys).
## With cards: the buttons are all on the left, his hand of cards and what
## he's readied on the right. Tapping a HEAVY or a readied one makes it the
## tool (then aim it, like the rest), and so does one that grows an area;
## any other card just happens. LIGHT is BACKSTAB while there's one to do.
## Time moving (or held WAIT) runs down what's readied. Keys:
## W MOVE, R ROLL, E LIGHT, T FRUIT (the flask), F GUARD, Q LOCK, C CROUCH, Space WAIT,
## V THROW (the weapon card he's holding), N REDRAW (NEW HAND) (after enough LIGHTs
## that hit), 1-5 the cards (READIED ones after the rest). Holding the bow, LIGHT
## is HEAVY SHOT: held down it stays drawn, and hits harder the longer. Dev flags: --cards (straight in),
## --deal=heavy,bow (his hand), --ready=heavy_bolt (readied),
## --keep=N (s it has left), --grow=roots,thorns (by the first enemy; with
## --lit burning); --room, --foes and --sun as below.
## Walking up to a chest opens it: tap (or 1-3) a card in it, then again
## to take it, or SKIP (S).
## Locked on, attacks aim at the enemy: on the phone the first tap (anywhere
## on the view) shows the strike, the next does it.
## MOVE again (while it's the tool) is RUN, and again WALK. SETTINGS, at the
## bottom left: how MOVE walks (WALKS), the key letters (KEY_SHOWS) and the
## font (FONT_SHOWS),
## kept in user://settings.cfg.
## The rest of this is the weapons mode. The update button checks GitHub for a newer APK.
## Gear (before the knight): two slots a hand down each side (the top one
## held first), between them a list of every item, a line each, under
## headings (Acts.GEAR); drag it (or the mouse wheel) to scroll. Tap a slot
## to pick it, then an item's line to put it there. FIGHT (under the list)
## or Space.
## In the fight: the view (VIEW) is a square in the middle, the camera on
## the hero (as far as the room goes); drag on it (the right mouse button
## on PC) to look around, as far as the hero being at its edge; doing
## anything puts it back. A second finger dragging (or the right button)
## looks around whatever the first is doing (walking with WALK HOLD), and
## the view stays put while it's down. The buttons are in the columns either side: the
## left hand's on the left, the right hand's on the right.
## 1 MOVE, 2 ROLL, 5 FLASK; 3 and 4 open the left and right
## hand's menus (the item's name on the button; the menu lists what it can
## do: LIGHT, HEAVY, BLOCK, ARROW...; spells with their casts left), and
## picking one makes it the tool (RELOAD, SWAP, TWO HANDS, ONE HAND and
## TRANSFORM just do it). An item held in both hands has one wide button.
## The mouse
## aims the tool and left click does it; Space WAIT (a step). The buttons
## along the bottom do the same. The tool stays picked until another is
## Steps play until the hero's action is done
## and you choose again (a walk also stops when the knight starts an attack).
## Esc (or the phone's back) to the title. After the fight, Space or a tap.
## On a phone (or with --touch) a tap aims (the preview shows there) and a
## second tap on the same spot does it (locked on, a shot: one tap);
## LOCK: then tap (click) an enemy to lock on to it (the mouse is a reticle
## meanwhile; LOCK again stops picking); locked on, LOCK lets go.
## holding WAIT (or Space) keeps waiting, a step every HOLD_T.
## Toggles above the bottom right: LOCK (Q), 2H (E), GUARD (F); lit when
## on. BLOCK, TWO HANDS and ONE HAND aren't in the menus: they're these.
## Dev flags (after --): --duel (straight in), --seed=N, --at=x,y (the hero
## there), --knight=sweep / backhand / overhead (he starts it now),
## --foes=soldier,spearman,archer (them in the old arena instead of the
## run), --room=N (start in the map's area N, from 0), --sun=morning (the map
## outside: an Acts.SUNS key),
## --steps=N (play N steps first), --tool=right:light (picked) with
## --mouse=x,y (aimed there), --touch, --blocking (GUARD on), --lock (LOCK on), --menu=right (that hand's menu open), --gear=left,right or
## left,left2,right,right2 (e.g. crossbow,staff; _ for a space; the slots
## not named keep Acts.HANDS'), --gearscreen (open the gear
## screen) with --gearscroll=N (its list scrolled N px), --dohero=right:heavy_bolt (the hero starts it, before --steps).

## The time of day: on a map with a sun, a bar along the bottom of the view
## (TESTING only, with SETTINGS' DAY BAR on: day_bar_on).
## Drag it to set the time (which stops the clock); the button at its left
## runs or stops it. It only runs while the characters' time does. Dev flag: --time=0.3 (stopped there).
var DAY_BAR := Rect2(84, 198, 216, 18)  # (along the bottom of VIEW: _layout)
const DAY_BUTTON := 20.0  # px of it the button takes
var DAY_TRACK := Rect2(110, 206, 158, 2)

const STEP_T := 0.07  # s a step takes on screen
const HOLD_T := 0.3  # s from one step to the next while WAIT is held
const STEER_T := 0.12  # s a step takes on screen while MOVE is held (one after another, no gap)
const TOOLS := [["1", "move"], ["2", "roll"], ["3", "hand:left"], ["4", "hand:right"], ["5", "flask"]]
const KEYS := [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5]
const TOGGLES := [["Q", "lock", "LOCK"], ["C", "crouch", "CROUCH"], ["E", "two", "2H"], ["F", "guard", "GUARD"]]
const TOGGLE_KEYS := [KEY_Q, KEY_C, KEY_E, KEY_F]
const NOT_IN_MENU := ["block", "two hands", "one hand"]  # the toggles do these
const SAME_TAP := 10.0  # px: a second tap this near the aim does it
var VIEW := Rect2(84, 0, 216, 216)  # the world's square on the screen (shorter in PORTRAIT: FineScreen.PIECES)
const LAND_VIEW := Rect2(84, 0, 216, 216)
## ORIENTATION (SETTINGS): "auto" (as the phone's held; on PC the window's
## shape), "landscape", "portrait".
var orient := "auto"
## With cards, FLASK takes two presses: the first readies it (it says
## DRINK?), the second drinks. Any other press puts it back.
var flask_ready := false
const ORIENTS := [["auto", "AUTO"], ["landscape", "LANDSCAPE"], ["portrait", "PORTRAIT"]]
const DRAG := 6.0  # px a press moves before it's a drag (to look around)

## With cards: the always-there tools (key, tool, label) and every
## button's place.
const CARD_TOOLS := [["W", "move", "MOVE"], ["R", "roll", "ROLL"], ["E", "right:light", "ATTACK"], ["T", "flask", "FRUIT"], ["SPC", "wait", "WAIT"]]
const CARD_KEYS := {KEY_W: "move", KEY_R: "roll", KEY_E: "right:light", KEY_T: "flask"}
const CARD_PLACES := {"move": Rect2(4, 24, 76, 18), "roll": Rect2(4, 44, 76, 16), "right:light": Rect2(4, 62, 76, 18),
	"guard": Rect2(4, 82, 76, 16), "flask": Rect2(4, 100, 76, 16), "wait": Rect2(4, 118, 76, 16),
	"lock": Rect2(4, 142, 76, 16), "crouch": Rect2(4, 160, 76, 16),
	"right:throw": Rect2(4, 178, 76, 14), "new hand": Rect2(304, 192, 58, 18)}
## While there's a flame in his left hand, these are where GUARD was.
const FLAME_PLACES := [["F", "flame:throw", "THROW", Rect2(4, 82, 37, 16)], ["G", "flame:blade", "BLADE", Rect2(43, 82, 37, 16)]]
## His cards lie in a stack, each `CARD_STEP` px further down over the one
## before, so its name shows; the front one's at the bottom, all of it seen.
const CARD_AT := Rect2(304, 20, 76, 68)
const CARD_STEP := 16.0
const CARD_CLOSE := 10.0  # px: the least, with the front one picked (and longer)


## Card id's text in lines (as it's shown under it), if it's the picked
## tool; none if not. A READIED card's: shoot it before it's gone.
func card_text(id: String) -> Array:
	if tool != id or not cards:
		return []
	var c := (duel as CardDuel).card_of(id)
	if c.is_empty():
		return []
	var s := "PLAY IT TO SHOOT. GONE WHEN ITS TIME RUNS OUT, OR ON REDRAW" if id.begins_with("ready:") else String(CardDuel.data(c).get("text", ""))
	return DuelHud._wrap(s, CARD_AT.size.x - 10.0)

var duel: Duel
var day_t := float(Acts.DAY["start"])
var day_runs := true
var day_bar_on := true
## SETTINGS' QUICK LOCK: a lock button in the view's bottom right corner,
## the same as LOCK (on by default). PLACEHOLDER.
var quick_lock := true  # TESTING: SETTINGS' DAY BAR
var cards := true  # the mode: with cards, or with weapons
var testing := false  # TESTING: with cards, any one of them picked from a list
var picked := {"druid": "heavy", "beetle": "heavy snap", "drake": "heavy chomp"}  # the ones picked last
var endless := {"health": false, "stamina": false}  # TESTING: SETTINGS' ENDLESS
var tutorial = null  # TUTORIAL (Tutorial): its room, a step at a time (null = not in it)
var test_cards := true  # TESTING: FULL CARD SELECT (any one card, picked from a list; off: the deck as in a run)
var pick_open := false  # that list's open
var pick_sec := ""  # the kind of card open in it
var mode := "title"  # title, class (picking one), test, gear, duel
var klass := "classless"  # the class a run starts as (Acts.CLASSES)
var gear := {"left": Array(Acts.HANDS["left"]).duplicate(), "right": Array(Acts.HANDS["right"]).duplicate()}
var flags := {}
var clock := 0.0
var world := 0.0  # the characters' time, s: what's drawn in the world moves by it
var tool := "move"
var front := -1  # the card (its n) you've brought to the front of the stack
var hover := Vector2.ZERO
var u := 1.0  # how far the step being shown has played out (1 = still)
var view: DuelView
var hud: DuelHud
var cam := Vector2.ZERO  # the world point at VIEW's top left
var pan := Vector2.ZERO  # how far you've dragged the view off the hero
var homing := false  # the hero did something: the view scrolls back to him
var looking := false  # a second finger's down (or the right button): it drags the view, which stays put meanwhile
## How fast it scrolls back (the gap shrinks this much a second, eased).
## PLACEHOLDER.
const HOME_RATE := 5.0
## Aiming a shot, the view leans toward where it's aimed: LEAN of the way
## there (as far as the shot goes), so aimed close it hardly moves.
## PLACEHOLDER.
const LEAN := 0.5
var lean := Vector2.ZERO  # how far it leans now (px)
var pressed_at := Vector2.INF  # a press on the view, until it's let go
var dragged := false  # that press has become a drag
var pressed_t := 0.0  # (clock) when it was pressed
## SETTINGS' HOLD TO CONFIRM (the phone): a press on the view held this
## long, not dragged, with a tool to aim picked, aims it there and does it
## (as CONFIRM). On by default. PLACEHOLDER.
var hold_confirm := true
const HOLD_CONFIRM_T := 0.5
## Done (CONFIRM, a second tap, a hold) while he's busy or between steps:
## the tool and where, done as soon as he can, for WANT_T s at most.
var wanted := {}
const WANT_T := 0.6
var touch := false  # taps: aim, then tap again to do it
var aimed := false  # touch: a spot has been tapped
var held := ""  # the button being held down
var waited_at := 0.0  # clock when a held WAIT last waited
var step_t := STEP_T  # s the step being shown takes on screen
## MOVE's way of walking (SETTINGS): "to" (tap a spot:
## walk there), "hold" (held down: walk straight toward it, a step at a
## time, until let go), "step" (one step toward where you tap), "stick"
## (held down: a thumbstick where you pressed; he walks the way you push
## it, a step at a time, until let go), "auto" (the same, and pushed out
## past STICK_RUN he runs, short of it he walks), "pad" (PORTRAIT: a
## thumbstick that's always there, in the middle of the bottom third of the
## controls, with the controls round it cut away; pushed like AUTO, whatever
## tool's picked; on the view MOVE walks as HOLD. LANDSCAPE: just HOLD).
var walk := "pad"
const WALKS := [["to", "WALK TO"], ["hold", "HOLD"], ["step", "1 STEP"], ["stick", "THUMBSTICK"], ["auto", "THUMBSTICK AUTO"], ["pad", "THUMBSTICK BOTTOM"]]
## THUMBSTICK BOTTOM on the PORTRAIT screen (216x384; the controls are its
## lower 216): its middle, and how far round it the controls are cut away
## (a press in there is on it). Its ring is STICK_RUN. LANDSCAPE: at the
## bottom of the right column (PAD_LAND), NEW HAND then by SETTINGS
## (NEW_HAND_LAND), with the deck's and the used cards' counts in it. PLACEHOLDER.
const PAD_AT := Vector2(108, 338)
const PAD_LAND := Vector2(342, 186)
const NEW_HAND_LAND := Rect2(24, 194, 56, 18)
const NEW_HAND_PAD := Rect2(322, 194, 58, 18)  # PORTRAIT: the bottom right corner, clear of it
const PAD_CUT := 20.0  # (drawn this small; pushed as far as before: PAD_RUN, the knob to scale)
const PAD_KNOB := 15.0  # px the knob goes out, at PAD_RUN (its ring)
var pad_held := false  # it's held down (till let go)
var pad_at := Vector2.INF  # where its finger is (its own: another finger aims meanwhile, with hover)
const STICKS := ["stick", "auto"]
const STICK_DEAD := 3.0  # px it's pushed before he goes
const STICK_RUN := 18.0  # px: the thumbstick's ring (THUMBSTICK AUTO: runs past it). PLACEHOLDER.
const PAD_RUN := 25.0  # px pushed: THUMBSTICK BOTTOM runs past it (its ring drawn at PAD_KNOB). PLACEHOLDER.
var stick_tired := false  # THUMBSTICK AUTO ran him out of stamina: walking until it's let back in
const SETTINGS := "user://settings.cfg"
## SETTINGS: the key letters on the buttons. AUTO: shown till the screen's
## touched, again once a key's pressed (none on a phone).
const KEY_SHOWS := [["auto", "AUTO"], ["on", "ON"], ["off", "OFF"]]
var keys := "auto"
var typed := true  # AUTO: keys used last (not the screen)
## SETTINGS: the text's font (Pal.FONTS, "" = the pixel font).
const FONT_SHOWS := [["", "PIXEL"], ["eagle lake", "EAGLE LAKE"], ["grenze", "GRENZE"], ["metamorphous", "METAMORPHOUS"]]
var font_k := "metamorphous"
## SETTINGS: the numbers in the world (damage, attack order, steps) blocky
## or in the font.
const NUM_SHOWS := [["blocky", "BLOCKY"], ["font", "SAME AS FONT"]]
var nums := "blocky"
var settings_open := false  # the SETTINGS screen (over whatever's on; the fight waits)
var fine: FineScreen = null  # (none headless: the pixel font)
const SETTINGS_AT := Rect2(4, 194, 18, 18)  # (a cog; MAIN MENU's in SETTINGS)
const COG_CUT := Rect2(282, 1, 18, 18)  # PORTRAIT: the cog's here (shown top right: FineScreen.PIECES)
## On the phone, once something's aimed: does it (as a second tap on the
## same spot does), under his cards (LANDSCAPE with THUMBSTICK BOTTOM: in
## NEW HAND's place, NEW HAND gone till then).
const CONFIRM_AT := Rect2(343, 154, 37, 24)
## The WALK saved before this: put back to THUMBSTICK BOTTOM (the default) once.
const WALK_SAVE := 3
var menu := ""  # the hand whose menu is open ("left", "right")
var chosen := -1  # the card in an open chest you've tapped once
var picking := false  # LOCK tapped: tap an enemy to lock on
var slot := "right0"  # the gear screen's slot being filled
var gear_scroll := 0.0  # px the gear screen's list is scrolled down
var memory := {}  # what the hero's seen of each room (kept when he dies)
var memory_cards := {}  # the same, in the card mode

var update_state := "idle"  # idle, checking, latest, new, failed, downloading, ready, download_failed
var update_tag := ""
var update_url := ""
var update_page := ""
var update_asked := false  # the player tapped to check, so say if nothing turned up
var update_note := 0.0  # s left showing "no new version"
var http: HTTPRequest
var download: HTTPRequest


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := String(a).trim_prefix("--").split("=")
		flags[kv[0]] = kv[1] if kv.size() > 1 else "1"
	touch = OS.has_feature("mobile") or flags.has("touch")
	var cfg := ConfigFile.new()
	if DisplayServer.get_name() != "headless" and cfg.load(SETTINGS) == OK:
		var w := String(cfg.get_value("walk", "way", walk))
		if int(cfg.get_value("walk", "v", 1)) >= WALK_SAVE and WALKS.any(func(x): return x[0] == w):
			walk = w
		keys = String(cfg.get_value("keys", "show", keys))
		quick_lock = bool(cfg.get_value("lock", "quick", quick_lock))
		hold_confirm = bool(cfg.get_value("confirm", "hold", hold_confirm))
		font_k = String(cfg.get_value("text", "font", font_k))
		nums = String(cfg.get_value("text", "numbers", nums))
		orient = String(cfg.get_value("screen", "orient", orient))
	Pal.nums_block = nums == "blocky"
	if DisplayServer.get_name() != "headless":
		_fine.call_deferred()
	view = DuelView.new()
	view.main = self
	add_child(view)
	hud = DuelHud.new()
	hud.main = self
	add_child(hud)
	# an update downloaded last time has been installed (or given up on)
	if FileAccess.file_exists(Update.APK):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(Update.APK))
	if OS.has_feature("mobile"):
		_check_update.call_deferred()  # (after _fine: moving a node cancels its HTTPRequest)
	if flags.has("time"):
		day_t = float(flags["time"])
		day_runs = false
	if flags.has("gear"):
		var lr := String(flags["gear"]).replace("_", " ").split(",")
		if lr.size() == 4:
			gear = {"left": [lr[0], lr[1]], "right": [lr[2], lr[3]]}
		else:
			gear["left"][0] = lr[0]
			gear["right"][0] = lr[1]
	if flags.has("gearscreen"):
		cards = false
		mode = "gear"
		gear_scroll = clampf(float(flags.get("gearscroll", "0")), 0.0, gear_scroll_max())
	if flags.has("cards"):
		_begin_cards_flags()
	elif flags.has("duel"):
		cards = false
		begin()
		if flags.has("at"):
			var xy := String(flags["at"]).split(",")
			duel.hero.pos = Vector2(float(xy[0]), float(xy[1]))
		if flags.has("knight"):
			duel.knight.ang = (duel.hero.pos - duel.knight.pos).angle()
			duel.start_attack(String(flags["knight"]))
		if flags.has("dohero"):
			duel.plan(String(flags["dohero"]).replace("_", " "), duel.foes[0].pos)
		if flags.has("blocking"):
			duel.toggle_guard()
		if flags.has("crouch"):
			duel.toggle_crouch()
		if flags.has("menu"):
			menu = String(flags["menu"])
		if flags.has("lock"):
			duel.target = duel.foes[0]
		picking = flags.has("picking")
		for i in int(flags.get("steps", "0")):
			if duel.hero.idle():
				duel.hero.cur = duel.shape("wait", duel.hero.pos)
			duel.step()
		tool = String(flags.get("tool", tool)).replace("_", " ")
		menu = String(flags.get("menu", ""))


## Dev: straight into the cards, with --deal, --ready, --at, --dohero,
## --steps, --tool.
func _begin_cards_flags() -> void:
	begin()
	var d: CardDuel = duel
	var n := 100
	if flags.has("deal"):
		d.in_hand.clear()
		for k in String(flags["deal"]).replace("_", " ").split(","):
			d.in_hand.append({"n": n, "k": k})
			n += 1
	if flags.has("ready"):
		for k in String(flags["ready"]).replace("_", " ").split(","):
			d.readied.append({"n": n, "k": k, "t": float(flags.get("keep", Acts.CARD_RULES["keep"]))})
			n += 1
	if flags.has("grow"):
		for k in String(flags["grow"]).replace("_", " ").split(","):
			d.areas.append({"k": k, "at": d.foes[0].pos + Vector2(56 * d.areas.size(), 4), "left": int(Acts.AREAS[k]["steps"]), "fire": false})
		if flags.has("lit"):
			d.ignite(d.areas[0])
	if flags.has("at"):
		var xy := String(flags["at"]).split(",")
		d.hero.pos = Vector2(float(xy[0]), float(xy[1]))
	if flags.has("dohero"):
		d.plan(String(flags["dohero"]).replace("_", " "), d.foes[0].pos)
	for i in int(flags.get("steps", "0")):
		if d.hero.idle():
			d.hero.cur = d.shape("wait", d.hero.pos)
		d.step()
	world = d.step_n * STEP_T
	tool = String(flags.get("tool", tool)).replace("_", " ")


## The map: Acts.MAP, or one room of --foes' in a column on the right of
## the old arena (they've seen you).
func run_map() -> Dictionary:
	if not flags.has("foes"):
		return Acts.MAP
	var out := []
	var ks := String(flags["foes"]).split(",")
	for i in ks.size():
		out.append({"k": ks[i], "at": Vector2(280 + 30 * (i % 2), 40 + 110.0 * (i + 0.5) / ks.size()), "a": PI, "aware": true})
	return {"area": Acts.ARENA, "start": Vector2(110, 92), "foes": out}


func begin() -> void:
	var m := run_map()
	if flags.has("sun"):
		m = m.duplicate()
		m["sun"] = flags["sun"]  # dev: the map outside
	if cards and tutorial != null:
		duel = CardDuel.new(1, Tutorial.DECK, Tutorial.ROOM, 0, {}, {})
		tutorial.begin(duel)
	elif cards:
		duel = CardDuel.new(int(flags.get("seed", "0")), Acts.CLASSES[klass]["deck"], m, int(flags.get("room", "0")), memory_cards,
			{"testing": true, "picked": picked} if picks() else {})
		pick_open = false
		_endless()
		if picks():
			front = 0  # (its card: one tap plays it)
	else:
		duel = Duel.new(int(flags.get("seed", "0")), gear, m, int(flags.get("room", "0")), memory)
	if not testing and not flags.has("time"):
		day_runs = true  # (stopped on the bar while testing)
	if day_runs:
		day_t = float(Acts.DAY["start"])
	duel.time = day_t
	mode = "duel"
	tool = "move"
	wanted = {}
	u = 1.0
	aimed = false
	menu = ""
	picking = false
	chosen = -1
	held = ""
	pan = Vector2.ZERO
	lean = Vector2.ZERO


func _process(dt: float) -> void:
	dt = minf(dt, 0.05)
	_layout()
	clock += dt
	update_note = maxf(0.0, update_note - dt)
	if not touch:
		hover = get_global_mouse_position()
	if flags.has("mouse"):
		var xy := String(flags["mouse"]).split(",")
		hover = Vector2(float(xy[0]), float(xy[1]))
		aimed = true
	if not touch:
		Input.mouse_mode = Input.MOUSE_MODE_HIDDEN if mode == "duel" and picking else Input.MOUSE_MODE_VISIBLE
	if mode == "duel" and not settings_open:
		var falling := duel.settling()  # (the dead still fall, and the words fade, with a reward waiting)
		var moving := duel.result == "" and (u < 1.0 or not duel.hero.idle() or held == "wait")  # time's passing for everyone
		if moving or falling or duel.result != "":
			world += dt
		if day_runs and moving:
			day_t = fposmod(day_t + dt / float(Acts.DAY["length"]), 1.0)
		duel.time = day_t
		if tool.ends_with(":backstab") and duel.spec(tool).is_empty():
			tool = tool.split(":")[0] + ":light"  # no BACKSTAB now
		if ":" in tool and duel.spec(tool).is_empty():
			tool = "right:light" if cards else "move"  # its item's been put away or changed (or the card's used)
		duel.fx(dt, moving or falling or duel.result != "")
		if cards and moving:
			(duel as CardDuel).tick(dt)
		# What's left of this frame once a step's over goes to the next one, so
		# a swing (or a walk) doesn't catch at every step.
		var over := maxf((u + dt / step_t - 1.0) * step_t, 0.0) if u < 1.0 else 0.0
		u = minf(u + dt / step_t, 1.0)
		if not wanted.is_empty():
			wanted["t"] = float(wanted["t"]) - dt
			if wanted["t"] <= 0.0 or duel.result != "":
				wanted = {}
		if hold_confirm and touch and pressed_at != Vector2.INF and not dragged and hands_free() and clock - pressed_t >= HOLD_CONFIRM_T and holds_to_confirm():
			hover = pressed_at  # aimed where it's held
			aimed = true
			pressed_at = Vector2.INF  # (let go: no tap)
			_do_aimed()
		if u >= 1.0 and duel.result == "" and duel.hero.idle() and not wanted.is_empty():
			var w := wanted
			wanted = {}
			if act(String(w["k"]), w["at"]):
				aimed = false
		elif u >= 1.0 and duel.result == "" and not duel.hero.idle():
			_step()
		elif held == "wait" and duel.result == "" and duel.hero.idle() and (clock - waited_at >= HOLD_T or (duel.mid_cast() and u >= 1.0)):
			_wait()
		elif held == "walk" and duel.result == "" and duel.hero.idle() and u >= 1.0 and not looking:
			_steer()  # (not while a second finger's looking around)
		if u == 0.0:
			u = minf(over / step_t, 1.0)
		if tutorial != null:
			tutorial.tick(self)
		_camera(dt)  # after he's moved this frame, so he's drawn where it's centred
	view.queue_redraw()
	hud.queue_redraw()


## The camera: on the hero (where he's drawn), kept to the room (a room
## smaller than the view sits in its middle), moved by `pan` (scrolling
## back once he does something), but never so far the hero's off the view.
func _camera(dt: float) -> void:
	var h := duel.hero
	var p := h.pos if h.was.is_empty() or u >= 1.0 else Vector2(h.was["pos"]).lerp(h.pos, u)
	if homing:
		pan = pan.lerp(Vector2.ZERO, 1.0 - exp(-dt * HOME_RATE))
		if pan.length() < 0.5:
			pan = Vector2.ZERO
			homing = false
	var a := duel.area.grow(12)
	var c := p - VIEW.size / 2.0
	for i in 2:
		if a.size[i] <= VIEW.size[i]:
			c[i] = a.position[i] + (a.size[i] - VIEW.size[i]) / 2.0
		else:
			c[i] = clampf(c[i], a.position[i], a.end[i] - VIEW.size[i])
	var keep := func(x: Vector2) -> Vector2: return x.clamp(p - VIEW.size + Vector2(8, 8), p - Vector2(8, 8))
	var want: Vector2 = keep.call(c + pan)
	pan = want - c
	# Leaning toward the aim (where the finger is, without the lean).
	var to := Vector2.ZERO
	var shot := _aimed_shot()
	if shot != "":
		var off := hover - VIEW.position + cam - lean - p
		to = off.limit_length(float(Acts.SHOTS[shot]["range"])) * LEAN
	lean = lean.lerp(to, 1.0 - exp(-dt * HOME_RATE))
	cam = Vector2(keep.call(want + lean)).round()
	var sh: float = duel.shake_amt
	view.position = VIEW.position - cam + Vector2(round(randf_range(-sh, sh)), round(randf_range(-sh, sh)))


## The shot being aimed now ("" = none): the bow held drawn, or (picked,
## the hero free) a tool that shoots, aimed (on the phone, once tapped).
func _aimed_shot() -> String:
	if held != "draw" and (not duel.hero.idle() or picking or (touch and not aimed) or (not touch and not VIEW.has_point(hover))):
		return ""
	var sp: Dictionary = duel.spec(tool)
	return String(sp.get("shot", ""))


## Screen point p in the world.
func to_world(p: Vector2) -> Vector2:
	return p - VIEW.position + cam


## Where you're aiming, in the world.
func aim() -> Vector2:
	return to_world(hover)


func _step() -> void:
	if held == "draw":
		(duel as CardDuel).aim_bow(aim())
	duel.step()
	u = 0.0
	if held == "draw" and not (duel as CardDuel).drawing:
		held = ""  # hit
	if held == "walk" and duel.foe_started:
		held = ""  # an enemy's attack: steering stops until pressed again
		pressed_at = Vector2.INF
	if offering():
		held = ""
		pressed_at = Vector2.INF
		menu = ""
		picking = false
		chosen = -1


## What the tool does: MOVE walking a step at a time is "steer".
func tool_k() -> String:
	return "steer" if tool == "move" and walk != "to" else tool


## Whether he's opened a chest and there's a card to choose.
func offering() -> bool:
	return cards and duel != null and not (duel as CardDuel).offer.is_empty()


## The open chest's cards, side by side on the view, and SKIP: [rect, id,
## label].
func offer_buttons() -> Array:
	var out := []
	if duel.settling():
		return out  # (once everyone's down)
	var o: Array = (duel as CardDuel).offer
	if o[0].has("mark"):
		# Which card a mark relic is for: a list of them down the view.
		var rows := floori((VIEW.size.y - 24.0) / 13.0)
		for i in o.size():
			out.append([Rect2(VIEW.position.x + 6.0 + 102.0 * (i / rows), VIEW.position.y + 18.0 + 13.0 * (i % rows), 98, 12), "offer:%d" % i, ""])
		return out
	var n := o.filter(func(c): return not c.get("fruit", false)).size()  # (a FRUIT: above them)
	var w := CARD_AT.size.x - 8.0
	var x := VIEW.position.x + roundf((VIEW.size.x - n * w - (n - 1) * 3.0) / 2.0)
	var at := 0
	for i in o.size():
		if o[i].get("fruit", false):
			out.append([Rect2(VIEW.get_center().x - 40, 38, 80, 18), "offer:%d" % i, ""])
			continue
		out.append([Rect2(x + (w + 3.0) * at, 62, w, CARD_AT.size.y), "offer:%d" % i, ""])
		at += 1
	if not (duel as CardDuel).offer[0].get("must", false):
		out.append([Rect2(VIEW.get_center().x - 30, 142, 60, 18), "skip", "SKIP" if not show_keys() else "S SKIP"])
	return out


## A card in the chest (or SKIP) tapped: a card twice, to take it.
func _offer_tap(id: String) -> void:
	var d: CardDuel = duel
	if d.settling():
		return
	if id == "skip":
		d.skip()
	elif id.begins_with("offer:"):
		var i := int(id.trim_prefix("offer:"))
		if i >= d.offer.size():
			return
		if chosen != i:
			chosen = i
			return
		front = d.take(i)
	else:
		return
	chosen = -1
	if d.floor_done():
		next_floor()


## The boss's rewards taken: the next floor, the same map again, with all
## he's got (CardDuel carry()); what's been seen is forgotten.
func next_floor() -> void:
	var d: CardDuel = duel
	memory_cards = {}
	duel = CardDuel.new(int(flags.get("seed", "0")), d.all_cards(), d.map, 0, memory_cards, d.carry())
	_endless()
	duel.time = day_t
	tool = "move"
	u = 1.0
	aimed = false
	menu = ""
	picking = false
	chosen = -1
	held = ""
	pan = Vector2.ZERO
	lean = Vector2.ZERO


## The game moves into a FineScreen, the font text on top of it finer.
func _fine() -> void:
	fine = FineScreen.new()
	fine.pad = pad_event
	fine.overlay = _draw_pad
	get_window().add_child(fine)
	reparent(fine.game)
	Pal.use(font_k)
	_orient()


## Back to the raptor (its own scene, at its own pixels).
func _to_raptor() -> void:
	Pal.use("")
	if fine != null:
		reparent(get_window())
		fine.queue_free()
	get_tree().change_scene_to_file("res://scenes/main.tscn")


## ORIENTATION put to use: the phone turned (or kept) that way; on PC the
## window made that shape.
func _orient() -> void:
	if fine == null:
		return
	if OS.has_feature("mobile"):
		DisplayServer.screen_set_orientation({"auto": DisplayServer.SCREEN_SENSOR,
			"landscape": DisplayServer.SCREEN_SENSOR_LANDSCAPE, "portrait": DisplayServer.SCREEN_SENSOR_PORTRAIT}[orient])
	elif orient == "portrait":
		get_window().size = Vector2i(432, 768)
	elif orient == "landscape":
		get_window().size = Vector2i(1152, 648)


func _set_orient(o: String) -> void:
	orient = o
	_orient()
	if DisplayServer.get_name() == "headless":
		return
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS)
	cfg.set_value("screen", "orient", o)
	cfg.save(SETTINGS)


## Portrait or not (the window's shape; ORIENTATION), the fight cut up for
## it or not, and what's along the view's edges put where it now is.
func _layout() -> void:
	if fine != null:
		var win := get_window().size
		var tall := orient == "portrait" or (orient == "auto" and win.y > win.x)
		fine.set_shape(tall, mode in ["duel", "gear"] and not settings_open)
	VIEW = Rect2(FineScreen.PIECES[0][0]) if fine != null and fine.cut else LAND_VIEW
	DAY_BAR = Rect2(84, VIEW.end.y - 18, 216, 18)
	DAY_TRACK = Rect2(110, VIEW.end.y - 10, 158, 2)
	TUT_AT = Rect2(86, VIEW.position.y + 2, 212, 26)


## The screen's size, as laid out (216x384 for PORTRAIT's menus).
func screen() -> Vector2:
	return Vector2(fine.game.size) if fine != null else Vector2(384, 216)


func _set_font(k: String) -> void:
	font_k = k
	if fine != null:
		Pal.use(k)
	if DisplayServer.get_name() == "headless":
		return
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS)
	cfg.set_value("text", "font", k)
	cfg.save(SETTINGS)


func _set_nums(k: String) -> void:
	nums = k
	Pal.nums_block = k == "blocky"
	_save("text", "numbers", k)


func _save(section: String, key: String, v: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS)
	cfg.set_value(section, key, v)
	cfg.save(SETTINGS)


## The SETTINGS screen: [rect, id, label]. A row: its name ("head:"), then
## its choices ("font:" + k...); the choice made is lit.
const SET_X := 104.0  # where a row's choices start
const SET_W := 268.0  # and how wide they all are


func settings_buttons() -> Array:
	var s := screen()
	var tall := s.y > s.x  # (PORTRAIT: each row's name over its choices)
	var out := [[Rect2(8, s.y - 24, 64, 18), "back", "BACK" if not show_keys() else "ESC BACK"]]
	var y := 28.0 if not tall else 30.0
	var rows := [["FONT", "font", FONT_SHOWS, 4], ["WORLD NUMBERS", "nums", NUM_SHOWS, 2],
			["KEY LETTERS", "keys", KEY_SHOWS, 3], ["WALK", "walk", WALKS, 3], ["ORIENTATION", "orient", ORIENTS, 3],
			["QUICK LOCK", "quicklock", [["on", "ON"], ["off", "OFF"]], 2],
			["HOLD TO CONFIRM", "holdok", [["on", "ON"], ["off", "OFF"]], 2]]
	if mode == "duel":
		out.append([Rect2(80, s.y - 24, 80, 18), "menu", "MAIN MENU"])
	if testing and mode == "duel":
		rows.append(["ENDLESS", "endless", [["health", "HEALTH"], ["stamina", "STAMINA"]], 2])  # (each on or off)
		rows.append(["DAY BAR", "daybar", [["on", "ON"], ["off", "OFF"]], 2])
	var x := SET_X if not tall else 8.0
	var span := SET_W if not tall else s.x - 16.0
	for row in rows:
		out.append([Rect2(12 if not tall else 8, y, 88, 15 if not tall else 10), "head:" + row[1], row[0]])
		if tall:
			y += 12.0
		var per: int = row[3] if not tall or row[1] in ["keys", "orient"] else mini(row[3], 2)
		var w := floorf((span - 3.0 * (per - 1)) / per)
		for i in row[2].size():
			var at := Vector2(x + (w + 3.0) * (i % per), y + 18.0 * (i / per))
			out.append([Rect2(at, Vector2(w, 15)), row[1] + ":" + row[2][i][0], row[2][i][1]])
		y += 18.0 * ceili(row[2].size() / float(per))
		if row[1] == "font":
			# (a line in it, under its name, or under its choices)
			out.append([Rect2(x if tall else SET_X, (y + 1.0) if tall else (y + 3.0), span, 10), "sample", ""])
			y += 16.0
		else:
			y += 5.0 if not tall else 4.0
	return out


## TESTING: ENDLESS health and stamina, as they're set.
func _endless() -> void:
	var d: CardDuel = duel
	d.hero.endless = testing and endless["health"]
	d.endless_stamina = testing and endless["stamina"]
	if d.hero.endless:
		d.hero.hp = d.hero.max_hp
	if d.endless_stamina:
		d.stamina = d.stamina_max


## Whether choice id is the one made.
func set_on(id: String) -> bool:
	if id.begins_with("endless:"):
		return endless[id.trim_prefix("endless:")]
	if id.begins_with("daybar:"):
		return day_bar_on == (id == "daybar:on")
	if id.begins_with("quicklock:"):
		return quick_lock == (id == "quicklock:on")
	if id.begins_with("holdok:"):
		return hold_confirm == (id == "holdok:on")
	return id in ["font:" + font_k, "nums:" + nums, "keys:" + keys, "walk:" + walk, "orient:" + orient]


func open_settings() -> void:
	settings_open = true
	menu = ""
	held = ""
	picking = false


func _settings_tap(id: String) -> void:
	if id == "back":
		settings_open = false
	elif id == "menu":
		settings_open = false
		_to_title()
	elif id.begins_with("daybar:"):
		day_bar_on = id == "daybar:on"
	elif id.begins_with("quicklock:"):
		quick_lock = id == "quicklock:on"
		if DisplayServer.get_name() != "headless":
			var cfg := ConfigFile.new()
			cfg.load(SETTINGS)
			cfg.set_value("lock", "quick", quick_lock)
			cfg.save(SETTINGS)
	elif id.begins_with("holdok:"):
		hold_confirm = id == "holdok:on"
		if DisplayServer.get_name() != "headless":
			var cfg := ConfigFile.new()
			cfg.load(SETTINGS)
			cfg.set_value("confirm", "hold", hold_confirm)
			cfg.save(SETTINGS)
	elif id.begins_with("endless:"):
		var e := id.trim_prefix("endless:")
		endless[e] = not endless[e]
		_endless()
	elif id.begins_with("font:"):
		_set_font(id.trim_prefix("font:"))
	elif id.begins_with("nums:"):
		_set_nums(id.trim_prefix("nums:"))
	elif id.begins_with("keys:"):
		_set_keys(id.trim_prefix("keys:"))
	elif id.begins_with("walk:"):
		_set_walk(id.trim_prefix("walk:"))
	elif id.begins_with("orient:"):
		_set_orient(id.trim_prefix("orient:"))


## The key letters are on the buttons.
func show_keys() -> bool:
	if keys != "auto":
		return keys == "on"
	return typed and not touch


func _set_keys(k: String) -> void:
	keys = k
	if DisplayServer.get_name() == "headless":
		return
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS)
	cfg.set_value("keys", "show", k)
	cfg.save(SETTINGS)


func _set_walk(w: String) -> void:
	walk = w
	if DisplayServer.get_name() == "headless":
		return
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS)
	cfg.set_value("walk", "way", w)
	cfg.set_value("walk", "v", WALK_SAVE)
	cfg.save(SETTINGS)


## A held MOVE: a step straight toward where it's held (a thumbstick: the
## way it's pushed).
func _steer() -> void:
	if not wanted.is_empty():
		return  # (something's to be done first)
	var at := aim()
	var runs := walk == "auto" or pad_held
	if walk in STICKS or pad_held:
		var from := pad_where() if pad_held else pressed_at
		var push := (pad_at if pad_held else hover) - from
		if from == Vector2.INF or push.length() < STICK_DEAD:
			return
		at = duel.hero.pos + push.normalized() * 50.0
		if runs:
			var far := push.length() >= (PAD_RUN if pad_held else STICK_RUN)
			if not far:
				stick_tired = false
				duel.run = duel.run and duel.easy
			elif not duel.run and not stick_tired:
				stick_tired = not duel.toggle_run()
	var was_running: bool = duel.run
	if act("steer", at):
		step_t = STEER_T
	if runs and was_running and not duel.run:
		stick_tired = true  # out of breath


## THUMBSTICK BOTTOM's there (PORTRAIT, in a fight).
func pad_on() -> bool:
	return walk == "pad" and mode == "duel" and duel != null and not settings_open and not (pick_open and picks())  # (TESTING's list over it: not there)


## The screen's cut (PORTRAIT, in a fight).
func cut() -> bool:
	return fine != null and fine.cut


## THUMBSTICK BOTTOM in LANDSCAPE (the right column's bottom).
func land_pad() -> bool:
	return pad_on() and not cut()


## REDRAW's place (THUMBSTICK BOTTOM: away from it, the deck's and the used
## cards' counts in its ends).
func new_hand_at() -> Rect2:
	if walk != "pad":
		return CARD_PLACES["new hand"]
	return NEW_HAND_PAD if cut() else NEW_HAND_LAND


## Its middle, on the screen as it's shown.
func pad_where() -> Vector2:
	return PAD_AT if cut() else PAD_LAND


## THUMBSTICK BOTTOM pressed, pushed, let go (p on the PORTRAIT screen). On
## it: steering (as a held MOVE) till let go.
func pad_event(p: Vector2, phase: String) -> bool:
	match phase:
		"down":
			if pad_held:
				return true  # (the phone's touch and its mouse both)
			if not pad_on() or p.distance_to(pad_where()) > PAD_CUT or duel.result != "" or offering() or tutorial != null and tutorial.step_k() == "end":
				return false
			typed = false
			menu = ""
			flask_ready = false
			pad_held = true
			held = "walk"
			pad_at = p
			if duel.hero.idle() and u >= 1.0:
				_steer()
		"move":
			if pad_held and held == "walk":
				pad_at = p
		"up":
			if pad_held and held == "walk":
				_let_go_walk()
				held = ""
			pad_held = false
			pad_at = Vector2.INF
	return true


## Round the view, going away from it over DITHER_W px: its line's colour
## darkening into the black (a gradient), and fewer pixels of it the further
## out (dithered by noise, not a pattern), each a little lighter or darker.
## Drawn under the controls (DuelHud), on the 384x216 screen; PORTRAIT, what
## falls between the pieces over them (the overlay). PLACEHOLDER.
const DITHER_W := 8
const DITHER_NEAR := Color("#3e4c2a")  # next to the view's line (DuelHud.MOSS)
const DITHER_FAR := Color("#141a0f")  # at the band's far edge
const DITHER_VARY := 0.12  # each pixel lighter or darker by up to this
var _dither := {}  # cut (bool) -> [[point, colour] on the 384x216 screen, [point, colour] between the pieces on the cut one]


## Pixel p, d px out from the view: its colour, or none (alpha 0).
func _dithered(p: Vector2i, d: int) -> Color:
	var t := (d + 0.5) / DITHER_W
	# interleaved gradient noise: no pattern to it, and no clumps
	var n := fposmod(52.9829189 * fposmod(0.06711056 * p.x + 0.00583715 * p.y, 1.0), 1.0)
	if n > pow(1.0 - t, 1.6):
		return Color(0, 0, 0, 0)
	var col := DITHER_NEAR.lerp(DITHER_FAR, smoothstep(0.0, 1.0, t))
	var h := fposmod(sin(p.x * 12.9898 + p.y * 78.233) * 43758.5453, 1.0)  # (its own lighter or darker)
	return col.lightened((h - 0.5) * 2.0 * DITHER_VARY) if h > 0.5 else col.darkened((0.5 - h) * 2.0 * DITHER_VARY)


## [points on the 384x216 screen, points between the pieces on the cut screen].
func dither_points() -> Array:
	var c := cut()
	if _dither.has(c):
		return _dither[c]
	var game_pts := []
	var gap_pts := []
	if not c:
		for d in DITHER_W:
			for y in 216:
				for x in [int(LAND_VIEW.position.x) - 1 - d, int(LAND_VIEW.end.x) + d]:  # (from the columns' edge lines out)
					var col := _dithered(Vector2i(x, y), d)
					if col.a > 0.0:
						game_pts.append([Vector2(x, y), col])
	else:
		var v := Rect2(FineScreen.PIECES[0][1], Rect2(FineScreen.PIECES[0][0]).size)
		for d in DITHER_W:
			for y in [int(v.position.y) - 1 - d, int(v.end.y) + d]:
				for x in int(v.size.x):
					var p := Vector2(x, y)
					var col := _dithered(Vector2i(p), d)
					if col.a <= 0.0:
						continue
					var i := FineScreen.piece_of(p)
					if i > 0:
						game_pts.append([FineScreen.back_in(p, i), col])
					elif i < 0:
						gap_pts.append([p, col])
	_dither[c] = [game_pts, gap_pts]
	return _dither[c]


## Drawn over the whole screen (FineScreen.overlay): a thin line round the
## view (in a fight), and THUMBSTICK BOTTOM: the controls cut away round
## it, its ring, and where it's pushed.
func _draw_pad(ci: CanvasItem) -> void:
	if mode == "duel" and duel != null and not settings_open:
		if cut():
			for p in dither_points()[1]:
				ci.draw_rect(Rect2(p[0], Vector2.ONE), p[1])
		var v: Rect2 = Rect2(FineScreen.PIECES[0][1], Rect2(FineScreen.PIECES[0][0]).size) if cut() else VIEW
		for e in [] if pick_open and picks() else [Rect2(v.position, Vector2(v.size.x, 1)), Rect2(v.position + Vector2(0, v.size.y - 1), Vector2(v.size.x, 1)),
				Rect2(v.position, Vector2(1, v.size.y)), Rect2(v.position + Vector2(v.size.x - 1, 0), Vector2(1, v.size.y))]:
			ci.draw_rect(e, DuelHud.MOSS)
	if not pad_on():
		return
	var c := pad_where()
	for y in range(-int(PAD_CUT), int(PAD_CUT) + 1):
		var w := floorf(sqrt(PAD_CUT * PAD_CUT - y * y))
		ci.draw_rect(Rect2(c.x - w, c.y + y, 2.0 * w + 1.0, 1), Pal.BG)
	var col: Color = DuelHud.LEAF if pad_held and held == "walk" and duel.run else Pal.DIM
	for r in [[PAD_CUT, Pal.DARK], [PAD_KNOB, col]]:
		var n := int(r[0] * 6.0)
		for i in n:
			ci.draw_rect(Rect2((c + Vector2.from_angle(TAU * i / n) * float(r[0])).round(), Vector2.ONE), r[1])
	var k := c
	if pad_held and held == "walk":
		k = (c + ((pad_at - c) * PAD_KNOB / PAD_RUN).limit_length(PAD_KNOB)).round()
	ci.draw_rect(Rect2(k - Vector2(3, 3), Vector2(7, 7)), col)
	ci.draw_rect(Rect2(k - Vector2(2, 2), Vector2(5, 5)), Pal.INK if pad_held else Pal.DIM.lerp(Pal.INK, 0.4))


## Let go of a held MOVE.
func _let_go_walk() -> void:
	if walk == "auto" or pad_held:
		duel.run = duel.easy
		stick_tired = false


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if mode == "title":
			get_tree().quit()
		else:
			_to_title()


func _to_title() -> void:
	mode = "title"
	tutorial = null
	duel = null
	held = ""
	menu = ""
	picking = false


func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventScreenTouch:
		typed = false
		if ev.index > 0:
			looking = ev.pressed  # (whatever the first finger's doing: walking, aiming)
			return
	if ev is InputEventScreenDrag and ev.index > 0:
		if mode == "duel":
			pan -= ev.relative
			homing = false
		return
	if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_RIGHT:
		looking = ev.pressed
	if ev is InputEventKey and ev.pressed:
		typed = true
		_key(ev.keycode, ev.echo)
	elif ev is InputEventKey and ev.keycode == KEY_SPACE and held == "wait":
		held = ""
	elif ev is InputEventMouseButton and mode == "gear" and ev.pressed and ev.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		gear_scroll = clampf(gear_scroll + (LINE if ev.button_index == MOUSE_BUTTON_WHEEL_DOWN else -LINE), 0.0, gear_scroll_max())
	elif ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
		if ev.pressed:
			_press(get_global_mouse_position())
		else:
			# (FineScreen: the thumbstick's let go on its own, by its finger; this is another's)
			var other: bool = fine != null and pad_held
			var steered := not other and (held == "walk" or pad_held)
			if steered:
				_let_go_walk()
				pad_held = false
			if held == "draw":
				(duel as CardDuel).loose()
				aimed = false
			if not other:
				held = ""
			if mode == "gear" and pressed_at != Vector2.INF and not dragged:
				var g := gear_hit(pressed_at)
				if g.begins_with("item:"):
					gear[slot.left(-1)][int(slot.right(1))] = g.trim_prefix("item:")
			if pressed_at != Vector2.INF and not dragged and not steered and mode == "duel" and duel != null:
				_tap_view(get_global_mouse_position())  # (on the phone a tap is done when let go)
			pressed_at = Vector2.INF
	elif ev is InputEventMouseMotion and mode == "gear" and pressed_at != Vector2.INF and ev.button_mask & MOUSE_BUTTON_MASK_LEFT:
		if get_global_mouse_position().distance_to(pressed_at) > DRAG:
			dragged = true
		if dragged:
			gear_scroll = clampf(gear_scroll - ev.relative.y, 0.0, gear_scroll_max())
	elif ev is InputEventMouseMotion and mode == "duel" and held == "draw":
		hover = get_global_mouse_position()  # the bow turns with it
	elif ev is InputEventMouseMotion and mode == "duel" and held == "day":
		_set_day(get_global_mouse_position())
	elif ev is InputEventMouseMotion and mode == "duel":
		if ev.button_mask & MOUSE_BUTTON_MASK_RIGHT:
			pan -= ev.relative  # PC: the right button drags the view
			homing = false
		elif pressed_at != Vector2.INF and ev.button_mask & MOUSE_BUTTON_MASK_LEFT:
			var p := get_global_mouse_position()
			if held == "walk" and not pad_held:
				hover = p  # steering: the hero walks toward it
				return
			if p.distance_to(pressed_at) > DRAG:
				dragged = true
			if dragged:
				if aimed:
					hover = p  # dragging moves the aim
				else:
					pan -= ev.relative
					homing = false


## Where each button is in the side columns: left MOVE, ROLL, the left
## hand; right FLASK, WAIT, the right hand.
const PLACES := {"move": Rect2(4, 28, 76, 18), "roll": Rect2(4, 50, 76, 18), "hand:left": Rect2(4, 80, 76, 22),
	"flask": Rect2(304, 28, 76, 18), "wait": Rect2(304, 50, 76, 18), "hand:right": Rect2(304, 80, 76, 22)}


## The fight's buttons: [rect, id, label]. A hand's button is named for
## what's in it (held in both hands: only that hand's).
func buttons() -> Array:
	var out := []
	if cards:
		for t in CARD_TOOLS:
			var id := _light_tool() if t[1] == "right:light" else String(t[1])
			var label := "BACKSTAB" if id == "right:backstab" else String(t[2])
			if id == "flask" and flask_ready:
				label = "EAT?"
			if (duel as CardDuel).draws_bow(id):
				label = "HEAVY SHOT"
			out.append([CARD_PLACES[t[1]], id, label if not show_keys() else "%s %s" % [t[0], label]])
		# (both: side by side, V for THROW)
		var both: bool = not (duel as CardDuel).weapon.is_empty() and (duel as CardDuel).shifted()
		var tr: Rect2 = CARD_PLACES["right:throw"]
		var half := Rect2(tr.position, Vector2((tr.size.x - 2.0) / 2.0, tr.size.y))
		if not (duel as CardDuel).weapon.is_empty():
			out.append([half if both else tr, "right:throw", "THROW" if not show_keys() else "V THROW"])
		if (duel as CardDuel).shifted():
			out.append([Rect2(half.position + Vector2(half.size.x + 2.0, 0), half.size) if both else tr, "turn back", "TURN BACK" if not show_keys() or both else "V TURN BACK"])
		if not picks() and not (land_pad() and can_confirm()):
			out.append([new_hand_at(), "new hand", "REDRAW" if not show_keys() else "N REDRAW"])
		out.append([COG_CUT if cut() else SETTINGS_AT, "settings", ""])
		if can_confirm():
			out.append([NEW_HAND_LAND if land_pad() else CONFIRM_AT, "confirm", "CONFIRM"])
		out.append_array(tutorial_buttons())
		return out
	for t in TOOLS:
		var id: String = t[1]
		var label := id.to_upper()
		if id.begins_with("hand:"):
			var h := id.trim_prefix("hand:")
			if not h in duel.hands():
				continue
			label = duel.item(h)["name"]
		out.append([PLACES[id], id, label if not show_keys() else "%s %s" % [t[0], label]])
	out.append([PLACES["wait"], "wait", "WAIT" if not show_keys() else "SPC WAIT"])
	out.append([COG_CUT if cut() else SETTINGS_AT, "settings", ""])
	if can_confirm():
		out.append([CONFIRM_AT, "confirm", "CONFIRM"])
	return out


## TUTORIAL: under what it says (tut_box), NEXT on a step that only shows
## something (FINISH on the last), SKIP on the rest; on the ways to walk,
## one for each; on the spells, one for each kind.
var TUT_AT := Rect2(86, 2, 212, 26)
func tutorial_buttons() -> Array:
	var out := []
	if tutorial == null:
		return out
	var box := tut_box()
	var last: bool = tutorial.step_k() == "end"
	out.append([Rect2(box.end.x - 54, box.end.y + 3, 54, 16), "tut:next", "FINISH" if last else ("NEXT" if tutorial.shown() else "SKIP")])
	if tutorial.step_k() == "ways":
		for j in WALKS.size():
			out.append([Rect2(box.position.x, box.end.y + 3 + 18 * j, 100, 16), "tutwalk:" + WALKS[j][0], WALKS[j][1]])
	if tutorial.step_k() == "spells":
		for j in Tutorial.SPELLS.size():
			var sp: Array = Tutorial.SPELLS[j]
			out.append([Rect2(box.position.x + 74 * (j % 2), box.end.y + 3 + 18 * (j / 2), 72, 16), "tutspell:" + sp[0], sp[1]])
	return out


## TUTORIAL: what it says, a line each (the line under it last).
func tutorial_lines() -> Array:
	var lines := DuelHud._wrap(tutorial.say(touch), TUT_AT.size.x - 8.0)
	var more: String = tutorial.more(walk)
	if more != "":
		lines.append_array(DuelHud._wrap(more, TUT_AT.size.x - 8.0))
	return lines


## TUTORIAL: its box, as tall as what it says.
func tut_box() -> Rect2:
	return Rect2(TUT_AT.position, Vector2(TUT_AT.size.x, 6.0 + 8.0 * tutorial_lines().size()))


## Whether CONFIRM's there: on the phone, something aimed.
func can_confirm() -> bool:
	return touch and aimed and not picking and duel != null and duel.result == "" and hands_free()


## Nothing's held down (but the thumbstick, by its own finger).
func hands_free() -> bool:
	return held == "" or (pad_held and held == "walk")


## With cards, LIGHT's button: BACKSTAB while there's one to do.
func _light_tool() -> String:
	return "right:light" if duel.spec("right:backstab").is_empty() else "right:backstab"


## His hand of cards (READIED ones too), down the right: [rect, id].
func card_buttons() -> Array:
	var out := []
	if not cards:
		return out
	var d: CardDuel = duel
	var stack := card_stack()
	# (the front one picked: longer, what it does under it; the rest closer, down to CARD_CLOSE)
	var more := 0.0
	if not stack.is_empty():
		var lines := card_text(("ready:%d" if d.readied.any(func(c): return int(c["n"]) == stack[-1]) else "card:%d") % stack[-1])
		more = 0.0 if lines.is_empty() else 7.0 * lines.size() + 3.0
	var gap := clampf((4.0 * CARD_STEP - more) / maxi(stack.size() - 1, 1), CARD_CLOSE, CARD_STEP)
	for i in stack.size():
		var h := CARD_AT.size.y + more if i == stack.size() - 1 else gap
		var id := ("ready:%d" if d.readied.any(func(c): return int(c["n"]) == stack[i]) else "card:%d") % stack[i]
		out.append([Rect2(CARD_AT.position + Vector2(0, gap * i + (PICK_H + 4.0 if picks() else 0.0)), Vector2(CARD_AT.size.x, h)), id])
	if not d.flame.is_empty():
		for t in FLAME_PLACES:
			var label: String = "BREATHE" if t[1] == "flame:throw" and d.is_drake() else t[2]
			out.append([t[3], t[1], label if not show_keys() else "%s %s" % [t[0], label]])
	return out


## TESTING: the button over his card that opens the list of them all, and
## (open) the list dropping down from it, branching: the kinds of card down
## the left, the one picked lit and its cards down the right, the rows
## touching; then the panel under them all (a tap on it that's on no row
## does nothing): [rect, id, label]. PORTRAIT (the screen in pieces): in
## the view's top right, the button being in another piece.
const PICK_H := 14.0
const PICK_ROW := 11.0
const PICK_W := 96.0
const PICK_SECTIONS := [["ATTACKS", ["attack", "ready"]], ["WEAPONS", ["weapon"]], ["AREAS", ["area"]],
	["IN HAND", ["hand", "shield"]], ["SHIFTS", ["shape"]], ["PARTS", ["part"]]]
func pick_buttons() -> Array:
	if not picks() or not cards:
		return []
	var top := Rect2(CARD_AT.position, Vector2(CARD_AT.size.x, PICK_H))
	var out := [[top, "pick", "CARDS"]]
	if not pick_open:
		return out
	var secs := pick_sections()
	var these := []
	for s in secs:
		if s[0] == pick_sec:
			these = s[1]
	var most: int = maxi(maxi(secs.size(), these.size()), 1)
	var at := Vector2(VIEW.end.x - 2.0 - 2.0 * PICK_W, VIEW.position.y + 2.0) if cut() else Vector2(top.end.x - 2.0 * PICK_W, top.end.y)
	var h := minf(PICK_ROW, floorf((VIEW.end.y - at.y - 2.0) / most))
	for i in secs.size():
		out.append([Rect2(at + Vector2(0, h * i), Vector2(PICK_W, h)), "pick sec:" + secs[i][0], secs[i][0]])
	for i in these.size():
		out.append([Rect2(at + Vector2(PICK_W, h * i), Vector2(PICK_W, h)), "pick:" + these[i], Acts.CARDS[these[i]]["name"]])
	out.append([Rect2(at, Vector2(2.0 * PICK_W, h * most)), "pick panel", ""])
	return out


## TESTING's list in its sections: [name, its cards], empty ones left out
## (a kind in none: OTHER).
func pick_sections() -> Array:
	var ks: Array = (duel as CardDuel).pickable()
	var out := []
	var placed := []
	for s in PICK_SECTIONS:
		var these := ks.filter(func(k): return Acts.CARDS[k].get("kind", "") in s[1])
		placed.append_array(these)
		if not these.is_empty():
			out.append([s[0], these])
	var rest := ks.filter(func(k): return not k in placed)
	if not rest.is_empty():
		out.append(["OTHER", rest])
	return out


## A tap at p with TESTING's list there: whether it was for that.
func _pick_tap(p: Vector2) -> bool:
	var id := _hit(pick_buttons(), p)
	var was := pick_open
	if id == "pick panel":
		return true
	if id.begins_with("pick sec:"):
		pick_sec = id.trim_prefix("pick sec:")
		return true
	if id == "pick" and not was:
		var d: CardDuel = duel
		pick_sec = ""
		for s in pick_sections():
			if d.picked[d.hero_kind()] in s[1] or pick_sec == "":
				pick_sec = s[0]  # (the kind of the card he has, open first)
	pick_open = id == "pick" and not was
	if id.begins_with("pick:"):
		var d: CardDuel = duel
		d.pick(id.trim_prefix("pick:"))
		picked = d.picked
		front = 0
		tool = "card:0" if d.aimed_card("card:0") else "move"
		aimed = false
	return id != "" or was


## His cards (their n), back to front: the one you brought to the front, or
## else the newest, last.
func card_stack() -> Array:
	var out := []
	for c in (duel as CardDuel).hand():
		out.append(int(c["n"]))
	if front in out:
		out.erase(front)
		out.append(front)
	return out


## Card (or READIED card) id tapped. A card comes to the front of the stack;
## one that's aimed is picked to aim, one that isn't is played by tapping it
## again.
func _card(id: String) -> void:
	var d: CardDuel = duel
	menu = ""
	if d.card_of(id).is_empty():
		return
	var new := false
	if id.begins_with("card:") or id.begins_with("ready:"):
		var n := int(id.split(":")[1])
		new = n != front
		front = n
	if new and not d.aimed_card(id):
		if tool.begins_with("card:"):
			tool = "move"  # (not the one that was in front)
		return
	if d.aimed_card(id):
		tool = id
		aimed = false
	else:
		act(id, duel.hero.pos)


## The toggles: LOCK and CROUCH on the left, 2H and GUARD on the right:
## [rect, id, label].
const TOGGLE_PLACES := {"lock": Rect2(4, 140, 76, 16), "crouch": Rect2(4, 160, 76, 16),
	"two": Rect2(304, 140, 76, 16), "guard": Rect2(304, 160, 76, 16)}
func toggle_buttons() -> Array:
	var out := []
	for t in TOGGLES:
		if cards and (t[1] == "two" or (t[1] == "guard" and not (duel as CardDuel).flame.is_empty())):
			continue
		out.append([(CARD_PLACES if cards else TOGGLE_PLACES)[t[1]], t[1], t[2] if not show_keys() else "%s %s" % [t[0], t[2]]])
	if quick_lock and mode == "duel":
		# QUICK LOCK: LOCK again, a lock in the view's bottom right corner (over the day bar, TESTING)
		out.append([Rect2(VIEW.end - Vector2(19, 19 + (DAY_BAR.size.y if shows_day() else 0.0)), Vector2(16, 16)), "quick lock", ""])
	return out


## Whether toggle id is on.
func toggled(id: String) -> bool:
	if id == "quick lock":
		id = "lock"
	match id:
		"lock":
			return duel.target != null
		"two":
			return duel.grip != "" and duel.two_handed(duel.grip)
		"guard":
			return duel.guard
		"crouch":
			return duel.hero.crouch
	return false


## Whether toggle id can do anything now.
func can_toggle(id: String) -> bool:
	match id:
		"two":
			return duel.two_tool() != ""
		"guard":
			return duel.guard or not duel.guard_spec().is_empty()
	return true


func toggle(id: String) -> void:
	if id == "quick lock":
		id = "lock"
	match id:
		"lock":
			if duel.target != null:
				duel.target = null
			else:
				picking = not picking
		"two":
			var t := duel.two_tool()
			if t == "":
				duel.wiggle["two"] = 0.4
			else:
				act(t, duel.hero.pos)
		"guard":
			duel.toggle_guard()
		"crouch":
			duel.toggle_crouch()


## The hand whose item does tool k ("" = none).
static func hand_of(k: String) -> String:
	return k.split(":")[0] if ":" in k else ""


## The hand whose menu key n (3, 4) opens.
func _hand_key(h: String) -> String:
	return duel.hands()[0] if duel.hands().size() == 1 else h


## The open hand menu's options, down from its button's top, on the view
## beside it: [rect, id, label].
func menu_buttons() -> Array:
	if menu == "":
		return []
	var at := Rect2()
	for b in buttons():
		if b[1] == "hand:" + menu:
			at = b[0]
	var out := []
	var does: Array = duel.options(menu).keys().filter(func(o): return not o in NOT_IN_MENU)
	var w := 80.0
	var x := VIEW.position.x + 2.0 if at.position.x < VIEW.position.x else VIEW.end.x - 2.0 - w
	for i in does.size():
		var id := menu + ":" + String(does[i])
		var label := String(does[i]).to_upper()
		if duel.casts_left(id) >= 0:
			label += " %d" % duel.casts_left(id)
		out.append([Rect2(x, at.position.y + 18 * i, w, 16), id, label])
	return out


const CELL := 32.0  # a gear screen slot, px
const LIST := Rect2(96, 8, 192, 174)  # the gear screen's list
const LINE := 18.0  # px an item's line
const HEAD := 13.0  # px a heading's line


## The gear screen's list as it is unscrolled: [rect, id, label], a
## heading's id "head:", an item's "item:" + it.
func gear_lines() -> Array:
	var out := []
	var y := LIST.position.y
	for g in Acts.GEAR:
		if g[0] in Acts.GEAR_OFF:
			continue
		out.append([Rect2(LIST.position.x, y, LIST.size.x, HEAD), "head:", g[0]])
		y += HEAD
		for th in g[1]:
			out.append([Rect2(LIST.position.x, y, LIST.size.x, LINE), "item:" + th, th])
			y += LINE
	return out


## How far the gear screen's list can scroll, px.
func gear_scroll_max() -> float:
	var last: Rect2 = gear_lines().back()[0]
	return maxf(0.0, last.end.y - LIST.end.y)


## The gear screen's buttons: [rect, id, label]. A slot's id is
## "slot:" + its hand and number ("slot:left0"); the list's lines (as
## scrolled) that show in it, cut to it.
func gear_buttons() -> Array:
	var out := []
	for h in ["left", "right"]:
		for i in 2:
			var x := 36.0 if h == "left" else 316.0
			var th: String = gear[h][i]
			out.append([Rect2(x, 52 + (CELL + 4) * i, CELL, CELL), "slot:" + h + str(i), th])
	for b in gear_lines():
		var r: Rect2 = b[0]
		r.position.y -= gear_scroll
		if r.intersects(LIST):
			out.append([r, b[1], b[2]])
	out.append([Rect2(132, 190, 120, 20), "fight", "FIGHT" if not show_keys() else "SPACE  FIGHT"])
	out.append([Rect2(358, 190, 22, 20), "back", "<"])
	return out


## The gear screen's button at p (a line only inside the list).
func gear_hit(p: Vector2) -> String:
	for b in gear_buttons():
		if Rect2(b[0]).has_point(p) and (not String(b[1]).begins_with("item:") and not String(b[1]).begins_with("head:") or LIST.has_point(p)):
			return b[1]
	return ""


## The title's buttons: [rect, id, label] (no key letters here: Space, W
## and R still work).
func title_buttons() -> Array:
	var s := screen()
	var at := Vector2(s.x / 2.0, (s.y - 216.0) / 2.0)  # (the middle, and how far down)
	var out := [[Rect2(at + Vector2(-70, 70), Vector2(140, 30)), "cards", "CARDS"],
		[Rect2(at + Vector2(-45, 106), Vector2(90, 16)), "tutorial", "TUTORIAL"],
		[Rect2(at + Vector2(-45, 124), Vector2(90, 16)), "testing", "TESTING"],
		[Rect2(at + Vector2(-45, 142), Vector2(90, 16)), "weapons", "WEAPONS"]]
	if not OS.has_feature("mobile"):
		out.append([Rect2(at + Vector2(-45, 160), Vector2(90, 16)), "raptor", "THE RAPTOR"])
	out.append([Rect2(at + Vector2(-45, 178), Vector2(90, 16)), "settings", "SETTINGS"])
	out.append([Rect2(s.x - 128, s.y - 26, 124, 20), "update", update_label()])
	return out


## TESTING, before it starts: its toggles, START and BACK.
func test_buttons() -> Array:
	var s := screen()
	var at := Vector2(s.x / 2.0 - 70.0, (s.y - 216.0) / 2.0)
	return [[Rect2(at + Vector2(0, 50), Vector2(140, 18)), "test:health", "ENDLESS HEALTH"],
		[Rect2(at + Vector2(0, 72), Vector2(140, 18)), "test:stamina", "ENDLESS STAMINA"],
		[Rect2(at + Vector2(0, 94), Vector2(140, 18)), "test:cards", "FULL CARD SELECT"],
		[Rect2(at + Vector2(0, 116), Vector2(140, 18)), "test:class", "CLASS: " + Acts.CLASSES[klass]["name"]],
		[Rect2(at + Vector2(0, 144), Vector2(140, 30)), "test:start", "START"],
		[Rect2(8, s.y - 24, 64, 18), "back", "BACK" if not show_keys() else "ESC BACK"]]


## He's died on a run (not the tutorial): the summary and its buttons.
func summed() -> bool:
	return duel is CardDuel and tutorial == null and duel.result == "lose"


## The summary's buttons: RETRY (a new run as the same class), CLASS SELECT, MAIN MENU.
func end_buttons() -> Array:
	var x := VIEW.get_center().x - 60.0
	var y := VIEW.position.y + VIEW.size.y / 2.0 + 22.0
	var keys := show_keys()
	return [[Rect2(x, y, 120, 20), "end:retry", "SPACE RETRY" if keys else "RETRY"],
		[Rect2(x, y + 24, 120, 16), "end:class", "C CLASS SELECT" if keys else "CLASS SELECT"],
		[Rect2(x, y + 44, 120, 16), "end:title", "ESC MAIN MENU" if keys else "MAIN MENU"]]


## The class pick before a run: a button for each class, and BACK.
func class_buttons() -> Array:
	var s := screen()
	var at := Vector2(s.x / 2.0 - 70.0, (s.y - 216.0) / 2.0)
	var out := []
	var y := 60.0
	for k in Acts.CLASSES:
		out.append([Rect2(at + Vector2(0, y), Vector2(140, 30)), "class:" + k, Acts.CLASSES[k]["name"]])
		y += 38.0
	out.append([Rect2(8, s.y - 24, 64, 18), "back", "BACK" if not show_keys() else "ESC BACK"])
	return out


## The next class after k (TESTING's class button goes round them).
static func next_class(k: String) -> String:
	var ks := Acts.CLASSES.keys()
	return ks[(ks.find(k) + 1) % ks.size()]


## Whether TESTING toggle id is on.
func test_on(id: String) -> bool:
	match id:
		"test:health":
			return endless["health"]
		"test:stamina":
			return endless["stamina"]
		"test:cards":
			return test_cards
		"test:class":
			return true
	return false


## The day bar's shown (and can be used).
func shows_day() -> bool:
	return duel != null and duel.day != null and testing and day_bar_on


## TESTING with FULL CARD SELECT: any one card picked from a list.
func picks() -> bool:
	return testing and test_cards


func _hit(list: Array, p: Vector2) -> String:
	for b in list:
		if Rect2(b[0]).has_point(p):
			return b[1]
	return ""


## The time of day set to where p is along the bar.
func _set_day(p: Vector2) -> void:
	day_runs = false
	day_t = clampf((p.x - DAY_TRACK.position.x) / DAY_TRACK.size.x, 0.0, 0.999)
	duel.time = day_t


## Off the title: into the card fight, or the weapons' gear screen.
func _start(with_cards: bool, to_test := false) -> void:
	cards = with_cards
	testing = to_test
	if cards:
		begin()
	else:
		mode = "gear"


func _press(p: Vector2) -> void:
	var was_ready := flask_ready
	flask_ready = false
	if settings_open:
		_settings_tap(_hit(settings_buttons(), p))
		return
	if mode == "title":
		match _hit(title_buttons(), p):
			"settings":
				open_settings()
			"update":
				_update_tap()
			"raptor":
				_to_raptor()
			"cards":
				mode = "class"
			"tutorial":
				tutorial = Tutorial.new()
				_start(true)
			"testing":
				mode = "test"
			"weapons":
				_start(false)
		return
	if mode == "class":
		var c := _hit(class_buttons(), p)
		if c.begins_with("class:"):
			klass = c.trim_prefix("class:")
			_start(true)
		elif c == "back":
			mode = "title"
		return
	if mode == "test":
		match _hit(test_buttons(), p):
			"test:health":
				endless["health"] = not endless["health"]
			"test:stamina":
				endless["stamina"] = not endless["stamina"]
			"test:cards":
				test_cards = not test_cards
			"test:class":
				klass = next_class(klass)
			"test:start":
				_start(true, true)
			"back":
				mode = "title"
		return
	if mode == "gear":
		if touch:
			hover = p
		if LIST.has_point(p):
			pressed_at = p  # an item's tapped when let go, unless it's dragged
			dragged = false
			return
		var g := gear_hit(p)
		if g.begins_with("slot:"):
			slot = g.trim_prefix("slot:")
		match g:
			"fight":
				begin()
			"back":
				_to_title()
		return
	if offering() and duel.result == "":
		_offer_tap(_hit(offer_buttons(), p))
		return
	if not cut() and not pad_held and pad_event(p, "down"):
		return  # (LANDSCAPE: then it's a held MOVE, let go as one)
	if shows_day() and DAY_BAR.has_point(p):
		if p.x < DAY_BAR.position.x + DAY_BUTTON:
			day_runs = not day_runs
		else:
			held = "day"  # dragging it, until let go
			_set_day(p)
		return
	if duel.result != "":
		if not summed():
			begin()
			return
		match _hit(end_buttons(), p):
			"end:retry":
				begin()
			"end:class":
				_to_title()
				mode = "class"
			"end:title":
				_to_title()
		return
	if _pick_tap(p):
		return
	if menu != "":
		var m := _hit(menu_buttons(), p)
		var was := menu
		menu = ""
		if _hit(buttons(), p) == was:
			return  # just closed
		if m != "":
			if duel.spec(m).has("reload") or duel.spec(m).has("change"):
				act(m, duel.hero.pos)
			else:
				tool = m
				aimed = false
			return
		if _hit(buttons(), p) == "hand:" + was:
			return  # its button again: just closed
	if _hit(buttons(), p) == "confirm":
		if not _draw_bow(hover):
			_do_aimed()  # (before the cards: the picked one, longer, can reach it)
		return
	var tg := _hit(toggle_buttons(), p)
	if tg != "":
		toggle(tg)
		return
	var c := _hit(card_buttons(), p)
	if c != "":
		_card(c)
		return
	var b := _hit(buttons(), p)
	if b == "" and VIEW.has_point(p):
		if tool == "move" and (walk in ["hold", "pad"] or walk in STICKS) and not picking and not pad_held:
			pressed_at = p  # steering until let go
			hover = p
			held = "walk"
			_steer()
		elif _draw_bow(p):
			pass
		elif touch:
			pressed_at = p  # a tap, or a drag to look around (or held: HOLD TO CONFIRM)
			pressed_t = clock
			dragged = false
		else:
			_tap_view(p)
		return
	if b.begins_with("hand:"):
		menu = b.trim_prefix("hand:")
	elif b == "back":
		_to_title()
	elif b == "wait":
		held = "wait"
		_wait()
	elif b == "flask":
		_flask(was_ready)
	elif b == "turn back":
		act("turn back", duel.hero.pos)
	elif b == "new hand":
		_new_hand()
	elif b == "move" and tool == "move":
		duel.toggle_run()  # MOVE again: RUN, or WALK
	elif b == "settings":
		open_settings()
	elif b == "tut:next":
		if tutorial.step_k() == "end":
			_to_title()
		else:
			tutorial.next(duel)
	elif b.begins_with("tutspell:"):
		tutorial.pick_spell(duel, b.trim_prefix("tutspell:"))
	elif b.begins_with("tutwalk:"):
		_set_walk(b.trim_prefix("tutwalk:"))
	elif b == "confirm":
		# (the bow: drawn while it's held, shot when let go)
		if not _draw_bow(hover):
			_do_aimed()
	elif b != "":
		tool = b
		aimed = false


## Does the aimed tool where it's aimed: now, or (he's busy, or between
## steps) as soon as he can (wanted).
func _do_aimed() -> void:
	wanted = {}
	if act(tool_k(), aim()):
		aimed = false
	elif duel.result == "" and (u < 1.0 or not duel.hero.idle()):
		wanted = {"k": tool_k(), "at": aim(), "t": WANT_T}


## HOLD TO CONFIRM can do what's picked (a tool to aim; not MOVE, not the
## bow's draw, not while picking what to lock on to).
func holds_to_confirm() -> bool:
	return mode == "duel" and duel != null and tool != "move" and not picking and not (cards and (duel as CardDuel).draws_bow(tool)) \
		and duel.result == "" and not offering()


## Pressed on the view at p with the bow's shot picked: he draws it until
## it's let go (on the phone, pressed where it's aimed, or locked on).
func _draw_bow(p: Vector2) -> bool:
	if not cards or picking or not (duel as CardDuel).draws_bow(tool):
		return false
	if touch and not (aimed and (duel.target != null or p.distance_to(hover) <= SAME_TAP)):
		return false
	hover = p
	(duel as CardDuel).drawing = true
	held = "draw"
	if not act(tool, aim()):
		(duel as CardDuel).drawing = false
		held = ""
	return true


## A tap (click) on the view at screen point p: picking LOCK's enemy, or the
## tool (on the phone: the first tap aims, a second on the same spot does
## it).
func _tap_view(p: Vector2) -> void:
	if picking:
		var e := duel.enemy_at(to_world(p), 8.0 if touch else 4.0)
		if e != null:
			duel.target = e
			picking = false
		return  # (anywhere else: still picking)
	if not touch:
		act(tool_k(), to_world(p))
	elif duel.target != null and duel.auto_aims(tool):
		# Locked on: tap once to see it, again (anywhere) to do it.
		if not aimed:
			hover = p
			aimed = true
		else:
			_do_aimed()
	elif aimed and p.distance_to(hover) <= SAME_TAP:
		_do_aimed()
	else:
		hover = p
		aimed = true


func _key(k: int, echo: bool) -> void:
	if settings_open:
		if k == KEY_ESCAPE and not echo:
			settings_open = false
		return
	if mode == "title":
		if echo:
			return
		if k == KEY_SPACE or k == KEY_ENTER:
			mode = "class"
		elif k == KEY_W:
			_start(false)
		elif k == KEY_R:
			_to_raptor()
		return
	if mode == "class":
		if echo:
			return
		var ks := Acts.CLASSES.keys()
		if k == KEY_ESCAPE:
			mode = "title"
		elif k == KEY_SPACE or k == KEY_ENTER:
			_start(true)
		elif k == KEY_UP or k == KEY_W:
			klass = ks[(ks.find(klass) + ks.size() - 1) % ks.size()]
		elif k == KEY_DOWN or k == KEY_S:
			klass = next_class(klass)
		return
	if mode == "test":
		if k == KEY_ESCAPE and not echo:
			mode = "title"
		elif (k == KEY_SPACE or k == KEY_ENTER) and not echo:
			_start(true, true)
		return
	if mode == "gear":
		if echo:
			return
		if k == KEY_SPACE or k == KEY_ENTER:
			begin()
		elif k == KEY_ESCAPE:
			_to_title()
		return
	if k == KEY_ESCAPE and not echo:
		if menu != "":
			menu = ""
		elif pick_open:
			pick_open = false
		else:
			_to_title()
		return
	if duel.result != "":
		if (k == KEY_SPACE or k == KEY_ENTER) and not echo:
			begin()
		elif k == KEY_C and not echo and summed():
			_to_title()
			mode = "class"
		return
	if offering():
		if echo:
			return
		if k == KEY_S:
			_offer_tap("skip")
		elif k >= KEY_1 and k <= KEY_9:
			_offer_tap("offer:%d" % (k - KEY_1))
		return
	if cards and k != KEY_SPACE:
		if not echo:
			_card_key(k)
		return
	if TOGGLE_KEYS.has(k) and not echo:
		toggle(TOGGLES[TOGGLE_KEYS.find(k)][1])
	elif KEYS.has(k) and not echo:
		var t: String = TOOLS[KEYS.find(k)][1]
		if t == "flask":
			act("flask", duel.hero.pos)
		elif t.begins_with("hand:"):
			var h := _hand_key(t.trim_prefix("hand:"))
			menu = "" if menu == h else h
		elif t == "move" and tool == "move":
			duel.toggle_run()
		else:
			tool = t
			menu = ""
	elif k == KEY_SPACE and not echo:
		held = "wait"  # until it's let go
		_wait()


## FLASK pressed: readied, or (readied already) drunk.
func _flask(was_ready: bool) -> void:
	if not cards or was_ready:
		flask_ready = false
		act("flask", duel.hero.pos)
	elif (duel as CardDuel).bites > 0:
		flask_ready = true


## A key, with cards.
func _card_key(k: int) -> void:
	var d: CardDuel = duel
	if CARD_KEYS.get(k, "") != "flask":
		flask_ready = false
	if CARD_KEYS.has(k):
		var t: String = CARD_KEYS[k]
		if t == "right:light":
			t = _light_tool()
		if t == "flask":
			_flask(flask_ready)
		elif t == "move" and tool == "move":
			duel.toggle_run()
		else:
			tool = t
			menu = ""
	elif k >= KEY_1 and k <= KEY_9 and k - KEY_1 < d.hand().size():
		_card(d.hand_key(d.hand()[k - KEY_1]))
	elif k == KEY_N:
		_new_hand()
	elif k == KEY_V:
		if not d.weapon.is_empty():
			tool = "right:throw"
		elif d.shifted():
			act("turn back", duel.hero.pos)
			aimed = false
			menu = ""
	elif not d.flame.is_empty() and k in [KEY_F, KEY_G]:
		_card("flame:throw" if k == KEY_F else "flame:blade")
	elif TOGGLE_KEYS.has(k):
		toggle(TOGGLES[TOGGLE_KEYS.find(k)][1])


func _new_hand() -> void:
	if u >= 1.0 and (duel as CardDuel).new_hand():
		front = -1


func _wait() -> void:
	if act("wait", duel.hero.pos):
		waited_at = clock


## The hero does this, if free (once the last step has finished showing).
func act(k: String, at: Vector2) -> bool:
	if u < 1.0:
		return false
	step_t = STEP_T
	var ok := duel.plan(k, at)
	if ok:
		homing = not looking
		if duel.mid_cast() and k.begins_with("card:"):
			tool = "move"  # (a tap on the ground walks; another tool would stop the cast)
			aimed = false
		if not duel.hero.idle():  # (an instant card takes no step)
			_step()
	return ok


# ---------------------------------------------------------------- updates

func _check_update() -> void:
	if http == null:
		http = HTTPRequest.new()
		http.timeout = 20.0  # a stalled check fails (and can be tapped again)
		add_child(http)
		http.request_completed.connect(_on_release)
	update_state = "checking"
	if http.request(Update.API, ["User-Agent: Pack-hero", "Accept: application/vnd.github+json"]) != OK:
		update_state = "failed"


func _on_release(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	var rel := {}
	if result == HTTPRequest.RESULT_SUCCESS and code == 200:
		rel = Update.read_release(body.get_string_from_utf8())
	if rel.is_empty():
		update_state = "failed"
		return
	update_tag = rel.tag
	update_url = rel.url
	update_page = rel.page
	update_state = "new" if Update.newer(update_tag, Update.current()) else "latest"
	if update_state == "latest" and update_asked:
		update_note = 2.0
	update_asked = false


## Download the new APK in the game, then hand it to Android's installer.
func _download_update() -> void:
	if download == null:
		download = HTTPRequest.new()
		download.use_threads = true
		download.download_file = Update.APK
		add_child(download)
		download.request_completed.connect(_on_downloaded)
	update_state = "downloading"
	if download.request(update_url, ["User-Agent: Pack-hero"]) != OK:
		update_state = "download_failed"


func _on_downloaded(result: int, code: int, _headers: PackedStringArray, _body: PackedByteArray) -> void:
	if result != HTTPRequest.RESULT_SUCCESS or code != 200 or not FileAccess.file_exists(Update.APK):
		update_state = "download_failed"
		return
	update_state = "ready"
	Update.install()


func update_label() -> String:
	match update_state:
		"checking":
			return "CHECKING..."
		"latest":
			return "NO NEW VERSION" if update_note > 0.0 else "CHECK FOR UPDATES"
		"new":
			return "UPDATE TO " + update_tag
		"downloading":
			var size := download.get_body_size()
			if size > 0:
				return "DOWNLOADING %d" % (100 * download.get_downloaded_bytes() / size)
			return "DOWNLOADING..."
		"ready":
			return "INSTALL " + update_tag
		"download_failed":
			return "FAILED. RETRY"
	return "CHECK FOR UPDATES"


func _update_tap() -> void:
	match update_state:
		"new", "download_failed":
			if OS.get_name() == "Android":
				_download_update()
			else:
				OS.shell_open(update_page)
		"ready":
			Update.install()
		"checking", "downloading":
			pass
		_:
			update_asked = true
			_check_update()
