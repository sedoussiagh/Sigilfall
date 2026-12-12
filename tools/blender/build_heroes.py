"""Builds the shared skeleton, the placeholder body, the outfits and the animations.
Run: tools/blender/build.sh heroes

The hero stands in a T-pose, facing -Y, with the left hand towards +X.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
from mathutils import Matrix, Vector

import kit
from kit import Model, linear

# --- skeleton ----------------------------------------------------------------
# Names of Godot's SkeletonProfileHumanoid. name: (parent, head, tail)
BONES = {
    "Hips": (None, (0, 0, 0.72), (0, 0, 0.86)),
    "Spine": ("Hips", (0, 0, 0.86), (0, 0, 1.0)),
    "Chest": ("Spine", (0, 0, 1.0), (0, 0, 1.24)),
    "Neck": ("Chest", (0, 0, 1.24), (0, 0, 1.32)),
    "Head": ("Neck", (0, 0, 1.32), (0, 0, 1.7)),
    "socket_head": ("Head", (0, 0, 1.32), (0, 0.1, 1.32)),
    "socket_back": ("Chest", (0, 0.16, 1.12), (0, 0.26, 1.12)),
}
for side, way in (("Left", 1), ("Right", -1)):
    BONES.update({
        side + "Shoulder": ("Chest", (0.06 * way, 0, 1.2), (0.2 * way, 0, 1.2)),
        side + "UpperArm": (side + "Shoulder", (0.2 * way, 0, 1.2), (0.44 * way, 0, 1.2)),
        side + "LowerArm": (side + "UpperArm", (0.44 * way, 0, 1.2), (0.68 * way, 0, 1.2)),
        side + "Hand": (side + "LowerArm", (0.68 * way, 0, 1.2), (0.82 * way, 0, 1.2)),
        "socket_hand_" + side[0].lower(): (side + "Hand", (0.75 * way, 0, 1.2), (0.75 * way, 0.1, 1.2)),
        side + "UpperLeg": ("Hips", (0.12 * way, 0, 0.72), (0.12 * way, 0, 0.4)),
        side + "LowerLeg": (side + "UpperLeg", (0.12 * way, 0, 0.4), (0.12 * way, 0, 0.08)),
        side + "Foot": (side + "LowerLeg", (0.12 * way, 0, 0.08), (0.12 * way, -0.16, 0.03)),
    })


def skeleton():
    armature = bpy.data.objects.new("Skeleton", bpy.data.armatures.new("Skeleton"))
    bpy.context.scene.collection.objects.link(armature)
    bpy.context.view_layer.objects.active = armature
    bpy.ops.object.mode_set(mode="EDIT")
    for name, (parent, head, tail) in BONES.items():
        bone = armature.data.edit_bones.new(name)
        bone.head, bone.tail = head, tail
        if parent:
            bone.parent = armature.data.edit_bones[parent]
    bpy.ops.object.mode_set(mode="OBJECT")
    return armature


# --- models ------------------------------------------------------------------
SKIN = linear("e8b48c")
CLOTH = linear("5b5348")
DARK = linear("2a2426")
EMBER, DEEP, HOT = linear("e8572a"), linear("7a1f12"), linear("ffd27a")
FLAME = linear("ff7a35", alpha=0.45)
GOLD, STEEL, STEEL_DARK = linear("d9a441"), linear("6b7a88"), linear("3d4752")
WOOD = linear("5a3a22")
ICE, ICE_DEEP, FROST = linear("4fb3e8"), linear("1d4e7a"), linear("dff6ff")
CRYSTAL = linear("a9e4ff", alpha=0.35)
VIOLET, NIGHT, GLINT = linear("7b4fd6"), linear("1e1530"), linear("ff3d6e", alpha=0.2)
VEIL = linear("35265a")
QUARTER = math.pi / 2


def body():
    m = Model("body_a", 1, outline=0.014)
    m.ball((0, 0, 1.5), (0.2, 0.19, 0.21), SKIN, rows=8, sides=12, weights={"Head": 1}, vary=0.0)
    for x in (-0.075, 0.075):
        m.box((x, -0.178, 1.5), (0.035, 0.03, 0.075), DARK, bevel=0.01, weights={"Head": 1}, shell=False)
    m.tube((0, 0, 1.28), 0.07, 0.07, 0.14, SKIN, sides=8, weights={"Neck": 1})
    m.tube((0, 0, 1.12), 0.15, 0.2, 0.28, CLOTH, sides=10, bevel=0.03, weights={"Chest": 1})
    m.tube((0, 0, 0.92), 0.15, 0.15, 0.2, CLOTH, sides=10, weights={"Spine": 1})
    m.tube((0, 0, 0.77), 0.17, 0.15, 0.16, CLOTH, sides=10, bevel=0.03, weights={"Hips": 1})
    for side, way in (("Left", 1), ("Right", -1)):
        arm = (0, QUARTER * way, 0)
        m.ball((0.2 * way, 0, 1.2), (0.09, 0.085, 0.085), CLOTH, weights={side + "UpperArm": 1}, rows=6, sides=8)
        m.tube((0.33 * way, 0, 1.2), 0.07, 0.06, 0.24, SKIN, sides=8, turn=arm, weights={side + "UpperArm": 1})
        m.ball((0.44 * way, 0, 1.2), (0.065, 0.065, 0.065), SKIN, weights={side + "LowerArm": 1}, rows=6, sides=8)
        m.tube((0.56 * way, 0, 1.2), 0.06, 0.055, 0.24, SKIN, sides=8, turn=arm, weights={side + "LowerArm": 1})
        m.box((0.75 * way, 0, 1.2), (0.14, 0.13, 0.11), SKIN, bevel=0.035, weights={side + "Hand": 1})
        m.tube((0.12 * way, 0, 0.56), 0.075, 0.095, 0.32, CLOTH, sides=8, weights={side + "UpperLeg": 1})
        m.ball((0.12 * way, 0, 0.4), (0.08, 0.08, 0.08), CLOTH, weights={side + "LowerLeg": 1}, rows=6, sides=8)
        m.tube((0.12 * way, 0, 0.24), 0.065, 0.075, 0.32, CLOTH, sides=8, weights={side + "LowerLeg": 1})
        m.box((0.12 * way, -0.05, 0.055), (0.14, 0.27, 0.11), DARK, bevel=0.03, weights={side + "Foot": 1})
    return m.build()


def skirt_weights(at):
    """Cloth follows the legs more and more towards the bottom."""
    low = max(0.0, min(1.0, (0.74 - at.z) / 0.5)) * 0.8
    left = max(0.0, min(1.0, 0.5 + at.x / 0.24))
    return {"Hips": 1.0 - low, "LeftUpperLeg": low * left, "RightUpperLeg": low * (1.0 - left)}


def skirt(m, rings, color, sides=14):
    """Open cone in bands, so that it bends. rings: (height, radius) from top to bottom."""
    for (high, wide), (low, wider) in zip(rings, rings[1:]):
        m.tube((0, 0, (high + low) / 2), wider, wide, high - low, color, sides=sides, weights=skirt_weights, shade=0.15)


def outfit_pyra():
    m = Model("outfit_pyra", 2, outline=0.016)
    skirt(m, ((0.84, 0.195), (0.62, 0.265), (0.4, 0.3), (0.2, 0.33)), DEEP)
    skirt(m, ((0.2, 0.335), (0.14, 0.345)), HOT)
    m.tube((0, 0, 0.86), 0.185, 0.18, 0.09, HOT, sides=12, weights={"Spine": 1})
    m.tube((0, 0, 1.06), 0.175, 0.225, 0.34, EMBER, sides=12, bevel=0.03, weights={"Chest": 1})
    m.tube((0, 0, 1.265), 0.225, 0.12, 0.1, DEEP, sides=10, weights={"Chest": 1})
    m.box((0, -0.215, 1.08), (0.09, 0.03, 0.12), linear("ffd27a", alpha=0.4), top=0.4, bevel=0.01, weights={"Chest": 1})
    for side, way in (("Left", 1), ("Right", -1)):
        arm = (0, QUARTER * way, 0)
        m.ball((0.21 * way, 0, 1.22), (0.12, 0.12, 0.1), EMBER, weights={side + "UpperArm": 1}, rows=6, sides=9)
        m.tube((0.34 * way, 0, 1.2), 0.085, 0.08, 0.2, EMBER, sides=9, turn=arm, weights={side + "UpperArm": 1})
        m.tube((0.56 * way, 0, 1.2), 0.08, 0.125, 0.24, DEEP, sides=9, turn=arm, weights={side + "LowerArm": 1})
        m.tube((0.675 * way, 0, 1.2), 0.13, 0.13, 0.03, HOT, sides=9, turn=arm, weights={side + "LowerArm": 1})
    return m.build()


def outfit_kael():
    m = Model("outfit_kael", 3, outline=0.018)
    m.box((0, 0, 1.1), (0.52, 0.38, 0.34), STEEL, bevel=0.07, top=1.12, weights={"Chest": 1})
    m.box((0, -0.2, 1.1), (0.17, 0.05, 0.26), GOLD, bevel=0.02, weights={"Chest": 1})
    m.box((0, 0, 0.91), (0.4, 0.32, 0.12), STEEL_DARK, bevel=0.04, weights={"Spine": 1})
    m.box((0, 0, 0.81), (0.46, 0.36, 0.11), GOLD, bevel=0.03, weights={"Hips": 1})
    m.box((0, -0.18, 0.66), (0.18, 0.04, 0.26), GOLD, bevel=0.015, weights={"Hips": 1})
    for side, way in (("Left", 1), ("Right", -1)):
        arm = (0, QUARTER * way, 0)
        m.box((0.19 * way, 0, 0.68), (0.13, 0.32, 0.2), STEEL, bevel=0.03, turn=(0, -0.15 * way, 0),
              weights={"Hips": 0.5, side + "UpperLeg": 0.5})
        m.ball((0.25 * way, 0, 1.25), (0.17, 0.17, 0.15), GOLD, weights={side + "UpperArm": 1}, rows=7, sides=10)
        m.tube((0.36 * way, 0, 1.2), 0.09, 0.085, 0.16, STEEL_DARK, sides=8, turn=arm, weights={side + "UpperArm": 1})
        m.tube((0.57 * way, 0, 1.2), 0.09, 0.12, 0.23, STEEL, sides=8, turn=arm, weights={side + "LowerArm": 1})
        m.box((0.75 * way, 0, 1.2), (0.16, 0.16, 0.14), STEEL_DARK, bevel=0.03, weights={side + "Hand": 1})
        m.tube((0.12 * way, 0, 0.25), 0.105, 0.12, 0.28, STEEL, sides=8, weights={side + "LowerLeg": 1})
        m.box((0.12 * way, -0.08, 0.41), (0.15, 0.1, 0.13), GOLD, bevel=0.03, weights={side + "LowerLeg": 1})
        m.box((0.12 * way, -0.05, 0.065), (0.2, 0.32, 0.13), STEEL_DARK, bevel=0.03, weights={side + "Foot": 1})
    return m.build()


def outfit_warden():
    """Heavy coat and a wide fur mantle: the broadest shoulders of the four."""
    m = Model("outfit_warden", 9, outline=0.018)
    skirt(m, ((0.86, 0.23), (0.62, 0.3), (0.38, 0.33)), ICE_DEEP)
    skirt(m, ((0.38, 0.35), (0.3, 0.36)), FROST)
    m.box((0, -0.285, 0.6), (0.17, 0.05, 0.42), ICE, bevel=0.015, turn=(0.2, 0, 0), weights={"Hips": 1})
    m.tube((0, 0, 0.87), 0.235, 0.225, 0.1, FROST, sides=10, weights={"Spine": 1})
    m.box((0, -0.235, 0.87), (0.1, 0.05, 0.1), CRYSTAL, bevel=0.02, weights={"Spine": 1})
    m.tube((0, 0, 1.07), 0.215, 0.26, 0.32, ICE, sides=10, bevel=0.03, weights={"Chest": 1})
    for i in range(9):
        a = math.tau * i / 9
        m.ball((math.cos(a) * 0.23, math.sin(a) * 0.19, 1.25), (0.12, 0.11, 0.09), FROST, rows=5, sides=6, weights={"Chest": 1})
    for side, way in (("Left", 1), ("Right", -1)):
        arm = (0, QUARTER * way, 0)
        m.ball((0.27 * way, 0, 1.26), (0.17, 0.17, 0.13), FROST, weights={side + "UpperArm": 1}, rows=6, sides=9)
        for x, size in ((0.25, 1.0), (0.34, 0.75)):
            m.tube((x * way, 0.02, 1.4), 0.05 * size, 0.0, 0.2 * size, CRYSTAL, sides=5, turn=(0, 0.35 * way, 0), weights={side + "UpperArm": 1})
        m.tube((0.37 * way, 0, 1.2), 0.105, 0.1, 0.18, ICE, sides=9, turn=arm, weights={side + "UpperArm": 1})
        m.tube((0.57 * way, 0, 1.2), 0.1, 0.125, 0.22, ICE_DEEP, sides=9, turn=arm, weights={side + "LowerArm": 1})
        m.tube((0.685 * way, 0, 1.2), 0.14, 0.14, 0.05, FROST, sides=9, turn=arm, weights={side + "LowerArm": 1})
        m.box((0.75 * way, 0, 1.2), (0.16, 0.16, 0.14), ICE_DEEP, bevel=0.04, weights={side + "Hand": 1})
        m.tube((0.12 * way, 0, 0.2), 0.11, 0.115, 0.24, ICE_DEEP, sides=8, weights={side + "LowerLeg": 1})
        m.tube((0.12 * way, 0, 0.33), 0.125, 0.125, 0.06, FROST, sides=8, weights={side + "LowerLeg": 1})
        m.box((0.12 * way, -0.05, 0.065), (0.19, 0.31, 0.13), ICE_DEEP, bevel=0.03, weights={side + "Foot": 1})
    return m.build()


def outfit_shade():
    """Thin and dark: tight suit, red scarf, short torn cape."""
    m = Model("outfit_shade", 10, outline=0.014)
    m.tube((0, 0, 1.06), 0.155, 0.205, 0.32, NIGHT, sides=10, bevel=0.03, weights={"Chest": 1})
    m.tube((0, 0, 0.9), 0.16, 0.155, 0.16, NIGHT, sides=10, weights={"Spine": 1})
    for turn in (0.75, -0.75):
        m.box((0, -0.16, 1.07), (0.05, 0.07, 0.36), VIOLET, bevel=0.01, turn=(0, turn, 0), weights={"Chest": 1})
    m.tube((0, 0, 0.83), 0.18, 0.175, 0.06, VIOLET, sides=10, weights={"Hips": 1})
    m.tube((0, 0, 1.28), 0.19, 0.14, 0.1, GLINT, sides=9, weights={"Chest": 1})
    for x, low, size in ((-0.13, 0.52, 0.9), (0.0, 0.42, 1.0), (0.13, 0.55, 0.9)):
        m.box((x, 0.2, (1.24 + low) / 2), (0.14, 0.03, 1.24 - low), VEIL, bevel=0.01, top=0.8, turn=(-0.08, 0, 0),
              weights=lambda at: {"Chest": max(0.0, min(1.0, (at.z - 0.6) / 0.5)), "Hips": 1.0 - max(0.0, min(1.0, (at.z - 0.6) / 0.5))})
        m.tube((x, 0.225, low - 0.02), 0.0, 0.055 * size, 0.14, VEIL, sides=4, weights={"Hips": 1})
    for side, way in (("Left", 1), ("Right", -1)):
        arm = (0, QUARTER * way, 0)
        m.tube((0.22 * way, 0, 1.24), 0.11, 0.05, 0.1, VIOLET, sides=7, weights={side + "UpperArm": 1})
        m.tube((0.34 * way, 0, 1.2), 0.08, 0.072, 0.22, NIGHT, sides=8, turn=arm, weights={side + "UpperArm": 1})
        m.tube((0.56 * way, 0, 1.2), 0.07, 0.08, 0.24, VEIL, sides=8, turn=arm, weights={side + "LowerArm": 1})
        m.tube((0.5 * way, 0, 1.2), 0.085, 0.085, 0.03, VIOLET, sides=8, turn=arm, weights={side + "LowerArm": 1})
        m.box((0.75 * way, 0, 1.2), (0.15, 0.14, 0.12), NIGHT, bevel=0.03, weights={side + "Hand": 1})
        m.tube((0.12 * way, 0, 0.56), 0.082, 0.102, 0.32, NIGHT, sides=8, weights={side + "UpperLeg": 1})
        m.tube((0.12 * way, 0, 0.23), 0.078, 0.09, 0.3, VEIL, sides=8, weights={side + "LowerLeg": 1})
        m.tube((0.12 * way, 0, 0.37), 0.094, 0.094, 0.03, VIOLET, sides=8, weights={side + "LowerLeg": 1})
    return m.build()


def accessories():
    """Rigid parts. Origin = the socket. Held things point to -Y in the T-pose, which is up once the elbow bends."""
    m = Model("hair_flame", 4, outline=0.014)
    m.ball((0, 0.035, 0.22), (0.215, 0.2, 0.2), EMBER, rows=7, sides=10)
    for x, y, z, size, lean in ((0, -0.04, 0.44, 1.0, 0.1), (0.1, 0.03, 0.4, 0.85, 0.35), (-0.1, 0.03, 0.4, 0.85, 0.35),
                                (0.05, 0.13, 0.38, 0.95, 0.7), (-0.06, 0.15, 0.3, 0.9, 1.0), (0, 0.2, 0.2, 0.8, 1.35)):
        m.tube((x, y, z), 0.1 * size, 0.0, 0.3 * size, FLAME, sides=6, turn=(-lean, x * 3.0, 0))
    m.build()
    m = Model("acc_staff", 5, outline=0.014)
    along = (QUARTER, 0, 0)
    m.tube((0, -0.12, 0), 0.026, 0.03, 1.4, WOOD, sides=6, turn=along)
    m.tube((0, -0.8, 0), 0.04, 0.09, 0.1, HOT, sides=8, turn=along)
    m.ball((0, -0.93, 0), (0.1, 0.1, 0.1), linear("ffe0a0", alpha=0.05), rows=6, sides=10)
    for i in range(3):
        a = math.tau * i / 3
        m.tube((math.cos(a) * 0.11, -0.94, math.sin(a) * 0.11), 0.022, 0.0, 0.22, HOT, sides=5, turn=along)
    m.build()
    m = Model("acc_helmet", 6, outline=0.016)
    m.tube((0, 0, 0.17), 0.22, 0.23, 0.28, STEEL, sides=10, bevel=0.02)
    m.ball((0, 0, 0.3), (0.23, 0.23, 0.15), STEEL, rows=6, sides=10)
    m.box((0, -0.2, 0.19), (0.32, 0.08, 0.06), DARK, bevel=0.01)
    m.box((0, -0.225, 0.1), (0.05, 0.05, 0.2), GOLD, bevel=0.01)
    for i in range(4):
        m.box((0, -0.16 + i * 0.115, 0.47 - abs(i - 1.2) * 0.03), (0.05, 0.13, 0.16), GOLD, bevel=0.02, turn=(0.35 * (1.2 - i), 0, 0))
    m.build()
    m = Model("acc_hammer", 7, outline=0.016)
    m.tube((0, -0.16, 0), 0.032, 0.032, 0.86, WOOD, sides=6, turn=along)
    m.box((0, -0.56, 0), (0.42, 0.24, 0.24), STEEL, bevel=0.04)
    for way in (-1, 1):
        m.box((0.2 * way, -0.56, 0), (0.07, 0.28, 0.28), GOLD, bevel=0.02)
    m.tube((0, 0.28, 0), 0.05, 0.05, 0.06, GOLD, sides=6, turn=along)
    m.build()
    m = Model("acc_ice_hood", 11, outline=0.016)
    m.ball((0, 0.035, 0.2), (0.235, 0.215, 0.235), ICE_DEEP, rows=7, sides=10)
    m.tube((0, -0.1, 0.2), 0.2, 0.2, 0.1, FROST, sides=10, turn=along)
    m.ball((0, -0.06, 0.19), (0.205, 0.15, 0.2), DARK, rows=6, sides=10)
    for x in (-0.07, 0.07):
        m.box((x, -0.215, 0.2), (0.06, 0.03, 0.04), linear("dff6ff", alpha=0.0), bevel=0.005)
    for x, height, lean in ((0.0, 0.3, 0.0), (0.11, 0.22, 0.35), (-0.11, 0.22, -0.35), (0.19, 0.16, 0.7), (-0.19, 0.16, -0.7)):
        m.tube((x, -0.03, 0.42 - abs(x) * 0.5 + height * 0.3), 0.05, 0.0, height, CRYSTAL, sides=5, turn=(0, lean, 0))
    m.build()
    m = Model("acc_ice_staff", 12, outline=0.016)
    m.tube((0, -0.1, 0), 0.034, 0.034, 1.3, ICE_DEEP, sides=6, turn=along)
    m.tube((0, -0.7, 0), 0.07, 0.1, 0.12, FROST, sides=6, turn=along)
    m.tube((0, -1.0, 0), 0.12, 0.0, 0.5, CRYSTAL, sides=6, turn=along)
    for way in (-1, 1):
        m.tube((0.15 * way, -0.84, 0), 0.07, 0.0, 0.3, CRYSTAL, sides=5, turn=(QUARTER, 0, -0.6 * way))
    m.tube((0, 0.56, 0), 0.0, 0.05, 0.14, FROST, sides=5, turn=along)
    m.build()
    m = Model("acc_hood", 13, outline=0.014)
    m.ball((0, 0.04, 0.19), (0.225, 0.215, 0.225), NIGHT, rows=7, sides=10)
    m.tube((0, 0.1, 0.4), 0.15, 0.0, 0.26, NIGHT, sides=7, turn=(-0.9, 0, 0))
    m.ball((0, -0.05, 0.17), (0.212, 0.155, 0.205), linear("0b0714"), rows=6, sides=10)
    for x in (-0.07, 0.07):
        m.box((x, -0.205, 0.2), (0.08, 0.03, 0.035), linear("ff3d6e", alpha=0.0), bevel=0.004, turn=(0, 0.3 if x > 0 else -0.3, 0))
    m.box((0, -0.18, 0.08), (0.22, 0.08, 0.11), VIOLET, bevel=0.02)
    m.build()
    for name, seed in (("acc_dagger_r", 14), ("acc_dagger_l", 15)):
        m = Model(name, seed, outline=0.012)
        m.tube((0, 0, 0), 0.026, 0.026, 0.2, VEIL, sides=6, turn=along)
        m.box((0, -0.11, 0), (0.16, 0.035, 0.05), VIOLET, bevel=0.01)
        m.box((0, -0.3, 0), (0.07, 0.34, 0.025), linear("d8d2ea", alpha=0.7), bevel=0.008)
        m.tube((0, -0.52, 0), 0.04, 0.0, 0.12, GLINT, sides=4, turn=along)
        m.build()
    # The face of the shield looks away from the forearm (+X in the T-pose, left hand).
    m = Model("acc_shield", 8, outline=0.016)
    m.box((0.12, -0.02, 0), (0.07, 0.74, 0.54), GOLD, bevel=0.06)
    m.box((0.15, -0.02, 0), (0.06, 0.6, 0.4), STEEL, bevel=0.05)
    m.box((0.18, -0.02, 0), (0.05, 0.22, 0.22), linear("fff1c9", alpha=0.6), bevel=0.02, turn=(QUARTER / 2, 0, 0))
    m.build()


# --- animations ---------------------------------------------------------------
# Angles in degrees around the axes of the T-pose: x = towards the front or the back, y = sideways, z = turn.
FPS = 30
IMPACT = 12  # Every attack hits at this frame: 0.4 s, see HeroModel.IMPACT


def arm(side, drop, swing=0.0, elbow=0.0, hand=0.0):
    """drop: 90 = along the body, 0 = T-pose, -60 = raised. swing: negative = forward."""
    way = 1 if side == "Left" else -1
    return {side + "UpperArm": (swing, drop * way, 0), side + "LowerArm": (0, 0, -elbow * way), side + "Hand": (hand, 0, 0)}


def leg(side, swing, knee, spread=6.0, foot=None):
    way = 1 if side == "Left" else -1
    return {side + "UpperLeg": (swing, -spread * way, 0), side + "LowerLeg": (knee, 0, 0),
            side + "Foot": (-(swing + knee) if foot is None else foot, 0, 0)}


def torso(lean=0.0, turn=0.0, head=0.0):
    """lean: positive = forward. turn: positive = right shoulder forward."""
    return {"Spine": (lean * 0.5, 0, turn * 0.4), "Chest": (lean * 0.5, 0, turn * 0.6), "Head": (head - lean * 0.6, 0, -turn * 0.8)}


def mix(*parts, move=(0, 0, 0)):
    pose = {"move": move}
    for part in parts:
        pose.update(part)
    return pose


def stance(breath=0.0):
    return mix(torso(6 + breath * 3, 8), arm("Right", 66 - breath * 3, -12, 78), arm("Left", 62 - breath * 3, -18, 74),
               leg("Left", -16, 22, 8), leg("Right", 8, 14, 8), move=(0, 0, -0.03 - breath * 0.012))


def stride(front, back, lean, lift, swing):
    """front and back: which leg is where."""
    pose = mix(torso(lean, 10 if front == "Left" else -10), leg(front, -42, 12, 2, foot=14), leg(back, 34, 34, 2, foot=10), move=(0, 0, lift))
    pose.update(arm("Right", 72, swing if front == "Right" else -swing, 70))
    pose.update(arm("Left", 70, swing if front == "Left" else -swing, 70))
    return pose


def passing(straight, bent, lean, lift):
    return mix(torso(lean), leg(straight, -2, 8, 2), leg(bent, -30, 78, 2, foot=10), arm("Right", 72, -8, 70), arm("Left", 70, -8, 70),
               move=(0, 0, lift))


CLIPS = {
    "idle_ready": [(0, stance()), (30, stance(1.0)), (60, stance())],
    "walk": [(0, stride("Left", "Right", 9, -0.05, 24)), (4, passing("Left", "Right", 9, 0.02)),
             (8, stride("Right", "Left", 9, -0.05, 24)), (12, passing("Right", "Left", 9, 0.02)),
             (16, stride("Left", "Right", 9, -0.05, 24))],
    "dash": [(0, stride("Left", "Right", 34, -0.1, 40)), (3, passing("Left", "Right", 34, 0.0)),
             (6, stride("Right", "Left", 34, -0.1, 40)), (9, passing("Right", "Left", 34, 0.0)),
             (12, stride("Left", "Right", 34, -0.1, 40))],
    "cast_ranged": [
        (0, stance()),
        (8, mix(torso(-12, -34, 4), arm("Right", 48, -48, 100, -10), arm("Left", 30, -50, 20), leg("Left", -24, 14, 8), leg("Right", 18, 22, 10),
                move=(0, 0.1, -0.05))),
        (IMPACT, mix(torso(18, 34), arm("Right", 80, -70, 8, 34), arm("Left", 52, 40, 30), leg("Left", -34, 36, 8), leg("Right", 34, 6, 8),
                     move=(0, -0.12, -0.09))),
        (17, mix(torso(15, 30), arm("Right", 80, -66, 12, 30), arm("Left", 54, 36, 34), leg("Left", -32, 34, 8), leg("Right", 32, 6, 8),
                 move=(0, -0.1, -0.08))),
        (27, stance())],
    "cast_self": [
        (0, stance()),
        (7, mix(torso(20, 0, 10), arm("Right", 74, -40, 110), arm("Left", 74, -40, 110), leg("Left", -34, 52, 10), leg("Right", -20, 46, 10),
                move=(0, 0, -0.14))),
        (IMPACT, mix(torso(-14, 0, -12), arm("Right", -28, -14, 34), arm("Left", -28, -14, 34), leg("Left", -6, 4, 12), leg("Right", 6, 2, 12),
                     move=(0, 0, 0.05))),
        (18, mix(torso(-11, 0, -10), arm("Right", -22, -14, 38), arm("Left", -22, -14, 38), leg("Left", -6, 6, 12), leg("Right", 6, 4, 12),
                 move=(0, 0, 0.0))),
        (28, stance())],
    "melee_light": [
        (0, stance()),
        (8, mix(torso(-12, -36, 6), arm("Right", 64, -150, 62), arm("Left", 60, -44, 60), leg("Left", -26, 18, 8), leg("Right", 18, 20, 10),
                move=(0, 0.08, 0.0))),
        (IMPACT, mix(torso(30, 36), arm("Right", 78, -58, 14, 20), arm("Left", 58, 24, 70), leg("Left", -44, 52, 8), leg("Right", 38, 8, 8),
                     move=(0, -0.2, -0.14))),
        (16, mix(torso(32, 40), arm("Right", 80, -48, 12, 22), arm("Left", 58, 26, 70), leg("Left", -44, 54, 8), leg("Right", 38, 8, 8),
                 move=(0, -0.2, -0.15))),
        (26, stance())],
    "melee_heavy": [
        (0, stance()),
        (4, mix(torso(24), arm("Right", 70, -20, 60), arm("Left", 70, -20, 60), leg("Left", -46, 78, 10), leg("Right", -40, 74, 10),
                move=(0, 0, -0.22))),
        (9, mix(torso(-20, 0, 8), arm("Right", 70, -172, 40), arm("Left", 70, -160, 50), leg("Left", -30, 60, 10), leg("Right", 4, 50, 10),
                move=(0, 0, 0.34))),
        (IMPACT, mix(torso(44), arm("Right", 80, -52, 8, 16), arm("Left", 72, -56, 24), leg("Left", -70, 92, 14), leg("Right", -10, 80, 12, foot=20),
                     move=(0, -0.14, -0.3))),
        (19, mix(torso(42), arm("Right", 80, -48, 10, 16), arm("Left", 72, -52, 28), leg("Left", -70, 92, 14), leg("Right", -10, 80, 12, foot=20),
                 move=(0, -0.14, -0.3))),
        (32, stance())],
    "shield_bash": [
        (0, stance()),
        (8, mix(torso(8, 36, 4), arm("Right", 62, 10, 70), arm("Left", 70, 14, 96), leg("Left", -10, 26, 8), leg("Right", 4, 30, 10),
                move=(0, 0.12, -0.08))),
        (IMPACT, mix(torso(24, -40), arm("Right", 60, 34, 60), arm("Left", 76, -84, 12), leg("Left", -48, 46, 8), leg("Right", 42, 6, 8),
                     move=(0, -0.28, -0.12))),
        (16, mix(torso(20, -36), arm("Right", 60, 30, 60), arm("Left", 76, -80, 16), leg("Left", -46, 46, 8), leg("Right", 40, 6, 8),
                 move=(0, -0.26, -0.12))),
        (26, stance())],
    "hit_light": [
        (0, stance()),
        (3, mix(torso(-26, -14, -16), arm("Right", 46, 10, 50), arm("Left", 42, 12, 46), leg("Left", -30, 20, 10), leg("Right", 14, 26, 12),
                move=(0, 0.14, -0.06))),
        (12, stance())],
    "death": [
        (0, stance()),
        (6, mix(torso(-24, 16, -18), arm("Right", 34, 10, 40), arm("Left", 30, 14, 36), leg("Left", -20, 40, 10), leg("Right", 4, 46, 12),
                move=(0, 0.1, -0.12))),
        (13, mix(torso(-10, 10, 10), arm("Right", 20, 20, 30), arm("Left", 16, 24, 26), leg("Left", -62, 70, 14), leg("Right", -50, 84, 14),
                 {"Hips": (-34, 0, 0)}, move=(0, 0.26, -0.42))),
        (20, mix(torso(-4, 6, -4), arm("Right", 18, 6, 20), arm("Left", 12, 10, 16), leg("Left", -8, 14, 14, foot=10), leg("Right", -20, 34, 18, foot=10),
                 {"Hips": (-88, 0, 0)}, move=(0, 0.3, -0.56))),
        (24, mix(torso(-4, 6, -8), arm("Right", 20, 4, 18), arm("Left", 14, 8, 14), leg("Left", -4, 8, 14, foot=10), leg("Right", -14, 26, 18, foot=10),
                 {"Hips": (-88, 0, 0)}, move=(0, 0.3, -0.57)))],
}


def animate(armature):
    bpy.context.scene.render.fps = FPS
    armature.animation_data_create()
    rest = {name: armature.data.bones[name].matrix_local.to_3x3() for name in BONES}
    for bone in armature.pose.bones:
        bone.rotation_mode = "QUATERNION"
    for clip, keys in CLIPS.items():
        action = bpy.data.actions.new(clip)
        action.use_fake_user = True
        armature.animation_data.action = action
        last = {}
        for frame, pose in keys:
            for bone in armature.pose.bones:
                if bone.name.startswith("socket"):
                    continue
                x, y, z = (math.radians(v) for v in pose.get(bone.name, (0, 0, 0)))
                turn = Matrix.Rotation(z, 3, "Z") @ Matrix.Rotation(x, 3, "X") @ Matrix.Rotation(y, 3, "Y")
                frame_of_bone = rest[bone.name]
                value = (frame_of_bone.inverted() @ turn @ frame_of_bone).to_quaternion()
                if bone.name in last:
                    value.make_compatible(last[bone.name])
                last[bone.name] = value.copy()
                bone.rotation_quaternion = value
                bone.keyframe_insert("rotation_quaternion", frame=frame)
                if bone.name == "Hips":
                    bone.location = frame_of_bone.inverted() @ Vector(pose["move"])
                    bone.keyframe_insert("location", frame=frame)
    armature.animation_data.action = bpy.data.actions["idle_ready"]


kit.start()
rig = skeleton()
for thing in (body(), outfit_pyra(), outfit_kael(), outfit_warden(), outfit_shade()):
    thing.parent = rig
    thing.modifiers.new("Skeleton", "ARMATURE").object = rig
accessories()
animate(rig)
kit.finish("art/characters/heroes.blend", "game/assets/characters/heroes.glb", export_animations=True,
           export_animation_mode="ACTIONS", export_force_sampling=True, export_skins=True, export_def_bones=False,
           export_optimize_animation_size=False)
print("clips:", ", ".join(CLIPS))
