# The four tracks: drawn from a few points each, checked, and written to games/wheelies/tracks.json. Usage: tracks.py OUT.json [PICTURE.png]
import sys, json, math
import numpy as np
# x, z, height, half width, how far the grass reaches beside the road (0: the edge is open, you can fall)
T = {
 "park": dict(name="Sundown Park", words="Concrete, palms and long shadows. Drip painted all of it", laps=3, pts=[
  (-70,72,0,7.5,6),(-20,74,0,7.5,6),(35,72,0,7.5,6),(82,60,2,7.5,6),(104,26,6,7,6),(88,-8,8,7,6),(52,-10,5,7,6),(22,-24,2,7,6),(14,-54,0,7,6),(30,-84,2,7,6),(16,-114,6,7,6),(-18,-118,7,7,6),(-42,-94,6,7,6),(-46,-56,4,7,6),(-26,-20,2,7,6),(-24,14,1,7,6),(-58,28,3,7,6),(-92,12,5,7,6),(-122,28,3,7,6),(-116,60,0,7.5,6)]),
 "kitchen": dict(name="Della's All-Nighter", words="Along the counter of the diner that never closes. Mind the edge", laps=3, pts=[
  (-60,60,0,7,5),(0,60,0,7,5),(56,60,0,7,4),(90,44,0,6.5,0),(92,10,3,6.5,0),(70,-14,6,6.5,0),(34,-12,6,6.5,0),(10,-32,5,6.5,3),(18,-66,3,6.5,3),(56,-74,0,6.5,4),(88,-88,0,6.5,4),(82,-120,0,6.5,4),(40,-128,0,7,4),(-10,-122,0,7,4),(-48,-108,3,6.5,0),(-66,-76,6,6.5,0),(-48,-46,6,6.5,0),(-34,-14,4,6.5,0),(-58,10,2,6.5,3),(-98,12,0,6.5,4),(-112,40,0,7,5),(-94,60,0,7,5)]),
 "canyon": dict(name="Firecracker Canyon", words="Red rock, lava and a bridge over your own road. Fuse did this", laps=3, pts=[
  (-20,90,0,7.5,6),(36,88,0,7.5,6),(86,74,3,7,6),(104,38,8,7,5),(78,8,12,6.5,0),(36,-4,13,6.5,0),(-8,-14,13,6.5,0),(-50,-30,11,6.5,0),(-88,-52,7,7,4),(-94,-92,3,7,5),(-58,-114,0,7,6),(-14,-104,0,7,6),(6,-70,0,7,5),(10,-34,0,7,4),(14,0,0,7,4),(8,34,0,7,4),(-22,48,0,7,5),(-60,36,3,7,5),(-96,30,5,7,5),(-116,58,3,7,6),(-84,88,0,7.5,6)]),
 "lantern": dict(name="Lantern Loop", words="A ribbon through the night, held up by string lights", laps=3, pts=[
  (-60,70,20,8,0),(0,72,20,8,0),(52,64,20,7.5,0),(84,34,24,7.5,0),(76,-4,29,7.5,0),(40,-22,32,7.5,0),(4,-8,32,7.5,0),(-22,20,29,7.5,0),(-58,22,26,7.5,0),(-78,-10,23,7.5,0),(-58,-42,19,7.5,0),(-16,-52,15,7.5,0),(30,-60,12,7.5,0),(72,-52,10,7.5,0),(108,-66,9,7.5,0),(110,-106,9,7.5,0),(70,-122,11,8,0),(18,-116,14,8,0),(-34,-120,16,8,0),(-84,-112,17,7.5,0),(-116,-76,18,7.5,0),(-118,-30,19,7.5,0),(-120,16,20,7.5,0),(-108,56,20,8,0)]),
}
DS = 1.5
def curve(pts, closed=True):
    P = np.array(pts, float); n = len(P); out = []
    for i in range(n):
        a, b, c, d = P[(i-1)%n], P[i], P[(i+1)%n], P[(i+2)%n]
        # centripetal: no loops where points stand close
        t0 = 0; f = lambda u, v: max(1e-3, np.linalg.norm((v-u)[:2]))**0.5; t1 = t0+f(a,b); t2 = t1+f(b,c); t3 = t2+f(c,d)
        for t in np.linspace(t1, t2, 60, endpoint=False):
            A1=(t1-t)/(t1-t0)*a+(t-t0)/(t1-t0)*b; A2=(t2-t)/(t2-t1)*b+(t-t1)/(t2-t1)*c; A3=(t3-t)/(t3-t2)*c+(t-t2)/(t3-t2)*d
            B1=(t2-t)/(t2-t0)*A1+(t-t0)/(t2-t0)*A2; B2=(t3-t)/(t3-t1)*A2+(t-t1)/(t3-t1)*A3; out.append((t2-t)/(t2-t1)*B1+(t-t1)/(t2-t1)*B2)
    C = np.array(out); C[:,4] = [P[int(i/60)][4] for i in range(len(C))]
    L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(np.vstack([C, C[:1]])[:, :3], axis=0), axis=1))]; n = int(round(L[-1]/DS)); s = np.linspace(0, L[-1], n, endpoint=False)
    E = np.vstack([C, C[:1]]); O = np.stack([np.interp(s, L, E[:, k]) for k in range(5)], 1)
    for k in (0,1,2):                                 # softened, so that nothing jerks
        for _ in range(8 if k < 2 else 30): O[:, k] = (np.roll(O[:, k], 1)+2*O[:, k]+np.roll(O[:, k], -1))/4
    O[:, 4] = E[np.searchsorted(L, s, side="right").clip(1, len(E)-1)-1, 4]; return O, L[-1]
