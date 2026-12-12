"""The four heroes: body, outfits and what they hold. Used by build_heroes.py.

T-pose, facing -Y, left hand towards +X. Held things point to -Y, which is up once the elbow bends.
One idea per silhouette: Pyra = flames, Warden = antlers and fur, Shade = long scarf, Kael = shield and wide shoulders.
"""
import math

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
    m.cloth(place, 4, 6, out, color, weights=skirt, **more)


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
def body():
    m = Model("body_a", 1, outline=0.013)
    m.loft([(1.275, 0.06, 0.06), (1.32, 0.1, 0.1, 0, -0.015), (1.37, 0.155, 0.15, 0, -0.012), (1.44, 0.19, 0.18), (1.52, 0.2, 0.19), (1.6, 0.185, 0.18),
            (1.67, 0.13, 0.125), (1.7, 0.02, 0.02)], SKIN, sides=16, weights={"Head": 1}, vary=0.0)
    for way in (-1, 1):
        m.ball((0.2 * way, 0.01, 1.48), (0.03, 0.045, 0.06), SKIN_WARM, rows=6, sides=8, weights={"Head": 1}, smooth=True, vary=0)
        # Eye: white, iris, light; then the brow.
        m.ball((0.08 * way, -0.172, 1.49), (0.047, 0.018, 0.055), WHITE, rows=6, sides=10, weights={"Head": 1}, shell=False, smooth=True, vary=0)
        m.ball((0.076 * way, -0.187, 1.487), (0.031, 0.01, 0.046), DARK, rows=6, sides=10, weights={"Head": 1}, shell=False, smooth=True, vary=0)
        m.ball((0.066 * way, -0.197, 1.505), (0.011, 0.005, 0.013), WHITE, rows=4, sides=6, weights={"Head": 1}, shell=False, vary=0)
        m.tendril([(0.03 * way, -0.197, 1.553), (0.085 * way, -0.193, 1.567), (0.135 * way, -0.165, 1.55)], (0.009, 0.014, 0.005), DARK, sides=5,
                  weights={"Head": 1}, shell=False)
        m.tendril([(0.05 * way, -0.2, 1.535), (0.095 * way, -0.192, 1.538), (0.14 * way, -0.175, 1.557)], (0.006, 0.011, 0.0), DARK, sides=5, weights={"Head": 1}, shell=False)
        m.ball((0.115 * way, -0.15, 1.425), (0.035, 0.02, 0.02), CHEEK, rows=4, sides=8, weights={"Head": 1}, shell=False, smooth=True, vary=0)
    m.ball((0, -0.197, 1.455), (0.02, 0.022, 0.018), SKIN_WARM, rows=5, sides=7, weights={"Head": 1}, shell=False, smooth=True, vary=0)
    m.tendril([(-0.035, -0.172, 1.398), (0.0, -0.18, 1.392), (0.045, -0.168, 1.405)], (0.004, 0.008, 0.004), linear("8f3f35"), sides=5, weights={"Head": 1}, shell=False)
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
def outfit_pyra():
    """Short coat that ends in flames, high collar, wide sleeves."""
    m = Model("outfit_pyra", 2, outline=0.015)
    boots(m, DEEP, HOT, 0.38)
    m.loft([(0.8, 0.172, 0.15), (0.88, 0.14, 0.125), (1.0, 0.16, 0.14), (1.12, 0.192, 0.16), (1.22, 0.16, 0.125), (1.27, 0.09, 0.085)], EMBER, weights=trunk)
    # Front of the coat: dark facing with a gold edge on each side.
    m.cloth(lambda u, v: ((u - 0.5) * (0.17 - 0.1 * v), -0.163 + abs(v - 0.35) * 0.03, 1.21 - v * 0.34), 2, 5, (0, 0.03, 0), DEEP, weights=trunk)
    for way in (-1, 1):
        m.tendril([(0.085 * way, -0.15, 1.215), (0.066 * way, -0.168, 1.08), (0.04 * way, -0.152, 0.87)], (0.012, 0.013, 0.01), HOT, sides=5, weights=trunk)
    m.ball((0, -0.17, 1.13), (0.035, 0.022, 0.045), CORE, rows=5, sides=8, weights={"Chest": 1})
    belt(m, 0.85, 0.165, 0.145, LEATHER, HOT)
    for x in (0.11, 0.15):
        m.loft([(0.72, 0.02, 0.02, x, -0.135), (0.78, 0.02, 0.02, x, -0.135)], FLAME_TIP, sides=7, weights={"Hips": 1})
        m.loft([(0.78, 0.024, 0.024, x, -0.135), (0.81, 0.018, 0.018, x, -0.135)], LEATHER, sides=7, weights={"Hips": 1})
    m.loft([(0.42, 0.235, 0.215), (0.6, 0.222, 0.2), (0.74, 0.19, 0.168), (0.85, 0.155, 0.135)], DEEP, sides=16, weights=skirt, shade=0.2)
    fire = lambda at: HOT if at.z < 0.36 else EMBER if at.z < 0.62 else linear("c9421f")
    for angle, long in ((0.62, 0.36), (1.25, 0.28), (1.9, 0.22), (2.55, 0.16), (math.pi, 0.12)):
        for side in ((1, -1) if angle < 3 else (1,)):
            tail(m, angle * side, 0.74, ((0.84, 0.172), (0.66, 0.24), (0.48, 0.285), (long, 0.36)), fire)
    m.loft([(1.2, 0.15, 0.125), (1.27, 0.125, 0.115, 0, 0.01), (1.36, 0.175, 0.165, 0, 0.03), (1.375, 0.168, 0.158, 0, 0.03), (1.28, 0.1, 0.09, 0, 0.01)], DEEP, weights={"Chest": 1})
    for side, way in SIDES:
        m.loft(way_x([(0.13, 0.085, 0.085), (0.2, 0.108, 0.108), (0.3, 0.09, 0.09), (0.42, 0.078, 0.078), (0.52, 0.095, 0.1), (0.62, 0.13, 0.145), (0.64, 0.12, 0.135)], way),
               lambda at: EMBER if abs(at.x) < 0.42 else DEEP, axis="x", at=(0, 0, 1.2), weights=arm(side))
        m.loft(way_x([(0.6, 0.128, 0.142), (0.635, 0.142, 0.158), (0.65, 0.132, 0.146)], way), HOT, axis="x", at=(0, 0, 1.2), weights={side + "LowerArm": 1})
        for i, (x, size) in enumerate(((0.17, 1.0), (0.24, 0.85), (0.3, 0.65))):
            m.tendril([(x * way, 0.0, 1.27), ((x + 0.03) * way, 0.0, 1.27 + 0.07 * size), ((x + 0.1) * way, 0.01, 1.27 + 0.13 * size)],
                      (0.055 * size, 0.04 * size, 0.0), HOT if i == 0 else EMBER, flat=0.6, weights={side + "UpperArm": 1})
    return m.build()


