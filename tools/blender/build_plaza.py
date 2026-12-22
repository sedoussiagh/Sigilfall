"""The Sanctuary of Sigils as the game shows it (doc 19 §4): ground, cliff, paths and every piece, low-poly with colors on
the vertices and the dark shell of kit.py. Same places as plaza_blockout.py, whose plain shapes give the walk mask.
Run through tools/blender/plaza.sh game. Objects named water_* get the water of the game, spin_* turn slowly there.
"""
import math

from mathutils import Vector
from mathutils import noise as blender_noise

import kit
from kit import Model, linear
from plaza_blockout import ISLAND, PLACES, RIGHT, UP, at

# Palette: doc 05 (sand stone #CDBB94, mossy greens, teal water); class colors only on the statues.
GRASS = linear("6f9a45")
GRASS_LIGHT = linear("8fb85a")
GRASS_DARK = linear("4f7a35")
GRASS_DRY = linear("a3a85a")
LIP = linear("3f6a2e")
SOIL = linear("8a6f4c")
SOIL_DARK = linear("6b543a")
CLIFF = [linear("8b7a62"), linear("76664f"), linear("9a876a"), linear("6a5a46"), linear("5a4d3d")]
STONE = [linear("cdbb94"), linear("bfae86"), linear("d6c7a3"), linear("b8a67c")]
STONE_DARK = linear("8f8166")
STONE_DEEP = linear("6e6452")
GREY = linear("8c8a84")
GREY_LIGHT = linear("a9a59a")
GREY_DARK = linear("66645f")
MOSS = linear("7f9456")
SIGIL = linear("c9a6ff", alpha=0.25)
SIGIL_SOFT = linear("b48cff", light=0.9, alpha=0.5)
CRYSTAL = linear("e8dcff", alpha=0.15)
FIRE = [linear("ffd27a", alpha=0.1), linear("ff9a3a", alpha=0.2), linear("e8572a", alpha=0.35)]
GOLD = linear("d9a441")
GOLD_GLOW = linear("ffcf6b", alpha=0.3)
BANNER = linear("9e3a3c")
BANNER_DARK = linear("6e2428")
BLUE = linear("2f5d8a")
WOOD = linear("8a6a45")
WOOD_DARK = linear("5e4630")
STRAW = linear("d8b86a")
STRAW_DARK = linear("b09048")
ROPE = linear("c8b088")
PAGE = linear("f1e8d2")
INK = linear("5b4a3a")
LEAVES = [linear("3f6b33"), linear("4f7d3a"), linear("5e8d40"), linear("36602c")]
BARK = linear("6a4f36")
FLOWERS = [linear("f2d06b"), linear("e88aa0"), linear("f4f0e6"), linear("9fb4f0")]
REED = linear("7d9a4a")
LILY = linear("4f8a3c")
SAND = linear("c9b68a")
WATER = linear("2f7f86")
HEROES = {"pyra": "e8572a", "kael": "d9a441", "warden": "4fb3e8", "shade": "7b4fd6", "nyra": "2fb5a8", "morgrave": "b3202f"}

# Screen-aligned turn: a box turned so turns its sides to the camera.
SQUARE = math.atan2(RIGHT.y, RIGHT.x)
CLIFF_LAYERS = [(-0.12, 1.012), (-0.5, 1.0), (-1.4, 0.985), (-2.6, 0.95), (-3.9, 0.91), (-5.3, 0.86), (-6.8, 0.8), (-8.6, 0.72)]
SEA = -8.2


def P(u, v, z=0.0):
    return tuple(at(u, v, z))


def noise(x, y, scale=1.0, seed=0.0):
    return blender_noise.noise(Vector((x * scale + seed * 17.1, y * scale - seed * 9.3, seed * 3.7)))


def smooth(a, b, t):
    t = max(0.0, min(1.0, (t - a) / (b - a)))
    return t * t * (3 - 2 * t)


def mix(a, b, t):
    return tuple(x + (y - x) * t for x, y in zip(a, b))


# --- The island ---------------------------------------------------------------------------------------------------------

SAMPLES = 144


def outline():
    """Radius of the island edge for each angle, from the block-out outline, pushed out a little and unevenly."""
    points = [at(u, v).to_2d() for u, v in ISLAND]
    radii = []
    for i in range(SAMPLES):
        angle = math.tau * i / SAMPLES
        way = Vector((math.cos(angle), math.sin(angle)))
        best = 0.0
        for a, b in zip(points, points[1:] + points[:1]):
            edge = b - a
            cross = way.x * edge.y - way.y * edge.x
            if abs(cross) < 1e-9:
                continue
            t = (a.x * edge.y - a.y * edge.x) / cross
            s = (a.x * way.y - a.y * way.x) / cross
            if t > 0 and 0 <= s <= 1:
                best = max(best, t)
        bump = noise(math.cos(angle), math.sin(angle), 2.2, 1) * 0.5 + 0.5
        radii.append(best * (1.005 + 0.035 * bump))
    return radii


def ground_color(co):
    x, y = co.x, co.y
    tone = smooth(-0.35, 0.45, noise(x, y, 0.16, 2))
    color = mix(GRASS_DARK, GRASS, tone)
    color = mix(color, GRASS_LIGHT, smooth(0.25, 0.7, noise(x, y, 0.33, 3)) * 0.7)
    color = mix(color, GRASS_DRY, smooth(0.45, 0.8, noise(x, y, 0.5, 4)) * 0.45)
    return (*color[:3], 1.0)


def ground(radii):
    """The top of the island: rings from the middle to the edge, colored by soft patches of noise."""
    m = Model("ground", 301, outline=0)
    # Fine enough for the shade baked under trees and pieces.
    rings = 30
    import bmesh
    part = bmesh.new()
    middle = part.verts.new((0, 0, 0))
    loops = []
    for k in range(1, rings + 1):
        f = k / rings
        loops.append([part.verts.new((math.cos(math.tau * i / SAMPLES) * radii[i] * f,
                                      math.sin(math.tau * i / SAMPLES) * radii[i] * f, 0.0)) for i in range(SAMPLES)])
    for i in range(SAMPLES):
        part.faces.new((middle, loops[0][i], loops[0][(i + 1) % SAMPLES]))
    for low, high in zip(loops, loops[1:]):
        for i in range(SAMPLES):
            j = (i + 1) % SAMPLES
            part.faces.new((low[i], high[i], high[j], low[j]))
    m._add(part, (0, 0, 0), (0, 0, 0), ground_color, 0.0, shell=False, soft=True, vary=0.0)
    return m.build()


