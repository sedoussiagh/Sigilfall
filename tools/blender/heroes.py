"""The heroes: body, outfits and what they hold. Used by build_heroes.py.

T-pose, facing -Y, left hand towards +X. Held things point to -Y, which is up once the elbow bends.
One idea per silhouette: Pyra = flames, Warden = antlers and fur, Shade = long scarf, Kael = shield and wide shoulders, Nyra = long spear and wings of gold,
Morgrave = a sword taller than him, black plates, crimson plume.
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

SEA, SEA_DEEP, SEA_LIGHT = linear("2fb5a8"), linear("12474f"), linear("a5f2e6", alpha=0.3)
HAIR, HAIR_LIGHT, WING = linear("1b2a44"), linear("2f4a72"), linear("eef7f0")
IRON, IRON_LIGHT, IRON_DARK = linear("343a48"), linear("5d6679"), linear("1b1e27")
CRIMSON, CRIMSON_DEEP, RED_HOT = linear("b3202f"), linear("5c0f1c"), linear("ff4a4a", alpha=0.15)
EDGE = linear("c3c9d6")
FUR, FUR_DARK, FUR_SHADE, FUR_LIGHT = linear("b3c2ce"), linear("97a8b6"), linear("5f7487"), linear("d5dee5")
BRONZE, SILVER = linear("9a6e3c"), linear("b9c6cf")
CHAR, MAROON, DARK_LEATHER, BLACK_BRONZE = linear("3b2a25"), linear("6e1a22"), linear("3a2520"), linear("4a3828")
GLOW = linear("ff8a3a", alpha=0.45)
OBSIDIAN, SHADE_PLATE, STRAP = linear("15131b"), linear("43306f"), linear("2a2030")
NAVY, CHOCO, TURQUOISE = linear("16243a"), linear("4a2c1c"), linear("3fe3d2", alpha=0.45)
BURGUNDY, BURGUNDY_DARK, MAGENTA = linear("7e1630"), linear("520d20"), linear("ff4fd0", alpha=0.15)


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


# Pyra: round amber eyes, soft brows, a smile, red cheeks.
PYRA_FACE = dict(brow="7a2c18", iris="ff8a12", rim="6b2410", sun="ffd36a", lip="b04a3e", lip_light="d4705c", lash="2a1618", skin="e0a078", cheek="eaa582",
                 tall=1.0, tilt=0.0, brow_rise=0.0, brow_size=1.0, smile=1.0, paint=None)
# Nyra: narrow sea-green eyes that rise at the corner, straight dark brows, a firm mouth, two marks of gold under each eye.
NYRA_FACE = dict(brow="16203a", iris="1fd2bd", rim="0b4a4c", sun="8ff7e4", lip="9c4a44", lip_light="bd6758", lash="111827", skin="d39a72", cheek=None,
                 tall=0.74, tilt=0.018, brow_rise=-0.012, brow_size=1.35, smile=0.0, paint="e9b949")


def face(m, look=PYRA_FACE):
    """Eyes under a long lash, brows of the color of the hair, small nose and lips. Everything follows the curve of the head."""
    plain = dict(weights={"Head": 1}, shell=False, vary=0)
    brow, iris, rim, sun = (linear(look[k]) for k in ("brow", "iris", "rim", "sun"))
    lip, lip_light, lash, skin_warm = (linear(look[k]) for k in ("lip", "lip_light", "lash", "skin"))
    tall, tilt, rise, bold, smile = look["tall"], look["tilt"], look["brow_rise"], look["brow_size"], look["smile"]

    def line(points, radii, color, out=0.004, rows=8, sides=5):
        path, thick = strand([on_face(x, z, out) for x, z in points], radii, rows)
        m.tendril(path, thick, color, sides=sides, **plain)
    for way in (-1, 1):
        m.ball((0.197 * way, 0.012, 1.475), (0.026, 0.042, 0.056), skin_warm, rows=6, sides=8, weights={"Head": 1}, smooth=True, vary=0)
        disc = lambda x, z, out, size, color, sides=12: m.ball(on_face(x * way, z, out), size, color, rows=6, sides=sides, turn=(0, 0, math.asin(x / 0.2) * way), smooth=True, **plain)
        # Heights of the eye are squeezed around its middle; the outer corner rises by tilt.
        h = lambda z, x=0.08: 1.482 + (z - 1.482) * tall + tilt * (x - 0.08) / 0.06
        disc(0.083, h(1.482), -0.006, (0.045, 0.014, 0.043 * tall), WHITE)
        disc(0.08, h(1.482), 0.004, (0.0325, 0.008, 0.041 * tall), rim)
        disc(0.08, h(1.478), 0.0075, (0.027, 0.007, 0.034 * tall), iris)
        disc(0.08, h(1.464), 0.0105, (0.0185, 0.005, 0.0155 * tall), sun)
        disc(0.08, h(1.484), 0.0125, (0.0135, 0.0045, 0.019 * tall), lash)
        disc(0.07, h(1.5, 0.07), 0.0165, (0.0095, 0.003, 0.0115), WHITE, 8)
        disc(0.091, h(1.467, 0.091), 0.0155, (0.005, 0.003, 0.006), WHITE, 7)
        # Upper lid with its wing, two lashes, the fold above, a thin line below.
        line([(x * way, h(z, x)) for x, z in ((0.034, 1.488), (0.053, 1.519), (0.085, 1.53), (0.115, 1.517), (0.143, 1.522))], (0.003, 0.0075, 0.009, 0.0085, 0.0), lash, 0.009, 10)
        line([(x * way, h(z, x)) for x, z in ((0.118, 1.509), (0.134, 1.505), (0.147, 1.507))], (0.006, 0.004, 0.0), lash, 0.007, 4)
        line([(x * way, h(z, x)) for x, z in ((0.05, 1.539), (0.085, 1.548), (0.122, 1.536))], (0.0, 0.0032, 0.0), skin_warm, 0.001, 6)
        line([(x * way, h(z, x)) for x, z in ((0.06, 1.443), (0.085, 1.438), (0.116, 1.452))], (0.0, 0.003, 0.002), rim, 0.004, 6)
        # The brow: arched for Pyra; for Nyra lower at the nose, straight, thicker.
        arch = [(0.032, 1.556 + rise), (0.062, 1.569 + rise * 0.3), (0.1, 1.574), (0.145, 1.556 + (0.012 if rise else 0.0))]
        line([(x * way, z) for x, z in arch], tuple(r * bold for r in (0.006, 0.0088, 0.0075, 0.0)), brow, 0.004, 9)
        if look["cheek"]:
            # A hint of red on the cheeks.
            disc(0.112, 1.42, -0.004, (0.026, 0.0075, 0.013), linear(look["cheek"]), 12)
        if look["paint"]:
            # Two short strokes of gold below the outer corner of the eye.
            for k in range(2):
                line([((0.1 + 0.022 * k) * way, 1.432 - 0.004 * k), ((0.112 + 0.022 * k) * way, 1.408 - 0.004 * k)], (0.0062, 0.005, 0.0), linear(look["paint"]), 0.006, 5)
    # Nose: only its tip and the shadow under it.
    m.ball(on_face(0, 1.437, 0.002), (0.0125, 0.0125, 0.011), linear(look.get("nose", "eeb98f")), rows=6, sides=9, smooth=True, **plain)
    line([(-0.01, 1.426), (0.0, 1.4225), (0.01, 1.426)], (0.0, 0.0034, 0.0), linear("c88058"), 0.007, 5)
    # Lips: a slight smile, one corner higher; without smile, a firm straight mouth.
    line([(-0.034, 1.387 + 0.002 * (1 - smile)), (-0.012, 1.3865), (0.0, 1.384 + 0.002 * (1 - smile)), (0.014, 1.387), (0.039, 1.394 - 0.006 * (1 - smile))], (0.0, 0.0055, 0.0045, 0.0058, 0.0), lip, 0.003, 10)
    line([(-0.02, 1.3775), (0.002, 1.3735), (0.024, 1.379)], (0.0, 0.0065, 0.0), lip_light, 0.002, 6)


def body(name="body_a", number=1, look=PYRA_FACE, skin=SKIN, covered=False):
    """covered: the clothes hide all but the head, the rest would only come through."""
    m = Model(name, number, outline=0.013)
    m.loft([(z, a, b, 0, shift) for z, a, b, shift in HEAD], skin, sides=20, weights={"Head": 1}, vary=0.0)
    face(m, look)
    m.loft([(1.2, 0.075, 0.07), (1.3, 0.062, 0.06)], linear(look["skin"]), sides=10, weights=trunk)
    if covered:
        return m.build()
    m.loft([(0.68, 0.14, 0.12), (0.78, 0.165, 0.135), (0.9, 0.14, 0.115), (1.02, 0.165, 0.13), (1.15, 0.185, 0.135), (1.24, 0.13, 0.1), (1.26, 0.07, 0.06)],
           CLOTH, weights=trunk)
    for side, way in SIDES:
        m.loft(way_x([(0.12, 0.07, 0.07), (0.2, 0.078, 0.078), (0.32, 0.066, 0.064), (0.43, 0.055, 0.055), (0.52, 0.06, 0.058), (0.66, 0.044, 0.044)], way),
               skin, sides=10, axis="x", at=(0, 0, 1.2), weights=arm(side), vary=0)
        hand(m, side, way, skin)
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


def chain(names, levels, key, soft=0.06):
    """Cloth that hangs on several bones. names: what it is sewn to, then the bones in order. levels: where each bone takes over, along `key`."""
    def weights(at):
        t = key(at)
        steps = [1.0] + [blend(t, level - soft, level + soft) for level in levels] + [0.0]
        share, result = 1.0, {}
        for i, name in enumerate(names):
            share *= steps[i]
            result[name] = share * (1 - steps[i + 1])
        return result
    return weights


def hanging_cape(at):
    """Two columns of three bones, so that a wave can go across."""
    left = blend(at.x, -0.12, 0.12)
    fall = lambda spot: -spot.z
    result = {}
    for side, part in (("l", left), ("r", 1 - left)):
        for bone, share in chain(["Chest"] + ["cape_%s%d" % (side, i) for i in (1, 2, 3)], (-1.1, -0.84, -0.58), fall, 0.12)(at).items():
            result[bone] = result.get(bone, 0.0) + share * part
    return result


def front_cloth(at):
    left = blend(at.x, -0.1, 0.1)
    result = {}
    for side, part in (("fl", left), ("fr", 1 - left)):
        for bone, share in coat_tail(side)(at).items():
            result[bone] = result.get(bone, 0.0) + share * part
    return result


def on_rings(rings, angle, z, out=0.005, power=2.0):
    """The point of a loft at this angle (0 = front) and this height."""
    bend = lambda v: math.copysign(abs(v) ** (2.0 / power), v)
    for low, high in zip(rings, rings[1:]):
        if z <= high[0]:
            break
    t = max(0.0, min(1.0, (z - low[0]) / (high[0] - low[0])))
    get = lambda ring, k: ring[k] if len(ring) > k else 0.0
    a, b, dx, dy = (get(low, k) + (get(high, k) - get(low, k)) * t for k in (1, 2, 3, 4))
    return (dx + (a + out) * bend(math.sin(angle)), dy - (b + out) * bend(math.cos(angle)), z)


def thread(m, path, radii, color, weights=None, rows=8, sides=5, **more):
    """Braid, seam or engraving laid on a surface: no outline."""
    points, thick = strand(path, radii, rows)
    m.tendril(points, thick, color, sides=sides, weights=weights, **{"shell": False, "vary": 0, **more})


def studs(m, points, size, color, weights=None):
    for at in points:
        m.ball(at, (size, size, size), color, rows=4, sides=6, weights=weights, shell=False, vary=0)


def sew(m, place, center, size, lines, radius, color, weights, out=0.006):
    """Embroidery on a cloth. lines: paths in meters around `center` (u, v); size: width and length of the cloth."""
    for line in lines:
        path = [tuple(Vector(place(center[0] + x / size[0], center[1] - z / size[1])) + Vector((0, out, 0))) for x, z in line]
        thread(m, path, (radius * 0.5, radius, radius, radius * 0.4), color, weights, rows=max(5, len(path) * 2), sides=4)


def circle(radius, count=12, start=0.0, end=math.tau):
    return [(math.sin(start + (end - start) * i / count) * radius, math.cos(start + (end - start) * i / count) * radius) for i in range(count + 1)]


def spokes(count, low, high, turn=0.0):
    return [[(math.sin(a) * r, math.cos(a) * r) for r in (low, (low + high) / 2, high)] for a in (turn + math.tau * i / count for i in range(count))]


def snowflake(size):
    lines = spokes(6, 0.0, size)
    for a in (math.tau * i / 6 for i in range(6)):
        for lean in (-0.55, 0.55):
            for r, long in ((0.45, 0.34), (0.72, 0.22)):
                start = (math.sin(a) * size * r, math.cos(a) * size * r)
                lines.append([start, (start[0] + math.sin(a + lean) * size * long, start[1] + math.cos(a + lean) * size * long)])
    return lines


# --- Pyra --------------------------------------------------------------------------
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


def bracer(m, side, way):
    """Fitted dark leather on the forearm, bands of blackened bronze, embers set along the top."""
    lower = {side + "LowerArm": 1}
    m.loft(way_x([(0.52, 0.072, 0.076), (0.58, 0.066, 0.07), (0.64, 0.057, 0.06), (0.665, 0.05, 0.053)], way), DARK_LEATHER, sides=9, axis="x", at=(0, 0, 1.2), weights=lower)
    for x, r in ((0.535, 0.079), (0.648, 0.063)):
        m.loft(way_x([(x - 0.012, r, r), (x + 0.012, r, r)], way), BLACK_BRONZE, sides=9, axis="x", at=(0, 0, 1.2), weights=lower, smooth=False)
    m.tendril([(0.555 * way, -0.03, 1.272), (0.6 * way, -0.035, 1.266), (0.63 * way, -0.03, 1.258)], (0.009, 0.01, 0.008), BLACK_BRONZE, sides=5, weights=lower)
    for x in (0.565, 0.6):
        m.ball((x * way, -0.06, 1.25), (0.011, 0.008, 0.011), GLOW, rows=4, sides=6, weights=lower, shell=False, vary=0)


def outfit_pyra():
    """Short coat that ends in flames, high collar, wide sleeves. Gold thread and buckles lie on the cloth, without outline."""
    m = Model("outfit_pyra", 2, outline=0.015)
    blaze = linear("c9421f")
    thread = dict(sides=5, shell=False, vary=0)
    boots(m, DARK_LEATHER, HOT, 0.38)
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
    m.loft([(0.8, 0.172, 0.15), (0.88, 0.14, 0.125), (1.0, 0.16, 0.14), (1.12, 0.192, 0.16), (1.22, 0.16, 0.125), (1.27, 0.09, 0.085)], MAROON, weights=trunk)
    # Front of the coat: dark facing with a gold edge on each side.
    m.cloth(lambda u, v: ((u - 0.5) * (0.17 - 0.1 * v), -0.163 + abs(v - 0.35) * 0.03, 1.21 - v * 0.34), 2, 5, (0, 0.03, 0), CHAR, weights=trunk)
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
    m.loft([(0.42, 0.235, 0.215), (0.6, 0.222, 0.2), (0.74, 0.19, 0.168), (0.85, 0.155, 0.135)], CHAR, sides=16, weights=skirt, shade=0.2)
    fire = lambda at: blaze if at.z < 0.34 else MAROON if at.z < 0.6 else linear("561319")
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
                m.tendril([spot(edge + (0.07 if edge == 0 else -0.07), v) for v in [i / 9 * 0.97 for i in range(10)]], (0.008, 0.009, 0.009, 0.009, 0.009, 0.009, 0.009, 0.008, 0.007, 0.002), GLOW,
                          weights=swing, **{**thread, "sides": 4})
            m.tendril([spot(0.5, v, 0.006) for v in (0.06, 0.2, 0.34, 0.46)], (0.004, 0.008, 0.007, 0.0), DEEP, weights=swing, **thread)
            for shift, high in ((-0.17, 0.13), (0.0, 0.22), (0.17, 0.13)):
                m.tendril([spot(0.5 + shift, 0.74), spot(0.5 + shift * 1.5, 0.74 - high * 0.45), spot(0.5 + shift * 0.8, 0.74 - high)], (0.006, 0.013, 0.0), FLAME_TIP, weights=swing, **thread)
            # A zigzag of embers along the hem.
            if angle < 1.6:
                m.tendril([spot(0.14 + 0.72 * k / 8, 0.88 if k % 2 else 0.82, 0.008) for k in range(9)], [0.006] * 9, GLOW, weights=swing, **{**thread, "sides": 4})
    m.loft([(1.2, 0.15, 0.125), (1.27, 0.125, 0.115, 0, 0.01), (1.36, 0.175, 0.165, 0, 0.03), (1.375, 0.168, 0.158, 0, 0.03), (1.28, 0.1, 0.09, 0, 0.01)], CHAR, weights={"Chest": 1})
    # Collar: gold rim, stitches.
    rim = [(math.sin(a) * 0.176, 0.03 - math.cos(a) * 0.166, 1.368) for a in [math.tau * i / 20 for i in range(21)]]
    m.tendril(rim, [0.009] * 21, HOT, weights={"Chest": 1}, **thread)
    for i in range(10):
        a = math.tau * (i + 0.5) / 10
        m.tendril([(math.sin(a) * 0.137, 0.013 - math.cos(a) * 0.127, 1.288), (math.sin(a) * 0.162, 0.023 - math.cos(a) * 0.152, 1.335)], (0.006, 0.003), EMBER, weights={"Chest": 1}, **thread)
    for side, way in SIDES:
        m.loft(way_x([(0.13, 0.085, 0.085), (0.2, 0.108, 0.108), (0.3, 0.09, 0.09), (0.42, 0.078, 0.078), (0.5, 0.084, 0.088), (0.545, 0.07, 0.074)], way),
               lambda at: MAROON if abs(at.x) < 0.42 else CHAR, axis="x", at=(0, 0, 1.2), weights=arm(side))
        bracer(m, side, way)
        # Where the two cloths meet: a braid. On the cuff, tongues of fire. Folds at the elbow.
        turn = [math.tau * i / 12 for i in range(13)]
        m.tendril([(0.42 * way, math.cos(a) * 0.082, 1.2 + math.sin(a) * 0.082) for a in turn], [0.009] * 13, HOT, weights=arm(side), **thread)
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
    """Mage staff: shaft wrapped in dark leather with glowing runes, a solar cage of forged iron around a floating molten core, sparks."""
    m = Model("acc_staff", 5, outline=0.013)
    m.tendril([(0, 0.6, 0), (0.012, 0.3, 0.01), (-0.01, 0.0, 0), (0.012, -0.35, -0.008), (0, -0.7, 0)], (0.024, 0.029, 0.028, 0.03, 0.036), WOOD, sides=7)
    m.loft([(-0.14, 0.036, 0.036), (0.14, 0.036, 0.036)], DARK_LEATHER, sides=8, axis="y")
    for y in (-0.16, 0.16, -0.66):
        m.loft([(y - 0.02, 0.04, 0.04), (y + 0.02, 0.04, 0.04)], BLACK_BRONZE, sides=8, axis="y", smooth=False)
    # Runes that glow between the wraps.
    for i, y in enumerate((0.23, 0.35, -0.23, -0.35, -0.5)):
        for way in (1,):
            z = 0.031 * way
            path = [(0, y - 0.025, z), (0.016, y, z), (0, y + 0.025, z), (-0.016, y, z), (0, y - 0.025, z)] if i % 2 else [(-0.017, y + 0.015, z), (0, y - 0.015, z * 1.04), (0.017, y + 0.015, z)]
            thread(m, path, [0.005] * len(path), GLOW, None, len(path) + 1, 4)
    # Three iron prongs carry the cage.
    y0, r = -0.95, 0.115
    for k in range(3):
        a = math.tau * k / 3
        m.tendril([(math.cos(a) * 0.03, -0.68, math.sin(a) * 0.03), (math.cos(a) * 0.085, -0.76, math.sin(a) * 0.085), (math.cos(a) * r * 0.75, y0 + r * 0.66, math.sin(a) * r * 0.75)],
                  (0.017, 0.014, 0.011), IRON_DARK, sides=4, smooth=False)
    # Solar cage: four meridians, a thick equator with rays, a spike on top.
    turn = [math.tau * i / 10 for i in range(11)]
    for k in range(2):
        f = math.pi * k / 2 + 0.4
        m.tendril([(r * math.sin(t) * math.cos(f), y0 - r * math.cos(t), r * math.sin(t) * math.sin(f)) for t in turn], [0.008] * 11, IRON_DARK, sides=4, smooth=False)
    m.tendril([(r * 1.02 * math.cos(t), y0, r * 1.02 * math.sin(t)) for t in turn], [0.013] * 11, IRON, sides=4, smooth=False)
    for k in range(6):
        a = math.tau * (k + 0.5) / 6
        long = 1.55 if k % 2 else 1.35
        m.tendril([(r * math.cos(a), y0, r * math.sin(a)), (r * long * math.cos(a), y0, r * long * math.sin(a))], (0.02, 0.0), IRON_DARK, sides=4, smooth=False)
    m.tendril([(0, y0 - r, 0), (0, y0 - r - 0.13, 0)], (0.022, 0.0), IRON_DARK, sides=5, smooth=False)
    # The molten core floats inside, licked by small flames; sparks around.
    m.ball((0, y0, 0), (0.07, 0.07, 0.07), CORE, rows=5, sides=8, smooth=True)
    for x, size in ((0.0, 1.0),):
        m.tendril([(x, y0 - 0.04, 0), (x * 1.4, y0 - 0.08, 0.01), (x * 0.6, y0 - 0.06 - 0.06 * size, 0)], (0.035 * size, 0.026 * size, 0.0), FLAME_TIP, sides=6, shell=False)
    for x, y, z, s in ((0.2, -1.04, 0.05, 0.016), (-0.18, -1.12, -0.06, 0.013), (0.1, -1.2, 0.09, 0.011), (-0.22, -0.9, 0.04, 0.012), (0.17, -0.84, -0.08, 0.01)):
        m.ball((x, y, z), (s, s * 1.4, s), FLAME_TIP, rows=3, sides=5, shell=False)
    m.build()


# --- Warden --------------------------------------------------------------------------
def fur(m, at, way, long, wide, color, weights, locks=2):
    """One tuft: locks that curve and end in a point, blue in the depth and white at the tip."""
    at, way = Vector(at), Vector(way)
    side = way.cross(Vector((0, 0, 1)))
    side = side.normalized() if side.length > 0.01 else Vector((1, 0, 0))
    grey = color is FUR or color is FUR_DARK
    deep = FUR_SHADE if grey else linear("9cc6df") if color is FROST else linear("7fb0d0")
    light = FUR_LIGHT if grey else linear("f6fcff")
    for i in range(locks):
        shift = (i - (locks - 1) / 2) * 2 / max(1, locks - 1)
        size = long * (1.0 if locks == 3 and i == 1 else 0.96 if i == 0 else 0.8)
        start = at + side * shift * wide * 0.4
        mid = at + Vector((way.x * 0.55, way.y * 0.55, way.z * 0.32)) * size + side * shift * wide * 0.75
        tip = at + way * size + side * shift * wide * 0.45
        path = [start, mid, tip]
        points, thick = strand(path, (wide * 0.6, wide * 0.66, wide * 0.36, 0.0), 3)
        m.tendril(points, thick, shades(path, deep, color, light), sides=4, weights=weights, soft=True, vary=0)


def fist(m, side, way, color, size=1.0, guard=None):
    """Four fingers closed around a handle along Y, a thumb over them, a wrist."""
    s, hand = size, {side + "Hand": 1}
    m.loft(way_x([(0.645, 0.04 * s, 0.036 * s), (0.69, 0.052 * s, 0.042 * s), (0.735, 0.062 * s, 0.046 * s)], way), color, sides=10, axis="x",
           power=2.4, at=(0, 0, 1.2), weights=hand, vary=0)
    m.ball((0.75 * way, 0, 1.2), (0.036 * s, 0.06 * s, 0.036 * s), color, rows=5, sides=8, weights=hand, shell=False, vary=0)
    radius = 0.046 * s
    for k in range(4):
        y = (k - 1.5) * 0.029 * s
        arc = [math.radians(d) for d in (-70, 0, 75, 150, 220)]
        path = [(0.75 * way + math.sin(t) * radius * way, y, 1.2 + math.cos(t) * radius) for t in arc]
        m.tendril(path, [0.015 * s] * len(path), color, sides=5, weights=hand, vary=0, smooth=False)
        if guard:
            t = math.radians(25)
            far = radius + 0.014 * s
            m.box((0.75 * way + math.sin(t) * far * way, y, 1.2 + math.cos(t) * far), (0.03 * s, 0.024 * s, 0.014 * s), guard, bevel=0.0, turn=(0, t * way, 0),
                  weights=hand, vary=0)
    m.tendril([(0.69 * way, -0.055 * s, 1.165), (0.735 * way, -0.075 * s, 1.18), (0.775 * way, -0.07 * s, 1.205)], (0.02 * s, 0.019 * s, 0.015 * s), color, sides=7,
              weights=hand, vary=0)


def outfit_warden():
    """Heavy coat under a mantle of white fur: the broadest shoulders with Kael, but round and soft."""
    m = Model("outfit_warden", 9, outline=0.016)
    boots(m, ICE_DARK, FUR, 0.3, 1.2)
    m.loft([(0.26, 0.335, 0.3), (0.45, 0.31, 0.275), (0.64, 0.265, 0.235), (0.86, 0.215, 0.185)], ICE_DEEP, sides=18, weights=skirt, shade=0.25)
    for i in range(16):
        a = math.tau * (i + 0.5) / 16
        fur(m, around(a, 0.325, 0.3, 0.9), around(a, 0.35, -0.9, 0.9), 0.13, 0.07, FUR, skirt)
    m.cloth(lambda u, v: ((u - 0.5) * (0.2 + 0.05 * v), -0.2 - 0.105 * v ** 0.8, 0.86 - v * 0.54), 2, 5, (0, 0.03, 0), ICE, weights=skirt)
    m.plate([(0, 0.11), (0.05, 0.0), (0, -0.11), (-0.05, 0.0)], 0.02, CRYSTAL_TIP, at=(0, -0.292, 0.56), turn=(0.22, 0, 0), weights=skirt)
    m.loft([(0.84, 0.22, 0.19), (0.94, 0.215, 0.185), (1.08, 0.25, 0.205), (1.2, 0.235, 0.18), (1.28, 0.12, 0.11)], ICE, sides=16, weights=trunk)
    belt(m, 0.88, 0.225, 0.198, LEATHER, BRONZE, 0.065)
    m.loft([(1.12, 0.31, 0.235, 0, 0.01), (1.2, 0.3, 0.23, 0, 0.01), (1.3, 0.2, 0.175, 0, 0.015), (1.36, 0.16, 0.15, 0, 0.03)], FUR, sides=16, weights={"Chest": 1})
    for row, (count, radius, z, long) in enumerate(((17, 0.285, 1.15, 0.19), (14, 0.24, 1.24, 0.17))):
        for i in range(count):
            a = math.tau * (i + row * 0.5) / count
            fur(m, around(a, radius, z, 0.78), around(a, 0.75, -0.6, 0.9), long, 0.075, FUR if (i + row) % 3 else FUR_DARK, {"Chest": 1}, 3)
    # Cape with folds, frost climbing from the hem, a large snowflake on the back.
    back = lambda u, v: ((u - 0.5) * (0.46 + 0.2 * v), 0.2 + 0.17 * v + (0.01 + 0.026 * v) * math.cos(u * 18.85) + 0.02 * math.cos(u * 6.28), 1.2 - v * (0.8 - 0.05 * math.cos(u * 12.6)))
    m.cloth(back, 24, 9, (0, 0.026, 0), ICE_DARK, weights=hanging_cape)
    outer = lambda u, v: tuple(Vector(back(u, v)) + Vector((0, 0.032, 0)))
    for edge in (0.03, 0.97):
        thread(m, [outer(edge, v) for v in (0.1, 0.35, 0.65, 0.97)], (0.009, 0.009), ICE, hanging_cape, 10)
    thread(m, [outer(0.03 + 0.94 * i / 20, 0.96) for i in range(21)], (0.009, 0.009), ICE, hanging_cape, 40, 4)
    for i in range(10):
        u = 0.08 + 0.84 * i / 9
        high = 0.2 if i % 2 else 0.12
        thread(m, [outer(u, 0.95), outer(u + 0.008, 0.95 - high * 0.5), outer(u, 0.95 - high)], (0.012, 0.009, 0.0), FROST, hanging_cape, 5, 4)
    sew(m, outer, (0.5, 0.47), (0.56, 0.78), snowflake(0.16), 0.01, CRYSTAL, hanging_cape)
    for side, way in SIDES:
        m.loft(way_x([(0.16, 0.12, 0.12), (0.26, 0.135, 0.13), (0.4, 0.1, 0.1), (0.5, 0.105, 0.105), (0.64, 0.125, 0.125)], way), lambda at: ICE if abs(at.x) < 0.46 else ICE_DEEP,
               axis="x", at=(0, 0, 1.2), weights=arm(side))
        for i in range(8):
            a = math.tau * i / 8
            fur(m, (0.62 * way, math.cos(a) * 0.105, 1.2 + math.sin(a) * 0.105), (0.5 * way, math.cos(a) * 0.8, math.sin(a) * 0.8), 0.09, 0.05, FUR, {side + "LowerArm": 1})
        fist(m, side, way, LEATHER, 1.25, SILVER)
        for i in range(6):
            a = -1.2 + 2.4 * i / 5
            fur(m, (0.24 * way, math.sin(a) * 0.1, 1.27 + math.cos(a) * 0.03), (0.75 * way, math.sin(a) * 0.5, -0.1), 0.17, 0.08, FUR if i % 2 else FUR_DARK, {side + "UpperArm": 1})
        for x, y, height, lean in ((0.2, 0.06, 0.2, 0.3), (0.28, 0.02, 0.26, 0.55), (0.31, 0.1, 0.16, 0.9)):
            m.tube((x * way, y, 1.34 + height * 0.3), 0.045, 0.0, height, CRYSTAL, sides=5, turn=(0, lean * way, 0), weights={side + "UpperArm": 1})
    # Panel of the front: braid on its edges, a snowflake around the stone, points of frost at the bottom.
    panel = lambda u, v: ((u - 0.5) * (0.2 + 0.05 * v), -0.206 - 0.105 * v ** 0.8, 0.86 - v * 0.54)
    for edge in (0.04, 0.96):
        thread(m, [panel(edge, v) for v in (0.1, 0.35, 0.65, 0.93)], (0.011, 0.011), SILVER, skirt)
    rune = [[(0, 0.1), (0.055, 0), (0, -0.1), (-0.055, 0), (0, 0.1)], [(0, 0.16), (0, 0.1)], [(0, -0.1), (0, -0.16)], [(-0.065, -0.13), (0, -0.19), (0.065, -0.13)],
            [(-0.065, 0.13), (0, 0.19), (0.065, 0.13)]]
    sew(m, panel, (0.5, 0.52), (0.225, 0.54), rune, 0.012, CRYSTAL, skirt, -0.002)
    m.plate([(0, 0.05), (0.024, 0.0), (0, -0.05), (-0.024, 0.0)], 0.016, CRYSTAL, at=(0, -0.306, 0.56), turn=(0.22, 0, 0), weights=skirt, shell=False)
    # Coat: seams, curls of frost above the fur, clasps of ice on the chest.
    coat = [(0.26, 0.335, 0.3), (0.45, 0.31, 0.275), (0.64, 0.265, 0.235), (0.86, 0.215, 0.185)]
    for way in (-1, 1):
        for a in (0.75, 1.35, 2.0):
            thread(m, [on_rings(coat, a * way, z) for z in (0.8, 0.64, 0.5, 0.38)], (0.003, 0.007, 0.007, 0.003), ICE_DARK, skirt, 7)
    shirt = [(0.84, 0.22, 0.19), (0.94, 0.215, 0.185), (1.08, 0.25, 0.205), (1.2, 0.235, 0.18), (1.28, 0.12, 0.11)]
    for z in (0.94, 1.0):
        m.plate([(-0.05, 0.0), (0, 0.018), (0.05, 0.0), (0, -0.018)], 0.016, SILVER, at=on_rings(shirt, 0, z, 0.004), weights=trunk, shell=False)
        m.ball(on_rings(shirt, 0, z, 0.014), (0.012, 0.008, 0.012), CRYSTAL, rows=5, sides=6, weights=trunk, shell=False)
    # Belt: buckle of ice, icicles that hang, a pouch, a horn.
    hips = {"Hips": 1}
    m.plate(circle(0.05, 6)[:-1], 0.03, BRONZE, at=(0, -0.212, 0.88), weights=hips)
    m.plate(circle(0.028, 6)[:-1], 0.03, CRYSTAL_TIP, at=(0, -0.224, 0.88), weights=hips, shell=False)
    for a, long in ((0.5, 0.12), (0.68, 0.17), (0.86, 0.1), (-0.62, 0.13), (-0.8, 0.09)):
        x, y, _ = around(a, 0.235, 0, 0.9)
        m.tendril([(x, y, 0.86), (x * 1.04, y * 1.04, 0.86 - long * 0.5), (x * 1.06, y * 1.06, 0.86 - long)], (0.016, 0.017, 0.0), CRYSTAL, sides=5, weights=hips, smooth=False)
    m.box((-0.215, 0.0, 0.8), (0.075, 0.095, 0.1), LEATHER, bevel=0.02, weights=hips)
    m.box((-0.222, 0.0, 0.832), (0.083, 0.103, 0.038), linear("8a5a35"), bevel=0.012, weights=hips, shell=False)
    m.ball((-0.262, 0.0, 0.815), (0.012, 0.014, 0.014), BRONZE, rows=4, sides=6, weights=hips, shell=False)
    for side, way in SIDES:
        x = 0.12 * way
        for z, r in ((0.15, 0.093), (0.21, 0.098)):
            m.loft([(z - 0.014, r, r + 0.008, x, 0), (z + 0.014, r, r + 0.008, x, 0)], LEATHER, sides=12, weights={side + "LowerLeg": 1}, smooth=False, shell=False)
            m.box((x, -r - 0.012, z), (0.045, 0.018, 0.042), BRONZE, bevel=0.006, weights={side + "LowerLeg": 1}, shell=False)
        # Sleeves: a braid where the colors meet, folds, a row of stitches.
        m.tendril([(0.46 * way, math.cos(a) * 0.108, 1.2 + math.sin(a) * 0.108) for a in (math.tau * i / 12 for i in range(13))], [0.01] * 13, FROST, sides=5, weights=arm(side), shell=False, vary=0)
        for q, r, a in ((0.36, 0.108, 0.5), (0.39, 0.104, -0.6), (0.34, 0.114, 1.7), (0.41, 0.103, 2.7)):
            thread(m, [(q * way, math.cos(a + d) * r, 1.2 + math.sin(a + d) * r) for d in (-0.55, 0, 0.55)], (0.0, 0.009, 0.0), ICE_DEEP, arm(side), 5, 4)
        for i in range(6):
            a = math.tau * i / 6
            thread(m, [(q * way, math.cos(a) * r, 1.2 + math.sin(a) * r) for q, r in ((0.485, 0.11), (0.52, 0.115), (0.555, 0.12))], (0.007, 0.006, 0.0), ICE, {side + "LowerArm": 1}, 3, 4)
        # More crystals on the shoulder, small ones around the large.
        for q, y, high, lean, r in ((0.16, -0.02, 0.13, 0.1, 0.03), (0.24, -0.06, 0.17, 0.4, 0.034), (0.25, 0.13, 0.12, 0.5, 0.03), (0.34, -0.03, 0.13, 0.95, 0.03)):
            m.tube((q * way, y, 1.33 + high * 0.3), r, 0.0, high, CRYSTAL_TIP, sides=5, turn=(y * 2, lean * way, 0), weights={side + "UpperArm": 1})
    beard(m)
    return m.build()


def beard(m):
    """A short frosted mass under the moustache, then three clean braids held by rings of frosted silver."""
    neck = 1.32
    sway = chain(["Head", "beard_1", "beard_2"], (-1.33, -1.2), lambda at: -at.z, 0.07)
    deep = linear("9cc6df")

    def lock(path, r, rows=6, sides=6, weights=sway):
        path = [(x, y, z + neck) for x, y, z in path]
        points, thick = strand(path, (r * 0.7, r, r * 0.8, r * 0.4, 0.0), rows)
        m.tendril(points, thick, shades(path, deep, FROST, FROST, linear("c8ecfb")), sides=sides, weights=weights, soft=True, vary=0)
    # Short beard that covers the chin and feeds the braids.
    for i in range(7):
        x = (i - 3) / 3
        lock([(x * 0.13, -0.175 + abs(x) * 0.04, 0.12), (x * 0.15, -0.22 + abs(x) * 0.05, 0.05), (x * 0.12, -0.245 + abs(x) * 0.04, -0.01), (x * 0.09, -0.25 + abs(x) * 0.04, -0.05)], 0.044)
    # Braids: beads that cross, two silver rings, a tuft at the end.
    for x, count in ((-0.105, 6), (0.0, 9), (0.105, 6)):
        for i in range(count):
            z = -0.02 - i * 0.036
            m.ball((x + (0.01 if i % 2 else -0.01), -0.255 - i * 0.003, z + neck), (0.022, 0.021, 0.025), FROST if i % 2 else linear("bcd9ea"), rows=5, sides=6,
                   weights=sway, turn=(0, 0.6 if i % 2 else -0.6, 0), vary=0)
        for k in (2, count - 1):
            z = -0.02 - (k + 0.5) * 0.036 + neck
            m.loft([(z - 0.013, 0.026, 0.026, x, -0.258 - k * 0.003), (z + 0.013, 0.026, 0.026, x, -0.258 - k * 0.003)], SILVER, sides=8, weights=sway, smooth=False)
        end = -0.02 - count * 0.036
        lock([(x, -0.26 - count * 0.003, end), (x * 1.05, -0.262 - count * 0.003, end - 0.04), (x * 0.95, -0.26 - count * 0.003, end - 0.085)], 0.026, 4, 6)
    for way in (-1, 1):
        lock([(0.0, -0.215, 0.135), (0.06 * way, -0.245, 0.132), (0.125 * way, -0.23, 0.09), (0.165 * way, -0.215, 0.05), (0.175 * way, -0.225, 0.09)], 0.032, 8, 6, {"Head": 1})


def ice_hood():
    m = Model("acc_ice_hood", 11, outline=0.015)
    m.loft([(0.0, 0.2, 0.17, 0, 0.06), (0.1, 0.24, 0.21, 0, 0.04), (0.22, 0.25, 0.225, 0, 0.03), (0.33, 0.22, 0.2, 0, 0.04), (0.42, 0.14, 0.13, 0, 0.07), (0.46, 0.03, 0.03, 0, 0.1)],
           ICE_DEEP, sides=16)
    for i in range(17):
        a = math.tau * i / 17
        fur(m, (math.sin(a) * 0.188, -0.15, 0.19 + math.cos(a) * 0.203), (math.sin(a) * 0.8, -0.35, math.cos(a) * 0.8), 0.07, 0.05, FUR if i % 3 else FUR_DARK, None)
    m.ball((0, -0.11, 0.19), (0.18, 0.1, 0.19), linear("05090f"), rows=8, sides=12, smooth=True)
    for way in (-1, 1):
        m.ball((0.072 * way, -0.205, 0.215), (0.036, 0.015, 0.026), linear("c8f3ff", alpha=0.0), rows=5, sides=8, shell=False)
        # Light of the eye: a blue ring, a spark. Bushy brow in three locks.
        m.ball((0.072 * way, -0.2, 0.215), (0.046, 0.012, 0.035), linear("2f7fb4", alpha=0.4), rows=5, sides=10, shell=False)
        for k, (low, high) in enumerate(((0.25, 0.268), (0.256, 0.284), (0.262, 0.298))):
            m.tendril([((0.024 + k * 0.022) * way, -0.212, low), ((0.07 + k * 0.022) * way, -0.222, high), ((0.12 + k * 0.016) * way, -0.195, high + 0.004)], (0.011, 0.018, 0.0), WHITE, sides=5, vary=0)
        # Antlers of ice.
        ice = lambda at: CRYSTAL if at.z < 0.6 else CRYSTAL_TIP
        m.tendril([(0.12 * way, 0.02, 0.36), (0.25 * way, 0.03, 0.45), (0.33 * way, 0.04, 0.6), (0.29 * way, 0.04, 0.8)], (0.045, 0.04, 0.032, 0.0), ice, sides=6, smooth=False)
        m.tendril([(0.24 * way, 0.03, 0.44), (0.36 * way, 0.0, 0.47), (0.45 * way, -0.02, 0.59)], (0.03, 0.028, 0.0), ice, sides=5, smooth=False)
        for path in ([(0.27 * way, 0.03, 0.48), (0.24 * way, -0.03, 0.56), (0.25 * way, -0.07, 0.65)], [(0.325 * way, 0.04, 0.64), (0.27 * way, 0.07, 0.7), (0.24 * way, 0.08, 0.78)]):
            m.tendril(path, (0.024, 0.02, 0.0), ice, sides=5, smooth=False)
        m.tendril([(0.32 * way, 0.04, 0.57), (0.4 * way, 0.07, 0.65), (0.42 * way, 0.08, 0.78)], (0.026, 0.023, 0.0), ice, sides=5, smooth=False)
    # Hood: seams and a braid behind the fur, a drop of ice on the forehead.
    rings = [(0.0, 0.2, 0.17, 0, 0.06), (0.1, 0.24, 0.21, 0, 0.04), (0.22, 0.25, 0.225, 0, 0.03), (0.33, 0.22, 0.2, 0, 0.04), (0.42, 0.14, 0.13, 0, 0.07), (0.46, 0.03, 0.03, 0, 0.1)]
    for a in (-2.3, -1.6, 1.6, 2.3, math.pi):
        thread(m, [on_rings(rings, a, z) for z in (0.02, 0.15, 0.28, 0.38, 0.45)], (0.005, 0.008, 0.008, 0.006, 0.002), ICE, None, 9)
    m.tendril([(0, -0.2, 0.41), (0, -0.228, 0.38), (0, -0.232, 0.345)], (0.012, 0.014, 0.0), CRYSTAL, sides=5, smooth=False)
    m.build()


def ice_staff():
    """Asymmetric spear of ice: thick shaft with glowing runes, a leather grip, a hooked crossguard of frosted silver, shards that float by the tip."""
    m = Model("acc_ice_staff", 12, outline=0.015)
    m.tendril([(0, 0.56, 0), (0, 0.0, 0), (0, -0.68, 0)], (0.036, 0.04, 0.044), ICE_DARK, sides=8)
    m.loft([(-0.13, 0.049, 0.049), (0.13, 0.049, 0.049)], LEATHER, sides=8, axis="y")
    for y in (-0.15, 0.15, 0.52):
        m.loft([(y - 0.022, 0.055, 0.055), (y + 0.022, 0.055, 0.055)], SILVER, sides=8, axis="y", smooth=False)
    m.tube((0, 0.62, 0), 0.0, 0.05, 0.14, CRYSTAL, sides=5, turn=(QUARTER, 0, 0))
    # Carved runes that glow: chevrons and diamonds, front and back.
    for i, y in enumerate((0.42, 0.29, -0.27, -0.4, -0.53)):
        for way in (-1, 1):
            z = 0.044 * way
            if i % 2:
                path = [(0, y - 0.035, z), (0.022, y, z), (0, y + 0.035, z), (-0.022, y, z), (0, y - 0.035, z)]
            else:
                path = [(-0.024, y + 0.02, z), (0, y - 0.02, z * 1.04), (0.024, y + 0.02, z)]
            thread(m, path, [0.007] * len(path), CRYSTAL, None, 2 * len(path), 4)
    m.loft([(-0.62, 0.055, 0.055), (-0.7, 0.09, 0.09), (-0.76, 0.06, 0.06)], SILVER, sides=8, axis="y", smooth=False)
    # Crossguard: short on the side of the blade, a hook that curls up on the other.
    m.plate([(0.07, 0.6), (0.13, 0.64), (0.07, 0.7), (-0.06, 0.71), (-0.19, 0.76), (-0.27, 0.88), (-0.3, 0.8), (-0.24, 0.68), (-0.13, 0.62), (-0.06, 0.6)], 0.045,
            SILVER, turn=(QUARTER, 0, 0), bevel=0.012)
    m.plate([(-0.24, 0.76), (-0.27, 0.82), (-0.255, 0.86), (-0.225, 0.8)], 0.05, CRYSTAL, turn=(QUARTER, 0, 0), shell=False)
    m.loft([(-0.72, 0.05, 0.05), (-0.86, 0.105, 0.09), (-1.0, 0.075, 0.065), (-1.24, 0.0, 0.0)], lambda at: CRYSTAL if at.y > -1.0 else CRYSTAL_TIP, sides=6, axis="y", smooth=False)
    # Blade of ice on one side, spike below.
    m.plate([(0.05, 0.72), (0.2, 0.66), (0.33, 0.74), (0.36, 0.9), (0.3, 1.05), (0.26, 0.9), (0.08, 0.9)], 0.05, CRYSTAL, turn=(QUARTER, 0, 0), bevel=0.016)
    m.tendril([(-0.05, -0.8, 0), (-0.16, -0.84, 0), (-0.28, -0.76, 0)], (0.05, 0.04, 0.0), CRYSTAL, sides=5, smooth=False)
    for i in range(6):
        a = math.tau * i / 6 + 0.3
        m.tendril([(math.cos(a) * 0.06, -0.72, math.sin(a) * 0.055), (math.cos(a) * 0.12, -0.82, math.sin(a) * 0.11), (math.cos(a) * 0.115, -0.9 - 0.05 * (i % 2), math.sin(a) * 0.105)], (0.02, 0.024, 0.0), CRYSTAL_TIP if i % 2 else CRYSTAL, sides=5, smooth=False)
    # Shards that float around the tip, touching nothing.
    for x, y, z, size, lean in ((0.2, -1.1, 0.06, 0.06, 0.4), (-0.17, -1.2, -0.05, 0.05, -0.5), (0.09, -1.36, -0.07, 0.04, 0.2), (-0.12, -0.98, 0.1, 0.035, -0.3)):
        m.loft([(-size, 0.0, 0.0), (0.0, size * 0.42, size * 0.34), (size * 1.2, 0.0, 0.0)], CRYSTAL_TIP, sides=4, axis="y", at=(x, y, z), turn=(0, 0, lean), smooth=False)
    m.build()


# --- Shade -----------------------------------------------------------------------------
def outfit_shade():
    """Tight and dark. The red scarf draws the line of every move."""
    m = Model("outfit_shade", 10, outline=0.013)
    boots(m, OBSIDIAN, STRAP, 0.4, 0.95)
    m.loft([(0.7, 0.155, 0.135), (0.8, 0.165, 0.14), (0.9, 0.138, 0.115), (1.02, 0.16, 0.13), (1.14, 0.19, 0.14), (1.23, 0.14, 0.11), (1.27, 0.08, 0.07)], NIGHT, weights=trunk)
    for way in (-1, 1):
        m.tendril([(0.15 * way, -0.1, 1.2), (0.04 * way, -0.152, 1.06), (-0.09 * way, -0.125, 0.9)], (0.02, 0.022, 0.02), STRAP, sides=5, flat=0.6, weights=trunk)
    belt(m, 0.84, 0.165, 0.142, STRAP, SILVER, 0.045)
    for angle, low, width in ((0.0, 0.46, 0.5), (1.5, 0.52, 0.7), (-1.5, 0.52, 0.7)):
        tail(m, angle, width, ((0.83, 0.165), (0.68, 0.2), (low, 0.24)), VEIL, tip=0.15)
    # Torn cape: folds, rags of different lengths, a crescent moon sewn on the back.
    ragged = (0.62, 0.8, 0.66, 0.86, 0.6, 0.78, 0.68, 0.9, 0.64, 0.82, 0.6, 0.76, 0.66)
    back = lambda u, v: ((u - 0.5) * (0.34 + 0.24 * v), 0.135 + 0.18 * v + (0.008 + 0.024 * v) * math.cos(u * 18.85) + 0.015 * math.cos(u * 6.28),
                         1.24 - v * (0.66 + (ragged[min(12, int(round(u * 12)))] - 0.66) * v ** 3))
    m.cloth(back, 12, 9, (0, 0.02, 0), lambda at: VEIL if at.z > 0.62 else NIGHT, weights=hanging_cape)
    outer = lambda u, v: tuple(Vector(back(u, v)) + Vector((0, 0.026, 0)))
    for edge in (0.03, 0.97):
        thread(m, [outer(edge, v) for v in (0.08, 0.35, 0.65, 0.95)], (0.007, 0.007), SHADE_PLATE, hanging_cape, 10)
    moon = circle(0.1, 14, 0.5, 5.8) + [(x * 0.78 + 0.028, z * 0.82) for x, z in circle(0.1, 10, 5.5, 0.8)]
    sew(m, outer, (0.48, 0.47), (0.46, 0.66), [moon], 0.009, SHADE_PLATE, hanging_cape)
    sew(m, outer, (0.53, 0.47), (0.46, 0.66), spokes(4, 0.0, 0.035), 0.009, MAGENTA, hanging_cape)
    for u in (0.2, 0.36, 0.64, 0.82):
        thread(m, [outer(u, 0.72), outer(u + 0.01, 0.8), outer(u, 0.88)], (0.0, 0.006, 0.0), SHADE_PLATE, hanging_cape, 4, 4)
    # Scarf: three folds around the neck, a knot behind, two long tails that fly on their own bones.
    chest = {"Chest": 1}
    m.loft([(1.2, 0.145, 0.13, 0, 0.0), (1.25, 0.18, 0.165, 0, -0.005), (1.31, 0.175, 0.165, 0, 0.0), (1.36, 0.13, 0.125, 0, 0.015)], BURGUNDY_DARK, sides=14, weights=chest)
    for k, (z, a0, b0, r, dip, color) in enumerate(((1.225, 0.165, 0.15, 0.028, 0.03, BURGUNDY), (1.272, 0.182, 0.17, 0.031, 0.045, BURGUNDY), (1.322, 0.168, 0.16, 0.028, 0.025, BURGUNDY))):
        loop = [(math.sin(a) * a0, -math.cos(a) * b0, z - dip * math.cos(a - 0.3 + k * 0.5)) for a in (math.tau * i / 18 for i in range(19))]
        m.tendril(loop, [r * (1.0 + 0.16 * math.sin(i * 1.7 + k)) for i in range(18)] + [r * (1.0 + 0.16 * math.sin(k))], color, sides=7, weights=chest)
    m.ball((0.01, 0.175, 1.29), (0.05, 0.045, 0.05), BURGUNDY, rows=6, sides=9, weights=chest)
    for x, side, z, color, bone in ((0.05, 0.13, 0.84, BURGUNDY, "l"), (-0.03, -0.1, 0.7, BURGUNDY_DARK, "r")):
        fly = chain(["Chest"] + ["scarf_%s%d" % (bone, i) for i in (1, 2, 3)], (0.24, 0.42, 0.6), lambda at: at.y, 0.08)
        place = lambda u, v, x=x, side=side, z=z: (x + side * v + (u - 0.5) * (0.07 + 0.13 * v), 0.17 + 0.62 * v - (0.05 * abs(u * 4 % 2 - 1) if v > 0.95 else 0.0),
                                                   1.3 - (1.3 - z) * v ** 1.4 + 0.05 * math.sin(v * 8) + (u - 0.5) * 0.07 + 0.014 * math.cos(u * 12.6) * (0.4 + v))
        path = [(0, 0.17, 0), (0, 0.79, 0)]
        m.cloth(place, 4, 12, (0, 0.01, 0.018), shades(path, color, color, color, BURGUNDY_DARK), weights=fly, soft=True)
        for v in (0.72, 0.8):
            thread(m, [tuple(Vector(place(u, v)) + Vector((0, 0.012, 0.024))) for u in (0.03, 0.27, 0.5, 0.73, 0.97)], (0.006, 0.006), linear("a32a45"), fly, 8, 4)
    for side, way in SIDES:
        m.loft(way_x([(0.13, 0.08, 0.08), (0.2, 0.092, 0.092), (0.32, 0.076, 0.074), (0.43, 0.064, 0.064), (0.54, 0.07, 0.068), (0.66, 0.054, 0.054)], way), OBSIDIAN, sides=10, axis="x",
               at=(0, 0, 1.2), weights=arm(side))
        m.loft(way_x([(0.5, 0.074, 0.074), (0.56, 0.082, 0.082), (0.65, 0.064, 0.064)], way), VEIL, sides=10, axis="x", at=(0, 0, 1.2), weights={side + "LowerArm": 1})
        for x in (0.51, 0.63):
            m.loft(way_x([(x - 0.012, 0.08, 0.08), (x + 0.012, 0.08, 0.08)], way), SHADE_PLATE, sides=10, axis="x", at=(0, 0, 1.2), weights={side + "LowerArm": 1}, smooth=False)
        m.tendril([(0.5 * way, 0.06, 1.2), (0.46 * way, 0.14, 1.2), (0.4 * way, 0.2, 1.2)], (0.035, 0.025, 0.0), SHADE_PLATE, sides=5, weights={side + "LowerArm": 1})
        fist(m, side, way, OBSIDIAN, 1.05, SILVER)
        m.loft([(0.38, 0.072, 0.078, 0.12 * way, 0), (0.56, 0.095, 0.1, 0.115 * way, 0), (0.74, 0.1, 0.12, 0.095 * way, 0)], OBSIDIAN, sides=10, weights=leg(side))
    # One shoulder only.
    for x, size in ((0.2, 1.0), (0.27, 0.8)):
        m.loft(way_x([(x - 0.07, 0.11 * size, 0.1 * size), (x, 0.13 * size, 0.125 * size), (x + 0.06, 0.1 * size, 0.1 * size)], 1), SHADE_PLATE, sides=8, axis="x", at=(0, 0, 1.215),
               weights={"LeftUpperArm": 1}, smooth=False)
    m.tendril([(0.2, 0, 1.31), (0.25, 0, 1.4), (0.35, 0.02, 1.46)], (0.04, 0.03, 0.0), BLADE, sides=5, weights={"LeftUpperArm": 1})
    # Leather of the chest: seams, small plates, the crossed straps with buckles and throwing knives.
    skin = [(0.7, 0.155, 0.135), (0.8, 0.165, 0.14), (0.9, 0.138, 0.115), (1.02, 0.16, 0.13), (1.14, 0.19, 0.14), (1.23, 0.14, 0.11), (1.27, 0.08, 0.07)]
    on = lambda a, z, out=0.004: on_rings(skin, a, z, out)
    m.plate([(0, 0.034), (0.03, 0), (0, -0.034), (-0.03, 0)], 0.02, BLADE, at=(0, -0.162, 1.035), weights=trunk)
    m.ball((0, -0.176, 1.035), (0.012, 0.008, 0.015), MAGENTA, rows=5, sides=6, weights=trunk, shell=False)
    # Two throwing pouches on the strap, neat and flat.
    for k in range(2):
        at = Vector((0.15, -0.112, 1.185)).lerp(Vector((0.055, -0.16, 1.085)), 0.2 + k * 0.55)
        m.box(tuple(at + Vector((0.0, -0.024, 0))), (0.046, 0.03, 0.052), STRAP, bevel=0.01, turn=(0, 0.75, 0), weights=trunk)
        m.box(tuple(at + Vector((0.0, -0.028, 0.02))), (0.05, 0.034, 0.018), SHADE_PLATE, bevel=0.006, turn=(0, 0.75, 0), weights=trunk, shell=False)
        m.ball(tuple(at + Vector((0.0, -0.045, 0.02))), (0.007, 0.005, 0.007), SILVER, rows=4, sides=6, weights=trunk, shell=False)
    # Pouches and buckle of the belt; knives on the thigh.
    hips = {"Hips": 1}
    for x, y, turn in ((-0.115, -0.125, -0.75), (-0.165, -0.04, -1.35)):
        m.box((x, y, 0.79), (0.06, 0.045, 0.075), VEIL, bevel=0.014, turn=(0, 0, turn), weights=hips)
        m.box((x * 1.03, y * 1.03, 0.815), (0.066, 0.051, 0.03), SHADE_PLATE, bevel=0.01, turn=(0, 0, turn), weights=hips, shell=False)
    m.ball((0, -0.168, 0.84), (0.016, 0.01, 0.016), MAGENTA, rows=5, sides=8, weights=hips, shell=False)
    for side, way in SIDES:
        x = 0.12 * way
        shin, thigh, lower, upper = {side + "LowerLeg": 1}, {side + "UpperLeg": 1}, {side + "LowerArm": 1}, {side + "UpperArm": 1}
        for z, r in ((0.18, 0.08), (0.29, 0.084)):
            m.loft([(z - 0.016, r, r + 0.008, x, 0), (z + 0.016, r, r + 0.008, x, 0)], STRAP, sides=12, weights=shin, smooth=False)
            m.box((x + 0.03 * way, -r - 0.006, z), (0.03, 0.014, 0.034), SILVER, bevel=0.005, weights=shin, shell=False)
        m.plate([(0, 0.045), (0.032, 0.012), (0.024, -0.04), (0, -0.055), (-0.024, -0.04), (-0.032, 0.012)], 0.024, STRAP, at=(x, -0.1, 0.36), bevel=0.008, weights=shin)
        m.plate([(0, 0.06), (0.04, 0.02), (0.028, -0.05), (0, -0.075), (-0.028, -0.05), (-0.04, 0.02)], 0.03, SHADE_PLATE, at=(x, -0.098, 0.43), bevel=0.01, weights=shin)
        m.loft([(0.555, 0.101, 0.107, 0.116 * way, 0), (0.58, 0.102, 0.109, 0.115 * way, 0)], SHADE_PLATE, sides=12, weights=leg(side), smooth=False, shell=False)
        # Bracer: a blade guard, laces; folds at the elbow; plates on the fingers.
        m.plate([(-0.07, 0.0), (-0.03, 0.03), (0.07, 0.02), (0.1, 0.0), (0.07, -0.02), (-0.03, -0.03)], 0.018, SHADE_PLATE, at=(0.57 * way, 0, 1.288), turn=(QUARTER, 0, 0 if way > 0 else math.pi), bevel=0.006, weights=lower)
        for q, r, a in ((0.37, 0.076, 0.5), (0.4, 0.072, -0.7), (0.35, 0.08, 1.8), (0.39, 0.073, 2.8)):
            thread(m, [(q * way, math.cos(a + d) * r, 1.2 + math.sin(a + d) * r) for d in (-0.6, 0, 0.6)], (0.0, 0.007, 0.0), VEIL, arm(side), 5, 4)
        m.tendril([(0.24 * way, math.cos(a) * 0.091, 1.2 + math.sin(a) * 0.091) for a in (math.tau * i / 12 for i in range(13))], [0.008] * 13, SHADE_PLATE, sides=5, weights=upper, shell=False, vary=0)
    # A silver edge on the covered shoulder.
    m.tendril([(0.255, math.cos(a) * 0.106, 1.215 + math.sin(a) * 0.106) for a in (math.pi * i / 10 for i in range(11))], [0.008] * 11, SILVER, sides=5, weights={"LeftUpperArm": 1}, shell=False, vary=0)
    return m.build()


def hood():
    m = Model("acc_hood", 13, outline=0.013)
    m.loft([(-0.02, 0.17, 0.15, 0, 0.05), (0.08, 0.215, 0.195, 0, 0.035), (0.2, 0.232, 0.215, 0, 0.02), (0.31, 0.205, 0.2, 0, 0.03), (0.4, 0.135, 0.15, 0, 0.07), (0.46, 0.05, 0.08, 0, 0.13)],
           NIGHT, sides=14)
    m.tendril([(0, 0.06, 0.38), (0, 0.18, 0.45), (0, 0.32, 0.44), (0, 0.42, 0.34)], (0.13, 0.095, 0.055, 0.0), NIGHT, sides=9)
    # Beak of the hood over the eyes.
    m.tendril([(0, -0.1, 0.39), (0, -0.2, 0.34), (0, -0.28, 0.25)], (0.13, 0.085, 0.0), NIGHT, sides=8, flat=0.5)
    m.tendril([(-0.19, -0.1, 0.12), (-0.165, -0.17, 0.27), (0, -0.215, 0.35), (0.165, -0.17, 0.27), (0.19, -0.1, 0.12)], (0.015, 0.022, 0.02, 0.022, 0.015), VIOLET, sides=6)
    m.ball((0, -0.1, 0.17), (0.175, 0.105, 0.18), linear("040207"), rows=8, sides=12, smooth=True)
    for way in (-1, 1):
        m.tendril([(0.03 * way, -0.208, 0.2), (0.075 * way, -0.207, 0.218), (0.13 * way, -0.17, 0.25)], (0.008, 0.022, 0.0), linear("ff6ae0", alpha=0.0), sides=6, shell=False)
    m.loft([(0.0, 0.1, 0.06, 0, -0.1), (0.07, 0.165, 0.1, 0, -0.115), (0.145, 0.16, 0.09, 0, -0.125), (0.165, 0.02, 0.03, 0, -0.2)], VEIL, sides=12)
    # Seams of the hood, a second edge, stitches of light; folds of the mask.
    rings = [(-0.02, 0.17, 0.15, 0, 0.05), (0.08, 0.215, 0.195, 0, 0.035), (0.2, 0.232, 0.215, 0, 0.02), (0.31, 0.205, 0.2, 0, 0.03), (0.4, 0.135, 0.15, 0, 0.07), (0.46, 0.05, 0.08, 0, 0.13)]
    for a in (-2.2, -1.35, 1.35, 2.2):
        thread(m, [on_rings(rings, a, z) for z in (0.0, 0.1, 0.2, 0.3, 0.39)], (0.004, 0.007, 0.007, 0.006, 0.003), VEIL, None, 9)
    thread(m, [(0, -0.165, 0.425), (0, -0.06, 0.475), (0, 0.06, 0.505), (0, 0.18, 0.502), (0, 0.32, 0.472), (0, 0.415, 0.345)], (0.003, 0.009, 0.01, 0.009, 0.007, 0.0), VIOLET, None, 12)
    for way in (-1, 1):
        thread(m, [(0.205 * way, -0.07, 0.1), (0.192 * way, -0.13, 0.26), (0.11 * way, -0.2, 0.34)], (0.004, 0.007, 0.004), VEIL, None, 7)
        for t in (0.15, 0.35, 0.55, 0.75):
            at = Vector((0.2 * way, -0.1, 0.13)).lerp(Vector((0.14 * way, -0.195, 0.31)), t)
            m.ball(tuple(at + Vector((0, -0.012, 0))), (0.006, 0.006, 0.006), MAGENTA, rows=4, sides=5, shell=False)
        # The light of the eye leaves a trail.
        m.tendril([(0.12 * way, -0.192, 0.246), (0.165 * way, -0.172, 0.272), (0.205 * way, -0.13, 0.325)], (0.009, 0.006, 0.0), linear("ff4fd0", alpha=0.1), sides=5, shell=False)
        thread(m, [(0.0, -0.232, 0.115), (0.07 * way, -0.222, 0.105), (0.14 * way, -0.175, 0.12)], (0.004, 0.007, 0.0), VIOLET, None, 6, 4)
        thread(m, [(0.0, -0.228, 0.065), (0.07 * way, -0.212, 0.058), (0.13 * way, -0.165, 0.07)], (0.004, 0.006, 0.0), NIGHT, None, 6, 4)
    thread(m, [(0, -0.22, 0.15), (0, -0.233, 0.1), (0, -0.205, 0.03)], (0.004, 0.007, 0.004), VIOLET, None, 6, 4)
    m.build()


def daggers():
    """Curved blades of obsidian steel, an edge of magenta light, smoke that trails from the guard."""
    steel, wisp = linear("2b2834"), linear("6a4a9a", alpha=0.55)
    for name, seed, way in (("acc_dagger_r", 14, -1), ("acc_dagger_l", 15, 1)):
        m = Model(name, seed, outline=0.011)
        m.tendril([(0, 0.11, 0), (0, 0, 0), (0, -0.09, 0)], (0.021, 0.025, 0.023), STRAP, sides=7)
        for y in (0.06, -0.02):
            m.loft([(y - 0.012, 0.028, 0.028), (y + 0.012, 0.028, 0.028)], SILVER, sides=7, axis="y", smooth=False)
        m.ball((0, 0.13, 0), (0.028, 0.03, 0.028), SILVER, rows=5, sides=7)
        m.tendril([(-0.075 * way, -0.08, 0), (0, -0.105, 0), (0.09 * way, -0.085, 0), (0.12 * way, -0.05, 0)], (0.012, 0.028, 0.02, 0.0), SILVER, sides=6)
        blade = ((-0.03, 0.1), (0.035, 0.1), (0.072, 0.24), (0.078, 0.38), (0.045, 0.52), (-0.05, 0.66), (-0.004, 0.5), (0.008, 0.37), (-0.002, 0.23))
        m.plate([(x * way, z) for x, z in blade], 0.034, steel, turn=(QUARTER, 0, 0), bevel=0.01)
        edge = ((0.05, 0.16), (0.08, 0.24), (0.086, 0.38), (0.052, 0.525), (-0.052, 0.672), (0.03, 0.51), (0.062, 0.38), (0.058, 0.25))
        m.plate([(x * way, z) for x, z in edge], 0.016, MAGENTA, turn=(QUARTER, 0, 0), shell=False)
        for z in (-1, 1):
            thread(m, [(0.01 * way, -0.15, 0.016 * z), (0.03 * way, -0.3, 0.016 * z), (0.012 * way, -0.45, 0.014 * z)], (0.0, 0.005, 0.0), MAGENTA, None, 6, 4)
        # Wisps of shadow that curl back from the guard.
        for k, lean in enumerate((0.04, -0.035, 0.0)):
            m.tendril([(lean * way, -0.1, 0.01 * k), (lean * 2 * way, -0.04, 0.03 - 0.02 * k), (lean * 1.2 * way + 0.03, 0.04, 0.05 - 0.03 * k), (lean * 2.4 * way, 0.12, 0.04 - 0.04 * k)],
                      (0.006, 0.014, 0.01, 0.0), wisp, sides=5, shell=False)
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
    belt(m, 0.83, 0.212, 0.185, DARK_LEATHER, GOLD, 0.07)
    # The chain of Chain Hook, in a loop on the right hip.
    for i in range(9):
        t = i / 8
        at = around(-0.35 - 1.15 * t, 0.29, 0.81 - 0.2 * math.sin(math.pi * t), 0.92)
        flat = i % 2
        m.tendril([(math.cos(a) * 0.042, math.sin(a) * 0.028 * flat, math.sin(a) * 0.028 * (1 - flat)) for a in (math.tau * k / 6 for k in range(7))], [0.012] * 7, STEEL_DARK,
                  sides=4, at=at, turn=(0, 0.9 * math.cos(math.pi * t), -0.35 - 1.15 * t), weights={"Hips": 1}, shell=False)
    tabard = lambda u, v: ((u - 0.5) * (0.19 + 0.04 * v), -0.195 - 0.05 * v - 0.008 * math.cos(u * 19), 0.81 - v * (0.44 - 0.08 * abs(u - 0.5) * 2))
    m.cloth(tabard, 6, 6, (0, 0.025, 0), CREAM, weights=front_cloth)
    over = lambda u, v: tuple(Vector(tabard(u, v)) + Vector((0, -0.006, 0)))
    for edge in (0.05, 0.95):
        thread(m, [over(edge, v) for v in (0.12, 0.4, 0.7, 0.97)], (0.008, 0.008), GOLD, front_cloth)
    thread(m, [over(u, 0.97) for u in (0.05, 0.27, 0.5, 0.73, 0.95)], (0.009, 0.009), GOLD, front_cloth)
    for i in range(9):
        u = 0.06 + 0.88 * i / 8
        end = tabard(u, 1.0)
        m.tendril([end, (end[0], end[1] + 0.004, end[2] - 0.035)], (0.009, 0.006), GOLD_DARK, sides=4, weights=front_cloth, shell=False)
    # A sun rune etched on the tabard, above the gold diamond.
    sew(m, over, (0.5, 0.34), (0.21, 0.44), [circle(0.032, 12)] + spokes(8, 0.045, 0.07), 0.006, GOLD_DARK, front_cloth)
    m.plate([(0, 0.09), (0.045, 0), (0, -0.09), (-0.045, 0)], 0.02, GOLD, at=(0, -0.236, 0.6), turn=(0.12, 0, 0), weights=front_cloth)
    m.ball((0, -0.252, 0.6), (0.016, 0.01, 0.03), SUN, rows=5, sides=8, weights=front_cloth, shell=False, smooth=True)
    # Cape with deep folds, a gold hem and the sun sewn on the back.
    back = lambda u, v: ((u - 0.5) * (0.4 + 0.24 * v), 0.2 + 0.16 * v + (0.012 + 0.028 * v) * math.cos(u * 18.85) + 0.02 * math.cos(u * 6.28), 1.22 - v * (0.88 + 0.02 * math.cos(u * 18.85)))
    m.cloth(back, 24, 9, (0, 0.022, 0), lambda at: GOLD if at.z < 0.44 else CREAM, weights=hanging_cape)
    outer = lambda u, v: tuple(Vector(back(u, v)) + Vector((0, 0.029, 0)))
    for edge in (0.03, 0.97):
        thread(m, [outer(edge, v) for v in (0.04, 0.3, 0.6, 0.86)], (0.009, 0.009), GOLD, hanging_cape, 10)
    thread(m, [outer(i / 20, 0.83) for i in range(21)], (0.006, 0.006), GOLD_DARK, hanging_cape, 40, 4)
    size = (0.52, 0.88)
    sew(m, outer, (0.5, 0.42), size, [circle(0.062, 16), circle(0.045, 12)], 0.008, GOLD, hanging_cape)
    sew(m, outer, (0.5, 0.42), size, spokes(8, 0.078, 0.15), 0.013, GOLD, hanging_cape)
    sew(m, outer, (0.5, 0.42), size, spokes(8, 0.078, 0.11, math.tau / 16), 0.009, GOLD_DARK, hanging_cape)
    for way in (-1, 1):
        m.ball((0.185 * way, 0.2, 1.235), (0.034, 0.026, 0.034), GOLD, rows=6, sides=10, weights={"Chest": 1})
        m.ball((0.185 * way, 0.224, 1.238), (0.015, 0.01, 0.015), SUN, rows=5, sides=8, weights={"Chest": 1}, shell=False)
    m.loft([(1.22, 0.19, 0.165), (1.3, 0.16, 0.15), (1.37, 0.185, 0.175), (1.38, 0.17, 0.16), (1.3, 0.12, 0.11)], STEEL_DARK, weights={"Chest": 1})
    m.loft([(1.355, 0.188, 0.178), (1.385, 0.192, 0.182)], GOLD, weights={"Chest": 1}, smooth=False)
    for side, way in SIDES:
        m.loft(way_x([(0.15, 0.1, 0.1), (0.25, 0.11, 0.11), (0.42, 0.085, 0.085)], way), STEEL_DARK, sides=10, axis="x", at=(0, 0, 1.2), weights=arm(side))
        m.loft(way_x([(0.45, 0.095, 0.095), (0.54, 0.115, 0.115), (0.65, 0.12, 0.12), (0.67, 0.1, 0.1)], way), STEEL, sides=12, axis="x", power=2.6, at=(0, 0, 1.2),
               weights={side + "LowerArm": 1})
        m.loft(way_x([(0.62, 0.128, 0.128), (0.655, 0.128, 0.128)], way), GOLD, sides=12, axis="x", power=2.6, at=(0, 0, 1.2), weights={side + "LowerArm": 1}, smooth=False)
        m.ball((0.44 * way, 0.03, 1.2), (0.085, 0.1, 0.095), GOLD, rows=6, sides=8, weights={side + "LowerArm": 1})
        fist(m, side, way, STEEL_DARK, 1.35, GOLD)
        # Shoulder: three plates one over the other, gold edges.
        for i, (x, z, size) in enumerate(((0.37, 1.2, 0.155), (0.3, 1.235, 0.185), (0.21, 1.27, 0.2))):
            m.loft(way_x([(x + size * 0.55, size * 0.62, size * 0.5), (x + size * 0.42, size * 0.98, size * 0.86), (x, size * 1.08, size * 0.95), (x - size * 0.5, size * 0.8, size * 0.65)], way),
                   STEEL if i % 2 == 0 else STEEL_LIGHT, sides=12, axis="x", at=(0, 0, z), weights={side + "UpperArm": 1})
            m.loft(way_x([(x + size * 0.36, size * 1.05, size * 0.94), (x + size * 0.5, size * 1.0, size * 0.88)], way), GOLD, sides=12, axis="x", at=(0, 0, z), weights={side + "UpperArm": 1}, smooth=False)
    # Breastplate: engraved lines, rivets along the edges, a ring of gold around the sun, plates of the belly.
    chest = [(0.94, 0.21, 0.18), (1.04, 0.255, 0.215, 0, -0.01), (1.15, 0.275, 0.215, 0, -0.01), (1.24, 0.22, 0.17), (1.3, 0.13, 0.12)]
    on = lambda angle, z, out=0.004: on_rings(chest, angle, z, out, 2.7)
    steady = {"Chest": 1}
    thread(m, [(x, y - 0.232 + abs(z) * 0.12, z + 1.17) for x, z in circle(0.084, 16) for y in (0,)], (0.007, 0.007), GOLD, steady, 24)
    for way in (-1, 1):
        thread(m, [on(0.28 * way, 1.02), on(0.62 * way, 1.07), on(0.95 * way, 1.16), on(0.8 * way, 1.23)], (0.003, 0.006, 0.006, 0.003), STEEL_DARK, steady, 9)
        thread(m, [on(0.45 * way, 0.99), on(0.85 * way, 1.04), on(1.25 * way, 1.13)], (0.003, 0.006, 0.003), STEEL_LIGHT, steady, 7)
        studs(m, [on(a * way, 0.975, 0.002) for a in (0.2, 0.5, 0.8, 1.1, 1.4, 1.75, 2.1)], 0.009, GOLD_DARK, steady)
        thread(m, [(0.02 * way, -0.172, 0.91), (0.1 * way, -0.163, 0.9), (0.172 * way, -0.1, 0.915)], (0.006, 0.007, 0.004), STEEL_LIGHT, trunk, 6)
        # Leather straps over the shoulder blades.
        m.box((0.2 * way, -0.135, 1.215), (0.04, 0.03, 0.05), DARK_LEATHER, bevel=0.008, turn=(0.3, 0, 0.4 * way), weights=steady, shell=False)
    m.box((0, -0.2, 0.83), (0.075, 0.025, 0.085), GOLD, bevel=0.012, weights={"Hips": 1})
    m.plate([(math.sin(math.tau * i / 16) * (0.032 if i % 2 == 0 else 0.018), math.cos(math.tau * i / 16) * (0.032 if i % 2 == 0 else 0.018)) for i in range(16)], 0.012, SUN, at=(0, -0.218, 0.83), weights={"Hips": 1}, shell=False)
    studs(m, [on_rings([(0.8, 0.212, 0.185), (0.86, 0.212, 0.185)], a * w, 0.83, 0.008) for a in (0.42, 0.66, 0.9, 1.15, 1.4) for w in (-1, 1)], 0.009, GOLD, {"Hips": 1})
    # Pouch on the left hip.
    m.box((0.2, 0.1, 0.77), (0.07, 0.085, 0.09), DARK_LEATHER, bevel=0.018, turn=(0, 0, 0.3), weights={"Hips": 1})
    m.box((0.206, 0.102, 0.8), (0.078, 0.093, 0.035), linear("8a5a35"), bevel=0.012, turn=(0, 0, 0.3), weights={"Hips": 1}, shell=False)
    for side, way in SIDES:
        x = 0.13 * way
        shin, upper, lower = {side + "LowerLeg": 1}, {side + "UpperArm": 1}, {side + "LowerArm": 1}
        # Greaves: a ridge in the middle, bands, rivets; a small sun on the knee; laces on the shoe.
        m.tendril([(x, -0.1, 0.16), (x, -0.124, 0.25), (x, -0.126, 0.32)], (0.01, 0.018, 0.012), STEEL_LIGHT, sides=5, weights=shin, shell=False)
        for z, r in ((0.17, 0.097), (0.25, 0.108)):
            m.loft([(z - 0.008, r, r + 0.01, x, 0), (z + 0.008, r, r + 0.01, x, 0)], GOLD_DARK, sides=12, power=2.6, weights=shin, smooth=False, shell=False)
        studs(m, [(x + dx, -0.118, 0.35) for dx in (-0.08, 0.08)], 0.011, GOLD_DARK, shin)
        m.ball((x, -0.158, 0.425), (0.026, 0.012, 0.026), SUN, rows=5, sides=10, weights=shin, shell=False, smooth=True)
        for dx in (-0.04, 0.0, 0.04):
            thread(m, [(x + dx, -0.158, 0.455), (x + dx * 1.2, -0.156, 0.5 - abs(dx) * 0.6)], (0.008, 0.0), GOLD_DARK, shin, 3)
        for i, y in enumerate((-0.1, -0.15, -0.2)):
            thread(m, [(x - 0.09 + 0.01 * i, y, 0.075 - 0.01 * i), (x, y - 0.015, 0.122 - 0.022 * i), (x + 0.09 - 0.01 * i, y, 0.075 - 0.01 * i)], (0.005, 0.008, 0.005), STEEL, {side + "Foot": 1}, 6)
        # Gold edge and rivets of the plates over the thigh.
        for z in (0.75, 0.64):
            edge = lambda u, out, z=z: (math.sin((u - 0.5) * 2.2 + 0.9) * (0.262 + out) * way, -math.cos((u - 0.5) * 2.2 + 0.9) * (0.226 + out), z - 0.085)
            thread(m, [edge(u, 0.0) for u in (0, 0.2, 0.4, 0.6, 0.8, 1.0)], (0.01, 0.01), GOLD, skirt, 10)
            studs(m, [tuple(Vector(edge(u, -0.012)) + Vector((0, 0, 0.04))) for u in (0.12, 0.37, 0.63, 0.88)], 0.009, GOLD_DARK, skirt)
        # Rings of mail between the plates of the arm; laced bracer with a ridge.
        for i in range(3):
            at = 0.38 + i * 0.022
            m.tendril([(at * way, math.cos(a) * (0.096 - i * 0.002), 1.2 + math.sin(a) * (0.096 - i * 0.002)) for a in (math.tau * k / 12 for k in range(13))], [0.008] * 13, STEEL if i % 2 else STEEL_LIGHT, sides=4, weights=arm(side), shell=False, vary=0)
        for a in (0.4, 1.57, 2.74, 4.71):
            thread(m, [(q * way, math.cos(a) * r, 1.2 + math.sin(a) * r) for q, r in ((0.5, 0.108), (0.56, 0.121), (0.61, 0.123))], (0.004, 0.009, 0.004), STEEL_LIGHT, lower, 5)
        studs(m, [(0.638 * way, math.cos(a) * 0.132, 1.2 + math.sin(a) * 0.132) for a in (math.tau * i / 8 for i in range(8))], 0.009, GOLD_DARK, lower)
        m.ball((0.44 * way, 0.125, 1.2), (0.03, 0.016, 0.03), SUN, rows=5, sides=8, weights=lower, shell=False, smooth=True)
        # Shoulder: rivets, and an engraved flame of the sun on the largest plate.
        for q, z, size in ((0.37, 1.2, 0.155), (0.3, 1.235, 0.185)):
            studs(m, [((q + size * 0.22) * way, math.cos(a) * size * 1.07, z + math.sin(a) * size * 0.95) for a in (0.25, 0.8, 1.35, 1.8, 2.35, 2.9)], 0.01, GOLD_DARK, upper)
        for lean in (-0.55, 0.0, 0.55):
            spot = lambda q, r, a=lean: (q * way, math.sin(a) * r * 1.1, 1.27 + math.cos(a) * r)
            thread(m, [spot(0.15, 0.172), spot(0.2, 0.193), spot(0.24, 0.19)], (0.0, 0.011, 0.004), GOLD, upper, 5)
    return m.build()


def helmet():
    m = Model("acc_helmet", 6, outline=0.015)
    m.loft([(0.0, 0.175, 0.175, 0, 0.0), (0.06, 0.215, 0.215), (0.2, 0.232, 0.228), (0.31, 0.215, 0.21), (0.39, 0.15, 0.15), (0.43, 0.04, 0.04)], STEEL, sides=16)
    # Visor that comes to a point, with a slit and breaths.
    m.loft([(0.015, 0.165, 0.11, 0, -0.1), (0.09, 0.2, 0.15, 0, -0.1), (0.17, 0.205, 0.15, 0, -0.095)], STEEL_LIGHT, sides=12)
    m.loft([(0.175, 0.222, 0.13, 0, -0.105), (0.225, 0.222, 0.13, 0, -0.105)], linear("14110f"), sides=14, smooth=False)
    for way in (-1, 1):
        m.ball((0.075 * way, -0.225, 0.2), (0.05, 0.015, 0.016), linear("ffb347", alpha=0.0), rows=4, sides=8, shell=False)
        # Two clean breathing slits under the visor's point.
        for z in (0.11, 0.075):
            m.box((0.075 * way, -0.233, z), (0.075, 0.03, 0.012), DARK, bevel=0.0, shell=False, turn=(0, 0, 0.32 * way))
        # Wings of gold: five feathers with their quill, held by a round clasp.
        for i, (high, back, out) in enumerate(((0.55, 0.16, 0.29), (0.49, 0.22, 0.315), (0.42, 0.265, 0.325), (0.34, 0.29, 0.325), (0.26, 0.295, 0.315))):
            path = [(0.222 * way, -0.04 + i * 0.016, 0.27 - i * 0.03), (0.262 * way, 0.03 + i * 0.02, 0.32 - i * 0.04), (out * way, back * 0.72, (0.3 - i * 0.04) * 0.35 + high * 0.65), (out * 0.97 * way, back, high)]
            points, thick = strand(path, (0.03, 0.044, 0.034, 0.0), 7)
            m.tendril(points, thick, GOLD if i % 2 == 0 else GOLD_DARK, sides=6, flat=0.55)
            thread(m, [tuple(Vector(p) + Vector((0.022 * way, -0.008, 0))) for p in path[1:]], (0.006, 0.006, 0.0), SUN if i % 2 == 0 else GOLD, None, 5, 4)
        m.ball((0.232 * way, -0.035, 0.235), (0.026, 0.048, 0.048), GOLD, rows=6, sides=10)
        m.ball((0.252 * way, -0.037, 0.235), (0.014, 0.024, 0.024), SUN, rows=5, sides=8, shell=False)
        # Engraving of the dome, rivets of the visor, gold rim of the slit.
        dome = [(0.06, 0.215, 0.215), (0.2, 0.232, 0.228), (0.31, 0.215, 0.21), (0.39, 0.15, 0.15), (0.43, 0.04, 0.04)]
        for a in (0.55, 1.15, 1.9, 2.5):
            thread(m, [on_rings(dome, a * way, z, 0.003) for z in (0.25, 0.31, 0.36, 0.405)], (0.003, 0.006, 0.005, 0.002), STEEL_DARK, None, 7)
        visor = [(0.015, 0.165, 0.11, 0, -0.1), (0.09, 0.2, 0.15, 0, -0.1), (0.17, 0.205, 0.15, 0, -0.095)]
        studs(m, [on_rings(visor, a * way, z) for a, z in ((1.0, 0.14), (1.3, 0.14), (1.0, 0.06), (1.3, 0.06))], 0.009, GOLD_DARK)
        rim = [(0.17, 0.222, 0.13, 0, -0.105), (0.24, 0.222, 0.13, 0, -0.105)]
        for z in (0.172, 0.229):
            thread(m, [on_rings(rim, a * way, z, 0.004) for a in (0.06, 0.4, 0.8, 1.2, 1.55)], (0.008, 0.008), GOLD, None, 9)
    # Crest: one clean blade of gold from the chin to the neck, with a line of light on it.
    crest = [(0, -0.266, 0.05), (0, -0.266, 0.2), (0, -0.226, 0.33), (0, -0.12, 0.425), (0, 0.02, 0.455), (0, 0.15, 0.405), (0, 0.235, 0.26)]
    points, thick = strand(crest, (0.018, 0.024, 0.027, 0.03, 0.03, 0.026, 0.0), 16)
    m.tendril(points, thick, GOLD, sides=7)
    thread(m, [tuple(Vector(p) * 1.0 + Vector((0, -0.02 if i < 3 else 0.0, 0.0 if i < 2 else 0.024))) for i, p in enumerate(crest[1:6])], (0.0, 0.009, 0.009, 0.0), SUN, None, 12)
    m.loft([(0.0, 0.19, 0.19, 0, -0.005), (0.04, 0.215, 0.215, 0, -0.005)], GOLD, sides=16, smooth=False)
    m.build()


def hammer():
    """Sun-hammer: faceted steel head, a striking face, a rear pick, a golden sun crest on both sides, a dark leather grip."""
    m = Model("acc_hammer", 7, outline=0.015)
    m.tendril([(0, 0.32, 0), (0, 0.0, 0), (0, -0.52, 0)], (0.032, 0.036, 0.038), WOOD, sides=8)
    m.loft([(-0.14, 0.043, 0.043), (0.14, 0.043, 0.043)], DARK_LEATHER, sides=8, axis="y")
    for y in (-0.15, 0.15):
        m.loft([(y - 0.016, 0.048, 0.048), (y + 0.016, 0.048, 0.048)], GOLD_DARK, sides=8, axis="y", smooth=False)
    m.ball((0, 0.35, 0), (0.055, 0.055, 0.055), GOLD, rows=6, sides=8)
    head = dict(axis="x", at=(0, -0.62, 0), turn=(math.pi / 8, 0, 0), smooth=False)
    # Core block, then the striking face on one side, the pick on the other.
    m.loft([(-0.12, 0.13, 0.12), (-0.1, 0.15, 0.14), (0.1, 0.15, 0.14), (0.12, 0.13, 0.12)], STEEL, sides=8, **head)
    m.loft([(0.12, 0.14, 0.13), (0.15, 0.17, 0.16), (0.27, 0.17, 0.16), (0.3, 0.145, 0.135), (0.31, 0.12, 0.11)], STEEL_LIGHT, sides=8, **head)
    m.loft([(0.14, 0.178, 0.168), (0.17, 0.178, 0.168)], GOLD, sides=8, **head)
    m.loft([(-0.12, 0.1, 0.09), (-0.2, 0.075, 0.065), (-0.34, 0.03, 0.026), (-0.42, 0.0, 0.0)], STEEL_DARK, sides=4, **head)
    m.loft([(-0.13, 0.11, 0.1), (-0.155, 0.11, 0.1)], GOLD, sides=4, **head)
    m.loft([(-0.45, 0.05, 0.05), (-0.5, 0.062, 0.062)], GOLD, sides=8, axis="y", smooth=False)
    m.tube((0, -0.8, 0), 0.055, 0.0, 0.16, GOLD, sides=6, turn=(QUARTER, 0, 0))
    # Sun crest on both faces of the block: rays in two layers, a glowing heart.
    for way in (-1, 1):
        z = 0.145 * way
        m.plate([(math.cos(math.tau * i / 16) * (0.12 if i % 2 == 0 else 0.06), math.sin(math.tau * i / 16) * (0.12 if i % 2 == 0 else 0.06)) for i in range(16)], 0.03, GOLD,
                at=(0, -0.62, z), turn=(math.pi / 8, 0, 0))
        m.plate([(math.cos(math.tau * (i + 0.5) / 16) * (0.085 if i % 2 == 0 else 0.045), math.sin(math.tau * (i + 0.5) / 16) * (0.085 if i % 2 == 0 else 0.045)) for i in range(16)], 0.04,
                GOLD_DARK, at=(0, -0.62, z * 1.02), turn=(math.pi / 8, 0, 0), shell=False)
        m.ball((0, -0.62, z * 1.2), (0.035, 0.035, 0.022), SUN, rows=5, sides=10, shell=False, smooth=True)
    m.build()


def shield():
    """Its face looks away from the forearm: +X in the T-pose, left hand. Up is -Y."""
    m = Model("acc_shield", 8, outline=0.015)
    shape = [(-0.46, 0.0), (-0.42, 0.17), (-0.36, 0.29), (-0.1, 0.31), (0.16, 0.25), (0.36, 0.12), (0.46, 0.0)]
    shape = shape + [(x, -z) for x, z in shape[-2:0:-1]]
    side = (0, 0, QUARTER)
    grow = lambda s: [(x * s, z * s) for x, z in shape]
    m.plate(grow(1.0), 0.07, GOLD, at=(0.1, -0.02, 0), turn=side, bevel=0.02)
    rim = grow(0.935)
    studs(m, [(0.155, x - 0.02, z) for x, z in rim[1::3]], 0.016, BRONZE)
    m.plate(grow(0.87), 0.08, STEEL, at=(0.12, -0.02, 0), turn=side, bevel=0.015)
    m.plate(grow(0.6), 0.05, CREAM, at=(0.15, -0.02, 0), turn=side, bevel=0.015)
    rays = [(math.cos(math.tau * i / 16) * (0.2 if i % 2 == 0 else 0.1), math.sin(math.tau * i / 16) * (0.2 if i % 2 == 0 else 0.1)) for i in range(16)]
    m.plate(rays, 0.05, GOLD, at=(0.18, -0.05, 0), turn=side, bevel=0.01)
    back_rays = [(math.cos(math.tau * (i + 0.5) / 16) * (0.15 if i % 2 == 0 else 0.08), math.sin(math.tau * (i + 0.5) / 16) * (0.15 if i % 2 == 0 else 0.08)) for i in range(16)]
    m.plate(back_rays, 0.045, GOLD_DARK, at=(0.17, -0.05, 0), turn=side)
    m.ball((0.205, -0.05, 0), (0.05, 0.09, 0.09), SUN, rows=6, sides=12, smooth=True)
    for y, z in ((-0.38, 0.2), (-0.38, -0.2), (-0.1, 0.27), (-0.1, -0.27), (0.24, 0.18), (0.24, -0.18)):
        m.ball((0.145, y, z), (0.02, 0.025, 0.025), GOLD_DARK, rows=4, sides=6)
    # Gold rim of the cream field, engraved rays on the steel, a ring around the sun.
    inner = grow(0.61)
    m.tendril([(0.177, z * 0.99, x) if False else (0.176, x - 0.02, z) for x, z in inner + inner[:1]], [0.011] * (len(inner) + 1), GOLD, sides=5, shell=False, vary=0)
    for x, z in shape[1:-1]:
        if abs(z) > 0.05:
            thread(m, [(0.163, x * k - 0.02, z * k) for k in (0.66, 0.74, 0.82)], (0.003, 0.009, 0.003), STEEL_LIGHT, None, 4)
    m.tendril([(0.2, math.cos(a) * 0.098 - 0.05, math.sin(a) * 0.098) for a in (math.tau * i / 16 for i in range(17))], [0.01] * 17, GOLD_DARK, sides=5, shell=False, vary=0)
    for a, long in ((2.9, 0.075), (3.35, 0.05)):
        thread(m, [(0.164, 0.25 + math.cos(a) * r, 0.09 + math.sin(a) * r) for r in (0.0, long * 0.6, long)], (0.0, 0.005, 0.0), STEEL_DARK, None, 4)
    m.build()



# --- Nyra ----------------------------------------------------------------------------
def outfit_nyra():
    """First version, simple: turquoise tunic, plates of gold, long cloths that fly, dark hair tied high."""
    m = Model("outfit_nyra", 30, outline=0.015)
    trim = dict(sides=5, shell=False, vary=0)
    boots(m, CHOCO, GOLD, 0.42)
    for side, way in SIDES:
        x = 0.12 * way
        # Greave with a small wing.
        m.tendril([(x, -0.085, 0.14), (x, -0.112, 0.3), (x, -0.118, 0.46)], (0.03, 0.05, 0.0), GOLD, sides=6, flat=0.6, weights={side + "LowerLeg": 1})
        for k in range(2):
            m.tendril([(x + 0.09 * way, 0.0, 0.36 - k * 0.06), (x + 0.14 * way, 0.04, 0.4 - k * 0.06), (x + 0.17 * way, 0.1, 0.47 - k * 0.07)], (0.026, 0.024, 0.0), HOT, sides=5, flat=0.5, weights={side + "LowerLeg": 1})
    m.loft([(0.8, 0.17, 0.148), (0.88, 0.138, 0.123), (1.0, 0.158, 0.138), (1.12, 0.188, 0.157), (1.22, 0.155, 0.122), (1.27, 0.085, 0.08)], SEA, weights=trunk)
    # Breastplate: two plates of gold under a stone.
    m.loft([(1.0, 0.166, 0.148), (1.1, 0.196, 0.172), (1.17, 0.188, 0.158), (1.2, 0.168, 0.135)], GOLD, sides=14, weights=trunk, smooth=False)
    for way in (-1, 1):
        m.tendril([(0.0, -0.178, 1.02), (0.07 * way, -0.172, 1.09), (0.15 * way, -0.125, 1.18)], (0.01, 0.014, 0.0), HOT, weights=trunk, **trim)
    m.ball((0, -0.178, 1.12), (0.034, 0.02, 0.044), SEA_LIGHT, rows=6, sides=8, weights={"Chest": 1})
    belt(m, 0.85, 0.163, 0.143, CHOCO, HOT)
    m.loft([(0.5, 0.225, 0.205), (0.62, 0.215, 0.195), (0.74, 0.188, 0.166), (0.85, 0.153, 0.133)], NAVY, sides=16, weights=skirt, shade=0.2)
    # Pleated panels: turquoise over dark teal, a gold band at the hem, a step pattern of gold above it.
    for k, (angle, wide, long) in enumerate(((0.3, 0.42, 0.3), (0.78, 0.42, 0.24), (1.26, 0.42, 0.38), (1.74, 0.42, 0.3), (2.22, 0.46, 0.22), (2.75, 0.5, 0.2))):
        for way in (1, -1):
            rings = ((0.84, 0.17 + 0.004 * (k % 2)), (0.66, 0.235 + 0.008 * (k % 2)), (0.48, 0.27 + 0.01 * (k % 2)), (long, 0.33 + 0.012 * (k % 2)))
            hem = long + 0.05
            sea = lambda at, hem=hem, k=k: HOT if at.z < hem else SEA if k % 2 == 0 else linear("23978d")
            swing = coat_tail(("f" if angle < 1.6 else "b") + ("l" if way > 0 else "r"))
            tail(m, angle * way, wide, rings, sea, weights=swing)

            def spot(u, v, out=0.01, at=angle * way, rings=rings, wide=wide):
                step = v * 3
                i = min(int(step), 2)
                z, r = (rings[i][q] + (rings[i + 1][q] - rings[i][q]) * (step - i) for q in (0, 1))
                return around(at + (u - 0.5) * wide * (1.0 - v ** 2.5), r + out, z, 0.9)
            m.tendril([spot(0.12 + 0.76 * q / 6, 0.8 if q % 2 else 0.86) for q in range(7)], [0.006] * 7, GOLD, weights=swing, **trim)
            m.tendril([spot(0.5, v, 0.006) for v in (0.08, 0.3, 0.52, 0.7)], (0.003, 0.006, 0.005, 0.0), SEA_DEEP, weights=swing, **trim)
    m.loft([(1.2, 0.13, 0.11), (1.28, 0.1, 0.095, 0, 0.005), (1.31, 0.104, 0.1, 0, 0.01)], NAVY, weights={"Chest": 1})
    thread(m, [(math.sin(a) * 0.112, -math.cos(a) * 0.104, 1.29) for a in (-2.4, -1.6, -0.8, 0.0, 0.8, 1.6, 2.4)], (0.012, 0.014, 0.014, 0.014, 0.014, 0.014, 0.012), GOLD, {"Chest": 1}, 14)
    # Folded wings on the back: white, with feathers of gold at the tips, a shaft of gold in each feather.
    for way in (-1, 1):
        def place(u, v, way=way):
            return (way * (0.03 + u * (0.16 + 0.22 * v)), 0.185 + 0.07 * v + 0.05 * u * v,
                    1.21 + 0.1 * u * (1 - v) ** 2 - v * (0.4 + 0.22 * u) - 0.07 * v * abs(math.sin(u * math.pi * 3.5)))
        m.cloth(place, 10, 7, (0, 0.022, 0), lambda at: GOLD if at.z < 0.74 else WING, weights=hanging_cape)
        outer = lambda u, v, place=place: tuple(Vector(place(u, v)) + Vector((0, 0.026, 0)))
        for u in (0.14, 0.43, 0.72, 0.98):
            thread(m, [outer(u * 0.3, 0.05), outer(u * 0.65, 0.5), outer(u, 0.97)], (0.007, 0.008, 0.0), GOLD_DARK, hanging_cape, 8, 4)
        thread(m, [outer(0.0, 0.02), outer(0.5, 0.03), outer(1.0, 0.06)], (0.012, 0.012, 0.01), GOLD, hanging_cape, 8, 5)
    for side, way in SIDES:
        m.loft(way_x([(0.06, 0.07, 0.075), (0.11, 0.098, 0.1), (0.2, 0.104, 0.102), (0.34, 0.084, 0.084), (0.46, 0.072, 0.072), (0.5, 0.068, 0.068)], way), SEA, axis="x", at=(0, 0, 1.2), weights=arm(side))
        m.loft(way_x([(0.48, 0.07, 0.07), (0.54, 0.078, 0.078), (0.64, 0.066, 0.066), (0.66, 0.06, 0.06)], way), GOLD, axis="x", at=(0, 0, 1.2), weights={side + "LowerArm": 1}, smooth=False)
        # Layered pauldron of gold, then three feathers on each shoulder.
        for i, (x, z, size) in enumerate(((0.27, 1.22, 0.1), (0.2, 1.25, 0.12))):
            m.loft(way_x([(x + size * 0.55, size * 0.6, size * 0.5), (x + size * 0.4, size * 0.98, size * 0.86), (x, size * 1.06, size * 0.94), (x - size * 0.5, size * 0.78, size * 0.62)], way),
                   GOLD if i else GOLD_DARK, sides=12, axis="x", at=(0, 0, z), weights={side + "UpperArm": 1})
            m.loft(way_x([(x + size * 0.36, size * 1.04, size * 0.93), (x + size * 0.48, size * 0.99, size * 0.87)], way), HOT, sides=12, axis="x", at=(0, 0, z), weights={side + "UpperArm": 1}, smooth=False)
        for i, (x, size) in enumerate(((0.16, 1.0), (0.21, 0.82), (0.26, 0.64))):
            m.tendril([(x * way, 0.0, 1.265), ((x + 0.06) * way, 0.02, 1.265 + 0.07 * size), ((x + 0.15) * way, 0.06, 1.265 + 0.15 * size)], (0.06 * size, 0.045 * size, 0.0), GOLD if i else HOT,
                      sides=7, flat=0.5, weights={side + "UpperArm": 1})
    # Hair: a cap, a fringe swept to both sides, a long tail tied high, two locks in front of the ears.
    neck = 1.32
    m.loft([(0.1, 0.17, 0.1, 0, 0.1), (0.2, 0.215, 0.15, 0, 0.07), (0.29, 0.218, 0.19, 0, 0.022), (0.37, 0.175, 0.16, 0, 0.02), (0.42, 0.05, 0.05, 0, 0.02)], HAIR, sides=14, at=(0, 0, neck), weights={"Head": 1})
    for x0, x1, low, r in ((0.03, -0.18, 0.2, 0.056), (0.02, -0.11, 0.25, 0.05), (0.02, -0.03, 0.285, 0.044), (0.04, 0.09, 0.265, 0.048), (0.05, 0.18, 0.2, 0.056)):
        path = [(x0 + (x1 - x0) * u, -0.2 * math.sqrt(max(0.0, 1 - ((x0 + (x1 - x0) * u) / 0.235) ** 2)) * (0.72 + 0.28 * min(1.0, u * 2.5)), neck + 0.385 - (0.385 - low) * u ** 1.6) for u in (0.0, 0.35, 0.7, 1.0)]
        m.tendril(*strand(path, (r * 0.5, r, r * 0.8, 0.0)), HAIR_LIGHT if x1 in (-0.11, 0.09) else HAIR, sides=6, flat=0.6, weights={"Head": 1})

    def falling(at):
        t = blend(neck + 0.3 - at.z, 0.0, 0.65) * 2.4
        return {"Head": max(0.0, 1 - t), "hair_1": max(0.0, 1 - abs(t - 1)), "hair_2": max(0.0, min(1.0, t - 1))}
    for x, r, low, color in ((0.0, 0.085, -0.5, HAIR), (0.06, 0.055, -0.36, HAIR_LIGHT), (-0.065, 0.055, -0.42, HAIR_LIGHT)):
        path = [(x * 0.4, 0.14, neck + 0.36), (x * 0.8, 0.27, neck + 0.36), (x, 0.34, neck + 0.16), (x * 1.5, 0.35, neck - 0.14), (x * 2.0, 0.44, neck + low)]
        m.tendril(*strand(path, (r * 0.6, r, r * 1.1, r * 0.8, 0.0), 9), color, sides=7, weights=falling)
    m.ball((0, 0.2, neck + 0.365), (0.06, 0.035, 0.06), HOT, rows=6, sides=9, weights={"Head": 1})
    for way in (-1, 1):
        hang = lambda at: {"Head": 1 - blend(neck + 0.2 - at.z, 0.0, 0.2), "hair_l" if at.x > 0 else "hair_r": blend(neck + 0.2 - at.z, 0.0, 0.2)}
        m.tendril([(0.185 * way, -0.07, neck + 0.27), (0.215 * way, -0.1, neck + 0.14), (0.2 * way, -0.12, neck - 0.04)], (0.045, 0.036, 0.0), HAIR, sides=6, weights=hang)
        # Wings of the diadem.
        for k in range(3):
            m.tendril([(0.19 * way, -0.06 + k * 0.03, neck + 0.25 + k * 0.025), (0.25 * way, 0.0 + k * 0.03, neck + 0.31 + k * 0.035), (0.3 * way, 0.1 + k * 0.03, neck + 0.42 + k * 0.05)], (0.026, 0.028, 0.0), GOLD if k == 1 else HOT,
                      sides=6, flat=0.5, weights={"Head": 1})
    m.tendril(*strand([(math.sin(a) * 0.212, -math.cos(a) * 0.202 + 0.005, neck + 0.262 + 0.03 * math.cos(a)) for a in (-1.5, -1.0, -0.5, 0.0, 0.5, 1.0, 1.5)], (0.01, 0.013, 0.01), 14), HOT, weights={"Head": 1}, **trim)
    m.ball((0, -0.214, neck + 0.295), (0.028, 0.016, 0.036), linear("8ff7ea", alpha=0.05), rows=6, sides=7, weights={"Head": 1})
    return m.build()


def spear():
    """Longer than her. Also the one planted on the board: the point is at y = -1.3. Faceted crystal head, winged crossguard of gold, a sculpted pommel."""
    m = Model("acc_spear", 31, outline=0.013)
    m.tendril([(0, 0.62, 0), (0, 0.0, 0), (0, -0.8, 0)], (0.021, 0.025, 0.025), NAVY, sides=7)
    m.loft([(-0.13, 0.031, 0.031), (0.13, 0.031, 0.031)], CHOCO, sides=8, axis="y")
    for y in (0.14, -0.14, -0.7):
        m.loft([(y - 0.018, 0.034, 0.034), (y + 0.018, 0.034, 0.034)], HOT, sides=8, axis="y", smooth=False)
    # Pommel: a collar, a round knob, a short point.
    m.loft([(0.56, 0.03, 0.03), (0.6, 0.042, 0.042), (0.62, 0.032, 0.032)], GOLD, sides=8, axis="y", smooth=False)
    m.ball((0, 0.665, 0), (0.042, 0.048, 0.042), GOLD, rows=6, sides=8)
    m.ball((0, 0.665, 0), (0.016, 0.05, 0.016), linear("8ff7ea", alpha=0.05), rows=4, sides=6, shell=False)
    m.tube((0, 0.71, 0), 0.02, 0.0, 0.05, GOLD_DARK, sides=6, turn=(-QUARTER, 0, 0))
    # Crystal head with facets, a lighter heart inside.
    m.loft([(-0.76, 0.024, 0.014), (-0.88, 0.09, 0.032), (-1.08, 0.065, 0.024), (-1.3, 0.0, 0.0)], TURQUOISE, sides=4, axis="y", smooth=False)
    m.loft([(-0.82, 0.02, 0.036), (-0.95, 0.035, 0.04), (-1.15, 0.012, 0.03)], linear("bff9f2", alpha=0.1), sides=4, axis="y", smooth=False, shell=False)
    # Crossguard: a socket with a gem, two wings of three gold feathers.
    m.loft([(-0.68, 0.032, 0.032), (-0.74, 0.05, 0.05), (-0.78, 0.034, 0.034)], GOLD, sides=8, axis="y", smooth=False)
    m.ball((0, -0.74, 0.05), (0.02, 0.022, 0.012), linear("8ff7ea", alpha=0.05), rows=5, sides=8, shell=False)
    for way in (-1, 1):
        for k, (out, rise, size) in enumerate(((0.2, -0.14, 1.0), (0.16, -0.2, 0.85), (0.11, -0.25, 0.7))):
            m.tendril([(0.03 * way, -0.74, 0), (out * 0.55 * way, -0.76 + rise * 0.15, 0), (out * way, -0.74 + rise, 0)], (0.026 * size, 0.026 * size, 0.0), GOLD if k != 1 else HOT,
                      sides=6, flat=0.45)
    # Two ribbons under the crossguard, caught in the wind.
    for way, long in ((1, 1.0), (-1, 0.75)):
        m.tendril([(0.0, -0.66, 0.0), (0.05 * way, -0.6, 0.04), (0.09 * way, -0.5 + 0.06 * long, 0.1), (0.07 * way, -0.4 + 0.08 * long, 0.16), (0.1 * way, -0.3 + 0.1 * long, 0.2)],
                  (0.012, 0.024, 0.028, 0.024, 0.0), WING if way > 0 else SEA, sides=5, flat=0.25)
    m.build()



# --- Morgrave ------------------------------------------------------------------------
def outfit_morgrave():
    """First version: black plates with sharp edges, crimson tabard, torn half cape. Leaner than Kael, all in points."""
    m = Model("outfit_morgrave", 40, outline=0.016)
    for side, way in SIDES:
        x = 0.13 * way
        shin, upper, lower = {side + "LowerLeg": 1}, {side + "UpperArm": 1}, {side + "LowerArm": 1}
        m.loft([(0.08, 0.08, 0.09, x, 0), (0.2, 0.092, 0.102, x, 0), (0.34, 0.108, 0.115, x, 0), (0.38, 0.095, 0.105, x, 0)], IRON, sides=10, power=2.4, weights=leg(side), smooth=False)
        m.tendril([(x, -0.095, 0.1), (x, -0.125, 0.28), (x, -0.16, 0.5)], (0.02, 0.05, 0.0), IRON_LIGHT, sides=6, flat=0.7, weights=shin)
        m.loft([(0.4, 0.082, 0.088, x, 0), (0.58, 0.11, 0.115, x, 0), (0.74, 0.108, 0.122, 0.1 * way, 0)], IRON_DARK, sides=10, weights=leg(side))
        m.loft([(0.0, 0.1, 0.18, x, -0.06), (0.06, 0.105, 0.185, x, -0.06), (0.12, 0.088, 0.12, x, -0.03), (0.16, 0.068, 0.078, x, 0)], IRON_DARK, sides=10, power=2.6, weights={side + "Foot": 1})
        m.tendril([(x, -0.2, 0.08), (x, -0.26, 0.06), (x, -0.32, 0.03)], (0.05, 0.035, 0.0), IRON_LIGHT, sides=6, weights={side + "Foot": 1})
        # Thigh: one long pointed plate.
        m.plate([(-0.085, 0.13), (0.085, 0.13), (0.095, 0.0), (0.0, -0.15), (-0.095, 0.0)], 0.035, IRON, at=(0.165 * way, -0.14, 0.64), turn=(0.12, 0, 0.35 * way), bevel=0.012, weights=skirt)
        # Arm, bracer with a fin, gauntlet.
        m.loft(way_x([(0.12, 0.09, 0.09), (0.24, 0.1, 0.1), (0.42, 0.078, 0.078)], way), IRON_DARK, sides=10, axis="x", at=(0, 0, 1.2), weights=arm(side))
        m.loft(way_x([(0.44, 0.085, 0.085), (0.54, 0.105, 0.105), (0.65, 0.1, 0.1), (0.67, 0.085, 0.085)], way), IRON, sides=8, axis="x", at=(0, 0, 1.2), weights=lower, smooth=False)
        m.tendril([(0.62 * way, 0.07, 1.2), (0.5 * way, 0.15, 1.2), (0.38 * way, 0.2, 1.2)], (0.03, 0.04, 0.0), IRON_LIGHT, sides=5, flat=0.5, weights=lower)
        m.loft(way_x([(0.625, 0.108, 0.108), (0.65, 0.108, 0.108)], way), CRIMSON, sides=8, axis="x", at=(0, 0, 1.2), weights=lower, smooth=False)
        fist(m, side, way, IRON_DARK, 1.25, IRON_LIGHT)
        # Spikes on the knuckle guards.
        for k in range(4):
            y, t, far = (k - 1.5) * 0.029 * 1.25, math.radians(25), 0.046 * 1.25 + 0.03
            base = (0.75 * way + math.sin(t) * far * way, y, 1.2 + math.cos(t) * far)
            m.tendril([base, (base[0] + math.sin(t) * 0.035 * way, y, base[2] + math.cos(t) * 0.035)], (0.011, 0.0), EDGE, sides=4, weights=lower, smooth=False)
        # Rings of mail between the plates of the arm.
        for i in range(4):
            q = 0.4 + i * 0.014
            m.tendril([(q * way, math.cos(a) * (0.085 - i * 0.002), 1.2 + math.sin(a) * (0.085 - i * 0.002)) for a in (math.tau * k / 12 for k in range(13))], [0.007] * 13,
                      IRON if i % 2 else IRON_LIGHT, sides=4, weights=arm(side), shell=False, vary=0)
        # Dark iron trim on the boot.
        m.loft([(0.36, 0.11, 0.12, x, 0), (0.39, 0.112, 0.122, x, 0)], IRON_DARK, sides=10, power=2.4, weights=shin, smooth=False)
        # Shoulder: three plates, each ends in a point. The right one, on the side of the sword, is larger.
        big = 1.18 if side == "Right" else 0.92
        for i, (q, z, size) in enumerate(((0.35, 1.2, 0.13), (0.28, 1.235, 0.155), (0.2, 1.265, 0.17))):
            size *= big
            m.loft(way_x([(q + size * 0.55, size * 0.6, size * 0.5), (q + size * 0.4, size * 0.98, size * 0.86), (q, size * 1.06, size * 0.95), (q - size * 0.5, size * 0.8, size * 0.65)], way),
                   IRON if i % 2 == 0 else IRON_LIGHT, sides=9, axis="x", at=(0, 0, z), weights=upper, smooth=False)
        # Spikes that differ: the sword side has three heavy horns that sweep back, the other two hooked blades and a low stub.
        spikes = (((0.2, 0.24, 0.0, 0.05), (0.29, 0.18, 0.06, 0.04), (0.37, 0.12, -0.05, 0.034)) if side == "Right" else
                  ((0.22, 0.16, -0.06, 0.04), (0.31, 0.12, 0.08, 0.034), (0.38, 0.05, 0.0, 0.03)))
        for i, (q, long, lean, r) in enumerate(spikes):
            m.tendril([(q * way, lean * 0.5, 1.37 - i * 0.04), ((q + 0.05) * way, lean + 0.03, 1.4 - i * 0.04 + long * 0.55), ((q + 0.13) * way, lean * 1.6 + 0.1, 1.4 - i * 0.04 + long)],
                      (r, r * 0.7, 0.0), EDGE if i == 0 else IRON_LIGHT, sides=6, weights=upper, smooth=False)
        # Rivets in two rows on the largest plate.
        q, z, size = 0.2, 1.265, 0.17 * big
        studs(m, [((q + size * 0.2) * way, math.cos(a) * size * 1.07, z + math.sin(a) * size * 0.95) for a in (0.3, 0.85, 1.4, 1.95, 2.5)], 0.011, IRON_DARK, upper)
    m.loft([(0.74, 0.185, 0.16), (0.84, 0.185, 0.16), (0.92, 0.165, 0.145), (0.97, 0.18, 0.155)], IRON_DARK, sides=12, weights=trunk)
    for k, z in enumerate((0.89, 0.95)):
        m.loft([(z - 0.03, 0.18 + k * 0.01, 0.158 + k * 0.008), (z + 0.025, 0.188 + k * 0.012, 0.165 + k * 0.01)], IRON, sides=12, weights=trunk, smooth=False)
    m.loft([(0.97, 0.19, 0.165), (1.06, 0.232, 0.195, 0, -0.01), (1.16, 0.25, 0.2, 0, -0.01), (1.24, 0.205, 0.16), (1.3, 0.125, 0.115)], IRON, sides=12, power=2.4, weights={"Chest": 1}, smooth=False)
    # Breastplate: a keel in the middle, and a wound of light in it.
    m.tendril([(0, -0.17, 0.97), (0, -0.225, 1.1), (0, -0.18, 1.24)], (0.03, 0.05, 0.02), IRON_LIGHT, sides=6, weights={"Chest": 1})
    m.tendril([(0.0, -0.252, 1.03), (0.012, -0.274, 1.1), (0.0, -0.245, 1.18)], (0.0, 0.017, 0.0), RED_HOT, sides=5, weights={"Chest": 1}, shell=False)
    # Runic crest of blood-red light: claws that open from the keel.
    for way in (-1, 1):
        for k in range(3):
            m.tendril([(0.04 * way, -0.212, 1.03 + k * 0.06), (0.12 * way, -0.2, 1.06 + k * 0.06), (0.18 * way, -0.15, 1.12 + k * 0.05), (0.2 * way, -0.12, 1.17 + k * 0.04)],
                      (0.0, 0.013, 0.01, 0.0), RED_HOT, sides=5, weights={"Chest": 1}, shell=False)
    m.plate([(0, 0.06), (0.03, 0.0), (0, -0.07), (-0.03, 0.0)], 0.03, RED_HOT, at=(0, -0.236, 1.1), turn=(0.1, 0, 0), weights={"Chest": 1}, shell=False)
    # A band of mail under the belly plates.
    for i, z in enumerate((0.75, 0.77, 0.79)):
        m.tendril([around(a, 0.19 + 0.002 * i, z, 0.88) for a in (math.tau * k / 20 for k in range(21))], [0.007] * 21, IRON if i % 2 else IRON_LIGHT, sides=4, weights={"Hips": 1}, shell=False, vary=0)
    belt(m, 0.83, 0.195, 0.172, DARK_LEATHER, IRON_LIGHT, 0.06)
    m.ball((0, -0.205, 0.83), (0.02, 0.012, 0.028), RED_HOT, rows=5, sides=8, weights={"Hips": 1}, shell=False)
    # Tabard in two points, crimson with a dark hem.
    for way in (-1, 1):
        place = lambda u, v, way=way: ((0.055 + (u - 0.5) * (0.12 + 0.02 * v)) * way, -0.185 - 0.05 * v, 0.81 - v * (0.5 - 0.16 * (u if way > 0 else u)))
        m.cloth(place, 3, 6, (0, 0.024, 0), lambda at: BURGUNDY_DARK if at.z < 0.4 else BURGUNDY, weights=front_cloth)
    # Torn half cape.
    back = lambda u, v: ((u - 0.5) * (0.36 + 0.2 * v), 0.19 + 0.15 * v + (0.01 + 0.022 * v) * math.cos(u * 15.7), 1.22 - v * (0.74 + 0.16 * abs(math.sin(u * 12.6 + 0.6))))
    m.cloth(back, 20, 8, (0, 0.022, 0), lambda at: BURGUNDY_DARK if at.z < 0.5 else BURGUNDY, weights=hanging_cape)
    m.loft([(1.22, 0.175, 0.15), (1.3, 0.15, 0.14), (1.36, 0.175, 0.165), (1.37, 0.16, 0.15), (1.3, 0.11, 0.105)], IRON_DARK, sides=12, weights={"Chest": 1})
    # Plume: crimson locks that leave the top of the helmet and fly behind him.
    neck = 1.32

    def falling(at):
        t = blend(neck + 0.32 - at.z, 0.0, 0.6) * 2.4
        return {"Head": max(0.0, 1 - t), "hair_1": max(0.0, 1 - abs(t - 1)), "hair_2": max(0.0, min(1.0, t - 1))}
    for x, r, low, color in ((0.0, 0.075, -0.32, CRIMSON), (0.05, 0.05, -0.2, CRIMSON_DEEP), (-0.055, 0.052, -0.25, CRIMSON), (0.02, 0.045, -0.1, CRIMSON_DEEP)):
        path = [(x * 0.3, 0.02, neck + 0.42), (x * 0.6, 0.12, neck + 0.56), (x, 0.28, neck + 0.5), (x * 1.5, 0.36, neck + 0.2), (x * 2.2, 0.46, neck + low)]
        m.tendril(*strand(path, (r * 0.5, r, r * 1.1, r * 0.8, 0.0), 9), color, sides=7, weights=falling)
    return m.build()


def greathelm():
    """Closed, narrow, a cross of shadow with two red lights."""
    m = Model("acc_greathelm", 41, outline=0.015)
    m.loft([(0.0, 0.165, 0.17, 0, 0.0), (0.08, 0.205, 0.21), (0.22, 0.215, 0.218), (0.33, 0.185, 0.19), (0.41, 0.1, 0.11), (0.44, 0.02, 0.03)], IRON, sides=12, smooth=False)
    # Face: two plates that meet on a sharp edge.
    m.loft([(0.0, 0.13, 0.1, 0, -0.11), (0.1, 0.17, 0.15, 0, -0.1), (0.24, 0.175, 0.14, 0, -0.095), (0.3, 0.15, 0.11, 0, -0.09)], IRON_LIGHT, sides=8, smooth=False)
    m.tendril([(0, -0.22, 0.01), (0, -0.262, 0.12), (0, -0.25, 0.27), (0, -0.17, 0.4), (0, 0.0, 0.47), (0, 0.14, 0.42)], (0.012, 0.018, 0.02, 0.024, 0.028, 0.0), EDGE, sides=6)
    for way in (-1, 1):
        m.tendril([(0.02 * way, -0.256, 0.185), (0.09 * way, -0.232, 0.2), (0.16 * way, -0.16, 0.225)], (0.014, 0.024, 0.0), linear("07070a"), sides=6, shell=False)
        m.tendril([(0.04 * way, -0.268, 0.19), (0.08 * way, -0.252, 0.2), (0.12 * way, -0.22, 0.21)], (0.0, 0.0145, 0.0), linear("ff5a50", alpha=0.0), sides=6, shell=False)
        for k in range(3):
            m.box(((0.045 + k * 0.035) * way, -0.246 + k * 0.016, 0.09), (0.012, 0.03, 0.06), linear("07070a"), bevel=0.0, shell=False, turn=(0, 0, 0.3 * way))
        # Two horns of iron that lie back.
        m.tendril([(0.19 * way, -0.02, 0.28), (0.27 * way, 0.03, 0.36), (0.29 * way, 0.14, 0.47), (0.25 * way, 0.25, 0.56)], (0.04, 0.036, 0.024, 0.0), IRON_DARK, sides=7)
    m.ball((0, 0.02, 0.43), (0.05, 0.06, 0.035), EDGE, rows=5, sides=8)
    m.build()


def greatsword():
    """Redmaw. Also the one that falls from the sky: the point is at y = -1.95. Dark steel, notched edges, a blood groove, a faint edge of crimson runes."""
    m = Model("acc_greatsword", 42, outline=0.015)
    dark, groove = linear("3a3f4a"), linear("16181e")
    m.tendril([(0, 0.4, 0), (0, 0.1, 0), (0, -0.2, 0)], (0.028, 0.031, 0.031), DARK_LEATHER, sides=8)
    for y in (0.3, 0.18, 0.06, -0.08):
        m.loft([(y - 0.012, 0.037, 0.037), (y + 0.012, 0.037, 0.037)], IRON_DARK, sides=8, axis="y", smooth=False)
    m.ball((0, 0.44, 0), (0.055, 0.055, 0.045), IRON_LIGHT, rows=5, sides=7)
    m.ball((0, 0.44, 0), (0.03, 0.03, 0.055), RED_HOT, rows=5, sides=7, shell=False)
    # Guard like an open jaw, jagged spikes.
    for way in (-1, 1):
        m.tendril([(0.0, -0.22, 0), (0.14 * way, -0.23, 0), (0.25 * way, -0.3, 0), (0.27 * way, -0.44, 0)], (0.05, 0.048, 0.036, 0.0), IRON_LIGHT, sides=7)
        for k in range(3):
            m.tendril([((0.07 + k * 0.06) * way, -0.25, 0), ((0.08 + k * 0.065) * way, -0.34 - 0.03 * (k % 2), 0)], (0.022, 0.0), EDGE, sides=5, smooth=False)
        m.tendril([(0.12 * way, -0.2, 0), (0.2 * way, -0.12, 0)], (0.02, 0.0), IRON_LIGHT, sides=5, smooth=False)
    m.ball((0, -0.24, 0), (0.06, 0.05, 0.055), RED_HOT, rows=6, sides=8)
    # Blade: wide, two teeth near the guard, notches along both edges (not the same on each side).
    right = [(0.1, 0.26), (0.115, 0.5), (0.165, 0.56), (0.125, 0.66), (0.13, 0.86), (0.108, 0.9), (0.133, 0.95), (0.135, 1.22), (0.112, 1.26), (0.134, 1.31), (0.135, 1.5), (0.0, 1.95)]
    left = [(0.1, 0.26), (0.115, 0.5), (0.165, 0.56), (0.125, 0.66), (0.132, 1.05), (0.11, 1.09), (0.134, 1.14), (0.135, 1.5)]
    outline = [(0.0, 0.24)] + right + [(-x, z) for x, z in reversed(left)]
    m.plate(outline, 0.06, dark, turn=(QUARTER, 0, 0), bevel=0.018)
    # Edge of crimson light: a thin plate a little wider than the blade.
    m.plate([(x * 1.09, z + (0.04 if x == 0 and z > 1 else 0.0)) for x, z in outline], 0.018, RED_HOT, turn=(QUARTER, 0, 0), shell=False)
    # Blood groove down the middle, runes of red light beside it.
    m.plate([(0.0, 0.3), (0.022, 0.4), (0.018, 1.35), (0.0, 1.55), (-0.018, 1.35), (-0.022, 0.4)], 0.07, groove, turn=(QUARTER, 0, 0), shell=False)
    for i, z in enumerate((0.5, 0.68, 0.86, 1.04, 1.22)):
        for face in (-1, 1):
            y = 0.033 * face
            path = [(-0.05, -z + 0.03, y), (-0.065, -z, y), (-0.05, -z - 0.03, y)] if i % 2 else [(-0.06, -z + 0.03, y), (-0.045, -z, y), (-0.06, -z - 0.03, y)]
            thread(m, path, [0.005] * 3, RED_HOT, None, 4, 4)
    m.build()


def accessories():
    for make in (staff, ice_hood, ice_staff, hood, daggers, helmet, hammer, shield, spear, greathelm, greatsword):
        make()


def clothes():
    return body(), body("body_nyra", 43, NYRA_FACE, linear("dcab85")), outfit_pyra(), outfit_kael(), outfit_warden(), outfit_shade(), outfit_nyra(), outfit_morgrave()
