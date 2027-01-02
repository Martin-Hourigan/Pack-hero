class_name Acts
extends RefCounted
## Every number in the game.
## Beats: one beat = everyone's part once, the leader first.
## Distances are in pixels; the old hex was 16 px across, so 16 px here is
## "one hex" in the hex version.

## The units. hp, body: circles along its facing [ahead px, radius] (the
## raptor: head, chest, hips; the tail's tip doesn't count), and how they're
## drawn (art, scale).
const UNITS := {
	"leader": {"label": "GREAT SKREEL", "hp": 100, "body": [[12.0, 6.0], [2.0, 7.0], [-9.0, 6.0]],
		"art": "res://art/raptor.rig.json", "scale": 0.8},
	"sword": {"label": "SWORD", "hp": 60, "body": [[0.0, 4.0]], "art": "res://art/hunter.rig.json", "scale": 1.3},
	"bow": {"label": "BOW", "hp": 40, "body": [[0.0, 4.0]], "art": "res://art/hunter.rig.json", "scale": 1.3},
}

## The leader's actions. Beats each takes are in its steps (battle.gd).
## `cool`: beats after it ends before it can be used again.
## Every hit of the leader's pushes the hunter `push` px straight away from
## the part of it that hit (PUSH if the attack doesn't say).
const PUSH := 4.0
## When the damage the leader has taken since its last stagger goes over
## `at` of its health, it's staggered: pushed `push` px away from the hitter,
## what it was doing stops, and it loses its next beat.
const STAGGER := {"at": 0.6, "push": 8.0}
const LEADER := {
	"move": {"label": "MOVE", "speed": 16.0},  # px a beat, straight at the point; stops when a hunter starts a new attack
	# wind 1, bite 1: jaws of radius r, `reach` px ahead, aimed anywhere within `turn` of ahead.
	# Aimed to a side, the jaws sweep round from ahead to there, turning it.
	"bite": {"label": "BITE", "dmg": 18, "push": 4.0, "reach": 22.0, "r": 7.0, "turn": PI / 3.0},
	# ahead: wind 1, jump + slam an oval just over its body round where it lands:
	# `long` px along it by `wide` across (its body is 33 by 14).
	# behind: a hop, 1 beat. Lands min..reach px away, within `turn` of straight ahead / behind.
	"leap": {"label": "LEAP", "cool": 3, "dmg": 14, "push": 8.0, "min": 24.0, "reach": 32.0, "turn": PI / 6.0, "long": 42.0, "wide": 24.0},
	# wind 1, then a half turn on the spot: the tail sweeps round the side the
	# mouse is on, from behind to ahead (a half ring, r_in..r_out px out from
	# its legs: the hips to the tail's tip), and it ends up facing back.
	"whip": {"label": "WHIP", "dmg": 14, "r_in": 12.0, "r_out": 34.0},
	# wind 1, then a shove out to one side: it moves `move` px that way and
	# hits a box from its side `out` px out, `long` px along its body; hunters
	# hit go `push` px straight out. Aimed to the side the mouse is on,
	# turning up to `turn` from straight out.
	"hip": {"label": "HIP", "cool": 3, "dmg": 12, "push": 16.0, "move": 8.0, "out": 24.0, "long": 48.0, "side": 7.0, "turn": PI / 9.0},
	# wind 1, then two swipes straight ahead, one a beat, that can't be
	# stopped: each steps `step` px forward and hits a patch of radius r
	# `reach` px ahead of its legs, pushing hunters `step` px on ahead.
	"arms": {"label": "ARMS", "cool": 4, "dmg": 8, "step": 16.0, "reach": 22.0, "r": 8.0},
	# Unlocked by the second aspect level (any aspects). wind 1 (turning to
	# where it's aimed), then it stops: you can turn it up to `turn` more
	# either way. wind 1, then it runs `long` px straight in one beat. Its
	# path, `w` wide, hits every hunter on it once, pushing them `push` px
	# out to the side.
	"charge": {"label": "CHARGE", "cool": 4, "dmg": 16, "push": 16.0, "long": 84.0, "w": 14.0,
		"turn": PI / 6.0, "unlock": 2},
	"wait": {"label": "WAIT"},
}

## wind 2, slash, back 1. Walks `speed` px a beat. The slash is where the
## blade sweeps: from the hand (`hand`, in its body: ahead, right),
## the blade's length r (the art's 20 px x its 1.3 scale), `arc` either side
## of where it aims. The view swings the drawn sword through the same arc.
const SWORD := {"slash": 16, "wind": 2, "hand": Vector2(1.3, 3.9), "r": 26.0, "arc": 1.4, "speed": 16.0}
## wind 2, shoots a line `reach` long and `w` wide; keeps near..far away.
const BOW := {"shot": 12, "wind": 2, "reach": 96.0, "w": 5.0, "near": 32.0, "far": 80.0, "speed": 16.0}

## The arena: where bodies can stand (px).
const ARENA := Rect2(12, 12, 360, 158)

## The map: one space, its areas joined by halls (px). areas: the rooms
## (Rect2s); halls: the corridors between them; anything else is wall.
## doors: one a hall, {rect, boss}: closed until the hero walks into one;
## the boss door shuts behind him once he's in the boss area (areas[boss])
## and stays shut while the knight lives. starts: where the hero begins in
## each area (the run starts in the first). pillars: Rect2s that block
## walking, shots and sight. shrubs: Rect2s you can walk through that hide
## what's in them (shots go through). low walls: Rect2s that block walking
## (shots go over). Both: see LOW_SHADOW. LIGHT: dark: true for a map
## lit only by its lights (else it's all lit); sun: an Acts.SUNS key
## instead (outside); lights: {k (Acts.LIGHTS), at}. foes: {k (Acts.FOES), at, a (facing; left if
## not said), patrol (points it walks round, waiting at each; none: it
## stands at its post), light (what it carries: LIGHTS; a lantern if not
## said), holds (it never leaves its post to come for him)}.
## DAYLIGHT (daylight.gd): outside: which areas have no roof (the rest do);
## trees: {at (the trunk's middle), r (the canopy's)}: the trunk blocks like
## a pillar, the canopy only throws shade; skylights: Rect2s, holes in the
## roof; windows: {at (its top end, on the wall), len, side (the wall it's
## in: "east" or "west"), doorway (down to the ground)}. All PLACEHOLDER.
## chests: where they stand (their middles): with cards, each holds a
## choice of cards (as a cleared room's; none on the map for now).
## elite: the area that's the elite room (RUN).
const MAP := {
	"areas": [Rect2(-160, 0, 520, 200), Rect2(420, 0, 420, 260), Rect2(400, 320, 460, 320), Rect2(0, 380, 360, 200)],
	"halls": [Rect2(360, 80, 60, 40), Rect2(608, 260, 40, 60), Rect2(360, 460, 40, 40)],
	"doors": [{"rect": Rect2(384, 80, 8, 40)}, {"rect": Rect2(608, 284, 40, 8)},
		{"rect": Rect2(376, 460, 8, 40), "boss": true}],
	"boss": 3,
	"starts": [Vector2(-136, 100), Vector2(444, 100), Vector2(630, 344), Vector2(340, 480)],
	# The last six: the archer's little room in the first area, its arrow slit
	# (a low wall) in the west side, its way in on the east.
	"pillars": [Rect2(600, 100, 40, 60), Rect2(520, 460, 36, 36), Rect2(700, 380, 36, 80),
		Rect2(284, 132, 48, 4), Rect2(284, 176, 48, 4), Rect2(284, 136, 4, 12), Rect2(284, 160, 4, 16),
		Rect2(328, 136, 4, 8), Rect2(328, 168, 4, 8)],
	"shrubs": [Rect2(136, 40, 38, 30), Rect2(170, 52, 30, 26)],
	"low walls": [Rect2(20, 108, 8, 40), Rect2(100, 92, 8, 40), Rect2(180, 128, 8, 40), Rect2(284, 148, 4, 12), Rect2(680, 60, 8, 40), Rect2(580, 360, 8, 40), Rect2(760, 500, 40, 8)],
	"outside": [0],
	# Trees along the top of the first area: shade most of the way to the
	# first enemies.
	"trees": [{"at": Vector2(-96, 44), "r": 24.0}, {"at": Vector2(-48, 160), "r": 26.0}, {"at": Vector2(12, 42), "r": 26.0},
		{"at": Vector2(46, 46), "r": 26.0}, {"at": Vector2(80, 44), "r": 26.0}, {"at": Vector2(118, 46), "r": 27.0},
		{"at": Vector2(112, 160), "r": 26.0}, {"at": Vector2(184, 42), "r": 26.0}, {"at": Vector2(216, 36), "r": 24.0},
		{"at": Vector2(300, 30), "r": 22.0}],
	"skylights": [Rect2(484, 56, 56, 48), Rect2(660, 188, 48, 36), Rect2(560, 530, 64, 48), Rect2(140, 448, 80, 64)],
	"windows": [{"at": Vector2(360, 80), "len": 40, "side": "west", "doorway": true},
		{"at": Vector2(420, 176), "len": 40, "side": "west"}, {"at": Vector2(840, 24), "len": 36, "side": "east"},
		{"at": Vector2(840, 184), "len": 40, "side": "east"},
		{"at": Vector2(400, 344), "len": 40, "side": "west"}, {"at": Vector2(860, 420), "len": 40, "side": "east"},
		{"at": Vector2(0, 396), "len": 36, "side": "west"}, {"at": Vector2(0, 524), "len": 36, "side": "west"},
		{"at": Vector2(360, 396), "len": 36, "side": "east"}, {"at": Vector2(360, 524), "len": 36, "side": "east"}],
	"dark": true,
	# A torch either side of each door, on the side you come to it from;
	# a campfire in the second area.
	"lights": [{"k": "torch", "at": Vector2(356, 74)}, {"k": "torch", "at": Vector2(356, 126)},
		{"k": "torch", "at": Vector2(602, 256)}, {"k": "torch", "at": Vector2(654, 256)},
		{"k": "torch", "at": Vector2(404, 454)}, {"k": "torch", "at": Vector2(404, 506)},
		{"k": "campfire", "at": Vector2(700, 140)}],
	"elite": 1,
	"foes": [{"k": "soldier", "at": Vector2(250, 70), "light": "torch"}, {"k": "soldier", "at": Vector2(270, 140)},
		{"k": "soldier", "at": Vector2(720, 80)}, {"k": "spearman", "at": Vector2(740, 200)},
		{"k": "archer", "at": Vector2(810, 140)},
		{"k": "soldier", "at": Vector2(600, 400), "light": "torch", "patrol": [Vector2(600, 400), Vector2(460, 400), Vector2(460, 520)]},
		{"k": "soldier", "at": Vector2(640, 570), "patrol": [Vector2(640, 570), Vector2(480, 600)]},
		{"k": "spearman", "at": Vector2(780, 550)}, {"k": "archer", "at": Vector2(820, 360)},
		{"k": "knight", "at": Vector2(260, 480), "a": 0.0},
		{"k": "archer", "at": Vector2(296, 154), "holds": true},
		{"k": "soldier", "at": Vector2(700, 210), "a": -PI / 2.0},
		{"k": "soldier", "at": Vector2(440, 480), "a": 0.0}],
}
## An enemy comes for the hero once it sees him within this (px; or once
## hit). PLACEHOLDER.
const AGGRO := 200.0
## An enemy sees only within this cone ahead of it (degrees across)...
## PLACEHOLDER.
const CONE := 180.0
## ...but notices him this near (px) all round, unless he's crouching.
## PLACEHOLDER.
const NEAR_SENSE := 24.0
## An enemy that spots him, or is hit before it has, yells: every enemy
## within this (px; not through walls or closed doors) knows where he is
## too. PLACEHOLDER.
const YELL := 160.0
## Walking its patrol, back to its post, or going to look at a medium
## sound: this much of its walk. PLACEHOLDER.
const CALM_WALK := 0.5
## Steps an enemy looks where it heard him (there, or turned to it) before
## going back to its post or patrol. PLACEHOLDER.
const LOOK_STEPS := 6
## Steps an enemy waits at each point of its patrol. PLACEHOLDER.
const PATROL_WAIT := 4
## FROM BEHIND: the hero's melee hit landing within `behind` degrees of
## straight behind an enemy does `bonus` more; if it hadn't noticed him,
## `sneak` more on top. PLACEHOLDER.
const FROM_BEHIND := {"behind": 45.0, "bonus": 0.25, "sneak": 0.25}
## BACKSTAB: in a melee hand's menu while he's within `reach` px of a
## humanoid enemy, FROM BEHIND, that hasn't noticed him. It can't be
## stopped once started: the enemy's held from the start; the stab does
## `times` the item's LIGHT damage (plus the item's "backstab"), then both
## hold still for `hold` steps. Started crouching, he stays crouched.
## PLACEHOLDER.
const BACKSTAB := {"reach": 16.0, "times": 2.0, "hold": 4}
## SHRUB FIRE: fire touching a shrub dries it out; after `dry` steps of it
## (all told) it catches, and an unlit shrub's drying wears off at `wear` a
## step. Burning, it sets anyone in it alight and dries what it touches;
## after `burn` steps it's gone. Shrubs only grow outside (map "outside").
## PLACEHOLDER.
const SHRUB_FIRE := {"dry": 43, "wear": 0.5, "burn": 43}
## From in a shrub you see only this far (px). PLACEHOLDER.
const SHRUB_SIGHT := 40.0
## Standing, you see over shrubs and low walls, but someone crouching (or
## low) just past one is hidden: within this of it (px, past the body).
## Crouching, they block your sight like a wall. PLACEHOLDER.
const LOW_SHADOW := 8.0
## SOUND: the hero doing anything but waiting makes noise (his items' noise
## added up; walking adds HERO "walk_noise", running "run_noise" too;
## crouching, his steps make none and the rest is halved) that reaches
## that many px. The outer
## NOISE_BAND px of it are low (an enemy turns to it), the next NOISE_BAND
## in medium (it walks over to look, at CALM_WALK), anything nearer loud
## (it goes over at its full walk); either way it first turns and looks
## for HEAR_LOOK steps. Hearing never spots him: only sight.
## Walls and closed doors stop it. PLACEHOLDER.
const NOISE_BAND := 30.0
const HEAR_LOOK := 3  # PLACEHOLDER
## Line of sight is worked out in squares this many px across.
const FOG := 4

