"""Aëla and Ren: faces, outfits and weapons. Same rules as heroes.py, used by build_heroes.py.

Aëla = a falcon: hood with a beak, mantle and cape of feathers, tall recurved bow, quiver over the shoulder.
Ren = a cherry tree in the wind: straw hat, white kimono worn off one shoulder, ink hakama that turns pink at the hem, long katana.
"""
import math

from mathutils import Vector

from heroes import (CHOCO, DARK, GOLD, GOLD_DARK, HOT, LEATHER, QUARTER, SIDES, arm, around, belt, blend, body, boots, chain, circle, coat_tail, fist,
                    hanging_cape, leg, linear, on_rings, sew, shades, skirt, strand, studs, tail, thread, trunk, way_x)
from kit import Model

FOREST, MOSS, LEAF, LIME = linear("1f4a2e"), linear("35703a"), linear("6fae3f"), linear("cdf07a", alpha=0.25)
PINE, SAND, ASH_HAIR, ASH_LIGHT = linear("14301f"), linear("d9c69a"), linear("d9c08a"), linear("f3e6c0")
INK, LACQUER, LACQUER_LIGHT = linear("24222e"), linear("1b1a22"), linear("3b3848")
SILK, SILK_SHADE, PETAL, ROSE = linear("f7f1ee"), linear("d9cbd0"), linear("ffb3c8"), linear("e8638c")
STRAW, STRAW_DARK, STRAW_LIGHT, ROPE = linear("d9b565"), linear("9c7636"), linear("efd592"), linear("e6d3a3")
RAVEN, RAVEN_LIGHT = linear("17161f"), linear("393648")
PETAL_GLOW = linear("ff9dbd", alpha=0.12)

# Aëla: the golden eyes of a falcon, rising far at the corner, two marks of green below.
AELA_FACE = dict(brow="8a6a3a", iris="ffc21f", rim="6b4208", sun="fff0a0", lip="94503c", lip_light="b56a50", lash="1d2417", skin="b87f56", nose="d99f74", cheek=None,
                 tall=0.8, tilt=0.024, brow_rise=-0.004, brow_size=1.1, smile=0.8, paint="3f8a3a")
# Ren: calm half-closed eyes of dusk pink, heavy straight brows, a mouth that says nothing.
REN_FACE = dict(brow="17161f", iris="d8547f", rim="5a1a34", sun="ffc2d4", lip="b5705f", lip_light="cc8a76", lash="14121a", skin="dba984", nose="f3cba9", cheek=None,
                tall=0.6, tilt=0.01, brow_rise=-0.018, brow_size=1.6, smile=0.0, paint=None)


def feather(m, path, wide, color, weights, shaft=GOLD_DARK, tip=None, flat=0.28):
    """A flat leaf with its shaft on top. The tip can have its own color."""
    points, thick = strand(path, (wide * 0.45, wide * 0.95, wide, wide * 0.72, 0.0), 5)
    m.tendril(points, thick, shades(path, color, color, tip or color) if tip else color, sides=5, flat=flat, weights=weights, soft=bool(tip))
    if shaft:
        up = Vector((0, 0.0, wide * flat * 0.9)) if abs((Vector(path[-1]) - Vector(path[0])).normalized().z) < 0.7 else Vector((0, wide * flat * 1.0, 0))
        thread(m, [tuple(Vector(p) + up) for p in path], (0.003, 0.005, 0.0), shaft, weights, 3, 3)


def panel(m, angle, width, rings, color, weights):
    """Like tail(), lighter: one row per ring."""
    def place(u, v):
        i = round(v * (len(rings) - 1))
        z, r = rings[i]
        return around(angle + (u - 0.5) * width * (1.0 - v ** 2.5), r, z, 0.9)
    m.cloth(place, 4, len(rings) - 1, around(angle, -0.02, 0), color, weights=weights)


