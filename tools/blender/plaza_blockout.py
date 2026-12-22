"""Block-out of the Sanctuary of Sigils (doc 19 §4, card M2-22): plain shapes in function colors, seen from the game camera
and from above, each place named. Not a game asset: two pictures to approve before any modeling.

Run: tools/blender/plaza.sh sheet|game
    sheet: two pictures in docs/plaza
    game:  the scene and its walk mask for the game, game/assets/props/plaza/sanctuary.glb and game/data/plaza.map.json

Layout in screen axes of the fixed game camera: u to the right of the screen, v up the screen (north, away from the camera).
One unit = one tile of a duel map; a hero is 1.9 units tall.
"""
import json
import math
import os
import sys

import bmesh
import bpy
from mathutils import Vector
from mathutils.bvhtree import BVHTree

# Game camera (doc 05 §3): pitch 45°, vertical field 30°, yaw 45°.
PITCH = math.radians(45.0)
FOV = math.radians(30.0)
YAW = math.radians(45.0)
# Distance from the middle of the plaza: the island fills the screen between the panels of the interface.
DISTANCE = 45.0
# Screen axes on the ground, as the game camera sees them once exported (glTF: Godot x = Blender x, Godot z = -Blender y).
RIGHT = Vector((math.cos(YAW), math.sin(YAW), 0.0))
UP = Vector((-math.sin(YAW), math.cos(YAW), 0.0))
ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
# What a hero may do on a thing, read by the walk mask: walk on it, not in it (water), or go around it (anything else).
FLOOR = "floor"
WATER = "water"
# Rays of the walk mask look this high: only what stands on the ground blocks, not treetops or banners.
REACH = 0.8
# A thing standing on the ground is tried at this height: is the point inside it.
PROBE = 0.3
# Points of a tile tried by the walk mask, from its middle: a thin post still blocks.
SAMPLES = [(0.0, 0.0), (0.3, 0.3), (-0.3, 0.3), (0.3, -0.3), (-0.3, -0.3)]

COLORS = {
    "grass": "6f9a45", "grass_dark": "557a36", "stone": "cdbb94", "stone_dark": "a8986f", "path": "b39a72",
    "cliff": "6b5a45", "sea": "1d4f5c", "block": "77746f", "water": "3f8f95", "tree": "3f6b33", "trunk": "5a4330",
    "sigil": "c9a6ff", "crystal": "e2d4ff", "gate": "9a8a70", "fire": "ffb347", "wood": "8a6a45", "banner": "b0484a",
    "label": "fff6e0",
    # Class colors (doc 05 §4): only the statues wear them.
    "pyra": "e8572a", "warden": "4fb3e8", "shade": "7b4fd6", "nyra": "2fb5a8", "morgrave": "b3202f", "kael": "d9a441",
}


def at(u, v, z=0.0):
    """A point of the plaza from its screen position."""
    return RIGHT * u + UP * v + Vector((0.0, 0.0, z))


def turn_of(u_way, v_way):
    """Rotation around the vertical for something facing (u_way, v_way) in screen axes."""
    way = RIGHT * u_way + UP * v_way
    return math.atan2(way.y, way.x)


def linear(hex_color):
    return [(int(hex_color[i:i + 2], 16) / 255.0) ** 2.2 for i in (0, 2, 4)] + [1.0]


_materials = {}


def material(name, glow=0.0):
    key = (name, glow)
    if key not in _materials:
        mat = bpy.data.materials.new(f"blockout_{name}_{glow}")
        mat.use_nodes = True
        shader = next(n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
        shader.inputs["Base Color"].default_value = linear(COLORS[name])
        shader.inputs["Roughness"].default_value = 0.9
        if glow > 0.0:
            shader.inputs["Emission Color"].default_value = linear(COLORS[name])
            shader.inputs["Emission Strength"].default_value = glow
        _materials[key] = mat
    return _materials[key]


def put(obj, color, glow=0.0, collection=None, walk=None):
    if walk is not None:
        obj["walk"] = walk
    obj.data.materials.clear()
    obj.data.materials.append(material(color, glow))
    if collection is not None:
        for owner in list(obj.users_collection):
            owner.objects.unlink(obj)
        collection.objects.link(obj)
    return obj


def box(u, v, size, color, z=0.0, turn=0.0, glow=0.0, walk=None):
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=at(u, v, z + size[2] * 0.5))
    obj = bpy.context.object
    obj.scale = size
    obj.rotation_euler.z = turn
    return put(obj, color, glow, walk=walk)