## LIGHT: each square is lit, dim or dark. A light: lit within `lit` px,
## dim out to `dim` px; walls, pillars and closed doors throw shadows.
## Every enemy carries a lantern, or the light its MAP foes entry says.
## flame: it's an open flame, this many px round: what's grown or poisoned
## that it touches catches fire (card_duel.gd _burn). solid: nobody walks
## through it, a square this many px across. PLACEHOLDER.
const LIGHTS := {
	"torch": {"lit": 24.0, "dim": 56.0, "flame": 3.0},
	"campfire": {"lit": 40.0, "dim": 88.0, "flame": 7.0, "solid": 12.0},
	"lantern": {"lit": 12.0, "dim": 32.0},
	"spill": {"lit": 18.0, "dim": 44.0, "flame": 6.0},  # a lantern's, broken
	"flame": {"lit": 16.0, "dim": 40.0},  # the one in the druid's hand (and a fire strike's, as it strikes)
	"breath": {"lit": 26.0, "dim": 56.0},  # SHIFT DRAKE's fire breath, at its start (dying down with it)
	"none": {"lit": 0.0, "dim": 0.0},  # (the training dummy)
}
## A dead enemy's light, dropped. A lantern: `breaks` of them (of 1) break
## when they land (`lands` steps), a spill of burning oil (an open flame)
## for `spill` steps, then it's out; the rest burn on for good. A torch
## burns for `full` steps, then dies down over `fade` more. PLACEHOLDER.
const DROPPED := {"breaks": 0.5, "lands": 4, "spill": 14, "full": 200, "fade": 100}
## s an enemy takes to fall over, and one that falls to pieces; s more
## before a cleared room's reward comes up. PLACEHOLDER.
const FALL := {"over": 0.35, "pieces": 0.6, "then": 0.35}
## The words in the middle when the elite room's cleared, or the boss is
## dead: s they take to come up, stay and fade away. PLACEHOLDER.
const SLAIN := {"elite": "ELITE SLAIN", "boss": "BOSS SLAIN", "in": 0.25, "stay": 1.4, "out": 0.8}
## Outside, the sun: all lit, but walls, pillars and closed doors throw a
## shadow (dim) `len` px long away from where it is (`from`, degrees: 0 =
## east, 90 = south). Overhead, no shadows (trees will, later).
## PLACEHOLDER.
const SUNS := {
	"noon": {"from": 0.0, "len": 0.0},
	"morning": {"from": 0.0, "len": 24.0},
	"evening": {"from": 180.0, "len": 24.0},
}
## DAYLIGHT. length: s a whole day takes; start: the time a fight starts
## (0 midnight, 0.25 sunrise, 0.5 noon, 0.75 sunset). Heights, px: wall
## (and pillars, doors, trunks), low (low walls, shrubs), canopy, roof; a
## window's sill and top. longest: the most a shadow stretches for each px
## up; dawn: how far up the sun is (of 1) when it's full day; soft: px a
## shadow's edge blurs over; glow: px round an opening that's dim by day;
## person: how tall someone's shadow is. PLACEHOLDER.
const DAY := {"length": 100.0, "start": 0.2, "wall": 28.0, "low": 8.0, "canopy": 36.0, "roof": 32.0, "sill": 8.0, "top": 26.0,
	"longest": 5.0, "dawn": 0.3, "soft": 4.0, "glow": 20.0, "person": 9.0}
const TRUNK := 8.0  # px across a tree's trunk
## Someone dim is seen only within DIM_SIGHT px, dark within DARK_SIGHT
## (lit: as far as the one looking sees). The same for everyone, and for
## the ground: he sees dim ground only that near, dark ground only that near.
## PLACEHOLDER.
const DIM_SIGHT := 80.0
const DARK_SIGHT := 40.0

# ---------------------------------------------------------------- levels
## A won fight is a level. Every level you pick a stat; every third level,
## an aspect level too. What a stat point gives is a placeholder.
const STATS := {
	"strength": {"label": "STRENGTH", "say": "BITE +3  OTHER ATTACKS +2"},
	"speed": {"label": "SPEED", "say": "WALK +2 PX A BEAT"},
	"defense": {"label": "DEFENSE", "say": "EVERY HIT ON YOU -2"},
}
const STR_BITE := 3
const STR_OTHER := 2
const SPEED_PX := 2.0
const DEF_CUT := 2
const ASPECT_EVERY := 3  # levels between aspect picks
const ASPECT_MAX := 3  # levels an aspect has
## The aspects. What each level does comes later (PLAN.md).
const ASPECTS := {
	"blades": {"label": "BLADES", "col": "#b9c4c9"},
	"blunt": {"label": "BLUNT", "col": "#b39a72"},
}

## BLADES, level by level (PLAN.md). Every attack it changes bleeds, on its
## bladed part. Numbers are placeholders.
## 1: the arm combo is three slashes, each reaching `reach` px, the last a
## patch of radius `last_r` for `last_dmg`; the tail whip gets a CLAW on the
## other side, sweeping a half ring r_in..r_out px out from its legs.
## 2: the charge's path is `charge_w` px wider, and it bleeds.
const BLADES := {"reach": 26.0, "last_r": 12.0, "last_dmg": 14, "charge_w": 8.0,
	"claw": {"dmg": 8, "r_in": 8.0, "r_out": 20.0}}
## Bleed: `hits` bleeding hits start it (and start it again, from the top);
## it lasts `beats` beats, `move` damage a beat the hunter moves and `attack`
## for each attack it makes.
const BLEED := {"hits": 2, "beats": 8, "move": 1, "attack": 2}

