"""Shared helpers to build low-poly models from code. 1 unit = 1 tile, Z up, origin on the ground.

Colors live on the vertices. Alpha below 1 = the part glows (see toon.gdshader).
Every model gets a dark shell (material M_Outline), slightly larger and inside out: the outline.
"""
import math
import os
import random

import bmesh
import bpy
from mathutils import Matrix, Vector

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))


def linear(hex_color, light=1.0, alpha=1.0):
    values = [int(hex_color[i:i + 2], 16) / 255.0 for i in (0, 2, 4)]
    values = [(v / 12.92 if v <= 0.04045 else ((v + 0.055) / 1.055) ** 2.4) for v in values]
    return (*[min(1.0, v * light) for v in values], alpha)


def material(name):
    return bpy.data.materials.get(name) or bpy.data.materials.new(name)


class Model:
    """Collects simple solids, then becomes one mesh."""

    def __init__(self, name, seed=1, outline=0.02):
        self.name = name
        self.random = random.Random(seed)
        self.outline = outline
        self.bm = bmesh.new()
        self.color = self.bm.loops.layers.float_color.new("Color")
        self.deform = self.bm.verts.layers.deform.new()
        self.bones = []

    # --- solids -----------------------------------------------------------
    def box(self, at, size, color, bevel=0.03, top=1.0, turn=(0, 0, 0), jitter=0.0, **more):
        """Box centered on `at`. `top` scales the upper face."""
        part = bmesh.new()
        bmesh.ops.create_cube(part, size=1.0)
        for v in part.verts:
            wide = top if v.co.z > 0 else 1.0
            v.co = Vector((v.co.x * size[0] * wide, v.co.y * size[1] * wide, v.co.z * size[2]))
        if bevel > 0:
            bmesh.ops.bevel(part, geom=part.edges[:], offset=min(bevel, min(size) * 0.45), segments=1, affect="EDGES")
        self._add(part, at, turn, color, jitter, **more)

    def tube(self, at, low, high, height, color, sides=10, bevel=0.0, turn=(0, 0, 0), jitter=0.0, **more):
        part = bmesh.new()
        bmesh.ops.create_cone(part, cap_ends=True, segments=sides, radius1=low, radius2=max(high, 0.0001), depth=height)
        if bevel > 0:
            rims = [e for e in part.edges if abs(e.verts[0].co.z - e.verts[1].co.z) < 0.001]
            bmesh.ops.bevel(part, geom=rims, offset=bevel, segments=1, affect="EDGES")
        bmesh.ops.remove_doubles(part, verts=part.verts, dist=0.001)
        self._add(part, at, turn, color, jitter, **more)

    def ball(self, at, size, color, rows=6, sides=10, turn=(0, 0, 0), jitter=0.0, **more):
        part = bmesh.new()
        bmesh.ops.create_uvsphere(part, u_segments=sides, v_segments=rows, radius=1.0)
        for v in part.verts:
            v.co = Vector((v.co.x * size[0], v.co.y * size[1], v.co.z * size[2]))
        self._add(part, at, turn, color, jitter, **more)

    def flat(self, points, color, **more):
        """One face, not outlined."""
        part = bmesh.new()
        part.faces.new([part.verts.new(p) for p in points])
        self._add(part, (0, 0, 0), (0, 0, 0), color, 0.0, shell=False, **more)

    def ring(self, z, inner, outer, color, sides=24, skip=0, **more):
        for i in range(sides):
            if skip and i % skip == 0:
                continue
            a, b = (math.tau * k / sides for k in (i, i + 1))
            spot = lambda angle, r: (math.cos(angle) * r, math.sin(angle) * r, z)
            self.flat([spot(a, inner), spot(a, outer), spot(b, outer), spot(b, inner)], color, **more)

    def _add(self, part, at, turn, color, jitter, shade=0.0, vary=0.04, shell=True, weights=None, smooth=False):
        """`shade`: how much darker the bottom is. `weights`: {bone: share} or a function of the position."""
        place = Matrix.Translation(Vector(at)) @ Matrix.Rotation(turn[2], 4, "Z") @ Matrix.Rotation(turn[1], 4, "Y") \
            @ Matrix.Rotation(turn[0], 4, "X")
        if jitter:
            for v in part.verts:
                v.co += Vector([self.random.uniform(-jitter, jitter) for _ in range(3)])
        bmesh.ops.transform(part, matrix=place, verts=part.verts)
        bmesh.ops.recalc_face_normals(part, faces=part.faces) if shell else None
        heights = [v.co.z for v in part.verts]
        low, span = min(heights), max(max(heights) - min(heights), 0.001)
        copies = {}
        for v in part.verts:
            new = self.bm.verts.new(v.co)
            copies[v] = new
            share = weights(new.co) if callable(weights) else weights
            for bone, value in (share or {}).items():
                if bone not in self.bones:
                    self.bones.append(bone)
                if value > 0.001:
                    new[self.deform][self.bones.index(bone)] = value
        for f in part.faces:
            face = self.bm.faces.new([copies[v] for v in f.verts])
            face.smooth = smooth
            face.material_index = 0 if shell else 2
            tint = 1.0 + self.random.uniform(-vary, vary)
            for old, loop in zip(f.loops, face.loops):
                deep = 1.0 - shade * (1.0 - (old.vert.co.z - low) / span)
                loop[self.color] = (*[c * tint * deep for c in color[:3]], color[3])
        part.free()

    # --- result -----------------------------------------------------------
    def build(self):
        """Adds the outline and returns the object."""
        bm = self.bm
        if self.outline > 0:
            solid = [f for f in bm.faces if f.material_index == 0]
            copy = bmesh.ops.duplicate(bm, geom=solid + list({v for f in solid for v in f.verts}))["geom"]
            faces = [g for g in copy if isinstance(g, bmesh.types.BMFace)]
            verts = [g for g in copy if isinstance(g, bmesh.types.BMVert)]
            normals = {v: sum((f.normal for f in v.link_faces), Vector()).normalized() for v in verts}
            for v in verts:
                v.co += normals[v] * self.outline
            bmesh.ops.reverse_faces(bm, faces=faces)
            for f in faces:
                f.material_index = 1
                f.smooth = True
        for f in bm.faces:
            if f.material_index == 2:
                f.material_index = 0
        bmesh.ops.triangulate(bm, faces=bm.faces[:])
        mesh = bpy.data.meshes.new(self.name)
        mesh.materials.append(material("M_Prop"))
        if self.outline > 0:
            mesh.materials.append(material("M_Outline"))
        bm.to_mesh(mesh)
        bm.free()
        mesh.color_attributes.active_color = mesh.color_attributes["Color"]
        mesh.color_attributes.render_color_index = 0
        thing = bpy.data.objects.new(self.name, mesh)
        for bone in self.bones:
            thing.vertex_groups.new(name=bone)
        bpy.context.scene.collection.objects.link(thing)
        return thing