def cylinder(u, v, radius, height, color, z=0.0, sides=24, glow=0.0, top=None, walk=None):
    bpy.ops.mesh.primitive_cone_add(vertices=sides, radius1=radius, radius2=radius if top is None else top, depth=height,
                                    location=at(u, v, z + height * 0.5))
    return put(bpy.context.object, color, glow, walk=walk)


def disc(u, v, radius, color, z=0.0, sides=48):
    """Flat on the ground: walked on, or water."""
    return cylinder(u, v, radius, 0.04, color, z, sides, walk=WATER if color == "water" else FLOOR)


def strip(points, width, color, z=0.0):
    """A path of flagstones or earth along screen points, flat on the ground."""
    for (u0, v0), (u1, v1) in zip(points, points[1:]):
        a, b = at(u0, v0), at(u1, v1)
        length = (b - a).length
        bpy.ops.mesh.primitive_cube_add(size=1.0, location=(a + b) * 0.5 + Vector((0, 0, z + 0.02)))
        obj = bpy.context.object
        obj.scale = (length + width * 0.9, width, 0.04)
        obj.rotation_euler.z = math.atan2((b - a).y, (b - a).x)
        put(obj, color, walk=FLOOR)
        disc(u1, v1, width * 0.5, color, z + 0.0)


def tree(u, v, size=1.0):
    cylinder(u, v, 0.25 * size, 1.6 * size, "trunk")
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2, radius=1.5 * size, location=at(u, v, 2.6 * size))
    put(bpy.context.object, "tree")
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2, radius=1.0 * size, location=at(u + 0.7 * size, v - 0.4 * size, 3.3 * size))
    put(bpy.context.object, "tree")


def bush(u, v, size=0.6):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2, radius=size, location=at(u, v, size * 0.6))
    obj = bpy.context.object
    obj.scale.z = 0.7
    put(obj, "grass_dark")


def brazier(u, v):
    cylinder(u, v, 0.35, 1.1, "block", top=0.45)
    bpy.ops.mesh.primitive_cone_add(vertices=12, radius1=0.3, radius2=0.0, depth=0.7, location=at(u, v, 1.45))
    put(bpy.context.object, "fire", glow=6.0)
    light = bpy.data.lights.new("brazier", "POINT")
    light.energy = 120.0
    light.color = (1.0, 0.7, 0.4)
    holder = bpy.data.objects.new("brazier_light", light)
    holder.location = at(u, v, 2.0)
    bpy.context.collection.objects.link(holder)


def hero_stand_in(u, v, color):
    """A hero for scale: 1.9 tall."""
    cylinder(u, v, 0.32, 1.3, color)
    bpy.ops.mesh.primitive_uv_sphere_add(radius=0.33, location=at(u, v, 1.6))
    put(bpy.context.object, color)


# --- The island ---------------------------------------------------------------------------------------------------------

# Outline in screen axes, a little ragged: it fills the screen, wider at the bottom where the camera sees less ground.
ISLAND = [(-17.5, -7.5), (-12, -9.5), (-4, -10.2), (4, -10.2), (12, -9.6), (17.5, -7.2), (19.5, -1), (18, 5.5), (14, 9.5),
          (5, 11.0), (-5, 11.0), (-14, 9.6), (-18.5, 5), (-19.5, -1.5)]


def island():
    mesh = bpy.data.meshes.new("island")
    top = [at(u, v) for u, v in ISLAND]
    bottom = [at(u * 0.82, v * 0.82, -7.0) for u, v in ISLAND]
    count = len(ISLAND)
    faces = [list(range(count))[::-1]]
    faces += [[i, (i + 1) % count, count + (i + 1) % count, count + i] for i in range(count)]
    mesh.from_pydata(top + bottom, [], faces)
    # Faces outward: the game lights one side only.
    shape = bmesh.new()
    shape.from_mesh(mesh)
    bmesh.ops.recalc_face_normals(shape, faces=shape.faces)
    shape.to_mesh(mesh)
    shape.free()
    mesh.update()
    obj = bpy.data.objects.new("island", mesh)
    obj["walk"] = FLOOR
    bpy.context.collection.objects.link(obj)
    obj.data.materials.append(material("grass"))
    obj.data.materials.append(material("cliff"))
    for poly in obj.data.polygons:
        poly.material_index = 0 if poly.normal.z > 0.9 else 1
    # The sea far below, and a few rocks in it.
    bpy.ops.mesh.primitive_plane_add(size=400, location=(0, 0, -8.0))
    put(bpy.context.object, "sea")
    for u, v, s in [(-26, -14, 3.0), (25, -12, 2.5), (-30, 8, 4.0), (29, 9, 3.5)]:
        cylinder(u, v, s, 9.0, "cliff", z=-8.0, sides=7, top=s * 0.6)