def cliff(radii):
    """Layers of rock under the edge, each a little further in and uneven: strata down to the sea."""
    m = Model("cliff", 302, outline=0)
    import bmesh
    part = bmesh.new()
    loops = [[part.verts.new((math.cos(math.tau * i / SAMPLES) * radii[i], math.sin(math.tau * i / SAMPLES) * radii[i], 0.0))
              for i in range(SAMPLES)]]
    for layer, (z, inward) in enumerate(CLIFF_LAYERS):
        loop = []
        for i in range(SAMPLES):
            angle = math.tau * i / SAMPLES
            push = 1.0 + 0.05 * noise(math.cos(angle) * 3, math.sin(angle) * 3, 1.0, 10 + layer)
            r = radii[i] * inward * (push if layer > 0 else 1.0)
            loop.append(part.verts.new((math.cos(angle) * r, math.sin(angle) * r, z + 0.25 * noise(angle, layer, 2.0, 20) * (layer > 0))))
        loops.append(loop)
    for low, high in zip(loops[1:], loops):
        for i in range(SAMPLES):
            j = (i + 1) % SAMPLES
            part.faces.new((high[i], low[i], low[j], high[j]))

    def color(co):
        if co.z > -0.3:
            return (*LIP[:3], 1.0)
        band = int((-co.z + 0.6 * noise(co.x, co.y, 0.4, 30)) / 0.9) % len(CLIFF)
        deep = smooth(-8.6, -2.0, co.z)
        return (*mix(mix(CLIFF[band], CLIFF[(band + 1) % len(CLIFF)], 0.3), linear("2f5a5e"), (1 - deep) * 0.55)[:3], 1.0)

    m._add(part, (0, 0, 0), (0, 0, 0), color, 0.0, shell=False, soft=True, vary=0.0)
    # Rocks along the edge and standing in the sea.
    for i in range(0, SAMPLES, 7):
        angle = math.tau * (i + m.random.random() * 3) / SAMPLES
        r = radii[i] * m.random.uniform(0.97, 1.0)
        s = m.random.uniform(0.35, 0.7)
        m.ball((math.cos(angle) * r, math.sin(angle) * r, -0.15), (s, s * 0.8, s * 0.5), m.random.choice(CLIFF[:3]),
               rows=4, sides=7, jitter=0.06, shade=0.4)
    for u, v, s in [(-26, -14, 3.0), (25, -12, 2.5), (-30, 8, 4.0), (29, 9, 3.5), (-22, -18, 1.6), (21, -17, 1.2)]:
        m.tube(P(u, v, SEA - 1.0 + s * 1.2), s, s * 0.55, s * 2.4, CLIFF[1], sides=7, jitter=0.25, shade=0.5)
        m.ball(P(u, v, SEA - 1.0 + s * 2.4), (s * 0.62, s * 0.6, s * 0.3), LIP, rows=4, sides=7, jitter=0.1)
    return m.build()


# --- Paths --------------------------------------------------------------------------------------------------------------

STONE_PATHS = [([(0, -10.6), (0, -6), (0, -3.2)], 3.2), ([(0, 3.2), (0, 6.6)], 3.0), ([(-3.2, 0.5), (-8.5, 1.5)], 2.6),
               ([(3.2, 0.5), (8.0, 0.5)], 2.6)]
EARTH_PATHS = [([(-2, -7.5), (-6.5, -7.0), (-8.6, -6.4)], 1.4), ([(2, -7.5), (8.5, -5.5)], 1.4)]


def flagstones(m, points, width, z=0.0):
    """Stones of uneven size along a path, on a bed of earth; a few missing, a few with moss."""
    for (u0, v0), (u1, v1) in zip(points, points[1:]):
        a, b = Vector((u0, v0)), Vector((u1, v1))
        length = (b - a).length
        along = (b - a).normalized()
        side = Vector((-along.y, along.x))
        turn = SQUARE + math.atan2(along.y, along.x)
        bed = [a - side * width * 0.56 - along * 0.2, b - side * width * 0.56 + along * 0.2,
               b + side * width * 0.56 + along * 0.2, a + side * width * 0.56 - along * 0.2]
        m.flat([P(p.x, p.y, z + 0.02) for p in bed], SOIL_DARK)
        across = max(2, round(width / 0.62))
        step = 0.66
        for k in range(int(length / step) + 1):
            for j in range(across):
                if m.random.random() < 0.05:
                    continue
                t = (j + 0.5) / across - 0.5
                spot = a + along * (k * step + m.random.uniform(-0.05, 0.05)) + side * (t * width + m.random.uniform(-0.05, 0.05))
                size = (step * m.random.uniform(0.78, 0.92), width / across * m.random.uniform(0.78, 0.92), 0.05)
                color = MOSS if m.random.random() < 0.08 else m.random.choice(STONE)
                m.box(P(spot.x, spot.y, z + 0.035), size, color, bevel=0.025, jitter=0.012,
                      turn=(0, 0, turn + m.random.uniform(-0.08, 0.08)), shade=0.3, shell=False)


