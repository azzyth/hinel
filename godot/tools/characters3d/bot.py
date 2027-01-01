"""HINEL-0, the boiler-brass automaton. Overlay parts and the eye are separate meshes for the runtime."""
import numpy as np

from geo import V, box, ellipsoid, grid_part, loft, norm, rotm, spline, torus, tube, smooth
from body import brass, cloth, fold_rings, glow, leather, mat, steel


class Bot:
    def __init__(self):
        self.cid = "automaton"
        self.parts, self.bones = [], {}
        b = self.bone
        b("root", (0, 0, 0), (0, 0, .1), None)
        b("hips", (0, 0, .42), (0, 0, .50), "root")
        b("spine", (0, 0, .50), (0, 0, .66), "hips")
        b("chest", (0, 0, .66), (0, 0, .88), "spine")
        b("neck", (0, 0, .88), (0, 0, .95), "chest")
        b("head", (0, 0, .95), (0, 0, 1.25), "neck")
        for side, x in (("l", 1), ("r", -1)):
            b(f"upper_arm_{side}", (x * .27, 0, .78), (x * .36, 0, .60), "chest")
            b(f"forearm_{side}", (x * .36, 0, .60), (x * .40, -.02, .42), f"upper_arm_{side}")
            b(f"hand_{side}", (x * .40, -.02, .42), (x * .41, -.03, .31), f"forearm_{side}")
            b(f"thigh_{side}", (x * .13, 0, .42), (x * .14, -.012, .24), "hips")
            b(f"shin_{side}", (x * .14, -.012, .24), (x * .14, 0, .075), f"thigh_{side}")
            b(f"foot_{side}", (x * .14, 0, .075), (x * .14, -.09, .03), f"shin_{side}")
        b("antenna_1", (.07, .02, 1.25), (.10, .05, 1.38), "head")
        b("antenna_2", (.10, .05, 1.38), (.14, .09, 1.47), "antenna_1")

    def bone(self, name, head, tail, parent):
        self.bones[name] = (np.array(head, float), np.array(tail, float), parent)

    def add(self, p, group=None):
        p.group = group
        self.parts.append(p)
        return p