# --- Aëla ------------------------------------------------------------------------------
def outfit_aela():
    m = Model("outfit_aela", 50, outline=0.014)
    trim = dict(sides=5, shell=False, vary=0)
    chest = {"Chest": 1}
    boots(m, LEATHER, MOSS, 0.44, 0.96)
    for side, way in SIDES:
        x, shin, thigh = 0.12 * way, {side + "LowerLeg": 1}, {side + "UpperLeg": 1}
        m.loft([(0.4, 0.07, 0.076, x, 0), (0.56, 0.09, 0.096, 0.115 * way, 0), (0.74, 0.1, 0.118, 0.095 * way, 0)], PINE, sides=10, weights=leg(side))
        # A long leaf up the shin, laces across the boot, talons of gold at the toes.
        m.tendril([(x, -0.08, 0.13), (x, -0.108, 0.28), (x, -0.112, 0.4), (x, -0.1, 0.52)], (0.018, 0.045, 0.04, 0.0), LEAF, sides=6, flat=0.5, weights=shin)
        thread(m, [(x, -0.108, 0.15), (x, -0.134, 0.29), (x, -0.13, 0.46)], (0.004, 0.006, 0.0), HOT, shin, 6)
        for z in (0.17, 0.25, 0.33):
            thread(m, [(x + math.sin(a) * 0.089, -math.cos(a) * 0.093, z + 0.018 * math.cos(a * 2)) for a in (0.7, 1.4, 2.2, 3.14, 4.0, 4.9, 5.58)], (0.006, 0.006), CHOCO, shin, 7, 3)
        for k in (-1, 0, 1):
            m.tendril([(x + 0.045 * k, -0.2, 0.05), (x + 0.05 * k, -0.245, 0.045), (x + 0.052 * k, -0.265, 0.01)], (0.02, 0.016, 0.0), HOT, sides=5, weights={side + "Foot": 1})
        if way < 0:
            m.loft([(0.575, 0.099, 0.106, 0.115 * way, 0), (0.6, 0.1, 0.108, 0.114 * way, 0)], LEATHER, sides=12, weights=leg(side), smooth=False)
            m.box((-0.215, -0.02, 0.56), (0.03, 0.06, 0.11), LEATHER, bevel=0.01, weights=thigh)
            m.tendril([(-0.222, -0.02, 0.6), (-0.225, -0.02, 0.7)], (0.014, 0.017), GOLD, sides=6, weights=thigh)
    # Tunic of green suede, a corselet of leather laced in front.
    shirt = [(0.78, 0.17, 0.148), (0.88, 0.138, 0.12), (1.0, 0.158, 0.136), (1.12, 0.186, 0.154), (1.22, 0.15, 0.118), (1.27, 0.08, 0.075)]
    m.loft(shirt, MOSS, weights=trunk)
    guard = [(0.86, 0.15, 0.132), (0.94, 0.155, 0.137), (1.03, 0.172, 0.152), (1.1, 0.19, 0.167)]
    m.loft(guard, LEATHER, sides=14, weights=trunk)
    for z in (0.865, 1.095):
        m.tendril([on_rings(guard, math.tau * i / 16, z, 0.004) for i in range(17)], [0.009] * 17, GOLD, weights=trunk, **trim)
    for k in range(4):
        low = 0.9 + k * 0.05
        for way in (-1, 1):
            thread(m, [on_rings(guard, -0.2 * way, low, 0.007), on_rings(guard, 0.0, low + 0.02, 0.01), on_rings(guard, 0.2 * way, low + 0.04, 0.007)], (0.005, 0.005), SAND, trunk, 4, 4)
    for way in (-1, 1):
        # Leaves tooled in the leather.
        for z, size in ((0.93, 0.7), (1.0, 1.0)):
            thread(m, [on_rings(guard, (0.45 + 0.0 * k) * way + 0.32 * way * k / 3, z + 0.05 * size * math.sin(math.pi * k / 3), 0.006) for k in range(4)], (0.0, 0.008 * size, 0.0), LEAF, trunk, 6, 4)
    belt(m, 0.835, 0.168, 0.147, CHOCO, GOLD, 0.05)
    m.ball((0, -0.182, 0.835), (0.02, 0.012, 0.026), LIME, rows=5, sides=8, weights={"Hips": 0.5, "Spine": 0.5}, shell=False)
    # Skirt: long feathers in two rows, short in front to leave the legs free.
    for row, (count, start, deep, color, tip) in enumerate(((9, 0.0, 0.0, FOREST, LEAF), (8, 0.36, 0.012, MOSS, HOT))):
        for i in range(count):
            for way in ((1,) if start == 0 and i == 0 else (1, -1)):
                angle = (start + i * 0.72) * way
                if abs(angle) > 3.2:
                    continue
                long = (0.56 if row == 0 else 0.64) - 0.16 * blend(abs(angle), 0.5, 1.6) * (1 if row == 0 else 0.7)
                rings = ((0.83, 0.168 + deep), (0.7, 0.222 + deep), (long + 0.04, 0.262 + deep), (long, 0.278 + deep))
                swing = coat_tail(("f" if abs(angle) < 1.6 else "b") + ("l" if way > 0 else "r"))
                paint = lambda at, long=long, color=color, tip=tip: tip if at.z < long + 0.05 else color
                panel(m, angle, 0.62, rings, paint, swing)
                m.tendril([around(angle, r + 0.012, z, 0.9) for z, r in rings], (0.005, 0.006, 0.005, 0.0), GOLD if row else MOSS, weights=swing, **trim)
    # Cape: rows of feathers like the back of a falcon, darker towards the top, gold at the ends of the last row.
    for row, (top, low, half, color, tip) in enumerate(((1.2, 0.4, 0.27, PINE, HOT), (1.21, 0.62, 0.245, FOREST, LEAF), (1.22, 0.82, 0.22, MOSS, LEAF), (1.23, 1.0, 0.195, LEAF, HOT))):
        teeth = 5 + (row % 2)

        def place(u, v, top=top, low=low, half=half, row=row, teeth=teeth):
            point = abs(math.sin(u * math.pi * teeth)) ** 0.7
            side = (u - 0.5) * 2
            return (side * (0.15 + (half - 0.15) * v ** 0.8), 0.13 + 0.16 * v * (top - low) / 0.8 + 0.016 * row - 0.05 * side * side * (1 - v * 0.5),
                    top - v * (top - low) * (1.0 - 0.1 * side * side) - 0.07 * v ** 3 * point)
        m.cloth(place, teeth * 4, 4, (0, 0.012, 0), lambda at, low=low, color=color, tip=tip: tip if at.z < low + 0.005 else color, weights=hanging_cape, smooth=False)
        for i in range(teeth):
            u = (i + 0.5) / teeth
            thread(m, [tuple(Vector(place(u, v)) + Vector((0, 0.017, 0))) for v in (0.45, 0.75, 0.98)], (0.0, 0.006, 0.003), GOLD_DARK if row % 2 else SAND, hanging_cape, 3, 3)
    # Collar of the cape, a clasp shaped like a falcon with its wings open.
    m.loft([(1.19, 0.17, 0.145), (1.24, 0.165, 0.14, 0, 0.005), (1.3, 0.115, 0.108, 0, 0.012), (1.33, 0.12, 0.115, 0, 0.018)], FOREST, sides=16, weights=chest)
    m.ball((0, -0.158, 1.215), (0.026, 0.018, 0.034), HOT, rows=6, sides=8, weights=chest)
    m.tendril([(0, -0.17, 1.24), (0, -0.182, 1.262), (0, -0.196, 1.25)], (0.016, 0.014, 0.0), GOLD, sides=6, weights=chest)
    for way in (-1, 1):
        for k in range(3):
            m.tendril([(0.015 * way, -0.162, 1.225 - 0.012 * k), (0.06 * way, -0.158, 1.245 - 0.022 * k), ((0.125 - 0.02 * k) * way, -0.135, 1.25 - 0.034 * k)], (0.012, 0.014, 0.0), GOLD if k % 2 else HOT,
                      sides=5, flat=0.6, weights=chest)
    # Mantle: feathers over both shoulders, much longer on the left one, which carries the bow.
    for side, way in SIDES:
        upper = {side + "UpperArm": 0.75, "Chest": 0.25}
        rows = ((0.4, 0.16, MOSS, LEAF), (0.33, 0.13, LEAF, HOT), (0.25, 0.1, HOT, None)) if way > 0 else ((0.3, 0.12, MOSS, LEAF), (0.23, 0.09, LEAF, HOT))
        for r, (reach, drop, color, tip) in enumerate(rows):
            for k in range(4):
                a = -1.05 + 2.1 * k / 3
                y, z = math.sin(a), math.cos(a)
                feather(m, [(0.1 * way, 0.09 * y, 1.235 + 0.05 * z + 0.012 * r), ((0.1 + (reach - 0.1) * 0.35) * way, 0.12 * y, 1.225 + 0.09 * z + 0.012 * r),
                            ((0.1 + (reach - 0.1) * 0.7) * way, 0.14 * y, 1.2 + 0.1 * z + 0.01 * r - drop * 0.25), (reach * way, 0.15 * y, 1.2 + 0.09 * z - drop * 0.5)],
                        0.06 if way > 0 else 0.052, color, upper, GOLD_DARK, tip)
    for side, way in SIDES:
        lower = {side + "LowerArm": 1}
        m.loft(way_x([(0.1, 0.08, 0.085), (0.2, 0.088, 0.088), (0.34, 0.07, 0.07), (0.46, 0.063, 0.063), (0.52, 0.062, 0.062)], way), FOREST, sides=10, axis="x", at=(0, 0, 1.2), weights=arm(side))
        # Long guard of leather on the arm of the bow; wrapped cords on the other.
        m.loft(way_x([(0.47, 0.071, 0.073), (0.55, 0.074, 0.076), (0.65, 0.056, 0.058)], way), LEATHER, sides=9, axis="x", at=(0, 0, 1.2), weights=lower)
        for x, r in ((0.48, 0.078), (0.64, 0.063)):
            m.loft(way_x([(x - 0.01, r, r), (x + 0.01, r, r)], way), GOLD, sides=9, axis="x", at=(0, 0, 1.2), weights=lower, smooth=False)
        if way > 0:
            for k in range(3):
                feather(m, [(0.63 - 0.03 * k, 0.05, 1.23), (0.57 - 0.04 * k, 0.1, 1.25), (0.5 - 0.05 * k, 0.15, 1.25), (0.42 - 0.05 * k, 0.2, 1.24)], 0.03, LEAF if k % 2 else MOSS, lower, None, HOT)
        else:
            for x in (0.52, 0.56, 0.6):
                m.tendril([(x * way, math.cos(a) * 0.076, 1.2 + math.sin(a) * 0.076) for a in (math.tau * i / 10 for i in range(11))], [0.006] * 11, SAND, weights=lower, **trim)
        fist(m, side, way, CHOCO, 1.0, GOLD if way > 0 else None)
    # Quiver over the right shoulder, on top of the cape, held by a strap across the chest.
    low, high = Vector((0.1, 0.27, 0.84)), Vector((-0.17, 0.25, 1.33))
    along = (high - low).normalized()
    m.tendril([tuple(low), tuple(low + along * 0.04), tuple(low.lerp(high, 0.5)), tuple(high)], (0.03, 0.058, 0.066, 0.074), LEATHER, sides=10, weights=chest)
    for t, r in ((0.12, 0.066), (0.55, 0.074), (0.97, 0.082)):
        m.tendril([tuple(low.lerp(high, t - 0.025)), tuple(low.lerp(high, t + 0.025))], (r, r), GOLD, sides=10, weights=chest, smooth=False)
    m.tendril([(low.x * 0.7 - 0.01, 0.335, 0.96), (-0.03, 0.342, 1.06), (-0.06, 0.332, 1.14)], (0.0, 0.026, 0.0), LEAF, sides=5, flat=0.5, weights=chest)
    for k, (dx, dy, more) in enumerate(((0.0, 0.0, 0.2), (0.036, 0.018, 0.15), (-0.036, 0.012, 0.17), (0.014, -0.034, 0.13), (-0.02, 0.04, 0.12))):
        start = high + Vector((dx, dy, 0))
        end = start + along * more
        m.tendril([tuple(start - along * 0.05), tuple(end)], (0.008, 0.008), SAND, sides=5, weights=chest)
        for turn in range(3):
            out = Vector((math.cos(turn * 2.09 + k), math.sin(turn * 2.09 + k), 0)) * 0.03
            m.tendril([tuple(end - along * 0.1), tuple(end - along * 0.06 + out), tuple(end - along * 0.005 + out * 0.9), tuple(end)], (0.0, 0.016, 0.012, 0.0), (LEAF, HOT, MOSS)[(turn + k) % 3], sides=4, flat=0.4,
                      weights=chest, shell=turn == 0)
    m.tendril([(-0.17, -0.02, 1.275), (-0.12, -0.13, 1.2), (0.0, -0.176, 1.07), (0.12, -0.14, 0.94), (0.165, -0.03, 0.87)], (0.018, 0.02, 0.02, 0.02, 0.018), CHOCO, sides=6, flat=0.6, weights=trunk)
    # Hair: pale, a fringe to one side, a thick braid that falls over the right shoulder.
    neck, head = 1.32, {"Head": 1}
    m.loft([(0.1, 0.165, 0.1, 0, 0.1), (0.2, 0.21, 0.15, 0, 0.068), (0.29, 0.212, 0.187, 0, 0.02), (0.36, 0.175, 0.16, 0, 0.02), (0.4, 0.05, 0.05, 0, 0.02)], ASH_HAIR, sides=14, at=(0, 0, neck), weights=head)
    for x0, x1, low_z, r, color in ((0.07, -0.18, 0.185, 0.054, ASH_HAIR), (0.07, -0.12, 0.235, 0.05, ASH_LIGHT), (0.07, -0.05, 0.27, 0.046, ASH_HAIR), (0.075, 0.02, 0.29, 0.036, ASH_LIGHT),
                                    (0.08, 0.13, 0.255, 0.044, ASH_HAIR), (0.085, 0.185, 0.19, 0.05, ASH_LIGHT)):
        path = [(x0 + (x1 - x0) * u, -0.2 * math.sqrt(max(0.0, 1 - ((x0 + (x1 - x0) * u) / 0.235) ** 2)) * (0.72 + 0.28 * min(1.0, u * 2.5)), neck + 0.37 - (0.37 - low_z) * u ** 1.6) for u in (0.0, 0.35, 0.7, 1.0)]
        m.tendril(*strand(path, (r * 0.5, r, r * 0.8, 0.0)), color, sides=6, flat=0.6, weights=head)

    def falling(at):
        free = blend(neck + 0.12 - at.z, 0.0, 0.25) * 0.75
        return {"Head": (1 - free) * (1 - blend(neck - at.z, 0.0, 0.2) * 0.5), "Chest": (1 - free) * blend(neck - at.z, 0.0, 0.2) * 0.5, "hair_r": free}
    line, _ = strand([(-0.19, -0.05, neck + 0.2), (-0.215, -0.1, neck + 0.05), (-0.18, -0.19, neck - 0.1), (-0.14, -0.225, neck - 0.27), (-0.125, -0.22, neck - 0.43)], (1, 1), 8)
    for i, at in enumerate(line[:-1]):
        size = 0.05 * (1 - 0.035 * i)
        for way in (-1, 1):
            m.ball(tuple(at + Vector((0.021 * way, -0.004 * way * (-1) ** i, 0.012 * way * (-1) ** i))), (size * 0.72, size * 0.75, size * 0.95), ASH_LIGHT if (i + (way > 0)) % 2 else ASH_HAIR, rows=5, sides=7,
                   turn=(0, 0.5 * way, 0), weights=falling, smooth=True)
    m.loft([(-0.018, 0.034, 0.034), (0.018, 0.034, 0.034)], GOLD, sides=8, at=tuple(line[-2] + Vector((0, 0, -0.03))), weights=falling, smooth=False)
    m.tendril([tuple(line[-1] + Vector((0, 0, 0.03))), tuple(line[-1] + Vector((0.005, 0, -0.03))), tuple(line[-1] + Vector((-0.01, 0.01, -0.1)))], (0.026, 0.034, 0.0), ASH_LIGHT, sides=7, weights=falling)
    feather(m, [tuple(line[-2] + Vector((-0.03, -0.02, -0.02))), tuple(line[-1] + Vector((-0.05, -0.02, -0.01))), tuple(line[-1] + Vector((-0.065, -0.01, -0.1)))], 0.022, LEAF, falling, None, HOT)
    left = lambda at: {"Head": 1 - blend(neck + 0.2 - at.z, 0.0, 0.2), "hair_l": blend(neck + 0.2 - at.z, 0.0, 0.2)}
    m.tendril(*strand([(0.18, -0.07, neck + 0.26), (0.212, -0.11, neck + 0.14), (0.2, -0.13, neck - 0.02), (0.215, -0.12, neck - 0.1)], (0.042, 0.04, 0.026, 0.0)), ASH_LIGHT, sides=6, weights=left)
    return m.build()


