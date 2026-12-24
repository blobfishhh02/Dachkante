"""Vorschaubilder der aktuellen Szene rendern."""
import math
import os
import sys

import bpy
from mathutils import Vector

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(sys._getframe().f_code.co_filename)))
OUT = os.path.join(ROOT, "previews")
os.makedirs(OUT, exist_ok=True)
scene = bpy.context.scene
scene.render.engine = "BLENDER_EEVEE"
scene.render.resolution_x, scene.render.resolution_y = 1600, 900
scene.view_settings.view_transform = "Standard"
cam = bpy.data.objects.get("Kamera")
if not cam:
    cam = bpy.data.objects.new("Kamera", bpy.data.cameras.new("Kamera"))
    scene.collection.objects.link(cam)
scene.camera = cam

SHOTS = {
    "1_uebersicht": ((-150, -175, 150), (0, 0, 10), 40),
    "2_platz": ((-24, -38, 16), (2, 6, 14), 24),
    "3_strasse": ((-27, -75, 3.0), (-27, -20, 9), 22),
    "4_daecher": ((-80, 22, 46), (-45, 55, 22), 28),
}
for name, (pos, target, lens) in SHOTS.items():
    cam.location = pos
    cam.rotation_euler = (Vector(target) - Vector(pos)).to_track_quat("-Z", "Y").to_euler()
    cam.data.lens = lens
    cam.data.clip_end = 2000
    scene.render.filepath = os.path.join(OUT, name + ".png")
    bpy.ops.render.render(write_still=True)
result = {"out": OUT}
