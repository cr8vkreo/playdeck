# The levels that come with CR8V Scraps, laid out piece by piece. Writes games/scraps/levels.json.
import json, os
class L:
    def __init__(s, name, theme, w, h=18): s.name, s.theme, s.w, s.h = name, theme, w, h; s.g = [["."] * w for _ in range(h)]; s.st = []
    def put(s, x, y, t):
        for i, c in enumerate(t):
            if c != " " and 0 <= x + i < s.w and 0 <= y < s.h: s.g[y][x + i] = c
    def fill(s, x0, x1, y0, y1, c="#"):
        for y in range(y0, y1): s.put(x0, y, c * (x1 - x0))
    def ground(s, x0, x1, top, c="#"): s.fill(x0, x1, 0, top, c)
    def arc(s, x, y, n, up=2):      # buttons along a jump
        for i in range(n): t = i / max(1, n - 1); s.put(x + i, y + round(4 * up * t * (1 - t)), "o")
    def stick(s, i, x, y, size=1.4, turn=0.0, col=0): s.st.append([i, x, y, size, turn, col])
    def out(s): return {"name": s.name, "by": "CR8V", "theme": s.theme, "rows": ["".join(r) for r in reversed(s.g)], "stickers": s.st}
star, heart, flower, arrow, bolt, crown, note, smile, leaf, drop, moon, sun, paw, ring, cross, shroom = range(16)
all_ = []
def level(name, theme, w, h=18): l = L(name, theme, w, h); all_.append(l); return l

# ---------------- 1: The meadow table
a = level("First Stitches", "meadow", 150)
a.ground(0, 24, 4); a.put(4, 4, "P"); a.stick(arrow, 9, 6.6, 1.6, 0, 1); a.put(12, 4, "ooo"); a.fill(17, 20, 4, 5, "="); a.fill(20, 24, 4, 6, "="); a.put(21, 7, "oo")
a.ground(24, 30, 4); a.put(27, 4, "1"); a.put(26, 8, "B?B"); a.stick(smile, 27.5, 11.5, 1.5, 0.1, 2)
a.ground(33, 48, 4); a.arc(29, 6, 5, 2); a.put(38, 4, "1"); a.put(42, 4, "1"); a.put(38, 8, "?B!B"); a.put(39, 12, "ooo"); a.put(46, 4, "s"); a.put(44, 11, "----"); a.put(45, 13, "O")
a.ground(48, 58, 6); a.put(52, 6, "ooo"); a.ground(58, 64, 8); a.put(61, 8, "1"); a.stick(flower, 60, 11, 1.6, 0, 3)
a.ground(64, 70, 5); a.fill(71, 75, 0, 3, "="); a.put(72, 4, "oo"); a.fill(77, 81, 0, 5, "="); a.put(78, 6, "oo"); a.ground(83, 100, 4); a.put(84, 4, "c")
a.put(88, 7, "-----"); a.put(89, 8, "ooo"); a.put(91, 10, "-----"); a.put(92, 11, "ooo"); a.put(97, 12, "---"); a.put(98, 14, "O"); a.put(91, 4, "1"); a.put(95, 4, "2"); a.stick(sun, 95, 15.4, 2.6, 0, 2)
a.ground(100, 106, 6); a.ground(106, 112, 4); a.put(108, 4, "^^"); a.arc(106, 6, 6, 2)
a.fill(112, 114, 0, 10, "="); a.fill(117, 119, 5, 16, "="); a.ground(114, 122, 4); a.put(114, 4, " "); a.fill(112, 114, 0, 8, "="); a.put(115, 7, "o"); a.put(115, 9, "o"); a.put(115, 11, "o"); a.fill(119, 122, 0, 8, "=");
a.ground(122, 150, 5); a.fill(117, 119, 5, 16, "."); a.put(116, 5, "O"); a.put(126, 5, "1"); a.put(129, 5, "1"); a.put(132, 5, "1"); a.put(128, 9, "?B?"); a.fill(136, 137, 5, 6, "="); a.fill(137, 138, 5, 7, "="); a.fill(138, 140, 5, 8, "="); a.put(144, 5, "G"); a.stick(heart, 141.5, 10.5, 1.8, -0.15, 1)

