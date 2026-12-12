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
for thing in heroes.clothes():
    thing.parent = rig
    thing.modifiers.new("Skeleton", "ARMATURE").object = rig
heroes.accessories()
animate(rig)
kit.finish("art/characters/heroes.blend", "game/assets/characters/heroes.glb", export_animations=True,
           export_animation_mode="ACTIONS", export_force_sampling=True, export_skins=True, export_def_bones=False,
           export_optimize_animation_size=False)
print("clips:", ", ".join(CLIPS))
