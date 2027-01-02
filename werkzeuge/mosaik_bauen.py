#!/usr/bin/env python3
"""Legt die Mosaike der Menüs: Wand, Flechtband, Schrift, Schriftzug und die kleinen Teile.
Das Licht kommt überall von links oben. Ein Stein ist T groß, das Spiel zeichnet ihn 6,12 Einheiten groß (Mosaik.STEIN).
Ergebnis: oberflaeche/mosaik/*.webp und oberflaeche/mosaik/schrift.json. Braucht numpy, scipy, shapely und Pillow:
python3 werkzeuge/mosaik_bauen.py [wand band schrift logo teile rosette]"""
import json, math, os, random, sys
from multiprocessing import Pool
import numpy as np
from PIL import Image, ImageDraw
from scipy.interpolate import splev, splprep
from scipy.ndimage import binary_closing, gaussian_filter as gf
from shapely.affinity import translate as verschiebe
from shapely.geometry import Polygon, box
from shapely.ops import unary_union

ZIEL = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'oberflaeche', 'mosaik')
T = 8.5  # Steingröße beim Rechnen
AUS = 2  # Bildpunkte je Recheneinheit im Ergebnis
FARBEN = dict(
    w=[(238, 230, 212), (228, 218, 196), (244, 238, 224), (216, 204, 180)],  # weiß
    k=[(62, 66, 70), (74, 78, 80), (52, 55, 60), (88, 88, 86)],  # Schiefer
    r=[(178, 84, 56), (162, 70, 48), (192, 100, 68), (150, 66, 50)],  # Terrakotta
    h=[(222, 108, 68), (232, 124, 82), (210, 94, 58), (238, 136, 96)],  # helle Terrakotta
    o=[(142, 128, 98), (128, 116, 88), (156, 140, 110)],  # Ocker
    c=[(236, 228, 211), (231, 221, 202), (240, 233, 218), (226, 215, 194)],  # Wand
    n=[(244, 242, 238), (232, 230, 226), (252, 250, 247)],  # neutral, das Spiel färbt es ein
)
DUNKLE_FUGE = (40, 42, 45)


