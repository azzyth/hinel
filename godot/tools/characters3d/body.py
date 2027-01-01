"""Humanoid builder: A-pose bind, joint edge loops, shells for clothing, strand locks plus alpha cards."""
import numpy as np

from geo import (V, box, ellipsoid, grid_part, loft, norm, rotm, smooth, spline, torus, tube, sgn_pow)


def rgb(h):
    return np.array([int(h[i:i + 2], 16) / 255 for i in (1, 3, 5)])


def mix(a, b, t):
    a = rgb(a) if isinstance(a, str) else a
    b = rgb(b) if isinstance(b, str) else b
    return a * (1 - t) + b * t


def mat(color, rough=0.8, metal=0.0, sss=0.0, aniso=0.0, emis=0.0, grain=0.035, kind="cloth"):
    return dict(color=rgb(color) if isinstance(color, str) else color, rough=rough, metal=metal,
                sss=sss, aniso=aniso, emis=emis, grain=grain, kind=kind)


def cloth(c):
    return mat(c, 0.86)


def leather(c):
    return mat(c, 0.55, grain=0.06, kind="leather")


def brass(c="#d2a044"):
    return mat(c, 0.32, metal=0.9, aniso=0.7, grain=0.05, kind="metal")


def steel(c="#9aa4b6"):
    return mat(c, 0.38, metal=0.85, aniso=0.6, grain=0.05, kind="metal")


def skin(c):
    return mat(c, 0.52, sss=0.75, grain=0.015, kind="skin")


def hairm(c):
    return mat(c, 0.42, aniso=0.9, grain=0.05, kind="hair")


def glow(c, e=1.0):
    return mat(c, 0.3, emis=e, grain=0.0, kind="glow")


# ---------------------------------------------------------------- folds (high-poly only, baked to normals)
def fold_rings(zc, spread, amp, freq=190.0):
    def f(p):
        z = p[:, 2]
        wob = np.sin(p[:, 0] * 61 + p[:, 1] * 47) * 1.6
        g = sum(np.exp(-((z - c) / spread) ** 2) for c in np.atleast_1d(zc))
        return amp * np.sin(z * freq + wob) * g
    return f


def fold_pleats(z_top, z_bot, amp, n=15):
    def f(p):
        a = np.arctan2(p[:, 0], -p[:, 1])
        t = smooth(z_top, z_bot, p[:, 2])
        return amp * t * np.sin(a * n + np.sin(p[:, 2] * 23) * 0.8)
    return f