def main():
    out = {}; figs = []
    for id, t in T.items():
        O, ln = curve(t["pts"]); n = len(O); d1 = (np.roll(O, -1, 0)-np.roll(O, 1, 0))[:, :2]; h = np.unwrap(np.arctan2(d1[:, 1], d1[:, 0])); k = np.gradient(h)/(ln/n); k = np.convolve(np.r_[k[-6:], k, k[:6]], np.ones(5)/5, "same")[6:-6]
        near = 1e9; w = None
        for i in range(0, n, 4):
            q = np.hypot(O[:, 0]-O[i, 0], O[:, 1]-O[i, 1]); ap = np.minimum((np.arange(n)-i) % n, (i-np.arange(n)) % n)*DS; q[ap < 45] = 1e9; q[np.abs(O[:, 2]-O[i, 2]) > 6] = 1e9; j = q.argmin(); g = q[j]-O[i, 3]-O[j, 3]-O[i, 4]-O[j, 4]
            if g < near: near = g; w = O[i, :2].round()
        slope = np.abs(np.gradient(O[:, 2])/(ln/n)).max()
        print(f"{id:9s} {ln:6.0f} m, {n} pieces, tightest {1/np.abs(k[3:-3]).max():5.1f} m at {O[np.abs(k).argmax(), :2].round()}, closest roads {near:5.1f} m apart at {w}, steepest {slope:.2f}")
        out[id] = dict(name=t["name"], words=t["words"], laps=t["laps"], len=round(ln, 3), p=[[round(float(v), 3) for v in r] for r in O]); figs.append((id, O))
    json.dump(out, open(sys.argv[1], "w"), separators=(",", ":"))
    if len(sys.argv) > 2:
        from PIL import Image, ImageDraw
        im = Image.new("RGB", (1200, 1100), "white"); dr = ImageDraw.Draw(im)
        for q, (id, O) in enumerate(figs):
            ox, oy = 300+600*(q % 2), 280+560*(q//2); sc = 2.1
            for i, r in enumerate(O): x, y = ox+r[0]*sc, oy+(r[1]+20)*sc; c = int(min(255, r[2]*8)); dr.ellipse([x-r[3]*sc, y-r[3]*sc, x+r[3]*sc, y+r[3]*sc], fill=(c, 120 if r[4] else 40, 255-c))
            for i in range(0, len(O), 20): r = O[i]; dr.text((ox+r[0]*sc-8, oy+(r[1]+20)*sc-5), str(i), fill="white")
            dr.text((ox-280, oy-270), id, fill="black")
        im.save(sys.argv[2])
main()