class Feld:
    """Leinwand aus Steinen. bleibt(x, y) sagt, ob ein Stein dort liegen darf."""
    bleibt = None

    def __init__(s, w, h, S=3, same=1, fuge=(120, 106, 90)):
        s.w, s.h, s.S, s.fuge, s.R = w, h, S, fuge, random.Random(same)
        gr = (round(w * S), round(h * S))
        s.bild, s.maske = Image.new('RGB', gr, fuge), Image.new('L', gr, 0)
        s.d, s.dm = ImageDraw.Draw(s.bild), ImageDraw.Draw(s.maske)

    def flaeche(s, p, farbe):
        q = [(x * s.S, y * s.S) for x, y in p]
        s.d.polygon(q, fill=farbe)
        s.dm.polygon(q, fill=255)

    def grund(s, p):
        q = [(x * s.S, y * s.S) for x, y in p]
        s.d.polygon(q, fill=s.fuge)
        s.dm.polygon(q, fill=0)

    def gebrochen(s, p, von, bis):
        o = []
        for i in range(4):
            a, b, c = p[i - 1], p[i], p[(i + 1) % 4]
            f = s.R.uniform(von, bis)
            o += [(b[0] + (a[0] - b[0]) * f, b[1] + (a[1] - b[1]) * f), (b[0] + (c[0] - b[0]) * f, b[1] + (c[1] - b[1]) * f)]
        return o

    def viereck(s, p, k, luft=.085, krumm=.07):
        R = s.R
        cx, cy = sum(x for x, _ in p) / 4, sum(y for _, y in p) / 4
        if s.bleibt and not s.bleibt(cx, cy):
            return
        q = [(cx + (x - cx) * (1 - 2 * luft) + R.uniform(-1, 1) * krumm * T, cy + (y - cy) * (1 - 2 * luft) + R.uniform(-1, 1) * krumm * T) for x, y in p]
        o, g = s.gebrochen(q, .08, .2), R.uniform(.93, 1.06)
        s.flaeche(o, tuple(int(min(255, v * g + R.uniform(-4, 4))) for v in R.choice(FARBEN[k])))

    def stein(s, x, y, w, k):
        """Gleich großer, fast quadratischer Stein"""
        R, h = s.R, T * .435
        w += R.uniform(-.035, .035)
        c, d = math.cos(w) * h, math.sin(w) * h
        p = [(x + a * c - b * d + R.uniform(-.28, .28), y + a * d + b * c + R.uniform(-.28, .28)) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
        o, g = s.gebrochen(p, .05, .11), R.uniform(.94, 1.06)
        s.flaeche(o, tuple(int(min(255, v * g)) for v in R.choice(FARBEN[k])))

    def vieleck(s, p, k, fuge=.075):
        """Zugeschnittener Stein: Der Umriss wird um die Fuge kleiner und an den Ecken etwas abgeschlagen"""
        R = s.R
        q = Polygon(p).buffer(-(fuge + .03) * T, join_style=2).simplify(.05 * T).buffer(.03 * T, join_style=1, quad_segs=1)
        g, farbe = R.uniform(.93, 1.06), R.choice(FARBEN[k])
        for t in teile_von(q):
            s.flaeche([(x + R.uniform(-.15, .15), y + R.uniform(-.15, .15)) for x, y in list(t.exterior.coords)[:-1]], tuple(int(min(255, v * g)) for v in farbe))

    def reihen(s, x0, y0, x1, y1, k):
        n = max(1, round((y1 - y0) / T))
        hoch = (y1 - y0) / n
        for j in range(n):
            x = x0 - s.R.uniform(0, T * .6)
            while x < x1:
                b = T * s.R.uniform(.85, 1.2)
                a, e = max(x, x0), min(x + b, x1)
                if e - a > T * .3:
                    y = y0 + j * hoch
                    s.viereck([(a, y), (e, y), (e, y + hoch), (a, y + hoch)], k)
                x += b

    def streifen(s, f, t0, t1, ab, farben, n=600):
        """Entlang der Kurve f(t) je Spur ein Streifen Steine zwischen Abstand ab[i] und ab[i+1]"""
        P = np.array([f(t) for t in np.linspace(t0, t1, n)])
        D = np.gradient(P, axis=0)
        D /= np.linalg.norm(D, axis=1)[:, None]
        N = np.stack([-D[:, 1], D[:, 0]], 1)
        s.grund([*map(tuple, P + N * ab[0]), *map(tuple, (P + N * ab[-1])[::-1])])
        for i, k in enumerate(farben):
            A, B = P + N * ab[i], P + N * ab[i + 1]
            L = np.r_[0, np.cumsum(np.linalg.norm(np.diff((A + B) / 2, axis=0), axis=1))]
            m = max(1, round(L[-1] / T))
            e = np.linspace(0, L[-1], m + 1)
            ort = lambda Z, l: (np.interp(l, L, Z[:, 0]), np.interp(l, L, Z[:, 1]))
            for q in range(m):
                s.viereck([ort(A, e[q]), ort(A, e[q + 1]), ort(B, e[q + 1]), ort(B, e[q])], k)

    def fertig(s, deckung=None, von_rechts=False):
        """Licht auf die Steine. Gibt RGB oder, mit Deckung, RGBA zurück."""
        c, m, S = np.asarray(s.bild).astype(float), np.asarray(s.maske) / 255., s.S
        n = np.random.default_rng(3)
        gy, gx = np.gradient(gf(m, 1.1 * S))
        licht = ((-gx if von_rechts else gx) + gy * 1.2) * S
        grob, fein = gf(n.normal(size=m.shape), 9 * S), gf(n.normal(size=m.shape), .7 * S)
        c *= (1 + licht * .55 + grob / grob.std() * .022 + fein / fein.std() * .022 * m)[..., None]
        c *= (1 - .35 * np.clip(gf(1 - m, 1.5 * S), 0, 1) * (1 - m))[..., None]
        im = Image.fromarray(np.clip(c, 0, 255).astype('uint8'))
        if deckung is not None:
            im = im.convert('RGBA')
            im.putalpha(Image.fromarray((np.clip(deckung, 0, 1) * 255).astype('uint8')))
        return im.resize((round(s.w * AUS), round(s.h * AUS)), Image.LANCZOS)


def speichere(im, name, guete=90):
    pfad = os.path.join(ZIEL, name + '.webp')
    im.save(pfad, quality=guete, method=6, exact=False)
    print('%-20s %s %d KB' % (name, im.size, os.path.getsize(pfad) // 1024))


def wand():
    """Kachel der hellen Wand, nach allen Seiten fortsetzbar"""
    B, H = 680, 72 * T
    rand = 2 * T
    f = Feld(B + 2 * rand, H + 2 * rand, same=5, fuge=(196, 183, 160))
    for j in range(72):  # jeder Stein liegt auch auf der anderen Seite der Naht noch einmal, genau gleich
        breiten = [f.R.uniform(.85, 1.2) for _ in range(78)]
        x = f.R.uniform(0, T)
        for b in breiten:
            b *= B / sum(breiten)
            stand = f.R.getstate()
            for dx in (-B, 0, B):
                for dy in (-H, 0, H):
                    x0, y0 = x + dx + rand, j * T + dy + rand
                    if -2 * T < x0 < B + 2 * rand and -T < y0 < H + 2 * rand:
                        f.R.setstate(stand)
                        f.viereck([(x0, y0), (x0 + b, y0), (x0 + b, y0 + T), (x0, y0 + T)], 'c')
            x += b
    r_ = round(rand * AUS)
    a = np.asarray(f.fertig()).astype(float)[r_:-r_, r_:-r_]
    hell = (a.mean(2) > 100)[..., None] * .87  # ruhig und gleichmäßig, die Fugen sieht man nur von Nahem
    a = a * (1 - hell) + np.array((232, 224, 207)) * hell
    z = np.random.default_rng(3)
    hoehe = sum(v * (lambda n: n / n.std())(gf(z.normal(size=(a.shape[0] // 8, a.shape[1] // 8)), sig * AUS / 8, mode='wrap')) for sig, v in ((110, 1.), (40, .3)))
    g = (np.roll(hoehe, -1, 0) - np.roll(hoehe, 1, 0)) + (np.roll(hoehe, -1, 1) - np.roll(hoehe, 1, 1))
    g = np.asarray(Image.fromarray(np.pad(g / g.std(), 2, mode='wrap').astype('float32')).resize((a.shape[1] + 32, a.shape[0] + 32), Image.BICUBIC))[16:-16, 16:-16]
    speichere(Image.fromarray(np.clip(a * (1 + .003 * np.clip(g, -2, 2))[..., None], 0, 255).astype('uint8')), 'wand', 88)


P, A, WELLEN = 72, 24, 14  # Länge und Höhe einer halben Welle des Flechtbands
BAND_BREIT, MITTE, LANG = 200, 76, P * WELLEN


def band(quer=False):
    """Flechtband mit ausgebrochener Kante rechts und Schatten dahinter, oben und unten fortsetzbar.
    quer: dasselbe liegend, die ausgebrochene Kante oben"""
    rand, H = 1.5 * P, LANG + 3 * P
    f = Feld(BAND_BREIT, H, same=5, fuge=(112, 98, 82))
    z = random.Random(8)
    v = [z.uniform(-1, 1) for _ in range(28)]

    def kante(y):
        y = (y - rand) % LANG
        i, t = int(y // 36) % 28, (y % 36) / 36
        return MITTE + 71 + 13 * (v[i] * (1 - t) + v[(i + 1) % 28] * t) - (0 if quer else 34 * math.exp(-((y - 720) / 60) ** 2) + 22 * math.exp(-((y - 150) / 46) ** 2))
    f.bleibt = lambda x, y: x < kante(y)
    b = A + T * 3.05
    # Alles in Stücken zwischen den Nahtstellen, damit an der Naht nur Fugen liegen
    for y0, y1 in ((0, rand), (rand, rand + LANG), (rand + LANG, H)):
        f.reihen(MITTE - b, y0, MITTE + b, y1, 'k')
        f.reihen(MITTE + b + 3 * T, y0, BAND_BREIT, y1, 'c')
        for s in (-1, 1):
            for c, k in ((b + T * .5, 'w'), (b + T * 1.5, 'r'), (b + T * 2.5, 'w')):
                f.streifen(lambda t, c=c, s=s, y0=y0, y1=y1: (MITTE + s * c, y0 + (y1 - y0) * t), 0, 1, [-T / 2, T / 2], [k], n=40)
    farben = ('k', 'w', 'r', 'o', 'k')
    ab = [(i - len(farben) / 2) * T * .86 for i in range(len(farben) + 1)]
    y_ = lambda u: u * P + P  # u = h + .5 liegt auf der Naht
    for h in range(-1, WELLEN + 2):
        oben = 0 if h % 2 else math.pi
        for ph in (oben + math.pi, oben):
            f.streifen(lambda u, ph=ph: (MITTE + A * math.sin(math.pi * u + ph), y_(u)), h + .5, h + 1.5, ab, farben)
    for h in range(0, WELLEN + 2):
        cy, r = y_(h + .5), T * .45
        f.grund([(MITTE + x * r * 1.35, cy + y * r * 1.35) for x, y in ((-1, 0), (0, -1), (1, 0), (0, 1))])
        f.viereck([(MITTE + x * r, cy + y * r) for x, y in ((-1, -1), (1, -1), (1, 1), (-1, 1))], 'w')
    m = np.asarray(f.maske) > 0
    a = gf(binary_closing(np.pad(m, 15, mode='edge'), iterations=15)[15:-15, 15:-15].astype(float), 1)
    a[:, :int((MITTE - b - 3 * T) * f.S)] = 0
    im = np.asarray(f.fertig(a, von_rechts=quer)).astype(float)
    farbe, a = im[..., :3], im[..., 3] / 255
    x = np.arange(im.shape[1]) / AUS
    wolbung = np.clip((x - MITTE) / (b + 3 * T), -1, 1) * (-1 if quer else 1)
    farbe = farbe * (1.03 - .13 * wolbung - .10 * wolbung ** 2)[None, :, None]
    # Dicke der Wand und weicher Schatten, schon mit eingerechnet
    def unter(dx, dy, weich, staerke, ton):
        nonlocal farbe, a
        s = np.roll(np.pad(a, ((0, 0), (40, 0)), mode='edge')[:, 40 - dx * AUS:][:, :a.shape[1]] if dx > 0 else a, dy * AUS, 0)
        s = gf(s, weich * AUS, mode=('wrap', 'nearest')) * staerke if weich else s * staerke
        s[:, :MITTE * AUS] = 0
        n = a + s * (1 - a)
        farbe = (farbe * a[..., None] + np.array(ton) * (s * (1 - a))[..., None]) / np.maximum(n, 1e-4)[..., None]
        a = n
    for i, ton in ((1, (74, 59, 46)), (2, (58, 45, 35))):
        unter(i, i if not quer else -i, 0, 1, ton)
    unter(*((5, 0, 5, .5) if quer else (9, 8, 9, .6)), (28, 18, 11))
    o = np.dstack([farbe, a * 255])
    y0 = int(rand * AUS)
    o = o[y0:y0 + LANG * AUS].copy()
    im = Image.fromarray(np.clip(o, 0, 255).astype('uint8'), 'RGBA')
    # Das Auge genau auf der Naht: oben die Hälfte vom unteren Ende übernehmen
    n = int(T * 1.0) * AUS
    ganz = Image.fromarray(np.clip(np.dstack([farbe, a * 255])[y0 + LANG * AUS:y0 + LANG * AUS + n], 0, 255).astype('uint8'), 'RGBA')
    k = (int(MITTE - T * .7) * AUS, 0, int(MITTE + T * .7) * AUS, n)
    im.paste(ganz.crop(k), k[:2])
    speichere(im.transpose(Image.ROTATE_90) if quer else im, 'band_quer' if quer else 'band')


# --- Schrift: Striche aus passend geschnittenen Steinen. Wo zwei Striche zusammenkommen, wird der spätere am früheren abgeschnitten,
# so bleibt nirgends eine Lücke. l = gerader Strich (wird an beiden Enden verlängert), c = Kurve, o = geschlossene Kurve.
# Angaben in Steinen, die Mitte des Strichs läuft oben auf 0 und unten auf 6.
L = lambda *p: ('l', p)
C = lambda *p: ('c', p)
M = lambda von, bis, *p: ('l', p, von, bis)  # gerader Strich, links und rechts senkrecht begrenzt: So treffen sich zwei Schrägen sauber in der Mitte
_st = L((0, 0), (0, 6))
_p = C((0, 0), (1.6, 0), (2.9, .35), (3.5, 1.6), (2.9, 2.9), (1.6, 3.25), (0, 3.25))
_o = ('o', ((2.1, 0), (3.55, .8), (4.2, 3), (3.55, 5.2), (2.1, 6), (.65, 5.2), (0, 3), (.65, .8)))
_u = C((0, -.6), (0, 1.5), (0, 3.9), (.55, 5.35), (2, 6), (3.45, 5.35), (4, 3.9), (4, 1.5), (4, -.6))
_s = C((3.5, 1.15), (2.9, .25), (1.75, 0), (.5, .35), (.1, 1.45), (.7, 2.5), (1.8, 3), (3, 3.5), (3.55, 4.6), (3, 5.65), (1.75, 6), (.5, 5.7), (-.05, 4.8))
_c = C((4, 1.2), (3.3, .3), (2.1, 0), (.65, .8), (0, 3), (.65, 5.2), (2.1, 6), (3.3, 5.7), (4, 4.8))
_a = [M(-9, 2.2, (2.2, 0), (0, 6)), M(2.2, 99, (2.2, 0), (4.4, 6)), L((1.35, 4.2), (3.05, 4.2))]
auf = lambda x: ('p', ((x, -1.75),))  # Punkte der Umlaute
ZEICHEN = {
    'A': (4.4, _a), 'Ä': (4.4, [*_a, auf(.7), auf(3.7)]),
    'B': (3.7, [_st, C((0, 0), (1.5, 0), (2.7, .3), (3.2, 1.45), (2.7, 2.6), (1.5, 2.95), (0, 2.95)), C((0, 2.95), (1.7, 2.95), (3.1, 3.35), (3.7, 4.5), (3.1, 5.65), (1.7, 6), (0, 6))]),
    'C': (3.9, [_c]),
    'D': (4.1, [_st, C((0, 0), (1.6, 0), (3.3, .75), (4.1, 3), (3.3, 5.25), (1.6, 6), (0, 6))]),
    'E': (3, [_st, L((0, 0), (3, 0)), L((0, 6), (3, 6)), L((0, 3), (2.4, 3))]),
    'F': (3, [_st, L((0, 0), (3, 0)), L((0, 3), (2.4, 3))]),
    'G': (4.1, [C((4, 1.2), (3.3, .3), (2.1, 0), (.65, .8), (0, 3), (.65, 5.2), (2.1, 6), (3.3, 5.75), (4.05, 5)), L((4.1, 3.6), (4.1, 5.3)), L((2.9, 3.4), (4.1, 3.4))]),
    'H': (4, [_st, L((4, 0), (4, 6)), L((0, 3), (4, 3))]),
    'I': (0, [_st]),
    'J': (2.9, [C((2.9, -.6), (2.9, 1.5), (2.9, 4), (2.4, 5.5), (1.3, 6), (.3, 5.6), (-.2, 4.7))]),
    'K': (3.8, [_st, L((3.7, 0), (.3, 3.5)), L((1.5, 2.3), (3.9, 6))]),
    'L': (3, [_st, L((0, 6), (3, 6))]),
    'M': (5, [_st, L((5, 0), (5, 6)), M(0, 2.5, (.1, 0), (2.5, 3.9)), M(2.5, 5, (4.9, 0), (2.5, 3.9))]),
    'N': (4.2, [_st, L((4.2, 0), (4.2, 6)), M(0, 4.2, (.1, 0), (4.1, 6))]),
    'O': (4.2, [_o]), 'Ö': (4.2, [_o, auf(.7), auf(3.5)]),
    'P': (3.5, [_st, _p]),
    'Q': (4.3, [_o, L((2.7, 4.3), (4.3, 6.1))]),
    'R': (3.7, [_st, _p, L((1.7, 3.3), (3.7, 6))]),
    'S': (3.5, [_s]),
    'T': (4.2, [L((0, 0), (4.2, 0)), L((2.1, 0), (2.1, 6))]),
    'U': (4, [_u]), 'Ü': (4, [_u, auf(.5), auf(3.5)]),
    'V': (4.4, [M(-9, 2.2, (0, 0), (2.2, 6)), M(2.2, 99, (4.4, 0), (2.2, 6))]),
    'W': (6, [M(-9, 1.55, (0, 0), (1.55, 6)), M(4.45, 99, (6, 0), (4.45, 6)), M(1.55, 3, (3, .3), (1.55, 6)), M(3, 4.45, (3, .3), (4.45, 6))]),
    'X': (4.2, [L((0, 0), (4.2, 6)), L((4.2, 0), (0, 6))]),
    'Y': (4.4, [M(-9, 2.2, (0, 0), (2.2, 3.2)), M(2.2, 99, (4.4, 0), (2.2, 3.2)), L((2.2, 3.6), (2.2, 6))]),
    'Z': (4, [L((0, 0), (4, 0)), L((0, 6), (4, 6)), L((3.8, 0), (.2, 6))]),
    '0': (3.8, [('o', ((1.9, 0), (3.25, .8), (3.8, 3), (3.25, 5.2), (1.9, 6), (.55, 5.2), (0, 3), (.55, .8)))]),
    '1': (1.6, [L((1.6, 0), (1.6, 6)), L((1.5, .1), (.3, 1.2))]),
    '2': (3.5, [L((0, 6), (3.5, 6)), C((-.05, 1.35), (.5, .35), (1.75, 0), (3, .4), (3.4, 1.6), (2.8, 2.9), (1.5, 4.3), (.3, 5.7))]),
    '3': (3.5, [C((0, .9), (.7, .2), (1.75, 0), (2.9, .35), (3.25, 1.45), (2.6, 2.6), (1.5, 2.95)), C((1.5, 2.95), (2.7, 3.2), (3.5, 4.4), (3, 5.6), (1.7, 6), (.6, 5.75), (-.1, 4.95))]),
    '4': (4.1, [L((3, 0), (3, 6)), L((0, 4.3), (4.1, 4.3)), ('l', ((2.8, 0), (.2, 4.1)), -9, 99, 4.3)]),
    '5': (3.5, [L((.3, 0), (3.2, 0)), L((.3, 0), (.15, 2.6)), C((.1, 2.75), (1.7, 2.35), (3, 2.9), (3.5, 4.2), (3, 5.5), (1.7, 6), (.6, 5.8), (-.1, 5.1))]),
    '6': (3.7, [C((3.1, .1), (1.7, .6), (.5, 2), (0, 4), (.5, 5.4), (1.8, 6), (3.2, 5.4), (3.7, 4.2), (3.2, 3), (1.9, 2.5), (.6, 3.1))]),
    '7': (3.7, [L((0, 0), (3.7, 0)), L((3.5, 0), (1.2, 6))]),
    '8': (3.6, [('o', ((1.8, 0), (2.9, .4), (3.3, 1.5), (2.8, 2.5), (1.8, 2.9), (.8, 2.5), (.3, 1.5), (.7, .4))), ('o', ((1.8, 2.9), (3.1, 3.35), (3.6, 4.5), (3.1, 5.6), (1.8, 6), (.5, 5.6), (0, 4.5), (.5, 3.35)))]),
    '9': (3.7, [C((.6, 5.9), (2, 5.4), (3.2, 4), (3.7, 2), (3.2, .6), (1.9, 0), (.5, .6), (0, 1.8), (.5, 3), (1.8, 3.5), (3.1, 2.9))]),
    ':': (0, [('p', ((0, 1.6),)), ('p', ((0, 4.8),))]), '.': (0, [('p', ((0, 6),))]), '-': (2, [L((0, 3.1), (2, 3.1))]), ' ': (1, []),
}


def teile_von(g):
    return [q for q in getattr(g, 'geoms', [g]) if q.geom_type == 'Polygon' and q.area > .004]


def fuege(stuecke, klein=.34, gross=1.9):
    """Splitter dem Nachbarn zuschlagen, an dem sie am längsten anliegen. Ein Stein ohne Nachbarn bleibt, wie er ist."""
    st = sorted(stuecke, key=lambda q: q.area)
    i = 0
    while i < len(st):
        q = st[i]
        if q.area >= klein:
            break
        rund = q.buffer(.03)
        gut, n = 0.0, None
        for k, r in enumerate(st):
            if k != i and r.area + q.area < gross and rund.intersects(r):
                v = unary_union([rund, r]).buffer(-.03, join_style=2)
                nah = rund.intersection(r).area * (v.area / max(v.convex_hull.area, 1e-6)) ** 4
                if v.geom_type == 'Polygon' and nah > gut:
                    gut, n = nah, k
        if n is None:
            i += 1
            continue
        v = unary_union([rund, st[n]]).buffer(-.03, join_style=2)
        st = sorted([r for k, r in enumerate(st) if k not in (i, n)] + [v], key=lambda q: q.area)
        i = 0
    return [q for q in st if q.area > .1]


def bahn(art, p, lang):
    """Mitte eines Strichs als dichte Punktfolge mit den Senkrechten dazu"""
    p = np.array(p, float)
    if art == 'l':
        r = (p[1] - p[0]) / np.linalg.norm(p[1] - p[0])
        c = (p[0] - r * lang) + (p[1] - p[0] + 2 * r * lang) * np.linspace(0, 1, 300)[:, None]
    else:
        if art == 'o':
            p = np.vstack([p, p[:1]])
        c = np.stack(splev(np.linspace(0, 1, 700), splprep(p.T, s=0, per=art == 'o')[0]), 1)
    d = np.gradient(c, axis=0)
    if art == 'o':
        d[0] = d[-1] = d[0] + d[-1]
    d /= np.linalg.norm(d, axis=1)[:, None]
    return c, np.stack([-d[:, 1], d[:, 0]], 1)


def strich(c, no, von, bis, R, zu=False, versatz=0.0):
    """Ein Streifen Steine zwischen zwei Abständen von der Mitte, jeder ein wenig anders lang, an Kurven keilförmig"""
    l = np.r_[0, np.cumsum(np.linalg.norm(np.diff(c + no * (von + bis) / 2, axis=0), axis=1))]
    n = max(1, round(l[-1] / (bis - von) / 1.02))
    e = [0.0] + [i + versatz + R.uniform(-.15, .15) for i in range(1, n)] + [float(n)]
    k = [min(len(l) - 1, int(np.searchsorted(l, x / n * l[-1]))) for x in e]
    for a, b in zip(k, k[1:]):
        if b > a:
            i = sorted({a, (a + b) // 2, b})
            yield Polygon([*map(tuple, c[i] + no[i] * von), *map(tuple, (c[i] + no[i] * bis)[::-1])]).buffer(0)


def buchstabe(z, gross, spuren, dick):
    """Steine als Vielecke und Breite in ganzen Steinen samt Abstand zum nächsten"""
    breit, striche = ZEICHEN[z]
    lueck = dick + 1.25
    vor = max(2, round(breit * gross + lueck))
    f = (vor - lueck) / breit if breit > 1 else gross  # etwas breiter oder schmaler, damit alle Abstände gleich sind
    R, da, steine = random.Random(ord(z) * 7 + spuren), Polygon(), []
    rand = box(-dick / 2 - .02, -dick / 2, breit * f + dick / 2 + .02, 6 * gross + dick / 2)
    for art, p, *grenze in striche:
        p = [(x * f, y * gross if art != 'p' or y > 0 else y) for x, y in p]
        if art == 'p':
            h = dick / 2 if spuren == 1 else 1
            neu = [box(p[0][0] - h, p[0][1] - h, p[0][0] + h, p[0][1] + h)] if spuren == 1 else [box(p[0][0] + i, p[0][1] + j, p[0][0] + i + 1, p[0][1] + j + 1) for i in (-1, 0) for j in (-1, 0)]
        else:
            schief = art == 'l' and p[0][0] != p[1][0] and p[0][1] != p[1][1]
            innen = schief and z in 'KQR1' and p[0][1] > 0  # dieses Ende steckt in einem anderen Strich
            c, no = bahn(art, p, 0 if innen else dick * (.9 if schief else .5))
            if innen:
                c = np.vstack([c, c[-1] + (c[-1] - c[0]) / np.linalg.norm(c[-1] - c[0]) * np.linspace(.01, dick * .9, 60)[:, None]])
                no = np.vstack([no, np.repeat(no[-1:], 60, 0)])
            b = dick / spuren
            neu = [q for i in range(spuren) for q in strich(c, no, -dick / 2 + i * b, -dick / 2 + (i + 1) * b, R, art == 'o', .5 * (i % 2) if spuren > 1 else 0)]
            neu = [t for q in neu for t in teile_von(q.intersection(rand))]
            if grenze:
                neu = [t for q in neu for t in teile_von(q.intersection(box(grenze[0] * f, -9, grenze[1] * f, grenze[2] * gross if grenze[2:] else 99)))]
        geschnitten = []
        for q in neu:  # auch Steine desselben Strichs dürfen sich an engen Kurven nicht überlappen
            for t in teile_von(q.difference(da)):
                geschnitten.append(t)
            da = unary_union([da, q.buffer(.002)])
        steine += geschnitten
    steine = fuege(steine)
    schub = (vor - lueck - breit * f) / 2 + (.5 if spuren == 2 else 0)
    return [verschiebe(q, schub, 0) for q in steine], vor


def bruchkante(n, w):
    """Wie viele Reihen Schiefer an jeder Stelle über die Schrift hinausreichen: 1 oder 2, in unregelmäßigen Stufen"""
    k, tief = [], 2
    while len(k) < n:
        tief = 3 - tief
        k += [tief] * w.choice((3, 4, 5, 7, 9) if tief > 1 else (2, 3, 4, 6))
    return k[:n]


def blatt(name, zeichen, gross, spuren, dick, oben, unten, arten, nur_tafel=False):
    """Alle Zeichen in Reihen. Die Zeile reicht von Stein -oben bis unten. arten: „tafel“ legt Schiefer mit weißem Rand darunter,
    „bruch“ ein Bruchstück aus Schiefer mit ausgebrochener Kante. Die Schiefersteine sind an den Buchstaben zugeschnitten.
    nur_tafel: Die Schrift liegt schon mit auf der Tafel, das spart Speicher."""
    ZEILE, reihen, stand = oben + unten + 1, [[]], 1
    fund = {}
    for z in zeichen:
        O, vor = buchstabe(z, gross, spuren, dick)
        if stand + vor > 236:
            reihen.append([])
            stand = 1
        reihen[-1].append((stand, O, vor, z))
        fund[z] = [stand, len(reihen) - 1, vor]
        stand += vor + 1  # ein Stein Luft zwischen den Zeichen
    reihen.append([])  # leeres Stück zum Auffüllen und die Ränder
    fund.update({'leer': [1, len(reihen) - 1, 40], 'links': [50, len(reihen) - 1, 1], 'rechts': [53, len(reihen) - 1, 1], 'bruch_links': [60, len(reihen) - 1, 3], 'bruch_rechts': [70, len(reihen) - 1, 3]})
    B, H = 238, ZEILE * len(reihen)
    ort = lambda a, b, r: ((a + .5) * T, (b + oben + r * ZEILE + .5) * T)
    klein = lambda im: im.resize((im.width * 3 // 4, im.height * 3 // 4), Image.LANCZOS)  # anderthalb Bildpunkte je Einheit reichen hier
    def lege(f, farbe='w'):
        for r, zeile in enumerate(reihen):
            for st, O, _, _ in zeile:
                for q in O:
                    f.vieleck([ort(x + st, y, r) for x, y in verschiebe(q, 0, 0).exterior.coords], farbe, .075 if spuren == 1 else .07)
    letzte = math.ceil(6 * gross + dick / 2 - .5)
    for art in arten:
        f, w = Feld(B * T, H * T, same=9, fuge=DUNKLE_FUGE), random.Random(12)
        for r, zeile in enumerate(reihen):
            alle = [verschiebe(q, st, 0) for st, O, _, _ in zeile for q in O]
            form = unary_union([q.buffer(.02) for q in alle]) if alle else Polygon()
            hoch = {i for st, _, vor, z in zeile if z in 'ÄÖÜ' for i in range(st, st + vor)}
            o, u = bruchkante(B, w), bruchkante(B, w)
            stuecke = []
            for j in range(-oben, unten + 1):
                for i in range(B):
                    if art == 'bruch':
                        kopf = -3 if i in hoch else -1
                        if j < min(kopf, -o[i]) or j > letzte + u[i]:
                            continue
                        if not zeile and i >= 48:
                            if not 60 <= i < 63 and not 70 <= i < 73:
                                continue
                            tief = i - 60 if i < 63 else 72 - i  # 0 = ganz außen
                            if (tief == 0 and not 2 <= j <= letzte - 1) or (tief == 1 and not 0 <= j <= letzte):
                                continue
                    zelle = box(i - .5, j - .5, i + .5, j + .5)
                    if form.is_empty or not form.intersects(zelle):
                        seite = not zeile and i in (50, 53) and art == 'tafel'
                        if art == 'bruch' and (j <= -o[i] or j >= letzte + u[i] or (not zeile and i in (60, 72))) and w.random() < .28:  # angeschlagener Stein an der Kante
                            v, h = (1 if j < 2 else -1), w.choice((-1, 1))
                            ecke = Polygon([(-.5 * h, -.5 * v), (w.uniform(0, .5) * h, -.5 * v), (-.5 * h, w.uniform(-.1, .3) * v)])
                            for q in teile_von(zelle.difference(verschiebe(ecke, i, j))):
                                f.vieleck([ort(x, y, r) for x, y in q.exterior.coords], 'k', .06)
                            continue
                        f.stein(*ort(i, j, r), 0, 'w' if art == 'tafel' and j in (-oben, unten) or seite else 'k')
                    else:
                        stuecke += teile_von(zelle.difference(form))
            for q in fuege(stuecke, .3, 1.5):
                f.vieleck([ort(x, y, r) for x, y in q.exterior.coords], 'k', .065)
        if art == 'bruch':
            m = np.asarray(f.maske) > 0
            g = np.zeros_like(m)
            for r, zeile in enumerate(reihen):  # wo der Buchstabe liegt, ist auch Grund
                for st, O, _, _ in zeile:
                    im = Image.new('L', (m.shape[1], m.shape[0]), 0) if not g.any() else im
                    for q in O:
                        ImageDraw.Draw(im).polygon([(a * f.S, b * f.S) for a, b in (ort(x + st, y, r) for x, y in q.exterior.coords)], fill=255)
                    g[0, 0] = True
            m = m | (np.asarray(im) > 0)
            n = int(T * f.S * .16)
            voll = binary_closing(np.pad(m, 20), np.ones((2 * n + 1, 2 * n + 1)))[20:-20, 20:-20]
            speichere(klein(f.fertig(gf(voll.astype(float), .5 * f.S) * 1.25 - .12)), name + '_bruch')
        else:
            if nur_tafel:
                lege(f)
            speichere(klein(f.fertig()), name + ('' if nur_tafel else '_tafel'))
    if not nur_tafel:
        f = Feld(B * T, H * T, same=4, fuge=(58, 53, 48))
        lege(f)
        d = gf(np.asarray(f.maske).astype(float) / 255, .45 * f.S)
        speichere(klein(f.fertig(np.clip(d * 2.2, 0, 1))), name)
    return {'oben': oben, 'zeile': ZEILE, 'hoch': round(6 * gross, 2), 'zeichen': fund}


def schrift():
    alle = ''.join(ZEICHEN)
    arten = {'klein': (alle, 1, 1, 1.2, 3, 9, ('tafel', 'bruch')), 'mittel': (alle, 1.4, 1, 1.45, 4, 12, ('bruch',)),
        'gross': ('ABCDEFGHJKMNPQRSTUVWXYZ0123456789: ', 2, 2, 2.3, 4, 16, ('tafel',), True)}
    with Pool() as viele:
        daten = dict(zip(arten, viele.starmap(blatt, [(n, *a) for n, a in arten.items()])))
    json.dump(daten, open(os.path.join(ZIEL, 'schrift.json'), 'w'), ensure_ascii=False, separators=(',', ':'))


# --- Schriftzug: Großbuchstaben wie auf römischen Inschriften, drei Steine dicke Stämme
LOGO_HOCH = 14


class Logo:
    def __init__(s):
        s.O, s.da, s.R = [], Polygon(), random.Random(5)

    def lege(s, q):
        for t in teile_von(q.intersection(box(-9, -.5, 999, LOGO_HOCH + .5)).difference(s.da)):
            s.O.append(t)
        s.da = unary_union([s.da, q.buffer(.002)])

    def t(s, x, y):
        s.lege(box(x - .5, y - .5, x + .5, y + .5))

    def stamm(s, x):
        for j in range(LOGO_HOCH + 1):
            for i in range(3):
                s.t(x + i, j)
        for y in (0, LOGO_HOCH):
            s.t(x - 1, y)
            s.t(x + 3, y)

    def bahn(s, P, dicke, seite=1, oben=-9, rechts=999):
        """Strich aus bis zu drei Reihen: Die äußere läuft auf der Linie, nach innen ist er dicke(t) Steine dick, dort sind die Steine zugeschnitten.
        seite: auf welcher Seite innen liegt, oben, rechts: weiter reicht er nicht"""
        c, no = bahn('l' if len(P) == 2 else 'c', P, 1.5)
        no = no * seite
        d = np.array([dicke(t) for t in np.linspace(0, 1, len(c))])
        form = Polygon([*map(tuple, c - no * .5), *map(tuple, (c + no * (d - .5)[:, None])[::-1])]).buffer(0).intersection(box(-9, oben, rechts, 99))
        for n in range(math.ceil(d.max())):
            for q in strich(c, no, n - .5, n + .5, s.R, versatz=.5 * (n % 2)):
                for t in teile_von(q.intersection(form)):
                    s.lege(t)


def logo():
    s, H, x, ab = Logo(), LOGO_HOCH, 0, 1.3

    def bogen(y0, y1, w):
        m, h = (y0 + y1) / 2, y1 - y0
        s.bahn([(x + 2, y0), (x + w * .5 + .6, y0), (x + w - .5, y0 + h * .17), (x + w + .25, m), (x + w - .5, y1 - h * .17), (x + w * .5 + .6, y1), (x + 2, y1)],
            lambda t: 1 + 2 * math.sin(math.pi * t) ** 2)
    # T
    for i in range(13):
        s.t(i, 0)
        s.t(i, 1)
    for i in (0, 12):
        s.t(i, 2)
        s.t(i, 3)
    for j in range(2, H + 1):
        for i in range(5, 8):
            s.t(i, j)
    s.t(4, H)
    s.t(8, H)
    x += 13.6 + ab
    # R
    s.stamm(x)
    bogen(0, 7, 9)
    s.bahn([(x + 6.6, 7), (x + 11.6, H)], lambda t: 3, oben=7.5)
    x += 14 + ab
    # I
    s.stamm(x)
    x += 5 + ab
    # B
    s.stamm(x)
    bogen(0, 6.6, 8)
    bogen(7.6, H, 9.6)
    x += 11.9 + ab
    # U
    for j in range(10):
        for i in (0, 1, 2, 10):
            s.t(x + i, j)
    for i in (-1, 3, 9, 11):
        s.t(x + i, 0)
    s.bahn([(x, 9), (x, 10), (x + .6, 12.2), (x + 2.4, 13.7), (x + 5, 14), (x + 7.8, 13.5), (x + 9.5, 12), (x + 10, 10), (x + 10, 9)], lambda t: 3 - 2 * min(1, max(0, (t - .12) / .6)), -1)
    x += 12 + ab
    # N
    for j in range(H + 1):
        s.t(x + 1, j)
        s.t(x + 12, j)
    for i, y in ((0, 0), (0, H), (2, H), (11, 0), (13, 0)):
        s.t(x + i, y)
    s.bahn([(x + 2, 0), (x + 12, H)], lambda t: 2.9, rechts=x + 12.4)
    px, py = 5, 4
    steine = fuege(s.O)
    form = unary_union([q.buffer(.02) for q in steine])
    nx, ny = math.ceil(form.bounds[2] - form.bounds[0] - 1 + 2 * px) + 1, H + 2 * py + 1
    f = Feld(nx * T, ny * T, same=6, fuge=DUNKLE_FUGE)
    ort = lambda a, b: ((a + px + .5) * T, (b + py + .5) * T)
    stuecke = []
    for j in range(ny):
        for i in range(nx):
            e = min(i, j, nx - 1 - i, ny - 1 - j)
            zelle = box(i - px - .5, j - py - .5, i - px + .5, j - py + .5)
            if form.intersects(zelle):
                stuecke += teile_von(zelle.difference(form))
            else:
                f.stein((i + .5) * T, (j + .5) * T, 0, 'w' if e == 0 else 'h' if e == 1 else 'k')
    for q in fuege(stuecke, .3, 1.5):
        f.vieleck([ort(*o) for o in q.exterior.coords], 'k', .065)
    for q in steine:
        f.vieleck([ort(*o) for o in q.exterior.coords], 'w', .07)
    speichere(f.fertig(), 'tribun', 92)


def teile():
    """Ein Blatt mit Reihen zum Aneinanderlegen: je 40 Steine waagrecht (Zeile 0 Schiefer, 1 Terrakotta, 2 weiß) und senkrecht (Spalte 42 bis 44)"""
    f = Feld(46 * T, 42 * T, same=3, fuge=DUNKLE_FUGE)
    for n, k in enumerate('krw'):
        for i in range(40):
            f.stein((i + .5) * T, (2 * n + .5) * T, 0, k)
            f.stein((40.5 + 2 * n) * T, (i + 1.5) * T, 0, k)
    speichere(f.fertig(), 'reihen', 92)
    # Farbe der Figur: neutrale Scheibe, dazu ein Ring als Rahmen
    for name, ringe, k in (('scheibe', range(4), 'n'), ('ring', (4,), 'k'), ('ring_hell', (4,), 'w')):
        g, r_ = 80, 4.58 if name != 'scheibe' else 3.7
        f = Feld(g, g, S=4, same=2, fuge=DUNKLE_FUGE if k != 'n' else (70, 70, 70))
        for r in ringe:
            n = max(1, round(2 * math.pi * r))
            for j in range(n):
                a = j / n * 2 * math.pi + r * .4
                f.stein(g / 2 + r * T * .99 * math.cos(a), g / 2 + r * T * .99 * math.sin(a), a, k)
        y, x = np.mgrid[:g * 4, :g * 4]
        weit = np.hypot(x - g * 2 + .5, y - g * 2 + .5)
        d = np.clip(r_ * T * 4 - weit, 0, 1)
        if k != 'n':
            d *= np.clip(weit - 3.45 * T * 4, 0, 1)
        speichere(f.fertig(d), name)


def rosette():
    """Blüte mit Flechtring, steht für die zufällige Karte"""
    global T
    T, alt = 9, T
    D, c = 400, 200
    f = Feld(D, D, same=6, fuge=(150, 136, 114))

    def ringe(r0, farben):
        for i, k in enumerate(farben):
            r = r0 + (i + .5) * T
            f.streifen(lambda t: (c + r * math.cos(t), c + r * math.sin(t)), 0, 2 * math.pi, [-T / 2, T / 2], [k], n=300)
    ringe(0, 'c' * 22)
    f.fuge = (112, 98, 82)
    n, r, q = 18, 158, 55.2
    ringe(r - 4 * T + 2, 'k' * 8)
    ringe(r + 4 * T, 'w')
    ab = [(i - 2) * T * .86 for i in range(5)]
    w = lambda u: u * 2 * math.pi / n
    for h in range(n):
        for ph in ((0 if h % 2 else math.pi) + math.pi, 0 if h % 2 else math.pi):
            z = lambda u, ph=ph: r + 14 * math.sin(math.pi * u + ph)
            f.streifen(lambda u: (c + z(u) * math.cos(w(u)), c + z(u) * math.sin(w(u))), h + .5, h + 1.5, ab, 'kwrk')
        a, e = w(h + .5), T * .45
        f.viereck([(c + (r + x) * math.cos(a) - y * math.sin(a), c + (r + x) * math.sin(a) + y * math.cos(a)) for x, y in ((-e, -e), (e, -e), (e, e), (-e, e))], 'w')
    f.fuge = (150, 136, 114)
    for i in range(8):
        ca, sa = math.cos(i * math.pi / 4), math.sin(i * math.pi / 4)
        for j, (breit, k) in enumerate([(30, 'k'), (22, 'o' if i % 2 else 'r'), (13, 'w'), (5, 'r')]):
            breit *= .8 if i % 2 else 1
            l = (84 if i % 2 else 104) - j * 9

            def blatt_(t):
                u = (20 + j * 3) + (l - 20 - j * 3) * (t if t < 1 else 2 - t)
                v = breit * math.sin(math.pi * min(1, max(0, (u - 14) / (l - 14))) ** .9) * (1 if t < 1 else -1)
                return c + u * ca - v * sa, c + u * sa + v * ca
            f.streifen(blatt_, .02, 1.98, [-T / 2, T / 2], [k], n=200)
    ringe(0, 'wrk')
    y, x = np.mgrid[:D * f.S, :D * f.S]
    d = np.clip(c * f.S - 9 - np.hypot(x - c * f.S + .5, y - c * f.S + .5), 0, 1)
    speichere(f.fertig(d).resize((320, 320), Image.LANCZOS), 'rosette')
    T = alt


if __name__ == '__main__':
    os.makedirs(ZIEL, exist_ok=True)
    was = sys.argv[1:] or ['wand', 'band', 'schrift', 'logo', 'teile', 'rosette']
    for w in was:
        globals()[w]()
        if w == 'band':
            band(True)