# ---------------------------------------------------------------- the hero and the knight
## The duel (duel.gd): you are the HERO against the big KNIGHT. Time goes in
## STEPS, everyone together; an attack is a clip on its puppet, one frame a
## step: a wind-up, the swing, then a way back. The blade hits where the
## puppet's blade actually is, swept between steps. All numbers PLACEHOLDER.
const DUEL_UNITS := {
	"hero": {"label": "HERO", "hp": 200, "body": [[0.0, 4.0]], "art": "res://art/hero.rig.json", "scale": 1.0},
	"druid": {"label": "DRUID", "hp": 200, "body": [[0.0, 4.0]], "art": "res://art/druid.rig.json", "scale": 1.0},
	"beetle": {"label": "BEETLE", "hp": 200, "body": [[0.0, 5.0]], "art": "res://art/beast.rig.json", "scale": 1.15, "low": true},
	"drake": {"label": "DRAKE", "hp": 200, "body": [[0.0, 5.0]], "art": "res://art/drake.rig.json", "scale": 1.0},  # (the druid, the full drake: his health)  # (the druid, SHIFT BEETLE: his health; low: hidden behind low walls and shrubs as if crouching)
	"knight": {"label": "KNIGHT", "hp": 600, "body": [[0.0, 8.0]], "art": "res://art/knight.rig.json", "scale": 1.0},
	"soldier": {"label": "SOLDIER", "hp": 60, "body": [[0.0, 4.5]], "art": "res://art/soldier.rig.json", "scale": 1.0},
	"spearman": {"label": "SPEARMAN", "hp": 70, "body": [[0.0, 4.5]], "art": "res://art/spearman.rig.json", "scale": 1.0},
	"archer": {"label": "ARCHER", "hp": 45, "body": [[0.0, 4.5]], "art": "res://art/archer.rig.json", "scale": 1.0},
	"dummy": {"label": "DUMMY", "hp": 500, "body": [[0.0, 4.5]], "art": "res://art/dummy.rig.json", "scale": 1.0},  # (the tutorial's: never hurt for good)
}
## Checks between one step and the next, so a fast blade can't skip past.
const SWEEP_CHECKS := 6
## An attack: its clip, steps of wind-up, swing and way back; `live`: the
## swing's steps (from 1) the blade hits on (the overhead only once it's
## low); `lunge`: px forward each swing step; `st`: the hero's stamina cost.
const HERO := {
	"walk": 4.0,  # px a step
	"crouch_walk": 2.0,  # px a step, crouching (PLACEHOLDER)
	# RUN: px a step, and the stamina each takes (none comes back meanwhile);
	# too little left, and he's walking again. With no enemy after him or in
	# sight it's free (and stamina comes back). PLACEHOLDER.
	"run": 8.0,
	"run_st": 4,
	"walk_noise": 45.0,  # px walking or rolling adds to how far he's heard (SOUND); crouching, nothing
	"run_noise": 45.0,  # and running, on top of that
	"stamina": 100,
	"stamina_back": 4,  # a step, when not attacking, rolling or drinking
	"guard_back": 2,  # instead, while GUARD is on
	"fruit": 1,  # FRUIT he starts with
	"bites": 2,  # bites a FRUIT has
	"bite": 60,  # % of his most health a bite gives back
	"drink": 3,  # steps a bite takes
	"fill": 7,  # steps that health comes back over, after the bite (half a second)
	"hurt": 2,  # steps lost when hit
	"hurt_push": 6.0,  # px pushed away from the knight when hit
	# 4 steps of `px`; hits miss on the first `safe` steps.
	"roll": {"clip": "roll", "steps": 4, "px": 8.0, "safe": 2, "st": 25},
}

## What's in the hero's hands at first, two slots a hand (the gear screen
## changes it); the first slot of each is held.
const HANDS := {"left": ["kite shield", "staff"], "right": ["longsword", "claymore"]}
## The gear screen's list: [heading, its items], top to bottom.
const GEAR := [
	["SWORDS", ["longsword", "claymore", "shortsword", "dagger"]],
	["SPEARS", ["pike"]],
	["SHIELDS", ["kite shield"]],
	["BOWS", ["bow", "greatbow", "crossbow"]],
	["STAVES", ["staff"]],
	["TRICK WEAPONS", ["quarterstaff", "greatspear"]],
]
## GEAR headings left off the gear screen for now (their items still work,
## and are still tested).
const GEAR_OFF := ["TRICK WEAPONS"]


## Every item on the gear screen, in its order.
static func gear_items() -> Array:
	var out := []
	for g in GEAR:
		out.append_array(g[1])
	return out
## Steps it takes to SWAP a hand to its other item, take an item in TWO
## HANDS or back to ONE HAND, and TRANSFORM a trick weapon.
const CHANGE := {"swap": 1, "two hands": 1, "one hand": 1, "transform": 1}

