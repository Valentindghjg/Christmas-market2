"""Extra Workbench previews for the HQ art upgrade (CM2-HQART1..4): a back view and a view inside.

Run (repository root):
blender -b --factory-startup <model.blend> --python assets/art/source/Buildings/hq_views.py -- \
    --out-dir <dir> --inside-cam x,y,z --inside-target x,y,z

Writes preview_back.png (orthographic, azimuth 225 degrees, elevation 25 degrees, same framing as
tools/art/blender_render.py) and preview_inside.png (perspective, 24 mm lens, from --inside-cam aimed at
--inside-target, Blender coordinates). Colours come from the palette key after "__" in each object name,
read from src/shared/ArtPalette.lua; colliders and empties are hidden. Prints ART_VIEWS_OK at the end.
The Workbench, colour and collider logic is a copy of tools/art/blender_render.py (no import, art lane).
"""

import math
import os
import re
import sys

import bpy
from mathutils import Vector

SIZE = 1024
FALLBACK_COLOR = (0.8, 0.8, 0.8, 1.0)
ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "..", ".."))
PALETTE = os.path.join(ROOT, "src", "shared", "ArtPalette.lua")


def usage():
    print("ART_USAGE hq_views.py -- --out-dir <dir> --inside-cam x,y,z --inside-target x,y,z")
    sys.exit(2)


def parse_vector(text):
    parts = text.split(",")
    if len(parts) != 3:
        usage()
    return Vector(tuple(float(part) for part in parts))


def parse_args():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    values = {}
    index = 0
    while index < len(argv):
        if argv[index] in ("--out-dir", "--inside-cam", "--inside-target") and index + 1 < len(argv):
            values[argv[index]] = argv[index + 1]
            index += 2
        else:
            index += 1
    if len(values) != 3:
        usage()
    return (os.path.abspath(values["--out-dir"]), parse_vector(values["--inside-cam"]),
            parse_vector(values["--inside-target"]))


def read_palette():
    colors = {}
    pattern = re.compile(r"(\w+)\s*=\s*\{\s*rgb\s*=\s*\{\s*(\d+)\s*,\s*(\d+)\s*,\s*(\d+)\s*\}")
    with open(PALETTE, encoding="utf-8") as handle:
        for key, r, g, b in pattern.findall(handle.read()):
            colors[key] = (int(r) / 255.0, int(g) / 255.0, int(b) / 255.0, 1.0)
    return colors


def srgb_to_linear(value):
    return value / 12.92 if value <= 0.04045 else ((value + 0.055) / 1.055) ** 2.4


def prepare_objects(colors):
    meshes = []
    for obj in bpy.context.scene.objects:
        if obj.type == "MESH" and "__" in obj.name and not obj.name.startswith("COL_"):
            key = obj.name.split("__", 1)[1]
            rgba = colors.get(key, FALLBACK_COLOR)
            obj.color = tuple(srgb_to_linear(channel) for channel in rgba[:3]) + (1.0,)
            meshes.append(obj)
        else:
            obj.hide_render = True
    return meshes


def scene_bounds(meshes):
    corners = [obj.matrix_world @ Vector(corner) for obj in meshes for corner in obj.bound_box]
    low = Vector((min(c.x for c in corners), min(c.y for c in corners), min(c.z for c in corners)))
    high = Vector((max(c.x for c in corners), max(c.y for c in corners), max(c.z for c in corners)))
    return low, high


def render(camera_object, location, target, path):
    camera_object.location = location
    camera_object.rotation_euler = (target - location).to_track_quat("-Z", "Y").to_euler()
    scene = bpy.context.scene
    scene.camera = camera_object
    scene.render.filepath = path
    bpy.ops.render.render(write_still=True)
    print("ART_RENDER_OK " + path)


def main():
    out_dir, inside_cam, inside_target = parse_args()
    os.makedirs(out_dir, exist_ok=True)
    meshes = prepare_objects(read_palette())
    if not meshes:
        print("ART_NO_MESH no mesh object named <Part>__<PaletteKey>")
        sys.exit(5)
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_WORKBENCH"
    scene.render.resolution_x = SIZE
    scene.render.resolution_y = SIZE
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"
    scene.view_settings.view_transform = "Standard"
    scene.display.shading.light = "STUDIO"
    scene.display.shading.color_type = "OBJECT"
    scene.display.shading.show_object_outline = True
    scene.world = bpy.data.worlds.new("PreviewWorld")
    scene.world.color = (0.62, 0.7, 0.78)

    low, high = scene_bounds(meshes)
    center = (low + high) / 2
    extent = (high - low).length * 1.15
    distance = extent * 4

    back_data = bpy.data.cameras.new("BackCamera")
    back_data.type = "ORTHO"
    back_data.ortho_scale = extent
    back_data.clip_end = distance * 4
    back = bpy.data.objects.new("BackCamera", back_data)
    scene.collection.objects.link(back)
    azimuth, elevation = math.radians(225.0), math.radians(25.0)
    offset = Vector((math.sin(azimuth) * math.cos(elevation), -math.cos(azimuth) * math.cos(elevation),
                     math.sin(elevation)))
    render(back, center + offset * distance, center, os.path.join(out_dir, "preview_back.png"))

    inside_data = bpy.data.cameras.new("InsideCamera")
    inside_data.type = "PERSP"
    inside_data.lens = 24.0
    inside_data.clip_start = 0.05
    inside_data.clip_end = distance * 4
    inside = bpy.data.objects.new("InsideCamera", inside_data)
    scene.collection.objects.link(inside)
    render(inside, inside_cam, inside_target, os.path.join(out_dir, "preview_inside.png"))
    print("ART_VIEWS_OK " + out_dir)


main()
