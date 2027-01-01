"""Hair, clothing, hats, back items, accessories and hand props."""
import numpy as np

from geo import thin, V, box, ellipsoid, grid_part, loft, norm, rotm, smooth, spline, torus, tube
from body import brass, cloth, fold_pleats, fold_rings, glow, leather, mat, mix, rgb, steel


def hexmix(a, b, t):
    return mix(a, rgb(b), t)


# ================================================================ generic pieces
def ribbon(B, name, path, widths, normal, weight, curl=.006, m=8):
    """Alpha hair card: open grid, drawn double sided with strand alpha."""
    m = max(4, int(round(m * .6)))
    path = spline(path, m)
    w = spline(np.asarray(widths, float), m)[:, 0]
    t = norm(np.gradient(path, axis=0))
    rings = []
    for i in range(m):
        n = norm(V(*normal) if np.ndim(normal[0]) == 0 else spline(normal, m)[i])
        side = norm(np.cross(t[i], n))
        if side[0] < 0:
            side = -side
        rings.append([path[i] - side * w[i] / 2, path[i] + n * curl, path[i] + side * w[i] / 2])
    p = grid_part(name, rings, B.hair, weight, wrap_j=False, layer="hair", bake=False, ao=False)
    return B.add(p)


def shell(B, name, angles, zs, radius, thick, m_, weight, zones=None, fold=None, full=False, density=1.0):
    """Thick closed cloth around the body: a (outer, inner) cross section swept over angle."""
    angles = np.asarray(angles)[thin(len(angles), 10)]
    zs = np.asarray(zs)[thin(len(zs), 5)]
    rings = []
    for a in angles:
        outer, inner = [], []
        for z in zs:
            rx, ry, ryb = radius(z, a)
            s, c = np.sin(a), np.cos(a)
            d = ry if c >= 0 else ryb
            outer.append(V(rx * s, -d * c, z))
            inner.append(V((rx - thick) * s, -(d - thick) * c, z))
        rings.append(outer + inner[::-1])
    rings = np.array(rings)
    if full:
        p = grid_part(name, rings, m_, weight, wrap_k=True, zones=zones, fold=fold, density=density)
    else:
        p = grid_part(name, rings, m_, weight, rings[0].mean(axis=0), rings[-1].mean(axis=0),
                      zones=zones, fold=fold, density=density)
    return B.add(p)


def skirt(B, name, z_top, z_bot, flare, m_, zones=None, opening=0.0, grow=1.07, legs=True, n_angle=34, pleat=.007):
    """Skirt, robe or coat tail with three spring chains (back, left, right)."""
    top = B.R(z_top)
    mid = (z_top + z_bot) / 2
    back = B.chain(f"{name}_b", [(0, top[2] * grow, z_top - .05), (0, top[2] * grow + flare * .4, mid),
                                 (0, top[2] * grow + flare * .9, z_bot)], "hips")
    left = B.chain(f"{name}_l", [(top[0] * grow, 0, z_top - .05), (top[0] * grow + flare * .4, 0, mid),
                                 (top[0] * grow + flare * .9, 0, z_bot)], "hips")
    right = B.chain(f"{name}_r", [(-top[0] * grow, 0, z_top - .05), (-top[0] * grow - flare * .4, 0, mid),
                                  (-top[0] * grow - flare * .9, 0, z_bot)], "hips")

    def weight(p):
        t = smooth(z_top - .02, z_bot, p[2])
        a = np.arctan2(p[0], -p[1])
        wb = smooth(1.6, 2.8, abs(a))
        side = np.clip((1 - wb), 0, 1)
        swing = smooth(.0, .45, t)
        out = {"hips": 1 - swing}
        for k, v in (back(p)).items():
            if k != "hips":
                out[k] = out.get(k, 0) + v * swing * wb
        sf = left if p[0] > 0 else right
        for k, v in sf(p).items():
            if k != "hips":
                out[k] = out.get(k, 0) + v * swing * side * .7
        if legs:
            leg = "thigh_l" if p[0] > 0 else "thigh_r"
            lw = smooth(0.0, .8, t) * smooth(0.0, .1, abs(p[0])) * side * .45 + t * max(0.0, np.cos(a)) * .3
            out = {k: v * (1 - lw) for k, v in out.items()}
            out[leg] = lw
        return out

    def radius(z, a):
        t = smooth(z_top, z_bot, z)
        ref = B.R(max(z, B.z(.96)))
        base = [max(ref[i], top[i]) if z < B.z(.96) else ref[i] for i in range(3)]
        out = [base[0] * grow + flare * t, base[1] * grow + flare * t * .75, base[2] * grow + flare * t]
        if legs and z < B.z(1.0):
            thigh = float(np.interp(z, [B.z(.60), B.z(.72), B.z(.85), B.z(.965)], [.056, .069, .081, .084])) * B.legw
            out = [max(out[0], B.hw * .92 + thigh + .027), max(out[1], thigh + .037), max(out[2], thigh + .035)]
        return out

    half = np.pi - opening
    full = opening == 0.0
    angles = (np.linspace(-np.pi, np.pi, n_angle, endpoint=False) if full
              else np.linspace(opening, 2 * np.pi - opening, n_angle))
    zs = np.linspace(z_top, z_bot, 12)
    return shell(B, name, angles, zs, radius, .008, m_, weight, zones=zones, full=full,
                 fold=fold_pleats(z_top, z_bot, pleat))


def belt(B, z, m_, name="belt", r=.016, buckle=True):
    rx, ry, ryb = B.R(z)
    B.add(torus(name, (0, (ryb - ry) / 2, z), 1.0, r, m_, B.w_torso, squash=(rx + .008, (ry + ryb) / 2 + .01),
                n=36, m=8, flat=1.5))
    if buckle:
        B.add(box(name + "_buckle", (0, -ry - .016, z), (.062, .022, .052), brass(), B.w_torso))


# ================================================================ hair
def hairline(a, style, length):
    a = abs((a + np.pi) % (2 * np.pi) - np.pi)
    low = length in ("bob", "long", "xlong")
    keys_a = [0, .55, .95, 1.35, 1.75, 2.4, np.pi]
    keys_h = [.60, .52, .30, -.02 if not low else -.50, -.30 if not low else -.80, -.55 if not low else -.85,
              -.62 if not low else -.88]
    return float(np.interp(a, keys_a, keys_h))


def scalp(B, m_=None, lift=.014, grow=.012, name="scalp", line=None, density=1.2):
    c = B.c
    m_ = m_ or B.hair
    line = line or (lambda a: hairline(a, c["hairstyle"], c["length"]))
    n = 22
    angles = -np.pi + 2 * np.pi * np.arange(n) / n

    def ring(r, off, up):
        out = []
        for a in angles:
            h = .98 - r * (.98 - line(a))
            p = B.hp(a, h, off)
            p[2] += up * smooth(.35, 1.0, h)
            out.append(p)
        return out

    rings = [ring(r, grow, lift) for r in (.07, .18, .31, .45, .58, .71, .84, .94, 1.0)]
    rings += [ring(r, .0015, .003) for r in (1.0, .75, .45, .12)]
    z1 = B.hz_of(1.0)
    return B.add(grid_part(name, rings, m_, "head", V(0, 0, z1 + lift + .004), V(0, 0, z1 + .002),
                           fold=strands, density=density))


def strands(p):
    a = np.arctan2(p[:, 0], p[:, 1])
    return .0018 * np.sin(a * 46 + np.sin(p[:, 2] * 90) * 1.5)


def lock(B, name, pts, r, weight="head", flat=.45, m=8, mat_=None):
    return B.add(tube(name, pts, [r, r * 1.05, r * .62, .0016][:len(pts)] if len(pts) == 4 else [r, r * .62, .0012],
                      mat_ or B.hair, weight, m=m, n=8, flat=flat, fold=strands))