def earth(m, points, width):
    for (u0, v0), (u1, v1) in zip(points, points[1:]):
        a, b = Vector((u0, v0)), Vector((u1, v1))
        along = (b - a).normalized()
        side = Vector((-along.y, along.x))
        count = int((b - a).length / 0.35)
        for k in range(count + 1):
            spot = a + (b - a) * (k / count) + side * m.random.uniform(-0.12, 0.12)
            r = width * m.random.uniform(0.5, 0.62)
            m.tube(P(spot.x, spot.y, 0.006 + k % 2 * 0.002), r, r, 0.008, SOIL, sides=10, shell=False, vary=0.04)
        for _ in range(count // 2):
            spot = a + (b - a) * m.random.random() + side * m.random.uniform(-width, width) * 0.4
            s = m.random.uniform(0.05, 0.1)
            m.ball(P(spot.x, spot.y, s * 0.3), (s, s, s * 0.6), m.random.choice(STONE), rows=3, sides=5, shell=False)


def paths():
    m = Model("paths", 303, outline=0)
    for points, width in STONE_PATHS:
        flagstones(m, points, width)
    for points, width in EARTH_PATHS:
        earth(m, points, width)
    return m.build()


# --- The places ---------------------------------------------------------------------------------------------------------

def great_sigil():
    u0, v0 = PLACES["sigil"]
    m = Model("sigil", 310, outline=0.025)
    floor = Model("sigil_floor", 311, outline=0)
    center = Vector((u0, v0))
    # A round of curved blocks, a disc of stones inside, a ring of runes that glow.
    for i in range(28):
        a0, a1 = math.tau * i / 28, math.tau * (i + 0.94) / 28
        rim = [center + Vector((math.cos(a), math.sin(a))) * r for a, r in ((a0, 2.75), (a1, 2.75), (a1, 3.45), (a0, 3.45))]
        color = STONE_DARK if i % 2 else STONE_DEEP
        floor.flat([P(p.x, p.y, 0.09) for p in rim][::-1], color)
        for p0, p1 in ((rim[2], rim[3]),):
            floor.flat([P(p1.x, p1.y, 0.0), P(p0.x, p0.y, 0.0), P(p0.x, p0.y, 0.09), P(p1.x, p1.y, 0.09)], STONE_DEEP)
    for ring, count, r0, r1 in ((0, 8, 0.9, 1.75), (1, 16, 1.75, 2.75)):
        for i in range(count):
            a0, a1 = math.tau * (i + 0.04) / count + ring * 0.2, math.tau * (i + 0.96) / count + ring * 0.2
            stones = [center + Vector((math.cos(a), math.sin(a))) * r for a, r in ((a0, r0 + 0.03), (a1, r0 + 0.03), (a1, r1 - 0.03), (a0, r1 - 0.03))]
            floor.flat([P(p.x, p.y, 0.05) for p in stones][::-1], floor.random.choice(STONE))
    # Layers at least 2 cm apart: closer, the far camera mixes them up and they flicker.
    floor.tube(P(u0, v0, 0.01), 3.45, 3.45, 0.02, STONE_DEEP, sides=48, shell=False)
    for i in range(48):
        if i % 6 == 0:
            continue
        a0, a1 = math.tau * i / 48, math.tau * (i + 0.6) / 48
        glyph = [center + Vector((math.cos(a), math.sin(a))) * r for a, r in ((a0, 2.18), (a1, 2.22), (a1, 2.36), (a0, 2.32))]
        floor.flat([P(p.x, p.y, 0.07) for p in glyph][::-1], SIGIL_SOFT)
    for i in range(8):
        a = math.tau * i / 8
        spot = center + Vector((math.cos(a), math.sin(a))) * 3.1
        floor.box(P(spot.x, spot.y, 0.1), (0.34, 0.34, 0.04), SIGIL, bevel=0, turn=(0, 0, SQUARE + a + math.pi / 4), shell=False)
    # Four standing stones with a glowing band.
    for i in range(4):
        a = math.radians(45 + 90 * i)
        spot = center + Vector((math.cos(a), math.sin(a))) * 3.6
        a += SQUARE
        m.box(P(spot.x, spot.y, 0.15), (0.7, 0.7, 0.3), GREY_DARK, jitter=0.02, turn=(0, 0, a))
        m.box(P(spot.x, spot.y, 1.15), (0.42, 0.42, 1.8), GREY, top=0.7, bevel=0.05, jitter=0.02, turn=(0, 0, a), shade=0.35)
        m.box(P(spot.x, spot.y, 2.15), (0.26, 0.26, 0.22), GREY_LIGHT, top=0.2, jitter=0.01, turn=(0, 0, a))
        m.box(P(spot.x, spot.y, 1.5), (0.44, 0.44, 0.09), SIGIL, bevel=0, turn=(0, 0, a), shell=False)
    # The foot of the crystal: three octagonal steps and a cradle.
    for k, (r, h) in enumerate(((0.95, 0.25), (0.72, 0.3), (0.5, 0.5))):
        z = sum(x[1] for x in ((0.95, 0.25), (0.72, 0.3), (0.5, 0.5))[:k])
        m.tube(P(u0, v0, z + h / 2), r, r * 0.95, h, GREY if k % 2 else GREY_DARK, sides=8, bevel=0.03, turn=(0, 0, math.pi / 8))
    m.tube(P(u0, v0, 1.12), 0.35, 0.55, 0.14, GOLD, sides=8, turn=(0, 0, math.pi / 8))
    for i in range(4):
        a = math.tau * i / 4 + math.pi / 4
        m.tendril([P(u0 + math.cos(a) * 0.4, v0 + math.sin(a) * 0.4, 1.15), P(u0 + math.cos(a) * 0.62, v0 + math.sin(a) * 0.62, 1.55),
                   P(u0 + math.cos(a) * 0.45, v0 + math.sin(a) * 0.45, 1.95)], [0.07, 0.05, 0.02], GOLD, sides=5)
    floor.build()
    m.build()
    # The crystal and its shards: they turn in the game.
    c = Model("spin_crystal", 312, outline=0.02)
    c.loft([(-0.95, 0.001, 0.001), (-0.2, 0.5, 0.5), (0.15, 0.48, 0.48), (1.05, 0.001, 0.001)], CRYSTAL, sides=6, smooth=False,
           at=P(u0, v0, 2.55))
    c.loft([(-0.55, 0.001, 0.001), (-0.1, 0.27, 0.27), (0.6, 0.001, 0.001)], SIGIL, sides=5, smooth=False, at=P(u0, v0, 2.6),
           turn=(0, 0, 0.6))
    for i in range(3):
        a = math.tau * i / 3
        c.loft([(-0.22, 0.001, 0.001), (0.0, 0.11, 0.11), (0.26, 0.001, 0.001)], CRYSTAL, sides=4, smooth=False,
               at=P(u0 + math.cos(a) * 1.25, v0 + math.sin(a) * 1.25, 2.3 + 0.25 * i), turn=(0.3 * i, 0.2, a))
    crystal = c.build()
    return crystal


def brazier(m, u, v):
    for i in range(3):
        a = math.tau * i / 3 + 0.3
        m.tendril([P(u + math.cos(a) * 0.42, v + math.sin(a) * 0.42, 0.0), P(u + math.cos(a) * 0.26, v + math.sin(a) * 0.26, 0.6),
                   P(u + math.cos(a) * 0.3, v + math.sin(a) * 0.3, 1.0)], [0.05, 0.045, 0.04], linear("3a3530"), sides=5)
    m.tube(P(u, v, 1.05), 0.22, 0.42, 0.26, linear("4a4540"), sides=10, bevel=0.03)
    m.tube(P(u, v, 1.19), 0.4, 0.4, 0.04, GOLD, sides=10)
    for k, (r, h) in enumerate(((0.33, 0.62), (0.24, 0.85), (0.13, 0.95))):
        m.loft([(0, r, r), (h * 0.35, r * 0.8, r * 0.8), (h, 0.001, 0.001)], FIRE[2 - k], sides=7, at=P(u, v, 1.2),
               turn=(0, 0, k), shell=False)


def gate_of_duels():
    u0, v0 = PLACES["gate"]
    m = Model("gate", 320, outline=0.03)
    floor = Model("gate_floor", 321, outline=0)
    # The dais: two low steps of slabs.
    for k, (w, d, z) in enumerate(((6.6, 3.1, 0.0), (5.6, 2.5, 0.06))):
        for i in range(int(w / 0.8)):
            for j in range(int(d / 0.8)):
                x = -w / 2 + (i + 0.5) * w / int(w / 0.8)
                y = -d / 2 + (j + 0.5) * d / int(d / 0.8)
                floor.box(P(u0 + x, v0 - 0.6 + k * 0.3 + y, z), (w / int(w / 0.8) * 0.96, d / int(d / 0.8) * 0.96, 0.06),
                          STONE_DARK if k == 0 else floor.random.choice(STONE), bevel=0.02, turn=(0, 0, SQUARE), shell=False)
    # Two pillars of blocks, a base and a capital each, the lintel with its keystone.
    for side in (-1, 1):
        x = u0 + side * 2.1
        m.box(P(x, v0, 0.12), (1.2, 1.2, 0.35), GREY_DARK, jitter=0.02, turn=(0, 0, SQUARE))
        for k in range(6):
            m.box(P(x, v0, 0.47 + k * 0.7), (0.86, 0.86, 0.66), m.random.choice([GREY, GREY_LIGHT, GREY]), bevel=0.05,
                  jitter=0.025, turn=(0, 0, SQUARE + m.random.uniform(-0.05, 0.05)), shade=0.25)
        m.box(P(x, v0, 4.62), (1.1, 1.1, 0.3), GREY_LIGHT, jitter=0.02, turn=(0, 0, SQUARE))
        brazier(m, u0 + side * 3.9, v0 - 1.6)
    for k in range(7):
        x = u0 - 2.7 + k * 0.9
        m.box(P(x, v0, 4.77), (0.86, 1.0, 0.75), GREY_LIGHT if k == 3 else GREY, bevel=0.05, jitter=0.02,
              turn=(0, 0, SQUARE + m.random.uniform(-0.03, 0.03)), shade=0.2)
    m.box(P(u0, v0, 5.55), (6.4, 1.15, 0.22), GREY_DARK, jitter=0.02, turn=(0, 0, SQUARE))
    m.box(P(u0, v0 - 0.52, 4.85), (1.0, 0.1, 0.7), GOLD, turn=(0, 0, SQUARE))
    m.box(P(u0, v0 - 0.58, 4.85), (0.55, 0.06, 0.45), GOLD_GLOW, bevel=0, turn=(0, 0, SQUARE), shell=False)
    # Banners under the lintel.
    for side in (-1, 1):
        x = u0 + side * 1.05
        base = at(x, v0 - 0.5, 4.4)

        def place(a, b, base=base):
            sway = 0.05 * math.sin(b * 3.0)
            return tuple(base + RIGHT * (a - 0.5) * 0.7 - UP * sway + Vector((0, 0, -b * 2.6)) - RIGHT * 0 * b)
        m.cloth(place, 3, 6, tuple(UP * 0.04), BANNER, smooth=True)
        m.box(P(x, v0 - 0.5, 4.42), (0.85, 0.08, 0.08), GOLD, turn=(0, 0, SQUARE))
        m.flat([P(x - 0.15, v0 - 0.55, 2.4), P(x + 0.15, v0 - 0.55, 2.4), P(x, v0 - 0.55, 1.9)][::-1], GOLD)
    floor.build()
    return m.build()


def statue(m, u, v, hero, turn):
    """A hero in stone on a pedestal, a mantle and a gem of its class color."""
    color = linear(HEROES[hero])
    m.box(P(u, v, 0.15), (1.45, 1.45, 0.3), GREY_DARK, jitter=0.02, turn=(0, 0, turn))
    m.box(P(u, v, 0.65), (1.1, 1.1, 0.75), GREY, bevel=0.06, jitter=0.015, turn=(0, 0, turn), shade=0.3)
    m.box(P(u, v, 1.08), (1.25, 1.25, 0.12), GREY_LIGHT, jitter=0.01, turn=(0, 0, turn))
    face = Vector((math.cos(turn), math.sin(turn), 0))
    plaque = at(u, v, 0.66) + face * 0.56
    m.box(tuple(plaque), (0.08, 0.55, 0.3), color, bevel=0.02, turn=(0, 0, turn))
    base = at(u, v, 1.14)
    stone = GREY_LIGHT
    for side in (-1, 1):
        foot = base + Vector((-face.y, face.x, 0)) * side * 0.16
        m.tube(tuple(foot + Vector((0, 0, 0.45))), 0.13, 0.11, 0.9, stone, sides=7)
    m.loft([(0.0, 0.33, 0.24), (0.45, 0.38, 0.27), (0.8, 0.3, 0.22)], stone, sides=8, at=tuple(base + Vector((0, 0, 0.85))),
           turn=(0, 0, turn))
    m.ball(tuple(base + Vector((0, 0, 1.92))), (0.23, 0.23, 0.26), stone, rows=5, sides=8)
    for side in (-1, 1):
        arm = Vector((-face.y, face.x, 0)) * side
        m.tendril([tuple(base + Vector((0, 0, 1.55)) + arm * 0.36), tuple(base + Vector((0, 0, 1.2)) + arm * 0.44 + face * 0.1),
                   tuple(base + Vector((0, 0, 1.05)) + arm * 0.4 + face * 0.25)], [0.1, 0.08, 0.07], stone, sides=6)
    # The mantle, from the shoulders down the back, in the class color.
    back = base - face * 0.2

    def place(a, b):
        return tuple(back + Vector((-face.y, face.x, 0)) * (a - 0.5) * (0.7 + b * 0.25) - face * b * 0.18 + Vector((0, 0, 1.62 - b * 1.4)))
    m.cloth(place, 3, 4, tuple(-face * 0.04), color, smooth=True)
    m.loft([(-0.2, 0.001, 0.001), (0, 0.12, 0.12), (0.22, 0.001, 0.001)], (*color[:3], 0.3), sides=5, smooth=False,
           at=tuple(base + face * 0.42 + Vector((0, 0, 1.25))))


def hero_statues():
    m = Model("statues", 330, outline=0.025)
    heroes = ["pyra", "kael", "warden", "shade", "nyra", "morgrave"]
    sigil = Vector(PLACES["sigil"])
    for i, hero in enumerate(heroes):
        a = math.radians(120 + i * 24)
        u, v = -6.5 + 7.0 * math.cos(a), 2.6 + 5.6 * math.sin(a)
        look = at(sigil.x, sigil.y) - at(u, v)
        statue(m, u, v, hero, math.atan2(look.y, look.x))
    return m.build()


def training_ring():
    u0, v0 = PLACES["dummy"]
    m = Model("ring", 340, outline=0.022)
    floor = Model("ring_floor", 341, outline=0)
    floor.tube(P(u0, v0, 0.01), 3.0, 3.0, 0.02, SOIL, sides=36, shell=False)
    floor.tube(P(u0, v0, 0.025), 2.6, 2.6, 0.03, linear("9a7f58"), sides=36, shell=False)
    for _ in range(40):
        a, r = floor.random.uniform(0, math.tau), floor.random.uniform(0.3, 2.8)
        s = floor.random.uniform(0.04, 0.09)
        floor.ball(P(u0 + math.cos(a) * r, v0 + math.sin(a) * r, 0.02), (s, s, s * 0.5), STRAW_DARK, rows=3, sides=4, shell=False)
    # Posts and a sagging rope, open toward the Sigil.
    posts = []
    for i in range(14):
        a = math.tau * i / 14
        if abs(math.sin(a)) < 0.25 and math.cos(a) < 0:
            posts.append(None)
            continue
        spot = (u0 + 3.0 * math.cos(a), v0 + 3.0 * math.sin(a))
        m.tube(P(*spot, 0.45), 0.09, 0.075, 0.9, WOOD_DARK if i % 2 else WOOD, sides=6, jitter=0.01,
               turn=(m.random.uniform(-0.06, 0.06), m.random.uniform(-0.06, 0.06), 0))
        m.tube(P(*spot, 0.92), 0.1, 0.06, 0.06, WOOD_DARK, sides=6)
        posts.append(spot)
    for a, b in zip(posts, posts[1:] + posts[:1]):
        if a is None or b is None:
            continue
        mid = ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2)
        m.tendril([P(*a, 0.8), P(*mid, 0.66), P(*b, 0.8)], [0.025, 0.025, 0.025], ROPE, sides=4)
    # The dummy: a stand, a post, straw body, sack head, a target on the chest.
    m.tube(P(u0, v0, 0.08), 0.5, 0.45, 0.16, WOOD_DARK, sides=8)
    m.tube(P(u0, v0, 0.95), 0.08, 0.08, 1.7, WOOD, sides=6)
    m.loft([(0.0, 0.2, 0.17), (0.25, 0.32, 0.26), (0.65, 0.3, 0.24), (0.8, 0.16, 0.14)], STRAW, sides=9, at=P(u0, v0, 0.95))
    for z in (1.05, 1.4):
        m.tube(P(u0, v0, z), 0.33, 0.33, 0.05, ROPE, sides=9)
    m.tube(P(u0, v0, 1.62), 0.06, 0.06, 1.3, WOOD, sides=6, turn=(0, math.pi / 2, SQUARE))
    m.ball(P(u0, v0, 1.95), (0.2, 0.2, 0.22), linear("cdb48a"), rows=5, sides=8)
    toward = (at(0, 0) - at(u0, v0)).normalized()
    chest = at(u0, v0, 1.3) + toward * 0.3
    for r, color in ((0.17, linear("f1e8d2")), (0.11, linear("b3202f")), (0.05, linear("f1e8d2"))):
        m.tube(tuple(chest + toward * (0.2 - r) * 0.05), r, r, 0.02, color, sides=12,
               turn=(math.pi / 2, 0, math.atan2(toward.y, toward.x) + math.pi / 2), shell=False)
    # Barrels and crates by the ring.
    for k, (du, dv) in enumerate(((2.9, 2.3), (3.5, 1.6))):
        m.tube(P(u0 + du, v0 + dv, 0.4), 0.32, 0.32, 0.8, WOOD, sides=10, bevel=0.03)
        for z in (0.15, 0.65):
            m.tube(P(u0 + du, v0 + dv, z), 0.335, 0.335, 0.06, linear("4a4540"), sides=10)
    m.box(P(u0 + 3.2, v0 + 2.9, 0.25), (0.55, 0.55, 0.5), WOOD_DARK, turn=(0, 0, SQUARE + 0.3))
    floor.build()
    return m.build()


