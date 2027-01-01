"""Mesh primitives. Blender space: +X is the character's left, -Y is the front, Z is up.
Every solid is a loft of rings closed by pole vertices, so it is manifold by construction."""
import numpy as np

FRONT = np.array([0.0, -1.0, 0.0])
DETAIL = 0.56  # low-poly budget: scales every segment count (1.0 = the dense first pass)


def seg(n, low=6, even=True):
    n = int(round(n * DETAIL))
    return max(low, n + (n % 2 if even else 0))


def thin(count, keep_over=7):
    """Indices that keep both ends of a long ring list and drop the ones in between."""
    if count <= keep_over:
        return np.arange(count)
    return np.unique(np.round(np.linspace(0, count - 1, max(keep_over, int(round(count * DETAIL))))).astype(int))


def V(*a):
    return np.array(a, dtype=float)


def norm(a):
    return a / (np.linalg.norm(a, axis=-1, keepdims=True) + 1e-12)


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a + 1e-12), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def sgn_pow(x, p):
    return np.sign(x) * np.abs(x) ** p


class Part:
    def __init__(self, name, verts, faces, uvs, size, mat, weight, closed, layer="body",
                 zones=None, fold=None, bake=True, ao=True, density=1.0):
        self.name, self.verts, self.faces, self.uvs = name, np.asarray(verts, float), faces, uvs
        self.size, self.mat, self.weight, self.closed = size, mat, weight, closed
        self.layer, self.zones, self.fold = layer, zones or [], fold
        self.bake, self.ao, self.density = bake, ao, density
        self.shapes = {}

    def weights(self):
        if isinstance(self.weight, str):
            return [{self.weight: 1.0} for _ in self.verts]
        out = []
        for p in self.verts:
            w = {k: float(v) for k, v in self.weight(p).items() if v > 0.002}
            top = sorted(w.items(), key=lambda kv: -kv[1])[:4]
            total = sum(v for _, v in top)
            out.append({k: v / total for k, v in top})
        return out

    def open_edges(self):
        count = {}
        for f in self.faces:
            for i, a in enumerate(f):
                b = f[(i + 1) % len(f)]
                key = (min(a, b), max(a, b))
                count[key] = count.get(key, 0) + 1
        return sum(1 for v in count.values() if v != 2)

    def tris(self):
        return sum(len(f) - 2 for f in self.faces)


def grid_part(name, rings, mat, weight, pole0=None, pole1=None, wrap_j=True, wrap_k=False,
              flip=False, **kw):
    rings = np.asarray(rings, float)
    k, n = rings.shape[0], rings.shape[1]
    verts = list(rings.reshape(-1, 3))
    ctr = rings.mean(axis=1)
    steps = [np.linalg.norm(rings[i + 1] - rings[i], axis=1).mean() for i in range(k - 1)]
    if wrap_k:
        steps.append(np.linalg.norm(rings[0] - rings[-1], axis=1).mean())
    d0 = np.linalg.norm(rings[0] - pole0, axis=1).mean() if pole0 is not None else 0.0
    d1 = np.linalg.norm(rings[-1] - pole1, axis=1).mean() if pole1 is not None else 0.0
    cum = d0 + np.concatenate([[0.0], np.cumsum(steps)])
    total = cum[-1] + d1 + 1e-9
    vs = cum / total
    faces, uvs = [], []

    def add(f, uv):
        if flip:
            f, uv = f[::-1], uv[::-1]
        faces.append(tuple(f))
        uvs.append(list(uv))

    cols = n if wrap_j else n - 1
    for i in range(k if wrap_k else k - 1):
        i2 = (i + 1) % k
        for j in range(cols):
            j2 = (j + 1) % n
            u0, u1 = j / cols, (j + 1) / cols
            add([i * n + j, i * n + j2, i2 * n + j2, i2 * n + j],
                [(u0, vs[i]), (u1, vs[i]), (u1, vs[i + 1]), (u0, vs[i + 1])])
    if pole0 is not None:
        p = len(verts)
        verts.append(pole0)
        for j in range(cols):
            j2 = (j + 1) % n
            add([p, j2, j], [((j + .5) / cols, 0.0), ((j + 1) / cols, vs[0]), (j / cols, vs[0])])
    if pole1 is not None:
        p = len(verts)
        verts.append(pole1)
        b = (k - 1) * n
        for j in range(cols):
            j2 = (j + 1) % n
            add([b + j, b + j2, p], [(j / cols, vs[k - 1]), ((j + 1) / cols, vs[k - 1]), ((j + .5) / cols, 1.0)])
    circ = np.linalg.norm(np.diff(np.concatenate([rings, rings[:, :1]], axis=1), axis=1), axis=2).sum(axis=1)
    closed = wrap_j and (wrap_k or (pole0 is not None and pole1 is not None))
    size = (max(0.01, float(np.percentile(circ, 75))), max(0.01, float(total)))
    return Part(name, verts, faces, uvs, size, mat, weight, closed, **kw)