def surf(B, path):
    """path of (angle, height, offset) on the head surface."""
    return [B.hp(a, h, o) for a, h, o in path]


def spike(B, name, a, h, length, r, da=0.0, dh=.1, droop=0.0, flat=.6):
    root = B.hp(a, h, .006)
    out = norm(V(np.sin(a + da), -np.cos(a + da), dh * 4 + max(0, h) * .6))
    tip = root + out * length + V(0, 0, -droop)
    mid = root * .45 + tip * .55 + V(0, 0, length * .22)
    return lock(B, name, [root, mid, tip], r * .92, flat=flat * .78)


def hair(B):
    c = B.c
    st, ln = c["hairstyle"], c["length"]
    hh = B.hh
    u = hh / .285
    if st != "tufts":
        scalp(B)
    rng = np.random.default_rng(abs(hash(B.cid)) % (2 ** 32) if False else sum(map(ord, B.cid)))

    def bangs(specs, r=.026):
        for i, (a0, a1, h1) in enumerate(specs):
            lock(B, f"bang_{i}", surf(B, [(a0, .92, .012), ((a0 * 2 + a1) / 3, .70, .028), ((a0 + a1 * 2) / 3, .42, .024),
                                          (a1, h1, .012)]), r * u)

    def fringe_cards(specs):
        for i, (a0, a1, h1) in enumerate(specs):
            pts = surf(B, [(a0, .86, .032), ((a0 + a1) / 2, .52, .036), (a1, h1 - .05, .022)])
            ribbon(B, f"fringe_{i}", pts, [.05 * u, .045 * u, .012], surf(B, [(a0, .86, 1), (a1, h1, 1)])[0] - V(0, 0, B.hz),
                   "head", m=7)

    if st == "spiky":
        for i, (a, h, L) in enumerate([(3.14, .75, .12), (2.5, .65, .115), (-2.5, .65, .115), (1.9, .72, .10),
                                       (-1.9, .72, .10), (.9, .86, .095), (-.9, .86, .095), (0, .97, .11),
                                       (3.14, .25, .10), (2.4, .12, .09), (-2.4, .12, .09), (1.6, .38, .085),
                                       (-1.6, .38, .085), (2.9, -.2, .09), (-2.9, -.2, .09), (.25, .93, .09)]):
            spike(B, f"spike_{i}", a, h, L * u, .040 * u, da=rng.uniform(-.25, .25), dh=rng.uniform(.02, .16))
        bangs([(-.15, -.62, .16), (.05, -.12, .30), (.35, .22, .22), (.5, .72, .14), (-.4, -.95, .02)])
        fringe_cards([(-.2, -.45, .30), (.25, .48, .28)])
    elif st == "cap":
        bangs([(-.5, -.2, .42), (0, .25, .40), (.5, .75, .34)], r=.022)
    elif st == "curtain":
        for side in (1, -1):
            bangs([(side * .03, side * .55, .24), (side * .06, side * .85, .02), (side * .12, side * 1.12, -.38)])
            fringe_cards([(side * .05, side * .7, .14), (side * .2, side * 1.2, -.5)])
    elif st == "part":
        bangs([(-.55, -.05, .40), (-.52, .45, .30), (-.45, .88, .06), (-.40, 1.15, -.40), (-.65, -1.02, -.25)], r=.030)
        fringe_cards([(-.5, .6, .24), (-.5, 1.1, -.2)])
    elif st == "swept":
        for i, a in enumerate((-.75, -.38, 0, .38, .75)):
            lock(B, f"sweep_{i}", surf(B, [(a, .56, .012), (a * 1.25, .90, .040), (a * 2.3 + .2, .93, .034),
                                           (np.pi - a * .6, .55, .030)]), .032 * u)
        bangs([(.35, .95, .10)], r=.019)
        fringe_cards([(.25, .8, .18)])
    elif st == "bob":
        bangs([(-.45, -.62, .24), (-.2, -.22, .22), (0, .12, .24), (.25, .50, .22), (.5, .85, .12)])
        for side in (1, -1):
            for j, a in enumerate((1.05, 1.5, 2.0, 2.6)):
                lock(B, f"bob_{side}_{j}", surf(B, [(side * a * .7, .80, .016), (side * a, .25, .036),
                                                    (side * a, -.35, .034), (side * a * .92, -.92, .012)]), .034 * u)
        fringe_cards([(-.3, -.5, .24), (.2, .35, .24)])
    elif st == "curly":
        k = 0
        for h, count in ((.97, 1), (.82, 7), (.60, 11), (.38, 12), (.12, 12), (-.2, 9), (-.45, 7)):
            for i in range(count):
                a = -np.pi + 2 * np.pi * (i + (k % 2) * .5) / max(1, count)
                if h < hairline(a, st, ln) - .06:
                    continue
                r = (.030 + rng.uniform(-.004, .006)) * u
                B.add(ellipsoid(f"curl_{k}", B.hp(a, h, .018), (r, r, r * .92), B.hair, "head", n=9, k=6,
                                fold=lambda p: .003 * np.sin(p[:, 0] * 420) * np.sin(p[:, 2] * 380)))
                k += 1
        fringe_cards([(-.3, -.35, .45), (.2, .4, .42)])
    elif st == "tufts":
        for side in (1, -1):
            for j, (a, h) in enumerate([(1.35, .18), (1.75, .28), (2.25, .20), (2.8, .12), (1.9, -.15), (2.6, -.22)]):
                spike(B, f"tuft_{side}_{j}", side * a, h, .065 * u, .040 * u, da=side * .25, dh=-.04, droop=.025)
        lock(B, "tuft_back", surf(B, [(3.14, .25, .01), (3.14, -.05, .045), (3.14, -.45, .012)]), .055 * u)
    elif st == "wisp":
        bangs([(-.1, -.7, .10), (.1, .25, .28), (.3, .95, -.18)], r=.024)
        for side in (1, -1):
            spike(B, f"wisp_{side}", side * 1.6, .45, .14 * u, .03 * u, da=side * .7, dh=-.02, droop=-.02)
        fringe_cards([(-.2, -.9, -.2), (.2, .9, -.2), (0, .3, .2)])

    if ln in ("long", "xlong"):
        long_hair(B, B.z(1.20) if ln == "long" else B.z(.86))


def long_hair(B, z_end):
    back = B.prof(0)[2]
    zt = B.hz_of(.35)
    zm = (zt + z_end) / 2
    y0, ym, y1 = back * .72, .140, .150
    w = B.chain("hair_b", [(0, back, B.hz_of(-.45)), (0, ym, zm), (0, y1, z_end)], "head")
    path = spline([(0, y0, zt), (0, back * .93, B.hz_of(-.55)), (0, ym, zm), (0, y1, z_end)], 16)
    rx = spline(np.array([.085, .112, .105, .040]), 16)[:, 0]
    ry = spline(np.array([.045, .048, .034, .010]), 16)[:, 0]
    B.add(loft("hair_back", path, rx, B.hair, w, ry=ry, n=20, fold=strands, density=.9))
    for i, x in enumerate((-.085, -.043, 0, .043, .085)):
        for layer in (0, 1):
            off = .030 + layer * .018
            pts = [(x * .7, back * .9 + off * .5, B.hz_of(-.2)), (x * 1.1, ym + off, zm + layer * .03),
                   (x * 1.15, y1 + off * .6, z_end - .09 + layer * .07)]
            ribbon(B, f"back_card_{i}_{layer}", pts, [.055, .062, .018], (x * 2, 1, 0), w)
    for side in (1, -1):
        a = side * 1.35
        root = B.hp(a, .15, .022)
        ws = B.chain(f"hair_{'l' if side > 0 else 'r'}", [root, (side * .135, -.035, B.chin - .03),
                                                          (side * .125, -.105, B.chin - .17)], "head")
        pts = [root, (side * .135, -.035, B.chin - .03), (side * .125, -.108, B.chin - .17)]
        B.add(tube(f"side_lock_{side}", pts, [.026, .020, .004], B.hair, ws, m=10, n=8, flat=.6, fold=strands))
        ribbon(B, f"side_card_{side}", [p + V(side * .012, -.012, 0) for p in map(np.array, pts)], [.04, .036, .01],
               (side * .6, -1, 0), ws)


