"""The four heroes: body, outfits and what they hold. Used by build_heroes.py.

T-pose, facing -Y, left hand towards +X. Held things point to -Y, which is up once the elbow bends.
One idea per silhouette: Pyra = flames, Warden = antlers and fur, Shade = long scarf, Kael = shield and wide shoulders.
"""
import math

from mathutils import Vector

from kit import Model, linear

QUARTER = math.pi / 2
SKIN, SKIN_WARM, CHEEK = linear("eab58e"), linear("e0a078"), linear("e79a78")
DARK, WHITE, CLOTH = linear("2a2226"), linear("fffaf0"), linear("574c45")
EMBER, DEEP, HOT = linear("e8572a"), linear("7a1f12"), linear("ffd27a")
FLAME, FLAME_TIP, CORE = linear("ff7a35", alpha=0.6), linear("ffc861", alpha=0.35), linear("ffe9b0", alpha=0.05)
GOLD, GOLD_DARK, STEEL, STEEL_LIGHT, STEEL_DARK = linear("d9a441"), linear("a87427"), linear("71808f"), linear("94a3b1"), linear("3d4752")
CREAM, SUN = linear("e9d9ae"), linear("fff1c9", alpha=0.35)
WOOD, LEATHER = linear("5a3a22"), linear("6e4527")
ICE, ICE_DEEP, ICE_DARK, FROST = linear("4fb3e8"), linear("1d4e7a"), linear("143856"), linear("dff1fa")
CRYSTAL, CRYSTAL_TIP = linear("8fdcff", alpha=0.4), linear("e2f8ff", alpha=0.2)
VIOLET, NIGHT, VEIL, BLADE = linear("7b4fd6"), linear("241a3a"), linear("3a2a62"), linear("cfc6e6")
GLINT, SCARF, SCARF_DARK = linear("ff3d6e", alpha=0.2), linear("c9254f"), linear("8d1838")


# --- how the parts follow the bones -------------------------------------------
def blend(value, low, high):
    return max(0.0, min(1.0, (value - low) / (high - low)))


def trunk(at):
    """Hips, spine, chest and neck, without a crease."""
    spine, chest, neck = blend(at.z, 0.8, 0.9), blend(at.z, 0.95, 1.06), blend(at.z, 1.23, 1.3)
    return {"Hips": 1 - spine, "Spine": spine * (1 - chest), "Chest": chest * (1 - neck), "Neck": neck}


def arm(side):
    def weights(at):
        x = abs(at.x)
        upper, lower, hand = blend(x, 0.14, 0.22), blend(x, 0.4, 0.48), blend(x, 0.65, 0.7)
        return {"Chest": 1 - upper, side + "UpperArm": upper * (1 - lower), side + "LowerArm": lower * (1 - hand), side + "Hand": hand}
    return weights


def leg(side):
    def weights(at):
        hips, lower, foot = blend(at.z, 0.62, 0.76), 1 - blend(at.z, 0.36, 0.45), 1 - blend(at.z, 0.07, 0.12)
        return {"Hips": hips, side + "UpperLeg": (1 - hips) * (1 - lower), side + "LowerLeg": lower * (1 - foot), side + "Foot": foot}
    return weights


def skirt(at):
    """Cloth follows the legs more and more towards the bottom."""
    low = blend(0.74 - at.z, 0.0, 0.5) * 0.8
    left = blend(at.x, -0.12, 0.12)
    return {"Hips": 1.0 - low, "LeftUpperLeg": low * left, "RightUpperLeg": low * (1.0 - left)}


def cape(at):
    high = blend(at.z, 0.5, 1.1)
    return {"Chest": high, "Hips": (1 - high)}


SIDES = (("Left", 1), ("Right", -1))


def way_x(rings, way):
    """Rings along the arm, mirrored for the right one."""
    return [(r[0] * way, *r[1:]) for r in rings]


# --- shared shapes -------------------------------------------------------------
def around(angle, radius, z, deep=1.0):
    """0 = front (-Y), quarter turn = left hand."""
    return (math.sin(angle) * radius, -math.cos(angle) * radius * deep, z)


def tail(m, angle, width, rings, color, tip=0.0, **more):
    """Panel of cloth hanging around the waist, pointed at the bottom. rings: (z, radius)."""
    def place(u, v):
        step = v * (len(rings) - 1)
        i = min(int(step), len(rings) - 2)
        z, r = (rings[i][k] + (rings[i + 1][k] - rings[i][k]) * (step - i) for k in (0, 1))
        wide = width * (1.0 - v ** 2.5 * (1.0 - tip))
        return around(angle + (u - 0.5) * wide, r, z, 0.9)
    out = around(angle, -0.02, 0)
    m.cloth(place, 4, 6, out, color, **{"weights": skirt, **more})


def boots(m, color, cuff, top=0.36, wide=1.0):
    for side, way in SIDES:
        x = 0.12 * way
        m.loft([(0.09, 0.075 * wide, 0.085 * wide, x, 0.005), (0.2, 0.072 * wide, 0.078 * wide, x, 0), (top - 0.05, 0.088 * wide, 0.092 * wide, x, 0),
                (top, 0.1 * wide, 0.102 * wide, x, 0)], color, sides=10, weights=leg(side))
        m.loft([(top - 0.045, 0.1 * wide, 0.103 * wide, x, 0), (top, 0.115 * wide, 0.118 * wide, x, 0), (top + 0.015, 0.108 * wide, 0.11 * wide, x, 0)],
               cuff, sides=10, weights={side + "LowerLeg": 1})
        m.loft([(0.0, 0.085 * wide, 0.17, x, -0.06), (0.05, 0.09 * wide, 0.175, x, -0.06), (0.1, 0.078 * wide, 0.12, x, -0.03), (0.14, 0.062 * wide, 0.07, x, 0)],
               color, sides=10, power=2.6, weights={side + "Foot": 1})
        m.loft([(0.0, 0.09 * wide, 0.178, x, -0.062), (0.028, 0.092 * wide, 0.18, x, -0.062)], DARK, sides=10, power=2.6, weights={side + "Foot": 1}, smooth=False)


def belt(m, z, a, b, color, buckle, height=0.05):
    m.loft([(z - height / 2, a, b), (z, a + 0.008, b + 0.008), (z + height / 2, a, b)], color, weights=trunk, smooth=False)
    m.box((0, -b - 0.006, z), (0.085, 0.035, height + 0.03), buckle, bevel=0.012, weights={"Hips": 0.5, "Spine": 0.5})


# --- body ------------------------------------------------------------------------
HEAD = ((1.275, 0.05, 0.055, -0.01), (1.315, 0.082, 0.095, -0.022), (1.36, 0.132, 0.145, -0.018), (1.42, 0.176, 0.177, -0.004), (1.48, 0.195, 0.188, 0.0), (1.54, 0.2, 0.19, 0.0),
        (1.6, 0.186, 0.18, 0.0), (1.67, 0.13, 0.125, 0.0), (1.7, 0.02, 0.02, 0.0))


def on_face(x, z, out=0.0):
    """The point of the face at this place, seen from the front."""
    for low, high in zip(HEAD, HEAD[1:]):
        if z <= high[0]:
            t = (z - low[0]) / (high[0] - low[0])
            a, b, shift = (low[k] + (high[k] - low[k]) * t for k in (1, 2, 3))
            return (x, shift - b * math.sqrt(max(0.0, 1 - (x / a) ** 2)) - out, z)
    return (x, 0, z)


