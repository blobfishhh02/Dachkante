"""Rechter Arm mit Greifhaken-Werfer fuer die Ego-Ansicht -> models/hand.glb.

Modelliert in Kamerakoordinaten: Kamera im Ursprung, Blick nach +Y, Z nach oben.
"""
import importlib
import os
import sys

import bpy
from mathutils import Vector

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(sys._getframe().f_code.co_filename)))
sys.path.insert(0, os.path.join(ROOT, "blender"))
import lib
importlib.reload(lib)
from lib import Builder

lib.reset_scene()
b = Builder("Arm")

elbow = Vector((0.42, 0.22, -0.46))
wrist = Vector((0.27, 0.58, -0.27))
d = (wrist - elbow).normalized()
rot = d.to_track_quat("Y", "Z").to_matrix()


def at(t, x=0.0, z=0.0):
    """Punkt entlang des Unterarms (t = 0 Ellbogen, 1 Handgelenk)."""
    return elbow.lerp(wrist, t) + rot @ Vector((x, 0, z))


def part(t, size, material, x=0.0, z=0.0):
    b.box(at(t, x, z), size, material, rot)


length = (wrist - elbow).length
part(0.45, (0.115, length * 0.9, 0.11), "paint_red")          # Aermel
part(0.87, (0.13, 0.05, 0.125), "paint_white")                # Buendchen
part(1.1, (0.105, 0.11, 0.06), "trim_dark")                   # Handschuh
for i in range(4):
    part(1.29, (0.022, 0.085, 0.03), "trim_dark", x=-0.039 + i * 0.026)
    part(1.21, (0.022, 0.03, 0.012), "skin", x=-0.039 + i * 0.026, z=0.034)
part(1.09, (0.03, 0.08, 0.035), "trim_dark", x=-0.07, z=-0.015)  # Daumen
# Werfer auf dem Handgelenk
part(0.72, (0.095, 0.17, 0.045), "metal", z=0.078)
part(0.72, (0.04, 0.19, 0.02), "trim_dark", z=0.108)
part(0.66, (0.006, 0.1, 0.02), "neon_cyan", x=-0.05, z=0.08)
b.cyl(at(0.93, z=0.082), 0.022, 0.09, "trim_dark", seg=10, axis="Y")
b.cyl(at(1.07, z=0.082), 0.012, 0.05, "neon_pink", seg=8, axis="Y")
b.build()

bpy.ops.object.select_all(action="SELECT")
bpy.ops.export_scene.gltf(filepath=os.path.join(ROOT, "models", "hand.glb"),
                          export_format="GLB", use_selection=True)
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(ROOT, "blender", "hand.blend"))
result = {"ok": True}