def falcon_hood():
    """Open on the face: the beak shades the forehead, long feathers leave from the temples."""
    m = Model("acc_falcon_hood", 51, outline=0.013)
    rows = ((0.462, 0.0, 0.05), (0.45, 0.1, 0.04), (0.4, 0.172, 0.03), (0.32, 0.222, 0.025), (0.21, 0.242, 0.03), (0.09, 0.228, 0.045), (-0.03, 0.185, 0.06))

    def place(u, v):
        step = v * (len(rows) - 1)
        i = min(int(step), len(rows) - 2)
        z, r, y = (rows[i][k] + (rows[i + 1][k] - rows[i][k]) * (step - i) for k in (0, 1, 2))
        gap = 1.12 * blend(v, 0.4, 0.62) ** 0.6
        angle = gap + (math.tau - 2 * gap) * u
        x, front, _ = around(angle, r, 0, 0.98)
        # A point behind, like a cowl.
        return (x, front + y + 0.07 * max(0.0, -math.cos(angle)) * math.sin(math.pi * v), z)
    m.cloth(place, 18, 9, (0, 0, -0.016), shades([(0, 0, 0.46), (0, 0, -0.03)], MOSS, FOREST, FOREST, PINE), soft=True)
    # Hem of gold around the face.
    edge = [place(0.0, v) for v in (1.0, 0.86, 0.72, 0.6, 0.5)] + [place(0.0, 0.42)] + [place(1.0, v) for v in (0.5, 0.6, 0.72, 0.86, 1.0)]
    m.tendril(*strand(edge, (0.012, 0.015, 0.017, 0.015, 0.012), 14), HOT, sides=5)
    # Beak: over the forehead, hooked, two eyes of light at its root.
    m.tendril(*strand([(0, -0.05, 0.46), (0, -0.17, 0.42), (0, -0.255, 0.345), (0, -0.275, 0.27)], (0.06, 0.072, 0.045, 0.0)), GOLD, sides=8, flat=0.7)
    thread(m, [(0, -0.07, 0.505), (0, -0.19, 0.468), (0, -0.285, 0.37)], (0.0, 0.01, 0.0), HOT, None, 7)
    for way in (-1, 1):
        m.ball((0.088 * way, -0.168, 0.392), (0.026, 0.016, 0.017), LIME, rows=6, sides=8, turn=(0, 0.45 * way, 0.4 * way), shell=False)
        m.tendril([(0.05 * way, -0.2, 0.4), (0.1 * way, -0.178, 0.425), (0.16 * way, -0.11, 0.44)], (0.009, 0.013, 0.0), GOLD_DARK, sides=5)
        # Crest: four feathers swept back and up, the highest the longest.
        for k, (up, back, size) in enumerate(((0.62, 0.32, 1.0), (0.52, 0.38, 0.92), (0.41, 0.4, 0.8), (0.29, 0.37, 0.66))):
            z = 0.4 - 0.055 * k
            feather(m, [(0.15 * way + 0.02 * k * way, -0.07 + 0.02 * k, z), (0.235 * way, 0.03 + 0.02 * k, z + 0.045), ((0.27 + 0.012 * k) * way, back * 0.55, (z + up) / 2 + 0.03), ((0.29 + 0.02 * k) * way, back, up)],
                    0.042 * size, LEAF if k % 2 else HOT, None, GOLD_DARK, HOT if k % 2 else LEAF)
        m.ball((0.222 * way, -0.045, 0.3), (0.018, 0.032, 0.032), HOT, rows=6, sides=8)
        m.ball((0.238 * way, -0.048, 0.3), (0.008, 0.016, 0.016), LIME, rows=5, sides=7, shell=False)
    # Rows of small feathers sewn on the back of the head.
    for row, v in enumerate((0.42, 0.56, 0.7)):
        for k in range(-3 + row % 2, 4):
            u = 0.5 + (k - 0.5 * (row % 2)) * 0.085
            at, below = Vector(place(u, v)), Vector(place(u, v + 0.15))
            out = Vector((at.x, at.y - 0.03, 0)).normalized() * 0.014
            m.tendril([tuple(at), tuple(at.lerp(below, 0.55) + out), tuple(below + out * 0.8)], (0.014, 0.027, 0.0), (MOSS, LEAF, MOSS)[row], sides=5, flat=0.45, shell=False)
    m.build()