def lectern():
    u0, v0 = PLACES["lectern"]
    m = Model("lectern", 345, outline=0.022)
    toward = (at(*PLACES["sigil"]) - at(u0, v0)).normalized()
    turn = math.atan2(toward.y, toward.x)
    m.box(P(u0, v0, 0.06), (0.8, 0.8, 0.12), GREY_DARK, turn=(0, 0, turn))
    m.tube(P(u0, v0, 0.6), 0.12, 0.09, 1.0, WOOD_DARK, sides=6)
    m.box(P(u0, v0, 1.15), (0.7, 0.9, 0.08), WOOD, turn=(0, 0.45, turn))
    for side in (-1, 1):
        m.box(tuple(at(u0, v0, 1.22) + Vector((-toward.y, toward.x, 0)) * side * 0.2), (0.5, 0.38, 0.03), PAGE, bevel=0.01,
              turn=(0, 0.45, turn), shell=False)
    m.tube(tuple(at(u0, v0, 0.0) - toward * 0.55 + Vector((0, 0, 0.18))), 0.12, 0.12, 0.36, GREY, sides=8)
    m.tube(tuple(at(u0, v0, 0.0) - toward * 0.55 + Vector((0, 0, 0.46))), 0.04, 0.04, 0.2, PAGE, sides=6)
    m.loft([(0, 0.035, 0.035), (0.14, 0.001, 0.001)], FIRE[0], sides=5, at=tuple(at(u0, v0, 0.0) - toward * 0.55 + Vector((0, 0, 0.56))),
           shell=False)
    for i in range(3):
        m.box(tuple(at(u0, v0, 0.08 + i * 0.09) + toward * 0.6 + Vector((-toward.y, toward.x, 0)) * 0.3), (0.3, 0.22, 0.08),
              [BANNER, BLUE, GOLD][i], turn=(0, 0, turn + i * 0.3), bevel=0.01)
    return m.build()