## Everything the hero can hold. hands: 1 (either hand) or 2 (both, only).
## key: its nodes' and clips' prefix in the hero's puppet (one-handed nodes
## end _r / _l; held in two hands its hold clip is key + "2_hold"). nodes:
## what's drawn when it's held. look: {node: part} it swaps in. blade: the
## node that hits. does: its hand's menu, in order. two: a one-handed
## item's menu held in two hands. trick: what TRANSFORM turns it into.
## noise: how loud it is (the hero's noise is what he holds added up).
## fill: the card mode's draw bar, what a LIGHT (or BACKSTAB, or a bow's
## shot) of it that hits adds (CARD_RULES "bar"; none said: 2).
## split: the hands its halves go in (an item of two one-handed ones).
## An attack: clip, then (the clip of its swing back, done when it's used
## again straight after), wind, swing, rec (steps), live (swing steps that hit),
## dmg, st (stamina), lunge (px a swing step). shot: SHOTS entry, fired on
## the first swing step. casts: a limit (spells). loaded: needs loading
## first (a crossbow). reload: steps. An item's backstab: added to its BACKSTAB's
## damage times (Acts.BACKSTAB's). block: arc (degrees in front where
## hits are stopped); cut: how much of a stopped hit still hurts. Anything
## but walking or waiting drops GUARD, unless "keeps guard" (and then,
## with GUARD up, it doesn't lunge).
const ITEMS := {
	"longsword": {"name": "LONGSWORD", "hands": 1, "noise": 15, "fill": 2, "key": "ls", "nodes": ["ls_hilt", "ls_blade"], "blade": "ls_blade", "does": {
		"light": {"clip": "ls_light", "then": "ls_back", "wind": 2, "swing": 4, "rec": 2, "live": [1, 2, 3, 4], "lunge": 2.5, "dmg": 30, "st": 20},
		"heavy": {"clip": "ls_heavy", "wind": 3, "swing": 5, "rec": 3, "live": [4, 5], "lunge": 3.5, "dmg": 55, "st": 35},
	}, "two": {
		"light": {"clip": "ls2_light", "then": "ls2_back", "wind": 2, "swing": 4, "rec": 2, "live": [1, 2, 3, 4], "lunge": 2.5, "dmg": 30, "st": 20},
		"heavy": {"clip": "ls2_heavy", "wind": 3, "swing": 5, "rec": 3, "live": [4, 5], "lunge": 3.5, "dmg": 55, "st": 35},
		"block": {"clip": "ls2_block", "block": 180.0, "cut": 0.5, "st": 0},
	}},
	# Nothing in that hand (the card mode's left one, until there's a card).
	"empty": {"name": "EMPTY", "hands": 1, "noise": 0, "key": "sh", "nodes": [], "does": {}},
	"kite shield": {"name": "KITE SHIELD", "hands": 1, "noise": 15, "key": "sh", "nodes": ["sh"], "does": {
		"block": {"clip": "sh_block", "block": 180.0, "st": 0, "arrows": true},  # (a weapon's block doesn't stop shots)
	}},
	# One-handed: about 1.5x the stamina and 0.7x the damage of two-handed.
	"claymore": {"name": "CLAYMORE", "hands": 1, "noise": 30, "fill": 3, "key": "cm", "nodes": ["cm_hilt", "cm_blade"], "blade": "cm_blade", "does": {
		"light": {"clip": "cm_light", "then": "cm_back", "wind": 2, "swing": 5, "rec": 2, "live": [1, 2, 3, 4, 5], "lunge": 2.5, "dmg": 35, "st": 45},
		"heavy": {"clip": "cm_heavy", "wind": 3, "swing": 5, "rec": 3, "live": [4, 5], "lunge": 3.5, "dmg": 63, "st": 68},
	}, "two": {
		"light": {"clip": "cm2_light", "then": "cm2_back", "wind": 2, "swing": 5, "rec": 2, "live": [1, 2, 3, 4, 5], "lunge": 2.5, "dmg": 50, "st": 30},
		"heavy": {"clip": "cm2_heavy", "wind": 3, "swing": 5, "rec": 3, "live": [4, 5], "lunge": 3.5, "dmg": 90, "st": 45},
		"block": {"clip": "cm2_block", "block": 180.0, "cut": 0.5, "st": 0},
	}},
	"bow": {"name": "BOW", "hands": 2, "noise": 5, "key": "bow", "nodes": ["bow", "bow_string", "arrow"], "does": {
		"arrow": {"clip": "bow_shot", "wind": 7, "swing": 1, "rec": 3, "shot": "arrow", "st": 15},
		"fire arrow": {"clip": "bow_shot", "wind": 7, "swing": 1, "rec": 3, "shot": "fire arrow", "st": 15, "parts": {"arrow": "arrow_fire"}},
		"heavy shot": {"clip": "bow_heavy", "wind": 9, "swing": 1, "rec": 3, "shot": "heavy arrow", "st": 30},
	}},
	# The druid's: LIGHT shoots it (held drawn, it hits harder: DRAW), HEAVY
	# swings it like a quarterstaff (the puppet's bow_swung, in its place):
	# push: px whoever it hits is knocked away; back: px he steps back each
	# step of its rec, safe from hits as in a ROLL.
	"druid bow": {"name": "OAKEN BOW", "hands": 2, "noise": 5, "fill": 2, "key": "bow", "nodes": ["bow", "bow_string", "arrow"], "blade": "bow_swung", "does": {
		"light": {"clip": "bow_heavy", "wind": 9, "swing": 1, "rec": 3, "shot": "heavy arrow", "st": 30},
		"heavy": {"clip": "qs_heavy", "wind": 2, "swing": 4, "rec": 2, "live": [1, 2, 3, 4], "dmg": 40, "st": 30, "push": 20.0, "back": 12.0},
	}},
	# A lighter one: two shots, each lighter and quicker to draw.
	"light bow": {"name": "LIGHT BOW", "hands": 2, "noise": 5, "fill": 1, "key": "bow", "nodes": ["bow", "bow_string", "arrow"], "blade": "bow_swung",
		"look": {"bow": "light_bow", "bow_swung": "light_bow_swung", "arrow": "light_arrow"}, "does": {
		"light": {"clip": "bow_shot", "wind": 7, "swing": 1, "rec": 3, "shot": "light arrow", "st": 15},
		"heavy": {"clip": "qs_heavy", "wind": 2, "swing": 4, "rec": 2, "live": [1, 2, 3, 4], "dmg": 40, "st": 30, "push": 20.0, "back": 12.0},
	}},
	# The farthest reach: slower to draw, harder hits.
	"greatbow": {"name": "GREATBOW", "hands": 2, "noise": 20, "key": "gb", "nodes": ["gb", "gb_string", "gb_arrow"], "does": {
		"arrow": {"clip": "gb_shot", "wind": 12, "swing": 1, "rec": 3, "shot": "great arrow", "st": 25},
		"heavy shot": {"clip": "gb_heavy", "wind": 14, "swing": 1, "rec": 4, "shot": "heavy great arrow", "st": 40},
	}},
	"crossbow": {"name": "CROSSBOW", "hands": 1, "noise": 15, "key": "xb", "nodes": ["xb", "xb_bolt"], "does": {
		"bolt": {"clip": "xb_shot", "wind": 1, "swing": 1, "rec": 1, "shot": "bolt", "st": 10, "loaded": true},
		"poison bolt": {"clip": "xb_shot", "wind": 1, "swing": 1, "rec": 1, "shot": "poison bolt", "st": 10, "loaded": true},
		"reload": {"clip": "xb_reload", "reload": 4, "st": 0},
	}},
	"staff": {"name": "STAFF", "hands": 1, "noise": 5, "key": "st", "nodes": ["st"], "does": {
		"bolt": {"clip": "st_bolt", "wind": 7, "swing": 1, "rec": 1, "shot": "magic bolt", "st": 20, "casts": 20},
		"heavy bolt": {"clip": "st_heavy", "wind": 9, "swing": 1, "rec": 2, "shot": "heavy magic bolt", "st": 40, "casts": 20},
	}},
	# Trick weapons: TRANSFORM goes between the forms.
	"quarterstaff": {"name": "QUARTERSTAFF", "hands": 2, "noise": 15, "key": "qs", "nodes": ["qs"], "blade": "qs", "trick": "quarterstaff bow", "does": {
		"light": {"clip": "qs_light", "wind": 1, "swing": 2, "rec": 1, "live": [1, 2], "lunge": 2.0, "dmg": 20, "st": 15},
		"heavy": {"clip": "qs_heavy", "wind": 2, "swing": 4, "rec": 2, "live": [1, 2, 3, 4], "dmg": 40, "st": 30},
		"block": {"clip": "qs_block", "block": 180.0, "cut": 0.5, "st": 0},
	}},
	"quarterstaff bow": {"name": "BOW", "hands": 2, "noise": 15, "key": "bow", "nodes": ["bow", "bow_string", "arrow"], "look": {"bow": "qs_bow"},
		"trick": "quarterstaff", "does": {
		"arrow": {"clip": "bow_shot", "wind": 7, "swing": 1, "rec": 3, "shot": "arrow", "st": 15},
		"fire arrow": {"clip": "bow_shot", "wind": 7, "swing": 1, "rec": 3, "shot": "fire arrow", "st": 15, "parts": {"arrow": "arrow_fire"}},
		"heavy shot": {"clip": "bow_heavy", "wind": 9, "swing": 1, "rec": 3, "shot": "heavy arrow", "st": 30},
	}},
	"greatspear": {"name": "GREATSPEAR", "hands": 2, "noise": 30, "key": "gs", "nodes": ["gs", "gs_head"], "blade": "gs_head", "trick": "greatspear split", "does": {
		"light": {"clip": "gs_light", "wind": 1, "swing": 2, "rec": 2, "live": [1, 2], "lunge": 2.0, "dmg": 35, "st": 20},
		"heavy": {"clip": "gs_heavy", "wind": 3, "swing": 3, "rec": 3, "live": [2, 3], "lunge": 4.0, "dmg": 70, "st": 40},
		"block": {"clip": "gs_block", "block": 180.0, "cut": 0.5, "st": 0},
	}},
	"greatspear split": {"name": "GREATSPEAR", "hands": 2, "noise": 30, "key": "", "nodes": [], "trick": "greatspear", "does": {},
		"split": {"left": "spear staff", "right": "shortsword"}},
	"spear staff": {"name": "SPEAR STAFF", "hands": 1, "noise": 15, "key": "gst", "nodes": ["gst"], "does": {
		"bolt": {"clip": "st_bolt", "wind": 7, "swing": 1, "rec": 1, "shot": "magic bolt", "st": 20, "casts": 20},
		"heavy bolt": {"clip": "st_heavy", "wind": 9, "swing": 1, "rec": 2, "shot": "heavy magic bolt", "st": 40, "casts": 20},
	}},
	# One-handed, so a shield can stay up: its LIGHT keeps GUARD on.
	"pike": {"name": "PIKE", "hands": 1, "noise": 15, "fill": 2, "key": "pk", "nodes": ["pk", "pk_head"], "blade": "pk_head", "does": {
		"light": {"clip": "pk_light", "wind": 1, "swing": 2, "rec": 1, "live": [1, 2], "lunge": 2.0, "dmg": 25, "st": 15, "keeps guard": true},
		"heavy": {"clip": "pk_heavy", "wind": 2, "swing": 3, "rec": 2, "live": [2, 3], "lunge": 3.0, "dmg": 50, "st": 30},
	}},
	"shortsword": {"name": "SHORTSWORD", "hands": 1, "noise": 15, "key": "ss", "nodes": ["ss_hilt", "ss_blade"], "blade": "ss_blade", "does": {
		"light": {"clip": "ss_light", "wind": 1, "swing": 2, "rec": 1, "live": [1, 2], "lunge": 4.0, "dmg": 18, "st": 12},
		"heavy": {"clip": "ss_heavy", "wind": 2, "swing": 3, "rec": 2, "live": [1, 2, 3], "lunge": 3.0, "dmg": 35, "st": 25},
	}},
	# Quiet and quick, its LIGHT a long step in; its BACKSTAB does the most.
	# The dagger again, made of ice (the card mode's).
	"ice dagger": {"name": "ICE DAGGER", "hands": 1, "noise": 5, "fill": 1, "key": "dg", "nodes": ["dg_hilt", "dg_blade"], "blade": "dg_blade", "backstab": 1.0,
		"look": {"dg_hilt_r": "ice_hilt", "dg_blade_r": "ice_blade"}, "type": "ice", "does": {
		"light": {"clip": "dg_light", "wind": 1, "swing": 1, "rec": 1, "live": [1], "lunge": 12.0, "dmg": 12, "st": 10},
		"heavy": {"clip": "dg_heavy", "wind": 2, "swing": 2, "rec": 2, "live": [1, 2], "lunge": 2.0, "dmg": 24, "st": 20},
	}},
	# The druid's own, what he starts with: a sickle, held and swung like the
	# longsword but smaller, its hook leading each way (the puppet's sk_
	# clips: the blade turns over for the swing back). Numbers PLACEHOLDER.
	"sickle": {"name": "SICKLE", "hands": 1, "noise": 10, "fill": 2, "key": "sk", "nodes": ["sk_hilt", "sk_blade"], "blade": "sk_blade", "does": {
		"light": {"clip": "sk_light", "then": "sk_back", "wind": 2, "swing": 4, "rec": 2, "live": [1, 2, 3, 4], "lunge": 2.5, "dmg": 20, "st": 15},
		"heavy": {"clip": "sk_heavy", "wind": 3, "swing": 5, "rec": 3, "live": [4, 5], "lunge": 3.5, "dmg": 40, "st": 30},
	}},
	# The dagger in stone, its LIGHT a short step in: kept for a worse
	# weapon than the sickle (none gives it yet).
	"stone dagger": {"name": "STONE DAGGER", "hands": 1, "noise": 5, "fill": 1, "key": "dg", "nodes": ["dg_hilt", "dg_blade"], "blade": "dg_blade", "backstab": 1.0,
		"look": {"dg_hilt_r": "stone_hilt", "dg_blade_r": "stone_blade"}, "does": {
		"light": {"clip": "dg_light", "wind": 1, "swing": 1, "rec": 1, "live": [1], "lunge": 4.0, "dmg": 12, "st": 10},
		"heavy": {"clip": "dg_heavy", "wind": 2, "swing": 2, "rec": 2, "live": [1, 2], "lunge": 2.0, "dmg": 24, "st": 20},
	}},
	# The beetle's (BEETLE): blade "jaws" is both of them, "front" all of it
	# (CardDuel blade()). Its block is the wing cases up, from any side.
	"beetle jaws": {"name": "JAWS", "hands": 2, "noise": 15, "fill": 2, "key": "", "nodes": [], "blade": "jaws", "does": {
		"light": {"clip": "swipe", "then": "swipe_back", "wind": 1, "swing": 2, "rec": 1, "live": [1, 2], "lunge": 4.0, "dmg": 20, "st": 12},
		"heavy": {"clip": "heavy", "wind": 4, "swing": 2, "rec": 2, "live": [1, 2], "lunge": 7.5, "dmg": 75, "st": 35},
		"charge": {"clip": "charge", "wind": 2, "swing": 6, "rec": 2, "live": [1, 2, 3, 4, 5, 6], "lunge": 12.0, "dmg": 40, "st": 35, "push": 16.0, "blade": "front"},
		"spit": {"clip": "spit", "wind": 2, "swing": 1, "rec": 1, "shot": "spit", "st": 15},
		"block": {"clip": "guard", "block": 360.0, "st": 0, "arrows": true},
	}},
	# The full drake's (FULL_DRAKE): its jaws, tail and wings. blade "drake
	# jaws" is its head and lower jaw, "drake tail" its tail (CardDuel
	# blade()). turn: it ends facing the other way. gust: on the swing's
	# first step everyone in front (`wedge` degrees across, `range` px from
	# its middle) is pushed `push` px away; every swing step, shots there are
	# turned back (the drake's now). No block.
	"drake jaws": {"name": "JAWS", "hands": 2, "noise": 15, "fill": 2, "key": "", "nodes": [], "blade": "drake jaws", "does": {
		"light": {"clip": "chomp", "wind": 1, "swing": 1, "rec": 1, "live": [1], "lunge": 4.0, "dmg": 20, "st": 12},
		"heavy": {"clip": "heavy_chomp", "wind": 3, "swing": 1, "rec": 2, "live": [1], "lunge": 7.5, "dmg": 70, "st": 35},
		"tail slam": {"clip": "tail_slam", "wind": 1, "swing": 3, "rec": 1, "live": [3], "lunge": 0.0, "dmg": 50, "st": 30, "push": 10.0, "blade": "drake tail", "turn": true},
		"wing beat": {"clip": "wing_beat", "wind": 3, "swing": 4, "rec": 2, "st": 30, "gust": {"wedge": 120.0, "range": 40.0, "push": 20.0}},
		"breath": {"clip": "breath", "wind": 2, "swing": 1, "rec": 1, "shot": "breath fire", "st": 20},
	}},
	"dagger": {"name": "DAGGER", "hands": 1, "noise": 5, "key": "dg", "nodes": ["dg_hilt", "dg_blade"], "blade": "dg_blade", "backstab": 1.0, "does": {
		"light": {"clip": "dg_light", "wind": 1, "swing": 1, "rec": 1, "live": [1], "lunge": 12.0, "dmg": 12, "st": 10},
		"heavy": {"clip": "dg_heavy", "wind": 2, "swing": 2, "rec": 2, "live": [1, 2], "lunge": 2.0, "dmg": 24, "st": 20},
	}},
}