def bow():
    """Held in the left hand: the top is at -Y, the arrow leaves towards +X. Two wings of dark wood and gold, a string of light."""
    m = Model("acc_bow", 52, outline=0.012)
    wood, pale = linear("4b2d1a"), linear("8a5a30")
    m.loft([(-0.1, 0.027, 0.03), (0.0, 0.031, 0.034), (0.1, 0.027, 0.03)], LEATHER, sides=8, axis="y")
    for y in (-0.105, 0.105):
        m.loft([(y - 0.014, 0.036, 0.038), (y + 0.014, 0.036, 0.038)], HOT, sides=8, axis="y", smooth=False)
    for way in (-1, 1):
        limb = [(0.0, 0.09 * way, 0), (0.075, 0.22 * way, 0), (0.075, 0.38 * way, 0), (-0.02, 0.55 * way, 0), (-0.125, 0.68 * way, 0), (-0.115, 0.79 * way, 0), (-0.05, 0.86 * way, 0)]
        m.tendril(*strand(limb, (0.03, 0.034, 0.032, 0.028, 0.024, 0.018, 0.0), 10), wood, sides=7)
        thread(m, [(x + 0.018, y, 0.022) for x, y, _ in limb[:-1]], (0.004, 0.008, 0.004), pale, None, 12)
        thread(m, [(x + 0.018, y, -0.022) for x, y, _ in limb[:-1]], (0.004, 0.008, 0.004), pale, None, 12)
        # Feathers of gold along the outer side: the bow looks like two wings.
        for k, (i, size) in enumerate(((1, 0.8), (2, 1.0), (3, 0.9), (4, 0.7))):
            x, y, _ = limb[i]
            m.tendril([(x, y - 0.03 * way, 0), (x + 0.06 * size, y + 0.02 * way, 0), (x + 0.075 * size, y + 0.12 * size * way, 0)], (0.018, 0.024 * size, 0.0), HOT if k % 2 else GOLD, sides=5, flat=0.45)
        m.tendril([(-0.12, 0.655 * way, 0), (-0.122, 0.7 * way, 0)], (0.031, 0.031), HOT, sides=8, smooth=False)
        m.ball((0.07, 0.3 * way, 0.032), (0.014, 0.024, 0.01), LIME, rows=5, sides=7, shell=False)
    m.tendril([(-0.128, -0.69, 0), (-0.13, 0, 0), (-0.128, 0.69, 0)], (0.006, 0.006, 0.006), LIME, sides=5, shell=False)
    # Two feathers tied under the lower end.
    for k, lean in enumerate((0.05, -0.05)):
        m.tendril([(-0.12, 0.7, 0), (-0.13 + lean, 0.78, 0.03), (-0.13 + lean * 1.7, 0.9, 0.05)], (0.006, 0.022, 0.0), LEAF if k else MOSS, sides=5, flat=0.35)
    m.build()


