"""Atlas packing, UV-space painting, curvature and texture composition (numpy only)."""
import numpy as np

SIZE = 1024  # painted and baked at this size
OUT_SIZE = 512  # saved size (supersampled, so painted edges stay smooth)
PAD = 4


def pack(parts, size=SIZE):
    """One rectangle per part, same texel density for all (times part.density). No overlaps."""
    def attempt(scale):
        rects = []
        for i, p in enumerate(parts):
            w = max(6, int(round(p.size[0] * scale * p.density)))
            h = max(6, int(round(p.size[1] * scale * p.density)))
            rects.append((h, w, i))
        rects.sort(reverse=True)
        out, x, y, row = {}, PAD, PAD, 0
        for h, w, i in rects:
            if w > size - 2 * PAD:
                return None
            if x + w + PAD > size:
                x, y, row = PAD, y + row + 2 * PAD, 0
            if y + h + PAD > size:
                return None
            out[i] = (x, y, w, h)
            x += w + 2 * PAD
            row = max(row, h)
        return out
    lo, hi, best, scale = 10.0, 6000.0, None, 0.0
    for _ in range(28):
        mid = (lo + hi) / 2
        r = attempt(mid)
        if r is None:
            hi = mid
        else:
            lo, best, scale = mid, r, mid
    return best, scale


def atlas_uv(rect, uv, size=SIZE):
    """Part-local (u, v) to Blender UV (origin bottom-left)."""
    x, y, w, h = rect
    u, v = uv
    return ((x + .5 + u * (w - 1)) / size, 1.0 - (y + .5 + (1 - v) * (h - 1)) / size)


def vertex_normals(part):
    n = np.zeros_like(part.verts)
    p = part.verts
    for f in part.faces:
        a = p[list(f)]
        fn = np.zeros(3)
        for i in range(len(f)):
            fn += np.cross(a[i], a[(i + 1) % len(f)])
        for i in f:
            n[i] += fn
    return n / (np.linalg.norm(n, axis=1, keepdims=True) + 1e-12)


def noise(p, freq):
    """Cheap smooth 3D value noise."""
    q = p * freq
    i = np.floor(q).astype(np.int64)
    f = q - i
    f = f * f * (3 - 2 * f)
    out = 0.0
    for dx in (0, 1):
        for dy in (0, 1):
            for dz in (0, 1):
                h = (i[:, 0] + dx) * 374761393 + (i[:, 1] + dy) * 668265263 + (i[:, 2] + dz) * 1440670441
                h = (h & 0xffffffff).astype(np.uint64)
                h = ((h ^ (h >> np.uint64(13))) * np.uint64(1274126177)) & np.uint64(0xffffffff)
                h = ((h ^ (h >> np.uint64(16))) & np.uint64(0xffff)).astype(np.float64) / 65535.0
                out = out + h * (f[:, 0] if dx else 1 - f[:, 0]) * (f[:, 1] if dy else 1 - f[:, 1]) * (f[:, 2] if dz else 1 - f[:, 2])
    return out