def fountain():
    u0, v0 = PLACES["fountain"]
    m = Model("fountain", 350, outline=0.025)
    for i in range(12):
        a = math.tau * i / 12
        spot = (u0 + 1.9 * math.cos(a), v0 + 1.9 * math.sin(a))
        m.box(P(*spot, 0.27), (0.5, 0.98, 0.55), m.random.choice(STONE), bevel=0.04, jitter=0.015, turn=(0, 0, SQUARE + a), shade=0.3)
        m.box(P(*spot, 0.58), (0.6, 1.02, 0.1), STONE[2], bevel=0.02, turn=(0, 0, SQUARE + a))
    m.tube(P(u0, v0, 0.05), 1.75, 1.75, 0.1, STONE_DEEP, sides=24)
    m.tube(P(u0, v0, 0.7), 0.32, 0.26, 1.4, GREY, sides=8, bevel=0.03)
    m.tube(P(u0, v0, 1.5), 0.25, 0.75, 0.3, GREY_LIGHT, sides=12, bevel=0.03)
    m.tube(P(u0, v0, 1.85), 0.12, 0.09, 0.45, GREY, sides=8)
    m.ball(P(u0, v0, 2.15), (0.17, 0.17, 0.17), SIGIL, rows=4, sides=8)
    m.build()
    w = Model("water_fountain", 351, outline=0)
    w.tube(P(u0, v0, 0.42), 1.72, 1.72, 0.04, WATER, sides=24, shell=False)
    w.tube(P(u0, v0, 1.62), 0.68, 0.68, 0.04, WATER, sides=12, shell=False)
    return w.build()


