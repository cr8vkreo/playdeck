# Four plain shapes (cross, ring, square, triangle) as a tiny font of our own, so that button names can stand in any line of text. signs_font.py OUT.woff2
import sys, math
from fontTools.fontBuilder import FontBuilder
from fontTools.pens.ttGlyphPen import TTGlyphPen
def poly(p, pts, back=False):
    pts = [(round(x), round(y)) for x, y in (pts[::-1] if back else pts)]; p.moveTo(pts[0]); [p.lineTo(q) for q in pts[1:]]; p.closePath()
C = (400, 350); T = 104
def cross():
    p = TTGlyphPen(None); a = 300; t = T / math.sqrt(2); poly(p, [(C[0] + x, C[1] + y) for x, y in ((-a, a - t), (-a + t, a), (0, t), (a - t, a), (a, a - t), (t, 0), (a, -a + t), (a - t, -a), (0, -t), (-a + t, -a), (-a, -a + t), (-t, 0))]); return p.glyph()
def ring():
    p = TTGlyphPen(None); c = lambda r: [(C[0] + r * math.sin(i * math.tau / 40), C[1] + r * math.cos(i * math.tau / 40)) for i in range(40)]; poly(p, c(345)); poly(p, c(345 - T), True); return p.glyph()
def square():
    p = TTGlyphPen(None); c = lambda r: [(C[0] - r, C[1] - r), (C[0] - r, C[1] + r), (C[0] + r, C[1] + r), (C[0] + r, C[1] - r)]; poly(p, c(305)); poly(p, c(305 - T), True); return p.glyph()
def triangle():
    p = TTGlyphPen(None); c = lambda r: [(C[0] + r * math.sin(i * math.tau / 3), C[1] - 55 + r * math.cos(i * math.tau / 3)) for i in range(3)]; poly(p, c(400)); poly(p, c(400 - T * 2), True); return p.glyph()
def empty(): return TTGlyphPen(None).glyph()
order = [".notdef", "space", "cross", "ring", "square", "triangle"]; fb = FontBuilder(1000, isTTF=True); fb.setupGlyphOrder(order)
fb.setupCharacterMap({0x20: "space", 0x2715: "cross", 0x25CB: "ring", 0x25A1: "square", 0x25B3: "triangle"})
fb.setupGlyf(dict(zip(order, [empty(), empty(), cross(), ring(), square(), triangle()]))); fb.setupHorizontalMetrics({g: (300 if g in order[:2] else 800, 0) for g in order}); fb.setupHorizontalHeader(ascent=800, descent=-200)
fb.setupNameTable(dict(familyName="Signs", styleName="Regular")); fb.setupOS2(sTypoAscender=800, usWinAscent=800, usWinDescent=200); fb.setupPost(); fb.font.flavor = "woff2"; fb.save(sys.argv[1])