def face(m):
    """Amber eyes under a long lash, thin brows of the color of the hair, small nose and lips. Everything follows the curve of the head."""
    plain = dict(weights={"Head": 1}, shell=False, vary=0)
    brow, iris, rim, sun = linear("7a2c18"), linear("e07a1c"), linear("6b2410"), linear("ffc04a")
    lip, lip_light, lash = linear("b04a3e"), linear("d4705c"), linear("2a1618")

    def line(points, radii, color, out=0.004, rows=8, sides=5):
        path, thick = strand([on_face(x, z, out) for x, z in points], radii, rows)
        m.tendril(path, thick, color, sides=sides, **plain)
    for way in (-1, 1):
        m.ball((0.197 * way, 0.012, 1.475), (0.026, 0.042, 0.056), SKIN_WARM, rows=6, sides=8, weights={"Head": 1}, smooth=True, vary=0)
        disc = lambda x, z, out, size, color, sides=12: m.ball(on_face(x * way, z, out), size, color, rows=6, sides=sides, turn=(0, 0, math.asin(x / 0.2) * way), smooth=True, **plain)
        disc(0.083, 1.482, -0.006, (0.045, 0.014, 0.043), WHITE)
        disc(0.08, 1.482, 0.004, (0.0325, 0.008, 0.041), rim)
        disc(0.08, 1.478, 0.0075, (0.027, 0.007, 0.034), iris)
        disc(0.08, 1.464, 0.0105, (0.0185, 0.005, 0.0155), sun)
        disc(0.08, 1.484, 0.0125, (0.0135, 0.0045, 0.019), lash)
        disc(0.07, 1.5, 0.0165, (0.0095, 0.003, 0.0115), WHITE, 8)
        disc(0.091, 1.467, 0.0155, (0.005, 0.003, 0.006), WHITE, 7)
        # Upper lid with its wing, two lashes, the fold above, a thin line below.
        line([(0.034 * way, 1.488), (0.053 * way, 1.519), (0.085 * way, 1.53), (0.115 * way, 1.517), (0.143 * way, 1.522)], (0.003, 0.0075, 0.009, 0.0085, 0.0), lash, 0.009, 10)
        line([(0.118 * way, 1.509), (0.134 * way, 1.505), (0.147 * way, 1.507)], (0.006, 0.004, 0.0), lash, 0.007, 4)
        line([(0.05 * way, 1.539), (0.085 * way, 1.548), (0.122 * way, 1.536)], (0.0, 0.0032, 0.0), SKIN_WARM, 0.001, 6)
        line([(0.06 * way, 1.443), (0.085 * way, 1.438), (0.116 * way, 1.452)], (0.0, 0.003, 0.002), rim, 0.004, 6)
        line([(0.032 * way, 1.556), (0.062 * way, 1.569), (0.1 * way, 1.574), (0.145 * way, 1.556)], (0.006, 0.0088, 0.0075, 0.0), brow, 0.004, 9)
        # A hint of red on the cheeks.
        disc(0.112, 1.42, -0.004, (0.026, 0.0075, 0.013), linear("eaa582"), 12)
    # Nose: only its tip and the shadow under it.
    m.ball(on_face(0, 1.437, 0.002), (0.0125, 0.0125, 0.011), linear("eeb98f"), rows=6, sides=9, smooth=True, **plain)
    line([(-0.01, 1.426), (0.0, 1.4225), (0.01, 1.426)], (0.0, 0.0034, 0.0), linear("c88058"), 0.007, 5)
    # Lips: a slight smile, one corner higher.
    line([(-0.034, 1.387), (-0.012, 1.3865), (0.0, 1.384), (0.014, 1.387), (0.039, 1.394)], (0.0, 0.0055, 0.0045, 0.0058, 0.0), lip, 0.003, 10)
    line([(-0.02, 1.3775), (0.002, 1.3735), (0.024, 1.379)], (0.0, 0.0065, 0.0), lip_light, 0.002, 6)


def body():
    m = Model("body_a", 1, outline=0.013)
    m.loft([(z, a, b, 0, shift) for z, a, b, shift in HEAD], SKIN, sides=20, weights={"Head": 1}, vary=0.0)
    face(m)
    m.loft([(1.2, 0.075, 0.07), (1.3, 0.062, 0.06)], SKIN_WARM, sides=10, weights=trunk)
    m.loft([(0.68, 0.14, 0.12), (0.78, 0.165, 0.135), (0.9, 0.14, 0.115), (1.02, 0.165, 0.13), (1.15, 0.185, 0.135), (1.24, 0.13, 0.1), (1.26, 0.07, 0.06)],
           CLOTH, weights=trunk)
    for side, way in SIDES:
        m.loft(way_x([(0.12, 0.07, 0.07), (0.2, 0.078, 0.078), (0.32, 0.066, 0.064), (0.43, 0.055, 0.055), (0.52, 0.06, 0.058), (0.66, 0.044, 0.044)], way),
               SKIN, sides=10, axis="x", at=(0, 0, 1.2), weights=arm(side), vary=0)
        hand(m, side, way, SKIN)
        m.loft([(0.1, 0.055, 0.06, 0.12 * way, 0), (0.26, 0.068, 0.072, 0.12 * way, 0.01), (0.4, 0.062, 0.066, 0.12 * way, 0), (0.56, 0.088, 0.092, 0.115 * way, 0),
                (0.74, 0.095, 0.11, 0.095 * way, 0)], CLOTH, sides=10, weights=leg(side))
    return m.build()


def hand(m, side, way, color, size=1.0):
    """Closed around a handle that goes along Y."""
    s = size
    m.loft(way_x([(0.66, 0.045 * s, 0.04 * s), (0.7, 0.062 * s, 0.055 * s), (0.77, 0.07 * s, 0.06 * s), (0.82, 0.055 * s, 0.045 * s)], way), color, sides=9, axis="x",
           power=2.6, at=(0, 0, 1.2), weights={side + "Hand": 1}, vary=0)
    m.tendril([(0.69 * way, -0.04 * s, 1.17), (0.73 * way, -0.085 * s, 1.15), (0.78 * way, -0.085 * s, 1.16)], (0.02 * s, 0.026 * s, 0.018 * s), color, sides=6,
              weights={side + "Hand": 1}, vary=0)


# --- Pyra --------------------------------------------------------------------------
def strand(path, radii, rows=7):
    """More points on the same line: smoother, and colors that change more gently."""
    points = [Vector(p) for p in path]
    last = len(points) - 1
    out, thick = [], []
    for k in range(rows + 1):
        t = k / rows * last
        i = min(int(t), last - 1)
        f = t - i
        p0, p1, p2, p3 = points[max(i - 1, 0)], points[i], points[i + 1], points[min(i + 2, last)]
        out.append(0.5 * (2 * p1 + (p2 - p0) * f + (2 * p0 - 5 * p1 + 4 * p2 - p3) * f ** 2 + (3 * p1 - p0 - 3 * p2 + p3) * f ** 3))
        r = k / rows * (len(radii) - 1)
        j = min(int(r), len(radii) - 2)
        thick.append(radii[j] + (radii[j + 1] - radii[j]) * (r - j))
    return out, thick


def shades(path, *colors):
    """From the first color at the root to the last one at the tip."""
    start, end = Vector(path[0]), Vector(path[-1])
    way = end - start

    def color(at):
        t = max(0.0, min(0.999, (at - start).dot(way) / way.length_squared)) * (len(colors) - 1)
        i = int(t)
        return tuple(a + (b - a) * (t - i) for a, b in zip(colors[i], colors[i + 1]))
    return color


def coat_tail(side):
    """The flames of the coat follow the legs, and swing on their own bones at the end."""
    def weights(at):
        result = skirt(at)
        free = blend(0.7 - at.z, 0.0, 0.45) * 0.65
        low = blend(0.5 - at.z, 0.0, 0.2)
        result = {bone: share * (1 - free) for bone, share in result.items()}
        result["cloth_%s_1" % side] = free * (1 - low)
        result["cloth_%s_2" % side] = free * low
        return result
    return weights


