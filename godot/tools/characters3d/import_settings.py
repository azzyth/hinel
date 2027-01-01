"""Set VRAM compression and mipmaps on the character textures, then re-run the Godot import."""
import glob
import os
import re

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "characters3d"))

for path in glob.glob(ROOT + "/*.png.import"):
    text = open(path).read()
    normal = path.endswith("_normal.png.import")
    values = {"compress/mode": "2", "mipmaps/generate": "true", "detect_3d/compress_to": "0",
              "compress/normal_map": "1" if normal else "2",
              "compress/high_quality": "true" if path.endswith(("_albedo.png.import", "_normal.png.import")) else "false"}
    for key, value in values.items():
        text = re.sub(rf"^{re.escape(key)}=.*$", f"{key}={value}", text, flags=re.M)
    open(path, "w").write(text)
