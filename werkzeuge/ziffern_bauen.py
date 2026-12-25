"""Baut schriften/tribut_spiel.ttf: Almendra mit eigenen Ziffern, die alle gleich hoch sind (SIL OFL, deshalb ein anderer Name).
python3 werkzeuge/ziffern_bauen.py   (braucht nichts weiter)"""
import os
import struct
import sys

ORT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "schriften")
NAME = "tribut Spiel"


def lies(pfad):
    d = open(pfad, "rb").read()
    t = {}
    for i in range(struct.unpack(">H", d[4:6])[0]):
        n, _, o, l = struct.unpack(">4sIII", d[12 + 16 * i:28 + 16 * i])
        t[n.decode()] = d[o:o + l]
    return d[:4], t


def zeichen(t):
    """Zeichen: Nummer der Form, aus der Tabelle für Unicode"""
    c = t["cmap"]
    for i in range(struct.unpack(">H", c[2:4])[0]):
        p, e, o = struct.unpack(">HHI", c[4 + 8 * i:12 + 8 * i])
        if struct.unpack(">H", c[o:o + 2])[0] == 4:
            n = struct.unpack(">H", c[o + 6:o + 8])[0] // 2
            z = struct.unpack(">%dH" % (4 * n + 1), c[o + 14:o + 16 + 8 * n])
            ende, start, plus, weit = z[:n], z[n + 1:2 * n + 1], z[2 * n + 1:3 * n + 1], z[3 * n + 1:]
            aus = {}
            for k in range(n):
                for u in range(start[k], min(ende[k], 0xFFFE) + 1):
                    if weit[k] == 0:
                        aus[u] = (u + plus[k]) & 0xFFFF
                    else:
                        a = o + 16 + 6 * n + 2 * k + weit[k] + 2 * (u - start[k])
                        g = struct.unpack(">H", c[a:a + 2])[0]
                        aus[u] = (g + plus[k]) & 0xFFFF if g else 0
            return aus


def form(b):
    """Umrisse einer einfachen Form: [[(x, y, auf der Linie), …], …]"""
    n = struct.unpack(">h", b[:2])[0]
    ende = struct.unpack(">%dH" % n, b[10:10 + 2 * n])
    p = 12 + 2 * n + struct.unpack(">H", b[10 + 2 * n:12 + 2 * n])[0]
    flags = []
    while len(flags) < ende[-1] + 1:
        f = b[p]
        p += 1
        flags.append(f)
        if f & 8:
            flags += [f] * b[p]
            p += 1
    achsen = []
    for kurz, gleich in ((2, 16), (4, 32)):
        w, r = 0, []
        for f in flags:
            if f & kurz:
                w += b[p] if f & gleich else -b[p]
                p += 1
            elif not f & gleich:
                w += struct.unpack(">h", b[p:p + 2])[0]
                p += 2
            r.append(w)
        achsen.append(r)
    punkte = [(x, y, f & 1) for x, y, f in zip(achsen[0], achsen[1], flags)]
    a, aus = 0, []
    for e in ende:
        aus.append(punkte[a:e + 1])
        a = e + 1
    return aus


def packe(u):
    alle = [(round(x), round(y), f) for k in u for x, y, f in k]
    xs, ys = [q[0] for q in alle], [q[1] for q in alle]
    b = struct.pack(">hhhhh", len(u), min(xs), min(ys), max(xs), max(ys))
    n = -1
    for k in u:
        n += len(k)
        b += struct.pack(">H", n)
    b += struct.pack(">H", 0) + bytes(q[2] for q in alle)
    for werte in (xs, ys):
        v = 0
        for w in werte:
            b += struct.pack(">h", w - v)
            v = w
    return b + b"\0" * (-len(b) % 4), min(xs), max(xs)