POND = [(10.5, 7.2, 1.8), (12.5, 6.4, 1.4), (9.0, 6.0, 1.1)]


def pond():
    """One shape from three discs, a sandy shore, reeds, lily pads with flowers."""
    center = Vector((10.7, 6.6))
    radii = []
    count = 48
    for i in range(count):
        way = Vector((math.cos(math.tau * i / count), math.sin(math.tau * i / count)))
        best = 0.0
        for u, v, r in POND:
            c = Vector((u, v)) - center
            # Farthest point of the disc along the ray from the center.
            along = c.dot(way)
            gap = r * r - (c.length_squared - along * along)
            if gap > 0:
                best = max(best, along + math.sqrt(gap))
        radii.append(best)
    m = Model("pond_shore", 360, outline=0)
    w = Model("water_pond", 361, outline=0)
    for i in range(count):
        j = (i + 1) % count
        a, b = (math.tau * k / count for k in (i, j))
        ring = lambda angle, r, z=0.012: P(center.x + math.cos(angle) * r, center.y + math.sin(angle) * r, z)
        # Sand just above the grass, the water above the sand: the ground has no hole.
        m.flat([ring(a, radii[i] + 0.45), ring(b, radii[j] + 0.45), ring(b, radii[j] * 0.98), ring(a, radii[i] * 0.98)], SAND)
        w.flat([P(center.x, center.y, 0.022), ring(a, radii[i], 0.022), ring(b, radii[j], 0.022)], WATER)
    for i in range(0, count, 2):
        a = math.tau * i / count + m.random.uniform(0, 0.1)
        r = radii[i] + m.random.uniform(0.1, 0.4)
        s = m.random.uniform(0.12, 0.25)
        m.ball(P(center.x + math.cos(a) * r, center.y + math.sin(a) * r, s * 0.25), (s, s * 0.8, s * 0.6), m.random.choice(CLIFF[:3]),
               rows=3, sides=6, jitter=0.03)
    reeds = Model("pond", 362, outline=0.015)
    for i in range(0, count, 3):
        if m.random.random() < 0.4:
            continue
        a = math.tau * i / count
        r = radii[i] * 0.92
        base = Vector((center.x + math.cos(a) * r, center.y + math.sin(a) * r))
        for _ in range(4):
            spot = base + Vector((reeds.random.uniform(-0.2, 0.2), reeds.random.uniform(-0.2, 0.2)))
            h = reeds.random.uniform(0.6, 1.1)
            lean = Vector((reeds.random.uniform(-0.15, 0.15), reeds.random.uniform(-0.15, 0.15), 0))
            reeds.tendril([P(spot.x, spot.y, -0.05), tuple(at(spot.x, spot.y, h * 0.6) + lean * 0.5), tuple(at(spot.x, spot.y, h) + lean)],
                          [0.03, 0.02, 0.005], REED, sides=4)
            if reeds.random.random() < 0.4:
                reeds.tube(tuple(at(spot.x, spot.y, h * 0.85) + lean * 0.85), 0.04, 0.04, 0.16, linear("6b4a30"), sides=5)
    for _ in range(7):
        a, r = reeds.random.uniform(0, math.tau), reeds.random.uniform(0.3, 1.2)
        spot = center + Vector((math.cos(a), math.sin(a))) * r
        reeds.tube(P(spot.x, spot.y, 0.0), 0.28, 0.28, 0.02, LILY, sides=9, shell=False)
        if reeds.random.random() < 0.5:
            reeds.ball(P(spot.x, spot.y, 0.07), (0.09, 0.09, 0.06), FLOWERS[1], rows=3, sides=6)
    m.build()
    reeds.build()
    return w.build()


