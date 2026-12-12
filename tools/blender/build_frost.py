"""Builds the Frozen Pass kit. Run: tools/blender/build.sh frost [preview.png]

No ice crystals on the board: those are the walls of Warden.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import kit
import terrain
from kit import Model, linear

FLOOR = linear("b4c0ca")      # Trodden snow: darker than the white of the heaps
FLOOR_DARK = linear("7f8fa0")
CRACK = linear("6d8296")
SNOW = linear("dde7ee")
SNOW_FAR = linear("9db6c9")    # In the shade, so that the eye stays on the board
ICE = linear("8fb9cf")
ROCK = linear("566070")
ROCK_LIGHT = linear("76818f")
PINE = [linear("27463f"), linear("2f544a"), linear("3a6356")]
WOOD = linear("5b4536")
WOOD_CUT = linear("a5825c")
RUNE = linear("8fe4ff", alpha=0.2)
SIGIL = linear("8f62dd", alpha=0.45)
BLADES = [linear("4d7a66"), linear("6b9a80"), linear("3b6456")]


def floors():
    terrain.slab("tile_plain_01", 101, FLOOR, CRACK).build()
    terrain.slab("tile_plain_02", 102, FLOOR, CRACK, cracks=1, patch=SNOW, patches=1).build()
    terrain.slab("tile_plain_03", 103, FLOOR, CRACK, patch=ICE, patches=2).build()
    terrain.slab("tile_plain_04", 104, FLOOR, CRACK, patch=SNOW, patches=4).build()
    terrain.runes(terrain.slab("tile_center", 106, FLOOR, CRACK), FLOOR_DARK, SIGIL).build()
    terrain.soil(terrain.slab("tile_soil", 107, FLOOR, CRACK), FLOOR_DARK).build()


def heap(m, at, size, color=SNOW):
    m.ball(at, size, color, rows=5, sides=9, shell=False, shade=0.2)


def pine(m, height, wide, stages, sides=8):
    """Cones of dark needles, each one with snow on its upper part."""
    m.tube((0, 0, height * 0.12), wide * 0.2, wide * 0.16, height * 0.24, WOOD, sides=6)
    step = height * 0.8 / stages
    for i in range(stages):
        low = wide * (1.0 - i / (stages + 0.6))
        z, tall = height * 0.14 + step * i, step * 1.55
        turn = (m.random.uniform(-0.04, 0.04), m.random.uniform(-0.04, 0.04), m.random.uniform(0, 1))
        m.tube((0, 0, z + tall / 2), low, low * 0.2, tall, PINE[i % 3], sides=sides, turn=turn, jitter=0.012, shade=0.45)
        m.tube((0, 0, z + tall * 0.78), low * 0.68, low * 0.16, tall * 0.5, SNOW, sides=sides, turn=turn, jitter=0.012, shell=False)


def obstacles():
    m = Model("obstacle_rock", 111)
    m.ball((-0.05, 0.02, 0.38), (0.43, 0.4, 0.52), ROCK, rows=5, sides=8, jitter=0.05, shade=0.4)
    m.ball((0.24, -0.24, 0.22), (0.22, 0.2, 0.28), ROCK_LIGHT, rows=4, sides=7, jitter=0.03, shade=0.3)
    heap(m, (-0.05, 0.03, 0.8), (0.31, 0.29, 0.14))
    heap(m, (0.25, -0.23, 0.45), (0.15, 0.14, 0.07))
    m.build()

    m = Model("obstacle_pine", 112)
    heap(m, (0, 0, 0.0), (0.46, 0.46, 0.12))
    pine(m, 1.3, 0.46, 3)
    m.build()

    m = Model("obstacle_waystone", 113)
    m.box((0, 0, 0.1), (0.84, 0.84, 0.2), ROCK, jitter=0.015, shade=0.3)
    m.box((0, 0, 0.6), (0.6, 0.36, 0.86), ROCK_LIGHT, top=0.82, bevel=0.06, jitter=0.012, turn=(0, 0.05, 0), shade=0.35)
    heap(m, (0.04, 0, 1.03), (0.27, 0.18, 0.09))
    heap(m, (-0.28, 0.28, 0.2), (0.2, 0.18, 0.1))
    for way in (-1, 1):
        for z, half in ((0.74, 0.08), (0.5, 0.05)):
            m.flat([(x, way * (0.196 - (z + dz - 0.2) * 0.036), z + dz) for x, dz in ((half, 0), (0, half * 1.4), (-half, 0), (0, -half * 1.4))][::-way], RUNE)
    m.build()

    m = Model("obstacle_logs", 114)
    for row, count in enumerate((3, 2, 1)):
        for i in range(count):
            x, z = (i - (count - 1) / 2) * 0.29, 0.16 + row * 0.26
            y = m.random.uniform(-0.04, 0.04)
            m.tube((x, y, z), 0.145, 0.145, 0.8, WOOD, sides=8, turn=(math.pi / 2, 0, 0), vary=0.1)
            for way in (-1, 1):
                m.tube((x, y + way * 0.405, z), 0.105, 0.105, 0.02, WOOD_CUT, sides=8, turn=(math.pi / 2, 0, 0), shell=False)
    heap(m, (0, 0, 0.82), (0.16, 0.36, 0.08))
    heap(m, (0.27, 0.05, 0.56), (0.12, 0.3, 0.06))
    heap(m, (-0.27, -0.05, 0.56), (0.12, 0.28, 0.06))
    m.build()


def tall_grass():
    for name, seed in (("grass_01", 121), ("grass_02", 122)):
        m = terrain.grass(name, seed, BLADES, SNOW)
        terrain.cushions(m, 0.03, 0.34, SNOW, 4, (0.09, 0.15), 0.07)
        # Snow held by the tips.
        for _ in range(5):
            at = (m.random.uniform(-0.36, 0.36), m.random.uniform(-0.34, 0.34), m.random.uniform(0.44, 0.56))
            m.ball(at, (0.07, 0.06, 0.035), SNOW, rows=4, sides=6, shell=False)
        m.build()


def lake():
    """A hole in the ice. `shore`: one edge, along y = -0.5. `floe`: ice adrift, low in the water."""
    for name, seed in (("shore_01", 131), ("shore_02", 132)):
        m = Model(name, seed, outline=0)
        points = []
        for i in range(8):
            x = -0.5 + i / 7
            points.append((x, -0.5 + (0.1 if i in (0, 7) else m.random.uniform(0.05, 0.17))))
        for a, b in zip(points, points[1:]):
            m.flat([(a[0], -0.5, 0.008), (b[0], -0.5, 0.008), (b[0], b[1], 0.0), (a[0], a[1], 0.0)], SNOW)
            m.flat([(a[0], a[1], 0.0), (b[0], b[1], 0.0), (b[0], b[1] - 0.02, -0.1), (a[0], a[1] - 0.02, -0.1)][::-1], RUNE, vary=0)
            m.flat([(a[0], a[1] - 0.02, -0.1), (b[0], b[1] - 0.02, -0.1), (b[0], -0.49, -0.6), (a[0], -0.49, -0.6)][::-1], linear("2f5873"))
        for _ in range(4):
            x, long = m.random.uniform(-0.42, 0.42), m.random.uniform(0.12, 0.26)
            m.tube((x, -0.44, -0.06 - long / 2), 0.0, 0.03, long, ICE, sides=5)
        m.build()
    m = Model("floe", 133, outline=0)
    for at, r in (((-0.12, 0.1), 0.2), ((0.22, -0.2), 0.12), ((0.2, 0.26), 0.08)):
        terrain.blob(m, at, r * 1.15, 0.01, linear("4d7f9c"))
        terrain.blob(m, at, r, 0.02, linear("7aa6bd"))
    m.build()


def border():
    """Steps around the board, 1 tile long, going out along -Y from the edge of the board (y = 0)."""
    for name, seed, drift in (("border_01", 141, False), ("border_02", 142, True)):
        m = Model(name, seed, outline=0)
        m.box((0, -0.24, -0.61), (0.985, 0.47, 1.0), ROCK_LIGHT, bevel=0.03, shade=0.5)
        m.box((0, -0.68, -0.77), (0.985, 0.42, 0.7), ROCK, bevel=0.03, shade=0.6)
        for near, far, z in ((-0.06, -0.36, -0.1), (-0.52, -0.8, -0.41)):
            # A sheet of snow with a wavy edge, whole from one step to the next.
            xs = [-0.5 + i / 6 for i in range(7)]
            ys = [far if i in (0, 6) else far + m.random.uniform(-0.07, 0.12) for i in range(7)]
            for i in range(6):
                m.flat([(xs[i], ys[i], z), (xs[i + 1], ys[i + 1], z), (xs[i + 1], near, z), (xs[i], near, z)], SNOW, vary=0.01)
                m.flat([(xs[i], ys[i], z - 0.05), (xs[i + 1], ys[i + 1], z - 0.05), (xs[i + 1], ys[i + 1], z), (xs[i], ys[i], z)], SNOW_FAR, vary=0.01)
        if drift:
            m.ball((0.1, -0.46, -0.2), (0.3, 0.3, 0.13), SNOW, rows=5, sides=9, shell=False, shade=0.2)
        m.build()
    m = Model("border_corner", 143)
    m.box((0, 0, -0.55), (1.0, 1.0, 1.15), ROCK, bevel=0.05, jitter=0.01, shade=0.5)
    m.box((0, 0, 0.1), (0.78, 0.78, 0.2), ROCK_LIGHT, bevel=0.04)
    heap(m, (0, 0, 0.2), (0.4, 0.38, 0.1))
    m.box((0, 0, 0.42), (0.2, 0.2, 0.3), RUNE, bevel=0.02)
    for x in (-1, 1):
        for y in (-1, 1):
            m.box((x * 0.13, y * 0.13, 0.42), (0.05, 0.05, 0.36), WOOD, bevel=0.0)
    m.box((0, 0, 0.66), (0.4, 0.4, 0.14), ROCK, top=0.3, bevel=0.0)
    heap(m, (0, 0, 0.72), (0.13, 0.13, 0.06))
    m.build()


def scenery():
    """Around the board, on the frozen lake. Never on a tile."""
    for name, seed, height, wide, stages in (("pine_tall", 151, 4.2, 1.05, 5), ("pine_small", 152, 2.6, 0.8, 4)):
        m = Model(name, seed, outline=0.03)
        heap(m, (0, 0, 0.0), (1.0, 0.95, 0.25), SNOW_FAR)
        pine(m, height, wide, stages, sides=9)
        m.build()
    m = Model("crag", 153, outline=0.03)
    for at, size in (((0, 0, 0.5), (0.8, 0.7, 1.3)), ((0.75, 0.2, 0.2), (0.5, 0.45, 0.7)), ((-0.6, 0.35, 0.1), (0.5, 0.5, 0.5))):
        m.ball(at, size, ROCK, rows=5, sides=7, jitter=0.1, shade=0.45)
        heap(m, (at[0], at[1], at[2] + size[2] * 0.82), (size[0] * 0.52, size[1] * 0.52, size[2] * 0.24))
    m.build()
    m = Model("rocks", 154, outline=0.02)
    for at, r in (((0, 0, 0.05), 0.5), ((0.55, 0.2, 0.0), 0.32), ((-0.3, 0.45, -0.02), 0.26)):
        m.ball(at, (r, r * 0.85, r * 0.6), ROCK_LIGHT, rows=4, sides=7, jitter=0.05, shade=0.4)
        heap(m, (at[0], at[1], at[2] + r * 0.48), (r * 0.7, r * 0.6, r * 0.2))
    m.build()
    m = Model("snowdrift", 155, outline=0)
    for x, y, r in ((0, 0, 0.9), (0.9, 0.3, 0.6), (-0.7, 0.5, 0.5)):
        m.ball((x, y, 0.0), (r, r * 0.75, r * 0.22), SNOW_FAR, rows=5, sides=10, shell=False, shade=0.25)
    m.build()


kit.start()
floors()
obstacles()
tall_grass()
lake()
border()
scenery()
kit.finish("art/props/frost/props_frost.blend", "game/assets/props/frost/props_frost.glb")
extra = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
if extra:
    kit.preview(extra[0])