def spline(points, m):
    """Catmull-Rom resample of control points (any dimension) to m samples."""
    p = np.asarray(points, float)
    if p.ndim == 1:
        p = p[:, None]
    ext = np.vstack([2 * p[0] - p[1], p, 2 * p[-1] - p[-2]])
    out = []
    segs = len(p) - 1
    for i in range(m):
        t = i / (m - 1) * segs
        s = min(int(t), segs - 1)
        f = t - s
        a, b, c, d = ext[s], ext[s + 1], ext[s + 2], ext[s + 3]
        out.append(0.5 * (2 * b + (-a + c) * f + (2 * a - 5 * b + 4 * c - d) * f * f
                          + (-a + 3 * b - 3 * c + d) * f ** 3))
    return np.array(out)


def frames(path, front=FRONT):
    t = np.gradient(path, axis=0)
    t = norm(t)
    f = front[None, :] - t * (t @ front)[:, None]
    bad = np.linalg.norm(f, axis=1) < 0.25
    if bad.any():
        alt = V(0, 0, 1)
        f[bad] = alt[None, :] - t[bad] * (t[bad] @ alt)[:, None]
    f = norm(f)
    r = norm(np.cross(t, f))
    return t, r, f


def loft(name, path, rx, mat, weight, ry=None, ryb=None, n=16, e=2.0, front=FRONT, cap=(0.6, 0.6), **kw):
    path = np.asarray(path, float)
    k = len(path)
    rx = np.broadcast_to(np.asarray(rx, float), (k,))
    ry = rx if ry is None else np.broadcast_to(np.asarray(ry, float), (k,))
    ryb = ry if ryb is None else np.broadcast_to(np.asarray(ryb, float), (k,))
    e = np.broadcast_to(np.asarray(e, float), (k,))
    keep = thin(k, 11)
    path, rx, ry, ryb, e, k = path[keep], rx[keep], ry[keep], ryb[keep], e[keep], len(keep)
    n = seg(n)
    t, r, f = frames(path, front)
    a = np.pi + 2 * np.pi * np.arange(n) / n
    rings = []
    for i in range(k):
        s, c = sgn_pow(np.sin(a), 2 / e[i]), sgn_pow(np.cos(a), 2 / e[i])
        depth = np.where(c >= 0, ry[i], ryb[i])
        rings.append(path[i] + np.outer(s * rx[i], r[i]) + np.outer(c * depth, f[i]))
    p0 = path[0] - t[0] * min(rx[0], ry[0]) * cap[0]
    p1 = path[-1] + t[-1] * min(rx[-1], ry[-1]) * cap[1]
    return grid_part(name, rings, mat, weight, p0, p1, **kw)