def outfit_pyra():
    """Short coat that ends in flames, high collar, wide sleeves. Gold thread and buckles lie on the cloth, without outline."""
    m = Model("outfit_pyra", 2, outline=0.015)
    blaze = linear("c9421f")
    thread = dict(sides=5, shell=False, vary=0)
    boots(m, DEEP, HOT, 0.38)
    for side, way in SIDES:
        x = 0.12 * way
        shin, foot = {side + "LowerLeg": 1}, {side + "Foot": 1}
        # Straps with their buckle, a flame on the cuff, a gold tip.
        for z, r in ((0.17, 0.081), (0.245, 0.084)):
            m.loft([(z - 0.014, r, r + 0.006, x, 0), (z + 0.014, r, r + 0.006, x, 0)], LEATHER, sides=12, weights=shin, smooth=False, shell=False)
            m.box((x, -r - 0.008, z), (0.042, 0.016, 0.038), HOT, bevel=0.006, weights=shin, shell=False)
        for dx, high in ((-0.035, 0.05), (0.0, 0.085), (0.035, 0.05)):
            m.tendril([(x + dx, -0.112, 0.36), (x + dx * 1.1, -0.122, 0.36 + high * 0.5), (x + dx * 0.7, -0.112, 0.36 + high)], (0.02, 0.018, 0.0), HOT, sides=6, flat=0.6, weights=shin)
        m.loft([(0.035, 0.07, 0.06, x, -0.175), (0.085, 0.052, 0.045, x, -0.15)], HOT, sides=10, weights=foot, shell=False)
    m.loft([(0.8, 0.172, 0.15), (0.88, 0.14, 0.125), (1.0, 0.16, 0.14), (1.12, 0.192, 0.16), (1.22, 0.16, 0.125), (1.27, 0.09, 0.085)], EMBER, weights=trunk)
    # Front of the coat: dark facing with a gold edge on each side.
    m.cloth(lambda u, v: ((u - 0.5) * (0.17 - 0.1 * v), -0.163 + abs(v - 0.35) * 0.03, 1.21 - v * 0.34), 2, 5, (0, 0.03, 0), DEEP, weights=trunk)
    for way in (-1, 1):
        m.tendril([(0.085 * way, -0.15, 1.215), (0.066 * way, -0.168, 1.08), (0.04 * way, -0.152, 0.87)], (0.012, 0.013, 0.01), HOT, sides=5, weights=trunk)
        # Seam of the bust and two curls of gold thread.
        m.tendril(*strand([(0.15 * way, -0.088, 1.19), (0.135 * way, -0.125, 1.08), (0.105 * way, -0.124, 0.96), (0.095 * way, -0.12, 0.87)], (0.006, 0.006)), blaze, weights=trunk, **thread)
        for z, size in ((1.09, 1.0), (0.985, 0.8)):
            curl = [(0.082 * way, -0.158 + (1.09 - z) * 0.12, z - 0.02), ((0.082 + 0.03 * size) * way, -0.152 + (1.09 - z) * 0.17, z + 0.012 * size),
                    ((0.082 + 0.046 * size) * way, -0.14 + (1.09 - z) * 0.17, z - 0.008 * size), ((0.082 + 0.03 * size) * way, -0.15 + (1.09 - z) * 0.17, z - 0.016 * size)]
            m.tendril(*strand(curl, (0.004, 0.007, 0.006, 0.003), 8), HOT, weights=trunk, **thread)
    # The stone of the chest in its flame of gold, clasps under it.
    m.ball((0, -0.17, 1.13), (0.035, 0.022, 0.045), CORE, rows=5, sides=8, weights={"Chest": 1})
    for way in (-1, 1):
        m.tendril(*strand([(0.0, -0.18, 1.072), (0.045 * way, -0.182, 1.1), (0.046 * way, -0.18, 1.15), (0.014 * way, -0.172, 1.205)], (0.008, 0.014, 0.012, 0.0)), HOT, weights=trunk, **thread)
    for z in (1.035, 0.985, 0.935):
        m.tendril([(-0.045, -0.166, z), (0, -0.176, z - 0.006), (0.045, -0.166, z)], (0.006, 0.01, 0.006), HOT, weights=trunk, **thread)
    belt(m, 0.85, 0.165, 0.145, LEATHER, HOT)
    # Buckle: a small sun. A second belt hangs on one side.
    m.ball((0, -0.178, 0.85), (0.024, 0.014, 0.024), CORE, rows=6, sides=10, weights={"Hips": 0.5, "Spine": 0.5}, shell=False, smooth=True)
    for i in range(8):
        a = math.tau * i / 8
        m.tendril([(math.sin(a) * 0.03, -0.172, 0.85 + math.cos(a) * 0.03), (math.sin(a) * 0.066, -0.168, 0.85 + math.cos(a) * 0.066)], (0.013, 0.0), HOT, weights={"Hips": 0.5, "Spine": 0.5}, **thread)
    m.tendril(*strand([around(a, 0.182 + 0.01 * abs(math.sin(a)), 0.805 - 0.035 * math.sin(a), 0.88) for a in [math.tau * i / 12 for i in range(13)]], (0.013, 0.013), 24), LEATHER, sides=6, flat=1.6, weights={"Hips": 1})
    for i in range(9):
        a = -1.5 + i * 0.36
        m.ball(around(a, 0.199, 0.806 - 0.035 * math.sin(a), 0.89), (0.007, 0.007, 0.007), HOT, rows=4, sides=6, weights={"Hips": 1}, shell=False, vary=0)
    # Pouch on the other hip.
    m.box((-0.165, -0.085, 0.755), (0.075, 0.06, 0.085), LEATHER, bevel=0.018, turn=(0, 0, -0.9), weights={"Hips": 1})
    m.box((-0.17, -0.09, 0.783), (0.083, 0.068, 0.035), linear("8a5a35"), bevel=0.012, turn=(0, 0, -0.9), weights={"Hips": 1}, shell=False)
    m.ball((-0.197, -0.112, 0.768), (0.01, 0.01, 0.01), HOT, rows=4, sides=6, weights={"Hips": 1}, shell=False)
    for x in (0.11, 0.15):
        m.loft([(0.72, 0.02, 0.02, x, -0.135), (0.78, 0.02, 0.02, x, -0.135)], FLAME_TIP, sides=7, weights={"Hips": 1})
        m.loft([(0.78, 0.024, 0.024, x, -0.135), (0.81, 0.018, 0.018, x, -0.135)], LEATHER, sides=7, weights={"Hips": 1})
    m.loft([(0.42, 0.235, 0.215), (0.6, 0.222, 0.2), (0.74, 0.19, 0.168), (0.85, 0.155, 0.135)], DEEP, sides=16, weights=skirt, shade=0.2)
    fire = lambda at: HOT if at.z < 0.36 else EMBER if at.z < 0.62 else blaze
    for angle, long in ((0.62, 0.36), (1.25, 0.28), (1.9, 0.22), (2.55, 0.16), (math.pi, 0.12)):
        for side in ((1, -1) if angle < 3 else (1,)):
            at = angle * side
            rings = ((0.84, 0.172), (0.66, 0.24), (0.48, 0.285), (long, 0.36))
            swing = coat_tail(("f" if angle < 1.6 else "b") + ("l" if side > 0 else "r"))
            tail(m, at, 0.74, rings, fire, weights=swing)

            def spot(u, v, out=0.012):
                step = v * 3
                i = min(int(step), 2)
                z, r = (rings[i][k] + (rings[i + 1][k] - rings[i][k]) * (step - i) for k in (0, 1))
                return around(at + (u - 0.5) * 0.74 * (1.0 - v ** 2.5), r + out, z, 0.9)
            # Gold braid along both edges, a fold in the middle, a flame sewn above the hem.
            for edge in (0.0, 1.0):
                m.tendril([spot(edge + (0.07 if edge == 0 else -0.07), v) for v in [i / 9 * 0.97 for i in range(10)]], (0.008, 0.009, 0.009, 0.009, 0.009, 0.009, 0.009, 0.008, 0.007, 0.002), HOT,
                          weights=swing, **thread)
            m.tendril([spot(0.5, v, 0.006) for v in (0.06, 0.2, 0.34, 0.46)], (0.004, 0.008, 0.007, 0.0), DEEP, weights=swing, **thread)
            for shift, high in ((-0.17, 0.13), (0.0, 0.22), (0.17, 0.13)):
                m.tendril([spot(0.5 + shift, 0.74), spot(0.5 + shift * 1.5, 0.74 - high * 0.45), spot(0.5 + shift * 0.8, 0.74 - high)], (0.006, 0.013, 0.0), FLAME_TIP, weights=swing, **thread)
    m.loft([(1.2, 0.15, 0.125), (1.27, 0.125, 0.115, 0, 0.01), (1.36, 0.175, 0.165, 0, 0.03), (1.375, 0.168, 0.158, 0, 0.03), (1.28, 0.1, 0.09, 0, 0.01)], DEEP, weights={"Chest": 1})
    # Collar: gold rim, stitches.
    rim = [(math.sin(a) * 0.176, 0.03 - math.cos(a) * 0.166, 1.368) for a in [math.tau * i / 20 for i in range(21)]]
    m.tendril(rim, [0.009] * 21, HOT, weights={"Chest": 1}, **thread)
    for i in range(14):
        a = math.tau * (i + 0.5) / 14
        m.tendril([(math.sin(a) * 0.137, 0.013 - math.cos(a) * 0.127, 1.288), (math.sin(a) * 0.162, 0.023 - math.cos(a) * 0.152, 1.335)], (0.006, 0.003), EMBER, weights={"Chest": 1}, **thread)
    for side, way in SIDES:
        m.loft(way_x([(0.13, 0.085, 0.085), (0.2, 0.108, 0.108), (0.3, 0.09, 0.09), (0.42, 0.078, 0.078), (0.52, 0.095, 0.1), (0.62, 0.13, 0.145), (0.64, 0.12, 0.135)], way),
               lambda at: EMBER if abs(at.x) < 0.42 else DEEP, axis="x", at=(0, 0, 1.2), weights=arm(side))
        m.loft(way_x([(0.6, 0.128, 0.142), (0.635, 0.142, 0.158), (0.65, 0.132, 0.146)], way), HOT, axis="x", at=(0, 0, 1.2), weights={side + "LowerArm": 1})
        # Where the two cloths meet: a braid. On the cuff, tongues of fire. Folds at the elbow.
        turn = [math.tau * i / 12 for i in range(13)]
        m.tendril([(0.42 * way, math.cos(a) * 0.082, 1.2 + math.sin(a) * 0.082) for a in turn], [0.009] * 13, HOT, weights=arm(side), **thread)
        for i in range(9):
            a = math.tau * i / 9
            point = lambda x, r, a=a: (x * way, math.cos(a) * r * 1.08, 1.2 + math.sin(a) * r)
            m.tendril([point(0.6, 0.129), point(0.565, 0.12), point(0.515, 0.098)], (0.016, 0.013, 0.0), EMBER, weights={side + "LowerArm": 1}, **thread)
        for x, r, a in ((0.34, 0.088, 0.6), (0.37, 0.085, -0.5), (0.3, 0.093, 1.6), (0.35, 0.087, 2.6)):
            m.tendril([(x * way, math.cos(a + d) * r, 1.2 + math.sin(a + d) * r) for d in (-0.5, 0, 0.5)], (0.0, 0.007, 0.0), blaze, weights=arm(side), **thread)
        for i, (x, size) in enumerate(((0.17, 1.0), (0.24, 0.85), (0.3, 0.65))):
            path = [(x * way, 0.0, 1.27), ((x + 0.03) * way, 0.0, 1.27 + 0.07 * size), ((x + 0.1) * way, 0.01, 1.27 + 0.13 * size)]
            m.tendril(path, (0.055 * size, 0.04 * size, 0.0), HOT if i == 0 else EMBER, flat=0.6, weights={side + "UpperArm": 1})
            for lean in (-1, 1):
                m.tendril([(x * way, 0.05 * lean * size, 1.26), ((x + 0.03) * way, 0.085 * lean * size, 1.26 + 0.04 * size), ((x + 0.085) * way, 0.1 * lean * size, 1.26 + 0.075 * size)],
                          (0.036 * size, 0.028 * size, 0.0), EMBER if i == 0 else blaze, flat=0.6, weights={side + "UpperArm": 1})
    hair_flame(m)
    return m.build()


