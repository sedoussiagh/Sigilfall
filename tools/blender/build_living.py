"""Builds what can break on the boards. Run: tools/blender/build.sh living [preview.png]

The barrel is the same on every map: it must be known at first sight. Pillars and slabs take the stone of their map.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import kit
from kit import Model, linear

WOOD = linear("8a3a26")
WOOD_DARK = linear("6b2a1e")
IRON = linear("3b3a42")
FIRE = linear("ff8a2b", alpha=0.15)
# stone, light stone, dark stone, floor, glow in the cracks
THEMES = {
    "temple": (linear("8d8474"), linear("b3a88f"), linear("5f584f"), linear("a5977a"), linear("5a4c38")),
    "frost": (linear("6f8296"), linear("a9c3d4"), linear("4b5a6c"), linear("9ed4ea"), linear("f2fbff")),
    "ash": (linear("6a5f5d"), linear("857a75"), linear("433b3b"), linear("6f655f"), linear("d8481f", alpha=0.3)),
}


def barrel():
    m = Model("barrel", 301)
    rings = [(0.02, 0.23), (0.12, 0.275), (0.36, 0.31), (0.6, 0.275), (0.7, 0.23)]
    m.loft([(z, r, r) for z, r in rings], WOOD, sides=12, smooth=False, shade=0.35)
    for z, r in ((0.14, 0.292), (0.58, 0.292)):
        m.tube((0, 0, z), r, r, 0.075, IRON, sides=12, shell=False)
    m.tube((0, 0, 0.36), 0.32, 0.32, 0.17, WOOD_DARK, sides=12, shell=False)
    # The sign of fire on the four sides, and the fuse.
    for side in range(4):
        turn = side * math.pi / 2 + math.pi / 4
        c, s = math.cos(turn), math.sin(turn)
        flame = [(0.0, 0.075), (-0.05, 0.0), (-0.03, -0.06), (0.03, -0.06), (0.05, 0.0)]
        m.flat([(c * x - s * -0.326, s * x + c * -0.326, 0.36 + z) for x, z in flame], FIRE)
    m.tube((0, 0, 0.71), 0.2, 0.19, 0.03, WOOD_DARK, sides=12, shell=False)
    m.tendril([(0, 0, 0.7), (0.02, 0.01, 0.8), (0.07, 0.02, 0.86)], [0.022, 0.02, 0.018], IRON, sides=5)
    m.ball((0.08, 0.02, 0.88), (0.04, 0.04, 0.045), FIRE, rows=4, sides=6, shell=False)
    m.build()


def pillar(theme):
    stone, light, dark, _, glow = THEMES[theme]
    m = Model("pillar_" + theme, 310 + len(theme))
    m.box((0, 0, 0.09), (0.8, 0.8, 0.18), dark, shade=0.3, jitter=0.01)
    m.tube((0, 0, 0.24), 0.34, 0.3, 0.14, light, sides=10)
    z = 0.3
    for i, (tall, lean) in enumerate(((0.46, 0.03), (0.4, -0.05), (0.44, 0.06), (0.36, -0.04))):
        m.tube((0.02 * (-1) ** i, 0.015 * (i % 3 - 1), z + tall / 2), 0.27, 0.255, tall - 0.02, light if i % 2 else stone,
               sides=10, turn=(lean, -lean * 0.8, i * 0.5), jitter=0.014, shade=0.2)
        z += tall
    m.tube((0, 0, z + 0.06), 0.27, 0.36, 0.12, light, sides=10)
    m.box((0.02, 0, z + 0.18), (0.7, 0.7, 0.14), stone, turn=(0.03, -0.04, 0.1), jitter=0.015)
    # Wide cracks that go down the shaft: it is about to break.
    for side in range(3):
        turn = side * math.tau / 3 + 0.4
        points = [(0.0, 1.75), (0.07, 1.45), (-0.05, 1.2), (0.06, 0.95), (-0.03, 0.65), (0.03, 0.45)]
        c, s = math.cos(turn), math.sin(turn)
        for (x1, z1), (x2, z2) in zip(points, points[1:]):
            wide = 0.03
            out = 0.292
            m.flat([(c * x + s * out, s * x - c * out, zz) for x, zz in
                    ((x1 - wide, z1), (x2 - wide, z2), (x2 + wide, z2), (x1 + wide, z1))], glow if theme != "temple" else dark)
    m.build()


def slab(theme):
    """Broken plate, with gaps that let the hole show."""
    _, _, dark, floor, glow = THEMES[theme]
    m = Model("slab_" + theme, 320 + len(theme), outline=0.012)
    pieces = [
        [(-0.47, -0.47), (0.02, -0.47), (-0.06, -0.06), (-0.47, 0.06)], [(0.08, -0.47), (0.47, -0.47), (0.47, -0.02), (0.0, -0.08)],
        [(-0.47, 0.12), (-0.07, 0.0), (0.04, 0.47), (-0.47, 0.47)], [(0.0, -0.02), (0.47, 0.04), (0.47, 0.47), (0.1, 0.47)]]
    for i, corners in enumerate(pieces):
        tilt = 0.012 * (-1) ** i
        m.plate([(x, -y) for x, y in corners], 0.09, tuple(v * (1.0 - 0.05 * (i % 3)) for v in floor[:3]) + (floor[3],),
                at=(0, 0, -0.05 + tilt * 0.5), turn=(math.pi / 2, 0, 0))
    z = 0.004
    for line in ([(-0.3, -0.35), (-0.2, -0.22), (-0.25, -0.1)], [(0.25, 0.4), (0.2, 0.25), (0.33, 0.14)], [(0.15, -0.3), (0.3, -0.22)], [(-0.36, 0.3), (-0.2, 0.26)]):
        for (x1, y1), (x2, y2) in zip(line, line[1:]):
            nx, ny = (y2 - y1), -(x2 - x1)
            size = math.hypot(nx, ny) / 0.014
            nx, ny = nx / size, ny / size
            m.flat([(x1 - nx, y1 - ny, z), (x1 + nx, y1 + ny, z), (x2 + nx, y2 + ny, z), (x2 - nx, y2 - ny, z)], glow)
    m.build()


kit.start()
barrel()
for name in THEMES:
    pillar(name)
    slab(name)
kit.finish("art/props/living/props_living.blend", "game/assets/props/living/props_living.glb")
extra = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
if extra:
    kit.preview(extra[0], columns=4)