def paths():
    # Flagstones: stairs → Sigil → Gate; Sigil → statues; Sigil → training ring. Earth trails toward the corners.
    strip([(0, -10), (0, -6), (0, -3.2)], 3.2, "stone")
    strip([(0, 3.2), (0, 6.6)], 3.0, "stone")
    strip([(-3.2, 0.5), (-8.5, 1.5)], 2.6, "stone")
    strip([(3.2, 0.5), (8.0, 0.5)], 2.6, "stone")
    strip([(-2, -7.5), (-6.5, -7.0), (-8.6, -6.4)], 1.4, "path")
    strip([(2, -7.5), (8.5, -5.5)], 1.4, "path")


# --- The places ---------------------------------------------------------------------------------------------------------

def great_sigil():
    disc(0, 0.3, 3.4, "stone_dark", z=0.03)
    disc(0, 0.3, 2.6, "stone", z=0.05)
    for i in range(8):
        a = i * math.tau / 8
        box(2.9 * math.cos(a), 0.3 + 2.9 * math.sin(a), (0.35, 0.35, 0.06), "sigil", z=0.04, glow=3.0, walk=FLOOR)
    for i in range(4):
        a = math.radians(45 + 90 * i)
        cylinder(3.6 * math.cos(a), 0.3 + 3.6 * math.sin(a), 0.32, 1.6, "block", sides=6)
    cylinder(0, 0.3, 0.7, 1.1, "stone_dark", sides=8, top=0.45)  # its foot: nobody walks through the crystal
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=0, radius=0.8, location=at(0, 0.3, 2.6))
    crystal = put(bpy.context.object, "crystal", glow=8.0)
    crystal.scale.z = 1.6
    light = bpy.data.lights.new("sigil", "POINT")
    light.energy = 300.0
    light.color = (0.8, 0.7, 1.0)
    holder = bpy.data.objects.new("sigil_light", light)
    holder.location = at(0, 0.3, 2.6)
    bpy.context.collection.objects.link(holder)


def gate_of_duels():
    # A low dais: heroes walk on it to the passage.
    box(0, 7.6, (6.5, 3.0, 0.06), "stone_dark", walk=FLOOR)
    box(0, 7.9, (5.5, 2.4, 0.06), "stone", z=0.06, walk=FLOOR)
    for side in (-1, 1):
        box(side * 2.1, 8.2, (0.9, 0.9, 4.6), "gate", z=0.12)
        brazier(side * 3.9, 6.6)
    box(0, 8.2, (5.2, 1.0, 0.8), "gate", z=4.72)
    box(0, 8.2, (1.2, 0.3, 1.2), "fire", z=3.6, glow=2.0)  # the sigil above the passage, lit when a duel starts
    for side in (-1, 1):
        box(side * 1.0, 8.6, (0.5, 0.08, 2.6), "banner", z=1.9)


def hero_statues():
    heroes = ["pyra", "kael", "warden", "shade", "nyra", "morgrave"]
    # An arc facing the Sigil, on the west.
    for i, hero in enumerate(heroes):
        a = math.radians(120 + i * 24)
        u, v = -6.5 + 7.0 * math.cos(a), 2.6 + 5.6 * math.sin(a)
        box(u, v, (1.3, 1.3, 1.0), "stone_dark")
        cylinder(u, v, 0.42, 2.0, hero, z=1.0)
        bpy.ops.mesh.primitive_uv_sphere_add(radius=0.42, location=at(u, v, 3.4))
        put(bpy.context.object, hero)


