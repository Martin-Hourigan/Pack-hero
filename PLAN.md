# Pack-hero: the plan

A copy of Pack-free (2026-11-20) where you are a HERO, like in GrimTactics,
against a big KNIGHT with a greatsword. The raptor fight is kept as it was
(title: R), for a boss or a drake/dragon later; it isn't worked on for now.

Nothing new goes in until it's agreed here. One thing at a time, each
finished before the next. Labels as below (DECIDED / PLACEHOLDER / LATER /
OPEN).

## CARDS: the main mode (2026-12-14)

DECIDED (Martin)
- A deck builder on this game's fighting: standard attacks always there,
  special attacks as cards. Some cards are instant, some are readied and
  shot later (you can stock them up), some change your weapon.
- It's a new mode in Pack-hero, the default; the game as it was is the
  second, smaller button on the title (WEAPONS).
DECIDED (Claude's suggestions, not objected to)
- Always there: MOVE, ROLL, LIGHT, GUARD, FLASK, WAIT, LOCK, CROUCH.
- A LIGHT that hits draws a card.
- A weapon card lasts a number of swings, then your own weapon's back.
- Two readied at once; being hit doesn't lose them.
- HEAVY is a card: the HEAVY of whatever weapon you're holding.
- First version: the knight's arena only, 12 cards.
BUILT: scripts/card_duel.gd (on top of duel.gd); Acts.CARDS, DECK,
CARD_RULES; tests/card_checks.gd. Always-there buttons on the left, cards
and the READY slots on the right.
PLACEHOLDER
- The deck: HEAVY x3, FIRE, POISON, HEAVY BOLT, FIRE ARROW, HEAVY SHOT,
  POISON BOLT, CLAYMORE, PIKE, DAGGER. Dealt 3, hold 5 at most. Used cards
  are shuffled back in when the deck runs out.
- The instants: FIRE and POISON, your next melee hit burns or poisons.
- Weapon cards: 1 step, no stamina, 5 swings (LIGHT or HEAVY, hit or miss);
  another weapon card replaces the one held. The claymore's two-handed (no
  shield, its own block); pike and dagger keep the shield.
- Readying takes the attack's wind-up and its stamina; shooting it then has
  1 step of wind-up and costs none. Hit while readying: the card stays in
  your hand, the stamina's gone. Readying drops GUARD.
- Starts with the longsword and kite shield; no gear screen, no 2H, no
  BACKSTAB.
