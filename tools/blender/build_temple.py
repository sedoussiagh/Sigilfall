"""Builds the Sunken Temple kit. Run: tools/blender/build.sh temple [preview.png]"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import kit
import terrain
from kit import Model, linear

SAND = linear("b8aa8a")
SAND_DARK = linear("8f8166")
CRACK = linear("6f6450")
MOSS = linear("7f9456")
MOSS_DARK = linear("5c7440")
STONE = linear("77746f")
STONE_DARK = linear("56545a")
STONE_LIGHT = linear("98948a")
SIGIL = linear("c9a6ff", alpha=0.35)
TEAL = linear("59c9c4", alpha=0.2)
BLADE = [linear("6fa04f"), linear("86b85c"), linear("588541")]


def floor(name, seed, cracks=0, moss=0):
    return terrain.slab(name, seed, SAND, CRACK, cracks, MOSS, moss)


def floors():
    floor("tile_plain_01", 1).build()
    floor("tile_plain_02", 2, cracks=1).build()
    floor("tile_cracked", 3, cracks=3).build()
    floor("tile_mossy", 4, cracks=1, moss=3).build()
    shard = floor("tile_shard", 5)
    shard.ring(0.004, 0.36, 0.41, SAND_DARK)
    shard.ring(0.005, 0.22, 0.29, SIGIL, skip=6)
    terrain.diamond(shard, 0.09, SIGIL)
    shard.build()
    terrain.runes(floor("tile_center", 6), SAND_DARK, SIGIL).build()
    terrain.soil(floor("tile_soil", 7), MOSS_DARK).build()


def moss_cap(m, z, half, count=3):
    terrain.cushions(m, z, half, MOSS, count)


def obstacles():
    m = Model("obstacle_blocks", 11)
    m.box((0, 0, 0.24), (0.84, 0.84, 0.48), STONE, jitter=0.012, shade=0.35)
    m.box((-0.04, 0.03, 0.66), (0.66, 0.7, 0.36), STONE_LIGHT, jitter=0.015, turn=(0, 0, 0.14), shade=0.2)
    m.box((0.3, -0.31, 0.56), (0.2, 0.18, 0.16), STONE, jitter=0.015, turn=(0, 0, 0.5))
    moss_cap(m, 0.84, 0.2)
    m.build()

    m = Model("obstacle_pillar", 12)
    m.box((0, 0, 0.09), (0.86, 0.86, 0.18), STONE, shade=0.3)
    m.tube((0, 0, 0.23), 0.39, 0.36, 0.12, STONE_LIGHT, sides=12, bevel=0.02)
    m.tube((0, 0, 0.5), 0.31, 0.3, 0.44, STONE, sides=12, shade=0.3)
    m.tube((0.02, 0.0, 0.82), 0.31, 0.29, 0.22, STONE_LIGHT, sides=12, turn=(0.05, 0.07, 0.2), jitter=0.012)
    m.tube((0.05, 0.03, 0.97), 0.27, 0.15, 0.1, STONE, sides=9, turn=(0.18, 0.1, 0), jitter=0.02)
    moss_cap(m, 0.2, 0.36, 4)
    m.build()

    m = Model("obstacle_obelisk", 13)
    m.box((0, 0, 0.1), (0.84, 0.84, 0.2), STONE, shade=0.3)
    m.box((0, 0, 0.3), (0.66, 0.66, 0.2), STONE_LIGHT)
    m.box((0, 0, 0.72), (0.5, 0.5, 0.64), STONE, top=0.78, shade=0.35)
    m.box((0, 0, 1.1), (0.39, 0.39, 0.16), STONE_LIGHT, top=0.15, bevel=0.0)
    for side in range(4):
        turn = side * math.pi / 2
        c, s = math.cos(turn), math.sin(turn)
        for z, half in ((0.62, 0.07), (0.83, 0.045)):
            out = 0.258 - (z - 0.4) * 0.085
            corners = [(half, 0), (0, half), (-half, 0), (0, -half)]
            m.flat([(c * x - s * -out, s * x + c * -out, z + dz) for x, dz in corners], TEAL)
    m.build()

    m = Model("obstacle_idol", 14)
    m.box((0, 0, 0.1), (0.84, 0.84, 0.2), STONE, shade=0.3)
    m.box((0, 0, 0.52), (0.62, 0.56, 0.66), STONE_LIGHT, top=0.9, bevel=0.06, shade=0.35)
    m.box((0, 0, 0.9), (0.72, 0.64, 0.13), STONE, bevel=0.03)
    m.box((0, -0.29, 0.72), (0.5, 0.1, 0.1), STONE)
    m.box((0, -0.3, 0.55), (0.12, 0.12, 0.24), STONE_LIGHT, bevel=0.02)
    m.box((0, -0.3, 0.33), (0.36, 0.08, 0.07), STONE_DARK, bevel=0.015)
    for side in (-1, 1):
        m.box((side * 0.15, -0.285, 0.6), (0.1, 0.05, 0.06), TEAL, bevel=0.01)
        m.box((side * 0.34, 0, 0.58), (0.1, 0.28, 0.36), STONE)
    moss_cap(m, 0.97, 0.2)
    m.build()


def grass():
    for name, seed in (("grass_01", 21), ("grass_02", 22)):
        terrain.grass(name, seed, BLADE, linear("e9dfb0")).build()


def chasm():
    terrain.shaft(Model("chasm", 31, outline=0), SAND_DARK, CRACK, TEAL, linear("05070b")).build()


def border():
    """Steps around the board, 1 tile long, going out along -Y from the edge of the board (y = 0)."""
    for name, seed, broken in (("border_01", 41, False), ("border_02", 42, True)):
        m = Model(name, seed, outline=0)
        m.box((0, -0.24, -0.11 - 0.5), (0.985, 0.47, 1.0), SAND_DARK, bevel=0.03, shade=0.5)
        m.box((0, -0.68, -0.42 - 0.35), (0.985, 0.42, 0.7), SAND_DARK, bevel=0.03, shade=0.6)
        if broken:
            m.box((0.2, -0.3, -0.07), (0.26, 0.2, 0.12), STONE, jitter=0.02, turn=(0.1, 0.1, 0.5))
            m.ball((-0.25, -0.3, -0.11), (0.2, 0.13, 0.035), MOSS, rows=4, sides=8)
        m.build()
    m = Model("border_corner", 43)
    m.box((0, 0, -0.55), (1.0, 1.0, 1.15), STONE, bevel=0.05, shade=0.5)
    m.box((0, 0, 0.1), (0.78, 0.78, 0.2), STONE_LIGHT, bevel=0.04)
    m.tube((0, 0, 0.27), 0.16, 0.3, 0.16, STONE, sides=8)
    m.ball((0, 0, 0.4), (0.2, 0.2, 0.14), TEAL, rows=5, sides=8)
    m.build()


def scenery():
    """Around the board, in the water. Never on a tile."""
    m = Model("column_whole", 51, outline=0.03)
    m.box((0, 0, 0.1), (1.0, 1.0, 1.0), STONE, shade=0.5)
    m.tube((0, 0, 2.0), 0.36, 0.31, 2.9, STONE_LIGHT, sides=12, shade=0.4)
    for z in (0.75, 2.0, 3.2):
        m.tube((0, 0, z), 0.42, 0.42, 0.14, STONE, sides=12, bevel=0.03)
    m.box((0, 0, 3.52), (0.95, 0.95, 0.24), STONE_LIGHT)
    m.box((0, 0, 3.76), (1.15, 1.15, 0.24), STONE)
    moss_cap(m, 3.9, 0.4, 4)
    for i in range(5):
        angle = m.random.uniform(0, math.tau)
        length = m.random.uniform(0.5, 1.3)
        m.box((math.cos(angle) * 0.5, math.sin(angle) * 0.5, 3.7 - length / 2), (0.09, 0.09, length), MOSS_DARK, top=1.6, turn=(0, 0, angle))
    m.build()
    m = Model("column_broken", 52, outline=0.03)
    m.box((0, 0, 0.1), (1.0, 1.0, 1.0), STONE, shade=0.5)
    m.tube((0, 0, 1.1), 0.36, 0.33, 1.1, STONE_LIGHT, sides=12, shade=0.4)
    m.tube((0.03, 0.02, 1.75), 0.33, 0.2, 0.3, STONE_LIGHT, sides=10, turn=(0.25, 0.1, 0), jitter=0.04)
    m.tube((0, 0, 0.75), 0.42, 0.42, 0.14, STONE, sides=12, bevel=0.03)
    moss_cap(m, 0.6, 0.42, 5)
    m.build()
    m = Model("column_fallen", 53, outline=0.03)
    m.tube((0, 0, 0.05), 0.36, 0.33, 2.2, STONE_LIGHT, sides=12, turn=(0, math.pi / 2 - 0.12, 0.2))
    m.tube((0.83, 0.17, 0.15), 0.43, 0.43, 0.16, STONE, sides=12, turn=(0, math.pi / 2 - 0.12, 0.2))
    moss_cap(m, 0.36, 0.3, 4)
    m.build()
    m = Model("rocks", 54, outline=0.02)
    for at, size in (((0, 0, 0.05), 0.5), ((0.55, 0.2, 0.0), 0.32), ((-0.3, 0.45, -0.02), 0.26)):
        m.ball(at, (size, size * 0.85, size * 0.6), STONE, rows=4, sides=7, jitter=0.05, shade=0.4)
    m.build()
    m = Model("lilies", 55, outline=0)
    for x, y, r in ((0, 0, 0.34), (0.55, 0.25, 0.24), (0.15, 0.6, 0.28), (-0.5, 0.3, 0.2)):
        cut, points = m.random.uniform(0, math.tau), [(x, y, 0.03)]
        for i in range(10):
            a = cut + 0.3 + (math.tau - 0.6) * i / 9
            points.append((x + math.cos(a) * r, y + math.sin(a) * r, 0.03))
        m.flat(points, m.random.choice([MOSS, MOSS_DARK, BLADE[0]]))
    m.ball((0.02, 0.05, 0.1), (0.1, 0.1, 0.08), linear("f3c6d8"), rows=4, sides=7)
    m.build()


def shards():
    """White: the game gives the color of the shard type. Centered, because it turns in the air."""
    for name, size, sides in (("shard", 1.0, 5), ("shard_greater", 1.25, 7)):
        m = Model(name, 61, outline=0.025)
        white = (1.0, 1.0, 1.0, 1.0)
        m.tube((0, 0, 0.26 * size), 0.23 * size, 0.0, 0.52 * size, white, sides=sides, vary=0.12)
        m.tube((0, 0, -0.17 * size), 0.23 * size, 0.0, 0.34 * size, white, sides=sides, turn=(math.pi, 0, 0), vary=0.12)
        for i in range(0 if size == 1.0 else 3):
            angle = math.tau * i / 3
            m.tube((math.cos(angle) * 0.36, math.sin(angle) * 0.36, 0.0), 0.07, 0.0, 0.2, white, sides=4)
        m.build()


kit.start()
floors()
obstacles()
grass()
chasm()
border()
scenery()
shards()
kit.finish("art/props/temple/props_temple.blend", "game/assets/props/temple/props_temple.glb")
extra = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
if extra:
    kit.preview(extra[0])