# --- Ren -------------------------------------------------------------------------------
def blossom(m, center, size, right, up, color, weights=None, heart=HOT, shell=True):
    """Five petals, notched, on the plane of `right` and `up`."""
    center, right, up = Vector(center), Vector(right).normalized(), Vector(up).normalized()
    out = right.cross(up)
    for k in range(5):
        a = math.tau * k / 5
        way, side = right * math.sin(a) + up * math.cos(a), right * math.cos(a) - up * math.sin(a)
        for turn in (-1, 1):
            path = [center, center + way * size * 0.5 + side * size * 0.13 * turn + out * size * 0.06, center + way * size * 0.98 + side * size * 0.16 * turn]
            m.tendril([tuple(p) for p in path], (size * 0.08, size * 0.25, size * 0.06), color, sides=5, flat=0.4, weights=weights, shell=shell and turn > 0, vary=0.02)
    m.ball(tuple(center + out * size * 0.1), (size * 0.16,) * 3, heart, rows=5, sides=7, weights=weights, shell=False)


def outfit_ren():
    m = Model("outfit_ren", 60, outline=0.014)
    trim = dict(sides=5, shell=False, vary=0)
    chest, hips = {"Chest": 1}, {"Hips": 1}
    # White socks, sandals of straw.
    boots(m, SILK, SILK_SHADE, 0.26, 0.86)
    for side, way in SIDES:
        x, foot = 0.12 * way, {side + "Foot": 1}
        m.loft([(-0.002, 0.088, 0.17, x, -0.06), (0.03, 0.09, 0.172, x, -0.06)], STRAW, sides=12, power=2.6, weights=foot, smooth=False)
        for q in (-1, 1):
            m.tendril([(x, -0.19, 0.095), (x + 0.045 * q, -0.12, 0.112), (x + 0.075 * q, -0.02, 0.09)], (0.012, 0.012, 0.012), ROSE, sides=5, weights=foot)
        # Hakama: one wide leg of pleated ink that turns to pink at the hem.
        dye = shades([(0, 0, 0.7), (0, 0, 0.12)], INK, INK, INK, linear("7a3b58"), PETAL)

        def leg_cloth(u, v, way=way):
            a, z = math.tau * u, 0.8 - 0.66 * v
            r = 0.105 + 0.075 * v ** 0.8 + (0.004 + 0.012 * v) * math.cos(a * 9)
            return ((0.085 + 0.045 * v) * way + math.sin(a) * r * (1.0 - 0.12 * (1 - v)), -math.cos(a) * r * 1.12, z + 0.012 * v * math.cos(a * 9))
        rings = 6
        m._skin([[leg_cloth(i / 36, j / rings) for i in range(36)] for j in range(rings, -1, -1)], dye, (0, 0, 0), (0, 0, 0), 0.0, True, weights=leg(side), soft=True)
        for q in (-0.24, -0.08, 0.08, 0.24):
            thread(m, [tuple(Vector(leg_cloth(q, v)) * 1.0 + Vector((0, -0.004, 0))) for v in (0.1, 0.5, 0.95)], (0.003, 0.005, 0.003), LACQUER_LIGHT, leg(side), 7, 4)
    m.loft([(0.7, 0.18, 0.15), (0.78, 0.185, 0.155), (0.86, 0.165, 0.142)], INK, sides=16, weights=trunk)
    # Kimono: white silk closed left over right, a wide edge of rose.
    robe = [(0.78, 0.175, 0.15), (0.88, 0.15, 0.13), (1.0, 0.168, 0.14), (1.12, 0.198, 0.153), (1.21, 0.165, 0.125), (1.26, 0.1, 0.09)]
    m.loft(robe, SILK, sides=18, weights=trunk)
    for way, out in ((-1, 0.006), (1, 0.016)):
        path = [(0.085 * way, 0.02, 1.285), (0.09 * way, -0.085, 1.255)] + [on_rings(robe, a * way, z, out) for a, z in ((0.32, 1.15), (0.02, 1.04), (-0.35, 0.93), (-0.55, 0.88))]
        m.tendril(*strand(path, (0.02, 0.026, 0.026, 0.026, 0.024), 12), ROSE if way > 0 else PETAL, sides=6, flat=0.55, weights=trunk)
    for a, z0, z1 in ((0.75, 1.08, 0.9), (1.2, 1.1, 0.92), (-0.8, 1.1, 0.9), (-1.25, 1.08, 0.92)):
        thread(m, [on_rings(robe, a, z0, 0.004), on_rings(robe, a * 0.94, (z0 + z1) / 2, 0.005), on_rings(robe, a * 0.8, z1, 0.005)], (0.0, 0.007, 0.0), SILK_SHADE, trunk, 6, 4)
    # A great blossom on the back, petals that fall from it.
    blossom(m, on_rings(robe, math.pi, 1.09, 0.012), 0.105, (1, 0, 0), (0, 0, 1), ROSE, trunk)
    for a, z, s in ((2.75, 0.95, 0.02), (3.4, 0.93, 0.017), (3.7, 1.02, 0.018), (0.75, 1.0, 0.018), (0.95, 0.93, 0.015)):
        m.ball(on_rings(robe, a, z, 0.005), (s, 0.006, s * 0.6), PETAL, rows=4, sides=7, turn=(0, a * 2, a), weights=trunk, shell=False)
    # Sash, then a rope as thick as a wrist, knotted in front, with its two tassels.
    m.loft([(0.79, 0.186, 0.16), (0.84, 0.178, 0.154), (0.89, 0.164, 0.142)], ROSE, sides=18, weights=trunk)
    for k in range(2):
        m.tendril([(math.sin(a) * (0.196 + 0.016 * math.cos(a * 8 + math.pi * k)), -math.cos(a) * (0.17 + 0.016 * math.cos(a * 8 + math.pi * k)), 0.84 + 0.017 * math.sin(a * 8 + math.pi * k))
                   for a in (math.tau * i / 36 for i in range(37))], [0.021] * 37, ROPE if k else STRAW_LIGHT, sides=6, weights=trunk)
    m.ball((-0.06, -0.195, 0.84), (0.044, 0.034, 0.038), ROPE, rows=6, sides=9, weights=hips)
    for x, long in ((-0.09, 0.2), (-0.035, 0.27)):
        swing = coat_tail("fr")
        end = 0.82 - long
        m.tendril([(x * 0.8 - 0.01, -0.2, 0.83), (x, -0.235, 0.82 - long * 0.5), (x * 1.1, -0.25, end)], (0.014, 0.014, 0.014), ROPE, sides=6, weights=swing)
        m.tendril([(x * 1.1, -0.25, end + 0.012), (x * 1.1, -0.252, end - 0.02), (x * 1.12, -0.255, end - 0.1)], (0.018, 0.026, 0.032), ROSE, sides=7, weights=swing)
        m.ball((x * 1.1, -0.25, end + 0.01), (0.024, 0.024, 0.018), HOT, rows=5, sides=7, weights=swing)
    # Sheath through the sash on the left: black lacquer, a cord of rose, gold at both ends.
    sheath = [(0.17, -0.27, 0.93), (0.215, -0.05, 0.86), (0.255, 0.24, 0.74), (0.29, 0.52, 0.6)]
    m.tendril(*strand(sheath, (0.031, 0.031, 0.03, 0.027), 10), LACQUER, sides=8, weights=hips)
    points, _ = strand(sheath, (1, 1), 20)
    for i, r in ((0, 0.038), (1, 0.036), (6, 0.036), (19, 0.034)):
        m.tendril([tuple(points[i]), tuple(points[i + 1])], (r, r), HOT if i != 6 else ROSE, sides=8, weights=hips, smooth=False)
    for i in (7, 8, 9):
        m.tendril([tuple(points[i]), tuple(points[i].lerp(points[i + 1], 0.6))], (0.036, 0.036), ROSE, sides=8, weights=hips, smooth=False)
    m.tendril([tuple(points[7]), (0.31, 0.06, 0.74), (0.33, 0.1, 0.6)], (0.01, 0.012, 0.01), ROSE, sides=5, weights=hips)
    m.tendril([(0.33, 0.1, 0.61), (0.335, 0.105, 0.5)], (0.014, 0.026), PETAL, sides=6, weights=hips)
    # Left arm: a great sleeve that hangs, dyed pink towards its mouth, petals printed on it.
    left = {"LeftLowerArm": 1}
    m.loft([(0.1, 0.09, 0.095), (0.2, 0.1, 0.105), (0.34, 0.092, 0.11, 0, -0.015), (0.46, 0.088, 0.13, 0, -0.045)], SILK, sides=14, axis="x", at=(0, 0, 1.2), weights=arm("Left"))
    m.loft([(0.42, 0.085, 0.12, 0, -0.035), (0.52, 0.09, 0.165, 0, -0.085), (0.6, 0.096, 0.205, 0, -0.125), (0.66, 0.1, 0.225, 0, -0.145)], shades([(0.42, 0, 1.2), (0.67, 0, 1.0)], SILK, SILK, PETAL, ROSE), sides=16,
           axis="x", power=2.5, at=(0, 0, 1.2), weights=left, soft=True)
    m.loft([(0.655, 0.103, 0.23, 0, -0.145), (0.675, 0.103, 0.23, 0, -0.145)], ROSE, sides=16, axis="x", power=2.5, at=(0, 0, 1.2), weights=left, smooth=False)
    m.loft([(0.67, 0.088, 0.21, 0, -0.145), (0.68, 0.088, 0.21, 0, -0.145)], linear("5a2338"), sides=16, axis="x", power=2.5, at=(0, 0, 1.2), weights=left, shell=False)
    for y in (-1, 1):
        blossom(m, (0.55, 0.098 * y, 1.1), 0.05, (y * -1, 0, 0), (0, 0, 1), ROSE, left, HOT, False)
    # Right arm out of the sleeve: black lacquer plates laced with rose, down to the glove.
    upper, lower = {"RightUpperArm": 1}, {"RightLowerArm": 1}
    m.loft(way_x([(0.1, 0.082, 0.085), (0.2, 0.086, 0.086), (0.34, 0.07, 0.07), (0.44, 0.06, 0.06), (0.54, 0.064, 0.064), (0.66, 0.05, 0.05)], -1), INK, sides=10, axis="x", at=(0, 0, 1.2), weights=arm("Right"))
    for k, (x, size) in enumerate(((0.19, 1.0), (0.255, 0.95), (0.32, 0.88))):
        def slab(u, v, x=x, size=size):
            a = -1.25 + 2.5 * u
            return (-(x - 0.02 + 0.1 * v), math.sin(a) * 0.135 * size, 1.2 + math.cos(a) * (0.128 - 0.012 * k + 0.012 * v) * size + 0.012)
        m.cloth(slab, 8, 2, (-0.004, 0, 0.016), LACQUER if k % 2 == 0 else LACQUER_LIGHT, weights=upper, smooth=False)
        thread(m, [tuple(Vector(slab(u, 0.93)) + Vector((0, 0, 0.02))) for u in (0.02, 0.25, 0.5, 0.75, 0.98)], (0.008, 0.008), HOT if k == 0 else ROSE, upper, 9, 4)
        for u in (0.2, 0.4, 0.6, 0.8):
            thread(m, [tuple(Vector(slab(u, v)) + Vector((0, 0, 0.019))) for v in (0.2, 0.8)], (0.006, 0.006), PETAL, upper, 2, 4)
    m.loft(way_x([(0.47, 0.072, 0.074), (0.56, 0.074, 0.076), (0.65, 0.057, 0.059)], -1), LACQUER, sides=9, axis="x", at=(0, 0, 1.2), weights=lower, smooth=False)
    for x, r in ((0.49, 0.079), (0.56, 0.08), (0.63, 0.066)):
        m.tendril([(-x, math.cos(a) * r, 1.2 + math.sin(a) * r) for a in (math.tau * i / 12 for i in range(13))], [0.007] * 13, ROSE, weights=lower, **trim)
    blossom(m, (-0.56, 0, 1.284), 0.04, (0, 1, 0), (-1, 0, 0), HOT, lower, ROSE, False)
    fist(m, "Right", -1, linear("e3e0e8"), 1.02, LACQUER)
    fist(m, "Left", 1, linear("f0c6a0"))
    # Scarf: a soft roll at the neck, one long tail and a short one, white that turns to rose, cut like petals.
    m.loft([(1.21, 0.14, 0.125), (1.26, 0.15, 0.142), (1.31, 0.13, 0.128, 0, 0.01)], SILK_SHADE, sides=14, weights=chest)
    for k, (z, a0, b0, r) in enumerate(((1.245, 0.148, 0.14, 0.03), (1.295, 0.136, 0.132, 0.026))):
        m.tendril([(math.sin(a) * a0, -math.cos(a) * b0 + 0.004, z - 0.025 * math.cos(a + 0.4 - k)) for a in (math.tau * i / 18 for i in range(19))], [r * (1 + 0.14 * math.sin(i * 1.9 + k)) for i in range(18)] + [r * (1 + 0.14 * math.sin(k))],
                  PETAL if k else SILK, sides=7, weights=chest)
    m.ball((0.02, 0.15, 1.28), (0.045, 0.04, 0.045), PETAL, rows=6, sides=9, weights=chest)
    for x, side, z, end, bone in ((0.05, 0.12, 0.86, 0.66, "l"), (-0.02, -0.1, 0.94, 0.42, "r")):
        fly = chain(["Chest"] + ["scarf_%s%d" % (bone, i) for i in (1, 2, 3)], (0.24, 0.42, 0.6), lambda at: at.y, 0.08)

        def place(u, v, x=x, side=side, z=z, end=end):
            wide = (0.06 + 0.13 * v) * (1.0 if v < 0.86 else max(0.0, 1 - ((v - 0.86) / 0.14) ** 2) ** 0.5 * 0.92 + 0.08)
            return (x + side * v + (u - 0.5) * wide, 0.155 + end * v - (0.03 * (1 - abs(u * 2 - 1)) if v > 0.95 else 0.0), 1.285 - (1.285 - z) * v ** 1.4 + 0.05 * math.sin(v * 7) + (u - 0.5) * 0.06)
        path = [(0, 0.155, 0), (0, 0.155 + end, 0)]
        m.cloth(place, 6, 10, (0, 0.01, 0.018), shades(path, SILK, SILK, PETAL, ROSE), weights=fly, soft=True)
    # Hair: raven black, tied low with a ribbon, loose locks around the face; one of them is white.
    neck, head = 1.32, {"Head": 1}
    m.loft([(0.08, 0.16, 0.1, 0, 0.1), (0.18, 0.21, 0.155, 0, 0.066), (0.28, 0.214, 0.19, 0, 0.018), (0.36, 0.175, 0.16, 0, 0.02), (0.41, 0.05, 0.05, 0, 0.02)], RAVEN, sides=14, at=(0, 0, neck), weights=head)
    for x0, x1, low, r, color in ((-0.02, -0.185, 0.13, 0.054, RAVEN), (-0.02, -0.13, 0.215, 0.05, RAVEN_LIGHT), (-0.02, -0.065, 0.205, 0.042, RAVEN), (0.0, 0.03, 0.235, 0.04, SILK), (0.0, 0.095, 0.225, 0.046, RAVEN),
                                  (0.0, 0.15, 0.19, 0.05, RAVEN_LIGHT), (0.02, 0.19, 0.12, 0.052, RAVEN)):
        path = [(x0 + (x1 - x0) * u, -0.202 * math.sqrt(max(0.0, 1 - ((x0 + (x1 - x0) * u) / 0.235) ** 2)) * (0.72 + 0.28 * min(1.0, u * 2.5)) - 0.012 * math.sin(math.pi * u), neck + 0.38 - (0.38 - low) * u ** 1.5) for u in (0.0, 0.35, 0.7, 1.0)]
        m.tendril(*strand(path, (r * 0.5, r, r * 0.8, 0.0)), color, sides=6, flat=0.6, weights=head)

    def falling(at):
        t = blend(neck + 0.12 - at.z, 0.0, 0.5) * 2.4
        return {"Head": max(0.0, 1 - t), "hair_1": max(0.0, 1 - abs(t - 1)), "hair_2": max(0.0, min(1.0, t - 1))}
    for x, r, low, color in ((0.0, 0.066, -0.6, RAVEN), (0.045, 0.045, -0.45, RAVEN_LIGHT), (-0.05, 0.045, -0.52, RAVEN)):
        path = [(x * 0.5, 0.16, neck + 0.18), (x * 0.7, 0.235, neck + 0.06), (x, 0.27, neck - 0.1), (x * 1.8, 0.29, neck - 0.32), (x * 2.2, 0.37, neck + low)]
        m.tendril(*strand(path, (r * 0.9, r * 0.8, r * 1.15, r * 0.9, 0.0), 10), color, sides=7, weights=falling)
    m.tendril([(0, 0.225, neck + 0.085), (0, 0.252, neck + 0.035)], (0.062, 0.062), ROSE, sides=9, weights=falling, smooth=False)
    for way in (-1, 1):
        m.tendril([(0, 0.27, neck + 0.06), (0.07 * way, 0.29, neck + 0.1), (0.1 * way, 0.29, neck + 0.05), (0.02 * way, 0.28, neck + 0.05)], (0.01, 0.024, 0.022, 0.008), ROSE, sides=5, flat=0.5, weights=falling)
        side = lambda at: {"Head": 1 - blend(neck + 0.18 - at.z, 0.0, 0.2), "hair_l" if at.x > 0 else "hair_r": blend(neck + 0.18 - at.z, 0.0, 0.2)}
        m.tendril(*strand([(0.19 * way, -0.06, neck + 0.25), (0.218 * way, -0.095, neck + 0.12), (0.205 * way, -0.115, neck - 0.02), (0.225 * way, -0.1, neck - 0.13)], (0.044, 0.036, 0.024, 0.0)), RAVEN, sides=6, weights=side)
    # An old cut across the nose.
    thread(m, [(0.06, -0.19, 1.452), (0.0, -0.206, 1.446), (-0.05, -0.194, 1.434)], (0.0, 0.0045, 0.0), linear("b8584f"), head, 6, 4)
    return m.build()