def hair_flame(m):
    """The same flames as ever, each made of several locks. It bends: the bones hair_… carry the ends."""
    neck = 1.32
    root = linear("c9421f")

    def lock(path, radii, colors, weights, rows=7, **more):
        path = [(x, y, z + neck) for x, y, z in path]
        points, thick = strand(path, radii, rows)
        m.tendril(points, thick, shades(path, *colors), weights=weights, **{"sides": 8, "vary": 0.0, "soft": True, **more})

    m.loft([(0.17, 0.2, 0.12, 0, 0.095), (0.25, 0.218, 0.17, 0, 0.05), (0.32, 0.212, 0.19, 0, 0.018), (0.38, 0.165, 0.15, 0, 0.02), (0.42, 0.05, 0.05, 0, 0.02)], EMBER, sides=14,
           at=(0, 0, neck), weights={"Head": 1})

    def rising(at):
        free = blend(at.z + at.y * 0.5, neck + 0.35, neck + 0.95) * 0.8
        return {"Head": 1 - free, "hair_up": free}

    def falling(at):
        t = blend(neck + 0.12 - at.z, 0.0, 0.48) * 2.4
        return {"Head": max(0.0, 1 - t), "hair_1": max(0.0, 1 - abs(t - 1)), "hair_2": max(0.0, min(1.0, t - 1))}
    hot = (EMBER, EMBER, FLAME, FLAME_TIP)

    def flame(start, tip, r, twist, split=0):
        """One tongue of fire: an S that thins to its point, a bright heart on its front, and a smaller tongue that leaves it on one side."""
        def along(t, side=0.0, front=0.0):
            wave = math.sin(t * 5.2) * twist * (0.5 + 0.5 * t)
            return (start[0] + (tip[0] - start[0]) * t ** 0.75 + wave + side, start[1] + (tip[1] - start[1]) * t ** 1.3 - 0.035 * math.sin(math.pi * min(1.0, t * 1.2)) - front,
                    start[2] + (tip[2] - start[2]) * t ** 1.2)
        steps = (0, 0.2, 0.4, 0.6, 0.8, 1.0)
        lock([along(t) for t in steps], (r * 0.8, r, r * 0.86, r * 0.56, r * 0.25, 0.0), hot, rising, 9, sides=7)
        lock([along(t, 0, r * f) for t, f in ((0.14, 0.88), (0.3, 0.95), (0.5, 0.78), (0.7, 0.45), (0.86, 0.2))], (0.0, r * 0.3, r * 0.34, r * 0.2, 0.0), (EMBER, FLAME, FLAME_TIP, CORE), rising, 6,
             sides=5, shell=False)
        if split:
            lock([along(0.22, split * r * 0.45), along(0.38, split * r * 1.0), along(0.54, split * r * 1.35), along(0.7, split * r * 1.1)], (r * 0.5, r * 0.52, r * 0.34, 0.0),
                 (root, EMBER, FLAME, FLAME_TIP), rising, 6, sides=6)
    # Three rows, from the forehead to the back: each lies further back than the one before.
    flame((0.02, -0.125, 0.345), (0.05, 0.05, 0.63), 0.05, 0.034, 1)
    flame((0.0, 0.04, 0.35), (-0.03, 0.2, 0.75), 0.07, -0.04, -1)
    flame((0.0, 0.17, 0.24), (0.0, 0.45, 0.42), 0.085, 0.03)
    for way in (-1, 1):
        more = 0.025 if way > 0 else 0.0
        flame((0.095 * way, -0.115, 0.325), (0.17 * way, 0.05, 0.53 + more), 0.05, 0.03 * way, way)
        flame((0.165 * way, -0.055, 0.265), (0.32 * way, 0.09, 0.47 - more), 0.052, 0.02 * way, way)
        flame((0.085 * way, 0.04, 0.33), (0.15 * way, 0.2, 0.69 - more), 0.066, -0.036 * way, way)
        flame((0.07 * way, 0.12, 0.31), (0.13 * way, 0.37, 0.56 + more), 0.08, 0.034 * way)
        flame((0.14 * way, 0.12, 0.22), (0.27 * way, 0.35, 0.39), 0.076, 0.026 * way)
    # Long mane down the back, burning at the ends.
    for k, (x, side, low) in enumerate(((0.0, 0.0, -0.36), (0.1, 0.08, -0.26), (-0.1, -0.1, -0.3), (0.15, 0.17, -0.1), (-0.15, -0.18, -0.12))):
        path = [(x, 0.15, 0.2), (x * 1.2, 0.22, 0.06), (x * 1.2 + side * 0.4, 0.25, low * 0.5), (x + side, 0.33, low * 0.95), (x + side * 1.4, 0.46, low)]
        lock(path, (0.085, 0.1, 0.092, 0.072, 0.04, 0.0), hot, falling, 9, sides=7)
        for way, short in ((-1, 0.86), (1, 0.7)):
            thin = [(px + way * 0.055, py + 0.045, pz * (short if pz < 0 else 1) + 0.01 * way) for px, py, pz in path]
            thin[-1] = (path[-1][0] + way * 0.1, path[-1][1] - 0.02, path[-1][2] * short + 0.03)
            lock(thin, (0.03, 0.05, 0.048, 0.036, 0.018, 0.0), (root, EMBER, FLAME, FLAME_TIP) if way < 0 else hot, falling, 7, sides=6)
    # Fringe: it leaves from a parting on one side, under the crown, and sweeps to both temples.
    for x0, x1, low, r, colors in ((0.035, -0.17, 0.19, 0.056, hot), (0.03, -0.125, 0.238, 0.052, (EMBER, EMBER, FLAME)), (0.03, -0.07, 0.272, 0.048, hot), (0.035, -0.015, 0.288, 0.04, (root, EMBER, FLAME)),
                                   (0.05, 0.045, 0.292, 0.036, (EMBER, EMBER, FLAME)), (0.055, 0.105, 0.265, 0.048, hot), (0.06, 0.17, 0.2, 0.054, (EMBER, EMBER, FLAME))):
        wide = lambda x, z: math.sqrt(max(0.0, 1 - (x / 0.235) ** 2))
        path = [(x0 + (x1 - x0) * u, -0.2 * wide(x0 + (x1 - x0) * u, 0) * (0.72 + 0.28 * min(1.0, u * 2.5)) - 0.016 * math.sin(math.pi * u), 0.385 - (0.385 - low) * u ** 1.6) for u in (0.0, 0.3, 0.6, 0.85, 1.0)]
        lock(path, (r * 0.5, r * 0.95, r, r * 0.6, 0.0), colors, {"Head": 1}, 8, sides=6, flat=0.6)
    for way in (-1, 1):
        hang = lambda at: {"Head": 1 - blend(neck + 0.2 - at.z, 0.0, 0.2), "hair_l" if at.x > 0 else "hair_r": blend(neck + 0.2 - at.z, 0.0, 0.2)}
        lock([(0.17 * way, -0.07, 0.31), (0.215 * way, -0.1, 0.2), (0.2 * way, -0.13, -0.02)], (0.06, 0.045, 0.0), (EMBER, EMBER, FLAME_TIP), hang, 7, sides=7)
        lock([(0.185 * way, -0.03, 0.3), (0.24 * way, -0.05, 0.17), (0.235 * way, -0.07, 0.04), (0.27 * way, -0.08, -0.05)], (0.045, 0.04, 0.026, 0.0), (root, EMBER, FLAME, FLAME_TIP), hang, 7, sides=6)