def main():
    art, t = lies(os.path.join(ORT, "almendra_700.ttf"))
    lang = struct.unpack(">h", t["head"][50:52])[0]
    anzahl = struct.unpack(">H", t["maxp"][4:6])[0]
    loca = struct.unpack(">%d%s" % (anzahl + 1, "I" if lang else "H"), t["loca"][:(anzahl + 1) * (4 if lang else 2)])
    loca = [x if lang else 2 * x for x in loca]
    formen = [t["glyf"][loca[i]:loca[i + 1]] for i in range(anzahl)]
    nh = struct.unpack(">H", t["hhea"][34:36])[0]
    breiten = [struct.unpack(">Hh", t["hmtx"][4 * i:4 * i + 4]) for i in range(nh)]
    z = zeichen(t)
    kasten = lambda c: struct.unpack(">hhhh", formen[z[ord(c)]][2:10])
    hoch = kasten("H")[3]
    if "-v" in sys.argv:
        print("Einheiten", struct.unpack(">H", t["head"][18:20])[0], "H", kasten("H"), {c: kasten(c) for c in "0123456789"}, breiten[z[48]])
    s = hoch / 660.0
    for c in "0123456789":
        g = z[ord(c)]
        if c == "1":  # eigene Eins mit Fahne, Almendras Eins sieht aus wie ein I
            u = [[(q[0] * s, q[1] * s, 1) for q in [(0, 478), (38, 520), (118, 560), (178, 664), (262, 676), (262, 92), (282, 60), (346, 34), (330, -6), (184, 6), (66, -6), (50, 34), (108, 58), (124, 92), (124, 468), (92, 474), (28, 452)]]]
        else:
            u = form(formen[g])
            x0, y0, x1, y1 = kasten(c)
            ky = (hoch * 1.03) / (y1 - y0)
            kx = 1.0 + (ky - 1.0) * 0.45  # etwas mitwachsen, sonst werden runde Ziffern zu schmal
            u = [[((x - x0) * kx, (y - y0) * ky - hoch * 0.015, f) for x, y, f in k] for k in u]
        b, l, r = packe(u)
        rand = round(26 * s)
        u = [[(x - l + rand, y, f) for x, y, f in k] for k in u]
        formen[g], l, r = packe(u)
        breiten[g] = (r + rand, l)
    glyf, neu = b"", []
    for f in formen:
        neu.append(len(glyf))
        glyf += f + b"\0" * (-len(f) % 4)
    neu.append(len(glyf))
    t["glyf"] = glyf
    t["loca"] = struct.pack(">%dI" % len(neu), *neu)
    t["hmtx"] = b"".join(struct.pack(">Hh", *b) for b in breiten) + t["hmtx"][4 * nh:]
    t["head"] = t["head"][:8] + b"\0\0\0\0" + t["head"][12:50] + struct.pack(">h", 1) + t["head"][52:]
    texte = {0: "Copyright (c) 2011-2012, Ana Sanfelippo (anasanfe@gmail.com). Ziffern fuer tribut geaendert.", 1: NAME, 2: "Bold", 3: NAME + " 1.0", 4: NAME, 5: "Version 1.0", 6: "tributSpiel-Bold",
             13: "This Font Software is licensed under the SIL Open Font License, Version 1.1.", 14: "http://scripts.sil.org/OFL"}
    kopf, daten = b"", b""
    for i, x in sorted(texte.items()):
        x = x.encode("utf-16-be")
        kopf += struct.pack(">HHHHHH", 3, 1, 0x409, i, len(x), len(daten))
        daten += x
    t["name"] = struct.pack(">HHH", 0, len(texte), 6 + len(kopf)) + kopf + daten
    for weg in ("DSIG", "FFTM", "GSUB", "GPOS", "GDEF", "prep"):
        t.pop(weg, None)
    namen = sorted(t)
    k = 1
    while k * 2 <= len(namen):
        k *= 2
    aus = art + struct.pack(">HHHH", len(namen), k * 16, k.bit_length() - 1, (len(namen) - k) * 16)
    ort, rest = 12 + 16 * len(namen), b""
    summe = lambda b: sum(struct.unpack(">%dI" % (len(b) // 4), b)) & 0xFFFFFFFF
    for n in namen:
        b = t[n] + b"\0" * (-len(t[n]) % 4)
        if n == "head":
            stelle = ort + len(rest) + 8
        aus += struct.pack(">4sIII", n.encode(), summe(b), ort + len(rest), len(t[n]))
        rest += b
    aus += rest
    aus = aus[:stelle] + struct.pack(">I", (0xB1B0AFBA - summe(aus)) & 0xFFFFFFFF) + aus[stelle + 4:]
    open(os.path.join(ORT, "tribut_spiel.ttf"), "wb").write(aus)


main()