def tube(name, points, radii, mat, weight, m=10, n=8, flat=1.0, **kw):
    m = max(4, int(round(m * .6)))
    path = spline(points, m)
    r = spline(np.asarray(radii, float), m)[:, 0]
    return loft(name, path, r, mat, weight, ry=r * flat, n=n, **kw)


def ellipsoid(name, c, r, mat, weight, n=12, k=8, rot=None, e=2.0, **kw):
    """Super-ellipsoid; e > 2 gives a rounded (bevelled) box."""
    c = V(*c)
    rx, ry, rz = r
    n, k = seg(n), seg(k, 3, even=False)
    lat = np.linspace(-np.pi / 2, np.pi / 2, k + 2)[1:-1]
    a = np.pi + 2 * np.pi * np.arange(n) / n
    rings = []
    for la in lat:
        cl = sgn_pow(np.cos(la), 2 / e)
        pts = np.stack([sgn_pow(np.sin(a), 2 / e) * rx * cl, -sgn_pow(np.cos(a), 2 / e) * ry * cl,
                        np.full(n, sgn_pow(np.sin(la), 2 / e) * rz)], axis=1)
        rings.append(pts)
    rings = np.array(rings)
    p0, p1 = V(0, 0, -rz), V(0, 0, rz)
    if rot is not None:
        rings = rings @ rot.T
        p0, p1 = rot @ p0, rot @ p1
    return grid_part(name, rings + c, mat, weight, p0 + c, p1 + c, **kw)


def box(name, c, size, mat, weight, rot=None, **kw):
    kw.setdefault("n", 12)
    kw.setdefault("k", 5)
    return ellipsoid(name, c, (size[0] / 2, size[1] / 2, size[2] / 2), mat, weight, rot=rot, e=5.0, **kw)


def rotm(axis, deg):
    a = norm(V(*axis))
    t = np.radians(deg)
    x, y, z = a
    c, s = np.cos(t), np.sin(t)
    return np.array([[c + x * x * (1 - c), x * y * (1 - c) - z * s, x * z * (1 - c) + y * s],
                     [y * x * (1 - c) + z * s, c + y * y * (1 - c), y * z * (1 - c) - x * s],
                     [z * x * (1 - c) - y * s, z * y * (1 - c) + x * s, c + z * z * (1 - c)]])


def torus(name, c, R, r, mat, weight, axis=(0, 0, 1), n=24, m=8, squash=(1.0, 1.0), flat=1.0, **kw):
    c, ax = V(*c), norm(V(*axis))
    u = norm(np.cross(ax, V(0, 1, 0) if abs(ax[1]) < 0.9 else V(1, 0, 0)))
    v = np.cross(ax, u)
    if abs(ax[2]) > 0.7:  # horizontal ring: squash is (side, depth)
        u, v = norm(V(1, 0, 0) - ax * ax[0]), None
        v = np.cross(ax, u)
    n, m = seg(n, 8), seg(m, 4, even=False)
    rings = []
    for i in range(n):
        a = 2 * np.pi * i / n
        radial = u * np.cos(a) * squash[0] + v * np.sin(a) * squash[1]
        out = norm(u * np.cos(a) / squash[0] + v * np.sin(a) / squash[1])
        ring = []
        for j in range(m):
            b = 2 * np.pi * j / m
            ring.append(c + radial * R + out * np.cos(b) * r + ax * np.sin(b) * r * flat)
        rings.append(ring)
    return grid_part(name, rings, mat, weight, wrap_k=True, **kw)


def orient_outward(part):
    """Flip a closed part whose signed volume is negative."""
    vol = 0.0
    p = part.verts
    for f in part.faces:
        for i in range(1, len(f) - 1):
            vol += np.dot(p[f[0]], np.cross(p[f[i]], p[f[i + 1]]))
    if vol < 0:
        part.faces = [f[::-1] for f in part.faces]
        part.uvs = [u[::-1] for u in part.uvs]
    return part