def straw_hat():
    """Tilted back so that the face stays free, also seen from above. A branch in bloom is stuck in its ribbon."""
    m = Model("acc_straw_hat", 61, outline=0.014)
    tilt = 0.3
    lean = lambda p: (p[0], p[1] * math.cos(tilt) - p[2] * math.sin(tilt) * -1 + 0.015, p[1] * -math.sin(tilt) + p[2] * math.cos(tilt) + 0.325)
    lean = lambda p: tuple(Vector((p[0], p[1] * math.cos(tilt) + p[2] * math.sin(tilt) + 0.02, -p[1] * math.sin(tilt) + p[2] * math.cos(tilt) + 0.33)))
    profile = ((0.0, 0.255), (0.05, 0.235), (0.12, 0.185), (0.21, 0.115), (0.31, 0.045), (0.4, -0.015))

    def shell(u, v, lift=0.0):
        step = v * (len(profile) - 1)
        i = min(int(step), len(profile) - 2)
        r, z = (profile[i][k] + (profile[i + 1][k] - profile[i][k]) * (step - i) for k in (0, 1))
        a = math.tau * u
        wave = 0.008 * v * math.sin(a * 3 + 1)
        return lean((math.sin(a) * r, -math.cos(a) * r, z + wave + lift))
    rows = 7
    weave = lambda at: STRAW if m.random.random() > 0.3 else STRAW_LIGHT
    top = [[shell(i / 24, j / rows) for i in range(24)] for j in range(rows, 0, -1)] + [[shell(i / 24, 0.02) for i in range(24)]]
    under = [[shell(i / 24, j / rows, -0.022) for i in range(24)] for j in (2, 7)]
    m._skin(under + top, weave, (0, 0, 0), (0, 0, 0), 0.0, False)
    # Rings of plaited straw and ribs from the point to the rim.
    for v, r, color in ((1.0, 0.015, STRAW_DARK), (0.82, 0.006, STRAW_DARK), (0.64, 0.006, STRAW_DARK), (0.28, 0.006, STRAW_DARK)):
        m.tendril([shell(i / 24, v, 0.004) for i in range(25)], [r] * 25, color, sides=5, shell=v == 1.0, vary=0)
    for i in range(12):
        thread(m, [shell(i / 12, v, 0.003) for v in (0.05, 0.35, 0.7, 0.99)], (0.003, 0.005, 0.005), STRAW_DARK, None, 4, 3)
    m.ball(shell(0, 0, 0.005), (0.026, 0.026, 0.026), ROSE, rows=5, sides=8)
    # Ribbon, its two ends behind; blossoms on the left side.
    m.tendril([shell(i / 24, 0.45, 0.012) for i in range(25)], [0.022] * 25, ROSE, sides=6, flat=0.8)
    for x, long in ((0.03, 0.26), (-0.035, 0.2)):
        a = Vector(shell(0.5, 0.45, 0.02))
        rim = Vector(shell(0.5, 1.0, 0.02))
        m.tendril([tuple(a), tuple(a.lerp(rim, 0.6) + Vector((x * 0.8, 0, 0.012))), tuple(rim + Vector((x * 1.4, 0.012, 0.0))), tuple(rim + Vector((x * 2.0, 0.05, -long * 0.55))), tuple(rim + Vector((x * 2.6, 0.04, -long)))],
                  (0.018, 0.022, 0.024, 0.026, 0.0), ROSE if x > 0 else PETAL, sides=5, flat=0.35)
    branch = [shell(0.13, 0.5, 0.02), shell(0.2, 0.62, 0.04), shell(0.27, 0.8, 0.055), shell(0.31, 1.02, 0.09)]
    m.tendril(*strand(branch, (0.012, 0.011, 0.008, 0.0), 8), linear("4a2f2a"), sides=5)
    for u, v, lift, size, color in ((0.155, 0.56, 0.035, 0.068, PETAL), (0.235, 0.72, 0.055, 0.058, SILK), (0.205, 0.5, 0.03, 0.046, ROSE), (0.29, 0.92, 0.08, 0.046, PETAL)):
        at = Vector(shell(u, v, lift))
        out = (at - Vector((0, 0.02, 0.33 - 0.12))).normalized()
        right = Vector((0, 0, 1)).cross(out).normalized()
        blossom(m, at, size, right, out.cross(right), color, None, HOT)
    # Cords under the jaw.
    for way in (-1, 1):
        m.tendril([(0.2 * way, 0.0, 0.29), (0.212 * way, -0.02, 0.14), (0.15 * way, -0.07, 0.02), (0.02 * way, -0.125, -0.03)], (0.008, 0.008, 0.008, 0.008), ROSE, sides=5)
    m.build()