def build_bot(B):
    gold, copper, iron = brass("#d6a446"), brass("#b9683e"), steel("#545c70")
    dark, cream = leather("#1e1a24"), mat("#f0e2bc", .6, grain=.03, kind="cloth")
    red, teal = leather("#b0362e"), leather("#2f9a8c")

    def seams(p):
        return .004 * (np.abs(np.sin(p[:, 2] * 48)) < .16) - .0025 * (np.sin(np.arctan2(p[:, 0], p[:, 1]) * 24) > .93)

    zs = np.array([.40, .44, .52, .64, .76, .84, .89, .915])
    rs = np.array([.085, .170, .228, .255, .232, .180, .115, .07])

    def w_body(p):
        a = smooth(.50, .62, p[2])
        c = smooth(.66, .80, p[2])
        return {"hips": 1 - a, "spine": a * (1 - c), "chest": c}
    rivets = lambda p: ((np.sin(np.arctan2(p[:, 0], p[:, 1]) * 20) > .8) *
                        ((np.abs(p[:, 2] - .495) < .010) | (np.abs(p[:, 2] - .815) < .010)) * 1.0)
    B.add(loft("boiler", np.stack([np.zeros(8), np.zeros(8), zs], axis=1), rs, gold, w_body, ry=rs * .92, n=40,
               zones=[(lambda p: ((np.abs(p[:, 2] - .495) < .022) | (np.abs(p[:, 2] - .815) < .022)) * 1.0, copper),
                      (rivets, cream)], fold=seams, density=1.3))
    for i, (z, r) in enumerate(((.495, .222), (.815, .205))):
        B.add(torus(f"hoop_{i}", (0, 0, z), 1.0, .012, copper, w_body, squash=(r, r * .92), n=48, m=8))
    # pressure gauge on the chest
    gy = -.243
    B.add(torus("gauge_rim", (0, gy, .66), .068, .015, copper, "spine", axis=(0, 1, 0), n=32, m=10))
    needle = lambda p: ((np.abs((p[:, 2] - .66) - (p[:, 0]) * .9) < .006) * (p[:, 0] > -.004) * (p[:, 0] < .040) * 1.0)
    ticks = lambda p: ((np.sin(np.arctan2(p[:, 0], p[:, 2] - .66) * 14) > .85) *
                       (np.sqrt(p[:, 0] ** 2 + (p[:, 2] - .66) ** 2) > .044) * 1.0)
    B.add(ellipsoid("gauge_face", (0, gy - .001, .66), (.062, .016, .062), cream, "spine", n=32, k=9,
                    zones=[(ticks, dark), (needle, red)]))
    B.add(ellipsoid("pipe_cap", (0, 0, .915), (.085, .085, .03), iron, "chest", n=24, k=7))
    for side, x in (("l", 1), ("r", -1)):
        B.add(tube(f"cable_{side}", [(x * .10, .18, .80), (x * .17, .27, .86), (x * .11, .18, 1.02)], [.016] * 3,
                   red if x > 0 else teal, lambda p: {"chest": 1 - smooth(.9, 1.0, p[2]), "head": smooth(.9, 1.0, p[2])}, m=12, n=10))
        B.add(tube(f"exhaust_{side}", [(x * .16, .17, .62), (x * .19, .25, .72), (x * .19, .26, .93)], [.028, .030, .034],
                   iron, "chest", m=12, n=14))
        B.add(torus(f"exhaust_lip_{side}", (x * .19, .26, .93), .034, .009, copper, "chest", n=20, m=6))
        # arms
        S, E, W = V(x * .27, 0, .78), V(x * .36, 0, .60), V(x * .40, -.02, .42)
        B.add(ellipsoid(f"shoulder_{side}", S, (.068, .068, .068), copper, f"upper_arm_{side}", n=20, k=11))
        B.add(tube(f"humerus_{side}", [S, (S + E) / 2, E], [.030] * 3, iron, f"upper_arm_{side}", m=8, n=12))
        B.add(ellipsoid(f"elbow_{side}", E, (.043, .043, .043), gold, f"forearm_{side}", n=16, k=9))
        B.add(tube(f"ulna_{side}", [E, (E + W) / 2, W], [.030, .038, .034], iron, f"forearm_{side}", m=8, n=12))
        B.add(torus(f"wrist_{side}", W, .034, .012, gold, f"forearm_{side}", axis=tuple(W - E), n=20, m=8))
        B.add(ellipsoid(f"palm_{side}", W + V(0, 0, -.035), (.044, .040, .038), gold, f"hand_{side}", n=16, k=9))
        for i, (dx, dy) in enumerate(((-.030, -.006), (.030, -.006), (0, .030))):
            r = W + V(dx, dy, -.055)
            B.add(tube(f"claw_{side}{i}", [r, r + V(dx * .5, dy * .5, -.035), r + V(-dx * .1, -dy * .1, -.062)], [.012, .011, .005],
                       cream, f"hand_{side}", m=7, n=8))
        # legs
        H, K, A = V(x * .13, 0, .42), V(x * .14, -.012, .24), V(x * .14, 0, .075)
        B.add(tube(f"femur_{side}", [H, (H + K) / 2, K], [.042] * 3, iron, f"thigh_{side}", m=8, n=12))
        B.add(ellipsoid(f"knee_{side}", K, (.050, .050, .050), gold, f"shin_{side}", n=16, k=9))
        B.add(tube(f"tibia_{side}", [K, (K + A) / 2, A], [.036, .042, .040], iron, f"shin_{side}", m=8, n=12))
        B.add(ellipsoid(f"foot_{side}", (x * .14, -.030, .045), (.088, .118, .052), copper, f"foot_{side}", n=24, k=9, e=2.8))
    # head
    hw = lambda p: {"head": 1.0}
    B.add(loft("head_case", np.array([(0, 0, z) for z in (.955, .975, 1.06, 1.17, 1.22, 1.245)]),
               [.095, .165, .185, .175, .130, .06], gold, "head", ry=[.085, .140, .158, .150, .112, .05], e=2.8, n=40,
               zones=[(lambda p: (np.abs(p[:, 2] - 1.19) < .012) * 1.0, copper)], fold=seams, density=1.5))
    B.add(torus("eye_rim", (0, -.150, 1.09), .078, .022, copper, "head", axis=(0, 1, 0), n=36, m=10))
    B.add(ellipsoid("eye_socket", (0, -.143, 1.09), (.070, .022, .070), dark, "head", n=28, k=9))
    B.add(ellipsoid("eye_iris", (0, -.163, 1.09), (.050, .016, .050), glow("#5fe8d4", 1.5), "head", n=28, k=9,
                    zones=[(lambda p: (np.sqrt(p[:, 0] ** 2 + (p[:, 2] - 1.09) ** 2) < .019) * 1.0, glow("#123036", .1)),
                           (lambda p: (np.sqrt((p[:, 0] + .018) ** 2 + (p[:, 2] - 1.108) ** 2) < .009) * 1.0, glow("#ffffff", 2.0))]),
          group="Eye")
    for side in (1, -1):
        B.add(ellipsoid(f"ear_{side}", (side * .188, .0, 1.09), (.032, .058, .058), copper, "head", n=24, k=9))
        B.add(ellipsoid(f"ear_cap_{side}", (side * .217, .0, 1.09), (.012, .026, .026), iron, "head", n=16, k=7))
    B.add(tube("antenna", [(.07, .02, 1.23), (.10, .05, 1.38), (.14, .09, 1.47)], [.008, .007, .006], iron,
               lambda p: {"antenna_1": 1 - smooth(1.34, 1.42, p[2]), "antenna_2": smooth(1.34, 1.42, p[2])}, m=14, n=8))
    B.add(ellipsoid("antenna_tip", (.14, .09, 1.485), (.024, .024, .024), glow("#ff7a4a", 1.2), "antenna_2", n=14, k=9))
    B.add(box("punch_card", (.058, -.045, 1.262), (.062, .010, .075), cream, "head", rot=rotm((0, 1, 0), 10),
              zones=[(lambda p: (np.sin(p[:, 0] * 560) * np.sin(p[:, 2] * 520) > .45) * 1.0, dark)]))

    # ---------------- unlockable overlays
    B.add(torus("filter_ring", (0, -.262, .66), .108, .011, glow("#46e6cc", 1.5), "spine", axis=(0, 1, 0), n=48, m=8), "FilterRing")
    for i in range(3):
        a = 2 * np.pi * i / 3 + .4
        p = (np.cos(a) * .44, np.sin(a) * .44, 1.02 + .08 * (i % 2))
        B.add(ellipsoid(f"crystal_{i}", p, (.038, .038, .085), glow(("#ff8ad0", "#8ab8ff", "#ffe070")[i], 1.2), "chest",
                        n=6, k=1), "VotingCrystals")
    c = V(0, .36, .72)
    for i, axis in enumerate(((0, 1, 0), (1, .4, 0), (0, .4, 1))):
        B.add(torus(f"gyro_{i}", c, .13 - .022 * i, .009, brass("#e0b458"), "chest", axis=axis, n=40, m=8), "MomentumGyro")
    B.add(ellipsoid("gyro_core", c, (.032, .032, .032), glow("#ffb050", 1.4), "chest", n=16, k=9), "MomentumGyro")
    B.add(torus("halo", (0, 0, 1.56), .175, .012, glow("#ffe488", 1.6), "head", n=56, m=8), "BackpropHalo")
    for i in range(8):
        a = 2 * np.pi * i / 8
        B.add(box(f"halo_node_{i}", (np.cos(a) * .175, np.sin(a) * .175, 1.56), (.030, .030, .030), glow("#8affe8", 1.6), "head"),
              "BackpropHalo")