class Body:
    def __init__(self, cid, c):
        self.cid, self.c = cid, c
        s = self.s = c["scale"]
        self.bulk = c["sw"] / 29.0
        self.sh = 0.180 * (c["sw"] / 29.0) ** 0.9 * s ** 0.5
        self.hw = 0.100 * c["hw"] / 19.0 * s ** 0.5
        self.armw, self.legw = c.get("armw", 1.0), c.get("legw", 1.0)
        self.hh = 0.285 * c.get("head_s", 1.05) * s ** 0.55
        self.chin = 1.505 * s
        self.hz = self.chin + self.hh * 0.5
        self.skin = skin(c["skin"])
        self.hair = hairm(c["hair"])
        self.parts, self.bones = [], {}
        self.outfit = c["outfit"]
        self._skeleton()

    def add(self, p):
        self.parts.append(p)
        return p

    def z(self, v):
        return v * self.s

    # ------------------------------------------------------------ skeleton
    def bone(self, name, head, tail, parent):
        self.bones[name] = (np.array(head, float), np.array(tail, float), parent)

    def _skeleton(self):
        z = self.z
        self.bone("root", (0, 0, 0), (0, 0, 0.1), None)
        self.bone("hips", (0, 0, z(.95)), (0, 0, z(1.06)), "root")
        self.bone("spine", (0, 0, z(1.06)), (0, 0, z(1.23)), "hips")
        self.bone("chest", (0, 0, z(1.23)), (0, 0, z(1.46)), "spine")
        self.bone("neck", (0, 0, z(1.46)), (0, 0, self.chin + 0.035), "chest")
        self.bone("head", (0, 0, self.chin + 0.035), (0, 0, self.chin + self.hh), "neck")
        ang = np.radians(40)
        self.arm = {}
        for side, x in (("l", 1), ("r", -1)):
            S = V(x * self.sh, 0, z(1.405))
            d = V(x * np.sin(ang), 0, -np.cos(ang))
            E = S + d * z(.265)
            W = E + d * z(.245)
            H = W + d * 0.10
            self.arm[side] = (S, E, W, H, d)
            self.bone(f"shoulder_{side}", (x * 0.03, 0, z(1.42)), S, "chest")
            self.bone(f"upper_arm_{side}", S, E, f"shoulder_{side}")
            self.bone(f"upper_twist_{side}", S * .45 + E * .55, E, f"upper_arm_{side}")
            self.bone(f"forearm_{side}", E, W, f"upper_arm_{side}")
            self.bone(f"forearm_twist_{side}", E * .45 + W * .55, W, f"forearm_{side}")
            self.bone(f"hand_{side}", W, H, f"forearm_{side}")
            lx = x * self.hw * 0.92
            self.bone(f"thigh_{side}", (lx, 0, z(.93)), (lx, -0.012, z(.51)), "hips")
            self.bone(f"shin_{side}", (lx, -0.012, z(.51)), (lx, 0.004, z(.095)), f"thigh_{side}")
            self.bone(f"foot_{side}", (lx, 0.004, z(.095)), (lx, -0.11, z(.03)), f"shin_{side}")

    def chain(self, name, pts, parent):
        """Spring-bone chain through pts; returns a weight function for parts that hang on it."""
        pts = [np.array(p, float) for p in pts]
        prev = parent
        names = []
        for i in range(len(pts) - 1):
            n = f"{name}_{i + 1}"
            if n not in self.bones:
                self.bone(n, pts[i], pts[i + 1], prev)
            prev = n
            names.append(n)

        def w(p):
            best, bs = 1e9, 0.0
            for i in range(len(pts) - 1):
                a, b = pts[i], pts[i + 1]
                t = np.clip(np.dot(p - a, b - a) / np.dot(b - a, b - a), 0, 1)
                d = np.linalg.norm(p - (a + (b - a) * t))
                if d < best:
                    best, bs = d, i + t
            out = {}
            base = 1.0 - smooth(0.0, 0.8, bs)
            out[parent] = base
            for i, n in enumerate(names):
                out[n] = max(0.0, 1.0 - abs(bs - (i + 0.8)) / 1.0) * (1 - base)
            if sum(out.values()) <= 0:
                out[names[-1]] = 1.0
            return out
        return w

    # ------------------------------------------------------------ weights
    def w_torso(self, p):
        z, s = p[2] / self.s, self.s
        spine = smooth(1.02, 1.13, z)
        chest = smooth(1.17, 1.30, z)
        out = {"hips": 1 - spine, "spine": spine * (1 - chest), "chest": chest}
        side = "l" if p[0] > 0 else "r"
        sh = smooth(self.sh * 0.55, self.sh * 1.05, abs(p[0])) * smooth(1.28, 1.40, z) * 0.6
        if sh > 0:
            out = {k: v * (1 - sh) for k, v in out.items()}
            out[f"shoulder_{side}"] = sh
        low = smooth(0.97, 0.86, z) * smooth(0.01, self.hw, abs(p[0])) * 0.65
        if low > 0:
            out = {k: v * (1 - low) for k, v in out.items()}
            out[f"thigh_{side}"] = low
        return out

    def w_leg(self, side):
        def f(p):
            z = p[2] / self.s
            hip = smooth(0.86, 0.97, z) * 0.8
            shin = smooth(0.56, 0.46, z)
            foot = smooth(0.125, 0.075, z)
            return {"hips": hip, f"thigh_{side}": (1 - hip) * (1 - shin),
                    f"shin_{side}": (1 - hip) * shin * (1 - foot), f"foot_{side}": (1 - hip) * shin * foot}
        return f

    def w_arm(self, side):
        S, E, W, H, d = self.arm[side]
        lu, lf = np.linalg.norm(E - S), np.linalg.norm(W - E)

        def f(p):
            t = float(np.dot(p - S, d))
            chest = smooth(0.06, -0.03, t) * 0.7
            elbow = smooth(lu - 0.055, lu + 0.055, t)
            hand = smooth(lu + lf - 0.025, lu + lf + 0.02, t)
            ut = smooth(lu * 0.35, lu * 0.8, t) * (1 - elbow)
            ft = smooth(lu + lf * 0.35, lu + lf * 0.8, t) * (1 - hand)
            up = (1 - chest) * (1 - elbow)
            fore = (1 - chest) * elbow * (1 - hand)
            return {"chest": chest, f"upper_arm_{side}": up * (1 - ut), f"upper_twist_{side}": up * ut,
                    f"forearm_{side}": fore * (1 - ft), f"forearm_twist_{side}": fore * ft,
                    f"hand_{side}": (1 - chest) * hand}
        return f

    # ------------------------------------------------------------ torso
    def torso_table(self):
        z, hw, sh, b = self.z, self.hw, self.sh, self.bulk ** 0.6
        rows = [  # z, half width, front depth, back depth
            (z(.865), hw * .62, .050 * b, .062 * b), (z(.90), hw * .98, .072 * b, .090 * b),
            (z(.965), hw * 1.17, .082 * b, .098 * b), (z(1.05), hw * 1.08, .079 * b, .081 * b),
            (z(1.14), hw * 1.12, .086 * b, .082 * b), (z(1.25), sh * .76, .103 * b, .092 * b),
            (z(1.33), sh * .84, .108 * b, .098 * b), (z(1.405), sh * .99, .088 * b, .090 * b),
            (z(1.455), sh * .73, .068 * b, .072 * b), (z(1.495), .052, .048, .056)]
        return np.array(rows)

    def R(self, z):
        t = self.torso_table()
        return [float(np.interp(z, t[:, 0], t[:, i])) for i in (1, 2, 3)]

    def torso(self, base, zones, fold=None):
        t = spline(self.torso_table(), 28)
        path = np.stack([np.zeros(28), np.zeros(28), t[:, 0]], axis=1)
        fold = fold or fold_rings([self.z(1.07), self.z(1.31)], 0.035, 0.0035)
        trousers = mat(rgb(self.c["pants"]), .8, kind="cloth")
        zones = list(zones) + [(lambda p, cut=self.z(1.015): smooth(cut + .008, cut - .008, p[:, 2]), trousers)]
        return self.add(loft("torso", path, t[:, 1], base, self.w_torso, ry=t[:, 2], ryb=t[:, 3], n=32,
                             e=2.35, cap=(0.4, 0.3), zones=zones, fold=fold, density=1.15))

    # ------------------------------------------------------------ limbs
    def legs(self, pants, boots, boot_top=0.31):
        z = self.z
        for side, x in (("l", 1), ("r", -1)):
            lx = x * self.hw * 0.92
            ctrl = [(z(.965), .083), (z(.85), .080), (z(.72), .068), (z(.60), .055), (z(.545), .053),
                    (z(.51), .054), (z(.475), .052), (z(.40), .058), (z(.30), .050), (z(.18), .039), (z(.09), .037)]
            zs = np.array([k[0] for k in ctrl])
            r = np.array([k[1] for k in ctrl]) * self.legw
            r = np.where(zs < z(boot_top) - .02, np.minimum(r, .045 * self.legw), r)
            ys = np.interp(zs[::-1], [z(.09), z(.51), z(.93)], [0.004, -0.012, 0.0])[::-1]
            path = np.stack([np.full(len(zs), lx), ys, zs], axis=1)
            self.add(loft(f"leg_{side}", path, r, pants, self.w_leg(side), n=16,
                          fold=fold_rings([z(.51), z(.34), z(.88)], 0.03, 0.0032), zones=[]))
            bz = np.array([z(boot_top), z(boot_top) * .75, z(.14), z(.085), z(.05)])
            br = np.array([.065, .061, .052, .054, .050]) * self.legw
            bp = np.stack([np.full(5, lx), np.interp(bz, [z(.09), z(.51), z(.93)], [0.004, -0.012, 0.0]), bz], axis=1)
            self.add(loft(f"boot_{side}", bp, br, boots, self.w_leg(side), n=14, cap=(0.15, 0.4),
                          fold=fold_rings(z(.12), 0.025, 0.0028, 300)))
            self.add(torus(f"boot_cuff_{side}", (lx, float(np.interp(z(boot_top), [z(.09), z(.51), z(.93)], [0.004, -0.012, 0.0])), z(boot_top) - .008), .065 * self.legw, .011,
                           leather(mix(boots["color"], rgb("#000000"), .25)), self.w_leg(side), n=18, m=8))
            fp = np.array([(lx, .052, .052), (lx, .02, .058), (lx, -.05, .045), (lx, -.115, .034), (lx, -.14, .03)])
            self.add(loft(f"foot_{side}", fp, [.034, .052, .052, .044, .024], boots, f"foot_{side}",
                          ry=[.03, .045, .035, .026, .014], ryb=[.028, .034, .028, .022, .012], e=2.6,
                          n=14, front=V(0, 0, 1)))
            self.add(box(f"sole_{side}", (lx, -0.045, 0.012), (0.112 * self.legw, 0.215, 0.026),
                         leather("#1c1416"), f"foot_{side}"))

    def arms(self, sleeve, bare_from=None, glove=None, wide=0.0, cuff=None):
        """bare_from: None (long sleeve) or 'elbow' (rolled sleeve, skin forearm)."""
        for side, x in (("l", 1), ("r", -1)):
            S, E, W, H, d = self.arm[side]
            lu, lf = np.linalg.norm(E - S), np.linalg.norm(W - E)
            total = lu + lf
            ts = np.array([-.035, 0, .06, .14, lu - .04, lu, lu + .04, lu + lf * .45, total - .04, total])
            rr = np.array([.034, .048, .047, .045, .041, .042, .042, .043, .031 + wide * .6, .029 + wide])
            rr[:8] *= self.armw
            rr[8:] *= self.armw ** 0.5
            path = S[None, :] + d[None, :] * ts[:, None]
            cut = 7 if bare_from is None else 5
            self.add(loft(f"arm_{side}", path if bare_from is None else path[:cut + 1],
                          rr if bare_from is None else rr[:cut + 1], sleeve, self.w_arm(side), n=16,
                          fold=fold_rings([(S + d * lu)[2], (S + d * .07)[2]], 0.035, 0.003)))
            if bare_from is not None:
                p2 = S[None, :] + d[None, :] * np.array([lu, lu + .05, lu + lf * .45, total - .03, total])[:, None]
                self.add(loft(f"forearm_skin_{side}", p2, np.array([.035, .038, .036, .027, .026]) * self.armw,
                              self.skin, self.w_arm(side), n=14))
                self.add(torus(f"roll_{side}", E + d * .005, .040 * self.armw, .010, sleeve, self.w_arm(side),
                               axis=tuple(d), n=18, m=8))
            elif cuff is not None:
                self.add(torus(f"cuff_{side}", W - d * .015, (.031 + wide) * self.armw ** .5, .007, cuff,
                               self.w_arm(side), axis=tuple(d), n=18, m=6))
            self.add(ellipsoid(f"shoulder_{side}", S + V(-x * .012, 0, -.006), (.046 * self.armw,) * 3, sleeve,
                               self.w_arm(side), n=14, k=8))
            hm = leather(glove) if glove else self.skin
            wb = f"hand_{side}"
            palm = np.array([W - d * .012, W + d * .022, W + d * .055, W + d * .07])
            self.add(loft(f"palm_{side}", palm, [.019, .019, .016, .012], hm, self.w_arm(side),
                          ry=[.024, .034, .033, .027], n=12, e=2.5))
            across = norm(np.cross(d, V(x, 0, 0.0)))
            if across[1] < 0:
                across = -across
            inward = V(-x, 0, 0)
            root = W + d * .064
            self.add(loft(f"mitt_{side}", np.array([root, root + d * .03 + inward * .005, root + d * .052 + inward * .017]),
                          [.014, .013, .009], hm, wb, ry=[.030, .029, .020], n=12, e=2.4, bake=False))
            troot = W + d * .018 - across * .026
            self.add(tube(f"thumb_{side}", [troot, troot + d * .026 - across * .016 + inward * .006,
                                            troot + d * .05 - across * .02 + inward * .016],
                          [.012, .010, .0075], hm, wb, m=6, n=8, bake=False))

    # ------------------------------------------------------------ head
    PROFILE = np.array([  # h, width, front, back, exponent
        (-1.0, .14, .70, .12, 2.0), (-.85, .40, .88, .34, 2.1), (-.62, .66, .91, .56, 2.2),
        (-.35, .84, .91, .82, 2.3), (-.05, .93, .92, .96, 2.3), (.30, .99, .95, 1.0, 2.2),
        (.62, .91, .87, .95, 2.1), (.85, .66, .65, .74, 2.0), (1.0, .10, .10, .12, 2.0)])

    def prof(self, h):
        t = self.PROFILE
        w, f, b, e = (float(np.interp(h, t[:, 0], t[:, i])) for i in (1, 2, 3, 4))
        face = self.c.get("face", "")
        jaw = np.exp(-((h + .62) / .22) ** 2)
        if face == "square":
            w *= 1 + .18 * jaw
        elif face == "round":
            w *= 1 + .07 * np.exp(-((h + .4) / .35) ** 2)
        elif face == "long":
            w *= 1 - .05 * jaw
        elif face == "soft":
            w *= 1 - .04 * jaw
        return w * .41 * self.hh, f * .44 * self.hh, b * .50 * self.hh, e

    def hz_of(self, h):
        long_face = 1.05 if self.c.get("face") == "long" and h < 0 else 1.0
        return self.hz + h * self.hh * .5 * long_face

    def feat(self, x, h):
        hh = self.hh
        nose = -.052 * hh * np.exp(-(x / (.045 * hh)) ** 2 - ((h + .29) / .085) ** 2)
        bridge = -.014 * hh * np.exp(-(x / (.035 * hh)) ** 2 - ((h + .12) / .14) ** 2)
        wx = self.prof(-.06)[0]
        socket = .020 * hh * np.exp(-((abs(x) - .43 * wx) / (.11 * hh)) ** 2 - ((h + .06) / .16) ** 2)
        brow = -.006 * hh * np.exp(-((h - .16) / .07) ** 2 - (x / (.30 * hh)) ** 2)
        chin = -.012 * hh * np.exp(-(x / (.08 * hh)) ** 2 - ((h + .86) / .09) ** 2)
        return nose + bridge + socket + brow + chin

    def face_y(self, x, h, off=0.0):
        w, f, b, e = self.prof(h)
        q = min(abs(x) / w, .96)
        return -f * (1 - q ** e) ** (1 / e) + self.feat(x, h) - off

    def hp(self, a, h, off=0.0):
        """Point on the head at angle a (0 = face, +pi/2 = character's left)."""
        w, f, b, e = self.prof(min(.985, h))
        s, c = sgn_pow(np.sin(a), 2 / e), sgn_pow(np.cos(a), 2 / e)
        p = V(s * w, -c * (f if c >= 0 else b), self.hz_of(h))
        if c > 0:
            p[1] += self.feat(p[0], h) * min(1.0, c * 2)
        if off:
            out = norm(V(np.sin(a), -np.cos(a), max(0.0, h - .3) * 1.6))
            p = p + out * off
        return p

    def head_mesh(self):
        hs = [-.97, -.9, -.82, -.73, -.66, -.6, -.55, -.50, -.45, -.40, -.35, -.31, -.27, -.22, -.16, -.10,
              -.04, .02, .08, .15, .23, .33, .45, .57, .69, .79, .88, .94, .98]
        hs = [-.97, -.86, -.73, -.62, -.54, -.47, -.40, -.31, -.20, -.08, .04, .17, .33, .52, .70, .86, .98]
        n = 28
        th = -np.pi + 2 * np.pi * np.arange(n) / n
        angles = th - .38 * np.sin(th)
        rings = np.array([[self.hp(a, h) for a in angles] for h in hs])
        zones = []
        if "freckles" in self.c["acc"]:
            zones.append((self.freckle_mask, mat(mix(self.c["skin"], "#8a4a2a", .45), .55, sss=.6, kind="skin")))
        wx = self.prof(-.35)[0]
        zones.insert(0, (lambda p: .45 * np.exp(-((np.abs(p[:, 0]) - .55 * wx) / (.06 * self.hh * 3.4)) ** 2
                                                - ((p[:, 2] - self.hz_of(-.34)) / (.022 * self.hh * 4)) ** 2)
                         * (p[:, 1] < 0), mat("#e8807a", .5, sss=.8, kind="skin")))
        head = grid_part("head", rings, self.skin, "head", V(0, -self.prof(-1)[1] * .6, self.hz_of(-1)),
                         V(0, 0, self.hz_of(1.0)), zones=zones, density=1.9)
        d = np.zeros_like(head.verts)
        for i, p in enumerate(head.verts):
            h = (p[2] - self.hz) / (self.hh * .5)
            if h < -.6 and p[1] < 0:
                d[i, 2] = -.055 * self.hh * smooth(-.6, -.8, h) * smooth(0, -.03, p[1])
        head.shapes["jawOpen"] = d
        self.add(head)
        for x in (1, -1):
            w = self.prof(-.1)[0]
            self.add(ellipsoid(f"ear_{x}", (x * w * .99, .012, self.hz_of(-.1)),
                               (.035 * self.hh, .085 * self.hh, .12 * self.hh), self.skin, "head", n=12, k=8))
        nz = np.array([self.z(1.465), self.z(1.50), self.chin + .025, self.chin + .065])
        self.add(loft("neck", np.stack([np.zeros(4), np.full(4, .004), nz], axis=1),
                      np.array([.052, .043, .041, .040]) * max(.9, self.bulk ** .5), self.skin,
                      lambda p: {"chest": smooth(self.z(1.50), self.z(1.46), p[2]),
                                 "neck": smooth(self.z(1.46), self.z(1.50), p[2]) * (1 - smooth(self.chin, self.chin + .05, p[2])),
                                 "head": smooth(self.chin, self.chin + .05, p[2])}, n=16))

    def freckle_mask(self, p):
        wx = self.prof(-.3)[0]
        cheek = np.exp(-((np.abs(p[:, 0]) - .45 * wx) / (.18 * wx)) ** 2 - ((p[:, 2] - self.hz_of(-.24)) / (.03 * self.hh * 2)) ** 2)
        dots = (np.sin(p[:, 0] * 900) * np.sin(p[:, 2] * 1100)) > .45
        return (cheek > .35) * dots * (p[:, 1] < 0) * .9

    def patch(self, name, xs, hs_fn, off, m, shapes=None, zones=None, rows=5, density=2.6):
        """Decal grid that follows the face. hs_fn(s) -> (h_bottom, h_top), s in 0..1 across."""
        rows = (7 if rows > 8 else 4) if rows > 3 else 2
        density *= 1.3
        def build(xv, hf, o):
            out = []
            for r in np.linspace(0, 1, rows):
                row = []
                cols = xv[np.round(np.linspace(0, len(xv) - 1, 9)).astype(int)]
                for i, x in enumerate(cols):
                    lo, hi = hf(i / (len(cols) - 1))
                    h = lo + r * (hi - lo)
                    row.append(V(x, self.face_y(x, h, o), self.hz_of(h)))
                out.append(row)
            return np.array(out)
        base = build(xs, hs_fn, off)
        p = grid_part(name, base, m, "head", wrap_j=False, zones=zones, bake=False, ao=False, density=density)
        for key, (xv, hf) in (shapes or {}).items():
            p.shapes[key] = build(xv, hf, off).reshape(-1, 3) - p.verts
        return self.add(p)

    def face(self):
        c, hh = self.c, self.hh
        wx = self.prof(-.06)[0]
        es = c.get("eye_s", 1.0)
        he, eh, ew = -.065, .15 * es, .25 * wx * es
        ex = .45 * wx
        lash = mat(mix(c["hair"], "#120a0c", .75), .6, grain=0, kind="glow")
        brow_col = mat(c.get("brow", "#" + "".join("%02x" % int(v * 255) for v in mix(c["hair"], "#24100c", .35))), .7, kind="hair")
        for side in (1, -1):
            cx = side * ex
            xs = np.linspace(cx - ew, cx + ew, 13)
            outer = lambda s, side=side: s if side > 0 else 1 - s

            def lids(s, up=1.0, o=outer):
                t = 2 * s - 1
                q = max(0.0, 1 - t * t)
                tail = .025 * (o(s) - .5)
                return (he - eh * .82 * q ** .65 + tail, he + eh * up * q ** .5 + tail)

            def shut(s, o=outer):
                t = 2 * s - 1
                h = he - eh * .34 - eh * .2 * max(0.0, 1 - t * t) + .025 * (o(s) - .5)
                return (h - .004, h + .004)

            iz = self.hz_of(he - .008)
            irx, irz = ew * .56, eh * hh * .5 * .93
            iris_c = rgb(c["eye"])

            def disc(p, r, dx=0.0, dz=0.0, cx=cx, iz=iz, irx=irx, irz=irz):
                return (((p[:, 0] - cx - dx * irx) / (irx * r)) ** 2 + ((p[:, 2] - iz - dz * irz) / (irz * r)) ** 2 < 1) * 1.0

            zones = [
                (lambda p, cx=cx: smooth(self.hz_of(he + eh * .2), self.hz_of(he + eh), p[:, 2]) * .8, mat("#a9a4c0", .25, grain=0, kind="eye")),
                (lambda p, d=disc: d(p, 1.0), mat(mix(iris_c, rgb("#180c14"), .45), .12, grain=0, kind="eye")),
                (lambda p, d=disc: d(p, .86), mat(iris_c, .12, emis=.12, grain=0, kind="eye")),
                (lambda p, d=disc: d(p, .55, 0, -.42) * .75, mat(mix(iris_c, rgb("#ffffff"), .45), .12, emis=.2, grain=0, kind="eye")),
                (lambda p, d=disc: d(p, .46), mat("#140a10", .1, grain=0, kind="eye")),
                (lambda p, d=disc: d(p, .24, -.42, .42), mat("#ffffff", .05, emis=.6, grain=0, kind="eye")),
                (lambda p, d=disc: d(p, .12, .4, -.35), mat("#ffffff", .05, emis=.5, grain=0, kind="eye"))]
            self.patch(f"eye_{side}", xs, lids, .0022, mat("#f7f3f0", .18, grain=0, kind="eye"), rows=13, zones=zones,
                       shapes={"eyeBlink": (xs, shut), "eyeWide": (xs, lambda s, f=lids: f(s, 1.3))})
            lxs = np.linspace(cx - ew * 1.08, cx + ew * 1.08, 13)

            def lash_band(s, f=lids, o=outer):
                hi = f(s)[1]
                th = .022 + .030 * o(s)
                return (hi - .014, hi + th)

            def lash_shut(s, f=shut, o=outer):
                lo = f(s)[0]
                return (lo - .012, lo + .030 + .012 * o(s))

            self.patch(f"lash_{side}", lxs, lash_band, .0042, lash, rows=3,
                       shapes={"eyeBlink": (lxs, lash_shut), "eyeWide": (lxs, lambda s, f=lids, o=outer: (f(s, 1.3)[1] - .014, f(s, 1.3)[1] + .022 + .03 * o(s)))})
            bx = np.linspace(.17 * wx, .74 * wx, 10)
            bxs = bx if side > 0 else -bx[::-1]
            th = .055 if c.get("thick_brow") else .036

            def brow(s, dz_in=0.0, dz_out=0.0, side=side, th=th):
                t = s if side > 0 else 1 - s  # 0 = inner end
                mid = he + eh + .14 + .055 * np.sin(np.pi * min(1.0, t * .85)) + dz_in * (1 - t) + dz_out * t
                w = th * (1 - .5 * t)
                return (mid - w / 2, mid + w / 2)

            self.patch(f"brow_{side}", bxs, brow, .0048, brow_col, rows=3, shapes={
                "browUp": (bxs, lambda s, f=brow: f(s, .10, .08)),
                "browDown": (bxs, lambda s, f=brow: f(s, -.11, -.02)),
                "browSad": (bxs, lambda s, f=brow: f(s, .11, -.06))})
        mw = .25 * wx
        mh = -.545
        mx = np.linspace(-mw, mw, 13)
        lip = mat(mix(c["skin"], "#a83a48", .55), .38, sss=.6, grain=0, kind="skin")

        def curve(s, open_=0.0, smile=0.0, which="up"):
            t = 2 * s - 1
            q = max(0.0, 1 - t * t) ** .6
            mid = mh + .012 * t * t + smile * (.085 * t * t - .022)
            if which == "up":
                return (mid - .002, mid + .006 + .018 * q)
            if which == "low":
                lo = mid - .004 - .016 * q - open_ * .17 * q
                return (lo, lo + .004 + .014 * q)
            return (mid - .003 - open_ * .17 * q, mid + .003)

        def shapes(which, wide):
            xs_s = mx * wide
            return {"jawOpen": (mx, lambda s: curve(s, open_=1, which=which)),
                    "mouthSmile": (xs_s, lambda s: curve(s, smile=1, which=which)),
                    "mouthFrown": (mx * .95, lambda s: curve(s, smile=-.9, which=which))}

        self.patch("mouth_in", mx, lambda s: curve(s, which="in"), .0024, mat("#3a1018", .6, grain=0, kind="skin"), rows=5,
                   shapes=shapes("in", 1.16))
        self.patch("lip_up", mx, lambda s: curve(s, which="up"), .0036, lip, rows=3, shapes=shapes("up", 1.16))
        self.patch("lip_low", mx, lambda s: curve(s, which="low"), .0036, lip, rows=3, shapes=shapes("low", 1.16))
