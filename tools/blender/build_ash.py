"""Builds the Ashen Ruins kit. Run: tools/blender/build.sh ash [preview.png]

The fire here is dead: dull red embers, small and still. Bright orange is for the spells of Pyra.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import kit
import terrain
from kit import Model, linear

FLOOR = linear("857b74")
FLOOR_DARK = linear("5d544f")
CRACK = linear("4a413d")
ASH = linear("a39b94")
BRICK = linear("6e4c40")
BRICK_RUST = linear("7a4530")
STONE = linear("5b5556")
STONE_LIGHT = linear("77706e")
CHAR = linear("2e2829")
CHAR_LIGHT = linear("443b3a")
IRON = linear("7c4a33")
EMBER = linear("a3301c", alpha=0.35)
SIGIL = linear("b48cff", alpha=0.35)
BLADES = [linear("a8925a"), linear("c0aa70"), linear("86714a")]


def floors():
    terrain.slab("tile_plain_01", 201, FLOOR, CRACK).build()
    terrain.slab("tile_plain_02", 202, FLOOR, CRACK, cracks=2).build()
    terrain.slab("tile_plain_03", 203, FLOOR, CRACK, cracks=4).build()
    terrain.slab("tile_plain_04", 204, FLOOR, CRACK, cracks=1, patch=ASH, patches=3).build()
    terrain.runes(terrain.slab("tile_center", 206, FLOOR, CRACK), FLOOR_DARK, SIGIL).build()
    terrain.soil(terrain.slab("tile_soil", 207, FLOOR, CRACK), FLOOR_DARK).build()


def bricks(m, at, along, heights, size=0.28, thick=0.26):
    """A broken wall: `heights` = rows of bricks in each column. `along` = 0 for x, 1 for y."""
    tall = 0.235
    for i, rows in enumerate(heights):
        for row in range(rows):
            away = (i - (len(heights) - 1) / 2) * size + (0.03 if row % 2 else -0.03)
            place = (at[0] + (0 if along else away), at[1] + (away if along else 0), at[2] + tall * (row + 0.5))
            wide = (thick, size - 0.015, tall - 0.015) if along else (size - 0.015, thick, tall - 0.015)
            m.box(place, wide, BRICK_RUST if m.random.random() < 0.25 else BRICK, bevel=0.02, jitter=0.008, vary=0.12,
                  turn=(0, 0, m.random.uniform(-0.05, 0.05)))


def ashes(m, at, size):
    m.ball(at, size, ASH, rows=4, sides=8, shell=False, shade=0.3)


def embers(m, at, count, spread):
    for _ in range(count):
        place = (at[0] + m.random.uniform(-spread, spread), at[1] + m.random.uniform(-spread, spread), at[2])
        m.ball(place, (0.045, 0.04, 0.03), EMBER, rows=3, sides=5, shell=False)


def obstacles():
    m = Model("obstacle_corner", 211)
    bricks(m, (0.0, 0.29, 0.0), 0, (4, 3, 2))
    bricks(m, (-0.29, -0.14, 0.0), 1, (2, 4))
    m.box((0.16, -0.12, 0.1), (0.26, 0.22, 0.2), BRICK_RUST, jitter=0.02, turn=(0, 0, 0.6))
    ashes(m, (0.02, 0.0, 0.0), (0.36, 0.34, 0.12))
    m.build()

    m = Model("obstacle_wall", 212)
    bricks(m, (0, 0.02, 0.0), 0, (3, 4, 4), thick=0.4)
    m.box((-0.28, 0.02, 0.79), (0.2, 0.3, 0.14), STONE, jitter=0.02, turn=(0.1, 0.12, 0.2))
    ashes(m, (0.1, -0.24, 0.0), (0.32, 0.18, 0.14))
    ashes(m, (-0.1, 0.28, 0.0), (0.3, 0.15, 0.1))
    m.build()

    m = Model("obstacle_pillar", 213)
    m.box((0, 0, 0.09), (0.84, 0.84, 0.18), STONE, jitter=0.012, shade=0.3)
    m.box((0, 0, 0.5), (0.54, 0.54, 0.66), STONE_LIGHT, top=0.94, jitter=0.012, shade=0.45)
    m.box((0, 0, 0.42), (0.6, 0.6, 0.1), IRON, bevel=0.015)
    m.box((0.02, 0.02, 0.9), (0.46, 0.42, 0.18), STONE, top=0.6, jitter=0.04, turn=(0.1, 0.12, 0.3))
    ashes(m, (0.3, -0.3, 0.18), (0.16, 0.15, 0.07))
    m.build()

    m = Model("obstacle_beams", 214)
    m.box((0, 0, 0.2), (0.78, 0.7, 0.4), STONE, jitter=0.02, shade=0.4)
    for x, y, tilt, turn, color in ((-0.2, 0.0, 0.16, 0.12, CHAR), (0.06, 0.02, -0.12, -0.1, CHAR_LIGHT), (0.28, 0.0, 0.1, 0.06, CHAR)):
        m.box((x, y, 0.5), (0.17, 0.92, 0.17), color, jitter=0.015, turn=(tilt, 0, turn), bevel=0.02)
    for y, tilt, color in ((-0.18, 0.14, CHAR_LIGHT), (0.16, -0.16, CHAR)):
        m.box((0, y, 0.68), (0.88, 0.16, 0.16), color, jitter=0.015, turn=(0, tilt, 0.1), bevel=0.02)
    m.box((0.05, 0, 0.84), (0.16, 0.7, 0.15), CHAR, jitter=0.015, turn=(0.12, 0, 0.5), bevel=0.02)
    embers(m, (0, 0, 0.42), 5, 0.3)
    m.build()


def tall_grass():
    for name, seed in (("grass_01", 221), ("grass_02", 222)):
        terrain.grass(name, seed, BLADES, linear("e3cf98")).build()


def border():
    """Steps around the board, 1 tile long, going out along -Y from the edge of the board (y = 0)."""
    for name, seed, broken in (("border_01", 241, False), ("border_02", 242, True)):
        m = Model(name, seed, outline=0)
        if broken:
            m.box((-0.22, -0.24, -0.61), (0.54, 0.47, 1.0), FLOOR_DARK, bevel=0.03, shade=0.5)
            m.box((0.27, -0.2, -0.75), (0.43, 0.4, 1.0), BRICK, bevel=0.03, jitter=0.02, shade=0.5)
            m.box((0.22, -0.34, -0.2), (0.24, 0.2, 0.16), BRICK_RUST, jitter=0.02, turn=(0.2, 0.1, 0.5))
        else:
            m.box((0, -0.24, -0.61), (0.985, 0.47, 1.0), FLOOR_DARK, bevel=0.03, shade=0.5)
        m.box((0, -0.68, -0.77), (0.985, 0.42, 0.7), FLOOR_DARK, bevel=0.03, shade=0.6)
        ashes(m, (m.random.uniform(-0.3, 0.3), -0.5, -0.4), (0.26, 0.2, 0.09))
        m.build()
    m = Model("border_corner", 243)
    m.box((0, 0, -0.55), (1.0, 1.0, 1.15), STONE, bevel=0.05, jitter=0.01, shade=0.5)
    m.box((0, 0, 0.1), (0.78, 0.78, 0.2), STONE_LIGHT, bevel=0.04)
    m.tube((0, 0, 0.27), 0.14, 0.12, 0.16, IRON, sides=8)
    m.tube((0, 0, 0.43), 0.14, 0.3, 0.16, IRON, sides=8)
    m.ball((0, 0, 0.5), (0.24, 0.24, 0.06), CHAR, rows=4, sides=8)
    embers(m, (0, 0, 0.54), 5, 0.12)
    m.build()


def scenery():
    """Around the board, in the ashes. Never on a tile."""
    m = Model("arch", 251, outline=0.03)
    for x, tall in ((-1.1, 3.0), (1.1, 2.5)):
        m.box((x, 0, 0.2), (0.95, 0.95, 0.6), STONE, jitter=0.02, shade=0.4)
        m.box((x, 0, 0.5 + tall / 2), (0.62, 0.62, tall), BRICK, top=0.95, jitter=0.02, shade=0.4)
        m.box((x, 0, 0.5 + tall), (0.8, 0.8, 0.22), STONE_LIGHT, jitter=0.02)
    for i, angle in enumerate((2.75, 2.35, 1.95)):
        m.box((math.cos(angle) * 1.15, 0, 3.6 + math.sin(angle) * 0.95), (0.5, 0.6, 0.42), BRICK_RUST if i == 1 else BRICK,
              turn=(0, math.pi / 2 - angle, 0), jitter=0.02)
    ashes(m, (0.4, -0.2, 0.0), (1.3, 0.8, 0.2))
    m.build()

    m = Model("ruin", 252, outline=0.03)
    bricks(m, (0, 0, -0.1), 0, (6, 5, 3, 2), size=0.6, thick=0.5)
    m.box((1.5, -0.2, 0.15), (0.6, 0.5, 0.4), BRICK_RUST, jitter=0.04, turn=(0.1, 0.3, 0.5))
    ashes(m, (0.2, -0.4, 0.0), (1.2, 0.5, 0.22))
    m.build()

    for name, seed, height in (("tree_tall", 253, 3.6), ("tree_small", 254, 2.5)):
        m = Model(name, seed, outline=0.025)
        ashes(m, (0, 0, 0.0), (0.8, 0.7, 0.18))
        m.tube((0, 0, height * 0.35), 0.24, 0.15, height * 0.7, CHAR, sides=7, jitter=0.03)
        m.tube((0.1, 0, height * 0.82), 0.15, 0.03, height * 0.36, CHAR, sides=6, turn=(0, 0.28, 0), jitter=0.02)
        for i in range(5):
            turn, z, long = i * 2.4 + m.random.random(), height * m.random.uniform(0.4, 0.75), m.random.uniform(0.7, 1.15)
            lean = m.random.uniform(0.8, 1.1)
            out = math.sin(lean) * long / 2 + 0.08
            m.tube((math.cos(turn) * out, math.sin(turn) * out, z + math.cos(lean) * long / 2), 0.09, 0.015, long, CHAR_LIGHT if i % 2 else CHAR,
                   sides=5, turn=(0, lean, turn))
        m.build()

    m = Model("rubble", 255, outline=0.02)
    for _ in range(7):
        s = m.random.uniform(0.25, 0.5)
        m.box((m.random.uniform(-0.7, 0.7), m.random.uniform(-0.5, 0.5), s * 0.25), (s, s * 0.8, s * 0.7), m.random.choice([BRICK, BRICK_RUST, STONE]),
              jitter=0.04, turn=(m.random.uniform(-0.4, 0.4), m.random.uniform(-0.4, 0.4), m.random.uniform(0, 3)))
    m.box((0.1, 0.2, 0.4), (0.18, 1.7, 0.18), CHAR, turn=(0.25, 0, 0.7), jitter=0.02)
    embers(m, (0, -0.2, 0.12), 5, 0.5)
    m.build()

    m = Model("ash_heap", 256, outline=0)
    for x, y, r in ((0, 0, 0.9), (0.9, 0.3, 0.6), (-0.7, 0.5, 0.5)):
        m.ball((x, y, 0.0), (r, r * 0.75, r * 0.22), FLOOR_DARK, rows=5, sides=10, shell=False, shade=0.25)
    embers(m, (0.1, -0.1, 0.17), 4, 0.35)
    m.build()


kit.start()
floors()
obstacles()
tall_grass()
terrain.shaft(Model("chasm", 231, outline=0), BRICK, CRACK, EMBER, linear("0b0506")).build()
border()
scenery()
kit.finish("art/props/ash/props_ash.blend", "game/assets/props/ash/props_ash.glb")
extra = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
if extra:
    kit.preview(extra[0])
