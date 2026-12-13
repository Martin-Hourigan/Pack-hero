"""Makes art/druid.rig.json from art/hero.rig.json: the same joints and clips
(so every swing is the same), with the parts drawn as a plant creature whose
weapons are grown from wood and bone. One-off: don't run it again once the
druid's been edited in the puppet editor.

    python tools/make_druid.py
"""
import json
import os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
BARK, BARK_DARK, BARK_LIGHT = "#6b4a2f", "#463020", "#8a6540"
MOSS, LEAF, LEAF_LIGHT = "#4f6b34", "#7fa650", "#b5d67a"
BONE, BONE_DARK = "#e6dcbc", "#b3a582"
THORN, GLOW = "#b98f58", "#c8f08a"


def line(a, b, w, c):
    return {"type": "line", "pts": [list(a), list(b)], "w": w, "color": c}


def oval(x, y, rx, ry, c):
    return {"type": "ellipse", "pts": [[x, y]], "rx": rx, "ry": ry, "color": c}


def poly(pts, c):
    return {"type": "poly", "pts": [list(p) for p in pts], "color": c}


def leaf(x, y, tx, ty, c, w=1.2):
    """A leaf from (x, y) to its tip."""
    dx, dy = tx - x, ty - y
    n = (dx * dx + dy * dy) ** 0.5
    mx, my = x + dx * 0.45, y + dy * 0.45
    ox, oy = -dy / n * w, dx / n * w
    return poly([(x, y), (mx + ox, my + oy), (tx, ty), (mx - ox, my - oy)], c)


def sabre(length, full, half, tip, col, bend):
    """A blade that curves to one side, cut short when it's seen end on."""
    def y(x):
        return bend * (x / full) ** 2
    xs = [length * i / 4 for i in range(5)]
    top = [(x, y(x) - half) for x in xs]
    low = [(x, y(x) + half) for x in xs]
    return poly(top + [(length + tip, y(length + tip))] + low[::-1], col)


rig = json.load(open(os.path.join(ROOT, "art", "hero.rig.json"), encoding="utf-8"))
P = rig["parts"]


def put(name, shapes):
    P[name]["shapes"] = shapes


# The body: a bark trunk with moss, leaves round a wooden head.
put("torso", [oval(0, 0, 3.2, 4.8, BARK_DARK), oval(-0.4, 0, 2.3, 3.8, BARK),
              oval(-1.2, -2.2, 1.2, 1.4, MOSS), oval(-1.0, 2.4, 1.2, 1.2, MOSS)])
put("helm", [leaf(-1, 0, -5, 0, MOSS, 1.5), leaf(-0.8, -1, -3.8, -3.6, LEAF, 1.4), leaf(-0.8, 1, -3.8, 3.6, LEAF, 1.4),
             leaf(0, -1.4, -0.6, -4.6, MOSS, 1.3), leaf(0, 1.4, -0.6, 4.6, MOSS, 1.3),
             oval(0, 0, 2.3, 2.1, BARK_LIGHT), oval(-0.6, 0, 1.4, 1.4, BARK),
             oval(1.5, -0.9, 0.5, 0.5, GLOW), oval(1.5, 0.9, 0.5, 0.5, GLOW)])
put("upper", [line((0, 0), (3.5, 0), 2, BARK_DARK), leaf(1, 0, 0.2, -2.2, LEAF, 0.8)])
put("fore", [line((0, 0), (3.5, 0), 1.5, BARK), oval(3.5, 0, 1.0, 1.0, BARK_LIGHT)])

# Swords: a wooden grip, a bone blade.
put("ls_hilt", [line((-3, 0), (0.5, 0), 1, BARK), line((1, -1.5), (0.5, 1.8), 1.2, MOSS)])
put("cm_hilt", [line((-5, 0), (1, 0), 1.5, BARK), line((1.5, -4), (1.5, 4), 1.5, BARK_LIGHT),
                line((1.5, -4), (3.2, -5), 1, THORN), line((1.5, 4), (3.2, 5), 1, THORN), oval(1, 0, 1.2, 1.2, MOSS)])