def staff():
    m = Model("acc_staff", 5, outline=0.013)
    m.tendril([(0, 0.6, 0), (0.012, 0.3, 0.01), (-0.01, 0.0, 0), (0.012, -0.35, -0.008), (0, -0.72, 0)], (0.022, 0.027, 0.026, 0.028, 0.034), WOOD, sides=7)
    for y in (0.07, -0.07, -0.68):
        m.loft([(y - 0.02, 0.036, 0.036), (y + 0.02, 0.036, 0.036)], HOT, sides=8, axis="y", smooth=False)
    # Two horns of gold around the fire.
    for way in (-1, 1):
        m.tendril([(0.01 * way, -0.7, 0), (0.12 * way, -0.76, 0), (0.17 * way, -0.89, 0), (0.12 * way, -1.02, 0), (0.05 * way, -1.08, 0)], (0.03, 0.034, 0.03, 0.02, 0.0), HOT, sides=7)
    m.ball((0, -0.9, 0), (0.085, 0.085, 0.085), CORE, rows=8, sides=12, smooth=True)
    for x, size in ((0.0, 1.0), (0.05, 0.6), (-0.05, 0.65)):
        m.tendril([(x, -0.95, 0), (x * 1.4, -1.03, 0.01), (x * 0.6, -0.98 - 0.22 * size, 0)], (0.05 * size, 0.04 * size, 0.0), FLAME_TIP, sides=6)
    m.build()


# --- Warden --------------------------------------------------------------------------
def fur(m, at, way, long, wide, color, weights):
    """One tuft. `way`: where it points."""
    tip = [at[i] + way[i] * long for i in range(3)]
    mid = (at[0] + way[0] * long * 0.5, at[1] + way[1] * long * 0.5, at[2] + way[2] * long * 0.3)
    m.tendril([at, mid, tip], (wide * 0.8, wide, 0.0), color, sides=6, smooth=False, weights=weights)


def outfit_warden():
    """Heavy coat under a mantle of white fur: the broadest shoulders with Kael, but round and soft."""
    m = Model("outfit_warden", 9, outline=0.016)
    boots(m, ICE_DARK, FROST, 0.3, 1.2)
    m.loft([(0.26, 0.335, 0.3), (0.45, 0.31, 0.275), (0.64, 0.265, 0.235), (0.86, 0.215, 0.185)], ICE_DEEP, sides=18, weights=skirt, shade=0.25)
    for i in range(16):
        a = math.tau * (i + 0.5) / 16
        fur(m, around(a, 0.325, 0.3, 0.9), around(a, 0.35, -0.9, 0.9), 0.13, 0.07, FROST, skirt)
    m.cloth(lambda u, v: ((u - 0.5) * (0.2 + 0.05 * v), -0.2 - 0.105 * v ** 0.8, 0.86 - v * 0.54), 2, 5, (0, 0.03, 0), ICE, weights=skirt)
    m.plate([(0, 0.11), (0.05, 0.0), (0, -0.11), (-0.05, 0.0)], 0.02, CRYSTAL_TIP, at=(0, -0.292, 0.56), turn=(0.22, 0, 0), weights=skirt)
    m.loft([(0.84, 0.22, 0.19), (0.94, 0.215, 0.185), (1.08, 0.25, 0.205), (1.2, 0.235, 0.18), (1.28, 0.12, 0.11)], ICE, sides=16, weights=trunk)
    belt(m, 0.88, 0.225, 0.198, LEATHER, CRYSTAL, 0.065)
    m.loft([(1.12, 0.31, 0.235, 0, 0.01), (1.2, 0.3, 0.23, 0, 0.01), (1.3, 0.2, 0.175, 0, 0.015), (1.36, 0.16, 0.15, 0, 0.03)], FROST, sides=16, weights={"Chest": 1})
    for row, (count, radius, z, long) in enumerate(((15, 0.285, 1.15, 0.17), (13, 0.24, 1.24, 0.15))):
        for i in range(count):
            a = math.tau * (i + row * 0.5) / count
            fur(m, around(a, radius, z, 0.78), around(a, 0.75, -0.6, 0.9), long, 0.075, FROST if (i + row) % 3 else linear("bcd9ea"), {"Chest": 1})
    m.cloth(lambda u, v: ((u - 0.5) * (0.46 + 0.16 * v), 0.2 + 0.16 * v + 0.03 * math.cos(u * 9), 1.2 - v * (0.8 - 0.06 * math.cos(u * 12))), 6, 6, (0, 0.03, 0), ICE_DARK, weights=cape)
    for side, way in SIDES:
        m.loft(way_x([(0.16, 0.12, 0.12), (0.26, 0.135, 0.13), (0.4, 0.1, 0.1), (0.5, 0.105, 0.105), (0.64, 0.125, 0.125)], way), lambda at: ICE if abs(at.x) < 0.46 else ICE_DEEP,
               axis="x", at=(0, 0, 1.2), weights=arm(side))
        for i in range(8):
            a = math.tau * i / 8
            fur(m, (0.62 * way, math.cos(a) * 0.105, 1.2 + math.sin(a) * 0.105), (0.5 * way, math.cos(a) * 0.8, math.sin(a) * 0.8), 0.09, 0.05, FROST, {side + "LowerArm": 1})
        hand(m, side, way, ICE_DARK, 1.25)
        for i in range(6):
            a = -1.2 + 2.4 * i / 5
            fur(m, (0.24 * way, math.sin(a) * 0.1, 1.27 + math.cos(a) * 0.03), (0.75 * way, math.sin(a) * 0.5, -0.1), 0.17, 0.08, FROST if i % 2 else linear("bcd9ea"), {side + "UpperArm": 1})
        for x, y, height, lean in ((0.2, 0.06, 0.2, 0.3), (0.28, 0.02, 0.26, 0.55), (0.31, 0.1, 0.16, 0.9)):
            m.tube((x * way, y, 1.34 + height * 0.3), 0.045, 0.0, height, CRYSTAL, sides=5, turn=(0, lean * way, 0), weights={side + "UpperArm": 1})
    return m.build()