def katana():
    """Long, thin, a slight curve. The edge keeps the light of the petals."""
    m = Model("acc_katana", 62, outline=0.011)
    m.tendril([(0, 0.17, 0), (0, 0.0, 0), (0, -0.1, 0)], (0.023, 0.025, 0.025), SILK, sides=8)
    # Crossed cords on the handle, showing the white under them.
    for turn in (0.0, math.pi):
        m.tendril([(math.cos(a * 1.0 + turn) * 0.027, 0.15 - 0.24 * i / 24, math.sin(a + turn) * 0.027) for i, a in ((i, math.tau * i / 6) for i in range(25))], [0.0075] * 25, ROSE, sides=5, shell=False)
    m.ball((0, 0.18, 0), (0.029, 0.022, 0.029), HOT, rows=5, sides=8)
    # Guard: a blossom of gold.
    m.plate([(math.sin(math.tau * i / 32) * (0.066 + 0.014 * math.cos(math.tau * i / 8)), math.cos(math.tau * i / 32) * (0.066 + 0.014 * math.cos(math.tau * i / 8))) for i in range(32)], 0.02, HOT, at=(0, -0.112, 0), bevel=0.004)
    m.loft([(-0.12, 0.022, 0.03), (-0.155, 0.02, 0.027)], GOLD_DARK, sides=8, axis="y", smooth=False)
    # The blade bends towards its back; the edge is on the other side.
    bend = lambda t: 0.075 * t * t
    steps = [i / 8 for i in range(9)]
    long, start = 0.86, 0.14
    spine = [(0.024 + bend(t), start + long * t) for t in steps]
    edge = [(-0.028 + bend(t) + (0.03 if t == 1 else 0), start + long * t - (0.07 if t == 1 else 0)) for t in steps]
    m.plate(spine + edge[::-1], 0.02, linear("dfe4f2"), turn=(QUARTER, 0, 0), bevel=0.0)
    glow = [(x - 0.007, z) for x, z in edge]
    m.plate(glow + [(x + 0.02, z) for x, z in edge[::-1]], 0.026, PETAL_GLOW, turn=(QUARTER, 0, 0), shell=False)
    # A ribbon tied to the pommel.
    m.tendril([(0, 0.19, 0), (0.03, 0.24, 0.01), (0.02, 0.31, 0.03), (0.06, 0.38, 0.03)], (0.006, 0.014, 0.018, 0.0), ROSE, sides=5, flat=0.4)
    m.build()


def accessories():
    for make in (falcon_hood, bow, straw_hat, katana):
        make()


def clothes():
    return (body("body_aela", 53, AELA_FACE, linear("cf9668"), covered=True), body("body_ren", 63, REN_FACE, linear("f0c6a0"), covered=True), outfit_aela(), outfit_ren())
