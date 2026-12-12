"""Shapes shared by the maps: floor tiles, the runes of the center, tall grass, the shaft of a hole."""
import math

from kit import Model, linear

DEPTH = 1.2           # Thickness of the floor: same as WorldMap.DEPTH


def slab(name, seed, color, crack, cracks=0, patch=None, patches=0):
    """One floor tile, flat, with cracks and patches in the corners."""
    m = Model(name, seed, outline=0)
    m.box((0, 0, -DEPTH / 2), (0.97, 0.97, DEPTH), color, bevel=0.035, shade=0.55)
    for _ in range(cracks):
        x, y, angle = m.random.uniform(-0.3, 0.1), m.random.uniform(-0.3, 0.3), m.random.uniform(0, math.tau)
        for _ in range(3):
            length, angle = m.random.uniform(0.1, 0.2), angle + m.random.uniform(-0.8, 0.8)
            end = (max(-0.42, min(0.42, x + math.cos(angle) * length)), max(-0.42, min(0.42, y + math.sin(angle) * length)))
            side = (-math.sin(angle) * 0.011, math.cos(angle) * 0.011)
            m.flat([(x - side[0], y - side[1], 0.003), (end[0], end[1], 0.003), (x + side[0], y + side[1], 0.003)][::1], crack)
            x, y = end
    for _ in range(patches):
        corner = m.random.choice([(-1, -1), (1, -1), (1, 1), (-1, 1)])
        center = (corner[0] * m.random.uniform(0.25, 0.36), corner[1] * m.random.uniform(0.25, 0.36))
        blob(m, center, m.random.uniform(0.1, 0.17), 0.004, patch)
    return m


def blob(m, center, radius, z, color, limit=0.45):
    points = []
    for i in range(8):
        r = radius * m.random.uniform(0.7, 1.15)
        x, y = center[0] + math.cos(math.tau * i / 8) * r, center[1] + math.sin(math.tau * i / 8) * r
        points.append((max(-limit, min(limit, x)), max(-limit, min(limit, y)), z))
    m.flat(points, color)


def soil(m, color, count=7):
    """Darker ground under tall grass."""
    for _ in range(count):
        blob(m, (m.random.uniform(-0.3, 0.3), m.random.uniform(-0.3, 0.3)), 0.2, 0.004 + m.random.random() * 0.002, color)
    return m


def runes(m, line, sigil):
    """The mark of the center tile."""
    m.ring(0.004, 0.4, 0.45, line)
    m.ring(0.005, 0.3, 0.37, sigil, sides=32, skip=4)
    m.ring(0.005, 0.17, 0.2, sigil)
    diamond(m, 0.12, sigil)
    return m


def diamond(m, half, color):
    m.flat([(half, 0, 0.005), (0, half, 0.005), (-half, 0, 0.005), (0, -half, 0.005)], color)


def grass(name, seed, blades, flower):
    """`blades`: three colors."""
    m = Model(name, seed, outline=0)
    for i in range(18):
        x, y = ((i % 5) - 2) * 0.19, ((i // 5) - 1.5) * 0.22
        x, y = x + m.random.uniform(-0.07, 0.07), y + m.random.uniform(-0.07, 0.07)
        height = m.random.uniform(0.4, 0.66)
        m.tube((x, y, height / 2), m.random.uniform(0.045, 0.07), 0.0, height, m.random.choice(blades), sides=4,
               turn=(m.random.uniform(-0.25, 0.25), m.random.uniform(-0.25, 0.25), m.random.uniform(0, 3)), shade=0.45)
    for _ in range(2):
        at = (m.random.uniform(-0.3, 0.3), m.random.uniform(-0.3, 0.3))
        m.tube((at[0], at[1], 0.3), 0.012, 0.012, 0.6, blades[2], sides=3)
        m.ball((at[0], at[1], 0.63), (0.05, 0.05, 0.05), flower, rows=4, sides=6)
    return m


def shaft(m, brick, joint, rim, bottom):
    """Brick walls going down into the dark. Open at the top."""
    rows, half = 4, 0.5
    for side in range(4):
        turn = side * math.pi / 2
        c, s = math.cos(turn), math.sin(turn)
        for row in range(rows):
            top, low = -row * DEPTH / rows, -(row + 1) * DEPTH / rows
            light = (0.75, 0.42, 0.2, 0.07)[row]
            cuts = (-half, -0.12, 0.22, half) if row % 2 else (-half, -0.3, 0.08, half)
            for a, b in zip(cuts, cuts[1:]):
                tone = light * m.random.uniform(0.85, 1.1)
                m.flat([around(c, s, half, x, z) for x, z in ((a + 0.012, low + 0.012), (b - 0.012, low + 0.012), (b - 0.012, top - 0.012), (a + 0.012, top - 0.012))][::-1],
                       tuple(v * tone for v in brick[:3]) + (1.0,), vary=0)
            m.flat([around(c, s, half + 0.004, x, z) for x, z in ((-half, low), (half, low), (half, top), (-half, top))][::-1],
                   tuple(v * light * 0.45 for v in joint[:3]) + (1.0,), vary=0)
        edge = 0.035
        m.flat([around(c, s, half, -half, 0.012), around(c, s, half, half, 0.012),
                around(c, s, half - edge, half - edge, 0.012), around(c, s, half - edge, -half + edge, 0.012)][::-1], rim)
    m.flat([(-half, -half, -DEPTH + 0.01), (half, -half, -DEPTH + 0.01), (half, half, -DEPTH + 0.01), (-half, half, -DEPTH + 0.01)], bottom, vary=0)
    return m


def around(c, s, out, x, z):
    """A point `out` from the middle, on the side turned by the angle of cosine c and sine s."""
    return (c * x - s * out, s * x + c * out, z)


def cushions(m, z, half, color, count=3, size=(0.08, 0.14), thick=0.035):
    """Flattened cushions of moss or snow on top of something."""
    for _ in range(count):
        at = (m.random.uniform(-half, half), m.random.uniform(-half, half), z)
        wide = m.random.uniform(*size)
        m.ball(at, (wide, wide, thick), color, rows=4, sides=7, shell=False)