# ================================================================ outfits
def v_mask(B, z_lo, half):
    def f(p):
        t = (p[:, 2] - z_lo) / max(.01, B.z(1.47) - z_lo)
        return (p[:, 1] < 0) * (np.abs(p[:, 0]) < half * np.clip(t, 0, 1)) * 1.0
    return f


def band(axis, lo, hi, front_only=False):
    def f(p):
        m = (p[:, axis] >= lo) & (p[:, axis] <= hi)
        if front_only:
            m &= p[:, 1] < 0
        return m * 1.0
    return f


def buttons(B, xs, zs, r=.012):
    def f(p):
        m = np.zeros(len(p))
        for x in xs:
            for z in zs:
                m = np.maximum(m, (((p[:, 0] - x) ** 2 + (p[:, 2] - z) ** 2) < r * r) * (p[:, 1] < 0))
        return m
    return f


def stitches(B, z, w=.004):
    def f(p):
        a = np.arctan2(p[:, 0], -p[:, 1])
        return (np.abs(p[:, 2] - z) < w) * (np.sin(a * 90) > 0) * 1.0
    return f


def collar(B, m_, h=.085, opening=.62, r=.074, z=None, name="collar"):
    z = z or B.z(1.465)
    angles = np.linspace(opening, 2 * np.pi - opening, 26)
    return shell(B, name, angles, np.linspace(z + h, z - .015, 5),
                 lambda zz, a: [r * (1.0 + (zz - z) / h * .32)] * 2 + [r * (1.0 + (zz - z) / h * .32) * 1.08],
                 .007, m_, lambda p: {"chest": 1.0})


def outfit(B):
    c, o = B.c, B.outfit
    z = B.z
    c1, c2, c3 = c["c1"], c["c2"], c["c3"]
    pants, boots = cloth(c["pants"]), leather(c["boots"])
    glove = c.get("glove")
    bare = "elbow" if c.get("bare_forearm") else None
    trim = brass(c3)
    stitch = cloth(hexmix(c1, "#ffffff", .35))

    if o == "coat":
        base = leather(c1)
        zones = [(v_mask(B, z(1.10), .082), cloth(c2)),
                 (lambda p: v_mask(B, z(1.085), .105)(p) * (1 - v_mask(B, z(1.10), .082)(p)), trim),
                 (buttons(B, (-.052, .052), (z(1.14), z(1.22), z(1.30))), brass()),
                 (stitches(B, z(1.01)), stitch)]
        B.torso(base, zones)
        skirt(B, "coat", z(1.04), z(.50), .075, base, opening=.62, zones=[(band(2, z(.50), z(.535)), trim),
                                                                         (stitches(B, z(.565)), stitch)])
        collar(B, base)
        belt(B, z(1.045), leather("#4a2c1a"))
        B.arms(base, bare_from=bare, glove=glove, wide=.004, cuff=trim)
        B.legs(pants, boots, boot_top=.40)
    elif o == "jacket":
        base = leather(c1)
        B.torso(base, [(v_mask(B, z(1.18), .07), cloth(c2)), (band(2, z(1.06), z(1.10)), leather(c3)),
                       (stitches(B, z(1.12)), stitch),
                       (lambda p: (np.abs(p[:, 0]) < .006) * (p[:, 1] < 0) * (p[:, 2] < z(1.18)) * 1.0, steel())])
        skirt(B, "jacket", z(1.07), z(.88), .022, base, opening=.28, zones=[(band(2, z(.88), z(.905)), leather(c3))],
              legs=False, pleat=.003)
        collar(B, leather(c3), h=.06, opening=.5)
        belt(B, z(1.03), leather("#241a1c"))
        B.arms(base, bare_from=bare, glove=glove, cuff=leather(c3))
        B.legs(pants, boots, boot_top=.38)
    elif o == "tunic":
        base = cloth(c1)
        B.torso(base, [(v_mask(B, z(1.24), .05), cloth(c2)), (stitches(B, z(1.40)), stitch),
                       (buttons(B, (0,), (z(1.28), z(1.34))), brass())])
        skirt(B, "tunic", z(1.04), z(.74), .045, base, zones=[(band(2, z(.74), z(.775)), cloth(c3))])
        belt(B, z(1.035), leather("#4a3220"))
        B.arms(base, bare_from=bare, glove=glove, cuff=cloth(c3))
        B.legs(pants, boots)
    elif o == "vest":
        base = cloth(c2)
        vest = leather(c1)
        B.torso(base, [(lambda p: 1 - v_mask(B, z(1.04), .11)(p), vest), (band(2, z(.8), z(1.04)), pants),
                       (lambda p: (np.abs(np.abs(p[:, 0]) - .11 * np.clip((p[:, 2] - z(1.04)) / z(.43), 0, 1)) < .008)
                        * (p[:, 1] < 0) * (p[:, 2] > z(1.05)) * 1.0, cloth(c3)),
                       (buttons(B, (0,), (z(1.10), z(1.17), z(1.24))), brass())])
        belt(B, z(1.03), leather("#3a2618"))
        B.arms(base, bare_from=bare, glove=glove, cuff=cloth(c3))
        B.legs(pants, boots)
    elif o == "overalls":
        base = cloth(c2)
        over = cloth(c1)
        B.torso(base, [(band(2, 0, z(1.09)), over),
                       (lambda p: (np.abs(p[:, 0]) < .095) * (p[:, 1] < 0) * (p[:, 2] < z(1.30)) * 1.0, over),
                       (lambda p: (np.abs(np.abs(p[:, 0]) - .088) < .016) * (p[:, 2] > z(1.08)) * 1.0, over),
                       (buttons(B, (-.085, .085), (z(1.29),), .016), brass()),
                       (lambda p: (np.abs(p[:, 0]) < .045) * (p[:, 1] < 0) * (np.abs(p[:, 2] - z(1.17)) < .03) * 1.0, cloth(c3))])
        belt(B, z(1.07), cloth(hexmix(c1, "#000000", .2)), buckle=False, r=.010)
        B.arms(base, bare_from=bare, glove=glove)
        B.legs(over, boots, boot_top=.22)
    elif o == "apron":
        base = cloth(c1)
        apron = cloth(c2) if B.cid != "npc-rosa" else leather(c2)
        B.torso(base, [(band(2, 0, z(1.04)), pants),
                       (lambda p: (np.abs(p[:, 0]) < .10) * (p[:, 1] < 0) * (p[:, 2] < z(1.32)) * 1.0, apron),
                       (lambda p: (np.abs(np.abs(p[:, 0]) - .083) < .012) * (p[:, 2] > z(1.30)) * 1.0, apron)])

        def rad(zz, a):
            rx, ry, ryb = B.R(max(zz, z(.965)))
            t = smooth(z(1.04), z(.55), zz)
            return [rx * 1.08 + .04 * t, ry * 1.12 + .06 * t, ryb * 1.08 + .04 * t]
        flap = B.chain("apron", [(0, -.11, z(1.0)), (0, -.14, z(.78)), (0, -.16, z(.55))], "hips")
        shell(B, "apron", np.linspace(-1.15, 1.15, 20), np.linspace(z(1.045), z(.55), 10), rad, .007, apron,
              flap, zones=[(band(2, z(.55), z(.59)), cloth(c3)),
                           (lambda p: (np.abs(np.abs(p[:, 0]) - .055) < .038) * (np.abs(p[:, 2] - z(.84)) < .05) * 1.0,
                            cloth(hexmix(c2, "#000000", .18)))], fold=fold_pleats(z(1.04), z(.55), .004, 9))
        belt(B, z(1.04), apron, buckle=False, r=.013)
        B.arms(base, bare_from=bare, glove=glove, cuff=cloth(c3))
        B.legs(pants, boots)
    elif o in ("robe", "dress"):
        base = cloth(c1)
        end = z(.13) if o == "robe" else z(.44)
        B.torso(base, [(v_mask(B, z(1.17), .062), cloth(c2)),
                       (lambda p: v_mask(B, z(1.145), .085)(p) * (1 - v_mask(B, z(1.17), .062)(p)), trim),
                       (stitches(B, z(1.39)), stitch)])
        skirt(B, "robe", z(1.05), end, .15 if o == "robe" else .14, base, n_angle=48, pleat=.012,
              zones=[(band(2, end, end + z(.055)), trim if o == "robe" else cloth(c2)),
                     (lambda p: (np.abs(p[:, 2] - (end + z(.09))) < .012) * (np.sin(np.arctan2(p[:, 0], -p[:, 1]) * 24) > .3) * 1.0,
                      cloth(c3))])
        belt(B, z(1.055), cloth(c3), buckle=o == "robe", r=.017)
        B.arms(base, glove=glove, wide=.030 if o == "robe" else .008, cuff=trim if o == "robe" else cloth(c2))
        if not c.get("ghost"):
            B.legs(pants if o == "dress" else cloth(hexmix(c1, "#000000", .35)), boots, boot_top=.24)
    elif o == "armor":
        base = steel(c1)
        under = cloth(c2)
        metal = brass(c["metal"])
        B.torso(under, [(band(2, z(1.14), z(1.40)), base), (band(2, z(1.14), z(1.17)), metal),
                        (lambda p: (np.abs(p[:, 0]) < .012) * (p[:, 1] < 0) * (p[:, 2] > z(1.17)) * (p[:, 2] < z(1.40)) * 1.0, metal),
                        (buttons(B, (-.09, .09), (z(1.20), z(1.36)), .011), metal)])

        def plate(zz, a):
            rx, ry, ryb = B.R(zz)
            bulge = 1 + .06 * np.exp(-((zz - z(1.31)) / .08) ** 2)
            return [rx * 1.07 * bulge, ry * 1.09 * bulge, ryb * 1.08]
        shell(B, "breastplate", np.linspace(-np.pi, np.pi, 40, endpoint=False), np.linspace(z(1.40), z(1.14), 8),
              plate, .007, base, B.w_torso, full=True,
              zones=[(band(2, z(1.14), z(1.162)), metal), (band(2, z(1.382), z(1.40)), metal)])
        skirt(B, "tasset", z(1.04), z(.74), .035, base, opening=.35, zones=[(band(2, z(.74), z(.765)), metal),
                                                                           (band(2, z(.86), z(.875)), metal)], pleat=.004)
        belt(B, z(1.045), leather("#2c2026"))
        collar(B, base, h=.07, opening=.7)
        B.arms(under, glove=glove or "#2e2830", cuff=metal)
        B.legs(pants, boots, boot_top=.46)
        for side, x in (("l", 1), ("r", -1)):
            S, E, W, H, d = B.arm[side]
            mid = E + d * np.linalg.norm(W - E) * .6
            B.add(loft(f"gauntlet_{side}", spline([E + d * .06, mid, W - d * .005], 8),
                       spline(np.array([.052, .049, .038]), 8)[:, 0] * B.armw, base, B.w_arm(side), n=14, cap=(.1, .1)))
            lx = x * B.hw * .92
            B.add(ellipsoid(f"knee_{side}", (lx, -.052 * B.legw, z(.51)), (.048, .028, .06), metal, B.w_leg(side), n=12, k=8))