a = level("Shelf Life", "meadow", 150)
a.ground(0, 16, 4); a.put(3, 4, "P"); a.put(9, 4, "1"); a.put(8, 7, "---"); a.put(9, 8, "o"); a.put(12, 9, "---"); a.put(13, 10, "o"); a.put(16, 11, "----"); a.put(17, 12, "O")
a.put(20, 5, "H"); a.put(27, 6, "H"); a.arc(17, 7, 5, 1); a.arc(24, 8, 5, 1)
a.ground(32, 44, 5); a.put(35, 5, "2"); a.put(36, 9, "B!B"); a.put(40, 5, "1"); a.stick(leaf, 34, 9.5, 1.6, 0.4, 3)
a.put(46, 5, "CC"); a.put(50, 6, "CC"); a.put(54, 7, "CC"); a.put(46, 7, "oo"); a.put(50, 8, "oo"); a.put(54, 9, "oo")
a.ground(58, 70, 7); a.put(60, 7, "1"); a.put(64, 7, "1"); a.fill(68, 70, 7, 9, "w"); a.put(65, 11, "?")
a.put(73, 7, "V"); a.put(79, 9, "V"); a.arc(72, 11, 3, 1); a.arc(78, 13, 3, 1); a.put(76, 15, "O")
a.ground(84, 98, 6); a.put(85, 6, "c"); a.put(89, 9, "-----"); a.put(89, 10, "ooooo"); a.put(90, 6, "1"); a.put(94, 6, "2"); a.stick(shroom, 87.5, 9, 1.8, 0, 1)
a.fill(100, 103, 0, 4, "w"); a.fill(105, 108, 0, 6, "w"); a.fill(110, 113, 0, 8, "w"); a.put(101, 5, "o"); a.put(106, 7, "o"); a.put(111, 9, "o"); a.put(106, 6, "4")
a.put(116, 8, "H"); a.put(122, 9, "CCC"); a.put(122, 11, "ooo"); a.ground(127, 150, 5); a.put(130, 5, "^^"); a.put(134, 5, "1"); a.put(136, 9, "B?B"); a.put(136, 12, "---"); a.put(137, 13, "O"); a.put(143, 5, "G"); a.stick(star, 140, 11, 1.8, 0.2, 2)

a = level("Moth Season", "meadow", 156)
a.ground(0, 20, 5); a.put(3, 5, "P"); a.put(12, 9, "3"); a.put(16, 5, "s"); a.put(15, 13, "ooo"); a.stick(moon, 8, 11, 2.0, 0, 2)
a.fill(22, 26, 0, 7, "="); a.put(23, 8, "oo"); a.fill(28, 32, 0, 9, "="); a.put(29, 9, "4"); a.put(29, 13, "o"); a.put(31, 13, "o")
a.ground(34, 50, 4); a.put(36, 4, "f"); a.put(35, 4, "==="); a.put(36, 4, "f"); a.put(36, 8, "o"); a.put(36, 9, "o"); a.put(36, 10, "o"); a.put(39, 10, "-----"); a.put(40, 11, "ooo"); a.put(45, 12, "3"); a.put(47, 12, "---"); a.put(48, 13, "O"); a.put(42, 4, "1"); a.put(46, 4, "2")
a.ground(50, 56, 6); a.put(53, 9, "!"); a.put(59, 8, "3"); a.fill(57, 58, 0, 6, "="); a.fill(61, 62, 0, 6, "="); a.fill(65, 66, 0, 7, "="); a.put(57, 7, "o"); a.put(61, 7, "o"); a.put(65, 8, "o")
a.ground(69, 84, 5); a.put(70, 5, "c"); a.put(74, 5, "1"); a.put(77, 5, "1"); a.put(80, 5, "2"); a.put(75, 9, "?B?B"); a.put(76, 12, "----"); a.stick(paw, 72.5, 9, 1.4, -0.2, 4)
a.put(86, 4, "=f="); a.put(91, 4, "=f="); a.put(96, 4, "=f="); a.put(87, 8, "o"); a.put(87, 10, "o"); a.put(92, 8, "o"); a.put(92, 10, "o"); a.put(97, 8, "o"); a.put(97, 10, "o"); a.put(92, 13, "O"); a.put(89, 11, "3")
a.ground(101, 118, 6); a.put(104, 6, "5"); a.put(112, 6, "1"); a.fill(116, 118, 6, 8, "="); a.put(108, 10, "---"); a.put(109, 11, "oo")
a.put(121, 9, "V"); a.fill(125, 129, 0, 11, "="); a.put(126, 11, "4"); a.put(125, 14, "ooo"); a.put(132, 10, "3"); a.put(132, 8, "---"); a.ground(136, 156, 5); a.put(138, 5, "s"); a.put(137, 14, "O"); a.put(143, 5, "2"); a.put(150, 5, "G"); a.stick(flower, 146, 9, 1.8, 0.2, 0)

