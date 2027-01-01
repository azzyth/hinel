# Character model generator

Builds the 20 low-poly skinned characters in `godot/assets/characters3d/` from `spec.py`.
Needs Blender as a Python module: `pip install bpy numpy pillow` (Python 3.13).

```
python build.py            # all characters (a few minutes on CPU)
python build.py mc npc-pip # only these
python import_settings.py  # texture compression flags, then re-run the Godot import
godot --path godot --scene res://tools/bake_3d_portraits.tscn -- mc npc-pip  # portrait sheets
```

- `DETAIL` in `geo.py` is the polygon budget switch; `SIZE` / `OUT_SIZE` in `tex.py` set texture resolution.
- `manifest.json` records triangles, open edges and bone counts; the unit tests read it.