def training_ring():
    disc(10.5, 0.5, 3.0, "path", z=0.0)
    for i in range(12):
        a = i * math.tau / 12
        if abs(math.sin(a)) < 0.3 and math.cos(a) < 0:
            continue  # the opening toward the Sigil
        cylinder(10.5 + 3.0 * math.cos(a), 0.5 + 3.0 * math.sin(a), 0.12, 0.9, "wood", sides=6)
    cylinder(10.5, 0.5, 0.45, 0.3, "wood", sides=8)  # the dummy on its stand
    cylinder(10.5, 0.5, 0.15, 1.9, "wood", sides=8)
    box(10.5, 0.5, (1.4, 0.2, 0.2), "wood", z=1.4)
    bpy.ops.mesh.primitive_uv_sphere_add(radius=0.3, location=at(10.5, 0.5, 2.1))
    put(bpy.context.object, "wood")
    # Lectern of the tutorial, south of the ring.
    box(9.0, -4.2, (0.8, 0.6, 1.1), "wood")
    box(9.0, -4.2, (0.9, 0.7, 0.12), "label", z=1.1)


def fountain():
    disc(-10.5, -6.0, 2.2, "stone_dark", z=0.0)
    cylinder(-10.5, -6.0, 2.0, 0.5, "stone")
    disc(-10.5, -6.0, 1.7, "water", z=0.5)
    cylinder(-10.5, -6.0, 0.35, 1.8, "stone")
    disc(-10.5, -6.0, 0.8, "water", z=1.8)


def arrival():
    # Stairs going down toward the camera, out of the island.
    for i in range(5):
        box(0, -10.2 - i * 0.55, (3.4, 0.55, 0.3), "stone", z=-0.3 * (i + 1))
    for side in (-1, 1):
        cylinder(side * 2.2, -9.4, 0.3, 2.6, "block", sides=6)
        box(side * 2.2, -9.4, (0.15, 0.6, 1.6), "banner", z=1.0)


def pond():
    for u, v, r in [(10.5, 7.2, 1.8), (12.5, 6.4, 1.4), (9.0, 6.0, 1.1)]:
        disc(u, v, r, "water", z=0.01)


def framing():
    # Trees that frame the picture, cut by its sides; bushes that close the corners.
    for u, v, s in [(-17.0, 6.5, 1.3), (-15.5, 9.0, 1.0), (16.0, 7.5, 1.2), (-17.5, -5.0, 1.1), (17.0, -5.5, 1.2),
                    (-4.0, 9.5, 0.8), (5.0, 9.8, 0.9), (14.0, 3.0, 0.8)]:
        tree(u, v, s)
    for u, v in [(-14.0, -8.0), (-7.0, -4.0), (12.5, -7.8), (5.5, -8.4), (-5.8, -8.6), (15, 1), (-15, 2.5), (6, 6.5),
                 (-3, 5.5), (3.2, 5.0)]:
        bush(u, v)


def players():
    for u, v, c in [(0.8, -2.8, "pyra"), (-1.5, 3.8, "kael"), (-4.5, 0.8, "shade"), (6.5, 0.0, "warden"),
                    (1.0, -6.5, "nyra"), (-8.0, -4.6, "morgrave")]:
        hero_stand_in(u, v, c)


LABELS = [
    (0, 0.3, 5.0, "Great Sigil"), (0, 8.2, 7.0, "Gate of Duels"), (-8.0, 4.5, 5.5, "Six heroes"),
    (10.5, 0.5, 4.0, "Training ring"), (9.0, -4.6, 1.6, "Lectern"), (-10.5, -6.0, 3.5, "Fountain"),
    (0, -11.0, 2.5, "Arrival"), (10.5, 7.0, 2.5, "Pond"),
]


def label(text, u, v, z, facing):
    bpy.ops.object.text_add(location=at(u, v, z))
    obj = bpy.context.object
    obj.data.body = text
    obj.data.align_x = "CENTER"
    obj.data.size = 0.9
    obj.data.extrude = 0.02
    put(obj, "label", glow=1.5)
    obj.visible_shadow = False
    obj.rotation_euler = facing
    return obj


# --- Pictures -----------------------------------------------------------------------------------------------------------