def tree(m, u, v, size):
    base = at(u, v)
    lean = Vector((m.random.uniform(-0.15, 0.15), m.random.uniform(-0.15, 0.15), 0)) * size
    for i in range(4):
        a = math.tau * i / 4 + m.random.uniform(0, 1)
        m.tendril([tuple(base + Vector((math.cos(a), math.sin(a), 0)) * 0.55 * size + Vector((0, 0, -0.05))),
                   tuple(base + Vector((math.cos(a), math.sin(a), 0)) * 0.2 * size + Vector((0, 0, 0.3 * size)))],
                  [0.1 * size, 0.16 * size], BARK, sides=5)
    trunk = [base, base + Vector((0, 0, 1.1 * size)) + lean * 0.5, base + Vector((0, 0, 2.1 * size)) + lean]
    m.tendril([tuple(p) for p in trunk], [0.3 * size, 0.22 * size, 0.15 * size], BARK, sides=7)
    top = trunk[-1] + Vector((0, 0, 0.6 * size))
    for i in range(7):
        a = math.tau * i / 7 + m.random.uniform(-0.3, 0.3)
        r = (0.0 if i == 0 else m.random.uniform(0.8, 1.15)) * size
        z = (0.7 if i == 0 else m.random.uniform(-0.25, 0.35)) * size
        s = m.random.uniform(0.95, 1.25) * size * (1.15 if i == 0 else 1.0)
        m.ball(tuple(top + Vector((math.cos(a) * r, math.sin(a) * r, z))), (s, s, s * 0.82), m.random.choice(LEAVES),
               rows=5, sides=8, jitter=0.06 * size, shade=0.5)


def bush(m, u, v, size, flowers=False):
    for i in range(3):
        a = math.tau * i / 3 + m.random.uniform(0, 1)
        s = size * m.random.uniform(0.6, 0.85)
        spot = at(u, v, s * 0.55) + Vector((math.cos(a), math.sin(a), 0)) * size * 0.4
        m.ball(tuple(spot), (s, s, s * 0.75), m.random.choice(LEAVES), rows=4, sides=7, jitter=0.03, shade=0.5)
    if flowers:
        color = m.random.choice(FLOWERS)
        for _ in range(6):
            a = m.random.uniform(0, math.tau)
            spot = at(u, v, size * 0.9) + Vector((math.cos(a), math.sin(a), m.random.uniform(-0.3, 0.1))) * size * 0.75
            m.ball(tuple(spot), (0.07, 0.07, 0.06), color, rows=3, sides=5, shell=False)


TREES = [(-17.0, 6.5, 1.3), (-15.5, 9.0, 1.0), (16.0, 7.5, 1.2), (-17.5, -5.0, 1.1), (17.0, -5.5, 1.2), (-4.0, 9.5, 0.8),
         (5.0, 9.8, 0.9), (14.0, 3.0, 0.8)]
BUSHES = [(-14.0, -8.0), (-7.0, -4.0), (12.5, -7.8), (5.5, -8.4), (-5.8, -8.6), (15, 1), (-15, 2.5), (6, 6.5), (-3, 5.5), (3.2, 5.0)]


def greenery():
    m = Model("trees", 370, outline=0.03)
    for u, v, s in TREES:
        tree(m, u, v, s)
    m.build()
    b = Model("bushes", 371, outline=0.02)
    for k, (u, v) in enumerate(BUSHES):
        bush(b, u, v, 0.62, flowers=k % 2 == 0)
    b.build()
    # Flowers and stones in the grass, away from the paths and places.
    f = Model("flowers", 372, outline=0)
    taken = [Vector(p) for p in PLACES.values()] + [Vector((u, v)) for u, v, _ in TREES]
    for _ in range(220):
        u, v = f.random.uniform(-17, 17), f.random.uniform(-9, 10)
        spot = Vector((u, v))
        if any((spot - t).length < 3.0 for t in taken) or abs(u) < 2.0 or (abs(v - 0.8) < 1.6 and abs(u) < 9):
            continue
        if f.random.random() < 0.8:
            color = f.random.choice(FLOWERS)
            for _ in range(3):
                d = Vector((f.random.uniform(-0.2, 0.2), f.random.uniform(-0.2, 0.2)))
                f.tube(P(u + d.x, v + d.y, 0.06), 0.012, 0.012, 0.12, GRASS_DARK, sides=3, shell=False)
                f.ball(P(u + d.x, v + d.y, 0.13), (0.05, 0.05, 0.035), color, rows=3, sides=5, shell=False)
        else:
            s = f.random.uniform(0.08, 0.18)
            f.ball(P(u, v, s * 0.2), (s, s * 0.8, s * 0.5), f.random.choice(STONE), rows=3, sides=6, jitter=0.02, shell=False)
    return f.build()