def pauldrons(B):
    c = B.c
    base, trim = steel(c["c1"]), brass(c.get("metal", c["c3"]))
    for side, x in (("l", 1), ("r", -1)):
        S, E, W, H, d = B.arm[side]
        p = S + V(x * .015, 0, .022)
        R = rotm((0, 1, 0), x * 28)
        w = lambda q, side=side: {f"upper_arm_{side}": .7, "chest": .3}
        B.add(ellipsoid(f"pauldron_{side}", p, (.105 * B.armw, .095, .072), base, w, n=18, k=9, rot=R))
        B.add(torus(f"pauldron_rim_{side}", p + R @ V(0, 0, -.022), .094 * B.armw, .010, trim, w,
                    axis=tuple(R @ V(0, 0, 1)), n=24, m=6))


# ================================================================ hats
def hat(B):
    c = B.c
    kind = c.get("hat")
    if not kind:
        return
    u = B.hh / .285
    top = B.hz_of(1.0)
    col = c.get("hat_col", c["c3"])
    half_w, front, back, _ = B.prof(.5)

    def crown(name, zs, rs, m_, zones=None, e=2.0, y=0.0):
        path = np.array([(0, y, v) for v in zs])
        rs = np.array(rs, float)
        return B.add(loft(name, path, rs[:, 0], m_, "head", ry=rs[:, 1], e=e, n=28, cap=(.1, .35), zones=zones,
                          front=V(0, -1, 0)))

    def brim(name, z, R, r, m_, sq=(1.0, 1.0), y=0.0):
        B.add(torus(name, (0, y, z), 1.0, r, m_, "head", squash=(R * sq[0], R * sq[1]), n=36, m=10, flat=.35))

    if kind == "goggles":
        zz = B.hz_of(.62)
        B.add(torus("goggle_strap", (0, (back - front) / 2, zz), 1.0, .010 * u, leather("#3a261c"), "head",
                    squash=(half_w + .030, (front + back) / 2 + .030), n=36, m=8, flat=1.4))
        for side in (1, -1):
            p = B.hp(side * .34, .66, .040)
            R = rotm((0, 0, 1), side * 18) @ rotm((1, 0, 0), -14)
            axis = R @ V(0, -1, 0)
            B.add(torus(f"goggle_{side}", p, .034 * u, .0085 * u, brass(), "head", axis=tuple(axis), n=24, m=8))
            B.add(ellipsoid(f"lens_{side}", p, (.031 * u, .011, .031 * u), glow("#5fc8c8", .35), "head", n=20, k=7, rot=R))
        B.add(box("goggle_bridge", B.hp(0, .66, .044), (.024, .012, .012), brass(), "head"))
    elif kind == "hood":
        m_ = cloth(col)
        n = 30
        angles = np.linspace(.85, 2 * np.pi - .85, n)
        hs = [.999, .9, .7, .45, .15, -.2, -.55, -.9]

        def ring(a, off):
            return [B.hp(a, min(h, .98), off + .012 * (h < 0)) + V(0, 0, .030 * smooth(.3, 1, h)) for h in hs]
        rings = [np.array(ring(a, .040) + ring(a, .026)[::-1]) for a in angles]
        B.add(grid_part("hood", rings, m_, "head", rings[0].mean(axis=0), rings[-1].mean(axis=0),
                        fold=fold_rings(B.hz_of(-.5), .08, .004, 120)))
        brim("hood_edge", B.z(1.47), .11, .028, m_, y=.012)
    elif kind == "cap":
        scalp(B, cloth(col), lift=.040, grow=.034, name="cap", line=lambda a: .52 - .22 * smooth(1.2, 2.4, abs(a)))
        B.add(ellipsoid("cap_peak", B.hp(0, .55, .055), (.075 * u, .055 * u, .008), leather(hexmix(col, "#000000", .25)),
                        "head", n=20, k=5, rot=rotm((1, 0, 0), 14)))
    elif kind == "widebrim":
        m_ = cloth(col)
        z0 = B.hz_of(.55)
        crown("hat_crown", [z0, z0 + .05, top + .030, top + .065],
              [(half_w + .030, front + .030), (half_w + .016, front + .016), (half_w - .004, front - .004), (half_w * .6, front * .6)],
              m_, zones=[(band(2, z0, z0 + .038), cloth(c["c3"] if B.cid != "npc-dorran" else c["c1"]))], y=.006)
        n = 40
        rings = []
        for i in range(n):
            a = 2 * np.pi * i / n
            s, co = np.sin(a), -np.cos(a)
            base = V(s * (half_w + .022), co * (front + .030) + .006, z0 + .006)
            tip = V(s * (half_w + .125), co * (front + .125) + .006, z0 - .012 + .012 * s * s)
            rings.append([base + V(0, 0, .007), base * .5 + tip * .5 + V(0, 0, .010), tip, base * .5 + tip * .5 + V(0, 0, -.004),
                          base + V(0, 0, -.007)])
        B.add(grid_part("hat_brim", rings, m_, "head", wrap_k=True))
    elif kind == "tophat":
        m_ = cloth(col)
        z0 = B.hz_of(.70)
        crown("tophat", [z0, z0 + .012, z0 + .14, z0 + .152],
              [(half_w * .86, front * .86), (half_w * .80, front * .80), (half_w * .86, front * .86), (half_w * .84, front * .84)],
              m_, zones=[(band(2, z0 + .018, z0 + .048), cloth(c["c3"]))], y=.008)
        brim("tophat_brim", z0 + .006, half_w + .050, .016, m_, y=.008)
    elif kind == "captain":
        m_ = cloth(col)
        z0 = B.hz_of(.56)
        crown("captain", [z0, z0 + .052, z0 + .078, z0 + .115],
              [(half_w + .028, front + .028), (half_w + .022, front + .022), (half_w + .068, front + .060), (half_w + .052, front + .046)],
              m_, zones=[(band(2, z0, z0 + .042), cloth("#17131c")), (band(2, z0 + .040, z0 + .052), brass())], y=.006)
        B.add(ellipsoid("captain_peak", V(0, -front - .055, z0 + .012), (.080, .046, .008), leather("#17131c"), "head",
                        n=22, k=5, rot=rotm((1, 0, 0), 16)))
        B.add(ellipsoid("captain_badge", V(0, -front - .055, z0 + .068), (.022, .008, .024), brass(), "head", n=14, k=6))
    elif kind in ("bandana", "headscarf"):
        m_ = cloth(col)
        scalp(B, m_, lift=.028, grow=.028, name=kind,
              line=lambda a: .50 - .45 * smooth(.9, 2.6, abs(a)) if kind == "headscarf" else .52 - .20 * smooth(1.0, 2.6, abs(a)))
        knot = B.hp(2.45, -.05 if kind == "headscarf" else .25, .045)
        B.add(ellipsoid("knot", knot, (.028, .028, .026), m_, "head", n=12, k=7))
        for i, d in enumerate((-.035, .035)):
            B.add(tube(f"knot_tail_{i}", [knot, knot + V(d * .6, .035, -.045), knot + V(d, .05, -.10)],
                       [.016, .018, .004], m_, "head", m=8, n=8, flat=.4))
    elif kind == "flower":
        center = B.hp(1.05, .55, .040)
        for i in range(6):
            a = i * np.pi / 3
            B.add(ellipsoid(f"petal_{i}", center + V(0, np.cos(a) * .030, np.sin(a) * .030), (.012, .022, .022),
                            cloth(col), "head", n=12, k=7))
        B.add(ellipsoid("pistil", center + V(.010, -.004, 0), (.016, .018, .018), glow("#ffd26a", .4), "head", n=12, k=7))
    elif kind == "mushroom":
        z0 = B.hz_of(.56)
        dots = lambda p: ((np.sin(p[:, 0] * 58 + 1) * np.sin(p[:, 1] * 61) * np.sin(p[:, 2] * 55 + 2)) > .30) * 1.0
        crown("mushroom", [z0, z0 + .02, z0 + .075, z0 + .135, z0 + .17],
              [(half_w + .105, front + .105), (half_w + .135, front + .135), (half_w + .105, front + .105), (half_w + .035, front + .035), (.03, .03)],
              cloth(col), zones=[(dots, cloth("#f1e6c8")), (band(2, z0, z0 + .006), cloth("#d8c49a"))])
    elif kind == "starhat":
        m_ = cloth(col)
        z0 = B.hz_of(.55)
        pts = [(0, .006, z0), (0, .006, z0 + .09), (0, .03, z0 + .19), (0, .10, z0 + .245)]
        rs = spline(np.array([half_w + .026, half_w * .66, half_w * .28, .006]), 14)[:, 0]
        stars = lambda p: ((np.sin(p[:, 0] * 95) * np.sin(p[:, 2] * 83 + 1) * np.sin(p[:, 1] * 71 + 2)) > .55) * 1.0
        B.add(loft("starhat", spline(pts, 14), rs, m_, "head", n=28, cap=(.1, 1.0),
                   zones=[(stars, glow(c["c3"], .5)), (band(2, z0, z0 + .030), brass(c["c3"]))]))
        brim("star_brim", z0 + .004, half_w + .085, .014, m_)
    elif kind == "leafcrown":
        zz = B.hz_of(.56)
        B.add(torus("vine", (0, (back - front) / 2, zz), 1.0, .008, leather("#5a4a24"), "head",
                    squash=(half_w + .030, (front + back) / 2 + .030), n=36, m=8))
        for i in range(12):
            a = 2 * np.pi * (i + .5) / 12
            p = B.hp(a, .58, .040)
            R = rotm((0, 0, 1), np.degrees(a)) @ rotm((0, 1, 0), 35 if i % 2 else -35)
            B.add(ellipsoid(f"leaf_{i}", p + V(0, 0, .018), (.014, .006, .034), cloth(hexmix(col, "#1a3a10", .25 * (i % 2))),
                            "head", n=10, k=7, rot=R))