put("ss_hilt", [line((-2.5, 0), (0.5, 0), 1, BARK), line((1, -1.5), (1, 1.5), 1, MOSS)])
put("dg_hilt", [line((-2, 0), (0.5, 0), 1, BARK), line((1, -1), (1, 1), 1, MOSS)])
for cut, f in (("", 1.0), ("@75", 0.75), ("@50", 0.5), ("@25", 0.25)):
    put("ls_blade" + cut, [sabre(13 * f, 13, 1.0, 2 * f, BONE, 1.8)])
    length = 17.8 * f
    teeth = [poly([(x, 1.1), (x + 1.4, 2.4), (x + 2.2, 1.1)], BONE_DARK) for x in (4, 8, 12) if x + 3 < length]
    put("cm_blade" + cut, teeth + [poly([(0, -1.1), (length * 0.7, -1.6), (length, -1.1), (length + 3 * f, 0),
                                         (length, 1.1), (length * 0.7, 1.6), (0, 1.1)], BONE),
                                   line((1, 0), (max(length * 0.8, 1.5), 0), 1, BONE_DARK)])
    put("ss_blade" + cut, [sabre(7 * f, 7, 1.0, 2 * f, BONE, 1.0)])
    put("dg_blade" + cut, [poly([(0, -1), (4 * f, -0.8), (5.5 * f, 0), (4 * f, 0.8), (0, 1)], THORN)])

# The pike: a branch with a long thorn.
put("pike", [line((-4, 0), (16, 0), 1.5, BARK), leaf(3, 0, 0.8, -2, LEAF, 0.8), leaf(9, 0, 7, 2, LEAF, 0.8)])
put("pike_head", [poly([(0, -1.3), (4, 0), (0, 1.3)], THORN)])

# A shield of bark.
put("shield", [poly([(0.5, -4.5), (1.6, -4.2), (2.3, 0), (1.6, 4.2), (0.5, 4.5), (1.1, 0)], BARK),
               line((1.6, -4.2), (2.3, 0), 1, BARK_LIGHT), line((2.3, 0), (1.6, 4.2), 1, BARK_LIGHT),
               oval(1.6, -2, 0.8, 1, LEAF), oval(1.8, 1.8, 0.8, 1, MOSS)])

# The darts: pods down the forearm, no crossbow.
put("xb", [line((-5, 0), (1.5, 0), 2.6, BARK), oval(1.6, -1.2, 1.1, 0.9, LEAF), oval(1.6, 1.2, 1.1, 0.9, LEAF),
           oval(-1.5, 0, 1.6, 1.2, MOSS)])
put("xb_bolt", [poly([(1.5, -1.7), (5, -1.2), (1.5, -0.7)], THORN), poly([(1.5, -0.5), (6, 0), (1.5, 0.5)], GLOW),
                poly([(1.5, 0.7), (5, 1.2), (1.5, 1.7)], THORN)])

# The staff: a crooked branch, a green light in its fork.
put("staff", [line((-5, 0.4), (2, -0.5), 1.5, BARK), line((2, -0.5), (9.5, 0.3), 1.5, BARK),
              line((9, 0.3), (12.5, -1.8), 1, BARK_LIGHT), line((9, 0.3), (12.5, 1.8), 1, BARK_LIGHT),
              oval(11.6, 0, 1.3, 1.3, GLOW), leaf(5, 0, 3, 2.2, LEAF, 0.8)])

# The bow: a bent branch, still in leaf; thorn arrows.
put("bow", [line((0, -7), (1.5, -4), 1, BARK), line((1.5, -4), (2.2, 0), 1.4, BARK_LIGHT),
            line((2.2, 0), (1.5, 4), 1.4, BARK_LIGHT), line((1.5, 4), (0, 7), 1, BARK),
            leaf(1.5, -4, 3.8, -5.4, LEAF, 0.9), leaf(1.5, 4, 3.8, 5.4, LEAF, 0.9)])
put("arrow", [line((0, 0), (9, 0), 1, BARK_LIGHT), poly([(8.5, -1), (11, 0), (8.5, 1)], BONE)])
put("arrow_fire", [line((0, 0), (9, 0), 1, BARK_LIGHT), poly([(8.5, -1.2), (11.5, 0), (8.5, 1.2)], "#e08a44")])
for i in range(8):
    for s in P["string%d" % i]["shapes"]:
        s["color"] = LEAF

with open(os.path.join(ROOT, "art", "druid.rig.json"), "w", encoding="utf-8", newline="\n") as f:
    json.dump(rig, f, indent=1)
print("art/druid.rig.json")