class Atlas:
    def __init__(self, size=SIZE):
        s = self.size = size
        self.albedo = np.zeros((s, s, 3))
        self.rough = np.full((s, s), .8)
        self.metal = np.zeros((s, s))
        self.sss = np.zeros((s, s))
        self.aniso = np.zeros((s, s))
        self.emis = np.zeros((s, s))
        self.pid = np.full((s, s), -1, np.int32)
        self.kind = np.zeros((s, s), np.int8)  # 1 metal, 2 leather, 3 cloth, 4 skin, 5 hair

    KINDS = {"metal": 1, "leather": 2, "cloth": 3, "skin": 4, "hair": 5, "eye": 6, "glow": 7}

    def raster(self, part, rect):
        """Return texel rows, cols, 3D positions and local uv for a part."""
        x, y, w, h = rect
        pos = np.zeros((h, w, 3))
        luv = np.zeros((h, w, 2))
        hit = np.zeros((h, w), bool)
        verts = part.verts
        for f, uv in zip(part.faces, part.uvs):
            for k in range(1, len(f) - 1):
                idx = (f[0], f[k], f[k + 1])
                t = (uv[0], uv[k], uv[k + 1])
                q = np.array([(u * (w - 1), (1 - v) * (h - 1)) for u, v in t])
                x0, y0 = np.floor(q.min(0)).astype(int)
                x1, y1 = np.ceil(q.max(0)).astype(int)
                x0, y0 = max(x0, 0), max(y0, 0)
                x1, y1 = min(x1, w - 1), min(y1, h - 1)
                gx, gy = np.meshgrid(np.arange(x0, x1 + 1), np.arange(y0, y1 + 1))
                d = (q[1, 1] - q[2, 1]) * (q[0, 0] - q[2, 0]) + (q[2, 0] - q[1, 0]) * (q[0, 1] - q[2, 1])
                if abs(d) < 1e-9:
                    continue
                a = ((q[1, 1] - q[2, 1]) * (gx - q[2, 0]) + (q[2, 0] - q[1, 0]) * (gy - q[2, 1])) / d
                b = ((q[2, 1] - q[0, 1]) * (gx - q[2, 0]) + (q[0, 0] - q[2, 0]) * (gy - q[2, 1])) / d
                c = 1 - a - b
                m = (a >= -.02) & (b >= -.02) & (c >= -.02)
                if not m.any():
                    continue
                ys, xs = gy[m], gx[m]
                pos[ys, xs] = a[m][:, None] * verts[idx[0]] + b[m][:, None] * verts[idx[1]] + c[m][:, None] * verts[idx[2]]
                luv[ys, xs] = a[m][:, None] * np.array(t[0]) + b[m][:, None] * np.array(t[1]) + c[m][:, None] * np.array(t[2])
                hit[ys, xs] = True
        # fill tiny holes from neighbours
        for _ in range(3):
            if hit.all():
                break
            for ax, sh in ((0, 1), (0, -1), (1, 1), (1, -1)):
                src = np.roll(hit, sh, ax) & ~hit
                pos[src] = np.roll(pos, sh, ax)[src]
                luv[src] = np.roll(luv, sh, ax)[src]
                hit |= src
        ys, xs = np.nonzero(hit)
        return ys + y, xs + x, pos[hit], luv[hit]

    def paint(self, index, part, rect):
        ys, xs, P, uv = self.raster(part, rect)
        n = len(ys)
        base = part.mat
        col = np.repeat(base["color"][None, :], n, 0)
        props = {k: np.full(n, float(base[k])) for k in ("rough", "metal", "sss", "aniso", "emis", "grain")}
        kind = np.full(n, self.KINDS.get(base["kind"], 3), np.int8)
        for mask_fn, m in part.zones:
            k = np.clip(np.asarray(mask_fn(P), float), 0, 1)
            if not (k > 0).any():
                continue
            col = col * (1 - k[:, None]) + m["color"] * k[:, None]
            for key in props:
                props[key] = props[key] * (1 - k) + m[key] * k
            kind[k > .5] = self.KINDS.get(m["kind"], 3)
        coarse = noise(P, 22) - .5
        fine = noise(P, 120) - .5
        g = props["grain"]
        shade = 1 + g * (coarse * 1.9 + fine * 1.1)
        # weave on cloth, pores on skin, strands on hair, grain on leather
        weave = noise(P, 180) - .5
        shade += (kind == 3) * weave * .05
        shade += (kind == 2) * (noise(P, 150) - .5) * .10
        if part.layer == "body" and base["kind"] == "hair":
            a = np.arctan2(P[:, 0], P[:, 1] + 1e-9)
            streak = noise(np.stack([a * 9, P[:, 2] * 1.4, uv[:, 0] * 30], 1), 3.0) - .5
            shade += streak * .42
            band = np.exp(-((noise(P, 40) * .06 + uv[:, 1] - .68) / .07) ** 2)
            col = col + band[:, None] * .16
        col = col * shade[:, None]
        # painted gradient: darker toward the ground, warmer toward the top
        hz = np.clip(P[:, 2] / 1.8, 0, 1)
        flat = (kind != 6) & (kind != 7)
        col = col * np.where(flat, .90 + .16 * hz, 1.0)[:, None]
        self.albedo[ys, xs] = np.clip(col, 0, 1)
        self.rough[ys, xs] = np.clip(props["rough"] + coarse * .22 + fine * .10 * (kind != 6), .04, 1)
        self.metal[ys, xs] = np.clip(props["metal"], 0, 1)
        self.sss[ys, xs] = np.clip(props["sss"], 0, 1)
        self.aniso[ys, xs] = np.clip(props["aniso"], 0, 1)
        self.emis[ys, xs] = np.clip(props["emis"] / 2.0, 0, 1)
        self.pid[ys, xs] = index
        self.kind[ys, xs] = kind

    def finish(self, ao, normal):
        """Cavity masking and edge wear from the baked normal map and AO, then padding."""
        nx, ny = normal[..., 0] * 2 - 1, normal[..., 1] * 2 - 1
        cur = np.zeros_like(nx)
        for d in (1, 2, 3):
            same_x = (np.roll(self.pid, -d, 1) == self.pid) & (np.roll(self.pid, d, 1) == self.pid)
            same_y = (np.roll(self.pid, -d, 0) == self.pid) & (np.roll(self.pid, d, 0) == self.pid)
            cur += np.where(same_x, np.roll(nx, -d, 1) - np.roll(nx, d, 1), 0)
            cur += np.where(same_y, np.roll(ny, d, 0) - np.roll(ny, -d, 0), 0)
        cur = np.clip(cur / 2.4, -1, 1)
        cur[self.pid < 0] = 0
        cavity = np.clip(-cur, 0, 1)
        edge = np.clip(cur, 0, 1)
        k = self.kind
        plain = (k != 6) & (k != 7)
        col = self.albedo * (1 - cavity * .22 * plain)[..., None]
        wear = edge * np.select([k == 1, k == 2, k == 3], [.55, .40, .16], 0.0)
        col = col + (1 - col) * (wear * .6)[..., None]
        occl = np.clip(ao, 0, 1)
        # a little AO is painted into the colour, tinted violet, so shapes read in flat light
        tint = np.array([.62, .50, .70])
        col = col * (1 - ((1 - occl) * .55 * plain)[..., None] * (1 - tint))
        self.albedo = np.clip(col, 0, 1)
        self.rough = np.clip(self.rough - wear * .25 + cavity * .15, .04, 1)
        self.ao = occl
        self.curvature = cur * .5 + .5

    def pad(self, *arrays, steps=PAD + 2):
        filled = self.pid >= 0
        arrays = [a.copy() for a in arrays]
        for _ in range(steps):
            for ax, sh in ((0, 1), (0, -1), (1, 1), (1, -1)):
                src = np.roll(filled, sh, ax) & ~filled
                for a in arrays:
                    a[src] = np.roll(a, sh, ax)[src]
                filled |= src
        return arrays
