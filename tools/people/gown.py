# The hero's own clothes: a stand-up-collar jacket with sleeves, and wide
# trousers, cut out of the body's surface and draped by Blender's cloth solver.
# gown.py OUT.npz        (needs tools/hoops: human.py, cloth.py)
import sys, os, numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)) + "/../hoops")
import human as H, cloth as C
sm = C.smooth
def seg(p, a, b): d = b - a; t = np.clip(((p - a) @ d) / (d @ d), 0, 1); return t, np.linalg.norm(p - a - t[:, None] * d, axis=1)
def jacket(P, F):
    J = dict(zip(H.NAMES, H.joints(P))); V, G, _ = C.used(P, F); wrist = J["handL"]; el = J["foreL"]; sh = J["armL"]; nk = J["neck"]; hem = J["thighL"][1] - .085
    m = np.abs(V[:, 0]); q = np.stack([m, V[:, 1], V[:, 2]], 1); t, d = seg(q, el, wrist); past = ((q - el) @ (wrist - el)) / ((wrist - el) @ (wrist - el))
    arm = m > sh[0] + .02
    V, G = C.cut(V, G, np.where(arm, (.93 - past) * .25, np.minimum(V[:, 1] - hem, nk[1] + .062 - V[:, 1] + .30 * (V[:, 2] - nk[2]) * -1)))
    V = C.relax(V, G, 4); V, G = C.even(V, G, .0155); V, G = C.split(V, G)
    m = np.abs(V[:, 0]); q = np.stack([m, V[:, 1], V[:, 2]], 1); past = ((q - el) @ (wrist - el)) / ((wrist - el) @ (wrist - el)); V, G = C.cut(V, G, np.where(m > sh[0] + .13, (.90 - past) * .25, np.minimum(V[:, 1] - hem - .022, nk[1] + .024 - V[:, 1] - .30 * (V[:, 2] - nk[2])))); return V, G, J
def trousers(P, F):
    J = dict(zip(H.NAMES, H.joints(P))); V, G, _ = C.used(P, F); top = J["hips"][1] + .05; an = J["footL"][1] + .035
    V, G = C.cut(V, G, .36 - np.abs(V[:, 0])); V, G = C.cut(V, G, np.minimum(top - V[:, 1], V[:, 1] - an)); V = C.relax(V, G, 4); V, G = C.even(V, G, .019); V, G = C.split(V, G); V, G = C.cut(V, G, np.minimum(top - .02 - V[:, 1], V[:, 1] - an - .025)); return V, G, J
if __name__ == "__main__":
    look = {"eth": {"asian": 1}, "muscle": .72, "weight": .42, "height": .5, "tall": 1.77}; P, F = C.body(look); out = {}
    V, G, J = trousers(P, F); y = V[:, 1]; hi = y.max(); kn = J["shinL"][1]
    W = C.let_out(P, F, V, G, .008 + .034 * sm(J["thighL"][1] - .02, J["thighL"][1] - .22, y)); pin = np.where(y > hi - .05, 1.0, np.where(y < y.min() + .012, .5, 0.0))
    S = C.drape(P, F, W, G, pin, "t", frames=45, tension=14, bend=.5); out.update(sV=S, sF=G, sR=V); print("trousers", len(S), len(G))
    P2 = np.vstack([P, S]); F2 = np.vstack([F, G + len(P)])
    V, G, J = jacket(P, F); y = V[:, 1]; m = np.abs(V[:, 0]); sh = J["armL"]; arm = sm(sh[0] + .02, sh[0] + .16, m); body = sm(sh[1] - .06, sh[1] - .36, y) * (1 - arm)
    W = C.let_out(P2, F2, V, G, .007 + .022 * body + .020 * arm); el = J["foreL"]; wr = J["handL"]; past = ((np.stack([m, y, V[:, 2]], 1) - el) @ (wr - el)) / ((wr - el) @ (wr - el))
    pin = np.where((y > sh[1] + .02) & (m < sh[0]), 1.0, 0.0); pin = np.where((past > .86) & (m > sh[0] + .1), .7, pin)
    D = C.drape(P2, F2, W, G, pin, "j", frames=45, tension=14, bend=.45); out.update(jV=D, jF=G, jR=V); print("jacket", len(D), len(G))
    np.savez(sys.argv[1], P=P, F=F, **out)