## What flies: speed (px a step), range (px it goes before it's gone), r
## (px across the middle), dmg, burn (BURNS entry put on what it hits), col,
## long (px, as drawn flying: an arrow's 5 unless said).
## Ranges: staff spells 100, crossbow 120, bow 160, greatbow 240 (the
## farthest).
const DAMAGE := {"ice": "#9fd8f0"}  # a type of damage -> the colour of its numbers
const SHOTS := {
	"arrow": {"speed": 24.0, "range": 160.0, "r": 1.0, "dmg": 25, "col": "#e8e2d0"},
	"foe arrow": {"speed": 64.0, "range": 160.0, "r": 1.0, "dmg": 25, "col": "#e8e2d0"},  # (an archer's: too quick to just step out of the way of)
	"light arrow": {"speed": 24.0, "range": 160.0, "r": 1.0, "dmg": 25, "col": "#e8e2d0", "long": 3.0},
	"fire arrow": {"speed": 24.0, "range": 160.0, "r": 1.0, "dmg": 20, "burn": "fire", "col": "#d9784a"},
	"heavy arrow": {"speed": 32.0, "range": 160.0, "r": 1.0, "dmg": 50, "col": "#e8e2d0"},
	"great arrow": {"speed": 30.0, "range": 240.0, "r": 1.0, "dmg": 40, "col": "#e8e2d0"},
	"heavy great arrow": {"speed": 36.0, "range": 240.0, "r": 1.0, "dmg": 75, "col": "#e8e2d0"},
	"bolt": {"speed": 28.0, "range": 120.0, "r": 1.0, "dmg": 35, "col": "#c9c2b0"},
	"poison bolt": {"speed": 28.0, "range": 120.0, "r": 1.0, "dmg": 25, "burn": "poison", "col": "#8e5c8e"},
	"magic bolt": {"speed": 14.0, "range": 100.0, "r": 2.0, "dmg": 30, "col": "#a89bd0"},
	# thrown: the weapon itself, end over end (what's on the blade goes too).
	# type: what kind of damage it does (DAMAGE): only looks so far.
	"ice dagger": {"speed": 18.0, "range": 110.0, "r": 1.5, "dmg": 12, "type": "ice", "col": "#9fd8f0", "thrown": true},
	"thrown dagger": {"speed": 18.0, "range": 110.0, "r": 1.0, "dmg": 12, "col": "#d8d2c0", "grip": "#5a4632", "long": 8.0, "thrown": true},
	"heavy ice dagger": {"speed": 22.0, "range": 130.0, "r": 1.5, "dmg": 24, "type": "ice", "col": "#9fd8f0", "thrown": true},
	# dmg: as its LIGHT. long: px it's drawn; straight: point first, not
	# end over end; grip: the colour of its other end.
	"thrown greatsword": {"speed": 14.0, "range": 45.0, "r": 4.0, "dmg": 50, "col": "#e6dcbc", "grip": "#6b4a2f", "long": 20.0, "thrown": true},
	"thrown saber": {"speed": 18.0, "range": 90.0, "r": 2.0, "dmg": 30, "col": "#e6dcbc", "grip": "#6b4a2f", "long": 14.0, "thrown": true},
	"thrown pike": {"speed": 22.0, "range": 110.0, "r": 1.5, "dmg": 25, "col": "#e6dcbc", "grip": "#6b4a2f", "long": 22.0, "straight": true, "thrown": true},
	"thrown bow": {"speed": 16.0, "range": 60.0, "r": 2.0, "dmg": 20, "col": "#8a6540", "grip": "#6b4a2f", "long": 14.0, "thrown": true},
	# The flame from his hand.
	"thrown fire": {"speed": 14.0, "range": 100.0, "r": 2.5, "dmg": 10, "burn": "fire", "col": "#f4c252", "flame": true},
	"thrown poison": {"speed": 14.0, "range": 100.0, "r": 2.5, "dmg": 5, "burn": "poison", "col": "#b98cc0", "flame": true},
	"spit": {"speed": 18.0, "range": 100.0, "r": 2.0, "dmg": 35, "col": "#a6d867"},
	# SHIFT DRAKE's breath: no shot but a wedge from the mouth ("wedge": degrees
	# across, "range": how far). Everyone in it is hurt at once, nothing beyond.
	"breath fire": {"wedge": 60.0, "range": 32.0, "speed": 32.0, "r": 0.0, "dmg": 13, "burn": "fire", "col": "#f4c252", "flame": true},
	"breath poison": {"wedge": 60.0, "range": 32.0, "speed": 32.0, "r": 0.0, "dmg": 7, "burn": "poison", "col": "#b98cc0", "flame": true},
	# ensnare: the one it hits is held in that area (AREAS), grown round it.
	# Only the one it hits is held (or, where it ends, the nearest in that
	# little patch, or the first to walk in).
	"vine shot": {"speed": 18.0, "range": 100.0, "r": 2.0, "dmg": 25, "col": "#6f9a45", "ensnare": "vines"},
	"druid bolt": {"speed": 10.0, "range": 100.0, "r": 3.5, "dmg": 70, "col": "#a6d867"},
	# fan: this many at once, `spread` degrees apart.
	"poison dart": {"speed": 28.0, "range": 120.0, "r": 1.0, "dmg": 9, "burn": "poison", "col": "#b98cc0", "fan": 3, "spread": 8.0},
	"heavy magic bolt": {"speed": 10.0, "range": 100.0, "r": 3.5, "dmg": 70, "col": "#a89bd0"},
}
## Damage every step for so many steps (hit again: back to full).
const BURNS := {
	"fire": {"dmg": 6, "steps": 5, "col": "#d9784a"},
	"poison": {"dmg": 3, "steps": 12, "col": "#8e5c8e"},
}

## The enemies. ai: how it chooses (duel.gd _choose): "knight", "melee"
## (walk in to `reach` px, centre to centre, and attack; back off if
## nearer than `near`), "archer" (keep between `near` and `far` px and
## shoot). attacks: the ones it picks from. turn: degrees it turns at most
## in a step (walking, winding up, everything). poise / stagger / calm: as the knight's.
## low: true for one that's always low, as if crouching (a dog, a rat).
## An attack's `after`: steps it waits once it's done. pieces: dead, it
## falls to pieces (its clip "fallen"); the rest fall over ("fallen_back",
## "_front", "_side").
const KNIGHT := {
	"ai": "knight", "attacks": ["sweep", "backhand", "overhead"], "humanoid": true, "no backstab": true, "pieces": true,
	"walk": 3.0,  # px a step
	"reach": 40.0,  # px from him to the hero: he attacks from here
	"turn": 25.0,  # degrees he turns at most in a step
	"overhead_cone": 30.0,  # degrees: the hero this near straight ahead
	"overhead_near": 22.0,  # px: and further than this, he'll chop
	"backhand_odds": 0.6,  # after a sweep
	# Stagger: once the hero's hits add up to `poise` damage he stops what
	# he's doing for `stagger` steps; `calm` steps without a hit and it's
	# back to nothing.
	"poise": 100, "stagger": 4, "calm": 8,
	"sweep": {"clip": "sweep", "wind": 5, "swing": 5, "rec": 2, "live": [1, 2, 3, 4, 5], "dmg": 50},
	"backhand": {"clip": "backhand", "wind": 2, "swing": 5, "rec": 3, "live": [1, 2, 3, 4, 5], "dmg": 40},
	"overhead": {"clip": "overhead", "wind": 6, "swing": 5, "rec": 3, "live": [4, 5], "lunge": 2.0, "dmg": 80},
}
## hold: extra wind-up steps at the start, its first frame held. after:
## steps it waits once the attack is done. Both PLACEHOLDER.
## A short sword: quick, weak, staggers easily. One carrying a torch swings
## that instead `torch odds` of the time (its other hand): it hits less but
## sets him burning (`burn`).
const SOLDIER := {"ai": "melee", "humanoid": true, "attacks": ["slash"], "walk": 4.0, "reach": 16.0, "turn": 40.0,
	"poise": 30, "stagger": 3, "calm": 6, "torch odds": 0.5,
	"slash": {"clip": "slash", "hold": 2, "wind": 3, "swing": 3, "rec": 2, "live": [1, 2, 3], "dmg": 20, "after": 5},
	"torch": {"clip": "torch", "hold": 2, "wind": 2, "swing": 3, "rec": 2, "live": [1, 2, 3], "lunge": 2.0, "dmg": 8, "burn": "fire", "blade": "torch", "after": 5}}
## Keeps a bit of distance and thrusts: a longer reach than a sword.
const SPEARMAN := {"ai": "melee", "humanoid": true, "attacks": ["thrust"], "walk": 3.5, "reach": 26.0, "near": 18.0, "turn": 30.0,
	"poise": 40, "stagger": 3, "calm": 6,
	"thrust": {"clip": "thrust", "hold": 2, "wind": 3, "swing": 2, "rec": 2, "live": [1, 2], "lunge": 2.0, "dmg": 25, "after": 5}}
## Keeps away and shoots arrows (Acts.SHOTS). The hero within `shove from`
## px: it shoves him off with the bow (`push` px; blocked, it takes
## `drains` of his stamina instead of health), then draws a dagger (`draw`
## steps), the bow in its other hand, and fights with that. Once he's `bow
## again` px away it throws the dagger and goes back to shooting.
const ARCHER := {"ai": "archer", "humanoid": true, "attacks": ["shoot", "shove", "stab", "throw"], "shove from": 20.0, "draw": 2, "bow again": 70.0, "walk": 3.5, "near": 50.0, "far": 140.0, "turn": 30.0,
	"poise": 20, "stagger": 3, "calm": 6,
	"shoot": {"clip": "shoot", "wind": 10, "swing": 1, "rec": 4, "shot": "foe arrow", "after": 12},
	"shove": {"clip": "shove", "hold": 1, "wind": 2, "swing": 2, "rec": 2, "live": [1, 2], "lunge": 4.0, "dmg": 5, "push": 20.0, "drains": 25, "blade": "bow"},
	"throw": {"clip": "throw", "wind": 2, "swing": 1, "rec": 2, "shot": "thrown dagger"},
	"stab": {"clip": "stab", "hold": 1, "wind": 2, "swing": 2, "rec": 2, "live": [1, 2], "lunge": 3.0, "reach": 18.0, "dmg": 15, "after": 5}}
