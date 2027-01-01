"""Build the 3D characters: mesh -> atlas paint -> high-to-low bake -> rig + blendshapes -> GLB.

Needs Blender as a Python module (pip install bpy), numpy and pillow:
    python build.py [character ids ...]
"""
import json
import os
import sys
import time

import bpy
import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

import tex  # noqa: E402
from body import Body, rgb, smooth  # noqa: E402
from bot import Bot, build_bot  # noqa: E402
from geo import orient_outward  # noqa: E402
from spec import CAST  # noqa: E402
from wardrobe import build_human  # noqa: E402

OUT = os.path.abspath(os.path.join(HERE, "..", "..", "assets", "characters3d"))
SIZE = tex.SIZE
TRI_BUDGET = 12000


def make_mesh(name, verts, faces, loop_uvs=None, sharp=None):
    me = bpy.data.meshes.new(name)
    me.from_pydata([tuple(v) for v in verts], [], [list(f) for f in faces])
    if loop_uvs is not None:
        layer = me.uv_layers.new(name="UVMap")
        flat = np.array([c for f in loop_uvs for uv in f for c in uv], np.float32)
        layer.data.foreach_set("uv", flat)
    me.polygons.foreach_set("use_smooth", [True] * len(me.polygons))
    if sharp:
        me.set_sharp_from_angle(angle=np.radians(sharp))
    me.update()
    ob = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(ob)
    return ob


def drop(ob):
    me = ob.data
    bpy.data.objects.remove(ob)
    if me.users == 0:
        bpy.data.meshes.remove(me)


def high_poly(part, uvs):
    """Subdivided copy with sculpted folds and micro-surface detail."""
    ob = make_mesh("tmp", part.verts, part.faces, uvs)
    mod = ob.modifiers.new("sub", "SUBSURF")
    mod.subdivision_type = "CATMULL_CLARK" if len(part.verts) > 220 else "SIMPLE"
    mod.levels = mod.render_levels = 2
    ev = ob.evaluated_get(bpy.context.evaluated_depsgraph_get())
    me = ev.to_mesh()
    n = len(me.vertices)
    co = np.empty(n * 3, np.float32)
    me.vertices.foreach_get("co", co)
    co = co.reshape(-1, 3).astype(float)
    nor = np.empty(n * 3, np.float32)
    me.vertex_normals.foreach_get("vector", nor)
    nor = nor.reshape(-1, 3)
    faces = [tuple(p.vertices) for p in me.polygons]
    ev.to_mesh_clear()
    drop(ob)
    disp = np.zeros(n)
    if part.fold is not None:
        disp += part.fold(co)
    kind = part.mat["kind"]
    micro = {"skin": .00025, "cloth": .0007, "leather": .0011, "metal": .0006, "hair": .0005}.get(kind, 0.0)
    disp += micro * (tex.noise(co, 300) - .5) * 2 + micro * (tex.noise(co, 90) - .5)
    return co + nor * disp[:, None], faces


def bake_image(name, fill, float_buf=False):
    img = bpy.data.images.new(name, SIZE, SIZE, alpha=True, float_buffer=float_buf)
    img.colorspace_settings.name = "Non-Color"
    px = np.tile(np.array(fill, np.float32), SIZE * SIZE)
    img.pixels.foreach_set(px)
    return img


def target_material(img):
    m = bpy.data.materials.new("bake_target")
    m.use_nodes = True
    node = m.node_tree.nodes.new("ShaderNodeTexImage")
    node.image = img
    m.node_tree.nodes.active = node
    node.select = True
    return m


def read(img):
    px = np.empty(SIZE * SIZE * 4, np.float32)
    img.pixels.foreach_get(px)
    return px.reshape(SIZE, SIZE, 4)[::-1, :, :3].astype(float)


def combine(items):
    verts, faces, uvs, base = [], [], [], 0
    for v, f, u in items:
        verts.extend(v)
        faces.extend([tuple(i + base for i in face) for face in f])
        if u is not None:
            uvs.extend(u)
        base += len(v)
    return verts, faces, uvs or None


def select(active, others=()):
    bpy.ops.object.select_all(action="DESELECT")
    for ob in others:
        ob.select_set(True)
    active.select_set(True)
    bpy.context.view_layer.objects.active = active