# ================================================================ back items
def back_item(B):
    c = B.c
    kind = c.get("back")
    if not kind:
        return
    z = B.z
    if kind == "cape":
        col = c.get("cape_col", c["c1"])
        top = z(1.43)
        w = B.chain("cape", [(0, .11, top), (0, .19, z(1.05)), (0, .25, z(.70)), (0, .28, z(.36))], "chest")

        def rad(zz, a):
            t = smooth(top, z(.36), zz)
            rx = B.sh + .045 + .10 * t
            return [rx, .02, .125 + .13 * t]
        shell(B, "cape", np.linspace(1.75, 2 * np.pi - 1.75, 24), np.linspace(top, z(.36), 16), rad, .008, cloth(col), w,
              zones=[(band(2, z(.36), z(.40)), cloth(c["c3"]))], fold=fold_pleats(top, z(.36), .016, 13))
        for side in (1, -1):
            B.add(ellipsoid(f"clasp_{side}", (side * B.sh * .75, -.075, z(1.42)), (.024, .012, .024), brass(), "chest", n=14, k=7))
    elif kind == "backpack":
        B.add(box("backpack", (0, .215, z(1.20)), (.30, .17, .36), leather("#6a4a2c"), "chest", n=24, k=11,
                  zones=[(band(2, z(1.25), z(1.275)), leather("#3a2618")),
                         (lambda p: (np.abs(np.abs(p[:, 0]) - .07) < .016) * 1.0, leather("#3a2618"))]))
        B.add(tube("bedroll", [(-.19, .21, z(1.41)), (0, .21, z(1.42)), (.19, .21, z(1.41))], [.055, .058, .055],
                   cloth("#a89a6a"), "chest", m=12, n=16))
        for side in (1, -1):
            B.add(tube(f"pack_strap_{side}", [(side * .10, .13, z(1.40)), (side * .115, -.105, z(1.36)), (side * .095, -.10, z(1.15))],
                       [.016, .016, .014], leather("#3a2618"), B.w_torso, m=10, n=8, flat=.5))
    elif kind == "kite":
        R = rotm((0, 1, 0), 18)
        p = V(0.02, .165, z(1.22))
        frame = leather("#7a5230")
        halves = [(c["c2"], [(0, .24), (.15, .06), (0, .06), (-.15, .06)]), ]
        n = 4
        outline = [(0, .25), (.17, .05), (0, -.27), (-.17, .05)]
        rings = []
        for s_ in (.15, .6, 1.0, .6, .15):
            y = {0: -.012, 1: -.010, 2: 0, 3: .010, 4: .012}[len(rings)]
            rings.append([p + R @ V(x * s_, y, zz * s_) for x, zz in outline])
        B.add(grid_part("kite", rings, cloth(c["c3"]), "chest", p + R @ V(0, -.013, 0), p + R @ V(0, .013, 0),
                        zones=[(lambda q: (((q - p) @ R)[:, 0] * ((q - p) @ R)[:, 2] > 0) * 1.0, cloth(c["c2"]))]))
        for a, b in (((0, .25), (0, -.27)), ((-.17, .05), (.17, .05))):
            B.add(tube(f"kite_rod_{a[0]}", [p + R @ V(a[0], .016, a[1]), p + R @ V((a[0] + b[0]) / 2, .018, (a[1] + b[1]) / 2),
                                            p + R @ V(b[0], .016, b[1])], [.006, .006, .006], frame, "chest", m=6, n=6, bake=False))
        tail = [p + R @ V(0, .005, -.27), V(.10, .24, z(.80)), V(.02, .27, z(.64)), V(.12, .28, z(.48))]
        w = B.chain("cape", tail, "chest")
        B.add(tube("kite_tail", tail, [.006, .006, .005, .004], frame, w, m=14, n=6, bake=False))
        for i, t in enumerate(tail[1:]):
            B.add(ellipsoid(f"bow_{i}", t, (.035, .012, .018), cloth(c["c2"] if i % 2 else c["c3"]), w, n=12, k=5))
    elif kind == "glider":
        hub = V(0, .14, z(1.30))
        B.add(box("glider_hub", hub, (.12, .06, .16), brass(), "chest"))
        for side, sd in ((1, "l"), (-1, "r")):
            w = B.chain(f"wing_{sd}", [hub, hub + V(side * .25, .05, .06), hub + V(side * .52, .10, .10)], "chest")
            outline = []
            for i, t in enumerate(np.linspace(0, 1, 9)):
                lead = hub + V(side * (.04 + .52 * t), .02 + .10 * t, .07 + .10 * np.sin(t * 2.2))
                trail = hub + V(side * (.03 + .44 * t), .04 + .11 * t, -.22 + .26 * t - .035 * abs(np.sin(t * np.pi * 3)))
                outline.append([lead, lead * .5 + trail * .5 + V(0, .006, 0), trail, lead * .5 + trail * .5 + V(0, -.002, 0)])
            B.add(grid_part(f"wing_{side}", outline, cloth(c["c2"]), w, np.mean(outline[0], axis=0), np.mean(outline[-1], axis=0),
                            zones=[(lambda q, t0=hub: (np.sin(np.abs(q[:, 0]) * 38) > .6) * 1.0, cloth(c["c3"]))]))
            B.add(tube(f"spar_{side}", [o[0] for o in outline[::2]], [.010, .009, .008, .006, .004], brass(), w, m=12, n=8))
    elif kind == "quiver":
        R = rotm((0, 1, 0), 32)
        p = V(.01, .165, z(1.22))
        B.add(loft("quiver", np.array([p + R @ V(0, 0, v) for v in (-.24, -.16, .12, .17)]), [.038, .046, .056, .060],
                   leather("#3a2a5a"), "chest", n=18, cap=(.4, .1), zones=[(lambda q: (np.abs(((q - p) @ R)[:, 2] - .14) < .022) * 1.0, brass())]))
        for i, dx in enumerate((-.028, .004, .032)):
            a, b = p + R @ V(dx, .004 * i, .14), p + R @ V(dx * 1.6, .01 * i, .31 + .018 * i)
            B.add(tube(f"scroll_{i}", [a, (a + b) / 2, b], [.014, .014, .015], cloth("#efe4c4"), "chest", m=8, n=10))
            B.add(torus(f"scroll_band_{i}", b - (b - a) * .15, .014, .004, brass(), "chest", axis=tuple(b - a), n=14, m=6))