## The tutorial's training dummy: it stands there, never spots anyone, never
## attacks, and its health comes back (Tutorial).
const DUMMY := {"ai": "dummy", "still": true, "humanoid": false, "attacks": [], "walk": 0.0, "reach": 0.0, "turn": 0.0,
	"poise": 30, "stagger": 2, "calm": 6}
const FOES := {"knight": KNIGHT, "soldier": SOLDIER, "spearman": SPEARMAN, "archer": ARCHER, "dummy": DUMMY}


# ---------------------------------------------------------------- cards
## The card mode (card_duel.gd): a druid, a plant creature whose weapons
## grow from wood and bone. All PLACEHOLDER.
## A card's kind:
## "attack": the HEAVY of the weapon he's holding (or what `does` says it
## does), aimed, then used up.
## "shape": after `steps` (of the clip `clip`) he's the beetle (BEETLE).
## pic: the beetle in [clip, frame], as the card's picture.
## "hand": after `steps` (of the clip `clip`) a flame in his left hand, any
## shield away (no GUARD). Then he throws it (HAND_THROW, the SHOTS entry `throw`) or puts it
## on his weapon (COAT): coat: the BURNS entry his next melee hit puts
## on. Like what's readied, it's lost after CARD_RULES keep seconds.
## "ready": his wind-up now (`steps` of the item's clip `clip`), then it's
## used, and a READIED card of it is in his hand (temporary) to be shot later, with only the last
## step(s) of its wind-up (CARD_RULES wind). item, does: the ITEMS entry it
## shoots; shot: this SHOTS entry instead of its own; cast: its clip and
## steps when it's shot, instead of the end of the item's.
## "area": aimed at a spot; after `steps` of wind-up `area` (AREAS) grows
## there.
## "shield": he holds `item` in his left hand (so there's GUARD) until it's
## stopped `blocks` hits. It's wood: alight, he loses one of them every
## SHIELD_BURN steps. `steps`: growing it (SUMMON); `stops from` of the way
## through, it's up, and stops one hit that isn't counted. Grown, it stays up.
## "weapon": he holds `item` instead of his own weapon for `swings` swings
## (the bow: shots; swinging it takes none).
## `steps`: growing it in his hand (SUMMON).
## throw: its last one, LIGHT or HEAVY, throws it (Acts.SHOTS). hurl: what
## THROW, any time, throws it as, and it's used; spin: he turns right round
## first, in this many steps. PLACEHOLDER.
## walk: he can walk while casting it: it goes on a step with each step he
## walks or waits. Doing anything else stops it. A card is used as soon as
## it's started, whether or not it's finished.
## st: the stamina playing it takes (an attack: what the weapon's takes).
## group: what it is, its tag on the card: melee, target (shot at one), area
## (aimed at the ground), self (changes him or what he holds), weapon.
const SHIELD_BURN := 3
## The bow held drawn (the aim held down): its damage goes up to
## `times` over `steps` steps.
const DRAW := {"steps": 8, "times": 2.0}
## CARDS mode: everything that takes stamina takes `times` what its entry says (attacks, shots, rolls, running, cards), and every attack or shot takes `wind` more steps to wind up (holding its first wind-up pose) and `rec` more to recover (holding its last pose). PLACEHOLDER.
const CARD_STAMINA := {"times": 2, "wind": 1, "rec": 1}
## An enemy that's poisoned and alight at once goes up: dmg to everyone (the
## druid too) within r px of it, its poison used up; one poisoned that's
## caught in it goes up too.
const COMBUST := {"dmg": 60, "r": 20.0}
## How far a blast (a poison cloud's, or that) is heard, px, like the hero's
## noise but from where it went off; and the steps it's seen for.
const BLAST_NOISE := 240.0
const BLAST_STEPS := 9
## The light it throws, in times its own size; full for `full` steps, then
## it shrinks away by BLAST_STEPS.
const BLAST_LIGHT := {"lit": 3.2, "dim": 6.0, "full": 4}
## Casting, each with its own clip in the druid's puppet: a flame thrown
## from his left hand, and an area grown (its wind-up is the card's steps).
const HAND_THROW := {"clip": "cast_throw", "wind": 3, "swing": 1, "rec": 1, "st": 0}
## The flame put on his weapon: his hand run along it, on it by the clip's
## last step, then one step back. (The bow: no clip, his hand's holding it.)
## reach: px further a strike with it on reaches (any weapon, the drake's
## claws and jaws). PLACEHOLDER.
const COAT := {"clip": "cast_blade", "steps": 2, "reach": 4.0}
const GROW := {"clip": "cast_grow", "wind": 8, "rec": 2}
## A weapon card (a shield's the same, its clip its own block): what he held shrinks away in the first `shrink` of it, then
## the new one grows in his hand. The clip's spread over the card's steps.
const SUMMON := {"clip": "cast_summon", "shrink": 0.33}
## text: what it does, on the card when it's picked (PLACEHOLDER wording).
const CARDS := {
	"heavy": {"name": "HEAVY", "text": "A HEAVY ATTACK WITH THE WEAPON IN HAND", "group": "melee", "rarity": "common", "kind": "attack"},
	"fire": {"name": "FIRE", "text": "A FLAME IN HAND: THROW IT, OR PUT IT ON THE BLADE", "group": "self", "rarity": "common", "kind": "hand", "walk": true, "clip": "cast_flame", "steps": 6, "coat": "fire", "throw": "thrown fire", "breath": "breath fire", "st": 10},
	"poison": {"name": "POISON", "text": "POISON IN HAND: THROW IT, OR PUT IT ON THE BLADE", "group": "self", "rarity": "common", "kind": "hand", "walk": true, "clip": "cast_flame", "steps": 6, "coat": "poison", "throw": "thrown poison", "breath": "breath poison", "st": 10},
	"heavy bolt": {"name": "HEAVY BOLT", "text": "WINDS UP A HEAVY BOLT: A CARD TO SHOOT IT WITH", "group": "target", "kind": "ready", "item": "staff", "does": "heavy bolt", "shot": "druid bolt", "clip": "st_heavy", "steps": 9, "st": 40},
	"poison darts": {"name": "POISON DARTS", "text": "LOADS POISON DARTS: A CARD TO SHOOT THEM WITH", "group": "target", "rarity": "common", "kind": "ready", "walk": true, "item": "crossbow", "does": "poison bolt", "shot": "poison dart", "clip": "xb_reload", "steps": 6, "st": 10,
		"cast": {"clip": "cast_darts", "wind": 3, "swing": 1, "rec": 1}},
	"roots": {"name": "ENTANGLING ROOTS", "text": "ROOTS WHERE YOU AIM: ENEMIES IN THEM CANNOT MOVE", "group": "area", "rarity": "common", "kind": "area", "area": "roots", "steps": 8, "st": 25},
	"thorns": {"name": "THORNS", "text": "THORNS WHERE YOU AIM: ENEMIES MOVING IN THEM ARE HURT", "group": "area", "rarity": "common", "kind": "area", "area": "thorns", "steps": 8, "st": 25},
	"poison cloud": {"name": "POISON CLOUD", "text": "A CLOUD WHERE YOU AIM: IT POISONS. FIRE BLOWS IT UP", "group": "area", "rarity": "common", "kind": "area", "area": "poison cloud", "steps": 8, "st": 25},
	"shield": {"name": "OAKEN SHIELD", "text": "A SHIELD IN THE LEFT HAND: GUARD STOPS 5 HITS", "group": "self", "rarity": "common", "kind": "shield", "walk": true, "steps": 4, "stops from": 0.5, "item": "kite shield", "blocks": 5, "st": 0},
	"greatsword": {"name": "BONE GREATSWORD", "text": "A GREATSWORD FOR 5 SWINGS, OR THROW IT", "group": "weapon", "rarity": "common", "kind": "weapon", "walk": true, "steps": 7, "item": "claymore", "swings": 5, "st": 0, "hurl": "thrown greatsword", "spin": 6},
	"saber": {"name": "BONE SABER", "text": "A SABER FOR 5 SWINGS, OR THROW IT", "group": "weapon", "rarity": "common", "kind": "weapon", "walk": true, "steps": 5, "item": "longsword", "swings": 5, "st": 0, "hurl": "thrown saber"},
	"pike": {"name": "THORN PIKE", "text": "A PIKE FOR 5 SWINGS, OR THROW IT", "group": "weapon", "rarity": "common", "kind": "weapon", "walk": true, "steps": 5, "item": "pike", "swings": 5, "st": 0, "hurl": "thrown pike"},
	"bow": {"name": "OAKEN BOW", "text": "A BOW FOR 1 SHOT, OR THROW IT", "group": "weapon", "rarity": "common", "kind": "weapon", "walk": true, "steps": 5, "item": "druid bow", "swings": 1, "st": 0, "hurl": "thrown bow"},
	"light bow": {"name": "LIGHT BOW", "text": "A BOW FOR 2 SHOTS, OR THROW IT", "group": "weapon", "rarity": "common", "kind": "weapon", "walk": true, "steps": 5, "item": "light bow", "swings": 2, "st": 0, "hurl": "thrown bow"},
	"ice dagger": {"name": "ICE DAGGER", "text": "A DAGGER FOR 5 SWINGS, OR THROW IT", "group": "weapon", "rarity": "common", "kind": "weapon", "walk": true, "steps": 3, "item": "ice dagger", "swings": 5, "st": 0, "hurl": "ice dagger",
		"throw": {"light": "ice dagger", "heavy": "heavy ice dagger"}},
	"wild shape": {"name": "SHIFT BEETLE", "text": "A BEETLE FOR A WHILE: ITS OWN CARDS, AND WING CASES STOP 3 HITS", "group": "self", "kind": "shape", "clip": "cast_shape", "steps": 8, "st": 25, "pic": ["", 0]},
	"shift drake": {"name": "SHIFT DRAKE", "text": "A DRAKE HEAD FOR A WHILE: FLAMES ARE BREATHED, ATTACK BITES", "group": "self", "rarity": "common", "kind": "shape", "form": "drake", "clip": "cast_shape", "steps": 8, "st": 25},
	# The beetle's (no rarity: never offered).
	"heavy snap": {"name": "HEAVY SNAP", "text": "A HEAVY BITE", "group": "melee", "kind": "attack", "does": "heavy", "pic": ["heavy", 3]},
	"charge": {"name": "CHARGE", "text": "RUSH FORWARD, HITTING AND PUSHING", "group": "melee", "kind": "attack", "does": "charge", "pic": ["charge", 4]},
	"spit": {"name": "SPIT", "text": "SPIT AT WHERE YOU AIM", "group": "target", "kind": "attack", "does": "spit", "pic": ["spit", 3]},
	# The full drake's (no rarity: never offered).
	"heavy chomp": {"name": "HEAVY CHOMP", "text": "A HEAVY BITE", "group": "melee", "kind": "attack", "does": "heavy", "pic": ["heavy_chomp", 4]},
	"tail slam": {"name": "TAIL SLAM", "text": "SPIN AND SLAM THE TAIL DOWN: YOU END FACING AWAY", "group": "melee", "kind": "attack", "does": "tail slam", "pic": ["tail_slam", 4]},
	"wing beat": {"name": "WING BEAT", "text": "REAR UP AND BEAT THE WINGS: PUSHES BACK, TURNS SHOTS BACK", "group": "self", "kind": "attack", "does": "wing beat", "pic": ["wing_beat", 4]},
	"fire breath": {"name": "FIRE BREATH", "text": "BREATHE FIRE WHERE YOU AIM", "group": "target", "kind": "attack", "does": "breath", "pic": ["breath", 3]},
	"vine shot": {"name": "VINE SHOT", "text": "A SHOT: VINES HOLD WHO IT HITS", "group": "target", "rarity": "common", "kind": "attack", "does": "vine shot"},
	# The shifter's parts (Acts.PARTS): each put on him for the rest of the fight.
	"horns": {"name": "HORNS", "text": "HORNS: A ROLL RAMS THE FIRST ENEMY, KNOCKING YOU BOTH BACK", "part": "horns", "group": "self", "rarity": "common", "kind": "part", "clip": "cast_shape", "steps": 4, "st": 10},
	"wings": {"name": "WINGS", "text": "WINGS: ROLL IS A JUMP, AS FAR AS YOU AIM, OVER ENEMIES", "part": "wings", "group": "self", "rarity": "common", "kind": "part", "clip": "cast_shape", "steps": 4, "st": 10},
	"plating": {"name": "PLATING", "text": "PLATING: STOPS 3 HITS WITHOUT GUARD", "part": "plating", "group": "self", "rarity": "common", "kind": "part", "clip": "cast_shape", "steps": 4, "st": 10},
	"scales": {"name": "SCALES", "text": "SCALES: FIRE DOESN'T CATCH ON YOU", "part": "scales", "group": "self", "rarity": "common", "kind": "part", "clip": "cast_shape", "steps": 4, "st": 10},
	"fur": {"name": "FUR", "text": "FUR: POISON DOESN'T TAKE HOLD", "part": "fur", "group": "self", "rarity": "common", "kind": "part", "clip": "cast_shape", "steps": 4, "st": 10},
	"fangs": {"name": "FANGS", "text": "FANGS: WITH NO WEAPON CARD, HEAVY BITES", "part": "fangs", "group": "self", "rarity": "common", "kind": "part", "clip": "cast_shape", "steps": 4, "st": 10},
	"talons": {"name": "TALONS", "text": "TALONS: WITH NO WEAPON CARD, ATTACK IS A CLAW SWIPE", "part": "talons", "group": "self", "rarity": "common", "kind": "part", "clip": "cast_shape", "steps": 4, "st": 10},
}
## SHIFT BEETLE: the druid as a beetle for `steps` steps (or until he TURNS
## BACK). All he had (cards, hand, weapon, shield, what's readied) is put
## aside as it was till then; he has these cards instead, dealt as at the
## start, and his wing cases stop `blocks` hits. His health, stamina and
## flasks are the same, with `extra` temporary health on top: lost first,
## and what's left of it gone when he turns back. PLACEHOLDER.
const BEETLE := {"steps": 120, "blocks": 3, "extra": 100, "jaws": "beetle jaws",
	"cards": ["heavy snap", "heavy snap", "heavy snap", "heavy snap", "charge", "charge", "spit", "spit"]}
