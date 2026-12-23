import numpy as np, sys
from capture import carry, soft, KEEP
def feat(name):
    G, hip, yaw, feet, hands = carry(name); y = soft(yaw, 5); c, s = np.cos(y), np.sin(y)
    rel = np.concatenate([feet, hands], 1) - hip[:, None] * [1, 0, 1]; X = np.stack([rel[..., 0] * c[:, None] - rel[..., 2] * s[:, None], rel[..., 1], rel[..., 0] * s[:, None] + rel[..., 2] * c[:, None]], -1).reshape(len(hip), -1)
    v = np.gradient(soft(hip, 3, axis=0), 1 / 30, axis=0) * 0.93; fw = v[:, 0] * s + v[:, 2] * c; lf = v[:, 0] * c - v[:, 2] * s
    return X, np.gradient(X, axis=0), hip[:, 1], fw, lf, y
def best(name, lo=14, hi=42, top=3):
    X, V, h, fw, lf, y = feat(name); out = []
    for i in range(2, len(X) - lo - 2):
        for j in range(i + lo, min(i + hi, len(X) - 2)):
            sp = np.hypot(fw[i:j], lf[i:j])
            if sp.mean() < 0.5: continue
            c = np.linalg.norm(X[i] - X[j]) + 3 * np.linalg.norm(V[i] - V[j]) + abs(h[i] - h[j]) * 2 + abs(y[i] - y[j]) * 0.6 + (sp.std() / sp.mean()) * 0.7
            # one full stride: both feet must lift
            lift = min(np.ptp(X[i:j, 1]), np.ptp(X[i:j, 4])); c += max(0, 0.10 - lift) * 5
            out.append((c, i, j, fw[i:j].mean(), lf[i:j].mean(), h[i:j].mean()))
    out.sort(); pick = []
    for o in out:
        if all(abs(o[1] - p[1]) > 6 for p in pick): pick.append(o)
        if len(pick) == top: break
    return pick
if __name__ == "__main__":
    for n in sys.argv[1:]:
        try: print(n, " | ".join(f"c{c:.2f} {i}-{j} ({(j-i)/30:.2f}s) f{f:+.1f} l{l:+.1f} h{h:.2f}" for c, i, j, f, l, h in best(n)))
        except Exception as e: print(n, "!", e)