def ice_hood():
    m = Model("acc_ice_hood", 11, outline=0.015)
    m.loft([(0.0, 0.2, 0.17, 0, 0.06), (0.1, 0.24, 0.21, 0, 0.04), (0.22, 0.25, 0.225, 0, 0.03), (0.33, 0.22, 0.2, 0, 0.04), (0.42, 0.14, 0.13, 0, 0.07), (0.46, 0.03, 0.03, 0, 0.1)],
           ICE_DEEP, sides=16)
    for i in range(15):
        a = math.tau * i / 15
        fur(m, (math.sin(a) * 0.185, -0.15, 0.19 + math.cos(a) * 0.2), (math.sin(a) * 0.7, -0.45, math.cos(a) * 0.7), 0.1, 0.058, FROST, None)
    m.ball((0, -0.11, 0.19), (0.18, 0.1, 0.19), linear("10202e"), rows=8, sides=12, smooth=True)
    for way in (-1, 1):
        m.ball((0.072 * way, -0.205, 0.215), (0.036, 0.015, 0.026), linear("c8f3ff", alpha=0.0), rows=5, sides=8, shell=False)
        m.tendril([(0.03 * way, -0.205, 0.25), (0.08 * way, -0.21, 0.275), (0.14 * way, -0.17, 0.265)], (0.014, 0.022, 0.0), FROST, sides=5)
        m.tendril([(0.005 * way, -0.21, 0.13), (0.07 * way, -0.225, 0.12), (0.13 * way, -0.2, 0.07)], (0.024, 0.028, 0.0), FROST, sides=6)
        # Antlers of ice.
        ice = lambda at: CRYSTAL if at.z < 0.6 else CRYSTAL_TIP
        m.tendril([(0.12 * way, 0.02, 0.36), (0.25 * way, 0.03, 0.45), (0.33 * way, 0.04, 0.6), (0.29 * way, 0.04, 0.8)], (0.045, 0.04, 0.032, 0.0), ice, sides=6, smooth=False)
        m.tendril([(0.24 * way, 0.03, 0.44), (0.36 * way, 0.0, 0.47), (0.45 * way, -0.02, 0.59)], (0.03, 0.028, 0.0), ice, sides=5, smooth=False)
        m.tendril([(0.32 * way, 0.04, 0.57), (0.4 * way, 0.07, 0.65), (0.42 * way, 0.08, 0.78)], (0.026, 0.023, 0.0), ice, sides=5, smooth=False)
    # Beard of frost.
    for x, low, r in ((0.0, -0.2, 0.06), (0.07, -0.13, 0.052), (-0.07, -0.13, 0.052), (0.13, -0.04, 0.045), (-0.13, -0.04, 0.045)):
        m.tendril([(x * 0.9, -0.19, 0.11), (x, -0.235, 0.02), (x * 0.8, -0.23, low)], (r * 0.8, r, 0.0), FROST, sides=6, smooth=False)
    m.build()


def ice_staff():
    m = Model("acc_ice_staff", 12, outline=0.015)
    m.tendril([(0, 0.56, 0), (0, 0.0, 0), (0, -0.68, 0)], (0.028, 0.032, 0.036), ICE_DARK, sides=7)
    for y in (0.07, -0.09, -0.6):
        m.loft([(y - 0.025, 0.045, 0.045), (y + 0.025, 0.045, 0.045)], FROST, sides=8, axis="y", smooth=False)
    m.tube((0, 0.62, 0), 0.0, 0.045, 0.14, CRYSTAL, sides=5, turn=(QUARTER, 0, 0))
    m.loft([(-0.62, 0.05, 0.05), (-0.7, 0.085, 0.085), (-0.76, 0.06, 0.06)], STEEL, sides=8, axis="y", smooth=False)
    m.loft([(-0.72, 0.05, 0.05), (-0.86, 0.105, 0.09), (-1.0, 0.075, 0.065), (-1.24, 0.0, 0.0)], lambda at: CRYSTAL if at.y > -1.0 else CRYSTAL_TIP, sides=6, axis="y", smooth=False)
    # Blade of ice on one side, spike on the other.
    m.plate([(0.05, 0.72), (0.2, 0.66), (0.33, 0.74), (0.36, 0.9), (0.3, 1.05), (0.26, 0.9), (0.08, 0.9)], 0.05, CRYSTAL, turn=(QUARTER, 0, 0), bevel=0.016)
    m.tendril([(-0.05, -0.8, 0), (-0.16, -0.84, 0), (-0.28, -0.76, 0)], (0.05, 0.04, 0.0), CRYSTAL, sides=5, smooth=False)
    m.build()


# --- Shade -----------------------------------------------------------------------------
def outfit_shade():
    """Tight and dark. The red scarf draws the line of every move."""
    m = Model("outfit_shade", 10, outline=0.013)
    boots(m, VEIL, VIOLET, 0.4, 0.95)
    m.loft([(0.7, 0.155, 0.135), (0.8, 0.165, 0.14), (0.9, 0.138, 0.115), (1.02, 0.16, 0.13), (1.14, 0.19, 0.14), (1.23, 0.14, 0.11), (1.27, 0.08, 0.07)], NIGHT, weights=trunk)
    for way in (-1, 1):
        m.tendril([(0.15 * way, -0.1, 1.2), (0.04 * way, -0.152, 1.06), (-0.09 * way, -0.125, 0.9)], (0.02, 0.022, 0.02), VIOLET, sides=5, flat=0.6, weights=trunk)
    belt(m, 0.84, 0.165, 0.142, VIOLET, BLADE, 0.045)
    for angle, low, width in ((0.0, 0.46, 0.5), (1.5, 0.52, 0.7), (-1.5, 0.52, 0.7)):
        tail(m, angle, width, ((0.83, 0.165), (0.68, 0.2), (low, 0.24)), VEIL, tip=0.15)
    for x in (0.1, 0.145):
        m.plate([(0, -0.07), (0.018, 0.02), (0, 0.04), (-0.018, 0.02)], 0.02, BLADE, at=(x, -0.145, 0.78), weights={"Hips": 1})
    # Torn cape: points of different lengths.
    m.cloth(lambda u, v: ((u - 0.5) * (0.34 + 0.2 * v), 0.135 + 0.17 * v + 0.025 * math.cos(u * 12.6), 1.24 - v * (0.62 + (0.16 if round(u * 8) % 2 else -0.04))), 8, 5, (0, 0.022, 0),
            VEIL, weights=cape, smooth=False)
    m.loft([(1.2, 0.145, 0.13, 0, 0.0), (1.25, 0.19, 0.175, 0, -0.005), (1.31, 0.185, 0.175, 0, 0.0), (1.36, 0.13, 0.125, 0, 0.015)], SCARF, sides=12, weights={"Chest": 1})
    for x, side, z, color in ((0.05, 0.13, 0.86, SCARF), (-0.03, -0.1, 0.72, SCARF_DARK)):
        m.cloth(lambda u, v, x=x, side=side, z=z: (x + side * v + (u - 0.5) * (0.12 + 0.07 * v), 0.16 + 0.52 * v, 1.31 - (1.31 - z) * v ** 1.5 + 0.06 * math.sin(v * 7) + (u - 0.5) * 0.06),
                2, 8, (0, 0.012, 0.02), lambda at: GLINT if at.y > 0.6 else color, weights={"Chest": 1})
    for side, way in SIDES:
        m.loft(way_x([(0.13, 0.08, 0.08), (0.2, 0.092, 0.092), (0.32, 0.076, 0.074), (0.43, 0.064, 0.064), (0.54, 0.07, 0.068), (0.66, 0.054, 0.054)], way), NIGHT, sides=10, axis="x",
               at=(0, 0, 1.2), weights=arm(side))
        m.loft(way_x([(0.5, 0.074, 0.074), (0.56, 0.082, 0.082), (0.65, 0.064, 0.064)], way), VEIL, sides=10, axis="x", at=(0, 0, 1.2), weights={side + "LowerArm": 1})
        for x in (0.51, 0.63):
            m.loft(way_x([(x - 0.012, 0.08, 0.08), (x + 0.012, 0.08, 0.08)], way), VIOLET, sides=10, axis="x", at=(0, 0, 1.2), weights={side + "LowerArm": 1}, smooth=False)
        m.tendril([(0.5 * way, 0.06, 1.2), (0.46 * way, 0.14, 1.2), (0.4 * way, 0.2, 1.2)], (0.035, 0.025, 0.0), VIOLET, sides=5, weights={side + "LowerArm": 1})
        hand(m, side, way, NIGHT, 1.05)
        m.loft([(0.38, 0.072, 0.078, 0.12 * way, 0), (0.56, 0.095, 0.1, 0.115 * way, 0), (0.74, 0.1, 0.12, 0.095 * way, 0)], NIGHT, sides=10, weights=leg(side))
    # One shoulder only.
    for x, size in ((0.2, 1.0), (0.27, 0.8)):
        m.loft(way_x([(x - 0.07, 0.11 * size, 0.1 * size), (x, 0.13 * size, 0.125 * size), (x + 0.06, 0.1 * size, 0.1 * size)], 1), VIOLET, sides=8, axis="x", at=(0, 0, 1.215),
               weights={"LeftUpperArm": 1}, smooth=False)
    m.tendril([(0.2, 0, 1.31), (0.25, 0, 1.4), (0.35, 0.02, 1.46)], (0.04, 0.03, 0.0), BLADE, sides=5, weights={"LeftUpperArm": 1})
    return m.build()