def bake_maps(parts, uvs):
    scene = bpy.context.scene
    # normals: every part gets its own spot in space so rays only see their own high poly
    lows, highs = [], []
    for i, p in enumerate(parts):
        if not p.bake:
            continue
        off = np.array([(i % 10) * 4.0, (i // 10) * 4.0, 0.0])
        lows.append((p.verts + off, p.faces, uvs[i]))
        hv, hf = high_poly(p, uvs[i])
        highs.append((hv + off, hf, None))
    v, f, u = combine(lows)
    low = make_mesh("low", v, f, u)
    v, f, _ = combine(highs)
    high = make_mesh("high", v, f)
    nimg = bake_image("normal", (.5, .5, 1.0, 1.0))
    low.data.materials.append(target_material(nimg))
    select(low, [high])
    scene.cycles.samples = 1
    bpy.ops.object.bake(type="NORMAL", use_selected_to_active=True, cage_extrusion=.012, max_ray_distance=.028,
                        margin=3, use_clear=False)
    high_tris = sum(len(face) - 2 for face in f)
    drop(low)
    drop(high)
    # ambient occlusion on the assembled character
    items = [(p.verts, p.faces, uvs[i]) for i, p in enumerate(parts) if p.ao and p.group is None]
    v, f, u = combine(items)
    body = make_mesh("ao", v, f, u)
    aimg = bake_image("ao", (1, 1, 1, 1.0))
    body.data.materials.append(target_material(aimg))
    select(body)
    scene.cycles.samples = 12
    scene.world.light_settings.distance = .22
    bpy.ops.object.bake(type="AO", margin=3, use_clear=False)
    drop(body)
    normal, ao = read(nimg), read(aimg)[..., 0]
    bpy.data.images.remove(nimg)
    bpy.data.images.remove(aimg)
    return normal, ao, high_tris


def jcm(name, verts, weights, builder):
    """Joint corrective: restore volume on the outer side of a bent elbow or knee."""
    part, side = name.split("_")[1:]
    bone = f"forearm_{side}" if part == "elbow" else f"shin_{side}"
    if bone not in builder.bones:
        return None
    joint = builder.bones[bone][0]
    upper = f"upper_twist_{side}" if part == "elbow" else f"thigh_{side}"
    keys = {bone, upper, f"upper_arm_{side}"}
    mask = np.array([sum(v for k, v in w.items() if k in keys) for w in weights])
    rel = verts - joint
    g = np.exp(-(np.linalg.norm(rel, axis=1) / .065) ** 2) * mask
    radial = rel / (np.linalg.norm(rel, axis=1, keepdims=True) + 1e-9)
    outer = np.array([0, 1.0, 0]) if part == "elbow" else np.array([0, -1.0, 0])
    facing = np.clip(radial @ outer, 0, 1)
    delta = outer * (facing * .016 * g)[:, None] + radial * (g * .004)[:, None]
    return delta if np.abs(delta).max() > 1e-4 else None


def make_armature(bones):
    arm = bpy.data.armatures.new("Skeleton")
    ob = bpy.data.objects.new("Skeleton", arm)
    bpy.context.collection.objects.link(ob)
    select(ob)
    bpy.ops.object.mode_set(mode="EDIT")
    for name, (head, tail, parent) in bones.items():
        b = arm.edit_bones.new(name)
        b.head, b.tail = tuple(head), tuple(tail)
        if parent:
            b.parent = arm.edit_bones[parent]
    bpy.ops.object.mode_set(mode="OBJECT")
    return ob


def skin_object(ob, weights, rig):
    groups = {}
    for i, w in enumerate(weights):
        for bone, value in w.items():
            if bone not in groups:
                groups[bone] = ob.vertex_groups.new(name=bone)
            groups[bone].add([i], value, "REPLACE")
    mod = ob.modifiers.new("rig", "ARMATURE")
    mod.object = rig
    ob.parent = rig


def build(cid):
    t0 = time.time()
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.world = bpy.data.worlds.new("w")
    if cid == "automaton":
        B = Bot()
        build_bot(B)
    else:
        B = Body(cid, CAST[cid])
        build_human(B)
    for p in B.parts:
        p.group = getattr(p, "group", None)
        if p.closed:
            orient_outward(p)
    body = [p for p in B.parts if p.layer == "body"]
    cards = [p for p in B.parts if p.layer == "hair"]
    rects, density = tex.pack(body)
    uvs = [[[tex.atlas_uv(rects[i], uv) for uv in face] for face in p.uvs] for i, p in enumerate(body)]

    atlas = tex.Atlas()
    for i, p in enumerate(body):
        atlas.paint(i, p, rects[i])
    normal, ao, high_tris = bake_maps(body, uvs)
    atlas.finish(ao, normal)
    albedo, rough, metal, sss, aniso, emis, aop = atlas.pad(atlas.albedo, atlas.rough, atlas.metal, atlas.sss,
                                                            atlas.aniso, atlas.emis, atlas.ao)

    def save(suffix, arr):
        image = Image.fromarray((np.clip(arr, 0, 1) * 255 + .5).astype(np.uint8))
        image.resize((tex.OUT_SIZE, tex.OUT_SIZE), Image.Resampling.BOX).save(f"{OUT}/{cid}_{suffix}.png", optimize=True)
    save("albedo", albedo)
    save("normal", normal)
    save("orm", np.stack([aop, rough, metal], -1))
    save("mask", np.stack([sss, aniso, emis], -1))

    # ------------------------------------------------ rig, blendshapes, export
    for o in list(bpy.data.objects):
        drop(o) if o.type == "MESH" else None
    rig = make_armature(B.bones)
    mats = {n: bpy.data.materials.new(n) for n in ("body", "hair")}
    objects = [rig]
    groups = {}
    for i, p in enumerate(body):
        groups.setdefault(p.group or "Body", []).append((p, uvs[i]))
    if cards:
        groups["HairCards"] = [(p, [[(u, v) for u, v in face] for face in p.uvs]) for p in cards]
    stats = {"tris": 0, "high_tris": high_tris, "texel_density_px_per_m": round(density * tex.OUT_SIZE / tex.SIZE), "bones": len(B.bones),
             "open_solid_edges": sum(p.open_edges() for p in body if p.closed),
             "open_surfaces": sorted({p.name.split("_")[0] for p in B.parts if not p.closed}), "shapes": []}
    for gname, items in groups.items():
        verts, faces, luv = combine([(p.verts, p.faces, u) for p, u in items])
        verts = np.array(verts)
        ob = make_mesh(gname, verts, faces, luv, sharp=58)
        ob.data.materials.append(mats["hair" if gname == "HairCards" else "body"])
        weights = [w for p, _ in items for w in p.weights()]
        skin_object(ob, weights, rig)
        stats["tris"] += sum(p.tris() for p, _ in items)
        if gname == "Body":
            names = sorted({k for p, _ in items for k in p.shapes})
            deltas = {}
            for name in names:
                deltas[name] = np.concatenate([p.shapes.get(name, np.zeros_like(p.verts)) for p, _ in items])
            for name in ("jcm_elbow_l", "jcm_elbow_r", "jcm_knee_l", "jcm_knee_r"):
                d = jcm(name, verts, weights, B)
                if d is not None:
                    deltas[name] = d
            if deltas:
                ob.shape_key_add(name="Basis", from_mix=False)
                for name, d in deltas.items():
                    key = ob.shape_key_add(name=name, from_mix=False)
                    key.data.foreach_set("co", (verts + d).astype(np.float32).ravel())
            stats["shapes"] = list(deltas)
        objects.append(ob)
    select(rig, objects)
    bpy.ops.export_scene.gltf(filepath=f"{OUT}/{cid}.glb", export_format="GLB", use_selection=True,
                              export_animations=False, export_morph=True, export_morph_normal=True,
                              export_image_format="NONE")
    hair = CAST[cid]["hair"] if cid != "automaton" else "#808080"
    stats.update(hair=hair, seconds=round(time.time() - t0, 1), over_budget=stats["tris"] > TRI_BUDGET)
    return stats


def strand_texture():
    """Shared strand alpha used by every hair card; tinted per character at runtime."""
    w, h = 128, 512
    rng = np.random.default_rng(7)
    u = np.linspace(0, 1, w)[None, :].repeat(h, 0)
    v = np.linspace(0, 1, h)[:, None].repeat(w, 1)  # 0 = tip (bottom of the UV), 1 = root
    alpha = np.zeros((h, w))
    shade = np.full((h, w), .72)
    for _ in range(46):
        x0, x1 = rng.uniform(.04, .96), rng.uniform(-.06, .06)
        wid = rng.uniform(.008, .026)
        start = rng.uniform(0, .35) ** 1.5
        centre = x0 + x1 * (1 - v) + .012 * np.sin(v * rng.uniform(4, 11) + rng.uniform(0, 6))
        taper = np.clip((v[::-1] - 0) * 0 + smooth(start, start + .35, v), 0, 1)
        strand = (np.abs(u - centre) < wid * (.25 + .75 * taper)) * (v > start)
        shade = np.where(strand > 0, rng.uniform(.62, 1.0), shade)
        alpha = np.maximum(alpha, strand)
    alpha = np.maximum(alpha, (v > .86) * (np.abs(u - .5) < .42))
    shade = shade * (1 + .35 * np.exp(-((v - .68) / .06) ** 2))
    img = np.stack([shade, shade, shade, alpha], -1)  # last row = root, matching Godot UV.y = 1
    Image.fromarray((np.clip(img, 0, 1) * 255).astype(np.uint8)).save(f"{OUT}/hair_strands.png")


def main():
    os.makedirs(OUT, exist_ok=True)
    ids = sys.argv[1:] or list(CAST)
    path = f"{OUT}/manifest.json"
    manifest = json.load(open(path)) if os.path.exists(path) else {}
    strand_texture()
    for cid in ids:
        manifest[cid] = build(cid)
        s = manifest[cid]
        print(f"BUILT {cid}: {s['tris']} tris, open solid edges {s['open_solid_edges']}, {s['seconds']}s", flush=True)
        json.dump(manifest, open(path, "w"), indent=1, sort_keys=True)


if __name__ == "__main__":
    main()
