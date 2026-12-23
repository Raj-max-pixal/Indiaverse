"""Fetches a few CC0 models from Poly Haven and makes light game versions of them.
needs Blender's Python module (pip install bpy pillow numpy).
usage: python build_props.py <download dir> <out dir>"""
import json, os, sys, urllib.request
import bpy, numpy as np
from mathutils import Vector
from PIL import Image
DL, OUT = sys.argv[1], sys.argv[2]
PROPS = {"chair": ("plastic_monobloc_chair_01", 1100), "crate": ("plastic_crate_02", 700), "box_a": ("utility_box_01", 600), "box_b": ("utility_box_02", 800), "tyre": ("old_tyre", 600),
         "cement": ("cement_bag", 400), "wood_crate": ("wooden_crate_02", 700), "trash": ("trashbag", 600)}
def get(u):
    return urllib.request.urlopen(urllib.request.Request(u, headers={"User-Agent": "game-asset-tool"}), timeout=60).read()
for name, (src, tris) in PROPS.items():
    d = f"{DL}/{src}"; os.makedirs(d, exist_ok=True); g = json.loads(get(f"https://api.polyhaven.com/files/{src}"))["gltf"]["1k"]["gltf"]; files = {os.path.basename(g["url"]): g["url"], **{k: v["url"] for k, v in g["include"].items()}}
    for k, u in files.items():
        p = os.path.normpath(f"{d}/{k}"); assert p.startswith(os.path.normpath(d)) and u.startswith("https://dl.polyhaven.org/"), k
        if not os.path.exists(p): os.makedirs(os.path.dirname(p), exist_ok=True); open(p, "wb").write(get(u))
    bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=f"{d}/{os.path.basename(g['url'])}")
    ob = [o for o in bpy.data.objects if o.type == "MESH"]; bpy.ops.object.select_all(action="DESELECT")
    if name in ("chair", "crate", "trash", "cement", "tyre", "wood_crate"): ob = ob[:1] if len({o.location.to_tuple(1) for o in ob}) > 1 else ob
    for o in ob: o.select_set(True)
    bpy.context.view_layer.objects.active = ob[0]
    if len(ob) > 1: bpy.ops.object.join()
    o = bpy.context.object; bpy.ops.object.parent_clear(type="CLEAR_KEEP_TRANSFORM"); bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    o.data.calc_loop_triangles(); n = len(o.data.loop_triangles); m = o.modifiers.new("d", "DECIMATE"); m.ratio = min(1, tris / n); bpy.ops.object.modifier_apply(modifier="d")
    c = np.array([v.co for v in o.data.vertices]); lo, hi = c.min(0), c.max(0)
    for v in o.data.vertices: v.co -= Vector(((lo[0] + hi[0]) / 2, (lo[1] + hi[1]) / 2, lo[2]))
    for q in [x for x in bpy.data.objects if x is not o]: bpy.data.objects.remove(q)
    for im in bpy.data.images:
        if im.size[0] > 512: im.scale(512, 512)
        im.pack()
    o.name = name; bpy.ops.export_scene.gltf(filepath=f"{OUT}/{name}.glb", export_format="GLB", export_image_format="JPEG", export_jpeg_quality=88, export_animations=False)
    o.data.calc_loop_triangles(); print(name, n, "->", len(o.data.loop_triangles), "tris", np.round(hi - lo, 2), os.path.getsize(f"{OUT}/{name}.glb") // 1024, "KB")