def hood():
    m = Model("acc_hood", 13, outline=0.013)
    m.loft([(-0.02, 0.17, 0.15, 0, 0.05), (0.08, 0.215, 0.195, 0, 0.035), (0.2, 0.232, 0.215, 0, 0.02), (0.31, 0.205, 0.2, 0, 0.03), (0.4, 0.135, 0.15, 0, 0.07), (0.46, 0.05, 0.08, 0, 0.13)],
           NIGHT, sides=14)
    m.tendril([(0, 0.06, 0.38), (0, 0.18, 0.45), (0, 0.32, 0.44), (0, 0.42, 0.34)], (0.13, 0.095, 0.055, 0.0), NIGHT, sides=9)
    # Beak of the hood over the eyes.
    m.tendril([(0, -0.1, 0.39), (0, -0.2, 0.34), (0, -0.28, 0.25)], (0.13, 0.085, 0.0), NIGHT, sides=8, flat=0.5)
    m.tendril([(-0.19, -0.1, 0.12), (-0.165, -0.17, 0.27), (0, -0.215, 0.35), (0.165, -0.17, 0.27), (0.19, -0.1, 0.12)], (0.015, 0.022, 0.02, 0.022, 0.015), VIOLET, sides=6)
    m.ball((0, -0.1, 0.17), (0.175, 0.105, 0.18), linear("0d0816"), rows=8, sides=12, smooth=True)
    for way in (-1, 1):
        m.tendril([(0.03 * way, -0.208, 0.2), (0.075 * way, -0.207, 0.218), (0.13 * way, -0.17, 0.25)], (0.008, 0.022, 0.0), linear("ff5a84", alpha=0.0), sides=6, shell=False)
    m.loft([(0.0, 0.1, 0.06, 0, -0.1), (0.07, 0.165, 0.1, 0, -0.115), (0.145, 0.16, 0.09, 0, -0.125), (0.165, 0.02, 0.03, 0, -0.2)], VEIL, sides=12)
    m.build()


def daggers():
    for name, seed, way in (("acc_dagger_r", 14, -1), ("acc_dagger_l", 15, 1)):
        m = Model(name, seed, outline=0.011)
        m.tendril([(0, 0.11, 0), (0, 0, 0), (0, -0.09, 0)], (0.02, 0.026, 0.024), VEIL, sides=7)
        m.ball((0, 0.13, 0), (0.03, 0.03, 0.03), VIOLET, rows=5, sides=7)
        m.tendril([(-0.1, -0.07, 0), (0, -0.105, 0), (0.1, -0.07, 0)], (0.0, 0.035, 0.0), VIOLET, sides=6)
        m.plate([(x * way, z) for x, z in ((-0.035, 0.1), (0.035, 0.1), (0.065, 0.28), (0.05, 0.44), (-0.03, 0.62), (0.005, 0.44), (-0.005, 0.28))], 0.034, BLADE,
                turn=(QUARTER, 0, 0), bevel=0.012)
        m.plate([(x * way, z) for x, z in ((0.04, 0.16), (0.07, 0.28), (0.054, 0.45), (-0.03, 0.63), (0.034, 0.44), (0.046, 0.28))], 0.04, GLINT, turn=(QUARTER, 0, 0), shell=False)
        m.build()


# --- Kael --------------------------------------------------------------------------------
def outfit_kael():
    """Thick plates with gold edges, cream cloth, the widest of the four."""
    m = Model("outfit_kael", 3, outline=0.016)
    for side, way in SIDES:
        x = 0.13 * way
        m.loft([(0.08, 0.085, 0.095, x, 0), (0.2, 0.1, 0.11, x, 0), (0.33, 0.115, 0.122, x, 0), (0.37, 0.1, 0.11, x, 0)], STEEL, sides=12, power=2.6, weights=leg(side))
        m.loft([(0.335, 0.122, 0.13, x, 0), (0.365, 0.122, 0.13, x, 0)], GOLD, sides=12, power=2.6, weights={side + "LowerLeg": 1}, smooth=False)
        m.plate([(-0.07, 0.0), (0, -0.09), (0.07, 0.0), (0.05, 0.08), (0, 0.11), (-0.05, 0.08)], 0.07, GOLD, at=(x, -0.115, 0.41), bevel=0.02, weights={side + "LowerLeg": 1})
        m.loft([(0.4, 0.085, 0.09, x, 0), (0.58, 0.112, 0.118, x, 0), (0.74, 0.11, 0.125, 0.1 * way, 0)], STEEL_DARK, sides=10, weights=leg(side))
        m.loft([(0.0, 0.11, 0.19, x, -0.06), (0.06, 0.115, 0.195, x, -0.06), (0.12, 0.095, 0.13, x, -0.03), (0.16, 0.07, 0.08, x, 0)], STEEL_DARK, sides=12, power=2.8, weights={side + "Foot": 1})
        m.loft([(0.0, 0.114, 0.194, x, -0.062), (0.03, 0.118, 0.199, x, -0.062)], GOLD, sides=12, power=2.8, weights={side + "Foot": 1}, smooth=False)
        # Plates over the thigh.
        for i, (z, wide) in enumerate(((0.75, 0.155), (0.64, 0.145))):
            m.cloth(lambda u, v, z=z, wide=wide, way=way: (math.sin((u - 0.5) * 2.2 + 0.9) * (0.235 + 0.02 * v) * way, -math.cos((u - 0.5) * 2.2 + 0.9) * (0.2 + 0.02 * v), z + 0.07 - v * 0.16),
                    5, 1, (0.02 * way, 0, 0), STEEL if i == 0 else STEEL_LIGHT, weights=skirt, smooth=False)
    m.loft([(0.74, 0.2, 0.17), (0.84, 0.205, 0.175), (0.92, 0.185, 0.16), (0.97, 0.2, 0.17)], STEEL_DARK, power=2.6, weights=trunk)
    m.loft([(0.94, 0.21, 0.18), (1.04, 0.255, 0.215, 0, -0.01), (1.15, 0.275, 0.215, 0, -0.01), (1.24, 0.22, 0.17), (1.3, 0.13, 0.12)], STEEL, sides=16, power=2.7, weights={"Chest": 1})
    # Gold lines of the breastplate, and the sun.
    m.tendril([(-0.2, -0.17, 1.2), (-0.1, -0.21, 1.13), (0, -0.235, 1.0), (0.1, -0.21, 1.13), (0.2, -0.17, 1.2)], (0.018, 0.02, 0.024, 0.02, 0.018), GOLD, sides=6, weights={"Chest": 1})
    m.plate([(math.sin(math.tau * i / 16) * (0.075 if i % 2 == 0 else 0.043), math.cos(math.tau * i / 16) * (0.075 if i % 2 == 0 else 0.043)) for i in range(16)], 0.035, SUN,
            at=(0, -0.222, 1.17), turn=(0.12, 0, 0), weights={"Chest": 1})
    m.loft([(0.925, 0.215, 0.188), (0.965, 0.222, 0.195)], GOLD, sides=16, power=2.7, weights={"Spine": 1}, smooth=False)
    belt(m, 0.83, 0.212, 0.185, LEATHER, GOLD, 0.07)
    # The chain of Chain Hook, in a loop on the right hip.
    for i in range(9):
        t = i / 8
        at = around(-0.35 - 1.15 * t, 0.29, 0.81 - 0.2 * math.sin(math.pi * t), 0.92)
        flat = i % 2
        m.tendril([(math.cos(a) * 0.042, math.sin(a) * 0.028 * flat, math.sin(a) * 0.028 * (1 - flat)) for a in (math.tau * k / 6 for k in range(7))], [0.012] * 7, STEEL_DARK,
                  sides=4, at=at, turn=(0, 0.9 * math.cos(math.pi * t), -0.35 - 1.15 * t), weights={"Hips": 1}, shell=False)
    m.cloth(lambda u, v: ((u - 0.5) * (0.19 + 0.04 * v), -0.195 - 0.05 * v, 0.81 - v * (0.44 - 0.08 * abs(u - 0.5) * 2)), 4, 4, (0, 0.025, 0), CREAM, weights=skirt)
    m.plate([(0, 0.09), (0.045, 0), (0, -0.09), (-0.045, 0)], 0.02, GOLD, at=(0, -0.232, 0.6), turn=(0.12, 0, 0), weights=skirt)
    m.cloth(lambda u, v: ((u - 0.5) * (0.4 + 0.2 * v), 0.2 + 0.16 * v + 0.028 * math.cos(u * 12.6), 1.22 - v * 0.9), 8, 6, (0, 0.025, 0),
            lambda at: GOLD if at.z < 0.46 else CREAM, weights=cape)
    m.loft([(1.22, 0.19, 0.165), (1.3, 0.16, 0.15), (1.37, 0.185, 0.175), (1.38, 0.17, 0.16), (1.3, 0.12, 0.11)], STEEL_DARK, weights={"Chest": 1})
    m.loft([(1.355, 0.188, 0.178), (1.385, 0.192, 0.182)], GOLD, weights={"Chest": 1}, smooth=False)
    for side, way in SIDES:
        m.loft(way_x([(0.15, 0.1, 0.1), (0.25, 0.11, 0.11), (0.42, 0.085, 0.085)], way), STEEL_DARK, sides=10, axis="x", at=(0, 0, 1.2), weights=arm(side))
        m.loft(way_x([(0.45, 0.095, 0.095), (0.54, 0.115, 0.115), (0.65, 0.12, 0.12), (0.67, 0.1, 0.1)], way), STEEL, sides=12, axis="x", power=2.6, at=(0, 0, 1.2),
               weights={side + "LowerArm": 1})
        m.loft(way_x([(0.62, 0.128, 0.128), (0.655, 0.128, 0.128)], way), GOLD, sides=12, axis="x", power=2.6, at=(0, 0, 1.2), weights={side + "LowerArm": 1}, smooth=False)
        m.ball((0.44 * way, 0.03, 1.2), (0.085, 0.1, 0.095), GOLD, rows=6, sides=8, weights={side + "LowerArm": 1})
        hand(m, side, way, STEEL_DARK, 1.35)
        # Shoulder: three plates one over the other, gold edges.
        for i, (x, z, size) in enumerate(((0.37, 1.2, 0.155), (0.3, 1.235, 0.185), (0.21, 1.27, 0.2))):
            m.loft(way_x([(x + size * 0.55, size * 0.62, size * 0.5), (x + size * 0.42, size * 0.98, size * 0.86), (x, size * 1.08, size * 0.95), (x - size * 0.5, size * 0.8, size * 0.65)], way),
                   STEEL if i % 2 == 0 else STEEL_LIGHT, sides=12, axis="x", at=(0, 0, z), weights={side + "UpperArm": 1})
            m.loft(way_x([(x + size * 0.36, size * 1.05, size * 0.94), (x + size * 0.5, size * 1.0, size * 0.88)], way), GOLD, sides=12, axis="x", at=(0, 0, z), weights={side + "UpperArm": 1}, smooth=False)
    return m.build()