def arrival():
    m = Model("arrival", 380, outline=0.025)
    for i in range(10):
        z = -0.18 * (i + 1)
        m.box(P(0, -10.4 - i * 0.42, z), (3.4, 0.5, 0.2), m.random.choice(STONE), bevel=0.03, jitter=0.015, turn=(0, 0, SQUARE), shade=0.3)
        for side in (-1, 1):
            m.box(P(side * 1.9, -10.4 - i * 0.42, z + 0.12), (0.4, 0.5, 0.45), GREY_DARK, jitter=0.02, turn=(0, 0, SQUARE))
    for side in (-1, 1):
        x = side * 2.2
        m.box(P(x, -9.4, 0.15), (0.7, 0.7, 0.3), GREY_DARK, turn=(0, 0, SQUARE))
        m.tube(P(x, -9.4, 1.5), 0.13, 0.1, 2.8, WOOD_DARK, sides=6)
        m.tube(P(x, -9.4, 2.95), 0.12, 0.12, 0.12, GOLD, sides=6)
        top = at(x, -9.4, 2.65) + RIGHT * side * 0.0

        def place(a, b, top=top, side=side):
            return tuple(top + RIGHT * (a - 0.5) * 0.6 - UP * 0.14 + Vector((0, 0, -b * 1.7)) + RIGHT * 0.03 * math.sin(b * 4))
        m.cloth(place, 2, 5, tuple(-UP * 0.04), BLUE, smooth=True)
        m.box(P(x, -9.55, 2.66), (0.75, 0.08, 0.06), GOLD, turn=(0, 0, SQUARE))
        m.ball(P(x, -9.55, 1.6), (0.12, 0.04, 0.12), GOLD_GLOW, rows=4, sides=6, shell=False)
    return m.build()


def mark(kind, point):
    """An empty the game finds by its name (mark_<kind>_<n>) to put life there: fire, motes, spray, fireflies."""
    import bpy
    count = sum(1 for o in bpy.context.scene.objects if o.name.startswith("mark_" + kind + "_"))
    holder = bpy.data.objects.new("mark_%s_%d" % (kind, count), None)
    holder.location = point
    bpy.context.scene.collection.objects.link(holder)


def marks():
    gate, sigil, fountain = PLACES["gate"], PLACES["sigil"], PLACES["fountain"]
    for side in (-1, 1):
        mark("fire", at(gate[0] + side * 3.9, gate[1] - 1.6, 1.3))
    mark("sigil", at(sigil[0], sigil[1], 0.1))
    mark("crystal", at(sigil[0], sigil[1], 2.6))
    mark("spray", at(fountain[0], fountain[1], 2.2))
    mark("pond", at(10.7, 6.6, 0.4))
    for u, v, s in TREES:
        mark("tree", at(u, v, 2.9 * s))
    for u, v in [(-12, -6.5), (6.5, -7.5), (-9, 7.5), (13.5, -3.5)]:
        mark("meadow", at(u, v, 0.5))


def build_all():
    radii = outline()
    marks()
    ground(radii)
    cliff(radii)
    paths()
    great_sigil()
    gate_of_duels()
    hero_statues()
    training_ring()
    lectern()
    fountain()
    pond()
    greenery()
    arrival()


# --- Light, computed once -----------------------------------------------------------------------------------------------

# Where warm or magic light falls: (u, v, height, color, reach, strength).
LIGHTS = [(PLACES["gate"][0] - 3.9, PLACES["gate"][1] - 1.6, 1.4, "ffa040", 4.2, 1.8),
          (PLACES["gate"][0] + 3.9, PLACES["gate"][1] - 1.6, 1.4, "ffa040", 4.2, 1.8),
          (PLACES["sigil"][0], PLACES["sigil"][1], 2.6, "b48cff", 5.5, 1.3),
          (PLACES["fountain"][0], PLACES["fountain"][1], 2.1, "c9a6ff", 2.6, 0.8),
          (PLACES["lectern"][0], PLACES["lectern"][1], 0.6, "ffc46b", 1.3, 0.6),
          (-2.2, -9.55, 1.6, "ffcf6b", 1.6, 0.6), (2.2, -9.55, 1.6, "ffcf6b", 1.6, 0.6)]
# How dark the corners get: 1 = as Cycles says, 0 = no shade.
SHADE = 0.45


def bake_light():
    """Ambient occlusion from Cycles into the colors, then pools of warm light: soft shade under trees, around feet and
    in corners, light around the braziers and the Sigil, all for nothing at each frame."""
    import bpy
    scene = bpy.context.scene
    try:
        scene.render.engine = "CYCLES"
    except TypeError:
        return
    scene.cycles.samples = 24
    scene.cycles.device = "CPU"
    world = scene.world or bpy.data.worlds.new("World")
    scene.world = world
    world.light_settings.distance = 1.6
    lights = [(at(u, v, z), Vector(linear(c)[:3]), reach, strength) for u, v, z, c, reach, strength in LIGHTS]
    for obj in list(scene.objects):
        if obj.type != "MESH" or obj.name.startswith(("water", "spin")):
            continue
        mesh = obj.data
        bake = mesh.color_attributes.new("Bake", "FLOAT_COLOR", "CORNER")
        mesh.color_attributes.active_color = bake
        bpy.ops.object.select_all(action="DESELECT")
        obj.select_set(True)
        bpy.context.view_layer.objects.active = obj
        bpy.ops.object.bake(type="AO", target="VERTEX_COLORS")
        paint = mesh.color_attributes["Color"]
        for loop in mesh.loops:
            shade = 1.0 - SHADE * (1.0 - bake.data[loop.index].color[0])
            spot = obj.matrix_world @ mesh.vertices[loop.vertex_index].co
            warm = Vector((1.0, 1.0, 1.0))
            for where, color, reach, strength in lights:
                near = max(0.0, 1.0 - (spot - where).length / reach)
                warm += color * strength * near * near
            c = paint.data[loop.index].color
            paint.data[loop.index].color = (min(1.0, c[0] * shade * warm.x), min(1.0, c[1] * shade * warm.y),
                                            min(1.0, c[2] * shade * warm.z), c[3])
        mesh.color_attributes.remove(bake)
        mesh.color_attributes.active_color = mesh.color_attributes["Color"]