# ================================================================ accessories
def accessories(B):
    c = B.c
    acc, z, u = c["acc"], B.z, B.hh / .285
    if "scarf" in acc:
        m_ = cloth(c.get("scarf_col", c["c3"]))
        for i, (zz, R, r) in enumerate(((1.488, .058, .026), (1.460, .072, .024))):
            B.add(torus(f"scarf_{i}", (0, .006, z(zz)), 1.0, r, m_, lambda p: {"chest": 1.0}, squash=(R, R * .98), n=30, m=10))
        pts = [(.035, -.075, z(1.46)), (.075, -.130, z(1.34)), (.088, -.130, z(1.20)), (.095, -.132, z(1.07))]
        w = B.chain("scarf", pts, "chest")
        path = spline(pts, 16)
        rx = spline(np.array([.026, .037, .040, .045]), 16)[:, 0]
        B.add(loft("scarf_tail", path, rx, m_, w, ry=np.full(16, .010), n=16, e=3.0, cap=(.3, .3),
                   zones=[(band(2, z(1.075), z(1.10)), cloth(c["c2"]))], fold=fold_rings([z(1.34), z(1.22)], .05, .004, 150)))
    if "sash" in acc:
        R = rotm((0, 1, 0), 38)
        B.add(torus("sash", (0, .004, z(1.24)), 1.0, .014, cloth(c["c3"]), B.w_torso, axis=tuple(R @ V(0, 0, 1)),
                    squash=(B.sh * 1.08, .125), n=44, m=8, flat=2.2))
    if "satchel" in acc:
        B.add(box("satchel", (B.R(z(.97))[0] + .055, .015, z(.93)), (.085, .19, .17), leather("#7a4a28"), "hips", n=20, k=9,
                  zones=[(band(2, z(.955), z(1.02)), leather("#5a321c"))]))
        B.add(ellipsoid("satchel_clasp", (B.R(z(.97))[0] + .100, .015, z(.955)), (.008, .018, .018), brass(), "hips", n=12, k=6))
        R = rotm((0, 1, 0), -40)
        B.add(torus("satchel_strap", (0, .004, z(1.21)), 1.0, .008, leather("#5a321c"), B.w_torso,
                    axis=tuple(R @ V(0, 0, 1)), squash=(B.sh * 1.12, .128), n=44, m=6, flat=2.4))
    if "pouches" in acc:
        rx, ry, _ = B.R(z(1.03))
        for i, a in enumerate((-.75, .75) if "satchel" not in acc else (-.75, -1.25)):
            p = (rx * 1.12 * np.sin(a), -ry * 1.18 * np.cos(a), z(.995))
            B.add(box(f"pouch_{i}", p, (.062, .048, .075), leather("#5a3a22"), "hips", rot=rotm((0, 0, 1), np.degrees(a))))
            B.add(box(f"flap_{i}", (p[0] * 1.03, p[1] * 1.03, p[2] + .025), (.066, .054, .028), leather("#7a5232"), "hips",
                      rot=rotm((0, 0, 1), np.degrees(a))))
    if "earring" in acc:
        for side in (1, -1):
            w = B.prof(-.28)[0]
            B.add(torus(f"earring_{side}", (side * (w + .010), .008, B.hz_of(-.34)), .016 * u, .0032, brass("#f0c050"),
                        "head", axis=(1, 0, 0), n=16, m=6))
    if "mustache" in acc:
        m_ = mat(mix(c.get("brow", c["hair"]), rgb("#000000"), .05), .6, kind="hair")
        for side in (1, -1):
            pts = [B.hp(side * .02, -.44, .014), B.hp(side * .22, -.47, .016), B.hp(side * .42, -.55, .012)]
            B.add(tube(f"mustache_{side}", pts, [.012 * u, .010 * u, .002], m_, "head", m=9, n=8, flat=.7))
    if "beard" in acc:
        m_ = mat(c.get("beard_col", c["hair"]), .55, aniso=.6, kind="hair")
        for i, (a, h0, L, r) in enumerate([(0, -.72, .13, .052), (.38, -.70, .10, .045), (-.38, -.70, .10, .045),
                                           (.75, -.60, .075, .036), (-.75, -.60, .075, .036), (1.05, -.42, .05, .028), (-1.05, -.42, .05, .028)]):
            root = B.hp(a, h0, .006)
            B.add(tube(f"beard_{i}", [root, root + V(0, -.028, -L * .45 * u), root + V(-np.sin(a) * .015, -.012, -L * u)],
                       [r * .8 * u, r * u, .003], m_, "head", m=9, n=10, flat=.6, fold=strands))
        for side in (1, -1):
            pts = [B.hp(side * .02, -.43, .016), B.hp(side * .25, -.47, .022), B.hp(side * .5, -.64, .016)]
            B.add(tube(f"stache_{side}", pts, [.015 * u, .014 * u, .002], m_, "head", m=9, n=8, flat=.75, fold=strands))
    if "glasses" in acc:
        he = -.065
        wx = B.prof(he)[0]
        yy = B.face_y(.45 * wx, he, .022)
        for side in (1, -1):
            B.add(torus(f"glass_{side}", (side * .45 * wx, yy, B.hz_of(he)), .032 * u, .0034, brass(), "head",
                        axis=(0, 1, 0), n=28, m=6))
            B.add(tube(f"temple_{side}", [(side * (.45 * wx + .032 * u), yy, B.hz_of(he)), (side * (wx + .012), yy + .05, B.hz_of(he) + .004),
                                          (side * (wx + .008), .012, B.hz_of(he) - .004)], [.003, .003, .003], brass(), "head", m=8, n=6, bake=False))
        B.add(tube("glass_bridge", [(-.012, yy, B.hz_of(he + .06)), (0, yy - .006, B.hz_of(he + .09)), (.012, yy, B.hz_of(he + .06))],
                   [.003, .003, .003], brass(), "head", m=6, n=6, bake=False))
    if "pigtails" in acc:
        for side, sd in ((1, "l"), (-1, "r")):
            root = B.hp(side * 2.05, .02, .030)
            pts = [root, root + V(side * .085, .02, -.04), root + V(side * .10, .01, -.16), root + V(side * .085, -.01, -.27)]
            w = B.chain(f"tail_{sd}", pts, "head")
            lock(B, f"pigtail_{side}", pts, .044 * u, weight=w, flat=.8, m=14)
            B.add(torus(f"tie_{side}", root + V(side * .016, 0, -.006), .030, .009, cloth(c["c3"]), w, axis=(side, 0, -.4), n=18, m=8))
    if "ponytail" in acc:
        root = B.hp(np.pi, .45, .035)
        pts = [root, root + V(0, .10, .01), root + V(0, .13, -.14), root + V(0, .09, -.30)]
        w = B.chain("tail", pts, "head")
        lock(B, "ponytail", pts, .055 * u, weight=w, flat=.75, m=14)
        ribbon(B, "pony_card", [p + V(0, .03, 0) for p in pts], [.05, .075, .065, .012], (0, 1, .3), w, m=10)
        B.add(torus("pony_tie", root + V(0, .025, .004), .030, .011, cloth(c["c3"]), "head", axis=(0, 1, 0), n=18, m=8))
    if "topknot" in acc:
        B.add(ellipsoid("topknot", (0, .035, B.hz_of(1.0) + .035), (.046, .046, .042), B.hair, "head", n=16, k=10,
                        fold=lambda p: .002 * np.sin(p[:, 0] * 300 + p[:, 2] * 200)))
        B.add(torus("topknot_tie", (0, .03, B.hz_of(1.0) + .006), .030, .007, cloth(c["c3"]), "head", n=18, m=6))
    if "buns" in acc:
        for side in (1, -1):
            p = B.hp(side * 1.9, .72, .048)
            B.add(ellipsoid(f"bun_{side}", p, (.052 * u, .052 * u, .050 * u), B.hair, "head", n=18, k=11,
                            fold=lambda q: .0025 * np.sin(q[:, 0] * 260 + q[:, 2] * 240)))
    if "braid" in acc:
        pts = spline([B.hp(2.35, -.25, .025), (.125, .02, B.chin), (.125, -.08, B.z(1.38)), (.115, -.13, B.z(1.20))], 11)
        w = B.chain("tail", [pts[0], pts[3], pts[6], pts[10]], "head")
        for i, p in enumerate(pts):
            r = .030 - i * .0018
            B.add(ellipsoid(f"braid_{i}", p, (r, r * .85, r * .95), B.hair, w, n=10, k=7,
                            rot=rotm((0, 1, 0), 28 if i % 2 else -28), fold=lambda q: .0018 * np.sin(q[:, 2] * 520)))
        B.add(ellipsoid("braid_tie", pts[-1] + V(0, 0, -.022), (.020, .018, .012), cloth(c["c3"]), w, n=12, k=5))