def helmet():
    m = Model("acc_helmet", 6, outline=0.015)
    m.loft([(0.0, 0.175, 0.175, 0, 0.0), (0.06, 0.215, 0.215), (0.2, 0.232, 0.228), (0.31, 0.215, 0.21), (0.39, 0.15, 0.15), (0.43, 0.04, 0.04)], STEEL, sides=16)
    # Visor that comes to a point, with a slit and breaths.
    m.loft([(0.015, 0.165, 0.11, 0, -0.1), (0.09, 0.2, 0.15, 0, -0.1), (0.17, 0.205, 0.15, 0, -0.095)], STEEL_LIGHT, sides=12)
    m.loft([(0.175, 0.222, 0.13, 0, -0.105), (0.225, 0.222, 0.13, 0, -0.105)], linear("14110f"), sides=14, smooth=False)
    for way in (-1, 1):
        m.ball((0.075 * way, -0.225, 0.2), (0.035, 0.015, 0.014), linear("ffdf8f", alpha=0.0), rows=4, sides=8, shell=False)
        for x in (0.045, 0.085, 0.125):
            m.box((x * way, -0.238 + x * 0.35, 0.09), (0.014, 0.03, 0.07), DARK, bevel=0.0, shell=False, turn=(0, 0, 0.3 * way))
        # Wings of gold.
        for i, (high, back) in enumerate(((0.5, 0.2), (0.42, 0.25), (0.33, 0.27))):
            m.tendril([(0.225 * way, -0.03 + i * 0.025, 0.24 - i * 0.045), (0.275 * way, 0.07 + i * 0.02, 0.32 - i * 0.05), (0.3 * way, back, high)], (0.045, 0.04, 0.0), GOLD if i % 2 == 0 else GOLD_DARK, sides=6, flat=0.6)
    m.tendril([(0, -0.262, 0.05), (0, -0.255, 0.23), (0, -0.2, 0.34), (0, -0.05, 0.435), (0, 0.12, 0.4), (0, 0.22, 0.25)], (0.02, 0.026, 0.026, 0.026, 0.024, 0.0), GOLD, sides=6)
    m.loft([(0.0, 0.19, 0.19, 0, -0.005), (0.04, 0.215, 0.215, 0, -0.005)], GOLD, sides=16, smooth=False)
    m.build()


def hammer():
    m = Model("acc_hammer", 7, outline=0.015)
    m.tendril([(0, 0.3, 0), (0, 0.0, 0), (0, -0.5, 0)], (0.03, 0.033, 0.033), WOOD, sides=8)
    for y in (0.1, 0.03, -0.04, -0.11):
        m.loft([(y - 0.014, 0.04, 0.04), (y + 0.014, 0.04, 0.04)], LEATHER, sides=8, axis="y", smooth=False)
    m.ball((0, 0.33, 0), (0.05, 0.05, 0.05), GOLD, rows=6, sides=8)
    m.loft([(-0.17, 0.14, 0.12), (0.17, 0.14, 0.12)], STEEL, sides=8, axis="x", at=(0, -0.6, 0), smooth=False, turn=(math.pi / 8, 0, 0))
    for way in (-1, 1):
        m.loft(way_x([(0.14, 0.15, 0.13), (0.17, 0.175, 0.155), (0.25, 0.175, 0.155), (0.27, 0.15, 0.13)], way), GOLD, sides=8, axis="x", at=(0, -0.6, 0), smooth=False, turn=(math.pi / 8, 0, 0))
        m.plate([(0, 0.07), (0.05, 0), (0, -0.07), (-0.05, 0)], 0.02, SUN, at=(0, -0.6, 0.118 * way), turn=(0, 0, 0) if False else (QUARTER, 0, 0))
    m.loft([(-0.45, 0.05, 0.05), (-0.49, 0.06, 0.06)], GOLD, sides=8, axis="y", smooth=False)
    m.tube((0, -0.78, 0), 0.05, 0.0, 0.14, GOLD, sides=6, turn=(QUARTER, 0, 0))
    m.build()


def shield():
    """Its face looks away from the forearm: +X in the T-pose, left hand. Up is -Y."""
    m = Model("acc_shield", 8, outline=0.015)
    shape = [(-0.46, 0.0), (-0.42, 0.17), (-0.36, 0.29), (-0.1, 0.31), (0.16, 0.25), (0.36, 0.12), (0.46, 0.0)]
    shape = shape + [(x, -z) for x, z in shape[-2:0:-1]]
    side = (0, 0, QUARTER)
    grow = lambda s: [(x * s, z * s) for x, z in shape]
    m.plate(grow(1.0), 0.07, GOLD, at=(0.1, -0.02, 0), turn=side, bevel=0.02)
    m.plate(grow(0.87), 0.08, STEEL, at=(0.12, -0.02, 0), turn=side, bevel=0.015)
    m.plate(grow(0.6), 0.05, CREAM, at=(0.15, -0.02, 0), turn=side, bevel=0.015)
    rays = [(math.cos(math.tau * i / 16) * (0.2 if i % 2 == 0 else 0.1), math.sin(math.tau * i / 16) * (0.2 if i % 2 == 0 else 0.1)) for i in range(16)]
    m.plate(rays, 0.04, GOLD, at=(0.175, -0.05, 0), turn=side)
    m.ball((0.19, -0.05, 0), (0.035, 0.085, 0.085), SUN, rows=6, sides=12, smooth=True)
    for y, z in ((-0.38, 0.2), (-0.38, -0.2), (-0.1, 0.27), (-0.1, -0.27), (0.24, 0.18), (0.24, -0.18)):
        m.ball((0.145, y, z), (0.02, 0.025, 0.025), GOLD_DARK, rows=4, sides=6)
    m.build()


def accessories():
    for make in (staff, ice_hood, ice_staff, hood, daggers, helmet, hammer, shield):
        make()


def clothes():
    return body(), outfit_pyra(), outfit_kael(), outfit_warden(), outfit_shade()