OPEN: more instants (Martin's); winning cards and a run.

THE DRUID, AREAS, THE MAP, A TIME LIMIT (2026-12-14; replaces what's above
where they differ)
DECIDED (Martin)
- You're a druid: some sort of plant creature, not a human. Nature magic
  summons the weapons, made of wood; "bone saber", "bone greatsword" or
  the like. No crossbow: darts fire out of your arms. Mostly a change of
  colours. The enemies stay generic.
- Area spells like entangling roots, and fire sets them alight.
- The card mode isn't only the boss's room.
- LIGHT drawing a card is enough for now.
- A readied card runs out after 10 real seconds, not counting while the
  game's stopped waiting for you; no timer shown until the last second.
BUILT: art/druid.rig.json (tools/make_druid.py: the hero's joints and
clips, new parts; don't run it again once the druid's edited). Acts.AREAS,
new CARDS, DRUID_NAMES. The whole of Acts.MAP, from its start, as the
weapons mode. LIGHT's button is BACKSTAB while there's one to do.
PLACEHOLDER
- Wooden grips with bone blades (BONE SABER, BONE GREATSWORD); all wood
  with a long thorn (THORN PIKE, THORN DAGGER); a bark shield. Reach,
  damage and steps as before (the saber's blade bends a little).
- POISON DARTS: 3 at once, 8 degrees apart, 9 damage each.
- ENTANGLING ROOTS: 22 px round, 40 steps; enemies in it can't move, but
  can turn and attack. THORNS: 26 px, 80 steps, 4 damage each step an enemy
  moves in it. POISON CLOUD: 26 px, 50 steps, poisons enemies in it.
  Each: 4 steps of wind-up, 25 stamina, up to 100 px away. Locked on, they
  go on the target. Hit while growing one: the card stays in your hand.
- Fire: a FIRE ARROW passing over an area, or anyone burning in it, lights
  it; it spreads to areas touching it. Roots and thorns burn for 14 steps,
  setting everyone in them on fire (roots still hold), then they're gone.
  A poison cloud blows up at once: 60 to everyone in it.
- Your own areas don't hold, hurt or poison you; their fire and the blast
  do. Fire doesn't touch the map's shrubs.
- The time limit is only for the READY slots (not a weapon card's swings,
  nor FIRE / POISON on the blade); held WAIT counts as time moving.
- The deck: 18 cards (FIRE and FIRE ARROW twice, ROOTS twice).
- A mossy floor.

THE BOW'S A WEAPON CARD (2026-12-14)
DECIDED (Martin): the bow replaces his weapon like the others. Its LIGHT is
one shot, what HEAVY SHOT was (and called that); its HEAVY swings the bow
itself, like a quarterstaff; it knocks them back and ends in a step back
with i-frames: distance, and a dodge.
One card, one LIGHT, one shot: then it's gone.
BUILT: CARDS "bow", ITEMS "druid bow", the puppet's bow_swung. HEAVY SHOT
and FIRE ARROW aren't cards any more; only POISON DARTS is readied.
PLACEHOLDER
- OAKEN BOW, 2 in the deck (18 cards). Swinging it doesn't use its shot, nor
  does being hit while drawing it. A shot that hits
  draws a card and counts for NEW HAND, like any LIGHT.
- Held down, the wind-up (9 steps) runs on into the charge (up to twice the
  damage, 8 more); let go early, it's shot when the wind-up's done.
- FIRE or POISON put on the bow goes with the next arrow: that's the fire
  arrow now.
- Swung: 40, the quarterstaff's HEAVY; they're knocked 20 px off (the big
  knight too, not whoever roots hold), he goes back 24 over 2 safe steps. Thrown: 20, 60 px.

WHAT HE SEES, DRAWN FINER (2026-12-14)
DECIDED (Martin): the edges of what he can't see less blocky; pixelly is
fine. The bow stays as it is for now.
BUILT: shaders/shade.gdshader draws sight a pixel at a time (a straight line
to him), not by the 4 px squares, and it slides along as he moves. Who sees
whom still goes by the squares, as before.

A NEW HAND, THROWING, THE BOW HELD DRAWN (2026-12-14)
DECIDED (Martin): a way to draw a new hand, unlocked after 7 LIGHTs that
hit. THROW, to discard a summoned weapon: as much damage as its LIGHT; the
swords don't go far; the greatsword spins, then lets go. Bow shots are
charged by holding down the aim. The staff's bolt is out of the deck: it
doesn't suit a druid.
BUILT: CardDuel.new_hand, "right:throw" (CARDS hurl, spin), aim_bow
(drawing, loose, power; Acts.DRAW); main._draw_bow.
PLACEHOLDER
- NEW HAND: every card held is used, 5 new ones, no step; then 7 more.
  BACKSTAB counts as a LIGHT, so does the dagger's last one, thrown.
- THROW takes the LIGHT's stamina, draws no card. The greatsword 45 px after
  a 6-step spin (the spin itself doesn't hurt), the pike 110, the dagger 110.
  His own saber can't be thrown. What's on the blade goes with it.
- The bow: FIRE ARROW and HEAVY SHOT, once readied: up to twice the damage
  over 8 steps held; it turns with the aim; a hit stops it, still readied.
- HEAVY BOLT's card is kept, just not dealt: 19 cards now.

A STACK OF CARDS, THE BLAST'S LIGHT (2026-12-14)
DECIDED (Martin): clicking a card brings it to the front of the stack (the
bottommost) and it's shown bigger, so they look like cards, not a list of
options. A cloud going off casts a big light for a moment.
BUILT: main.card_stack, front; hud._hand_card. CardDuel._flash.
PLACEHOLDER
- A card that's aimed (attacks, grown ones) is picked by the same click, as
  before. One that isn't (weapon, shield, flame, readied) now takes a second
  click to play. The number keys do the same; a card keeps its number.
- Nothing brought forward: the newest is in front.
- The light: 83 px bright, 156 dim for a cloud (a campfire's 40, 88), less
  for an enemy; full for 4 steps, gone by 9. It shows him to enemies too.

BLASTS, THE ICE DAGGER (2026-12-14)
DECIDED (Martin): poison gives no light in his hand. Fire on a poison cloud
makes it explode, a lot of damage and noise; an enemy with the poison
status goes up in a similar way. The THORN DAGGER is now the ICE DAGGER:
only its look, name and type of damage (ice) change; it still steps in and
stabs, and its last use throws it. No freezing yet.
BUILT: CardDuel._explode and _combust, Acts.COMBUST, BLAST_NOISE; FireArt
.blast. ITEMS "ice dagger" (its parts in the druid's puppet: ice_hilt,
ice_blade; the weapons mode keeps the plain DAGGER). Acts.DAMAGE: the first
type of damage, ice: so far only the colour of its numbers and sparks.
PLACEHOLDER
- The cloud: 90 (was 60) to everyone in it, the druid too. A poisoned enemy
  that's alight: 60 to everyone within 20 px, itself too; one poisoned
  that it catches goes up as well. Its poison's used up.
- Heard 240 px off (not through walls): enemies go and look where it was.
OPEN: damage types: who's weak to or resists what; freezing.

THE SHIELD'S A CARD (2026-12-14)
DECIDED (Martin): his off hand is empty by default; the shield is a card,
OAKEN SHIELD.
BUILT: the "shield" kind of card, CardDuel.shield. Played, it's in his left
hand and there's GUARD; GUARD's button shows the hits it'll still stop.
PLACEHOLDER: 1 step to play; stops 5 hits, then breaks; 2 in the deck (20
cards now); a second one replaces the first; a flame in that hand puts it
away until the flame's gone. Empty-handed he's quieter (15, was 30).
DECIDED (Martin), after: shields stop arrows; a flame in his hand lights
him up like a small torch; his own thorns and roots don't hurt him, but
once they're alight the fire hurts him and a wooden shield he's holding.
BUILT: ITEMS block "arrows" (the shield's, in both modes; a weapon's block
doesn't); LIGHTS "flame"; Acts.SHIELD_BURN.
PLACEHOLDER: an arrow takes one of the 5 hits; the flame lights 16 px, dim
to 40 (a torch: 24, 56), poison's too, and not once it's on the blade; the
shield loses a hit every 3 steps he's alight (not while it's put away).

A FLAME IN HIS HAND, THE DAGGER STEPS IN (2026-12-14)
DECIDED (Martin): FIRE and POISON are a held flame, in his off hand once
cast, which he can throw as an attack or put on his weapon. The thorn
dagger's LIGHT has a bigger step, to get in on enemies.
BUILT: the "hand" kind of card, CardDuel.flame; "flame:throw" and
"flame:blade" (THROW and BLADE, where GUARD's button was: F and G).
Acts.HAND_THROW, SHOTS "thrown fire" / "thrown poison". Flames are drawn
in his hand, on his blade and on what he throws; poison's are purple. The
dagger's LIGHT goes 12 px (was 2).
PLACEHOLDER
- The shield's away while he holds one, so no GUARD (nor the greatsword's).
- Casting and BLADE take no step, as before; THROW takes 4, the stamina's
  paid when it's cast. One flame at a time.
- It goes out after 10 s of time moving, like what's readied.
- Thrown: 10 damage and the burn, or 5 and the poison; 100 px. Thrown fire
  lights roots, thorns and the cloud.
- The step is the DAGGER's in the weapons mode too.

THE DAGGER THROWN, EFFECTS THAT WAIT, FIRE (2026-12-14)
DECIDED (Martin): the THORN DAGGER's last use throws it. Any effects stop
while time's stopped. The burning animation wanted work.
BUILT
- Acts.CARDS "throw", CardDuel.throws: the last LIGHT or HEAVY is a shot
  (aimed and shown like one; LIGHT's button says THROW). What's on the
  blade goes with it; a LIGHT thrown that hits draws a card.
- main.world: the characters' time; fires, torches, the poison cloud,
  sparks and damage numbers all go by it.
- scripts/fire_art.gd: looping tongues of flame; burning ground catches
  from the middle out, chars, then dies to embers and smoke; people alight
  have flames on them (there was nothing before); the campfire too.
PLACEHOLDER: a throw does what the stab did (12 / 24), 110 / 130 px; a
BACKSTAB as its last use is still a stab; a throw that misses is lost with
what's on it; the shake and the white blink of a hit still finish when
time stops (they're under a quarter of a second or so).

TREES THAT DIFFER (2026-12-14)
DECIDED (Martin): variation in the trees' trunks, their canopies, and the
upper branches in the shadow.
BUILT: scripts/tree_art.gd, each tree worked out from where it stands (the
same every time): lumpy trunk and roots, canopy outline, branches, leaf
clumps, one of three greens. The shadow on the ground is cut from the same
drawing, branches a little darker. The shade that hides you follows the
outline; small gaps in the leaves are only looks, and so is the trunk's
shape (every trunk still blocks the same 8 px square).
PLACEHOLDER: the greens, how uneven the shapes are.

SNEAKING UP, ARROWS AT LOW WALLS (2026-12-14)
DECIDED (Martin): the first area longer, so you can sneak up on the first
enemies; crouching behind a low wall blocks arrows (they still go over it
at anyone standing).
BUILT: the first area is 160 px longer to the left, and you start at that
end (386 px from the nearest enemy, was 226). Trees in a row along its top:
shade to walk in, up to the shrub. Two more low walls. Duel.covered: a shot
stops at a low wall if someone low it would have hit is within
Acts.LOW_SHADOW behind it; the same for every shot, theirs and yours. A
skylight's glow moves with its patch; its corner marks are gone.
PLACEHOLDER: how much longer, where the trees and walls are. An archer
keeps shooting at the wall you're behind.

DAY AND NIGHT (2026-12-14)
DECIDED (Martin)
- A simulated day and night, not in every room: the first room is outside,
  the rest have roofs. A slider to change the time of day, or it runs: a
  full day in about 20 s.
- The sun goes directly overhead. Dark at night; long shadows in the
  morning, shorter as the day goes on; none at noon except under trees
  with a canopy.
- The shadows are ones you can hide in, on top of the light that's there.
- Skylights in the roofs and windows in the sides of buildings, light
  shining in through them.
- The day stops when time stops for the characters.
BUILT, both modes (they share the map): scripts/daylight.gd (the rules)
and shaders/sun.gdshaderinc (the look): the same sum, change both together.
Acts.DAY (numbers), Acts.MAP "outside", "trees", "skylights", "windows".
tests: card_checks _day. Dev: --time=0.3.
- The sun rises in the east (right) and sets in the west (left). Outside,
  walls, trunks, canopies, low walls and shrubs throw shadows; in the sun
  is lit, in a shadow by day is dim, night is dark (the same three as the
  torches, and the brighter counts).
- Inside: a skylight's patch slides across the floor, a window's beam comes
  in only when the sun's on its side; pillars block both.
- The bar along the bottom of the view: drag it to set the time (that
  stops the clock), the button at its left runs or stops it.
PLACEHOLDER
- A fight starts just before dawn (about 5 in the morning).
- Trees in the first room, a skylight in each big room, where the
  windows are. A trunk blocks walking, shots and sight; a canopy only
  throws shade. Windows can't be seen, shot or climbed through.
- All of Acts.DAY: heights, the longest shadow, how fast dawn comes.
- People's shadows are only looks. No moonlight. Clouds, weather: no.
- A dim glow round skylights and windows by day.
- The bar's for trying it out: where the time shows in the end is OPEN.

DARK AGAIN, SLOWER ARCHERS (2026-12-14)
- v0.12 had the card mode's map in evening light (Claude's change, not
  asked for): enemies saw you from right across a room. Dark again, the
  same as the weapons mode.
- DECIDED (Martin): the archer fires at least 3 times too fast. BUILT, both
  modes: a shot every 27 steps (was 9). PLACEHOLDER: draws for 10 (was 4),
  4 to lower the bow (was 1), then waits 12 (was 3); the clip's stretched.

## The duel

DECIDED (Martin, 2026-11-20)
- Free movement, as Pack-free.
- Every character is a top-down PUPPET (the puppet editor's rigs).
- The swings are SIMULATED: the weapon's hit is the puppet's actual blade,
  its real size, so dodges can be planned against it.
- Attacks and movement go in set STEPS. A swing is several steps (about 5),
  not one a frame.
- The big knight is the enemy; the hero has health, stamina and flasks as
  in GrimTactics.
- Every weapon has a light and a heavy attack.

BUILT (2026-11-20), all numbers PLACEHOLDER (scripts/acts.gd, DUEL_UNITS,
HERO, KNIGHT)
- Each attack is a clip on its puppet with one frame a step: frame 0 the
  rest pose, frame n the pose at the end of step n. Wind-up, swing, way back.
- The blade (the puppet's "blade" node) hits a body it passes over. Between
  two steps it's checked 6 times, both bodies moving as they go, so a fast
  blade can't skip past. A swing hits a body once.
- Only some swing steps hit (the overhead only on its last 2, once the blade
  is low; raised, the blade is drawn short, as seen from above).
- Knight: SWEEP (wind 5, swing 5, back 2), BACKHAND (only straight after a
  sweep, 60%; wind 2, swing 5, back 3), OVERHEAD (wind 6, swing 5 hitting on the
  last 2, back 3; steps forward 2 px a swing step). Chops when you're
  nearly straight ahead and not too close; otherwise sweeps. Turns 25
  degrees a wind-up step toward you, then is locked. Walks 3 px a step.
  600 health; hits 50 / 40 / 80. Greatsword blade 36 px.
- Hero: 1 MOVE (4 px a step), 2 ROLL (4 steps of 8 px; hits miss on the
  first 2), LIGHT (wind 2, swing 4), HEAVY (wind 3, swing 5 hitting on
  the last 2, steps in), 5 FLASK (2, heal 100, 5 steps), SPACE wait a
  step. 200 health, stamina 100 (light 20, heavy 35, roll 25; 4 back a
  step when not attacking, rolling or drinking). A hit pushes you 6 px back
  and you lose 2 steps. Longsword blade 15 px.
- The knight's swing still to come is drawn: the ground its hitting steps
  sweep (the next one brightest), the blade's ghost at each step, and the
  steps left at each blade tip. The hero's tool shows the same at the mouse.
- The knight pushes the hero aside; the hero stops at the knight.
- Turn by turn: steps play until your action ends, then wait for you. A
  walk stops when the knight starts an attack.

PLACEHOLDER
- The puppets and swings were made by a script (from the sketch); open them
  in the puppet editor (art/knight.rig.json, art/hero.rig.json) to change.
- The hero's facing turns straight to where you aim.
- The knight has no stagger / poise; the hero only the 2 lost steps.
- The ghosts show the whole swing from his current facing; the wind-up's
  turning can still move it.

SWING SPEEDS (2026-12-17)
DECIDED (Martin)
- More wind-up on most attacks.
- A swing speeds up as it goes: the middle step and the one after are the
  biggest, the first and last the slowest; it takes as long as before.
BUILT
- Degrees a step: knight's SWEEP and BACKHAND 20, 45, 65, 65, 30; soldier's
  SLASH 54, 107, 54; longsword LIGHT (one or two hands, to try) 27, 68, 68, 27.
- Wind-up drawn back fast, then slowing to a stop. PLACEHOLDER steps: SWEEP
  3 to 5, BACKHAND 0 to 2, OVERHEAD 4 to 6, SLASH 2 to 3, THRUST 2 to 3,
  longsword LIGHT 1 to 2. The archer already had 10.
- A block is judged 2 px nearer whoever swung than where the blade touched:
  it first touches him right at his side, so a swing he faced could get by.
- Not changed: the other weapons, the heavy cards, the beetle; OVERHEAD's and
  THRUST's swings (only their wind-ups).
- The greatsword's LIGHT too (after v0.31), as the knight's: 19, 42, 61, 61, 28
  degrees a step (was 50, 45, 35, 35, 45), the same arc, the longest in front.
- What's left of a frame when a step ends goes to the next one (every step
  used to catch for a frame). A blade is only checked against enemies near it.

THE SABER'S HOLD, SWINGS BACK (2026-12-17, after v0.32)
DECIDED (Martin)
- The saber's held diagonally across in front of him, edge out, so its
  first swing goes left to right. The other weapons' holds stay.
- LIGHT straight after LIGHT is the opposite swing back.
BUILT
- The saber and the greatsword (one or two hands; WEAPONS' longsword and
  claymore share them). Then it starts again from the first. Any step
  between (even a WAIT), GUARD or another weapon: the first swing again.
- The saber's first swing ends with it out to the right; the next step it's
  back across him. The greatsword ends on the shoulder both ways.
ASSUMED
- The swing back has the same damage, stamina and steps. The thrusts (pike,
  dagger), the bow and the beetle have none.

DRINKING A FLASK (2026-12-17, after v0.34)
DECIDED (Martin): drinking a flask has an animation.
BUILT: clip "drink" in the druid's and hero's puppets, one frame a step of
the 5: the left hand to the hip (the flask out), up, at the mouth, tipped
up, down again (the heal, as before, on the last). Part "flask" on hand_l.
ASSUMED
- The left hand drinks; what's in it alone (dagger, shield...) is put away
  for it, and so is a flame in it; a two-handed weapon stays in the right.
- Locked on, he still turns to face it while drinking (as before).
PLACEHOLDER: the flask's look: a round bottle the red of the HUD's flasks.

SOLDIERS' SWORDS, TORCHES IN HAND, THE CAMPFIRE (2026-12-17, after v0.33)
DECIDED (Martin)
- Soldiers hold their swords the way the saber is held now.
- A torch an enemy carries is in its other hand. Lanterns are held at the
  hip (as they were).
- A soldier with a torch has a torch swing too.
FIXED: the campfire's back stones were drawn over its flames.
BUILT
- The soldier's puppet: the saber's hold and its first swing (left to
  right), same steps and damage; its left hand forward. No swing back.
- Torches carried (and dropped) are the smallest flame. Lanterns stay at
  the side.
- The torch is in the soldier's puppet (node torch, flame at torch_tip),
  shown only on one carrying it. Torch swing (clip torch): drawn back past
  its left side, then across the front to the right, the sword lowered;
  hits as a blade does (blocked the same).
ASSUMED
- The torch swing sets him burning (fire, as a burning area does); a soldier
  with a torch picks it half the time instead of the slash.
PLACEHOLDER
- Torch swing: 2 steps wind-up, 3 swinging, 2 back, 1 waiting; 8 damage;
  steps forward 2 px a swinging step.

HOLDING A GREATSWORD (2026-12-17)
DECIDED (Martin): the greatswords (his and the knight's) aren't held out in
front while not swinging; smaller swords and daggers are fine as they are.
First held upright, then instead: on the shoulder, the blade resting on it
just above the hilt, angled diagonally behind the head. Flat (its full
length seen), so it's clear.
BUILT: the hold in the knight's, druid's and hero's puppets, one-handed or two, in the right hand, the left free. Wind-ups
lift it off the shoulder; the claymore's swings end back on it, the knight
goes back to it the step after. GUARD holds it across him as before. Only
looks: damage, reach and steps are the same. RigArt.blend turns the shorter
way round. The claymore's drawn over the druid's and hero's head (z 7), which
is as wide as their shoulders and hid it.
- Kept for later, not used: the upright hold, as clips (knight "upright",
  druid and hero "cm_upright", "cm2_upright") with their parts (blade@up...).
- Not changed: longsword, dagger, pike, bow, soldiers, spearmen.

THE DEAD, FLAMES, SNEAKING, ARCHERS, TESTING (2026-12-17, after v0.30)
DECIDED (Martin)
- Words in the middle that fade away, not over the card select: BOSS
  SLAIN, ELITE SLAIN (the elite room).
- A testing mode: no deck or hand, a drop-down to pick any card from.
- Locked on, areas are still aimed by hand; only shots and swings centre
  on who's locked.
- Sneaking is harder: walking upright in the dark was nearly silent.
- The dead fall over, in a couple of shapes, and don't vanish; the knight
  was an empty suit of armor, and falls to pieces. They drop their light.
- The campfire lights what's grown over it, and looks made: a ring of
  stones. Lanterns light nothing; someone holding an open torch who's
  poisoned, or in a poison cloud, sets it off.
- At least one more enemy in each room but the boss's.
- A little room in the first area with an arrow slit: you walk round.
- Archers shove you off with the bow when you're close, then draw a dagger.
- Sword swings step forward more.
BUILT: Duel.bodies, dropped, message, settling(), _fall_over();
CardDuel.flames(), pick(); clips fallen_back / _front / _side, fallen (the
knight), shove, stab, dagger_hold in the enemies' puppets. TESTING is on
the title. The card select waits until everyone's down and the words have
gone.
- A shove blocked drains stamina (and still pushes you). The archer keeps
  the bow in its other hand with the dagger out; once you've backed off it
  throws the dagger and shoots again.
- A flame in the druid's hand sets off poison he's in.
- Half of dropped lanterns stay lit; half break on landing and burn for a
  second, lighting poison, roots or thorns, then go out.
- TESTING has normal health and stamina; ENDLESS for either is in SETTINGS
  while you're in it.
- A room cleared, you run by default; going into a new one you're walking
  again, a couple of steps from the door (CardDuel._pace: from the start
  of its passage). Told to walk, you walk till the next such change.
ASSUMED
- The torches by the doors and dropped torches light what's grown too.
  Two soldiers (first and third areas) carry torches; the rest lanterns.
- The campfire can't be walked through.
- The way they fall: from the front, on their back; from behind, on their
  face; one in three crumples.
- A lantern that breaks or not is a coin toss, each time; torches don't
  break, they burn out after a while.
- The archer always has another dagger.
- The archer in the little room never leaves it.
- TESTING: the whole map as it is, enemies as normal;
  rooms give relics but no cards; a beetle picks from the beetle's cards.
- The SOUND rings also show upright while an enemy in sight hasn't
  spotted you.
PLACEHOLDER
- Steps: 45 px of noise on what he holds (60 with the saber), running 45
  more; crouching none (the saber: 7.5).
- A dropped torch burns 200 steps, then dies down over 100; a broken
  lantern 14 (about a second). A shove blocked: 25 stamina. The dagger
  thrown: 12 damage, 110 px.
- LIGHT steps 10 px with the saber (was 4), 12.5 with the greatsword (was
  5); HEAVY 17.5 (was 10).
- Shove: within 20 px, 5 damage, 20 px; stab 15; the bow again at 70 px.

CASTING (2026-12-17)
DECIDED (Martin): more wind-up, or casting animation, on most of the spells;
they flew out too easily. FIRE and POISON: calling the flame up is the slow
part; the throw was right, so only 1 step more.
BUILT: clips in the druid's puppet, a frame a step: cast_flame,
cast_throw, cast_grow, cast_darts, cast_shape. Acts.HAND_THROW, GROW; a "ready" card's `cast`.
PLACEHOLDER, steps of wind-up: FIRE and POISON called up 0 to 6 (the flame
grows in his hand meanwhile), then thrown 2 to 3; ROOTS, THORNS, POISON CLOUD 4 to 8; POISON DARTS readied 4 to 6,
then shot 1 to 3; WILD SHAPE 3 to 8. One more step back after an area. A hit during any of them stops it.
DECIDED (Martin), after: a quick animation for putting it on a weapon.
BUILT: cast_blade, Acts.COAT: his hand runs along the blade, alight behind
it. PLACEHOLDER: 3 steps; the bow has the steps but no clip.
- Not changed: the beetle's SPIT.
DECIDED (Martin), after:
- Summoning a weapon has an animation, and that's its wind-up.
- A tag on a card lets him move while casting it; he can't do another action
  without cancelling it.
- A card's used when its cast starts, not when it succeeds: interrupted or
  cancelled, it's lost.
BUILT: cast_summon, Acts.SUMMON: what he held shrinks away, the new one grows
in his hand (the old one's only lost once it's grown). CARDS `walk` (a boot on
the card). CardDuel.cast: the cast goes on a step with each step he walks or
waits; time stands still between, as ever. A pip over him for each step of it.
MOVE is picked when it starts.
ASSUMED
- `walk`: FIRE, POISON, POISON DARTS, the weapons (what ends up in his hands).
  Held still: ROOTS, THORNS, POISON CLOUD, WILD SHAPE, HEAVY BOLT. Those can't
  be cancelled, only hit out of.
- Steps: ICE DAGGER 3, THORN PIKE 5, OAKEN BOW 5, BONE GREATSWORD 7.
- While casting: no running, no stamina back; GUARD cancels; CROUCH, LOCK and
  NEW HAND don't. The stamina paid is lost too.
- Hit while throwing the flame, shooting what's readied or lighting the
  weapon: still kept (that card's cast was finished).
DECIDED (Martin), after: the shield's summoned too. Halfway through it starts
blocking, and can take 1 hit that doesn't come off its limit.
BUILT: OAKEN SHIELD grows in his left hand as he raises it (4 steps, walking
allowed). From step 2 it stops one hit from the front, arrows too; a second
one before it's grown gets through (and the card's lost).
ASSUMED: grown, GUARD stays up by itself.

HANDS (2026-11-20)
DECIDED (Martin)
- Both hands can hold something. The bottom row has a left hand and a right
  hand button, named for the item in it (LONGSWORD, KITE SHIELD, WOODEN
  STAFF; shortened if too long). Tapping one opens a menu of what the item
  can do: a weapon its light and heavy, a shield BLOCK, a wand or staff its
  spells.
- Kite shield BLOCK: a hit from the front does no damage. A block is a step
  facing the way you pick; the tool stays picked until you pick another, so
  you keep blocking a step at a time.
BUILT: left hand kite shield (BLOCK), right hand longsword (LIGHT, HEAVY).
A hand's button shows its picked option underneath. PC: 3 and 4 open the
left and right hand's menus.
PLACEHOLDER
- "The front" = the half in front of where he faces (180 degrees). Where
  the blade first touches him decides it.
- A block costs no stamina, and stamina comes back while blocking.
- A blocked swing is spent: it can't come round and hit from the side.
- On the phone a block is one tap (no second tap to confirm).
- The hero now holds the longsword in one hand; the shield and the block
  pose were added to art/hero.rig.json by a script.
- No wand / staff / spells yet; the menu is ready to list them.

GEAR (2026-11-20)
DECIDED (Martin)
- New items: two-handed claymore and bow, one-handed crossbow, a staff.
- Bow: ARROW, FIRE ARROW and HEAVY SHOT (its special, a heavier shot); it
  draws back first (wind-up).
- Crossbow: BOLT and POISON BOLT, no real wind-up, but it must be loaded
  (RELOAD) before it shoots.
- Staff: BOLT and HEAVY BOLT. Spells use stamina and have a cast limit per
  rest; 20 for now.
BUILT
- Gear screen after THE KNIGHT: tap a hand to go through the items; a
  two-handed item fills both hands. One-handed items go in either hand (the
  left hand plays the clips mirrored).
- Shots fly a set distance a step and hit the first body they reach. The
  preview shows a mark where it'll be each step and the steps until it hits.
- RELOAD from the menu happens at once (no aiming); a spell's casts left
  show in its menu; empty crossbow or no casts: the hand's button wiggles.
PLACEHOLDER
- All the numbers (Acts.ITEMS, Acts.SHOTS, Acts.BURNS). Fire: 6 a step for
  5 steps. Poison: 3 a step for 12 steps. Hit again: back to full.
- Casts are per spell (20 each), for the whole fight (there's no rest yet).
- The crossbow starts loaded; reload takes 4 steps; it can't be loaded with
  one kind of bolt: you pick BOLT or POISON BOLT when you shoot.
- Arrows and bolts are unlimited.
- The heavy shot uses a normal arrow.
- A shot in the air only moves when steps play (like his swings), so after
  shooting you wait (or act) for it to arrive.
- Items' looks and clips (made by a script, scratchpad make_hero.py; the
  hero rig was rebuilt for this).

STAGGER (2026-11-20)
DECIDED (Martin): "we need a stagger mechanic".
BUILT, PLACEHOLDER: the knight has 100 poise. Your hits' damage adds up
(burns don't); at 100 he staggers: what he was doing stops, 4 steps reeling.
8 steps without a hit and it's back to 0. A thin line under his health bar
shows it filling. The hero's own stagger is still the 2 lost steps.

TWO ITEMS A HAND, TWO-HANDING, TRICK WEAPONS (2026-11-20)
DECIDED (Martin; "yes for all assumptions for now")
- Two items in each hand. The gear screen has two slots a hand; in the
  fight a hand's menu has SWAP, to its other item (1 step).
- Two-handing: a one-handed melee weapon's menu has TWO HANDS (back with
  ONE HAND). The other hand's item is put away and its button goes until
  you let go. Two-handed, a melee weapon can BLOCK (aimed like the
  shield's); a weapon block stops half the damage. Two-handing does
  nothing else.
- The claymore can be held in one hand: more stamina, less damage than
  two-handed. The bow stays two-handed only.
- Trick weapons, like Bloodborne's: TRANSFORM in the menu switches form
  (1 step); no transform attacks yet.
  - QUARTERSTAFF (two-handed): LIGHT a quick strike, HEAVY a wide sweep;
    turns into a BOW (ARROW, FIRE ARROW, HEAVY SHOT).
  - GREATSPEAR (two-handed): LIGHT a long thrust, HEAVY a lunging thrust;
    separates into a SPEAR STAFF (left hand: BOLT, HEAVY BOLT) and a
    SHORTSWORD (right hand: LIGHT a fast stab, HEAVY a slash, shorter and
    cheaper than the longsword). The halves stay together; TRANSFORM joins
    them back.
PLACEHOLDER
- All the new numbers. One-handed claymore: about 1.5x the stamina, 0.7x
  the damage.
- Going to two hands and back takes 1 step too.
- A two-handed-only weapon (bow, quarterstaff, greatspear) can BLOCK too.
- A weapon-blocked hit does half damage but doesn't knock you back.
- A weapon keeps its form when swapped away and back.
- Casts are counted per item (two staffs would share them); a crossbow's
  loaded or not per slot.
- Swapping to a two-handed item takes both hands; swapping away from it,
  if the other hand's item is two-handed too, that one takes both.
- The shortsword can't be two-handed (the spear staff is in the other hand).
- SWAP, while the greatspear is split, is in the menu of the hand whose
  slot it's in (the SHORTSWORD's, when it's in the right hand).
- New items' looks and clips made by the script (scratchpad make_hero.py).
BUILT: all of the above. Gear screen: two slots a hand, the top one held
first (the second dimmer). Starting gear: kite shield / staff, longsword /
claymore.

TOGGLES: LOCK, 2H, GUARD (2026-11-20)
DECIDED (Martin)
- A two-handed toggle and a lock-on toggle; shielding is a toggle too.
- The block lasts until you dodge (roll). Attacks don't cancel it for now;
  when there are weighted attacks, the heavy ones could.
- While shielding, stamina comes back slower.
- 2026-11-21: attacks DO cancel it (the longsword's should). Some don't:
  standard spear attacks keep the shield up while attacking; if hit, fine,
  they keep attacking while getting hit. A one-handed PIKE added for it.
- Everything drops it except certain attacks for certain weapons, and
  walking ("easier that way than list everything that does"). Waiting
  doesn't cancel it either. Holding WAIT goes through steps slowly.
BUILT
- Three toggles above the bottom right, lit when on: LOCK (Q), 2H (E),
  GUARD (F). BLOCK, TWO HANDS and ONE HAND left the menus.
- LOCK: tap it, then tap (click) an enemy to lock on to it (Martin: the
  cursor turns into a reticle, and it needs an enemy picked to go ahead).
  Until then LOCK blinks and other taps on the arena do nothing; LOCK again
  stops picking. Locked: corner marks on that enemy; the hero faces it
  while walking, waiting, drinking; shots (arrows, bolts, spells) aim
  themselves at it (on the phone, one tap does them). Melee swings are
  still aimed (Martin: their reach shows, so it makes sense not to have
  them auto), and so are MOVE and ROLL. LOCK while locked lets go; it lets go when that enemy dies.
  On the phone (no cursor) every enemy pulses with a reticle while picking.
- 2H: the right hand's item in two hands, else the left's; again lets go.
  1 step.
- GUARD: the shield's (or the two-handed weapon's) block is up whatever
  the hero does, in front of where he faces (a faint arc shows it), until
  anything but walking, waiting or a "keeps guard" attack (roll, attacks,
  FLASK, SWAP, 2H, TRANSFORM all drop it).
- Holding WAIT (or Space) waits a step every 0.3 s (PLACEHOLDER) until let
  go. Nothing to block with: GUARD
  wiggles.
- PIKE (either hand): its LIGHT ("keeps guard") leaves GUARD on, and the
  shield blocks while it thrusts; its HEAVY drops GUARD.
PLACEHOLDER
- Starts with LOCK and GUARD off. Turning LOCK or GUARD on or off takes no
  step.
- Guarding: stamina back 2 a step instead of 4. Walking with it up isn't
  slower.
- Pike LIGHT keeps the guard, HEAVY drops it. Pike numbers: LIGHT wind 1,
  swing 2, back 1, dmg 25, st 15; HEAVY wind 2, swing 3, back 2, lunge 3,
  dmg 50, st 30. Its look: shaft 20 px with a small steel head.
- Swapping or transforming to something with no block turns GUARD off.

GEAR GRID (2026-11-20)
DECIDED (Martin): the gear screen is a grid of icons; hovering shows the
name (it used to cycle through them all).
BUILT: two slots a hand down each side (top held first), the items in a
grid 5 across between. Tap a slot (it lights), then an item to put it there;
the item in the picked slot lights in the grid. The name of what the mouse
is over shows under the grid; on the phone (no hover), what was last
tapped.
PLACEHOLDER: icons are the puppet's own item art (long ones diagonal, as
big as whole pixels fit). The kite shield is seen from above, so its icon
looks like a thin curve (like a bow); a face-on icon would need drawing.

TUNING (2026-11-20, Martin)
- Quarterstaff 20% longer (more range). Claymore: bigger crossguard, blade
  20% shorter.
- Bow and staff attacks need a bigger wind-up. PLACEHOLDER: 2 more steps
  each: ARROW / FIRE ARROW 5, HEAVY SHOT 7, BOLT 3, HEAVY BOLT 5 (the
  quarterstaff's bow and the spear staff too). The draw / raise is spread
  over the longer wind-up.

ROOMS AND ENEMIES (2026-11-20; the run became ONE MAP 2026-11-21)
DECIDED (Martin: "go with your picks"): a short run of rooms (4), the knight
in the last; doorways always open; pillars in some rooms; enemies stay in
their room; dying = back to room 1, no refills between rooms (a rest spot
later). Basic enemies: SOLDIER (short sword, quick, weak, staggers easily),
SPEARMAN (keeps a bit of distance, thrusts), ARCHER (keeps away, shoots);
2, 3, 4 a room. Enemies can't hurt each other.
Also (Martin): line of sight: never seen = blank, seen before = greyed (you
see the room, not the enemies), remembered after dying. Pan as far as the
hero being at the edge of the screen. The menus down the sides so the view
is more square. Ranged attacks have limits; a GREATBOW reaches the
farthest. Agreed: rooms up to 2x the screen, the camera follows, drag to
look; enemies notice you once they see you; lock only what you can see;
ranges staff 100, crossbow 120, bow 160, greatbow 240 px; greatbow
two-handed ARROW + HEAVY SHOT, longer wind-up, harder hits, no fire arrow.
BUILT (step 3-4): the run (Acts.ROOMS): 4 rooms, doorways in the right
wall, pillars in rooms 2 and 3, the knight in room 4; dying starts again
in room 1, the hero's seen squares kept. Sight in 4 px squares (Acts.FOG):
the floor in sight is very dark grey, seen before is greyed back toward
black, never seen is black (walls too); enemies, their swings and shots
only show where you can see. The view is a 216 px square in the middle;
the left column has health, stamina, flasks, MOVE, ROLL, the left hand,
LOCK, back; the right column the knight's health (in his room), FLASK,
WAIT, the right hand, 2H, GUARD. A hand's menu opens on the view beside
its button. Drag the view (right mouse on PC) to look around; doing
anything puts it back. On the phone a tap on the view is done when you let
go (so a drag can look around instead). Shots stop at their range; the
aim preview too.
BUILT (step 1-2): any number of enemies in a fight (Acts.FOES), each
choosing its own attacks; the hero's swing hits every enemy it sweeps; a
walk stops when any enemy starts an attack; won when all are dead. Their
swings show as ghosts like the knight's; the smaller ones get a small
health bar over them once hurt. Puppets by scratchpad make_foes.py.
PLACEHOLDER: all their numbers (Acts.SOLDIER / SPEARMAN / ARCHER), looks,
and AI; an archer waits 3 steps after each shot. The rooms' sizes, pillars
and who's where. Sight has no distance limit (a room with no pillars is
all seen at once). Pillars don't stop blades. The camera can look past the
room's edge (blank). Greatbow numbers and look. Dev: --foes=..., --room=N.


ONE MAP, DOORS, AGGRO (2026-11-21)
DECIDED (Martin): rooms were very hard to get between (the doorway too
close to the wall); one connected map instead. Doors separate the rooms
for now; the boss has a door that closes behind you when you enter.
Enemies only come for you once they see you AND you're within aggro range.
Agreed: the four rooms become areas of one map, snaking (1 top left, 2 to
its right, 3 below 2, the knight's left of 3), joined by halls; anything
not floor is wall (blocks walking, shots, sight); fog over the whole map;
dying: back to the start of area 1, everything reset, seen kept.
BUILT: Acts.MAP (areas, halls, doors, pillars, foes). Walking into a closed
door opens it (that step), and the walk goes on through. The boss door
(dull red) shuts once you're fully in the knight's area and won't open
while he lives. Won when the knight dies. Enemies wake on sight within
Acts.AGGRO (or when hit), then keep after you; out of a straight line
they find the way round walls and pillars (a closed door stops them).
Tapping somewhere out of a straight line, the hero walks the way round
too (the dots show it). Walking into a wall at a slant slides along it.
Archers walk until they can see you before shooting.
PLACEHOLDER: halls 40 px wide, 60/60/40 long; doors 8 px thick, mid-hall;
aggro 100 px for every enemy (the knight too); enemies can't open doors;
enemies hit before they've seen you still wake; once awake they never give
up; the walls are thin lines on the edge of the wall squares. Dev:
--room=N starts in area N.

HIDDEN (2026-11-21)
DECIDED (Martin): like a D&D thief, attacking from hiding for a sneak
attack; make a status for not spotted / hidden first. The sneak attack
itself will be a skill on a weapon or a catalyst (maybe a thief catalyst),
thought about later.
BUILT: Duel.hidden_from(enemy): the hero is HIDDEN from an enemy until it
spots him (sees him within aggro, or is hit). A shut eye over each enemy
he's hidden from. It does nothing yet.
PLACEHOLDER: hidden is per enemy (as in D&D, hidden from a creature); the
shut eye; once spotted there's no hiding again (they never give up).

SHRUBS, LOW WALLS, CONES, TURNING (2026-11-21)
DECIDED (Martin): shrubs and low walls to hide behind or within. Arrows
and spells pass over both (but not at someone crouching behind a low wall:
2026-12-14). You can look out of a shrub you're in, but
your vision range in one is much lower. Enemies have a cone of vision;
turn speed applies to all their turning. Enemies can hide in shrubs and
behind low walls too (none do it on purpose yet; later maybe ambushes).
An enemy that's lost sight of you stays alerted (not built: they still
just keep after you). Put some walls and shrubs around and see.
BUILT: Acts.MAP shrubs and low walls. Shrubs: walk through, nobody sees
through one; in one you see Acts.SHRUB_SIGHT px; someone in a shrub is
seen only by someone in it or touching it. Low walls: block walking; you
see over them; someone within Acts.LOW_HIDE px of one is hidden from
the far side. Shots go through and over both. Enemies spot you only in
Acts.CONE ahead of them. Each enemy's `turn` (degrees a step) now limits
all its turning. The hero only sees and locks on to enemies he can see
by these rules too.
PLACEHOLDER: cone 120 degrees; shrub sight 40 px; low wall hide 8 px;
turn speeds are the old wind-up ones (knight 25, soldier 40, spearman and
archer 30); where the shrubs and walls are; their look (muted green,
lighter-edged block).
OPEN: ALERTED status: later.

CROUCH (2026-11-21)
DECIDED (Martin): crouching behind a low wall, you can't see anything
past the wall. Standing next to a low wall, you can't see anything
crouching right next to the far side, and that grows the further you are
from the wall. Crouching: slower walking, less sound. Besides that (and
sound) it doesn't help at all. Anything but moving and waiting takes you
out of crouch (you can get a ranged attack off, but not stay crouched;
maybe a special weapon could, or staying crouched after a crouching melee
kill, later). The rules are the same for everyone. The start of the
enemies' cones shows while crouching.
BUILT: a CROUCH toggle (C, left side). Unit.crouch; Acts.HERO crouch_walk;
low walls as above (Acts.LOW_HIDE, LOW_SHADOW, LOW_SPREAD); standing next
to a low wall no longer hides you. Dev: --crouch starts crouched.
PLACEHOLDER: crouch walk 2 px a step (half); seeing nothing past a low
wall when crouching within 8 px of it; the shadow 8 px + 1 px for every
4 px the viewer is from the wall; the cone starts are two dotted lines
16 px long; no crouching pose; being hit doesn't stand you up; crouching
mid-walk only slows the next walk.

SEEING OVER (2026-11-22; replaces the low-wall shadow above)
DECIDED (Martin): standing, only a short distance past a shrub or low wall
is hidden, and only to someone crouching or something low (a dog, a rat,
a spider); crouching, shrubs and low walls block vision like a full wall
(the fog too). A small sketch of an enemy where it was last seen before
it disappeared or became hidden.
BUILT: standing, you see over shrubs and low walls; someone crouching (or
an enemy with "low") within Acts.LOW_SHADOW of one, past it, is hidden;
in a shrub is still hidden unless you touch it or are in it; from in a
shrub, still only Acts.SHRUB_SIGHT. Crouching, shrubs and low walls stop
sight and the fog. Unit.sketch: an enemy out of sight is drawn flat
grey where last seen, until seen again, dead, or you see the spot and
it's gone.
PLACEHOLDER: the short distance 8 px (the same however far away you
are); the sketch colour; no low enemies exist yet.

MOVE'S WAYS OF WALKING (2026-11-22)
DECIDED (Martin): with MOVE selected, tap/click it again for its
settings: click and that's where you'll go (as before); hold the button
down and the hero walks straight toward the cursor, adjusting as it
moves, and letting go just stops him (not on to that point); and one
step's worth in that direction at a time, good for combat.
BUILT: main.walk "to" / "hold" / "step" (WALK TO, HOLD, 1 STEP; shown
under MOVE). Duel "steer": one step straight toward a point (slides along
walls; no way round). HOLD steps every HOLD_T while held. The preview
shows the one step for HOLD and 1 STEP. main.STEER_T.
PLACEHOLDER: the names; HOLD's pace 0.12 s a step, one straight after
another with no gap (Martin: 0.3 with a pause was jarring, too stilted); an
enemy starting an attack stops HOLD until you press again; on the phone
1 STEP is aim then tap again, like the other tools, and HOLD steers
where your finger is (dragging steers rather than moving the view);
HOLD is the default (Martin, 2026-11-24; was WALK TO).

THE VIEW (2026-11-22)
Tried: the view leaning toward the mouse. Martin: "i actually hate the
auto scroll around": taken out.
Moved off with the right button (or a drag), the view no longer snaps
back when you do something: it scrolls back (main.HOME_RATE, eased).
PLACEHOLDER: the scroll back takes about a second.

SOUND (2026-11-22)
DECIDED (Martin): weapons and armour make noise; noise is linear, every
item's noise added up. It goes out from you in rings: the outer 30 is
low (an enemy turns, not suspicious), the 30 inside that medium (turns
and comes to look), anything nearer loud (turns and is alerted). 40
noise: 10 medium, then the full 30 low; low-noise gear never gets past
low; past 60 the loud just grows. Plate mail in a shrub: the enemy
comes to look and finds you. The ring shows only while crouching, and
so does whether you've been spotted (the shut eyes); standing, noise
still works, you just don't see it.
BUILT: ITEMS noise; Duel.noise() (held items added up, halved
crouching); anything but waiting makes it, each step; Acts.NOISE_BAND.
Low: the enemy turns to where it heard you. Medium: it walks there and
stays, facing it. Loud: it spots you. Walls and closed doors stop sound.
Dotted rings while crouching; the shut eyes now only while crouching.
PLACEHOLDER: bands 30 px; crouching halves noise; waiting is silent;
attacks no louder than walking; loud = spotted (there's no ALERTED yet);
after looking it stays there; pillars, shrubs and low walls don't stop
sound; item noise: claymore, greatspear 30; greatbow 20; longsword,
kite shield, pike, quarterstaff, crossbow 15; staff, bow 5; no armour yet.

SPOTTED FROM OFF THE VIEW (2026-11-23)
DECIDED (Martin): an enemy off the screen that spots you: a little ! in
a circle flips up at the side, then a dot on the edge of the screen says
where it is, while it knows of you.
BUILT: DuelHud._alerts: the ! flips up on the view's edge on the line
from the hero toward it, then a 3 px dot there; gone once it's on the
view, dead, or doesn't know of him. Enemies that know of him from the
start don't flip up.
PLACEHOLDER: flips up in 0.12 s, stays 1.2 s; 6 px in from the edge;
the danger orange; shows standing or crouching; an enemy on the view but
out of sight (behind a wall) gets no mark; a dot, no arrow.
ON THE VIEW (2026-11-23), DECIDED (Martin): an enemy on the screen that
spots you gets a smaller ! too (like Metal Gear Solid).
BUILT: a smaller ! in a circle (3 px) flips up over its head, the same
timing. PLACEHOLDER: only if you can see it; 7 px over its body.
VIEW RANGE (2026-11-23), DECIDED (Martin): enemies see further.
PLACEHOLDER: Acts.AGGRO 100 -> 160 px.

LIGHT (2026-11-23)
DECIDED (Martin): lighting and shadows, for stealth. Light sources like a
campfire or a torch: a torch either side of each door, a lantern on every
enemy, a campfire somewhere to see what one looks like. Later, outside or
an overworld: a sun, all the light from one direction, or overhead with
no shadows except from trees; a few places it could be.
DECIDED (my suggestions, not objected to): fixed lights first; walls,
pillars and closed doors throw shadows, low walls and shrubs don't;
three steps, lit / dim / dark; less light, seen from less far, the same
for everyone.
BUILT: each square lit, dim or dark (Duel.light, light_at); MAP dark
(lit only by its lights; maps without it are all lit, like the knight's
arena); MAP lights; Acts.LIGHTS torch / campfire / lantern; Acts.SUNS
noon / morning / evening (MAP sun; dev --sun=morning shows the map
outside). Spotting: someone dim is seen only within DIM_SIGHT, dark
within DARK_SIGHT, lit as far as the one looking sees (an enemy: AGGRO;
the hero: what's in sight). Dim and dark squares in sight drawn darker
(puppets aren't); torch, campfire and lantern drawn small.
PLACEHOLDER: torch lit 24 / dim 56 px, campfire 40 / 88, lantern 12 /
32; DIM_SIGHT 80, DARK_SIGHT 40; shading 0.4 dim, 0.7 dark; the sun's
shadows 24 px (morning from the east, evening from the west), shadow =
dim; torches on the side you come to each door from; the campfire at
(700, 140) in the second area; lights don't flicker (only the flames);
no trees yet; the hero carries no light; crouching doesn't change it.
IN THE DARK (2026-11-23), DECIDED (Martin): anyone in the dark (the
hero too) is drawn as a light grey outline, not in colour; dim is full
colour. BUILT: DuelView._unit. PLACEHOLDER: outline #a29d92, 1 px, filled
#070606; enemies carry lanterns, so it's mostly the hero.
DITHERED EDGES (2026-11-23), DECIDED (Martin): the light dithers out
instead of hard lines, still with lit and dim areas. BUILT:
shaders/shade.gdshader (the fog and the light; the light smoothed and
dithered 4x4 between lit / dim / dark, on the world's pixels). Only the
look: who's seen still goes by the square's own lit / dim / dark.
PLACEHOLDER: smoothed over about 3 squares (12 px) each way.
Into the dark, too (2026-11-23), DECIDED (Martin): going into the dark
dithers into the outline the same way; half in, half of you is outline.
BUILT: the outlines drawn over everyone, shown only on the pixels that
are dark (shaders/dark.gdshader; shaders/light.gdshaderinc shared with
the floor).

BOW TIMING (2026-11-23)
DECIDED (Martin): drawing a bow takes longer, and so does the end of the
shot (not a cooldown), so you can't loose two arrows before the enemy
knows of the first.
BUILT: wind and recovery longer; the bow clips stretched to fit.
PLACEHOLDER: bow and quarterstaff bow arrow / fire arrow wind 5 -> 7,
rec 1 -> 3; heavy shot wind 7 -> 9, rec 1 -> 3; greatbow arrow wind
7 -> 9, rec 1 -> 3; heavy shot wind 9 -> 11, rec 2 -> 4. Crossbow and
staff unchanged.

LIGHT ATTACKS STEP FORWARD (2026-11-23)
DECIDED (Martin): the melee LIGHT attacks carry you forward a little, as
in Dark Souls, not slashing on the spot. The pike's LIGHT with the
shield's GUARD up stays put; without GUARD it steps forward too.
BUILT: on the swing steps only (like the heavies).
PLACEHOLDER ("fine for now"): about 4 px in all: longsword 1 px a swing
step (4), claymore 1 (5), quarterstaff / greatspear / pike / shortsword
2 (4).

SOUND, YELLS, PATROLS, SIGHT, BACK ATTACKS, DAGGER (2026-11-23)
DECIDED (Martin):
- Hearing never spots you; only sight does. A low sound: it turns to
  where it was. Medium: it walks over at half speed to look. Loud: it
  goes over at full speed. Finding nothing, it goes back to its post or
  patrol.
- An enemy yells when it spots you, or when you hit it from hiding; the
  yell reaches further than other sound and alerts anyone who hears it,
  so a fight in a room pulls in most of the room.
- Patrols: some enemies walk a route; others stand (a guard at a fire).
- Enemies see further; walking round to their back mustn't be trivial.
- BACK ATTACKS, and you can be heard first: heavy gear (and later armour)
  gets you caught. A DAGGER.
BUILT:
- Sound as above. After reaching the spot (or just turning, for a low
  sound) it looks LOOK_STEPS, then walks back at half speed.
- Yell: hears it within YELL px, not through walls or closed doors; those
  that hear it come for you (and get the "!"). They don't yell on in turn.
  One killed in a single blow doesn't yell.
- Patrol: a list of points on the map's foe, walked round at half speed,
  waiting PATROL_WAIT at each. The test map: the two soldiers in the big
  lower-right area patrol; the rest stand.
- Sight: a wider cone, further, and a sense all round when you're near
  and standing (not crouching).
- (Replaced, same day, by FROM BEHIND and BACKSTAB below.)
- DAGGER: one-handed, quiet, fastest light; its BACKSTAB does more.
  Its art is a short shortsword; its clips are the shortsword's, quicker.
  On the gear screen (now 6 across).
PLACEHOLDER: AGGRO 160 -> 200, CONE 120 -> 180 degrees, NEAR_SENSE 24,
YELL 160, CALM_WALK half, LOOK_STEPS 6, PATROL_WAIT 4; BACK_ATTACK reach
16, behind 45 degrees, 3x damage (dagger 5x), hold 4 (now BACKSTAB's). Dagger: noise 5;
light wind 1 / swing 1 / rec 1, 12 dmg, 10 st, 2 px forward; heavy 2/2/2,
24 dmg, 20 st, 2 px forward each swing step. Patrol routes.

FROM BEHIND AND BACKSTAB (2026-11-23)
DECIDED (Martin): special attacks appear when their conditions are met.
A normal attack from behind gets a bonus, mid-fight too; if the enemy
hadn't noticed you, the sneak bonus as well. Close enough behind an
enemy, you can BACKSTAB: humanoids only; that's the one with the big
damage.
BUILT:
- FROM BEHIND: any melee hit (LIGHT or HEAVY) landing within 45 degrees
  of straight behind: +25%; it hadn't noticed you: +25% more (x1.5). (Martin, 2026-11-24; was +50% each.)
  The knight too. Not shots.
- BACKSTAB: first in a melee hand's menu while you're within reach of a
  humanoid enemy, behind it, that hasn't noticed you; the hand's button
  flickers. Once started it can't fail: the enemy's held from the start.
  Wind (the LIGHT's), the stab (2x the LIGHT's damage; the dagger adds 1x: 3x; Martin 2026-11-24, was 3x and 5x), both
  held still, then the LIGHT's recovery. Its stamina is the LIGHT's.
  Gone from the menu: back to the LIGHT.
- "humanoid" on the soldier, spearman, archer and knight; the knight
  can't be backstabbed (Claude's default, Martin didn't say).
- A melee attack (or BACKSTAB) started crouching keeps you crouched
  (Claude's call: otherwise standing up within NEAR_SENSE always gets
  you noticed, so the sneak bonus could never land in melee).
PLACEHOLDER: +50% / +50%, 45 degrees, BACKSTAB reach 16 / 3x / hold 4,
its art (the LIGHT's swing, held on its last frame).

OPEN
- Martin played v0.1 on his phone (2026-11-20).

---

# The raptor fight (kept from Pack-free)

Nothing new goes into the game until it's agreed here. One thing at a time,
each finished (works, nothing half-built, Martin has played it and is happy)
before the next starts.

Labels:
- **DECIDED**: Martin's call.
- **PLACEHOLDER**: mine, standing in until Martin decides.
- **LATER**: an idea written down so it isn't lost. Not for now.
- **OPEN**: a question still to answer.

Order: the fight, then levelling, then the run.

---

## 1. The fight (in the game)

DECIDED
- (2026-11-04) We work on THIS version, Pack-free: free movement and free
  aim, no grid. Games/Pack (hexes) is set aside; if this is ever dropped,
  small hexes are the next thing to try.
- Turn-based with BEATS (confirmed 2026-11-04).
- Attacks can have directional options. Hovering shows what that way hits.
- BITE: aimed in front of you. Aimed to a side, the jaws sweep round from
  ahead to there (2026-11-03).
- LEAP is one action: a forward jump attack or a back hop. The jump slams
  an oval just over the size of the body where it lands (2026-11-04).
- The hunters' hits follow their swing (the sword's hit is where the blade
  sweeps). They may get different attacks later; these do for now.
- You start with one Skreel ally. HOWL only calls it back once it's down.
- MARK takes a beat and marks a hunter for the ally to go for.
- Raptor body only for now.
- Reach rule: anything that changes an attack's distance adds choices. It
  never replaces them (leap 24-32 px, with more reach 24-40).
- (2026-11-04) The base moves designed on hexes (tail whip, hip check, arm
  combo, below) carry over as they are.
- (2026-11-04) The monster PUSHES hunters: with attacks (the arm combo), and
  with movement too.
- (2026-11-04) Walking into a hunter just moves it as you move: your body
  pushes against its circle, no shove. It does NOT stop its attack (maybe
  for a bigger monster, later). BUILT.
- (2026-11-04) The attacks stay where they were in the plan below.
- (2026-11-06) AIMING shows which way an attack goes: stripey chevrons
  moving through the hit area in its direction (round a sweep's arc, out to
  the side for the hip check, ahead for the arm combo); a burst (the leap
  slam, later a fireball) shows rings spreading from the middle. Only in
  your own aim preview, NOT on the hunters' warnings. BUILT.
- (2026-11-06) BODIES ARE SOLID THINGS that push each other out of the way,
  like circles in a physics sim. The monster is the big one: hunters never
  stop it. NOTHING a hunter does stops a monster move or attack from
  happening (a whip turning its head to where a hunter stands, a leap
  landing on one, a walk into one pinned at the edge): the hunter is pushed
  aside. Don't fuss over walls for now: a hunter pinned against one squeezes
  out along it. BUILT.

PLACEHOLDER
- Beats: your step first, then the pack's, then the hunters'.
- All numbers (health, damage, wind-ups, sizes in px). See NOTES.md.
- The hunters: SWORD and BOW, and how they choose.
- Bodies are circles (the raptor three, head / chest / hips; the tail tip
  doesn't count); attacks are shapes on the ground.

NOT IN PACK-FREE YET (decided, to bring over)
- The Skreel ally, HOWL and MARK.

OPEN
- Martin hasn't played it yet. Is it fun as it is?

### Choosing a move: branching menus (2026-11-01)

DECIDED
- Moves are picked through branching menus, starting from the number keys.
  ATTACK opens the parts (head, body, tail, ...), and each part lists its
  moves. Mutations add moves to their part's list.
- The pack moves (HOWL, MARK) go under SPECIAL.

PLACEHOLDER (to try)
```
1 MOVE   2 ATTACK   3 SPECIAL   SPC WAIT
2 ATTACK  -> 1 HEAD  2 BODY  3 TAIL  4 LEGS
3 SPECIAL -> 1 HOWL  2 MARK
```
- A part with only one move skips its menu.
- The last move used stays picked, so repeating it is just a click.

### Base moves for each part (2026-11-01)

DECIDED
- TAIL: a 180-degree spin tail whip. It repositions you (you end up facing
  the other way) and it's an attack.
- BODY: a hip check. One beat of wind-up, then it hits an area 3 cells wide
  and 2 cells deep. (On hexes: only the four side directions. Now: to the
  sides, adjustable a little; see 2026-11-05 below.)

- ARMS: a two-swipe combo. You move two spaces as it goes, pushing the
  hunters (or monsters) back. Straight ahead only. A wind-up, then the two
  swipes one straight after the other. Each swipe hits just the hex in
  front. It's a special attack: once started it always does both swipes,
  no cancelling. A hunter at the edge just stays put and isn't pushed.
  (2026-11-01)
- Attacks will have COOLDOWNS, counted in beats. (2026-11-01)
- HIP CHECK pushes the hunters it hits back, and the monster moves half
  that distance the same way. (2026-11-05)
- The hip check hits along the whole way: from your side, over the distance
  you move, out to as far as the hunters get pushed to. (2026-11-05)
- The hip check aims mostly to the sides: straight out to your left or
  right, adjustable a little either way. (2026-11-05)
- TAIL WHIP: the mouse picks the side; the tail sweeps that side from behind
  to front (a half ring, hips to tail tip) and you turn round on the spot.
  The area in the picture is right. (2026-11-05) BUILT (key 4 for now,
  until the menus).
- Hip check numbers: hunters pushed 16 px, you move 8, the area reaches
  24 px out from your side; the aim turns up to 20 degrees either way from
  straight out. (2026-11-05)
- Body spikes are replaced by an aspect perk. (2026-11-05)
- Every monster attack has a wind-up of at least 1 beat (the tail whip
  too). (2026-11-06)
- Every hit pushes the enemy back some amount; some attacks have higher
  knockback (the hip check: 16 px). (2026-11-06)
- Knockback, to try: 4 px normally, the leap slam 8, the hip check 16, the
  arm combo as far as you step. Straight away from the attack's origin
  (the part of the raptor that hit). Hunters' hits don't push the raptor.
  (2026-11-06) BUILT for
  the bite and leap; its swing / shot moves with it.
- The MONSTER gets a STAGGER: after enough hits it's pushed back and
  staggered. (2026-11-06)
- The stagger goes by DAMAGE: when the damage it has taken goes over 60% of
  its health, it's staggered. To try for now. (2026-11-06)
- Stagger details: pushed 8 px away from the hit; it stops what it's doing
  and loses its next beat; the count starts again from 0; a mark on the
  health bar shows where the next one comes. (2026-11-06) BUILT.

- (2026-11-06, Martin agreed to the obvious answers:)
  - Arm combo: the edge question is gone (bodies are solid: a hunter at the
    edge squeezes out). In px: 16 px a swipe, 32 in all; each swipe hits a
    small patch just in front of the head.
  - Cooldowns only on the bigger attacks (leap, hip check, arm combo). The
    tool dims with the beats left on it.
  - LEAP goes on the top level next to MOVE.
  - Nothing else under SPECIAL for now.
  - The throat is part of the head.

PLACEHOLDER
- Cooldown lengths (beats): leap 3, hip check 3, arm combo 4.
- Arm combo damage and patch size; hip check damage.
- Menu keys: 1 MOVE  2 LEAP  3 ATTACK (1 HEAD bite, 2 BODY hip check,
  3 TAIL whip, 4 ARMS combo)  SPC WAIT. SPECIAL comes back with the ally.
  Esc / right click backs out of a menu.

Build order: hip check, arm combo, cooldowns, menus. Then aspects.
ALL BUILT (2026-11-06).
- (2026-11-07) A stagger stops any attack, combos too (the arm combo's
  "no cancelling" is only about you choosing to stop it). DECIDED, BUILT.

## 2. Levelling (in the game)

(2026-11-11) Brought over from Games/Pack with the run, and switched ON:
a stat every level; every third level, then an aspect pick (BLADES or
BLUNT). Taking an aspect level only records it so far: what each level
does is the next thing to build.
- (2026-11-11) A START SETUP (S on the title): pick the stats and aspect
  levels a run starts with, then Enter for the run or F straight into a
  fight. BUILT. (Layout and keys mine.)

DECIDED
- Every level you pick a stat: STRENGTH, SPEED or DEFENSE.
- Every third level you get a bigger choice: a mutation.
- No named forms for now.
- Every third level you get BOTH: the stat increase and the perk (a
  mutation). (2026-11-01)

- ASPECTS (2026-11-01, replaces "a type put on an area": picking what gets
  upgraded was getting too messy). You pick an ASPECT, not a part. Each
  level of an aspect gives a benefit AND adds a new attack or enhances one
  or more of your attacks. The aspect decides which; you don't pick parts.
- Aspects are things like BLADES, BLUNT, FIRE, POISON.
- On screen, choices are single-colour ICONS, not names: one icon per
  aspect. The code keeps its own names. What an aspect grows shows on the
  creature itself. (2026-11-01)

SUPERSEDED (kept so we know why)
- Type on an area (spikes on the head = horns, etc.), areas picked per
  mutation, and the spikes / blades / plating x area grid below. The areas
  (head, body, tail, legs, arms) still matter for the attack menus.

- (2026-11-07) The stat picks stay: a stat every level, and an aspect level
  every third level.
- (2026-11-07) Aspects start with RULES: how many attacks each level of an
  aspect adds or alters. Each level changes at least 2 attacks:
  - level 1: 2 enhancements (to existing attacks)
  - level 2: 1 enhancement + 1 new attack
  - level 3: 1 enhancement + 2 new attacks
  So a full aspect = 4 enhancements + 3 new attacks.
- (2026-11-07) Each aspect is a SET LIST: you don't choose what goes where.
  BLADES 1 always enhances the same two attacks in the same way, every run.

BLADES (2026-11-07)
- BLADES itself (on every level): any attack BLADES affects builds BLEED,
  on the bladed part of it.
- BLADES 1, enhancement 1: the arm combo becomes a THREE-slash combo. Its
  range goes up slightly and the last slash is a bigger hit (and it bleeds).
- BLADES 1, enhancement 2: the tail whip gets an arm CLAW sweeping the side
  opposite the tail, with less reach than the tail. The claw half bleeds;
  the tail half doesn't.
- BLEED (new status, on hunters): small damage as they walk around, bigger
  damage when they attack or dodge. It lasts a set time, or until they use
  something to heal.
  - It starts after 2 bleeding hits.
  - 1 damage for a beat they move, 2 for an attack (dodges too, once the
    hunters have them).
  - Lasts 8 beats.
  - Triggering it again (another 2 hits) puts the timer back to 8; a single
    hit doesn't.
  - Hunter healing and dodges come later, with other hunter additions.
PLACEHOLDER (BLADES 1 combo): slash reach 22 -> 26 px; the third slash's
patch 8 -> 12 px and damage 8 -> 14; still 16 px a step, 48 px in all.
PLACEHOLDER (BLADES 1 claw): 8-20 px out from the legs, 8 damage, the
normal 4 px push.
- BLADES 1 and bleed: BUILT (2026-11-12). A bleeding hunter shows drops
  falling beside it.
- BLADES 2, enhancement: the CHARGE's area is a bit wider, and it bleeds.
  BUILT (2026-11-12). PLACEHOLDER: 8 px wider.
  (2026-11-12) BLADES 2's new attack: OPEN.
- BLADES 3: OPEN.

CHARGE (2026-11-11): a standard move, unlocked by your second aspect level.
- 2 wind-up beats. After the first, it stops and you can turn the aim a
  little more (placeholder: up to 30 degrees either way); the hunters'
  warning turns with it.
- Distance: 1.5x the 56 px first proposed, at least, to start with (84 px).
- Hits every hunter on its path once each; bodies are solid, so they're
  pushed aside off the path.
- PLACEHOLDER: 16 damage, 16 px knockback, 4-beat cooldown, the run itself
  in one beat; under BODY in the menu.
- (2026-11-11) Unlocked by your SECOND aspect level, whichever aspects they
  are (BLADES + BLADES or BLADES + BLUNT both unlock it).
- (2026-11-11) A set distance: always the full 84 px.
- BUILT (2026-11-12). With it, BODY in the ATTACK menu opens 1 HIP 2 CHARGE.
  After the first wind-up it stops: click to aim it again, Space to keep
  it. PLACEHOLDER: its path is 14 px wide (the body's width), run from the
  head.

OPEN (aspects)
- How many levels does an aspect have? (Proposed: 3, so a run can max one
  and dip into another.)
- Which aspects to start with? (Proposed: just BLADES and BLUNT, the two
  non-elemental ones, worked out fully before fire and poison.)
- What each level of each aspect gives (the benefit + the attack). To fill
  in per aspect once the above is settled.
- Is the old SPIKES and PLATING folded into these (spikes into BLADES,
  plating into BLUNT), or are they aspects of their own?

OPEN (icons)
- Are icons used everywhere you choose: the top menu (MOVE / ATTACK /
  SPECIAL), the parts, the moves, the level-up cards?
- One colour for every icon, or a colour for each type (spikes, fire,
  poison...)?
- Who draws them? (Proposed: I draw placeholder pixel icons; Martin redraws
  them in the puppet tool's Paint tab.)

PLACEHOLDER
- A won fight is one level.
- What each stat point gives: STRENGTH bite +3, other attacks +2; SPEED
  walk +2 px a beat; DEFENSE every hit on you -2.
- Aspect cards show just the name and level (BLADES 0>1); icons are still
  OPEN.
- (The old elements and parts from the hex version were not brought over.)

SUPERSEDED PROPOSAL (type on area, no longer the plan): each type has one job, and the area
says which move and which side it works on.
- SPIKES = hurt: that part's move hits harder, and hunters who hit that
  part get hurt back.
- BLADES = reach: that part's move hits more cells.
- PLATING = guard: hits on that part do less, and that part's move knocks
  hunters back.
- Which part a hunter's hit lands on comes from where it came from: front =
  head, sides = body, behind = tail.

|        | SPIKES                        | BLADES                       | PLATING                         |
|--------|-------------------------------|------------------------------|---------------------------------|
| HEAD   | bite harder; front hits hurt back | bite hits all 3 cells ahead | less from the front; bite knocks back |
| BODY   | charge harder; side hits hurt back | charge band wider           | less from the sides; charge shoves further |
| TAIL   | whip harder; hits from behind hurt back | whip sweeps more cells | less from behind; whip knocks back |
| LEGS   | leap landing harder           | landing hits all round you   | can't be knocked back / staggered |
| ARMS   | swipes harder                 | each swipe hits 3 cells wide | pushes them further             |

(Its open questions on type-then-area picking are dropped with it.)

## 3. The run (in the game; brought over from Games/Pack 2026-11-11)

DECIDED
- A route map like Slay the Spire (layout 1).

PLACEHOLDER
- 7 columns of hunts, prey and nests, ending in a big fight.
- How much healing prey and nests give.
- Which hunters each column has.

## LATER
- Follow-up attacks: some attacks can chain into a special follow-up if
  you want, e.g. a bite to the right, then back across to the left.
- Endgame body plans: raptor, wyvern, snake, beast.
- An element combining with a part (fire + vocal cords = fire breath).
- Stacking an element to grow it (two fires lets you shoot a fireball).
- Named monster forms.
- A territory-of-zones mode, if the route map's balance works.
- Rival monsters.

GEAR SCREEN LIST (Martin, 2026-11-25)
=====================================
The gear screen's items are a scrolling list, a line each (picture and
name), under headings: SWORDS (longsword, claymore, shortsword, dagger),
SPEARS (pike), SHIELDS (kite shield), BOWS (bow, greatbow, crossbow),
STAVES (staff), TRICK WEAPONS (quarterstaff, greatspear) last.
BUILT: Acts.GEAR; drag or the mouse wheel scrolls; tap a slot, then a
line. FIGHT under the list. The headings and their order were Claude's
suggestion, OKed by Martin; the shortsword was added to the screen then.

SHOT WINDUPS (Martin, 2026-11-25)
=================================
- The crossbow waits 1 step before its bolt (was 0).
- The staff's spells wind up like the bows: BOLT 7 (was 3), HEAVY BOLT 9
  (was 5); the spear staff the same.
- The greatbow longer still: ARROW 12 (was 9), HEAVY SHOT 14 (was 11).
BUILT. The numbers are Claude's picks (PLACEHOLDER); the clips were
stretched to fit (their windup frames spread over the new steps).

TRICK WEAPONS OFF FOR NOW (Martin, 2026-11-26)
==============================================
Not sure yet whether to go trick weapons or standard weapons, so the trick
weapons are left off the gear screen (Acts.GEAR_OFF); they keep working,
are kept up to date and are still tested. Take "TRICK WEAPONS" out of
GEAR_OFF to bring them back.

THE STARTING DECK (2026-12-15)
==============================
- It's to be a roguelike deck builder: he starts with a small plain deck and
  finds the rest in a run.
- The starting deck, 10 cards: HEAVY x4, OAKEN SHIELD x3, ENTANGLING ROOTS
  x2, FIRE x1 (Claude's suggestion, OKed by Martin to try). No summoned
  weapon in it: the first one's a find.
- Changed (Martin): OAKEN SHIELD x2, not x3 (it's equipment, two is
  enough), and a second FIRE: HEAVY x4, OAKEN SHIELD x2, ENTANGLING ROOTS
  x2, FIRE x2.
- To be found: POISON, POISON DARTS, POISON CLOUD, THORNS, OAKEN BOW, BONE
  GREATSWORD, THORN PIKE, ICE DAGGER.
BUILT: Acts.DECK.

THE RUN: FLOORS, CHESTS, RELICS (2026-12-15)
============================================
DECIDED (Martin): Diablo style, not fight, room, fight: a floor is one
continuous set of rooms. Some rooms have chests with cards in them, and some
enemies drop things. Elites: a room of more dangerous, tailored enemies,
perhaps a room tailored to them too. RELICS (passive items) are random; the
rare ones come from bosses.
DECIDED (Claude's suggestions, OKed by Martin)
- A chest: pick 1 of 3 cards, or skip. 4 on the map there is: one in the
  first area, one in the second, two in the third.
- A card picked goes into his hand; if that's full, on top of the deck.
- Most enemies drop nothing; a few carry a card you can see on them.
- The boss beaten: down to the next floor. He dies: the run's over, back to
  the starting 10.
- Relics change how you play, not +10% damage. Ideas: roots poison who they
  hold; summoned weapons last 2 more swings; a new hand after 5 LIGHTs; his
  own fire doesn't hurt him.
- The order: chests; enemies that carry a card; relics (about four); more
  floors, shuffled each run.
BUILT: the chests (Acts.MAP "chests", FINDS, CHEST; CardDuel _open, take,
skip). Walked up to, it opens, and time waits. In it: 3 different ones of the
eight he doesn't start with.
NOT BUILT: the rest.

ROOM REWARDS, RELICS, FLOORS (2026-12-15)
=========================================
DECIDED (Martin):
- Chests out for now (the code's kept; none on the map).
- Each room cleared: a choice of cards (pick 1 of 3 or skip). The elite room
  (for testing: the second room, the first indoor one) gives a relic, no
  choice, and a card choice too. Its enemies stay as they are for now.
- The boss: a choice of rare (boss) relics, then a choice of rare cards.
- Then the next floor: the same layout (a real floor will be bigger), 15%
  harder: enemies' health and damage.
- Rarity: cards are common, uncommon, rare or unique; every card now is
  common (no cards just for the start). Relics: common, uncommon, rare.
- Relics can change almost anything: damage, range, areas, shapes; some are
  one-time things (e.g. every common card in the deck made uncommon). Rare
  ones make bigger changes; common and uncommon mostly change numbers.
- Martin will hand-make the uncommon / rare / unique cards. The relics:
  Claude's assumptions (below).
ASSUMED (Claude; to be changed by Martin): all of Acts.RUN and Acts.RELICS.
- Room cards: each one's rarity rolled 70 common / 25 uncommon / 5 rare; none
  of that rarity yet: the next one down. So every offer is commons for now,
  and the boss's "rare cards" are commons too until there are rare ones.
- Unique cards: never offered once he has one. (None yet.)
- The elite relic: common 2 : uncommon 1. Boss: 3 rare ones he hasn't got.
- Harder compounds: floor 2 x1.15, floor 3 x1.32. Health carries over;
  flasks fill; seen ground's forgotten.
- Relics: MOSS SOLES (running half as loud), OAK HEART (+40 health), WIND
  SEED (+25 stamina), SPARE GOURD (+1 flask); uncommon: BRIAR GRIP (LIGHT and
  HEAVY 20% harder), DEEP SOIL (areas 25% wider), FAR BRANCH (areas reach 50%
  further), IRONBARK (shields stop 2 more hits); rare: SPLIT SEED (everything shot
  or thrown goes as two: arrows, darts, thrown weapons, flames from his hand;
  Martin's change, it was three shots, not thrown), BLOOM (each room cleared heals 50), QUICKSAP (a new hand
  draws 2 more), WILD GRAFT (once: every common card becomes uncommon; with
  none yet, a random other common).
- The relics he has: gems by the flasks, in their rarity's colour. A card's
  rarity: a line along its bottom. FLOOR N at the top right.
BUILT: all of the above (CardDuel _rooms, _card_offer, _relic_offer, take,
_gain, carry, all_cards; duel_main next_floor). HEAVY BOLT has no rarity, so
it's never offered.
NOT BUILT: a way to see what a relic you have does (tapping its gem?); a
deck view; removing cards; tailored elites.

RUN (2026-12-15)
================
DECIDED (Martin): a way to run, using stamina, that gets real distance. MOVE
tapped again is walk / run; the ways of walking (WALK TO, HOLD, 1 STEP) are
in SETTINGS, under WALK.
BUILT, both modes: Duel.run, toggle_run; MOVE tapped again swaps WALK and RUN
(with just the two, Martin's happy for it to swap, not open a menu); the
ways of walking only in SETTINGS at the bottom left (kept in
user://settings.cfg). Running stands him up and drops GUARD; out of stamina
he's walking again. Like a walk, it stops when an enemy starts an attack.
PLACEHOLDER: 8 px a step (a walk's 4), 4 stamina a step, none coming back
meanwhile: 25 steps, 200 px, from full.
DECIDED (Martin): with no enemies around (a room cleared) running costs no
stamina. BUILT: free when no enemy alive is after him or in his sight
(stamina comes back meanwhile).
DECIDED (Martin): running is louder. BUILT: it adds 60 px to how far he's
heard (PLACEHOLDER; the druid walking is 60), shown by the SOUND rings
while RUN is on. Martin: relics (trinkets) could change sound, among all
sorts of other effects.
DECIDED (Martin): a sound is first a turn and look, then investigate.
BUILT: one it'll go over to (medium or loud), it first turns and looks for
3 steps (PLACEHOLDER; Acts.HEAR_LOOK); heard again while going over, it
keeps going. A low one is still only a turn and look.

LOCKED ON, THUMBSTICK (2026-12-15)
==================================
DECIDED (Martin)
- Locked on, an attack aims at the enemy and can't be aimed elsewhere: a tap
  on the board shows where it'll strike, the next tap does it.
- A way of walking where holding the board makes a thumbstick where you
  touched, to steer by; THUMBSTICK AUTO walks or runs by how far it's
  pushed, THUMBSTICK leaves RUN to MOVE.
BUILT: Duel.auto_aims: every attack (shots, swings), not ROLL or MOVE.
SETTINGS: THUMBSTICK, THUMBSTICK AUTO. PLACEHOLDER: the ring 18 px across
the middle (past it, AUTO runs); out of stamina it walks until the stick's
let back inside the ring.

## TEXT FONTS AND KEY LETTERS (2026-12-16)

- Decided: SETTINGS has a FONT choice: PIXEL (the old capitals), EAGLE LAKE, GRENZE, METAMORPHOUS; METAMORPHOUS is the default. Fonts are free (OFL, licences in fonts/).
- Decided: words start with a capital, the rest small (fonts only).
- Decided: the game stays at its chunky pixels; font text is drawn on top at finer pixels (half a game pixel at 2x/4x screens, finer at 3x/5x). Not tried on a phone yet.
- Decided: SETTINGS KEY LETTERS: AUTO (hidden once the screen's touched, back when a key's pressed), ON, OFF.
- Known: Metamorphous and Eagle Lake have old-style numbers (a 1 or 0 sits low). Tests run with the pixel font (headless).
- Decided: SETTINGS is a screen of its own (from the SETTINGS button in a fight, and on the title); the fight waits while it's open. Rows: FONT (with a sample line), WORLD NUMBERS (BLOCKY default / SAME AS FONT: damage, attack order, steps, strike count), KEY LETTERS, WALK. Esc or BACK closes.

## WILD SHAPE AND CARD GROUPS (2026-12-16)

- Decided: the wild shape beast is a BEETLE (round oval like a Christmas beetle; art/beast.rig.json is the look to keep: green leaf-veined wing cases, bark front, small head, bone jaws, walk + snap).
- Decided: cards are grouped by what they are:
  - Melee attack: HEAVY
  - Ranged attack, target: POISON DARTS (HEAVY BOLT isn't in play: no rarity)
  - Ranged attack, area: ENTANGLING ROOTS, THORNS, POISON CLOUD
  - Self enhancement: FIRE, POISON, OAKEN SHIELD (the shield may move back to weapons)
  - Weapon: BONE GREATSWORD, THORN PIKE, ICE DAGGER, OAKEN BOW
- Done: each card shows its group as a tag (MELEE, TARGET, AREA, SELF, WEAPON) instead of SWING/READY/GROW/HELD/GUARD, and its colour is its group's.
- Decided: turning into the beetle swaps the WHOLE deck for a beetle deck, except certain special cards that stay. (Not card by card, by group.)
- Decided: the beetle deck has heavy attacks, a charge and a ranged spit attack.
- Decided: the beetle has a good block by default, not a card, shown by the wing cases being up and out. Maybe it stops 100% of a hit but has only 3 charges.
- Decided: being the beetle is time limited, there's a way to turn back, and one WILD SHAPE card is in the starting deck.
- BUILT (v0.28), numbers all PLACEHOLDER (Acts.BEETLE, ITEMS "beetle jaws"):
  - WILD SHAPE (self): 3 steps, 25 stamina. In the starting deck only, never offered as a reward.
  - 120 steps as the beetle, shown as a line on the TURN BACK button (V), which takes 1 step. If the time runs out mid-move, that move finishes first.
  - Decided: temporary health on top, half of what he starts with (100): lost first, gone when he turns back. A green line over the health bar.
  - Same health, stamina and flasks as the druid. Everything else (deck, hand, used, weapon, shield, readied, flame, new hand count) is put aside and comes back as it was. Cards won meanwhile go to the druid.
  - Beetle deck: HEAVY SNAP x4 (75), CHARGE x2 (40, runs 72 px, pushes), SPIT x2 (35). LIGHT is a quick snap (20) and draws like the druid's.
  - GUARD: the wing cases up, stops all of a hit or shot from any side, 3 times; back to 3 the next time he changes.
  - It keeps ROLL (a quick scuttle), CROUCH and FLASK. No BACKSTAB.
- Open: which cards are the special ones that stay, and their keyword (EVERGREEN suggested).

## STONE DAGGER TO START, LIGHT BOW, NO CARD FROM AFAR (2026-12-18, after v0.34)

DECIDED
- The druid starts with a little stone dagger instead of the saber (the saber was too strong to start with), its LIGHT a shorter step in than the ice dagger's, so there's more reason to get another weapon.
- A LIGHT BOW: a weapon card with 2 shots instead of the oaken bow's 1. Its arrow shorter (on the string and flying).
- Ranged LIGHTs (a bow shot, a dagger thrown) don't draw a card when they hit.
- The saber stays, as a weapon card (BONE SABER).

BUILT
- Acts.ITEMS "stone dagger" (the dagger, grey stone blade, leather-bound hilt: druid puppet parts stone_hilt, stone_blade); Acts.CARD_RULES hands right is now it.
- Acts.ITEMS "light bow" + Acts.CARDS "light bow" (swings 2, thrown like the oaken bow); puppet parts light_bow, light_bow_swung (paler, thinner, no leaves). CardDuel.is_bow() for both bows.
- CardDuel._light_hit(draws): shots and throws pass false.
- Acts.CARDS "saber" (item longsword, 5 swings, thrown as Acts.SHOTS "thrown saber").
- Light arrow: puppet part light_arrow (7.5 px, the arrow's 11) as the light bow's look; Acts.SHOTS "light arrow" (the arrow's numbers) with long 3 (flying arrows were all 5 px; SHOTS long now sets it).

ASSUMED
- Stone dagger: the dagger's numbers (LIGHT 12, HEAVY 24, BACKSTAB as a dagger's); LIGHT lunge 4 px (ice dagger 12). Reach against a soldier is about 16 px.
- Light bow: LIGHT shoots the plain arrow (25, the WEAPONS bow's quick draw: 7 steps), can still be held drawn for more; HEAVY the same swing as the oaken bow; 5 steps to summon; common.
- A ranged LIGHT that hits still counts toward NEW HAND; it only draws no card.
- BONE SABER card: like the other weapon cards (5 steps to grow, 5 swings, common), its swings the saber's as before; thrown: LIGHT's damage (30), 90 px, end over end.

PLACEHOLDER
- The stone dagger's and the light bow's looks.

## HOLD TO WALK AND DRAG TO LOOK TOGETHER (2026-12-18, after v0.35)

DECIDED
- WALK HOLD and dragging the view to look around should work together.

BUILT
- duel_main.gd `looking`: a second finger down (or the right mouse button) drags the view whatever the first finger's doing (walking, aiming); while it's down, the hero's steps don't pull the view back to him.

ASSUMED
- The second finger is the way (one finger on the ground still walks with WALK HOLD). Once it's lifted, his next step brings the view back, as any action does.

FIXED (v0.36 test)
- He kept walking during the two-finger look: it's looking OR moving now. While the second finger's down he takes no new steps (the one he's in finishes); lift it with the first still down and he walks on.

## THE VIEW LEANS TOWARD A SHOT BEING AIMED (2026-12-18, after v0.36)

DECIDED
- Aiming a ranged attack (a bow shot...), the view scrolls over toward where it's aimed: the further, the more; aimed close, hardly at all.

BUILT
- duel_main.gd `lean` / LEAN / _aimed_shot(): while a shot's aimed (the bow held drawn; or a tool that shoots picked and aimed: tapped on the phone, the mouse over the view on PC), the view leans toward the aim, LEAN of the way (as far as the shot's range), eased in and out at the scroll-back rate. Kept apart from the drag (pan) and still never so far the hero's off the view.

ASSUMED
- LEAN 0.5: half the way to where the finger is (aimed 90 px off, the view moves 45). PLACEHOLDER.
- Every tool that shoots (bow, readied darts/bolts, a thrown flame), not only bows.

## QUICKER ENEMY ARROWS; A TORCH HELD TOO HIGH FOR ROOTS AND THORNS (2026-12-18, after v0.37)

DECIDED
- Enemy arrows were so slow they could be sidestepped trivially: quicker.
- A torch held sets off only a poison cloud: roots and thorns are too low for it. A torch dropped (its holder dead) can light them. Anyone burning (an enemy, or the druid) standing in them lights them. The poison shot left as it is for now.

BUILT
- Acts.SHOTS "foe arrow" (speed 64 px a step, was the arrow's 24), the archer's shoot; the druid's and WEAPONS mode's arrows unchanged.
- The torch rules were already so (CardDuel._burn: a held torch only counts for a poison cloud; flames() has dropped torches); checks added for both.

ASSUMED
- 64 px a step (from its 140 px, about 2 steps; he walks 4 px a step). PLACEHOLDER.

## CONFIRM AFTER AIMING; HOLD THE DEFAULT WALK (2026-12-18, after v0.38)

DECIDED
- A CONFIRM button once an attack's aimed (tapping twice on the same spot is fiddly).
- Holding down to move (WALK HOLD) is the default.

BUILT
- duel_main.gd CONFIRM_AT / can_confirm(): on the phone, once something's aimed, CONFIRM in the second READY slot's place (not on the play field; what's readied there is under it till then) does it (the bow: drawn while CONFIRM's held, shot when let go). A second tap on the same spot still works too.
- WALK was already HOLD by default; a WALK saved before (WALK_SAVE 2) is put back to HOLD once, so phones that had another one picked start on HOLD. Picking one in SETTINGS again is kept.

ASSUMED
- The second READY slot (the right column's full: cards down to it, deck and NEW HAND below). Its name. PLACEHOLDER.

## TUTORIAL (2026-12-18) — PROPOSED, NOT AGREED

- TUTORIAL on the title screen: pages, each a heading, a line or two, and a moving display (the real druid at game size, looping: e.g. a finger held and him walking toward it), BACK / NEXT.
- First pages: the five WALK ways (each shown, and pickable right there), looking around (drag; a second finger while walking), aiming (tap, then CONFIRM or tap again; the bow held to draw).
- Later pages: steps (time moves only when he acts, WAIT), cards (LIGHT hits draw, NEW HAND), roll / guard / flask / lock / crouch, fire with roots, thorns and poison.

## TESTING OPTIONS; TUTORIAL (2026-12-18)

DECIDED
- TESTING: an options screen before it starts, with toggles for endless health, endless stamina and full card select.
- TUTORIAL on the main menu: a room with a training dummy, walking through each step and command.

BUILT
- duel_main.gd mode "test" (test_buttons, test_on, picks()): ENDLESS HEALTH, ENDLESS STAMINA, FULL CARD SELECT, START, BACK; title TESTING opens it. FULL CARD SELECT off: the deck as in a run (draws, NEW HAND, card rewards), with the endless toggles. SETTINGS' ENDLESS row still there in the fight.
- scripts/tutorial.gd (Tutorial): Tutorial.ROOM (lit, the dummy), STEPS: walk, ways to walk (the five, pickable, a line on each), run, look around, LIGHT, a LIGHT drawing cards, a HEAVY card, roll, the shield card, GUARD, WAIT, flask, roots, fire thrown on them, LOCK, CROUCH, NEW HAND, end (FINISH: the title). What to do is said over the top of the view (TUT_AT); each step ends once it's done (NEXT on the ways and the end). Its card's put in his hand (again if used); the dummy's health comes back; his never drops below 20 (1 on the flask step, which halves it).
- Acts DUMMY / DUEL_UNITS "dummy" / art/dummy.rig.json (a straw dummy from above); "still": never spots, hears or attacks; light "none" (no lantern; LIGHTS "none").

ASSUMED
- The steps, their order and their words. PLACEHOLDER.
- The dummy's look. PLACEHOLDER.
- FULL CARD SELECT starts on (as TESTING was); the toggles aren't saved between runs.

## PORTRAIT; ORIENTATION SETTING (2026-12-18)

DECIDED
- A portrait mode on the phone, with ORIENTATION in SETTINGS: AUTO, LANDSCAPE, PORTRAIT.
- In the fight: the view on top, both columns below it.

BUILT
- FineScreen: portrait (216x384) or not, from the window's shape (AUTO) or the setting. Menus (title, TESTING, SETTINGS) laid out for 216x384. The fight (and the WEAPONS gear screen) is still drawn as the 384x216 screen with the view shorter (216x168, PIECES), shown in three pieces: the view on top, the left and right columns side by side under it; a press is put back where it is on the 384x216 screen (FineScreen.back), so every button works as it was.
- duel_main.gd: ORIENTATION row (orient, saved), _orient (on the phone: turns with it / kept landscape / kept portrait; on PC: the window made that shape), _layout (VIEW, the day bar, the tutorial's box, TESTING's card list follow the view), screen().

ASSUMED
- AUTO is the default. PLACEHOLDER.
- The view's 216x168 in portrait (so the columns, 216 tall, fit under it); 16 px either side of and between the columns.
- The WEAPONS gear screen is only cut like the fight (its list may be clipped top and bottom).

## LIGHT RENAMED ATTACK; FLASK TAKES TWO PRESSES (2026-12-18)

DECIDED
- The LIGHT button is called ATTACK.
- The flask is too easy to drink by accident: it takes two presses.

BUILT
- CARD_TOOLS label ATTACK; BRIAR GRIP's text. (The action's key in code is still right:light; LIGHT BOW keeps its name.)
- FLASK (button or T), with cards: the first press readies it (the button lit, saying DRINK?), the second drinks. Any other press or key puts it back. No flasks left: it doesn't ready.

ASSUMED
- Pressing FLASK again (not a tap on the field) is the second press, so it can't clash with walking by holding on the field.

## TUTORIAL WORDING; SPELLS CHECKLIST; SKIP (2026-12-18)

DECIDED
- Tutorial lines reworded (no "he"; LIGHT is ATTACK; FLASK twice; CROUCH and the ways-to-walk lines as agreed).
- Spells are named generically, with cards as examples: one SPELLS step, a button for each kind of spell to practise, or NEXT to move on. HEAVY and OAKEN SHIELD fold into it (MELEE, SHIELD).
- Every step can be skipped.

BUILT
- tutorial.gd: STEPS walk, ways, run, look, attack, draw, roll, guard (puts an Oaken Shield in hand; done once GUARD's pressed with the shield up), wait, flask, spells, lock, crouch, new hand, end. SPELLS: melee (Heavy), area (Entangling Roots), on the hand (Fire), readied (Heavy Bolt), weapon (Bone Saber), shield (Oaken Shield), shape (Wild Shape): picking one puts its card in hand and says a line; ticked once it's played. Leaving the step turns back from Wild Shape.
- SKIP on every step that isn't only showing something (those have NEXT). The box grows with what it says.

ASSUMED
- The kinds' own lines (MELEE: A BIG SWING AT AN ENEMY... etc.) are first wording. PLACEHOLDER.
- SPIT (ranged, the beetle's) isn't its own kind: it comes with Wild Shape.

## VINE SHOT; SHIFT BEETLE (2026-12-18)

DECIDED
- WILD SHAPE is called SHIFT BEETLE.
- A druid ranged attack card so that kind can be practised without the beetle: VINE SHOT, which ensnares a single unit in vines.

BUILT
- Acts CARDS "vine shot" (target / attack, does "vine shot"); CARD_DOES (a card's own attack, not its weapon's: CardDuel.spec); SHOTS "vine shot" with ensnare "vines"; AREAS "vines" (small, holds, burns like roots). The one it hits gets vines grown round it, holding it.
- Tutorial SPELLS: RANGED (Vine Shot).

ASSUMED (PLACEHOLDER)
- 15 stamina, wind 2 / swing 1 / rec 1, speed 18, range 100 (Spit's).
- Vines: radius 8, 30 steps (roots: 22, 40). They catch fire like roots.
- A reward card (common), not in the starting deck.
- A shot blocked by a shield makes no patch.

DECIDED (later the same day)
- 25 damage. Single target: only the first one it hits is held, not anyone near. Ending on a wall or at its range, it makes a small patch there that grabs the nearest enemy in it.
- The druid spits it from the mouth.

BUILT
- Vines carry "only" (the one they hold); a patch from a miss (Duel._landed, CardDuel override) has none until the nearest enemy in it is taken (each step, before burns).
- druid.rig.json clip "spit": head drawn back, then thrown forward (torso with it). PLACEHOLDER motion.

## BEETLE SMALLER AND LOW (2026-12-19)

DECIDED
- The beetle drawn at 1.15 (was 1.5), picked from previews at 1.5 / 1.25 / 1.15 / 1.1 / 1.0.
- The beetle is low: just behind a low wall or shrub, it is hidden and covered as if crouching.

ASSUMED
- Its body radius goes from 6 to 5 to match.
- Only hiding and cover are like crouching. The beetle still sees over low walls, walks at its own speed and makes its usual noise.

BUILT
- DUEL_UNITS "low": true on the beetle; Duel.is_low reads it for any unit.

## SHIFT DRAKE (2026-12-19)

DECIDED
- A shift card, SHIFT DRAKE: a halfway dragon form. The druid gets a drake's head and tail and keeps his arms, body and all his cards.
- With no weapon card in his hand, ATTACK becomes a claw swipe and HEAVY a big chomp.
- A held flame or poison is breathed from the drake's mouth instead of thrown, as a cone, doing a bit more damage.
- (2026-12-19, after v0.41) The drake head sits further forward by default; the claw swipe and chomp lunge at least double (4 -> 8 px).
- (2026-12-19) A strike with something put on it reaches further: any weapon, and the drake's claws and jaws.
- (2026-12-19) Light: a fire breath lights up round it while it's drawn, and so does a strike with fire put on it, any weapon or the drake's, as it strikes.
- (2026-12-19) With no weapon card, a fire or poison put on (or any other coating) carries over to the claw swipe and the chomp. Nothing burning on the claws or mouth while walking about (too much): a small flare as the strike happens.
- (2026-12-19) Not a fan of shots: a flame breath, a wedge. The tradeoff is that it hits an area and does more damage, but has less range.
- The tail is only for show. It runs out.
- Later: playing a dragon form card again shifts him further.

ASSUMED (PLACEHOLDER)
- 120 steps, 25 stamina, 8 steps to cast (Shift Beetle's). A common reward card, not in the starting deck. TURN BACK ends it early, like the beetle.
- Played again while a drake, the time starts over (until the further shift exists).
- "Not holding a weapon" means no weapon card (saber, greatsword, bow...). His own stone dagger is put away while he's a drake and claws show on that hand.
- Claw swipe: 15 damage, 10 stamina, wind 1 / swing 1 / rec 1 (stone dagger ATTACK: 12). Chomp: 30 damage, 20 stamina, wind 2 / swing 1 / rec 2 (stone dagger HEAVY: 24). Both draw a card when ATTACK hits, as before.
- Breath: a wedge 60 degrees across reaching 32 px from the mouth (thrown: 100 px). Everyone in it is hurt once, all at once, and set burning; nothing beyond it or behind a wall from the mouth. Fire 13 (thrown: 10), poison 7 (thrown: 5); fire lights areas in it. A shield that stops arrows stops it. Drawn as a wave of fire rolling out across the wedge (toward Dota's Dragon Knight breath, after a Spyro-like streams try read as brief sparky bits, 2026-12-19): 5 solid wavering streams with a bright middle, flames billowing out along them and a wall of flame at the front; it rolls out to its reach, then comes away from the mouth and burns out, over 7 steps (CardDuel.BREATH_STEPS; 3 at first, but a step is 0.07 s so that was 0.2 s). The hit is still all at once, when he breathes. Aiming shows the wedge's outline. It uses the Spit head motion.
- With a weapon card too, THROW and TURN BACK share their row; key V is THROW then.
- Becoming the beetle ends the drake.
- Art: a green horned head, a green tail, three bone claws; a new claw swipe clip and a chomp clip: the head swings to one side in the wind-up and snaps across on the bite, rolling as it goes (top-down, part-rolled, side-on, part-rolled, top-down) so the jaws show, the lower jaw open in the wind-up and shut on the bite. All PLACEHOLDER.

BUILT
- Acts.DRAKE; the card's "form": "drake"; CARD_DOES "claw swipe" / "chomp" (their own blade: claw_r, head); the hand cards' "breath" (SHOTS "breath fire" / "breath poison", with "wedge"; CardDuel._breathe / in_wedge, DuelView._breaths).
- CardDuel: drake_left, is_drake(), shifted(); spec swaps ATTACK/HEAVY and the flame's throw; hero_pose swaps the head's part, shows the tail and claws, hides the dagger.
- A coating needed no rule change (it goes on his next melee hit, which the claw swipe and chomp are); nothing is drawn on him for it; DuelView._flare draws a small burst and lick of flame (or poison) at the claw or snout where the strike ends, over everyone, for the strike's step and the next (the strike's "flare", set when it starts). The hand still runs along where the dagger would be while putting it on (ASSUMED, fine for now).
- Acts.DRAKE "head forward" 2.5 px (PLACEHOLDER): hero_pose moves the head node forward in every pose, the chomp's included. CARD_DOES claw swipe / chomp "lunge" 8.
- Reach: Acts.COAT "reach" 4 px (PLACEHOLDER). While a strike with something on it goes (its "flare"), Duel.blade pushes every point of the blade 4 px out from him (CardDuel.reach_more), so the hit and its sweep reach further; nothing drawn changes. The aim preview before the strike starts still shows the plain reach (ASSUMED: fine for now).
- Light: Acts.LIGHTS "breath" (lit 26, dim 56, PLACEHOLDER) shone halfway along the wedge, shrinking to nothing over BREATH_STEPS; a fire strike shines LIGHTS "flame" from him for the strike's step and the next (CardDuel.flaring(), from the strike's "flare", now set for any LIGHT/HEAVY/backstab with something on it). Poison gives none. On screen the change is as slight as the flame in his hand's.
- druid.rig.json: parts drake_head, drake_head_tilt, drake_head_side, drake_jaw, drake_tail, drake_claw; nodes tail, claw_r, jaw (hidden unless shown); clips claw, chomp.

STAMINA DOUBLED, ATTACKS WIND UP AND RECOVER LONGER (2026-12-19, changed 2026-12-20)
DECIDED
- Double every stamina cost, and a bigger time in between attacks (five dagger attacks at full speed went by in about a second).
- 2026-12-20: not a gap at the end; instead 1 more wind-up step and 1 more recovery step on every attack.
ASSUMED (PLACEHOLDER)
- Acts.CARD_STAMINA {"times": 2, "wind": 1, "rec": 1}, CARDS mode only: costs are times 2 (attacks, shots, roll, running, cards), not the entries themselves, so the WEAPONS mode is as it was.
- Every attack or shot (a step with "live" or "shoot"): the extra wind-up step holds its first wind-up pose, the extra recovery step holds its last pose. Readied casts, the breath, throws and bows too; the bow takes 1 more step to come all the way back.
BUILT
- CardDuel.cost and run_st (Duel.run_st, new) times CARD_STAMINA times; CardDuel._plan adds the steps (_stand_after) to whatever it starts; _shoots_on counts the extra wind-up. Tests: running works its numbers out from run_st; the long random fight keeps his stamina full.

DAY BAR TESTING ONLY, SLOWER DAY, THUMBSTICK STAYS ON (2026-12-20)
DECIDED
- The day bar is a setting only in TESTING; the day runs 5x slower.
- A thumbstick held down doesn't come off when the finger goes outside its area.
- An option for a thumbstick in the lower control area: at the bottom third of it, in the middle, the controls round it cut away (rounded). Then: up by half its width.
ASSUMED (PLACEHOLDER)
- SETTINGS (TESTING only) row DAY BAR ON / OFF, on by default; out of TESTING there's no bar, and the day always runs (a clock stopped on the bar while testing runs again in a normal fight).
- Acts.DAY length 20 -> 100 s a whole day.
BUILT
- DuelMain.shows_day / day_bar_on; FineScreen.held_piece: in PORTRAIT a press dragged off the piece it started on goes on as if that piece went on (before, off a piece it went to -100,-100, and onto another piece it jumped there).
- WALK choice THUMBSTICK BOTTOM ("pad"): PORTRAIT only (the lower control area); in LANDSCAPE it walks as HOLD. ASSUMED: pushed like THUMBSTICK AUTO (runs past the ring), works whatever tool's picked; on the view, MOVE walks as HOLD. Middle (108, 318) of the 216x384 screen (raised half its width from the bottom third's middle, 2026-12-20; 338 once the view and columns moved down 20 for the top strip), cut 30 px round, ring 18 (STICK_RUN): PLACEHOLDER. The cut-away buttons still work on what's left of them.
- BUILT: DuelMain.pad_event / _draw_pad, FineScreen.pad / overlay (drawn and pressed at the PORTRAIT screen's pixels, between the pieces).

THUMBSTICK IN LANDSCAPE, SETTINGS A COG, MAIN MENU IN SETTINGS (2026-12-20)
DECIDED
- A thumbstick in LANDSCAPE too, on the right. SETTINGS is a button with a cog; the back-to-main-menu button is in SETTINGS (clears room).
ASSUMED (PLACEHOLDER)
- LANDSCAPE THUMBSTICK BOTTOM: middle (342, 186), the bottom of the right column, same size and cut as PORTRAIT's (it cuts into the READY slots). NEW HAND then goes bottom left by the cog, the deck's count and the used cards' at its two ends (DECK / USED were where the thumbstick is).
- The cog: 18x18 bottom left (where < and SETTINGS were). SETTINGS (in a fight): MAIN MENU by BACK.
BUILT
- DuelMain.land_pad / pad_where / PAD_LAND / NEW_HAND_LAND; a press in it in LANDSCAPE is a held MOVE (pad_held); FineScreen.overlay drawn cut or not (over the text). DuelHud._cog.

READIED SPELLS AS TEMPORARY CARDS (2026-12-20)
DECIDED
- No READY slots (a dedicated place for something so infrequent): a readied spell becomes a temporary card in his hand.
- It counts in the hand (CARD_RULES most); as many as the hand holds; NEW HAND: discarded and destroyed.
ASSUMED (PLACEHOLDER)
- Once wound up, the card played is used (as any card), and a READIED card of it (new n, not his to keep: not in every_card, not carried) is in his hand: shot, run out (keep s) or NEW HAND, it's gone, not used.
- It can come back past the most (if he drew to the most while winding up).
- Drawn like his other cards, in the stack: READIED and its shot's steps on it, a line under its name for the time left (the shot's colour, red over the last second). Stamina 0 to shoot (paid when readied). Keys: 1-5 over the hand, READIED after the rest (Z / X gone).
- CONFIRM stays where the second READY slot was; LANDSCAPE with THUMBSTICK BOTTOM it's in NEW HAND's place while there's something aimed.
BUILT
- CardDuel.hand / hand_key; "ready:N" is N the READIED card's n; readied is a plain list (no slots, CARD_RULES readied gone).

PORTRAIT TOP STRIP, A LINE ROUND THE VIEW (2026-12-20)
DECIDED
- PORTRAIT: health, stamina and the floor info above the view; SETTINGS' cog top right.
- A thin border round the play area (hard to tell what's going on).
ASSUMED (PLACEHOLDER)
- The top strip is the columns' tops (20 px: bars, flasks, relics; the enemy bar, FLOOR) side by side, the cog at the right end; the view and the columns moved down 20 (THUMBSTICK BOTTOM with them, still in the same place among the controls).
- The line: 1 px, MOSS (the cards' edge colour), just inside the view, both ways up.
BUILT
- FineScreen.PIECES (6 pieces), DuelMain.COG_CUT (the cog drawn above the view on the 384x216 screen, shown top right); the line in DuelMain._draw_pad (the overlay).
- Then: pixel dither going away from the play area, mostly blending into the black; then a different dither, slightly varied, blending better into the border, gradient as well as dither. ASSUMED: 8 px (DITHER_W) from the columns' edge lines out; colour from #3e4c2a (by the border, MOSS) to #141a0f (smoothstep); interleaved gradient noise, (1-t)^1.6 of the pixels; each pixel up to 12% lighter or darker (fixed per pixel, no shimmer); drawn under the controls (they cover it). PLACEHOLDER.

COG BARE, THUMBSTICK BOTTOM DEFAULT, BIG CARD, FRUIT, REDRAW (2026-12-20)
DECIDED
- The cog has no square frame round it.
- THUMBSTICK BOTTOM is the default way to walk (a saved one put back to it once: WALK_SAVE 3).
- The picked card shows bigger, with a small description of what it does.
- The flask dots live on the flask button; FLASK is called FRUIT.
- NEW HAND gets a one-word name, further from the thumbstick.
- THUMBSTICK BOTTOM: pushed further before he runs.
ASSUMED (PLACEHOLDER)
- Not over the view: the picked card (the front one in the stack) grows down, its text under the rest; the cards over it closer (down to 10 px) so the stack ends about where it did. Only while it's the picked tool. Every card's text (Acts.CARDS text) is placeholder wording; a READIED card's: play it to shoot, gone when its time runs out or on REDRAW.
- FRUIT: a dot a fruit at the button's right end; DRINK? is EAT?; the tutorial says eat; SPARE GOURD +1 FRUIT. Only the words: in the code it's still the flask.
- NEW HAND is REDRAW (N still). With THUMBSTICK BOTTOM in PORTRAIT it's in the bottom right corner (NEW_HAND_PAD), the deck's and used cards' counts in its ends (as in LANDSCAPE), the step count over it. Other ways to walk: where it was.
- Runs past 25 px pushed (PAD_RUN; was 18). THUMBSTICK AUTO still 18.
- Then: the pad drawn smaller (in the way of the buttons less), pushed as far as before. ASSUMED: cut-away (and where a press takes it) 20 px round (was 30); the knob goes 15/25 of the push, out to 15 px, its ring at 15 (there he runs). PC: the mouse no longer sets where it's pushed while it's held (it was wrong in PORTRAIT).
BUILT
- DuelMain.card_text / CARD_CLOSE, DuelMain.new_hand_at / NEW_HAND_PAD / PAD_RUN.

QUICK LOCK (2026-12-20)
DECIDED
- A quick lock in the bottom right corner of the play screen: a little crosshair (not a lock); tap it, then tap the enemy (as LOCK). SETTINGS: QUICK LOCK on or off.
ASSUMED (PLACEHOLDER)
- 16 px, 3 px in from the view's corner (over the day bar when it shows), an 11x11 crosshair (ring and four ticks) on a faded square; lit, dim and flickering just as LOCK. On by default, saved.
BUILT
- DuelMain.quick_lock, toggle "quick lock" (= "lock"), DuelHud._lock.

CONFIRM FIXED, HOLD TO CONFIRM (2026-12-20)
DECIDED
- CONFIRM seemed bugged: fix it.
- Another option: hold down on the play field to confirm (pick ATTACK, hold about half a second: the attack goes that way).
FOUND
- An action only starts between steps with him idle (DuelMain.act: u < 1 refused): CONFIRM (or the second tap) while he was still in a step, walking or finishing an attack, did nothing, with no sign. Also the picked card, longer, could reach over CONFIRM (cards are hit first).
ASSUMED (PLACEHOLDER)
- Done while he can't yet: kept and done as soon as he can, for 0.6 s at most (WANT_T); walking waits for it. CONFIRM is hit before the cards.
- HOLD TO CONFIRM: SETTINGS row, on by default, saved; the phone only (a click does it at once on PC). Held 0.5 s on the view, not dragged, with a tool to aim (not MOVE, not the bow's shot: that draws while held, not while picking a lock): aimed where it's held and done. A ring round the finger fills from 0.1 s. A quick tap aims as before.
BUILT
- DuelMain.wanted / _do_aimed / holds_to_confirm / hold_confirm, DuelHud._holding.

CONFIRM WITH A THUMB ON THE THUMBSTICK (2026-12-20)
DECIDED
- CONFIRM couldn't be pressed: attack picked, aimed, the button tapped, nothing.
FOUND
- Only the first finger was a press; any other was taken as looking round (dragging the view). With THUMBSTICK BOTTOM the default, a thumb's often on it, so buttons, aiming and CONFIRM did nothing with the other hand. And CONFIRM only showed with nothing held (the thumbstick counted), LANDSCAPE took any press while it was held as the thumbstick's, letting go of another finger let go of the thumbstick, and the thumbstick and the aim shared where the finger was.
BUILT
- FineScreen: the thumbstick takes whichever finger lands on it (pad_finger), cut or not; with the first finger on it, the next one down is the mouse (stand_in) till it's let go: buttons, aiming, CONFIRM, holding to confirm.
- DuelMain.pad_at (the thumbstick's own finger point), hands_free (CONFIRM and HOLD TO CONFIRM with the thumbstick held); another finger's let go leaves the thumbstick alone.
ASSUMED (PLACEHOLDER)
- A second finger on the view while the first is on a button (not the thumbstick) still looks round, as before.

## ENEMIES SLOWER

FOUND: the start felt harder than expected; enemies attacked too fast and too often.

BUILT: an enemy attack can have `hold` (extra wind-up steps at the start, its first frame held, so no new art) and a longer `after` (steps it waits once done).
- Soldier slash: wind-up 3 to 5, rest 1 to 5 (a swing every 15 steps in reach, was 9).
- Soldier torch: wind-up 2 to 4, rest 1 to 5.
- Spearman thrust: wind-up 3 to 5, rest 1 to 5.
- Archer shove: wind-up 2 to 3. Archer stab: wind-up 2 to 3, rest 2 to 5. Arrows unchanged.
- The knight is unchanged. WEAPONS mode shares the enemies, so it is slower too.

ASSUMED (PLACEHOLDER): all of these numbers.

DECIDED: enemies act at the same speed on every floor. No speed-up for later floors; a faster or slower enemy is a new enemy built that way.

## SICKLE

FOUND: the stone dagger is too weak to start with.

DECIDED: the druid starts with a SICKLE. Held diagonal like the longsword and swung the same way, slightly smaller. On the swing back the blade turns over, so each swing leads with the hook's point. The stone dagger stays, as a downgrade some future card gives.

BUILT: Acts.ITEMS "sickle" (key sk); the druid's and hero's rigs have sk_hilt / sk_blade parts and nodes and sk_hold / sk_light / sk_back / sk_heavy (copies of the longsword's clips). sk_blade@out (hook to one side) is shown for LIGHT, sk_blade (the other side) for the swing back, @edge between. HEAVY is the longsword's overhead chop.

ASSUMED (PLACEHOLDER): its numbers. LIGHT 20 damage, 15 stamina; HEAVY 40, 30; noise 10; the longsword's timings and lunges. Its shape and bone colour (the longsword's).

## BOSS REWARDS SKIPPED

FOUND: after the boss died, the next tap started a new run before his relics and cards could be picked. With the knight dead the fight was marked won again on every step after his death (only the first was undone), so if anything was still moving (the rest of a swing) the win screen came up and a tap restarted.

BUILT: on a map with a boss the fight is never won; his death gives his rewards, and taking them goes to the next floor.

## DRAW BAR

DECIDED:
- Hits fill a bar that draws a card when full (3). It keeps what it has when weapons are swapped.
- A hit adds: ice dagger 1; sickle, thorn pike, bone saber 2; bone greatsword 3; light bow 1; oaken bow 2; the beetle's snap 2.
- Charm: when hits draw, draw 1 more card (HUNGRY ROOTS, name a draft).
- Charm: every hit adds 1 more to the bar (a medium weapon then draws on every hit).

- A hit past full carries over into the next fill. HEAVY doesn't fill it. REDRAW stays at 7 hits.

BUILT: CARD_RULES "bar" 3; Acts.ITEMS "fill" per weapon; CardDuel.bar, _light_hit(fill). A LIGHT or BACKSTAB that hits, or a bow's shot that hits, fills it; a thrown weapon only counts for REDRAW, as before. The bar isn't put aside for SHIFT BEETLE (the snap fills the same bar). Three pips along the bottom of ATTACK. Tutorial's draw step reworded.

ASSUMED (PLACEHOLDER): charm names HUNGRY ROOTS (uncommon) and KEEN EDGE (rare), and their rarities; the drake's ATTACK fills as the weapon in hand; anything without a fill adds 2; a thrown weapon fills nothing.

## FRUIT BITES

DECIDED:
- A FRUIT has 2 bites; each bite gives back 60% of his health, not at once but over half a second of time passing.
- He starts with 1 FRUIT.
- Charms: another bite per FRUIT; more back per bite; a slow bite (twice the health, 120%, over about 5 seconds).
- A new FRUIT is not a charm: an upgrade from bosses and the store. (SPARE GOURD as a charm goes.)
- A new FRUIT is one of the choices among the boss rewards (not given every boss), and now and then a special reward from an event room. (There are no event rooms yet.)
- The bite takes 3 steps; after it the health comes back over 0.5 s (7 steps) while he's free. A hit doesn't stop it.
- All FRUIT fill back at each floor's start, as before.
- No limit on how many FRUIT he can have.

ASSUMED (PLACEHOLDER):
- Charm names and rarities: THICK RIND (uncommon, +1 bite a FRUIT), SWEET PULP (common, +20%, so 80%), SLOW HONEY (uncommon, twice the health over 71 steps, about 5 s).
- The eating clip's 5 frames are spread over the 3 bite steps.

BUILT: the boss's FRUIT is a fourth choice, a button above the three charms. FRUIT dots on the button show bites left; the "+N" shows the bite's whole health when it's eaten. No event rooms yet, so no event FRUIT.

## CHARM DRAFTS

DECIDED:
- GREEN BLOOD: every second kill gives back a bite of FRUIT.
- THORN HIDE: each hit he takes draws a card. Keep the effect; the name has to change.
- HEARTWOOD: the hand holds 2 more cards (5 to 7). No full hand at each room.
- BURNING SAP: a hit sets the enemy alight, with a wait before it can again.
- STICKY SAP: an enemy hit winds up its next attack twice as long, with a wait before it can again.
- ROLLING THORN: rolling through an enemy hits it with his LIGHT. Rolls would have to go through enemies (today a roll stops at a body like walking does).
- BRIAR TRAIL: cut (too strong; it would make the fights we have trivial).
- ECHO SEED: cut (doesn't fit this game).
- OLD GROWTH: cut as a charm. Keep the idea for a CARD: if it kills an enemy, +3 most health (like Slay the Spire's FEAST).
- The FRUIT charms (THICK RIND, SWEET PULP, SLOW HONEY) are good.

- THORN HIDE is named REACTIVE SHELL.
- BURNING SAP and STICKY SAP wait 5 seconds of time passing to start.
- Rolls never go through enemies unless a charm or card makes them. ROLLING THORN does: its hit works like a LIGHT (fills the draw bar).
- All of these are rare.

- GREEN BLOOD's kill count carries from one floor to the next.

BUILT: GREEN BLOOD, REACTIVE SHELL, HEARTWOOD, BURNING SAP, STICKY SAP, ROLLING THORN (all rare). The OLD GROWTH card is not built.

ASSUMED (PLACEHOLDER):
- GREEN BLOOD: a kill by anything counts (burning too); the count starts when it's taken; a bite back can't go past his most bites.
- REACTIVE SHELL: only a hit that gets through draws; a hit on his shield doesn't.
- BURNING SAP and STICKY SAP: his blade's hits (LIGHT, HEAVY, BACKSTAB, ROLLING THORN) and throws (decided); not arrows or other shots. Each has one 5 s wait for all enemies. The fire is the usual fire burn. Twice the wind-up holds its first frame for the extra steps.
- ROLLING THORN: each enemy is hit once a roll, for the right-hand weapon's LIGHT damage (from behind and BRIAR GRIP count). With a bow, its shot's damage undrawn, using no shot (decided). A roll can end inside an enemy; he walks out of it.

## COMMON CHARMS

DECIDED:
- SOFT MOSS: the first hit he takes each fight does half damage.
- A free block: each fight, one GUARDed hit is stopped whole. It's used before a shield's blocks. A weapon's GUARD stops the whole hit too, arrows included. An unused one doesn't carry into the next room: never more than one.
- SHARP THORNS: BACKSTAB does 50% more (it's hard to pull off).
- LIGHT FEET: a roll costs 10 less stamina.
- Also wanted: STILL WATER, BARK GUARD, TOUGH SKIN, SHADE LEAF, CLEAN CUT, HEARTY MEAL, GREEN SHOOT, SEED POUCH (back now that a fight deals a new hand).

BUILT: all twelve, common: SOFT MOSS, HARD BARK (the free block), SHARP THORNS, LIGHT FEET, STILL WATER (WAIT gives back twice the stamina), BARK GUARD (stamina comes back at full speed with GUARD up), TOUGH SKIN (a hit stops him 1 step, not 2), SHADE LEAF, CLEAN CUT (a kill puts 1 in the draw bar), HEARTY MEAL (a bite gives back all his stamina), GREEN SHOOT (his first hit on each enemy puts 1 more in the draw bar), SEED POUCH (a fight's hand has 1 more card).

ASSUMED (PLACEHOLDER):
- The names (HARD BARK is new).
- "Each fight" is each room with enemies (the start room counts), the same rooms that deal a new hand. In the KNIGHT room or tutorial, once.
- SOFT MOSS: a hit that gets through; chip through a GUARD doesn't use it.
- HARD BARK does nothing without a GUARD to put up (the SICKLE has none; a shield or a two-handed weapon does).
- LIGHT FEET: 10 off the cost shown in cards mode (50 to 40).
- SHADE LEAF: an enemy has to see him 4 steps in a row (about a quarter second) to notice him. Hits and yells still alert at once.
- CLEAN CUT: a kill by anything counts (burning too).
- GREEN SHOOT: any hit of his counts (thrown, shot, areas he made).
- SWEET PULP: two levels, 10% each (decided, built). It can be offered again until he has both; each copy is its own gem in the top bar.

## A NEW HAND EACH FIGHT

FOUND: today the deck is shuffled once a floor (3 dealt); hand, deck and played cards carry on from room to room.

DECIDED:
- When a fight starts, the cards in his hand and those played go back into the deck, it's shuffled, and a new hand is dealt. Nothing else changes (changed: at first READIED cards, weapons, the flame, the draw bar and REDRAW's count reset too, and hits between fights filled nothing). A fight starts on walking into a room with enemies still in it; later other things can start one (an event room that turns into a fight). Cleared rooms and halls don't.
- A charm: pick a card from the deck when it's taken; it's marked, and it's the first card dealt every fight.
- The marked card can be any card that isn't temporary (READIED cards are). That charm is rare.
- More charms like it, one for each kind of card (weapon, melee, self, target, area): the same, but the card picked must be of that kind. Not offered if the deck has none of that kind. These are uncommon.
- LATER (idea, not now): cards that carry on from fight to fight and only go back on a new floor, perhaps with a timer so they can't be fished for in the first fight and kept for the boss.

BUILT: all of the above but the LATER idea. The charms: CHOSEN SEED (any card, rare), CHOSEN BLADE (WEAPON), CHOSEN BLOW (MELEE), CHOSEN SHAPE (SELF), CHOSEN SHOT (TARGET), CHOSEN GROUND (AREA). Taken, a list of his cards to pick from (no SKIP).

ASSUMED (PLACEHOLDER):
- The charm names.
- The room he starts a floor in counts as its first fight: the floor's first hand is its hand (marked cards first there too).
- The new hand waits until he's not mid-swing or casting. As the beetle there's no new hand for that fight (its own cards carry on).
- Walking back into a room whose fight started last (enemies still there) doesn't deal again.

## DARKNESS, SHRUB FIRE

DECIDED:
- He shouldn't see fully in the dark.
- Shrubs can be set on fire, but not at once: fire around one long enough dries it out, then it catches.
- No shrubs or bushes in the inside rooms.
- Shrubs aren't square.

BUILT:
- In his line of sight, dark ground is seen only within 40 px of him (DARK_SIGHT), dim ground within 80 px (DIM_SIGHT); lit ground as far as before. The rest is black, or greyed where he's been. Enemies there aren't shown (as before: they're seen only that near in the dark too).
- SHRUB FIRE: fire touching a shrub dries it (it browns); after 3 s of fire all told it catches. Unlit, the drying wears off at half that speed. Burning 3 s, it sets anyone in it alight, lights the ground round it like a campfire and dries shrubs touching it; then it's gone.
- The two shrubs in roofed rooms are gone. The first area's one is now two touching shrubs, so fire spreading can be seen. A check fails if a shrub is in a roofed room.
- Shrubs are lumpy rounds in their box; hiding in one goes by the round.

ASSUMED (PLACEHOLDER):
- The numbers: 40 px, 80 px, 3 s to catch, 3 s burning, wearing off at half speed.
- What dries a shrub: a burning area over it, someone alight in it, a fire shot flying through it, a fire breath reaching it, the flame in his hand while he's in it, a torch or campfire touching it, a burning shrub touching it.
- A burning shrub keeps anyone in it alight (the usual fire burn).
- The second shrub in the first area (added).
- Shadows by day still fall from a shrub's box.

## HALF AND FULL FORMS

DECIDED:
- A shift card played once gives the half form (as SHIFT DRAKE does now). A second copy of the same card, drawn and played while in the half form, completes the change to the full form (its own deck, as SHIFT BEETLE does now). So the full form needs two of that card in the deck.
- The shift card played goes into an exile area, not the played pile, so it can't be drawn again while shifted. Exiled cards go back into the draw pile at the next fight.
- Completing the change starts the full form's timer.
- The beetle is a Hercules beetle. A half beetle form is wanted, and a full drake form.

BUILT:
- Exile: a played shift card goes into exile (CardDuel.exile); at the next fight he starts as himself it goes back into the deck with the new hand's shuffle. Counted as his (every_card).
- The beetle redrawn as a Hercules beetle (art/beast.rig.json, same joints and clips): long leaf-veined wing cases, a bark plate, and two big claws from the head (the old jaw joints, so they open and shut as the jaws did; they no longer cross when shut). Seen from above a real Hercules beetle's two horns sit one over the other, so they are drawn side by side to read as two claws (ASSUMED). The bite hits with the claws and the head; the charge with the shell too.

ASSUMED (PLACEHOLDER):
- A fight while still shifted leaves the exiled cards in exile (else a single card could be drawn again for the full form).
- The bite and charge now reach as far as the claws (much further than the old jaws).
- LIGHT is a swipe: the head (claws open) swings across from left to right; LIGHT straight after is the swipe back, right to left (the swing back the swords have). The whole beetle turns with the swipe (the body swings to the side, the head further). Its timing is now wind 1, swing 2 (both hit), rec 1 (was swing 1): ASSUMED, a swipe needs more than one hitting step. The old snap clip is unused.
- HEAVY: the head no longer shoots forward off the body; the beetle steps forward instead (its lunge 3 -> 7.5 px a hitting step: 5 first, ASSUMED, then 50% more). Its pull back is a step longer (wind 3 -> 4) and its rest a step shorter (rec 3 -> 2), the same 8 steps; the claws go from wide open to shut in one step (the first hitting step).

NOT BUILT YET (ON HOLD: the forms are being rethought; only the beetle's look was changed):
- What the half beetle does (suggested: wing cases on his back stop 3 GUARDed hits; a horn: ATTACK a jab, HEAVY a toss).
- The full drake: its deck (suggested BITE, TAIL SWEEP, FIRE BREATH, WING GUST; walks) and its art.
- Until then SHIFT BEETLE still goes straight to the full beetle and a second SHIFT DRAKE starts the half drake's time over.

## CLASSES (2027-01-01)

DECIDED
- Several plant druid classes, picked for a run. Thought of so far: GUARDIAN (weapons a lot, weapon enchantments: left for now), one that summons plant creatures to fight for him (not named; later), SHIFTER (transformation: a new system of parts making forms, still to be planned).
- No card belongs to a class yet. Weapons are not class-gated. SHIFT BEETLE and SHIFT DRAKE are not the shifter's either (the new system replaces them).
- A run starts as CLASSLESS (the druid as he was, his old deck: every card can be tried with it) or SHIFTER.
- SHIFTER's starting deck: 4 HEAVY, 2 ROOTS, 2 FIRE.

BUILT
- Acts.CLASSES: name and starting deck of each.
- The title's CARDS (or Space) opens a class pick: CLASSLESS or SHIFTER (Up / Down, Space starts the lit one; Esc back). TESTING has a CLASS button going round them (CLASSLESS to start).

ASSUMED (PLACEHOLDER)
- The class pick's look and keys; the class kept for the next run until changed. A death's new run keeps the class.
- Nothing else differs between the classes yet (same weapon, same rewards, same charms).

DEATH SUMMARY (2027-01-01)
- DECIDED: dying on a run shows a summary, with RETRY, CLASS SELECT and MAIN MENU.
- BUILT: YOU FALL, the class, then FLOOR, ROOMS CLEARED (this run), ENEMIES SLAIN (by anything, this run), CARDS, CHARMS; RETRY (Space: a new run as the same class), CLASS SELECT (C), MAIN MENU (Esc). The tutorial and the weapons mode keep the old YOU FALL / SPACE.
- ASSUMED: what the summary lists; RETRY is a fresh run (new map roll), not the same one again.

## SHIFTER PARTS (2027-01-01)

DECIDED
- Part cards: HORNS, WINGS, PLATING, SCALES, FUR, FANGS, TALONS. Each puts that part on the druid. They all stack.
- Build the parts on their own first. LATER (keep in mind, not now): sets of parts making a form (beetle, drake); a part used while in a form changing it (a fur-covered drake, a drake with wing cases, an insect-like drake).
- HORNS: a roll stops on the first enemy it hits, hurting only it; it and he are both knocked back (so it still works as a dodge). On a cooldown.
- WINGS: ROLL is a jump: further, more i-frames, flying over things (enemies, low walls, shrubs, ground areas; not full walls). He picks how far by aiming; an arc through the air, so always the same time. Same stamina as a roll. On a cooldown.
- Most active parts of shifting are on cooldowns.
- PLATING: blocks without GUARD; 3 blocks a fight, from any side, even while attacking, used before a shield's. With GUARD up, a block isn't used up.
- PLATING + WINGS (plated wings): hits from behind (the back half) are blocked without using a block.
- SCALES: fire doesn't catch on him.
- FUR: protects from poison (health alone was boring; maybe more defensive later).
- FANGS: with no weapon card, HEAVY is a bite. TALONS: with no weapon card, ATTACK is a claw swipe.
- SHIFTER's starting deck: 4 HEAVY, 2 ROOTS, 2 FIRE and one of each part (15 cards; CLASSLESS has 11).
- THINKING: turn speed mattering more.

BUILT
- Acts.CARDS (kind "part", group self) and Acts.PARTS; CardDuel parts / has_part / _put_on, plates, horn_at, wing_at; _part_roll (the jump or the ram), _ram, _landing, _air_clear, airborne (in the air: straight there over bodies and low walls, not in areas); blocks/guarding/_blocked (PLATING, the plated wings); _shed (SCALES, FUR); spec (FANGS, TALONS: the drake's chomp and claw swipe, his own head); _parts_pose.
- Art (art/druid.rig.json, hidden nodes shown by the parts): bone horns curling out from his head (pale at the base, dark at the tips, reaching past his hood), folded leaf wings on his back (bark ones when plated), bark plates on his shoulders and back, teal scales on his back, pale fur tufts round him, fangs at his mouth, claws on both hands (TALONS: pale at the base, dark at the tips; the drake keeps its plain ones). The jump lifts him in an arc (7 px up) with a shadow under him.

ASSUMED (PLACEHOLDER)
- A part lasts the rest of the fight, gone at the next. Playing one he has again does nothing new.
- Cast: 4 steps, 10 stamina; common reward cards for anyone.
- HORNS: 20 damage, it's pushed 16 px, he's pushed back 10 px; 40 steps before the next ram (meanwhile a plain roll).
- WINGS: 16 to 64 px, 4 steps, safe for the first 3 (a roll: 2); 40 steps before the next jump (meanwhile a plain roll). If the spot aimed at is taken (a wall, a low wall, someone) he comes down at the furthest clear point before it.
- PLATING with GUARD up: any PLATING block then is free. Plated wings: "behind" = more than 90 degrees from where he faces.
- No sign yet of when the ram and the jump are ready again.
- TALONS' swipe (asked: wider, longer, a faster swing, the same time, with a wind-up): its own clip "talon": 2 steps winding the arm back to his right (the torso turning), 1 step swinging it across to his left at full reach, no recovery (3 steps, as the claw swipe); 15 damage, 8 px lunge. The drake keeps its claw swipe.
- (DECIDED) TALONS: two ATTACKs in a row are a right then left swipe. BUILT: ATTACK straight after is "talon_back", the left hand's swipe the other way (the same timing), hitting with the left claws (Acts "then blade", the swing back's other hand).
- (DECIDED) TALONS with the left hand full (a shield, a torch, a flame): the swipe back is the right hand's backhand. BUILT: clip "talon_backhand" (the right arm back across to his left, then out to his right; the same timing), hitting with the right claws.

FORMS FROM PARTS (2027-01-02)
DECIDED
- With every part of a set on him he turns into its form straight away; it lasts the rest of the fight and the parts stay on.
- BEETLE: HORNS + PLATING + WINGS (the beetle as SHIFT BEETLE makes it).
- DRAKE HALF FORM: SCALES + FANGS, the drake's head as SHIFT DRAKE makes it.
- FULL DRAKE: WINGS + SCALES + FANGS + TALONS, a whole drake body with its own deck (like the beetle). The look first, then the deck.
- FULL DRAKE art (BUILT, not in the game yet): art/drake.rig.json, from above: the drake head (1.3x) on a neck, a body with spine plates, wings swept back along its sides (not out to the sides; bone arm, a claw at the wrist, three bone fingers, scalloped skin: bark brown, fading through olive to green where they join the body), four legs with bone claws, a two-piece tail with a spade tip; a "walk" clip like a lizard from above: the body in two (chest with the front legs, wings and neck; hips with the back legs and tail), the chest turning 18 degrees as a front leg reaches forward and the hips the other way, the neck turning back so the head keeps pointing ahead, the tail carrying the wave on, the wings riding on the chest with a small sway. Drawn at 1.2x (PLACEHOLDER).
BUILT
- Acts.FORMS; CardDuel part_form, _part_forms (only the part just put on can finish a set, so TURN BACK isn't undone by another part), _end_part_form (at the next fight). TURN BACK still works on them.
ASSUMED (PLACEHOLDER)
- The HUD's shift bar shows full for a form from parts (it has no time running down).
- As the beetle the parts do nothing (its own cards and wing cases); back as himself they work again.

FULL DRAKE IN THE GAME (2027-01-02)
DECIDED
- Its own deck like the beetle: HEAVY CHOMP x3, TAIL SLAM x2, WING BEAT x2, FIRE BREATH x1. With no card ATTACK is a chomp; ROLL is the wings' jump; no fire catches on it; no blocks. The drake head grows into it when the set is done.
- No claw swipes. TAIL SLAM: a spin with the tail up, the slam as the second beat; it leaves the drake facing away from the enemy.
- WING BEAT: rears up on its hind legs (from above the body shortens as it tips up, the head barely changes), the wings unfold into a wide fan, then swing forward fast and linger there, beside the head, not over it. Pushes back enemies in front and turns shots back.
- Drake eyes: thin dark lines (the druid's drake head too, so both forms).
BUILT
- Acts.FULL_DRAKE, BEASTS, the "drake jaws" item (chomp, heavy chomp, tail slam, wing beat, breath), the four cards (pictures from the drake puppet), DUEL_UNITS drake, FORMS "full drake". CardDuel beast (hero_kind), _become(kind), _beast_pose, _jump, _beast_marks / _deflect / _gust_push, shot_from (breath from the mouth), the "drake jaws" / "drake tail" blades. Puppet: the grow track (RigArt), the wing's three shapes (folded, half, fanned), a "roll" clip for the jump.
ASSUMED (PLACEHOLDER)
- All numbers: damage, lunges, stamina, 100 extra health, the gust's 120 degree wedge / 40 px / 20 px push, the mouth 12 px ahead, scale 1.0, step counts (wing beat 3 up, 1 swing, 3 held, 2 down).
- WING BEAT does no damage. Turned-back shots become the drake's and go their full range again.
- The jump uses WINGS' numbers and its cooldown; cooling down, ROLL is a plain roll.
- TAIL SLAM hits only on the slam, with the whole tail; a small push.
- The GUARD button stays (greyed, 0) as the drake.