# ================================================================ props (held in the right hand)
def props(B):
    c = B.c
    kind = c.get("prop")
    if not kind:
        return
    S, E, W, H, d = B.arm["r"]
    grip = W + d * .058 + V(.008, -.018, 0)
    R = rotm((0, 1, 0), 30)  # cancels the relaxed-arm rotation applied at runtime, so the prop stands upright

    def P(x, y, zz):
        return grip + R @ V(x, y, zz)

    hand = "hand_r"
    wood = leather("#7a5230")

    def rod(name, a, b, r, m_, **kw):
        a, b = P(*a), P(*b)
        return B.add(tube(name, [a, (a + b) / 2, b], [r, r, r], m_, hand, m=8, n=10, **kw))

    if kind == "wrench":
        rod("wrench_handle", (0, -.01, -.08), (0, -.01, .12), .011, steel())
        B.add(torus("wrench_head", P(0, -.01, .148), .024, .010, steel(), hand, axis=tuple(R @ V(0, 1, 0)), n=20, m=8))
    elif kind == "staff":
        rod("staff", (0, -.01, -.72), (0, -.01, .62), .014, steel(c.get("staff_col", "#9aa4b6")))
        for i, zz in enumerate((-.70, .52, .60)):
            B.add(torus(f"staff_ring_{i}", P(0, -.01, zz), .018, .007, brass(), hand, axis=tuple(R @ V(0, 0, 1)), n=16, m=6))
        B.add(ellipsoid("staff_orb", P(0, -.01, .69), (.050, .050, .050), glow(c.get("orb", "#ff9a5a"), 1.4), hand, n=18, k=11))
        B.add(torus("staff_halo", P(0, -.01, .69), .064, .006, brass(), hand, axis=tuple(R @ V(0, 1, 0)), n=28, m=6))
    elif kind == "broom":
        rod("broom_handle", (0, -.02, -.55), (0, -.02, .55), .013, wood)
        B.add(loft("broom_head", np.array([P(0, -.02, v) for v in (-.52, -.60, -.78)]), [.022, .050, .085], cloth("#c9a85a"), hand,
                   ry=[.022, .036, .045], n=20, e=3.0, cap=(.3, .15), fold=lambda p: .004 * np.sin(p[:, 0] * 340)))
        B.add(torus("broom_band", P(0, -.02, -.585), 1.0, .008, leather("#5a3a22"), hand, axis=tuple(R @ V(0, 0, 1)),
                    squash=(.048, .038), n=20, m=6))
    elif kind == "hammer":
        rod("hammer_handle", (0, -.01, -.10), (0, -.01, .22), .013, wood)
        B.add(box("hammer_head", P(0, -.01, .235), (.15, .062, .062), steel("#6a6a78"), hand, rot=R))
    elif kind == "paddle":
        rod("paddle_shaft", (0, -.02, -.50), (0, -.02, .56), .013, wood)
        B.add(ellipsoid("paddle_blade", P(0, -.02, -.66), (.062, .013, .17), wood, hand, n=20, k=11, rot=R))
    elif kind == "spyglass":
        for i, (a, b, r) in enumerate(((-.07, .02, .018), (.02, .09, .022), (.09, .15, .027))):
            rod(f"spy_{i}", (0, -.02, a), (0, -.02, b), r, brass())
            B.add(torus(f"spy_ring_{i}", P(0, -.02, b), r, .005, leather("#3a2418"), hand, axis=tuple(R @ V(0, 0, 1)), n=16, m=6))
        B.add(ellipsoid("spy_lens", P(0, -.02, .15), (.022, .022, .006), glow("#8fd8e8", .4), hand, n=16, k=5, rot=R))
    elif kind == "lantern":
        rod("lantern_handle", (0, -.02, -.01), (0, -.02, -.07), .004, brass())
        B.add(ellipsoid("lantern_glass", P(0, -.02, -.14), (.048, .048, .056), glow("#ffd060", 1.6), hand, n=16, k=9, rot=R))
        for i, zz in enumerate((-.085, -.195)):
            B.add(box(f"lantern_cap_{i}", P(0, -.02, zz), (.088, .088, .022), brass(), hand, rot=R))
        for i in range(4):
            a = np.pi / 4 + i * np.pi / 2
            rod(f"lantern_rib_{i}", (np.cos(a) * .046, -.02 + np.sin(a) * .046, -.19), (np.cos(a) * .046, -.02 + np.sin(a) * .046, -.09), .0045, brass(), bake=False)
    elif kind == "ledger":
        B.add(box("ledger", P(.012, -.045, .015), (.035, .135, .185), leather("#5a2a32"), hand, rot=R))
        B.add(box("pages", P(.012, -.052, .015), (.028, .130, .170), cloth("#efe6cc"), hand, rot=R))
        B.add(box("ledger_band", P(.012, -.047, .045), (.040, .139, .022), brass(), hand, rot=R))
    elif kind == "basket":
        base = P(0, -.02, -.17)
        B.add(loft("basket", np.array([base + V(0, 0, v) for v in (-.06, -.02, .045)]), [.070, .095, .108], leather("#b98a4a"), hand,
                   ry=[.055, .075, .086], n=24, cap=(.15, .08),
                   zones=[(lambda p: (np.sin(p[:, 2] * 420) * np.sin(np.arctan2(p[:, 0] - base[0], p[:, 1] - base[1]) * 26) > .2) * 1.0, leather("#8a5a2c"))]))
        B.add(torus("basket_handle", base + V(0, 0, .055), .100, .009, leather("#8a5a2c"), hand, axis=(0, 1, 0), n=28, m=6))
        for i, (x, y) in enumerate(((-.04, -.02), (.035, .015), (.0, .035), (.05, -.035), (-.035, .03))):
            B.add(ellipsoid(f"goods_{i}", base + V(x, y, .058 + .006 * (i % 2)), (.032, .032, .030), cloth(c.get("goods", c["c3"])), hand, n=12, k=8))
    elif kind == "net":
        rod("net_pole", (0, -.03, -.45), (0, -.03, .42), .012, wood)
        B.add(torus("net_hoop", P(0, -.03, .56), .13, .010, brass(), hand, axis=tuple(R @ V(0, 1, 0)), n=32, m=8))
        for i, t in enumerate(np.linspace(-.09, .09, 4)):
            h = np.sqrt(.13 ** 2 - t * t)
            B.add(tube(f"net_v{i}", [P(t, -.03, .56 - h), P(t * 1.1, .03, .56), P(t, -.03, .56 + h)], [.003] * 3, cloth("#d8d2bc"), hand, m=9, n=5, bake=False))
            B.add(tube(f"net_h{i}", [P(-h, -.03, .56 + t), P(0, .035, .56 + t * 1.1), P(h, -.03, .56 + t)], [.003] * 3, cloth("#d8d2bc"), hand, m=9, n=5, bake=False))
    elif kind == "bell":
        rod("bell_handle", (0, -.02, -.02), (0, -.02, -.08), .008, wood)
        B.add(loft("bell", np.array([P(0, -.02, v) for v in (-.07, -.095, -.135, -.175)]), [.012, .036, .044, .064], glow("#9af0e0", .8), hand,
                   n=24, cap=(.5, .15)))
        B.add(ellipsoid("clapper", P(0, -.02, -.19), (.014, .014, .014), brass(), hand, n=10, k=7))
    elif kind == "astrolabe":
        center = P(0, -.03, -.13)
        for i, axis in enumerate(((0, 1, 0), (1, 1, 0), (0, .3, 1))):
            B.add(torus(f"astro_{i}", center, .085 - i * .012, .0065, brass(c["c3"]), hand, axis=axis, n=32, m=8))
        B.add(ellipsoid("astro_core", center, (.022, .022, .022), glow("#a89aff", 1.2), hand, n=14, k=9))
        rod("astro_chain", (0, -.02, 0), (0, -.03, -.045), .004, brass())
    elif kind == "paperlanterns":
        rod("pole", (0, -.03, -.20), (0, -.03, .55), .010, wood)
        tip = P(0, -.03, .55)
        rod("arm_bar", (0, -.03, .53), (-.16, -.03, .53), .008, wood)
        for i, (x, col, dz) in enumerate(((-.03, "#ff9a4a", -.11), (-.15, "#ff6a8a", -.19))):
            p = P(x, -.03, .53 + dz)
            B.add(ellipsoid(f"paper_{i}", p, (.056, .056, .066), glow(col, 1.0), hand, n=20, k=11,
                            fold=lambda q: .002 * np.sin(q[:, 2] * 420)))
            for s_ in (1, -1):
                B.add(box(f"paper_cap_{i}_{s_}", p + V(0, 0, .066 * s_), (.044, .044, .016), leather("#3a2030"), hand))
            B.add(tube(f"paper_cord_{i}", [p + V(0, 0, .07), (p + P(x, -.03, .53)) / 2 + V(0, 0, .02), P(x, -.03, .53)], [.0025] * 3,
                       leather("#3a2030"), hand, m=6, n=5, bake=False))