# ---------------- 2: The paper canyon
a = level("Cardboard Cut", "canyon", 150)
a.ground(0, 18, 4); a.put(3, 4, "P"); a.fill(12, 14, 4, 7, "="); a.put(12, 8, "oo"); a.ground(18, 20, 4); a.fill(20, 22, 0, 9, "="); a.fill(24, 26, 6, 15, "="); a.ground(22, 32, 4); a.put(22, 4, "."); a.stick(arrow, 23, 8, 1.2, -1.57, 2)
a.fill(20, 22, 0, 9, "."); a.ground(20, 22, 4); a.fill(24, 26, 6, 15, "."); a.fill(24, 26, 4, 7, "="); a.put(24, 7, "x"); a.put(24, 10, "oo")
a.fill(30, 32, 4, 11, "r"); a.ground(32, 44, 4); a.put(33, 4, "1"); a.put(36, 4, "2"); a.put(38, 8, "bbb"); a.put(38, 10, "ooo"); a.put(41, 12, "O"); a.put(42, 4, "1")
a.fill(26, 30, 8, 9, "-"); a.put(27, 9, "oo"); a.fill(46, 48, 0, 5, "="); a.put(50, 5, "rrr"); a.put(54, 5, "bbb"); a.put(50, 7, "ooo"); a.put(54, 7, "ooo"); a.put(47, 8, "x")
a.put(50, 2, "==="); a.put(54, 2, "==="); a.ground(58, 72, 5); a.put(60, 5, "c"); a.put(64, 5, "1"); a.put(67, 9, "B!B"); a.stick(bolt, 62.5, 9.5, 1.6, 0.2, 2)
a.fill(72, 74, 0, 12, "="); a.fill(68, 70, 9, 10, "."); a.put(67, 9, "B!B"); a.put(71, 5, "s"); a.ground(74, 82, 8); a.put(76, 8, "4"); a.put(74, 12, "oo"); a.put(79, 11, "O")
a.fill(84, 87, 0, 6, "="); a.fill(89, 92, 0, 4, "="); a.put(85, 7, "oo"); a.put(90, 5, "oo"); a.ground(94, 112, 5); a.put(98, 5, "5"); a.put(104, 5, "1"); a.fill(110, 112, 5, 8, "="); a.put(101, 9, "?B?"); a.put(101, 12, "---"); a.put(102, 13, "O")
a.put(114, 7, "H"); a.put(121, 8, "H"); a.arc(113, 10, 4, 1); a.arc(120, 11, 4, 1); a.ground(127, 150, 5); a.put(130, 5, "1"); a.put(133, 5, "^^"); a.put(137, 5, "2"); a.put(144, 5, "G"); a.stick(crown, 141, 10.5, 1.8, 0, 2)