## The full drake (FORMS "full drake"): like the beetle, its own cards, the
## druid's put aside, `extra` temporary health. With no card ATTACK is its
## chomp (jaws' light); ROLL is a WINGS jump (PARTS wings, its cool too);
## no fire catches on it; no blocks. mouth: px ahead of its middle its
## breath comes from. PLACEHOLDER.
const FULL_DRAKE := {"steps": 120, "blocks": 0, "extra": 100, "jaws": "drake jaws", "mouth": 12.0,
	"cards": ["heavy chomp", "heavy chomp", "heavy chomp", "tail slam", "tail slam", "wing beat", "wing beat", "fire breath"]}
## The beasts he can be with their own cards (CardDuel hero_kind()).
const BEASTS := {"beetle": BEETLE, "drake": FULL_DRAKE}
## SHIFT DRAKE (a "shape" card with form "drake"): for `steps` steps (or
## until he TURNS BACK) the druid has a drake's head and tail, keeping all
## his cards. With no weapon card in his hand, ATTACK is `light` and HEAVY
## `heavy` (CARD_DOES); a flame in his hand is breathed from the mouth (the
## card's "breath", a wedge) instead of thrown. Played again as a drake,
## the time starts over. The tail is only for show. `head forward`: px the
## head sits further forward than his own. PLACEHOLDER numbers.
## The shifter's parts, put on by their cards (kind "part") for the rest of
## the fight; any number at once. cool: steps before it works again (the roll
## is a plain one meanwhile). horns: a roll's first enemy hit takes dmg and is
## pushed push px; he's knocked back back px, the roll over. wings: ROLL is a
## jump to where he aims, min..max px, always `steps` steps, safe for the
## first `safe`, over enemies, low walls and shrubs, and not touching the
## ground on the way. plating: stops `blocks` hits a fight from any side
## without GUARD (GUARD up: it stops them without using one); with wings too,
## a hit from behind (the back half) is stopped and uses none. scales: no
## fire on him. fur: no poison on him. fangs: no weapon card, HEAVY is the
## chomp. talons: no weapon card, ATTACK is the claw swipe. PLACEHOLDER.
const PARTS := {
	"horns": {"cool": 40, "dmg": 20, "push": 16.0, "back": 10.0},
	"wings": {"cool": 40, "min": 16.0, "max": 64.0, "steps": 4, "safe": 3},
	"plating": {"blocks": 3},
}
## The forms sets of parts make: with every part of a set on him, he turns
## into its form straight away, for the rest of the fight (the parts stay on).
## "drake": the drake's head (as SHIFT DRAKE). "full drake": the full drake
## (FULL_DRAKE), the head gone into it.
const FORMS := {"beetle": ["horns", "plating", "wings"], "drake": ["scales", "fangs"], "full drake": ["wings", "scales", "fangs", "talons"]}
const DRAKE := {"steps": 120, "head forward": 2.5, "light": "claw swipe", "heavy": "chomp", "breath": {"clip": "spit", "wind": 2, "swing": 1, "rec": 1, "st": 0}}
## What the druid calls what he's holding.
const DRUID_NAMES := {"longsword": "BONE SABER", "claymore": "BONE GREATSWORD", "pike": "THORN PIKE"}
## What grows on the ground: r px round, for `steps` steps. holds: enemies
## whose middle is in it can't move from where they are (they can still
## turn and attack). dmg: to an enemy for each step it moves in it. burn:
## the BURNS entry it keeps on enemies in it. None of that touches the
## druid, but fire does. Fire (a burning shot over it, someone burning in
## it, another burning area, a campfire, a torch on a wall or dropped on
## the ground touching it; a poison cloud also: an enemy in it holding a
## torch, or him with a flame in his hand; roots and thorns are too low
## for a flame held) sets it alight: it burns for
## AREA_FIRE steps, keeping everyone in it on fire, then it's gone; one
## with `blast` blows up at once instead, for that much damage.
const AREAS := {
	"roots": {"r": 22.0, "steps": 40, "holds": true, "col": "#7a5836"},
	"vines": {"r": 8.0, "steps": 30, "holds": true, "col": "#5e8a3a"},  # (VINE SHOT's, round the one it hit)
	"thorns": {"r": 26.0, "steps": 80, "dmg": 4, "col": "#b98f58"},
	"poison cloud": {"r": 26.0, "steps": 50, "burn": "poison", "blast": 90, "col": "#8e5c8e"},
}
const AREA_FIRE := 14
## A card's attack that's its own, not its weapon's (CardDuel spec): "does" k.
const CARD_DOES := {
	"vine shot": {"clip": "spit", "wind": 2, "swing": 1, "rec": 1, "shot": "vine shot", "st": 15},
	# SHIFT DRAKE's, with no weapon card: the claws on his hand, the head's jaws.
	"talon swipe": {"clip": "talon", "then": "talon_back", "then blade": "claw_l", "wind": 2, "swing": 1, "rec": 0, "live": [1], "lunge": 8.0, "dmg": 15, "st": 10, "blade": "claw_r"},  # TALONS' ATTACK: the claw swipe's time, a wind-up, a fast wide swing; straight after, the left hand's back the other way
	"claw swipe": {"clip": "claw", "wind": 1, "swing": 1, "rec": 1, "live": [1], "lunge": 8.0, "dmg": 15, "st": 10, "blade": "claw_r"},
	"chomp": {"clip": "chomp", "wind": 2, "swing": 1, "rec": 2, "live": [1], "lunge": 8.0, "dmg": 30, "st": 20, "blade": "head"},
}
const AREA_RANGE := 100.0  # px: how far off he can grow one
## The deck he starts with.
const DECK := ["heavy", "heavy", "heavy", "heavy", "shield", "shield", "roots", "roots", "fire", "fire", "wild shape"]
## The classes a run can start as: name, and the deck it starts with. No card
## belongs to a class yet. CLASSLESS is the druid as he was (every card can be
## tried with it). Decks PLACEHOLDER.
const CLASSES := {
	"classless": {"name": "CLASSLESS", "deck": DECK},
	"shifter": {"name": "SHIFTER", "deck": ["heavy", "heavy", "heavy", "heavy", "roots", "roots", "fire", "fire",
		"horns", "wings", "plating", "scales", "fur", "fangs", "talons"]},
}
const CHEST := {"r": 7.0}  # how near (px, past his body) he opens one