def start():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def finish(blend, glb, **more):
    """Saves the source and exports the game file. Paths from the repo root."""
    for path in (blend, glb):
        os.makedirs(os.path.dirname(os.path.join(ROOT, path)), exist_ok=True)
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(ROOT, blend), compress=True)
    bpy.ops.export_scene.gltf(
        filepath=os.path.join(ROOT, glb), export_format="GLB", export_yup=True, export_apply=False,
        export_cameras=False, export_lights=False, export_texcoords=False, export_normals=True,
        export_tangents=False, export_vertex_color="ACTIVE", export_all_vertex_colors=False, **more)
    for thing in bpy.data.objects:
        if thing.type == "MESH":
            print("%-28s %5d triangles" % (thing.name, len(thing.data.polygons)))


def preview(path, size=(1400, 900), columns=6, gap=1.6):
    """Contact sheet of every mesh, to check the shapes without starting the game."""
    scene = bpy.context.scene
    things = [o for o in bpy.data.objects if o.type == "MESH"]
    for i, thing in enumerate(things):
        thing.location = ((i % columns) * gap, -(i // columns) * gap * 1.4, 0)
    for name in ("M_Prop", "M_Outline"):
        mat = material(name)
        mat.use_nodes = True
        nodes = mat.node_tree.nodes
        shader = next(n for n in nodes if n.type == "BSDF_PRINCIPLED")
        if name == "M_Prop":
            color = nodes.new("ShaderNodeVertexColor")
            color.layer_name = "Color"
            mat.node_tree.links.new(color.outputs["Color"], shader.inputs["Base Color"])
        else:
            shader.inputs["Base Color"].default_value = (0.01, 0.01, 0.015, 1)
        mat.use_backface_culling = True
    light = bpy.data.objects.new("Sun", bpy.data.lights.new("Sun", "SUN"))
    light.data.energy = 3.0
    light.rotation_euler = (0.6, 0.3, 0.4)
    rows = math.ceil(len(things) / columns)
    middle = Vector(((min(columns, len(things)) - 1) * gap / 2, -(rows - 1) * gap * 0.7, 0.3))
    camera = bpy.data.objects.new("Camera", bpy.data.cameras.new("Camera"))
    camera.data.type = "ORTHO"
    camera.data.ortho_scale = max(columns * gap, rows * gap * 1.6) + 0.6
    camera.rotation_euler = (math.radians(50), 0, 0)
    camera.location = middle + Vector((0, -20 * math.sin(math.radians(50)), 20 * math.cos(math.radians(50))))
    world = bpy.data.worlds.new("World")
    world.color = (0.35, 0.4, 0.45)
    scene.world = world
    for extra in (light, camera):
        scene.collection.objects.link(extra)
    scene.camera = camera
    scene.render.resolution_x, scene.render.resolution_y = size
    scene.render.filepath = path
    scene.view_settings.view_transform = "Standard"
    bpy.ops.render.render(write_still=True)