a = level("Biscuit Bridge", "canyon", 152)
a.ground(0, 14, 6); a.put(3, 6, "P"); a.put(9, 6, "oo"); a.put(16, 6, "CCCC"); a.put(22, 6, "CCCC"); a.put(28, 7, "CCCC"); a.put(17, 8, "oo"); a.put(23, 8, "oo"); a.put(29, 9, "oo"); a.stick(drop, 20, 11, 1.4, 0, 5)
a.ground(34, 46, 6); a.put(36, 6, "5"); a.put(42, 6, "1"); a.put(38, 10, "?!?"); a.put(38, 13, "ooo"); a.put(48, 7, "CCC"); a.put(52, 9, "CCC"); a.put(56, 11, "CCC"); a.put(57, 14, "O"); a.put(53, 11, "o")
a.fill(61, 64, 0, 9, "w"); a.ground(64, 80, 5); a.put(65, 5, "c"); a.put(69, 5, "1"); a.put(71, 5, "4"); a.put(75, 5, "1"); a.put(70, 8, "------"); a.put(71, 9, "oooo"); a.put(78, 5, "s"); a.put(77, 13, "---"); a.put(78, 14, "O")
a.put(82, 6, "CC"); a.put(85, 8, "3"); a.put(87, 6, "CC"); a.put(92, 6, "CC"); a.put(97, 6, "CC"); a.put(82, 8, "oo"); a.put(92, 8, "oo"); a.put(95, 9, "3")
a.ground(101, 116, 5); a.put(103, 5, "5"); a.put(108, 5, "5"); a.put(105, 9, "BB?BB"); a.put(105, 12, "ooooo"); a.fill(114, 116, 5, 7, "w"); a.stick(smile, 112, 11, 1.6, -0.2, 1)
a.put(118, 7, "CC"); a.put(121, 9, "CC"); a.put(124, 11, "CC"); a.put(127, 13, "CC"); a.put(128, 15, "O"); a.put(118, 9, "o"); a.put(121, 11, "o"); a.put(124, 13, "o"); a.fill(118, 130, 0, 3, "w"); a.put(122, 3, "1"); a.put(126, 3, "1")
a.ground(130, 152, 5); a.put(136, 5, "2"); a.put(139, 5, "1"); a.put(146, 5, "G"); a.stick(heart, 143, 10, 1.6, 0.1, 0)

a = level("Paper Wind", "canyon", 150, 22)
a.ground(0, 14, 4); a.put(3, 4, "P"); a.put(8, 4, "1"); a.put(15, 3, "=f="); a.put(16, 7, "o"); a.put(16, 9, "o"); a.ground(18, 28, 9); a.put(22, 9, "2"); a.put(24, 13, "!"); a.stick(note, 20, 13, 1.5, 0.2, 4)
a.put(30, 7, "=f="); a.put(35, 9, "=f="); a.put(31, 12, "o"); a.put(31, 14, "o"); a.put(36, 14, "o"); a.put(36, 16, "O"); a.ground(40, 54, 10); a.put(42, 10, "1"); a.put(45, 10, ">>>>>>"); a.fill(45, 51, 9, 10, ">"); a.fill(45, 51, 10, 11, "."); a.put(46, 13, "^^^^"); a.put(46, 13, "    "); a.fill(46, 50, 13, 14, "."); a.put(47, 11, "oo"); a.put(52, 10, "4")
a.ground(56, 66, 8); a.put(57, 8, "c"); a.put(62, 11, "3"); a.fill(66, 68, 0, 14, "="); a.put(64, 8, "s"); a.put(64, 15, "o"); a.fill(68, 78, 0, 6, "="); a.put(70, 6, "1"); a.put(74, 6, "1"); a.fill(69, 76, 5, 6, "<"); a.put(71, 9, "----"); a.put(72, 10, "ooo")
a.put(79, 5, "=f="); a.put(80, 9, "o"); a.put(80, 11, "o"); a.put(83, 12, "-----"); a.put(84, 13, "3"); a.put(90, 10, "V"); a.put(94, 12, "CC"); a.put(98, 12, "CC"); a.put(95, 16, "O"); a.put(94, 14, "oo"); a.put(98, 14, "oo")
a.ground(102, 116, 9); a.put(104, 9, "5"); a.put(110, 9, "2"); a.put(107, 13, "B?B"); a.put(107, 16, "---"); a.put(108, 17, "o"); a.put(118, 6, "=f="); a.put(123, 5, "=f="); a.put(119, 10, "o"); a.put(119, 12, "o"); a.put(124, 10, "o"); a.put(124, 14, "O")
a.ground(128, 150, 6); a.put(131, 6, "1"); a.put(134, 6, "^^"); a.put(143, 6, "G"); a.stick(sun, 139, 13, 2.4, 0, 2)