# ---------------------------------------------------------------- the run
## How rare a card or relic is, and the colour it's marked with. A card's
## is its CARDS "rarity" (one without is never offered). unique: only ever
## one of it in your deck.
const RARITY := {"common": "#a3a58f", "uncommon": "#5fa8d3", "rare": "#e0b84a", "unique": "#c86ad8"}
const RARITIES := ["common", "uncommon", "rare", "unique"]
## The run: the map's areas are rooms. Clearing one (every enemy that
## started in it dead) offers `pick` cards to take one of (or skip), each
## of a rarity rolled from `room` (weights; none of that rarity: the next
## one down that has some). The elite room (MAP elite) gives a relic too,
## no choice, its rarity rolled from `elite relic`. The boss: a choice of
## `pick` relics (`boss relic`), then of `pick` cards (`boss cards`). Then
## the next floor: the same map, its enemies `harder` (times) more health
## and damage than the last one's; health carries over, the flasks fill.
## All PLACEHOLDER.
const RUN := {"pick": 3, "harder": 0.15,
	"room": {"common": 70, "uncommon": 25, "rare": 5},
	"elite relic": {"common": 2, "uncommon": 1},
	"boss relic": {"rare": 1},
	"boss cards": {"rare": 1}}
## Relics: kept for the run, each changes something. does: what it says.
## hp, stamina: that many more. bites: more a FRUIT. bite: % more of his
## health a bite gives back. slow bite: a bite gives twice the health, over
## this many steps. quiet: running's noise times this.
## hits: his LIGHT and HEAVY's damage times this. wider: areas' size times
## this. reach: how far off he can grow one, times this. blocks: a shield
## stops that many more hits. split: everything he shoots or throws (arrows,
## darts, a thrown weapon, a flame thrown from his hand) goes as two, this
## many degrees apart. heal: health back for each room
## cleared. draws: a new hand has this many more. graft: once, when taken,
## every common card in the deck becomes a random uncommon one (none yet:
## a random other common one). hit draws: cards more when the draw bar
## fills. fill: added to what every hit puts in the draw bar. kill bite:
## every this many kills (counted from when it's taken, on across floors)
## a bite back. hurt draws: cards drawn when a hit gets through to him.
## most: his hand holds this many more. sap fire / sap stick: a hit of his
## blade sets the enemy alight / doubles its next wind-up, then not for this
## many steps. roll hits: rolls go through enemies, each rolled through hit
## as his LIGHT would (once a roll, filling the draw bar). mark: taken, he
## picks a card he has (of this group; "": any) and it's dealt first every
## fight; not offered if he has none of the group. first hit: the first hit
## to get through to him each fight does this times the damage. free block:
## once each fight, a GUARDed hit is stopped whole (arrows too, whatever he
## guards with), before a shield's blocks are used; one at most, an unused
## one doesn't add to the next fight's. backstab: BACKSTAB does this much more
## (0.5 = 50%). roll st: a roll costs this much less stamina. wait back:
## WAIT gives back stamina times this. guard back: stamina comes back at
## its usual speed with GUARD on. hurt less: a hit stops him this many
## steps less. spot steps: an enemy has to see him this many steps in a row
## to notice him. kill fill: a kill (by anything) puts this in the draw bar.
## first fill: his first hit on each enemy puts this more in the draw bar.
## bite stamina: a bite gives back all his stamina too. deal: a fight's hand
## has this many more. levels: it can be taken this many times, each adding
## its numbers again. All PLACEHOLDER.
const RELICS := {
	"moss soles": {"name": "MOSS SOLES", "rarity": "common", "does": "RUNNING IS HALF AS LOUD", "quiet": 0.5},
	"oak heart": {"name": "OAK HEART", "rarity": "common", "does": "+40 HEALTH", "hp": 40},
	"wind seed": {"name": "WIND SEED", "rarity": "common", "does": "+25 STAMINA", "stamina": 25},
	"briar grip": {"name": "BRIAR GRIP", "rarity": "uncommon", "does": "ATTACK AND HEAVY HIT 20% HARDER", "hits": 1.2},
	"deep soil": {"name": "DEEP SOIL", "rarity": "uncommon", "does": "AREAS GROW 25% WIDER", "wider": 1.25},
	"far branch": {"name": "FAR BRANCH", "rarity": "uncommon", "does": "AREAS REACH 50% FURTHER", "reach": 1.5},
	"ironbark": {"name": "IRONBARK", "rarity": "uncommon", "does": "SHIELDS STOP 2 MORE HITS", "blocks": 2},
	"split seed": {"name": "SPLIT SEED", "rarity": "rare", "does": "EVERY SHOT AND THROW GOES AS TWO", "split": 12.0},
	"bloom": {"name": "BLOOM", "rarity": "rare", "does": "EVERY ROOM CLEARED HEALS 50", "heal": 50},
	"quick sap": {"name": "QUICKSAP", "rarity": "rare", "does": "A NEW HAND DRAWS 2 MORE", "draws": 2},
	"wild graft": {"name": "WILD GRAFT", "rarity": "rare", "does": "EVERY COMMON CARD IN YOUR DECK TURNS UNCOMMON", "graft": true},
	"hungry roots": {"name": "HUNGRY ROOTS", "rarity": "uncommon", "does": "WHEN HITS DRAW, DRAW 1 MORE CARD", "hit draws": 1},
	"keen edge": {"name": "KEEN EDGE", "rarity": "rare", "does": "EVERY HIT FILLS THE DRAW BAR 1 MORE", "fill": 1},
	"thick rind": {"name": "THICK RIND", "rarity": "uncommon", "does": "EVERY FRUIT HAS 1 MORE BITE", "bites": 1},
	"soft moss": {"name": "SOFT MOSS", "rarity": "common", "does": "THE FIRST HIT YOU TAKE EACH FIGHT DOES HALF DAMAGE", "first hit": 0.5},
	"hard bark": {"name": "HARD BARK", "rarity": "common", "does": "ONCE EACH FIGHT, GUARD STOPS A WHOLE HIT", "free block": true},
	"sharp thorns": {"name": "SHARP THORNS", "rarity": "common", "does": "BACKSTAB DOES 50% MORE DAMAGE", "backstab": 0.5},
	"light feet": {"name": "LIGHT FEET", "rarity": "common", "does": "A ROLL COSTS 10 LESS STAMINA", "roll st": 10},
	"still water": {"name": "STILL WATER", "rarity": "common", "does": "WAIT GIVES BACK TWICE AS MUCH STAMINA", "wait back": 2},
	"bark guard": {"name": "BARK GUARD", "rarity": "common", "does": "STAMINA COMES BACK AT FULL SPEED WITH GUARD UP", "guard back": true},
	"tough skin": {"name": "TOUGH SKIN", "rarity": "common", "does": "A HIT STOPS YOU FOR 1 STEP LESS", "hurt less": 1},
	"shade leaf": {"name": "SHADE LEAF", "rarity": "common", "does": "ENEMIES TAKE LONGER TO NOTICE YOU", "spot steps": 4},
	"clean cut": {"name": "CLEAN CUT", "rarity": "common", "does": "A KILL FILLS THE DRAW BAR 1", "kill fill": 1},
	"green shoot": {"name": "GREEN SHOOT", "rarity": "common", "does": "YOUR FIRST HIT ON EACH ENEMY FILLS THE DRAW BAR 1 MORE", "first fill": 1},
	"hearty meal": {"name": "HEARTY MEAL", "rarity": "common", "does": "A BITE OF FRUIT GIVES BACK ALL YOUR STAMINA TOO", "bite stamina": true},
	"seed pouch": {"name": "SEED POUCH", "rarity": "common", "does": "A FIGHT STARTS WITH 1 MORE CARD IN HAND", "deal": 1},
	"sweet pulp": {"name": "SWEET PULP", "rarity": "common", "does": "A BITE HEALS 10% MORE (TAKE IT TWICE: 20%)", "bite": 10, "levels": 2},
	"slow honey": {"name": "SLOW HONEY", "rarity": "uncommon", "does": "A BITE HEALS TWICE AS MUCH, OVER 5 SECONDS", "slow bite": 71},
	"green blood": {"name": "GREEN BLOOD", "rarity": "rare", "does": "EVERY SECOND KILL GIVES BACK A BITE OF FRUIT", "kill bite": 2},
	"reactive shell": {"name": "REACTIVE SHELL", "rarity": "rare", "does": "EVERY HIT YOU TAKE DRAWS A CARD", "hurt draws": 1},
	"heartwood": {"name": "HEARTWOOD", "rarity": "rare", "does": "YOUR HAND HOLDS 2 MORE CARDS", "most": 2},
	"burning sap": {"name": "BURNING SAP", "rarity": "rare", "does": "A HIT SETS THE ENEMY ALIGHT, ONCE EVERY 5 SECONDS", "sap fire": 71},
	"sticky sap": {"name": "STICKY SAP", "rarity": "rare", "does": "AN ENEMY YOU HIT WINDS UP ITS NEXT ATTACK TWICE AS LONG, ONCE EVERY 5 SECONDS", "sap stick": 71},
	"chosen seed": {"name": "CHOSEN SEED", "rarity": "rare", "does": "PICK A CARD: EVERY FIGHT IT'S DEALT FIRST", "mark": ""},
	"chosen blade": {"name": "CHOSEN BLADE", "rarity": "uncommon", "does": "PICK A WEAPON CARD: EVERY FIGHT IT'S DEALT FIRST", "mark": "weapon"},
	"chosen blow": {"name": "CHOSEN BLOW", "rarity": "uncommon", "does": "PICK A MELEE CARD: EVERY FIGHT IT'S DEALT FIRST", "mark": "melee"},
	"chosen shape": {"name": "CHOSEN SHAPE", "rarity": "uncommon", "does": "PICK A SELF CARD: EVERY FIGHT IT'S DEALT FIRST", "mark": "self"},
	"chosen shot": {"name": "CHOSEN SHOT", "rarity": "uncommon", "does": "PICK A TARGET CARD: EVERY FIGHT IT'S DEALT FIRST", "mark": "target"},
	"chosen ground": {"name": "CHOSEN GROUND", "rarity": "uncommon", "does": "PICK AN AREA CARD: EVERY FIGHT IT'S DEALT FIRST", "mark": "area"},
	"rolling thorn": {"name": "ROLLING THORN", "rarity": "rare", "does": "ROLL THROUGH ENEMIES, HITTING EACH AS YOUR ATTACK DOES", "roll hits": true},
}
## deal: the cards he starts holding; most: the most he can hold (READIED
## ones too); keep: s (while time's moving) a READIED one lasts;
## draw: cards drawn each time the draw bar fills (to `bar`: each hit adds
## its weapon's fill; past full, the rest stays in); wind: steps of wind-up left on a
## readied one; hands: what he holds; new hand: LIGHTs that hit until he can
## swap his whole hand for `fresh` new cards.
const CARD_RULES := {"new hand": 7, "fresh": 5, "deal": 3, "most": 5, "keep": 10.0, "draw": 1, "bar": 3, "wind": 3,
	"hands": {"left": ["empty", "empty"], "right": ["sickle", "sickle"]}}