def hair_flame():
    m = Model("hair_flame", 4, outline=0.013)
    m.loft([(0.17, 0.2, 0.12, 0, 0.095), (0.25, 0.218, 0.17, 0, 0.05), (0.32, 0.212, 0.19, 0, 0.018), (0.38, 0.165, 0.15, 0, 0.02), (0.42, 0.05, 0.05, 0, 0.02)], EMBER, sides=14)
    paint = lambda low, high: lambda at: EMBER if at.z < low else FLAME if at.z < high else FLAME_TIP
    for x, y, z, tip, r in (
            (0.0, -0.06, 0.36, (0.02, 0.06, 0.74), 0.105), (0.1, -0.02, 0.35, (0.2, 0.12, 0.66), 0.09), (-0.1, -0.02, 0.35, (-0.18, 0.1, 0.69), 0.09),
            (0.05, 0.1, 0.34, (0.12, 0.34, 0.62), 0.1), (-0.06, 0.1, 0.34, (-0.1, 0.36, 0.58), 0.1), (0.17, 0.06, 0.27, (0.33, 0.2, 0.5), 0.08),
            (-0.17, 0.06, 0.27, (-0.33, 0.2, 0.47), 0.08), (0.08, 0.17, 0.22, (0.16, 0.42, 0.36), 0.085), (-0.08, 0.17, 0.22, (-0.16, 0.42, 0.32), 0.085),
            (0.0, 0.18, 0.14, (0.0, 0.4, 0.14), 0.085)):
        mid = ((x * 1.35 + tip[0] * 0.35) , (y + tip[1]) / 2 + 0.05, (z * 0.45 + tip[2] * 0.55))
        m.tendril([(x, y, z - 0.04), (x * 1.2, y + 0.02, z + 0.06), mid, tip], (r * 0.9, r, r * 0.62, 0.0), paint(z + 0.1, z + 0.22), sides=8)
    # Long mane down the back, burning at the ends.
    ends = lambda at: FLAME_TIP if at.y > 0.36 else FLAME if at.z < -0.12 else EMBER
    for x, side, low in ((0.0, 0.0, -0.36), (0.1, 0.08, -0.26), (-0.1, -0.1, -0.3), (0.15, 0.17, -0.1), (-0.15, -0.18, -0.12)):
        m.tendril([(x, 0.15, 0.2), (x * 1.2, 0.22, 0.06), (x * 1.2 + side * 0.4, 0.25, low * 0.5), (x + side, 0.33, low * 0.95), (x + side * 1.4, 0.46, low)],
                  (0.085, 0.1, 0.09, 0.06, 0.0), ends, sides=8)
    # Fringe and side locks.
    for x, low, lean in ((-0.13, 0.25, -0.05), (-0.05, 0.28, -0.03), (0.05, 0.27, 0.05), (0.14, 0.24, 0.05)):
        m.tendril([(x * 0.7, -0.13, 0.38), (x, -0.2, 0.33), (x + lean, -0.212, low)], (0.06, 0.045, 0.0), EMBER, sides=6, flat=0.6)
    for way in (-1, 1):
        m.tendril([(0.17 * way, -0.07, 0.31), (0.215 * way, -0.1, 0.2), (0.2 * way, -0.13, -0.02)], (0.06, 0.045, 0.0), EMBER, sides=6)
    m.build()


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
    for make in (hair_flame, staff, ice_hood, ice_staff, hood, daggers, helmet, hammer, shield):
        make()


def clothes():
    return body(), outfit_pyra(), outfit_kael(), outfit_warden(), outfit_shade()