# ---------------- 3: The workshop at night
a = level("Lights Out", "night", 152)
a.ground(0, 12, 4); a.put(3, 4, "P"); a.fill(12, 26, 0, 4, "w"); a.fill(13, 24, 3, 4, ">"); a.put(16, 4, "^"); a.put(21, 4, "^"); a.put(15, 7, "ooo"); a.put(20, 7, "ooo"); a.stick(moon, 8, 10, 2.0, 0, 2)
a.fill(26, 30, 0, 6, "w"); a.put(28, 10, "!"); a.fill(32, 44, 0, 5, "w"); a.fill(33, 42, 4, 5, "<"); a.put(36, 5, "4"); a.put(40, 5, "1"); a.put(34, 8, "oo"); a.put(38, 8, "---"); a.put(39, 9, "oo"); a.fill(36, 42, 12, 13, "w"); a.put(36, 11, "vvvvvv"); a.put(39, 13, "O"); a.put(33, 10, "--")
a.put(46, 5, "H"); a.arc(45, 7, 5, 1); a.fill(52, 54, 0, 8, "w"); a.fill(57, 59, 5, 18, "w"); a.fill(54, 57, 0, 3, "w"); a.put(55, 3, "s"); a.fill(57, 59, 5, 11, "."); a.put(55, 9, "o"); a.put(55, 11, "o"); a.fill(57, 59, 0, 10, "w")
a.fill(57, 59, 11, 18, "."); a.ground(59, 74, 5); a.put(60, 5, "c"); a.put(64, 5, "5"); a.put(70, 5, "2"); a.put(65, 9, "B?B?"); a.stick(ring, 62.5, 10, 1.6, 0, 5)
a.put(76, 6, "rrr"); a.put(80, 7, "bbb"); a.put(84, 8, "rrr"); a.put(73, 8, "x"); a.put(76, 3, "www"); a.put(80, 3, "www"); a.put(84, 3, "www"); a.put(76, 8, "ooo"); a.put(84, 10, "ooo"); a.put(81, 11, "O"); a.put(81, 4, "4")
a.fill(89, 104, 0, 6, "w"); a.fill(90, 102, 5, 6, ">"); a.put(94, 6, "^^"); a.put(99, 6, "^^"); a.put(93, 11, "vvvvv"); a.fill(93, 98, 12, 13, "w"); a.put(94, 9, "oo"); a.put(99, 9, "oo")
a.put(107, 7, "CC"); a.put(110, 11, "3"); a.put(112, 8, "CC"); a.put(117, 9, "V"); a.put(117, 14, "O"); a.fill(121, 126, 0, 10, "w"); a.put(123, 10, "4"); a.put(122, 13, "ooo")
a.ground(128, 152, 5); a.put(131, 5, "1"); a.put(134, 5, "1"); a.put(137, 5, "5"); a.put(145, 5, "G"); a.stick(star, 141, 11, 1.8, 0.3, 2)

a = level("Lock and Thread", "night", 146)
a.ground(0, 20, 4); a.put(3, 4, "P"); a.put(8, 8, "-----"); a.put(9, 9, "k"); a.put(11, 9, "o"); a.put(6, 6, "--"); a.put(12, 4, "1"); a.fill(18, 20, 4, 6, "D"); a.fill(18, 20, 6, 18, "w"); a.stick(ring, 15.5, 8.5, 1.3, 0, 2)
a.ground(20, 34, 4); a.put(24, 4, "2"); a.put(28, 4, "1"); a.put(25, 8, "?B!"); a.put(32, 4, "s"); a.put(30, 12, "----"); a.put(31, 13, "O"); a.fill(36, 40, 0, 6, "w"); a.fill(42, 46, 0, 8, "w"); a.put(37, 7, "oo"); a.put(43, 8, "4"); a.put(43, 11, "oo")
a.ground(48, 74, 5); a.put(49, 5, "c"); a.fill(62, 64, 5, 7, "D"); a.fill(62, 64, 7, 18, "w"); a.put(52, 8, "---"); a.put(56, 10, "---"); a.put(52, 12, "---"); a.put(56, 14, "--"); a.put(57, 15, "k"); a.put(53, 9, "o"); a.put(57, 11, "o"); a.put(53, 13, "o"); a.put(58, 5, "4")
a.put(67, 5, "1"); a.put(70, 5, "5"); a.put(67, 9, "?B?"); a.put(76, 6, "H"); a.arc(75, 9, 4, 1); a.put(82, 7, "=f="); a.put(83, 11, "o"); a.put(83, 13, "O"); a.ground(87, 100, 7); a.put(87, 7, "c"); a.put(90, 7, "1"); a.put(93, 11, "x"); a.put(97, 7, "2")
a.fill(100, 102, 7, 13, "r"); a.fill(100, 102, 13, 18, "w"); a.fill(100, 102, 0, 7, "w"); a.put(102, 6, "bbbb"); a.put(107, 6, "bbbb"); a.put(103, 8, "oo"); a.put(108, 8, "oo"); a.fill(102, 111, 0, 2, "w"); a.stick(bolt, 95, 13.6, 1.3, 0, 2)
a.fill(112, 116, 0, 7, "w"); a.put(113, 7, "c"); a.put(118, 7, "CC"); a.put(121, 9, "CC"); a.put(119, 12, "O"); a.ground(125, 146, 5); a.put(129, 5, "1"); a.put(132, 5, "^^"); a.put(140, 5, "G"); a.stick(heart, 136, 10, 1.6, 0.2, 1)