def setup_world():
    scene = bpy.context.scene
    try:
        scene.render.engine = "BLENDER_EEVEE"
    except TypeError:
        pass
    scene.render.resolution_x, scene.render.resolution_y = 1920, 1080
    scene.render.image_settings.file_format = "JPEG"
    scene.render.image_settings.quality = 88
    scene.view_settings.view_transform = "AgX"
    world = scene.world or bpy.data.worlds.new("World")
    scene.world = world
    world.use_nodes = True
    background = next(n for n in world.node_tree.nodes if n.type == "BACKGROUND")
    background.inputs["Color"].default_value = linear("173d43")
    background.inputs["Strength"].default_value = 0.6
    sun = bpy.data.lights.new("sun", "SUN")
    sun.energy = 3.5
    sun.color = (1.0, 0.88, 0.68)
    sun.angle = math.radians(3)
    holder = bpy.data.objects.new("sun", sun)
    holder.rotation_euler = (math.radians(46), 0.0, math.atan2(UP.y, UP.x) - math.pi / 2 + math.radians(46))
    scene.collection.objects.link(holder)


def game_camera():
    data = bpy.data.cameras.new("game")
    data.angle_y = FOV
    data.sensor_fit = "VERTICAL"
    cam = bpy.data.objects.new("game_camera", data)
    back = -(UP * math.cos(PITCH)) + Vector((0, 0, math.sin(PITCH)))
    cam.location = at(0, 0.3) + back * DISTANCE
    cam.rotation_euler = (math.pi / 2 - PITCH, 0.0, YAW + 0.0)
    cam.rotation_euler.z = math.atan2(UP.y, UP.x) - math.pi / 2
    bpy.context.scene.collection.objects.link(cam)
    return cam


def top_camera():
    data = bpy.data.cameras.new("top")
    data.type = "ORTHO"
    data.ortho_scale = 44.0
    cam = bpy.data.objects.new("top_camera", data)
    cam.location = at(0, 0.5, 60.0)
    cam.rotation_euler = (0.0, 0.0, math.atan2(UP.y, UP.x) - math.pi / 2)
    bpy.context.scene.collection.objects.link(cam)
    return cam


def render(cam, path):
    scene = bpy.context.scene
    scene.camera = cam
    scene.render.filepath = path
    bpy.ops.render.render(write_still=True)


def build_scene():
    # A scene of its own: the open file and its other scenes are left as they are.
    old = bpy.data.scenes.get("plaza_blockout")
    if old is not None:
        bpy.data.scenes.remove(old)
    if bpy.context.window is not None:
        bpy.context.window.scene = bpy.data.scenes.new("plaza_blockout")
    else:
        # Headless: the scene of the empty file.
        for obj in list(bpy.context.scene.objects):
            bpy.data.objects.remove(obj)
    setup_world()
    island()
    paths()
    great_sigil()
    gate_of_duels()
    hero_statues()
    training_ring()
    fountain()
    arrival()
    pond()
    framing()


def sheet(out_dir):
    build_scene()
    players()
    game = game_camera()
    top = top_camera()
    facing_game = game.rotation_euler.copy()
    facing_top = top.rotation_euler.copy()
    game_labels = [label(t, u, v, z, facing_game) for u, v, z, t in LABELS]
    top_labels = [label(t, u, v, 6.0, facing_top) for u, v, z, t in LABELS]
    os.makedirs(out_dir, exist_ok=True)
    for obj in top_labels:
        obj.hide_render = True
    render(game, os.path.join(out_dir, "sheet_game.jpg"))
    for obj in top_labels:
        obj.hide_render = False
    for obj in game_labels:
        obj.hide_render = True
    render(top, os.path.join(out_dir, "sheet_top.jpg"))
    for obj in game_labels:
        obj.hide_render = False


# --- For the game -------------------------------------------------------------------------------------------------------

# Places a hero can walk to and use, by their screen position; the arrival is where heroes come in.
PLACES = {"sigil": (0, 0.3), "gate": (0, 8.2), "dummy": (10.5, 0.5), "lectern": (9.0, -4.2), "fountain": (-10.5, -6.0),
          "statues": (-8.0, 4.5), "arrival": (0, -8.5)}


def grid_size():
    """Tiles of the walk mask: the island and one tile around, centered on the middle of the plaza."""
    reach = max(max(abs(p.x), abs(p.y)) for p in (at(u, v) for u, v in ISLAND))
    side = 2 * math.ceil(reach + 1.0)
    return side, side


