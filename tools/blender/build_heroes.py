"""Builds the shared skeleton, the heroes (heroes.py) and the animations.
Run: tools/blender/build.sh heroes

The hero stands in a T-pose, facing -Y, with the left hand towards +X.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
from mathutils import Matrix, Vector

import aela_ren
import heroes
import kit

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
# What the clips move. The bones added below swing by themselves in the game (HeroLife).
BODY = [name for name in BONES if not name.startswith("socket")]
BONES.update({
    "hair_up": ("Head", (0, 0.08, 1.72), (0, 0.2, 2.0)),
    "hair_1": ("Head", (0, 0.2, 1.44), (0, 0.25, 1.22)),
    "hair_2": ("hair_1", (0, 0.25, 1.22), (0, 0.38, 0.98)),
})
for side, way in (("l", 1), ("r", -1)):
    BONES["hair_" + side] = ("Head", (0.2 * way, -0.08, 1.54), (0.21 * way, -0.11, 1.3))
    for place, y in (("f", -1), ("b", 1)):
        name = "cloth_%s%s_" % (place, side)
        BONES[name + "1"] = ("Hips", (0.16 * way, 0.12 * y, 0.72), (0.2 * way, 0.18 * y, 0.48))
        BONES[name + "2"] = (name + "1", (0.2 * way, 0.18 * y, 0.48), (0.23 * way, 0.22 * y, 0.26))


def hang(name, parent, points):
    """A chain of bones: name1, name2…"""
    for i in range(len(points) - 1):
        BONES["%s%d" % (name, i + 1)] = (parent if i == 0 else "%s%d" % (name, i), points[i], points[i + 1])


for side, way in (("l", 1), ("r", -1)):
    hang("cape_" + side, "Chest", [(0.12 * way, 0.21, 1.12), (0.13 * way, 0.26, 0.85), (0.14 * way, 0.31, 0.6), (0.15 * way, 0.35, 0.36)])
hang("scarf_l", "Chest", [(0.06, 0.2, 1.28), (0.1, 0.4, 1.2), (0.14, 0.58, 1.07), (0.18, 0.79, 0.86)])
hang("scarf_r", "Chest", [(-0.04, 0.2, 1.28), (-0.07, 0.4, 1.17), (-0.1, 0.58, 0.97), (-0.13, 0.79, 0.72)])
hang("beard_", "Head", [(0, -0.21, 1.36), (0, -0.25, 1.2), (0, -0.28, 1.04)])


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


# --- animations ---------------------------------------------------------------
# Angles in degrees around the axes of the T-pose: x = towards the front or the back, y = sideways, z = turn.
FPS = 30
IMPACT = 12  # Every attack hits at this frame: 0.4 s, see HeroModel.IMPACT


ULTIMATE = 27  # The same for the ultimates: 0.9 s, see HeroModel.ULTIMATE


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


# Turns the wrist outwards: what the hero holds leaves the face free.
HOLD = 34


def stance(breath=0.0):
    return mix(torso(6 + breath * 3, 8), arm("Right", 66 - breath * 3, -12, 78, HOLD), arm("Left", 62 - breath * 3, -18, 74, HOLD),
               leg("Left", -16, 22, 8), leg("Right", 8, 14, 8), move=(0, 0, -0.03 - breath * 0.012))


def stance_kael(breath=0.0):
    """Upright behind the shield, the hammer away from it."""
    return mix(torso(2 + breath * 2, 14), arm("Right", 58 - breath * 3, 4, 88, -46), arm("Left", 66 - breath * 2, 2, 78, 4),
               leg("Left", -18, 20, 12), leg("Right", 10, 14, 12), move=(0, 0, -0.03 - breath * 0.01))


def stance_warden(breath=0.0):
    """Bent under the fur, leaning on the staff."""
    return mix(torso(13 + breath * 4, 4, -4), arm("Right", 54 - breath * 2, -14, 82, -36), arm("Left", 54 - breath * 5, 2, 46),
               leg("Left", -10, 16, 13), leg("Right", 6, 12, 13), move=(0, 0, -0.03 - breath * 0.018))


def stance_shade(breath=0.0):
    """Low on the knees, ready to jump."""
    return mix(torso(25 + breath * 4, 20, -6), arm("Right", 56 - breath * 5, 8, 72, -18), arm("Left", 48 - breath * 4, -30, 66, 2),
               leg("Left", -46, 58, 10), leg("Right", 16, 40, 12), move=(0, 0.02, -0.14 - breath * 0.02))


def stance_morgrave(breath=0.0):
    """The sword on his shoulder, the other hand free."""
    return mix(torso(3 + breath * 2, -8, 2), arm("Right", 62 - breath * 2, 10, 128, -40), arm("Left", 62 - breath * 3, 6, 34, 10),
               leg("Left", -16, 18, 13), leg("Right", 12, 14, 13), move=(0, 0, -0.03 - breath * 0.012))


def stance_aela(breath=0.0):
    """Half turned, the bow ahead of her, the other hand ready to reach for the quiver."""
    return mix(torso(2 + breath * 3, -16, 0), arm("Left", 58 - breath * 3, -22, 58, -36), arm("Right", 62 - breath * 4, 16, 58, 0),
               leg("Left", -18, 18, 9), leg("Right", 12, 14, 11), move=(0, 0, -0.03 - breath * 0.012)) | {"Head": (0, 0, 12)}


def stance_ren(breath=0.0):
    """One foot far ahead, the blade low behind him, the free hand near the sheath."""
    return mix(torso(9 + breath * 3, 18, -2), arm("Right", 56 - breath * 3, 20, 44, -58), arm("Left", 58 - breath * 3, -6, 78, 0),
               leg("Left", -34, 40, 9), leg("Right", 20, 24, 13), move=(0, 0, -0.08 - breath * 0.014))


def draw_bow(pull, up=0.0, low=0.0, lean=0.0, drop=0.0):
    """Side on, the left arm towards the enemy. pull: 0 = hand on the string, 1 = at the cheek. up: aims higher."""
    return mix({"Hips": (0, 0, -38), "Spine": (0, lean - up * 0.25, -18), "Chest": (0, lean - up * 0.25, -24), "Head": (0, 0, 74)},
               {"LeftUpperArm": (-90, 0, 0), "LeftLowerArm": (0, 0, -up * 0.5), "LeftHand": (0, 0, 0)},
               {"RightUpperArm": (-10, -4 - 14 * pull, 150 * (1 - pull)), "RightLowerArm": (0, 0, 22 + 122 * pull), "RightHand": (0, 0, 0)},
               {"LeftUpperLeg": (-10 - low, -20 - low * 0.4, 0), "LeftLowerLeg": (12 + low * 1.6, 0, 0), "LeftFoot": (-2 - low * 0.6, 0, 0)},
               {"RightUpperLeg": (4 - low * 0.4, 18 + low * 0.5, 0), "RightLowerLeg": (8 + low * 1.7, 0, 0), "RightFoot": (-10 - low, 0, 0)},
               move=(0, 0.02, -0.05 - drop))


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
    "idle_kael": [(0, stance_kael()), (36, stance_kael(1.0)), (72, stance_kael())],
    "idle_warden": [(0, stance_warden()), (45, stance_warden(1.0)), (90, stance_warden())],
    "idle_shade": [(0, stance_shade()), (22, stance_shade(1.0)), (44, stance_shade())],
    "idle_aela": [(0, stance_aela()), (34, stance_aela(1.0)), (68, stance_aela())],
    "idle_ren": [(0, stance_ren()), (38, stance_ren(1.0)), (76, stance_ren())],
    "idle_morgrave": [(0, stance_morgrave()), (40, stance_morgrave(1.0)), (80, stance_morgrave())],
    # Pyra waits: a flame grows in her free hand, she looks at it and blows it away.
    "fidget_pyra_1": [
        (0, stance()),
        (14, mix(torso(2, -6, 4), arm("Right", 70, 0, 72), arm("Left", 52, -14, 78, -60), leg("Left", -14, 20, 8), leg("Right", 8, 14, 8), move=(0, 0, -0.035))),
        (44, mix(torso(0, -12, 6), arm("Right", 70, 0, 72), arm("Left", 34, -22, 66, -74), leg("Left", -14, 20, 8), leg("Right", 8, 14, 8), move=(0, 0, -0.03))),
        (56, mix(torso(-7, -14, 0), arm("Right", 68, 2, 72), arm("Left", 30, -22, 72, -74), leg("Left", -14, 20, 8), leg("Right", 8, 14, 8), move=(0, 0.02, -0.015))),
        (64, mix(torso(12, -18, 6), arm("Right", 72, -2, 72), arm("Left", 24, -18, 30, -50), leg("Left", -18, 24, 8), leg("Right", 10, 16, 8), move=(0, -0.03, -0.05))),
        (86, stance())],
    # Aëla: draws her bow without an arrow, listens to the string, lowers it.
    "fidget_aela_1": [
        (0, stance_aela()), (12, draw_bow(0.0)), (26, draw_bow(0.8, 6)), (44, draw_bow(0.85, 8)), (48, draw_bow(0.45, 6)), (56, draw_bow(0.3, 2)), (72, stance_aela())],
    # Ren: takes the edge of his hat between two fingers and lowers his head.
    "fidget_ren_1": [
        (0, stance_ren()),
        (14, mix(torso(2, 6, 6), arm("Right", 62, 18, 40, -58), arm("Left", 20, -62, 118, 0), leg("Left", -20, 22, 9), leg("Right", 12, 16, 11), move=(0, 0, -0.04))),
        (24, mix(torso(6, 4, 18), arm("Right", 62, 18, 40, -58), arm("Left", 24, -62, 116, 0), leg("Left", -20, 22, 9), leg("Right", 12, 16, 11), move=(0, 0, -0.045))),
        (46, mix(torso(6, 4, 20), arm("Right", 62, 18, 40, -58), arm("Left", 24, -62, 116, 0), leg("Left", -20, 22, 9), leg("Right", 12, 16, 11), move=(0, 0, -0.045))),
        (64, stance_ren())],
    # Kael: strikes his shield twice with his hammer.
    "fidget_kael_1": [
        (0, stance_kael()),
        (12, mix(torso(-4, -6, 2), arm("Right", 30, 14, 74, -20), arm("Left", 64, -14, 84, 4), leg("Left", -18, 20, 12), leg("Right", 10, 14, 12), move=(0, 0, -0.02))),
        (18, mix(torso(6, 26, 0), arm("Right", 56, -44, 92, -10), arm("Left", 60, -18, 88, 4), leg("Left", -20, 26, 12), leg("Right", 10, 18, 12), move=(0, 0, -0.05))),
        (26, mix(torso(-2, 4, 2), arm("Right", 34, 4, 78, -20), arm("Left", 64, -14, 84, 4), leg("Left", -18, 20, 12), leg("Right", 10, 14, 12), move=(0, 0, -0.02))),
        (32, mix(torso(7, 28, 0), arm("Right", 56, -44, 92, -10), arm("Left", 60, -20, 88, 4), leg("Left", -20, 28, 12), leg("Right", 10, 20, 12), move=(0, 0, -0.06))),
        (40, mix(torso(6, 26, -4), arm("Right", 56, -42, 90, -10), arm("Left", 60, -18, 88, 4), leg("Left", -20, 26, 12), leg("Right", 10, 18, 12), move=(0, 0, -0.05))),
        (56, stance_kael())],
    # He puts the hammer on his shoulder and looks around.
    "fidget_kael_2": [
        (0, stance_kael()),
        (16, mix(torso(-4, 4, 0), arm("Right", 64, 12, 134, -44), arm("Left", 70, 6, 60, 4), leg("Left", -12, 12, 12), leg("Right", 8, 10, 12), move=(0, 0, -0.01)) | {"Head": (2, 0, 26)}),
        (36, mix(torso(-5, 2, 0), arm("Right", 64, 12, 134, -44), arm("Left", 71, 6, 58, 4), leg("Left", -12, 12, 12), leg("Right", 8, 10, 12), move=(0, 0, -0.005)) | {"Head": (2, 0, 28)}),
        (50, mix(torso(-4, 6, 0), arm("Right", 64, 12, 134, -44), arm("Left", 70, 6, 60, 4), leg("Left", -12, 12, 12), leg("Right", 8, 10, 12), move=(0, 0, -0.01)) | {"Head": (2, 0, -30)}),
        (68, mix(torso(-4, 6, 0), arm("Right", 65, 12, 132, -44), arm("Left", 70, 6, 60, 4), leg("Left", -12, 12, 12), leg("Right", 8, 10, 12), move=(0, 0, -0.01)) | {"Head": (2, 0, -28)}),
        (84, stance_kael())],
    # Warden: snow turns in his open hand, then he lets it go.
    "fidget_warden_1": [
        (0, stance_warden()),
        (16, mix(torso(10, -6, 4), arm("Right", 54, -14, 82, -36), arm("Left", 40, -24, 66, -74), leg("Left", -10, 16, 13), leg("Right", 6, 12, 13), move=(0, 0, -0.035))),
        (52, mix(torso(8, -10, 8), arm("Right", 54, -14, 82, -36), arm("Left", 34, -26, 70, -78), leg("Left", -10, 16, 13), leg("Right", 6, 12, 13), move=(0, 0, -0.025))),
        (62, mix(torso(14, -14, 4), arm("Right", 56, -14, 82, -36), arm("Left", 16, -20, 30, -40), leg("Left", -12, 18, 13), leg("Right", 6, 14, 13), move=(0, 0, -0.04))),
        (86, stance_warden())],
    # He strokes his beard.
    "fidget_warden_2": [
        (0, stance_warden()),
        (14, mix(torso(8, 2, -6), arm("Right", 54, -14, 82, -36), arm("Left", 66, -62, 92, -30) | {"LeftUpperArm": (-62, 66, -40)}, leg("Left", -10, 16, 13), leg("Right", 6, 12, 13), move=(0, 0, -0.03))),
        (26, mix(torso(10, 2, 2), arm("Right", 54, -14, 82, -36), arm("Left", 76, -58, 84, -30) | {"LeftUpperArm": (-46, 80, -42)}, leg("Left", -10, 16, 13), leg("Right", 6, 12, 13), move=(0, 0, -0.035))),
        (38, mix(torso(8, 2, -6), arm("Right", 54, -14, 82, -36), arm("Left", 66, -62, 92, -30) | {"LeftUpperArm": (-62, 66, -40)}, leg("Left", -10, 16, 13), leg("Right", 6, 12, 13), move=(0, 0, -0.03))),
        (50, mix(torso(10, 2, 4), arm("Right", 54, -14, 82, -36), arm("Left", 76, -58, 84, -30) | {"LeftUpperArm": (-46, 80, -42)}, leg("Left", -10, 16, 13), leg("Right", 6, 12, 13), move=(0, 0, -0.035))),
        (68, stance_warden())],
    # Shade: turns a dagger around the fingers.
    "fidget_shade_1": [
        (0, stance_shade()),
        *[(6 + i * 3, mix(torso(20, 14, -4), arm("Right", 46, -16, 84, -18 - i * 90), arm("Left", 48, -30, 66, 2), leg("Left", -46, 58, 10), leg("Right", 16, 40, 12), move=(0, 0.02, -0.13 - i % 2 * 0.008))) for i in range(9)],
        (44, stance_shade())],
    # Looks behind on both sides, lower on the knees.
    "fidget_shade_2": [
        (0, stance_shade()),
        (10, mix(torso(30, 4, -10), arm("Right", 50, 14, 78, -18), arm("Left", 44, -22, 74, 2), leg("Left", -54, 72, 12), leg("Right", 14, 52, 14), move=(0, 0.02, -0.2)) | {"Head": (-12, 0, 52)}),
        (28, mix(torso(30, 6, -10), arm("Right", 50, 14, 78, -18), arm("Left", 44, -22, 74, 2), leg("Left", -54, 72, 12), leg("Right", 14, 52, 14), move=(0, 0.02, -0.205)) | {"Head": (-12, 0, 54)}),
        (36, mix(torso(30, 30, -10), arm("Right", 50, 14, 78, -18), arm("Left", 44, -22, 74, 2), leg("Left", -54, 72, 12), leg("Right", 14, 52, 14), move=(0, 0.02, -0.2)) | {"Head": (-12, 0, -56)}),
        (54, mix(torso(30, 30, -10), arm("Right", 50, 14, 78, -18), arm("Left", 44, -22, 74, 2), leg("Left", -54, 72, 12), leg("Right", 14, 52, 14), move=(0, 0.02, -0.205)) | {"Head": (-12, 0, -54)}),
        (66, stance_shade())],
    # She spins her staff, then plants her feet again.
    "fidget_pyra_2": [
        (0, stance()),
        (8, mix(torso(2, 16), arm("Right", 34, -34, 34, HOLD), arm("Left", 58, 10, 60, HOLD), leg("Left", -18, 20, 10), leg("Right", 10, 12, 10), move=(0, 0, -0.03))),
        *[(8 + i * 4, mix(torso(2, 16), arm("Right", 34 - i % 2 * 3, -34, 34, HOLD + i * 90), arm("Left", 58, 10, 60, HOLD), leg("Left", -18, 20, 10), leg("Right", 10, 12, 10),
                          move=(0, 0, -0.03 + i % 2 * 0.012))) for i in range(1, 9)],
        (48, mix(torso(8, 6), arm("Right", 70, -14, 80, HOLD), arm("Left", 64, -16, 74, HOLD), leg("Left", -20, 30, 9), leg("Right", 8, 22, 9), move=(0, 0, -0.07))),
        (60, stance())],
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
    # Rises while the fire gathers, then throws it forward with both arms.
    "ult_pyra": [
        (0, stance()),
        (8, mix(torso(26, 0, 8), arm("Right", 72, -30, 100), arm("Left", 72, -30, 100), leg("Left", -44, 74, 12), leg("Right", -32, 70, 12),
                move=(0, 0.05, -0.24))),
        (16, mix(torso(-20, -10, -14), arm("Right", -50, -10, 20), arm("Left", -46, -10, 24), leg("Left", -8, 14, 8), leg("Right", 14, 20, 8, foot=24),
                 move=(0, 0.04, 0.42))),
        (23, mix(torso(-24, -24, -10), arm("Right", -42, 30, 46), arm("Left", -40, 26, 40), leg("Left", -22, 28, 8), leg("Right", 20, 26, 8, foot=24),
                 move=(0, 0.1, 0.46))),
        (ULTIMATE, mix(torso(32, 22), arm("Right", 78, -84, 4, 30), arm("Left", 74, -84, 6), leg("Left", -52, 56, 10), leg("Right", 40, 8, 10),
                       move=(0, -0.2, -0.16))),
        (42, mix(torso(28, 18), arm("Right", 78, -80, 8, 28), arm("Left", 74, -78, 10), leg("Left", -50, 54, 10), leg("Right", 38, 8, 10),
                 move=(0, -0.18, -0.15))),
        (54, stance())],
    # Reaches for an arrow, draws, lets go.
    "bow_shot": [
        (0, stance_aela()), (4, draw_bow(0.0)), (9, draw_bow(1.0)), (11, draw_bow(1.05)), (IMPACT, draw_bow(1.25, -2, lean=-3)), (17, draw_bow(1.2, -2, lean=-2)), (28, stance_aela())],
    # The same towards the sky.
    "bow_sky": [
        (0, stance_aela()), (4, draw_bow(0.0, 20)), (9, draw_bow(1.0, 62, 6)), (11, draw_bow(1.05, 64, 6)), (IMPACT, draw_bow(1.25, 60, 4)), (18, draw_bow(1.2, 56, 4)), (30, stance_aela())],
    # Goes down on one knee, holds the arrow until the whole bow trembles, lets go.
    "ult_aela": [
        (0, stance_aela()), (7, draw_bow(0.0, 26, 4)), (15, draw_bow(0.95, 10, 34, drop=0.16)), (19, draw_bow(1.02, 2, 38, drop=0.19)), (22, draw_bow(1.0, 1, 38, drop=0.186)),
        (25, draw_bow(1.06, 0, 38, drop=0.19)), (ULTIMATE, draw_bow(1.4, -3, 32, lean=-7, drop=0.15)), (40, draw_bow(1.35, -3, 33, lean=-6, drop=0.155)), (54, stance_aela())],
    # The blade leaves the hip and opens the air from left to right.
    "iai": [
        (0, stance_ren()),
        (7, mix(torso(30, 46, -6), arm("Right", 42, -5, 106, 60), arm("Left", 58, 14, 70, 0), leg("Left", -52, 66, 10), leg("Right", 14, 50, 13), move=(0, 0.08, -0.2))),
        (10, mix(torso(32, 48, -6), arm("Right", 40, -5, 110, 60), arm("Left", 58, 16, 72, 0), leg("Left", -54, 70, 10), leg("Right", 14, 52, 13), move=(0, 0.1, -0.22))),
        (IMPACT, mix(torso(20, -28, 0), arm("Right", 12, -26, 6, 0), arm("Left", 56, 34, 40, 0), leg("Left", -56, 58, 10), leg("Right", 42, 12, 10), move=(0, -0.22, -0.19))),
        (18, mix(torso(16, -40, 0), arm("Right", 14, 6, 8, 0), arm("Left", 56, 36, 40, 0), leg("Left", -54, 58, 10), leg("Right", 42, 12, 10), move=(0, -0.22, -0.18))),
        (30, stance_ren())],
    # Two full turns, low, the blade held straight out.
    "cyclone": [
        (0, stance_ren()),
        (4, mix(torso(22, 34, 0), arm("Right", 40, -5, 90, 40), arm("Left", 58, 14, 70, 0), leg("Left", -40, 56, 14), leg("Right", 20, 48, 14), {"Hips": (0, 0, 40)}, move=(0, 0, -0.18))),
        (8, mix(torso(18, -14, 0), arm("Right", 10, -14, 4, 0), arm("Left", 30, 40, 20, 0), leg("Left", -34, 58, 18), leg("Right", 26, 48, 18), {"Hips": (0, 0, -80)}, move=(0, 0, -0.2))),
        (IMPACT, mix(torso(16, -18, 0), arm("Right", 8, -10, 2, 0), arm("Left", 26, 40, 16, 0), leg("Left", -30, 56, 20), leg("Right", 30, 46, 20), {"Hips": (0, 0, -220)}, move=(0, 0, -0.2))),
        (16, mix(torso(16, -18, 0), arm("Right", 8, -10, 2, 0), arm("Left", 26, 40, 16, 0), leg("Left", -34, 56, 20), leg("Right", 26, 46, 20), {"Hips": (0, 0, -370)}, move=(0, 0, -0.18))),
        (20, mix(torso(16, -20, 0), arm("Right", 10, -6, 4, 0), arm("Left", 30, 40, 20, 0), leg("Left", -40, 54, 18), leg("Right", 28, 40, 18), {"Hips": (0, 0, -510)}, move=(0, 0, -0.17))),
        (25, mix(torso(14, -26, 0), arm("Right", 16, 4, 10, 0), arm("Left", 50, 30, 40, 0), leg("Left", -46, 54, 12), leg("Right", 34, 24, 12), {"Hips": (0, 0, -650)}, move=(0, -0.1, -0.17))),
        (36, mix(stance_ren(), {"Hips": (0, 0, -720)}))],
    # Three cuts: down, back up, across.
    "flurry": [
        (0, stance_ren()),
        (8, mix(torso(-10, -30, 6), arm("Right", 60, -156, 50, 0), arm("Left", 58, -30, 60, 0), leg("Left", -26, 22, 8), leg("Right", 18, 20, 10), move=(0, 0.06, -0.02))),
        (IMPACT, mix(torso(28, 34), arm("Right", 80, -50, 10, 16), arm("Left", 58, 24, 66, 0), leg("Left", -44, 52, 8), leg("Right", 36, 10, 8), move=(0, -0.18, -0.14))),
        (17, mix(torso(4, -34, 0), arm("Right", 10, -60, 10, 0), arm("Left", 56, 30, 60, 0), leg("Left", -36, 40, 9), leg("Right", 30, 16, 9), move=(0, -0.18, -0.08))),
        (22, mix(torso(24, 44, 0), arm("Right", 40, -96, 30, 10), arm("Left", 56, 30, 66, 0), leg("Left", -48, 56, 9), leg("Right", 38, 10, 9), move=(0, -0.22, -0.16))),
        (26, mix(torso(22, 40, 0), arm("Right", 44, -90, 34, 10), arm("Left", 56, 30, 66, 0), leg("Left", -48, 56, 9), leg("Right", 38, 10, 9), move=(0, -0.22, -0.16))),
        (38, stance_ren())],
    # Kneels over the sheath, does not move, then a single cut that ends far behind.
    "ult_ren": [
        (0, stance_ren()),
        (9, mix(torso(38, 50, -4), arm("Right", 42, -15, 106, 60), arm("Left", 58, 14, 72, 0), leg("Left", -66, 92, 12), leg("Right", 0, 84, 14, foot=20), move=(0, 0.1, -0.34))),
        (23, mix(torso(42, 54, -6), arm("Right", 40, -15, 110, 60), arm("Left", 58, 16, 74, 0), leg("Left", -68, 98, 12), leg("Right", -2, 90, 14, foot=20), move=(0, 0.13, -0.37))),
        (ULTIMATE, mix(torso(26, -34, 0), arm("Right", 6, -20, 2, 0), arm("Left", 50, 46, 30, 0), leg("Left", -66, 64, 10), leg("Right", 50, 8, 10), move=(0, -0.36, -0.22))),
        (42, mix(torso(22, -46, 4), arm("Right", 8, 14, 4, 0), arm("Left", 50, 48, 30, 0), leg("Left", -64, 64, 10), leg("Right", 50, 8, 10), move=(0, -0.36, -0.21))),
        (56, stance_ren())],
    # Leaps, the spear far behind her, and throws it with her whole body.
    "ult_nyra": [
        (0, stance()),
        (8, mix(torso(24, -20, 6), arm("Right", 60, 20, 60, 10), arm("Left", 60, -50, 40), leg("Left", -50, 80, 12), leg("Right", -34, 74, 12),
                move=(0, 0.08, -0.26))),
        (16, mix(torso(-20, -40, 0), arm("Right", 10, 40, 70, 20), arm("Left", 24, -70, 10), leg("Left", -50, 60, 8), leg("Right", 26, 40, 8, foot=24),
                 move=(0, 0.06, 0.55))),
        (22, mix(torso(-28, -50, 4), arm("Right", -6, 50, 84, 20), arm("Left", 20, -80, 6), leg("Left", -58, 50, 8), leg("Right", 34, 50, 8, foot=24),
                 move=(0, 0.02, 0.66))),
        (ULTIMATE, mix(torso(36, 46), arm("Right", 62, -86, 4, 34), arm("Left", 50, 46, 30), leg("Left", -60, 62, 10), leg("Right", 44, 12, 10),
                       move=(0, -0.22, -0.18))),
        (42, mix(torso(30, 40), arm("Right", 66, -80, 8, 30), arm("Left", 52, 42, 34), leg("Left", -58, 60, 10), leg("Right", 42, 12, 10),
                 move=(0, -0.2, -0.17))),
        (54, stance())],
    # From the shoulder to the ground: the sword is heavy, the whole body follows it.
    "cleave": [
        (0, stance_morgrave()),
        (7, mix(torso(-18, -30, 4), arm("Right", 30, -150, 60), arm("Left", 34, -130, 70), leg("Left", -26, 24, 12), leg("Right", 20, 22, 12), move=(0, 0.1, 0.02))),
        (IMPACT, mix(torso(40, 24), arm("Right", 76, -62, 4, 16), arm("Left", 74, -60, 20), leg("Left", -54, 64, 12), leg("Right", 40, 14, 12), move=(0, -0.24, -0.2))),
        (18, mix(torso(42, 26), arm("Right", 78, -54, 4, 16), arm("Left", 74, -54, 22), leg("Left", -54, 66, 12), leg("Right", 40, 14, 12), move=(0, -0.24, -0.21))),
        (30, stance_morgrave())],
    # One full turn, arms out.
    "waltz": [
        (0, stance_morgrave()),
        (5, mix(torso(10, -20), arm("Right", 40, 50, 30), arm("Left", 50, -60, 50), leg("Left", -24, 40, 14), leg("Right", 10, 36, 14), {"Hips": (0, 0, -40)}, move=(0, 0, -0.12))),
        (8, mix(torso(14, 10), arm("Right", 24, -10, 4, 10), arm("Left", 34, -30, 30), leg("Left", -20, 42, 16), leg("Right", 14, 40, 16), {"Hips": (0, 0, 70)}, move=(0, 0, -0.14))),
        (IMPACT, mix(torso(16, 16), arm("Right", 16, -20, 2, 10), arm("Left", 30, 10, 24), leg("Left", -20, 44, 18), leg("Right", 16, 42, 18), {"Hips": (0, 0, 190)}, move=(0, 0, -0.15))),
        (16, mix(torso(12, 10), arm("Right", 24, -10, 8, 10), arm("Left", 36, 0, 30), leg("Left", -20, 38, 16), leg("Right", 14, 36, 16), {"Hips": (0, 0, 300)}, move=(0, 0, -0.1))),
        (21, mix(torso(6, -4), arm("Right", 50, 10, 60, -10), arm("Left", 56, 0, 34), leg("Left", -16, 20, 12), leg("Right", 12, 16, 12), {"Hips": (0, 0, 360)}, move=(0, 0, -0.05))),
        (30, mix(stance_morgrave(), {"Hips": (0, 0, 360)}, move=(0, 0, -0.03)))],
    # He rolls the shoulder that carries the sword and looks at the blade.
    "fidget_morgrave_1": [
        (0, stance_morgrave()),
        (14, mix(torso(-4, 10, -4), arm("Right", 50, -6, 112, -30), arm("Left", 64, 10, 24, 10), leg("Left", -16, 20, 12), leg("Right", 12, 16, 12), move=(0, 0, -0.02)) | {"Head": (4, 0, -30)}),
        (34, mix(torso(-4, 12, -4), arm("Right", 48, -10, 108, -28), arm("Left", 64, 10, 24, 10), leg("Left", -16, 20, 12), leg("Right", 12, 16, 12), move=(0, 0, -0.02)) | {"Head": (6, 0, -34)}),
        (46, mix(torso(8, -10, 0), arm("Right", 64, 12, 134, -44), arm("Left", 60, 4, 36, 10), leg("Left", -16, 20, 12), leg("Right", 12, 16, 12), move=(0, 0, -0.05))),
        (60, stance_morgrave())],
    # Crouches, leaps with the sword above his head, crashes down on one knee.
    "ult_morgrave": [
        (0, stance_morgrave()),
        (8, mix(torso(36, 20, 6), arm("Right", 66, 40, 60), arm("Left", 64, -30, 60), leg("Left", -58, 92, 12), leg("Right", -46, 88, 12), move=(0, 0.06, -0.32))),
        (15, mix(torso(-24, 0, -10), arm("Right", 64, -170, 20), arm("Left", 62, -164, 34), leg("Left", -20, 40, 10), leg("Right", 16, 44, 10, foot=24), move=(0, 0, 0.75))),
        (22, mix(torso(-36, 0, -4), arm("Right", 64, -194, 36), arm("Left", 62, -186, 48), leg("Left", -50, 84, 12), leg("Right", -16, 90, 12, foot=24), move=(0, -0.05, 1.05))),
        (ULTIMATE, mix(torso(54, 0, -8), arm("Right", 80, -60, 4, 14), arm("Left", 76, -60, 14), leg("Left", -86, 106, 16), leg("Right", -6, 94, 14, foot=24), move=(0, -0.16, -0.4))),
        (44, mix(torso(50, 0, -4), arm("Right", 80, -56, 6, 14), arm("Left", 76, -56, 18), leg("Left", -86, 106, 16), leg("Right", -6, 94, 14, foot=24), move=(0, -0.16, -0.39))),
        (58, stance_morgrave())],
    # Takes the hammer high, jumps, comes down on one knee.
    "ult_kael": [
        (0, stance()),
        (8, mix(torso(34, 30, 8), arm("Right", 66, 46, 50), arm("Left", 66, -40, 60), leg("Left", -56, 88, 12), leg("Right", -46, 86, 12),
                move=(0, 0.06, -0.3))),
        (15, mix(torso(-22, 10, -10), arm("Right", 66, -176, 24), arm("Left", 64, -166, 44), leg("Left", -16, 30, 10), leg("Right", 12, 34, 10, foot=24),
                 move=(0, 0.0, 0.7))),
        (22, mix(torso(-34, 6, -4), arm("Right", 66, -196, 40), arm("Left", 64, -184, 56), leg("Left", -44, 76, 12), leg("Right", -10, 84, 12, foot=24),
                 move=(0, -0.05, 1.0))),
        (ULTIMATE, mix(torso(52, -6, -8), arm("Right", 82, -56, 4, 18), arm("Left", 76, -56, 16), leg("Left", -84, 104, 16), leg("Right", -6, 92, 14, foot=24),
                       move=(0, -0.16, -0.38))),
        (43, mix(torso(48, -4, -4), arm("Right", 82, -52, 6, 18), arm("Left", 76, -52, 20), leg("Left", -84, 104, 16), leg("Right", -6, 92, 14, foot=24),
                 move=(0, -0.16, -0.37))),
        (56, stance())],
    # Draws the storm to him, then opens both arms to the sky.
    "ult_warden": [
        (0, stance()),
        (10, mix(torso(34, 0, 14), arm("Right", 70, -62, 120), arm("Left", 70, -62, 120), leg("Left", -36, 60, 12), leg("Right", -30, 60, 12),
                 move=(0, 0, -0.2))),
        (20, mix(torso(30, 0, 18), arm("Right", 64, -72, 126), arm("Left", 64, -72, 126), leg("Left", -38, 64, 12), leg("Right", -32, 64, 12),
                 move=(0, 0, -0.22))),
        (ULTIMATE, mix(torso(-26, 0, -22), arm("Right", -38, 8, 12), arm("Left", -38, 8, 12), leg("Left", -12, 6, 16), leg("Right", 12, 4, 16),
                       move=(0, 0, 0.1))),
        (44, mix(torso(-22, 0, -20), arm("Right", -32, 8, 16), arm("Left", -32, 8, 16), leg("Left", -12, 8, 16), leg("Right", 12, 6, 16),
                 move=(0, 0, 0.0))),
        (56, stance())],
    # Crouches out of sight, spins, and cuts with both blades.
    "ult_shade": [
        (0, stance()),
        (9, mix(torso(46, 34, -14), arm("Right", 58, 60, 40), arm("Left", 52, 50, 50), leg("Left", -70, 100, 14), leg("Right", -8, 96, 16, foot=20),
                move=(0, 0.14, -0.4))),
        (19, mix(torso(48, 40, -16), arm("Right", 56, 70, 34), arm("Left", 50, 58, 44), leg("Left", -72, 104, 14), leg("Right", -10, 100, 16, foot=20),
                 move=(0, 0.18, -0.43))),
        (24, mix(torso(-6, -46, 6), arm("Right", 10, -30, 40), arm("Left", 8, -30, 40), leg("Left", -50, 60, 10), leg("Right", 30, 60, 10, foot=24),
                 move=(0, -0.2, 0.36))),
        (ULTIMATE, mix(torso(38, 46), arm("Right", 74, -74, 6, 20), arm("Left", 24, 50, 20), leg("Left", -58, 62, 10), leg("Right", 46, 10, 10),
                       move=(0, -0.34, -0.18))),
        (33, mix(torso(34, -46), arm("Right", 24, 50, 20), arm("Left", 74, -74, 6), leg("Left", -58, 62, 10), leg("Right", 46, 10, 10),
                 move=(0, -0.36, -0.18))),
        (43, mix(torso(30, -40), arm("Right", 30, 46, 24), arm("Left", 74, -66, 10), leg("Left", -56, 62, 10), leg("Right", 44, 10, 10),
                 move=(0, -0.32, -0.17))),
        (54, stance())],
    # The weapon goes up to the sky and stays there.
    "victory": [
        (0, stance()),
        (8, mix(torso(16, -14, 6), arm("Right", 70, 10, 60), arm("Left", 62, -10, 40), leg("Left", -30, 40, 10), leg("Right", -14, 38, 10),
                move=(0, 0, -0.1))),
        (17, mix(torso(-15, 12, -16), arm("Right", 62, -178, 8), arm("Left", 48, 18, 96), leg("Left", -10, 4, 13), leg("Right", 10, 2, 13),
                 move=(0, 0, 0.05))),
        *[(frame, mix(torso(-11 - breath, 10, -12), arm("Right", 62, -172 + breath, 12), arm("Left", 50, 18, 94), leg("Left", -9, 4, 13),
                       leg("Right", 9, 3, 13), move=(0, 0, 0.0)))
           for frame, breath in ((24, 0), (48, 4), (72, 0), (96, 4), (120, 0))],
        (134, stance())],
    # Opens both blades and bows the head: no noise.
    "victory_shade": [
        (0, stance_shade()),
        (9, mix(torso(34, 0, 10), arm("Right", 60, -50, 110), arm("Left", 60, -50, 110), leg("Left", -40, 66, 12), leg("Right", -10, 60, 14),
                move=(0, 0, -0.22))),
        *[(frame, mix(torso(12 + breath, 14, 16), arm("Right", 22, 24, 16), arm("Left", 22, 24, 16), leg("Left", -30, 34, 12),
                       leg("Right", 16, 22, 14), move=(0, 0, -0.08)))
           for frame, breath in ((20, 0), (44, 4), (68, 0), (92, 4), (116, 0))],
        (130, stance_shade())],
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
                if bone.name not in BODY:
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
for thing in heroes.clothes() + aela_ren.clothes():
    thing.parent = rig
    thing.modifiers.new("Skeleton", "ARMATURE").object = rig
heroes.accessories()
aela_ren.accessories()
animate(rig)
kit.finish("art/characters/heroes.blend", "game/assets/characters/heroes.glb", export_animations=True,
           export_animation_mode="ACTIONS", export_force_sampling=True, export_skins=True, export_def_bones=False,
           export_optimize_animation_size=False)
print("clips:", ", ".join(CLIPS))