a = level("The Iron", "night", 96)
a.ground(0, 14, 4); a.put(3, 4, "P"); a.put(8, 8, "!"); a.fill(16, 20, 0, 6, "w"); a.put(17, 7, "oo"); a.fill(22, 26, 0, 8, "w"); a.put(23, 8, "4"); a.put(23, 11, "O"); a.fill(28, 40, 0, 6, "w"); a.fill(29, 38, 5, 6, "<"); a.put(33, 6, "5"); a.put(32, 10, "-----"); a.put(33, 11, "ooo")
a.put(43, 6, "CC"); a.put(47, 7, "CC"); a.put(51, 6, "CC"); a.put(47, 10, "O"); a.ground(55, 90, 5); a.put(56, 5, "c"); a.put(59, 9, "!"); a.put(74, 5, "I"); a.put(85, 5, "s"); a.put(85, 14, "O"); a.fill(88, 90, 5, 14, "w"); a.ground(90, 96, 5); a.stick(bolt, 58, 12, 1.6, 0.2, 2)

# ---------------- and one that goes up
a = level("Cotton Peak", "snow", 48, 40)
a.ground(0, 48, 3); a.put(5, 3, "P"); a.fill(0, 1, 3, 40, "="); a.fill(47, 48, 3, 40, "="); a.put(14, 3, "1"); a.put(20, 3, "2"); a.put(10, 6, "-----"); a.put(11, 7, "ooo"); a.put(18, 8, "-----"); a.put(20, 9, "o"); a.fill(26, 31, 3, 10, "="); a.put(27, 10, "4"); a.put(27, 13, "ooo")
a.put(34, 11, "CC"); a.put(38, 12, "CC"); a.put(42, 13, "-----"); a.put(44, 14, "O"); a.put(35, 15, "------"); a.put(37, 16, "1"); a.put(30, 17, "---"); a.put(31, 18, "o"); a.put(25, 18, "H"); a.fill(12, 20, 18, 19, "="); a.put(13, 19, "c"); a.put(17, 19, "1"); a.put(8, 19, "=f="); a.put(9, 23, "o"); a.put(9, 25, "o"); a.put(3, 22, "---"); a.put(4, 23, "O")
a.put(12, 26, "-----"); a.put(14, 29, "3"); a.put(19, 27, "V"); a.fill(24, 30, 28, 29, "="); a.put(26, 29, "2"); a.put(27, 33, "?"); a.put(33, 30, "CC"); a.put(37, 31, "CC"); a.put(41, 32, "-----"); a.put(44, 33, "O"); a.fill(24, 38, 34, 35, "="); a.put(39, 34, "-"); a.put(35, 35, "1"); a.put(27, 35, "G"); a.stick(star, 31, 38, 1.8, 0.2, 2); a.stick(flower, 6, 9, 1.8, 0, 5)
order = ["First Stitches", "Shelf Life", "Moth Season", "Cardboard Cut", "Biscuit Bridge", "Paper Wind", "Cotton Peak", "Lights Out", "Lock and Thread", "The Iron"]
by = {l.name: l.out() for l in all_}
here = os.path.dirname(os.path.abspath(__file__)); json.dump([by[n] for n in order], open(os.path.join(here, "../../games/scraps/levels.json"), "w"), separators=(",", ":"))
if __name__ == "__main__":
    import sys
    for n in order:
        l = by[n]; t = "".join(l["rows"]); print(n, len(l["rows"][0]), "x", len(l["rows"]), "gold", t.count("O"), "start", t.count("P"), "end", t.count("G") + t.count("I"))
        if len(sys.argv) > 1: print("\n".join(l["rows"]))