def tile_of(point, size):
    """Tile under a point of Blender, as Godot counts it (WorldMap.place)."""
    return (round(point.x + (size[0] - 1) * 0.5), round(-point.y + (size[1] - 1) * 0.5))


def inside(solid, point):
    """Odd crossings along a ray: the point is inside the closed shape. The tree counts in the shape's own space."""
    tree, back = solid
    point = back @ point
    crossings = 0
    way = Vector((0.6, 0.48, 0.64))
    while crossings < 64:
        hit = tree.ray_cast(point, way)[0]
        if hit is None:
            break
        crossings += 1
        point = hit + way * 1e-4
    return crossings % 2 == 1


def walk_mask(size):
    depsgraph = bpy.context.evaluated_depsgraph_get()
    scene = bpy.context.scene
    # What stands on the ground and is not walked on: tried from inside, since its base touches the floor.
    solids = []
    for obj in scene.objects:
        if obj.type != "MESH" or obj.get("walk") is not None:
            continue
        low = min((obj.matrix_world @ Vector(c)).z for c in obj.bound_box)
        if -1.0 < low < REACH:
            tree = BVHTree.FromObject(obj, depsgraph)
            solids.append((tree, obj.matrix_world.inverted(), min(max(low + 0.1, PROBE), REACH)))
    rows = []
    for j in range(size[1]):
        row = ""
        for i in range(size[0]):
            kinds = []
            for dx, dz in SAMPLES:
                x, z = i - (size[0] - 1) * 0.5 + dx, j - (size[1] - 1) * 0.5 + dz
                hit, where, _normal, _index, obj, _matrix = scene.ray_cast(depsgraph, Vector((x, -z, REACH)), Vector((0, 0, -1)),
                                                                          distance=REACH + 0.3)
                if not hit or where.z < -0.1:
                    kinds.append("void")
                else:
                    kinds.append(obj.get("walk", "solid"))
                if any(inside(solid, Vector((x, -z, height))) for *solid, height in solids):
                    kinds.append("solid")
            if "solid" in kinds:
                row += "#"
            elif "void" in kinds or kinds[0] == WATER:
                row += "~"
            else:
                row += "."
        rows.append(row)
    return rows


def export_game():
    build_scene()
    size = grid_size()
    rows = walk_mask(size)
    places = {name: list(tile_of(at(u, v), size)) for name, (u, v) in PLACES.items()}
    layout = {"id": "plaza", "name": "Sanctuary of Sigils", "version": 2, "size": list(size), "theme": "temple",
              "tiles": rows, "places": places, "decor_seed": 2112}
    with open(os.path.join(ROOT, "game", "data", "plaza.map.json"), "w", encoding="utf-8", newline="\n") as file:
        file.write(json.dumps(layout, indent=2) + "\n")
    # The plain shapes gave the walk mask; the game gets the models of build_plaza.py, at the same places.
    for obj in list(bpy.context.scene.objects):
        bpy.data.objects.remove(obj)
    sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
    import build_plaza
    build_plaza.build_all()
    build_plaza.bake_light()
    bpy.ops.object.select_all(action="DESELECT")
    for obj in bpy.context.scene.objects:
        obj.select_set(obj.type in ("MESH", "EMPTY"))
    glb = os.path.join(ROOT, "game", "assets", "props", "plaza", "sanctuary.glb")
    os.makedirs(os.path.dirname(glb), exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=glb, export_format="GLB", use_selection=True, export_yup=True, export_cameras=False,
                              export_lights=False, export_texcoords=False, export_normals=True, export_tangents=False,
                              export_vertex_color="ACTIVE", export_all_vertex_colors=False)
    for obj in bpy.context.scene.objects:
        if obj.type == "MESH":
            print("%-16s %6d triangles" % (obj.name, len(obj.data.polygons)))
    triangles = sum(sum(len(p.vertices) - 2 for p in o.data.polygons) for o in bpy.context.scene.objects if o.type == "MESH")
    print("plaza: %dx%d tiles, %d walkable, %d triangles" % (size[0], size[1], sum(r.count(".") for r in rows), triangles))


if __name__ == "__main__":
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    if argv and argv[0] == "game":
        export_game()
    else:
        sheet(os.path.join(ROOT, "docs", "plaza"))