def hip_kit(B):
    """Hinel's brass hip lantern and strapped notebook."""
    z = B.z
    rx, ry, _ = B.R(z(1.0))
    lx, ly = -rx - .030, -.085
    w = B.chain("lantern", [(lx, ly, z(1.02)), (lx - .012, ly - .012, z(.84))], "hips")
    B.add(torus("hl_loop", (lx, ly, z(1.015)), .016, .004, brass(), "hips", axis=(1, 0, 0), n=14, m=6))
    B.add(ellipsoid("hl_glass", (lx, ly, z(.915)), (.034, .034, .046), glow("#ffd24a", 1.8), w, n=14, k=9))
    for i, zz in enumerate((.965, .865)):
        B.add(box(f"hl_cap_{i}", (lx, ly, z(zz)), (.064, .064, .018), brass(), w))
    B.add(box("notebook", (rx + .022, -.085, z(.96)), (.034, .11, .15), leather("#6a3a24"), "hips", rot=rotm((0, 0, 1), 28)))
    B.add(box("notebook_band", (rx + .024, -.085, z(.975)), (.040, .114, .020), brass(), "hips", rot=rotm((0, 0, 1), 28)))


def build_human(B):
    c = B.c
    outfit(B)
    B.head_mesh()
    B.face()
    hair(B)
    hat(B)
    accessories(B)
    if "pauldrons" in c["acc"]:
        pauldrons(B)
    back_item(B)
    props(B)
    if B.cid == "mc":
        hip_kit(B)
