"""Berechnet alle Geräusche von tribut nach klang/ und schreibt daten/klang.json.

Das Spiel nimmt inzwischen Aufnahmen, siehe schneiden.py. Ohne Namen aufgerufen überschreibt dieses Skript sie.

Aufruf: python3 werkzeuge/klang/bauen.py [Name ...]   (braucht numpy und scipy)
Mit Namen werden nur diese Geräusche neu gebaut.
"""
import json
import pathlib
import sys
from multiprocessing import Pool

import numpy as np
from scipy.io import wavfile

from mittel import *

WURZEL = pathlib.Path(__file__).resolve().parents[2]
TOENE = {}


def klang(name, ziel, varianten=1, druck=1.0):
    """Meldet ein Geräusch an. ziel: gehörte Lautstärke in dB."""
    def rahmen(f):
        TOENE[name] = (f, ziel, varianten, druck)
        return f
    return rahmen


# Waffen ----------------------------------------------------------------------

HOF = raum(zufall("hof"), 0.75, 7, 0.045, 5200)
WEIT = raum(zufall("weit"), 1.7, 10, 0.16, 3600)
ENG = raum(zufall("eng"), 0.3, 6, 0.02, 7000)


def schuss(z, dauer, ms, scharf, bauch, dumpf, mechanik, hall, ir=HOF, rauch=0.10):
    """Ein Schuss in Schichten.

    ms: Länge der Druckwelle, je länger desto größer das Kaliber
    scharf: Anteil des hellen Peitschens. bauch: (Frequenz, Stärke), auch auf Laptops hörbar
    dumpf: (Frequenz, Stärke). mechanik: [(Zeit, Frequenz, Stärke)]
    """
    p = leer(dauer)
    s = z.uniform(0.96, 1.04)
    dazu(p, druckwelle(ms * s), 0, 1.0)
    dazu(p, rauschen(z, 0.35, [(900, 3000, 0.42, 0.055), (300, 1100, 0.42, rauch), (120, 400, 0.24, rauch * 1.5)], 0.0002))
    dazu(p, ton(bauch[0] * 2.1 * s, bauch[0] * s, 0.3, 0.12, 0.014), 0, bauch[1])
    dazu(p, ton(dumpf[0] * 2.4, dumpf[0], 0.45, 0.22, 0.03), 0, dumpf[1])
    p = np.tanh(p * 1.8)
    # Das Peitschen kommt nach der Sättigung, sonst verschluckt es der Bauch
    dazu(p, druckwelle(0.28, 0.01), 0, 0.75 * scharf)
    dazu(p, rauschen(z, 0.2, [(2200, 5500, 0.3, 0.045), (5500, 13000, 0.24, 0.028)], 0.0001), 0, scharf)
    p = verhallt(p, ir, hall * 0.36)
    for t, f, laut in mechanik:
        dazu(p, klack(z, f * z.uniform(0.97, 1.03), laut, 0.06), t * z.uniform(0.95, 1.05))
    return p


@klang("schuss_wolf", -16, 4, 1.25)
def _(z):  # Sturmgewehr: trocken, bronzener Verschluss
    return schuss(z, 0.75, 0.9, 0.8, (235, 0.55), (92, 0.5), [(0.034, 1750, 0.42), (0.058, 1180, 0.25)], 0.55)


@klang("schuss_luchs", -16, 4, 1.2)
def _(z):  # Dreierstoß: heller und knapper, damit die drei Schüsse getrennt bleiben
    return schuss(z, 0.6, 0.6, 1.15, (330, 0.5), (115, 0.35), [(0.026, 2500, 0.36)], 0.42, rauch=0.06)


@klang("schuss_wiesel", -18, 4, 1.2)
def _(z):  # Klein und schnell, viel Mechanik
    return schuss(z, 0.45, 0.45, 0.6, (420, 0.55), (150, 0.25), [(0.018, 3100, 0.5), (0.043, 2100, 0.4)], 0.35, ENG, 0.05)


@klang("schuss_falke", -15.5, 3, 1.2)
def _(z):  # Präzisionsgewehr: Peitsche mit Hall
    return schuss(z, 1.1, 0.8, 1.5, (270, 0.45), (88, 0.55), [(0.05, 1500, 0.3)], 0.7, WEIT, 0.11)


@klang("schuss_gams", -14, 2, 1.4)
def _(z):  # Scharfschützengewehr: Donnerschlag, der über den Platz rollt
    p = schuss(z, 1.9, 1.9, 1.3, (165, 0.8), (58, 0.9), [], 1.0, WEIT, 0.2)
    return p


@klang("schuss_hirsch", -14.5, 2, 1.3)
def _(z):  # Repetierer: runder, hölzerner Schaft
    p = schuss(z, 1.5, 1.4, 0.75, (205, 0.8), (72, 0.7), [], 0.75, WEIT, 0.16)
    return dazu(p, holz(z, 290, 0.25, 0.5, 0.12), 0.004)


@klang("schuss_keiler", -15, 2, 1.4)
def _(z):  # Raketenrohr: Stoß aus dem Rohr, dann faucht es davon
    p = leer(1.5)
    dazu(p, ton(210, 62, 0.5, 0.35, 0.05), 0, 1.0)
    dazu(p, koerper(z, 0.5, [(142, 0.8, 0.3), (287, 0.6, 0.22), (431, 0.4, 0.16), (577, 0.25, 0.12)]), 0.002, 0.8)
    dazu(p, rauschen(z, 0.4, [(200, 1200, 0.6, 0.16), (1200, 5000, 0.3, 0.07)]))
    n = int(1.4 * HZ)
    t = zeit(n)
    fauch = rauschen(z, 1.4, [(300, 900, 0.5, 9), (900, 2600, 0.5, 5), (2600, 7000, 0.3, 2)])
    fauch *= np.minimum(1, t / 0.07) * np.exp(-t / 0.36) * (1 + 0.35 * np.sin(2 * np.pi * 31 * t))
    dazu(p, fauch, 0.03, 0.75)
    return verhallt(np.tanh(p * 1.3), HOF, 0.4)


@klang("schuss_dachs", -14.5, 3, 1.4)
def _(z):  # Schrot: breiter Schwall
    p = schuss(z, 1.0, 1.6, 0.7, (190, 0.75), (70, 0.75), [], 0.6, HOF, 0.2)
    return dazu(p, koerner(z, 0.12, 40, (1800, 6000), 0.006), 0.004, 0.25)


@klang("schuss_baer", -13.5, 3, 1.6)
def _(z):  # Doppelflinte: am tiefsten, übersteuert
    p = schuss(z, 1.2, 2.3, 0.6, (150, 1.0), (54, 1.0), [], 0.7, HOF, 0.26)
    return dazu(p, schuss(z, 0.6, 1.8, 0.5, (175, 0.6), (64, 0.5), [], 0.2, HOF, 0.18), 0.011, 0.55)


@klang("schuss_adler", -15, 3, 1.4)
def _(z):  # Schwere Pistole: harter Schlag, der Lauf klingt nach
    p = schuss(z, 0.9, 1.1, 1.25, (295, 0.85), (84, 0.5), [(0.045, 1350, 0.42)], 0.55, HOF, 0.1)
    return dazu(p, bronze(z, 890, 0.4, 0.16, 0.8, 0.28), 0.006)


@klang("schuss_uhu", -21, 3)
def _(z):  # Armbrust: Sehne schnalzt, Holzbogen schwingt nach
    p = leer(0.6)
    dazu(p, saite(z, 98 * z.uniform(0.97, 1.03), 0.5, 0.75, 0.965), 0, 0.8)
    dazu(p, holz(z, 215, 0.3, 1.1, 0.1))
    dazu(p, rauschen(z, 0.1, [(1500, 7000, 0.35, 0.018)]))
    n = int(0.22 * HZ)
    t = zeit(n)
    luft = filt(z.standard_normal(n), "band", [1300, 3800]) * np.exp(-((t - 0.05) / 0.045) ** 2)
    return dazu(p, luft, 0.02, 0.22)


# Nachladen: Einzelteile. Das Spiel setzt sie passend zur Ladezeit der Waffe zusammen.

@klang("lade_raus", -28, 2)
def _(z):  # Magazin löst sich und gleitet heraus
    p = leer(0.3)
    dazu(p, klack(z, 1500, 0.8, 0.04))
    dazu(p, rauschen(z, 0.16, [(900, 4200, 0.16, 0.14)], 0.03), 0.03)
    return dazu(p, holz(z, 420, 0.1, 0.3, 0.04), 0.14)


@klang("lade_rein", -25, 2)
def _(z):
    p = leer(0.3)
    dazu(p, rauschen(z, 0.09, [(800, 3800, 0.18, 0.12)], 0.03))
    dazu(p, klack(z, 980, 1.2, 0.06), 0.085)
    return dazu(p, holz(z, 260, 0.14, 0.9, 0.06), 0.086)


@klang("lade_schluss", -24, 2)
def _(z):  # Verschluss: zurück und nach vorn
    p = leer(0.36)
    dazu(p, klack(z, 1650, 0.8, 0.04))
    dazu(p, rauschen(z, 0.08, [(1500, 5000, 0.1, 0.1)], 0.02), 0.02)
    dazu(p, klack(z, 1250, 1.3, 0.07), 0.12)
    return dazu(p, bronze(z, 1900, 0.2, 0.18, 0.6, 0.14), 0.121)


@klang("lade_patrone", -28, 3)
def _(z):
    p = leer(0.2)
    dazu(p, klack(z, 2700, 0.6, 0.05))
    dazu(p, bronze(z, 2400 * z.uniform(0.93, 1.07), 0.15, 0.3, 0.5, 0.1), 0.004)
    return dazu(p, klack(z, 1300, 0.8, 0.035), 0.055)


@klang("lade_auf", -26)
def _(z):  # Doppelflinte klappt auf, die Hülsen springen heraus
    p = leer(0.45)
    dazu(p, klack(z, 1050, 1.1, 0.07))
    dazu(p, holz(z, 240, 0.15, 0.7, 0.07), 0.03)
    for t in (0.13, 0.17):
        dazu(p, bronze(z, z.uniform(2500, 3300), 0.2, 0.26, 0.6, 0.12), t)
    return p


@klang("lade_zu", -23)
def _(z):
    p = leer(0.3)
    dazu(p, klack(z, 860, 1.5, 0.08))
    return dazu(p, holz(z, 200, 0.2, 1.1, 0.08), 0.002)


@klang("lade_rakete", -25)
def _(z):  # Rakete rutscht ins Rohr
    p = leer(0.75)
    n = int(0.42 * HZ)
    s = rauschen(z, 0.42, [(300, 1400, 0.3, 4), (1400, 4000, 0.14, 4)]) * np.sin(np.pi * zeit(n) / 0.42) ** 0.7
    dazu(p, s, 0, 0.7)
    dazu(p, koerper(z, 0.4, [(150, 1, 0.2), (301, 0.7, 0.16), (455, 0.4, 0.12)]), 0.4, 0.7)
    return dazu(p, klack(z, 900, 0.9, 0.06), 0.4)


@klang("lade_spannen", -25)
def _(z):  # Winde der Armbrust: hölzerne Sperrklinke
    p = leer(0.95)
    for i in range(9):
        t = i * 0.092 + i * i * 0.0012
        dazu(p, holz(z, 620 + i * 34, 0.08, 0.6, 0.035), t)
        dazu(p, klack(z, 2100 + i * 60, 0.22, 0.02), t + 0.002)
    return dazu(p, saite(z, 82, 0.3, 0.3, 0.93), 0.86, 0.5)


@klang("lade_bolzen", -28)
def _(z):
    p = leer(0.22)
    dazu(p, rauschen(z, 0.1, [(1200, 4500, 0.14, 0.12)], 0.03))
    return dazu(p, holz(z, 760, 0.12, 0.8, 0.05), 0.09)


@klang("leer", -26)
def _(z):
    p = leer(0.12)
    dazu(p, klack(z, 2250, 0.8, 0.03))
    return dazu(p, klack(z, 1500, 0.4, 0.03), 0.022)


@klang("kammer", -25, 2)
def _(z):  # Repetieren: Riegel hoch, zurück, vor, zu
    p = leer(0.95)
    dazu(p, klack(z, 1900, 0.7, 0.04), 0.27)
    dazu(p, rauschen(z, 0.1, [(1200, 4800, 0.13, 0.12)], 0.03), 0.32)
    dazu(p, klack(z, 1150, 1.0, 0.06), 0.43)
    dazu(p, bronze(z, 2700, 0.25, 0.2, 0.5, 0.18), 0.5)
    dazu(p, rauschen(z, 0.1, [(1000, 4200, 0.13, 0.12)], 0.03), 0.58)
    dazu(p, klack(z, 1400, 1.1, 0.06), 0.68)
    return dazu(p, klack(z, 2050, 0.6, 0.04), 0.76)


@klang("pumpe", -24, 2)
def _(z):
    p = leer(0.65)
    dazu(p, rauschen(z, 0.08, [(700, 3200, 0.2, 0.12)], 0.02), 0.22)
    dazu(p, klack(z, 880, 1.2, 0.06), 0.28)
    dazu(p, holz(z, 310, 0.12, 0.7, 0.05), 0.281)
    dazu(p, rauschen(z, 0.08, [(800, 3600, 0.2, 0.12)], 0.02), 0.4)
    dazu(p, klack(z, 1120, 1.4, 0.06), 0.46)
    return dazu(p, holz(z, 380, 0.12, 0.8, 0.05), 0.461)


@klang("hieb", -27, 3)
def _(z):  # Klinge schneidet Luft
    d = 0.26
    n = int(d * HZ)
    t = zeit(n)
    p = np.zeros(n)
    m = z.uniform(0.085, 0.105)
    for f, laut, b in [(650, 0.8, 0.05), (1300, 0.9, 0.036), (2600, 0.55, 0.026), (5200, 0.28, 0.018)]:
        p += filt(z.standard_normal(n), "band", [f * 0.75, f * 1.35]) * np.exp(-((t - m) / b) ** 2) * laut
    return p


@klang("klonk", -19, 2)
def _(z):  # Der Karpfen: Bronzepfanne auf Marmorkopf
    p = leer(0.95)
    dazu(p, bronze(z, 512 * z.uniform(0.98, 1.02), 0.9, 1.0, 1.0, 0.7))
    dazu(p, klack(z, 1450, 1.2, 0.04))
    return dazu(p, holz(z, 230, 0.15, 0.9, 0.07))


# Granaten, Bolzen, Haken --------------------------------------------------------

@klang("stift", -27)
def _(z):  # Granate scharf: Ring springt, Lunte zischt an
    p = leer(0.5)
    dazu(p, bronze(z, 3100, 0.3, 0.5, 0.6, 0.22))
    dazu(p, klack(z, 2300, 0.7, 0.04))
    dazu(p, rauschen(z, 0.4, [(3000, 9000, 0.12, 0.5)], 0.06), 0.06)
    return dazu(p, koerner(z, 0.35, 30, (3500, 9000), 0.004), 0.08, 0.25)


@klang("abprall", -26, 3)
def _(z):  # Tonkugel mit Bronzeband springt auf
    p = leer(0.28)
    dazu(p, koerper(z, 0.2, [(610, 1, 0.07), (1130, 0.7, 0.05), (1890, 0.5, 0.035)], 0.06))
    dazu(p, bronze(z, 1500 * z.uniform(0.92, 1.08), 0.25, 0.35, 0.6, 0.15))
    return dazu(p, rauschen(z, 0.05, [(700, 4000, 0.4, 0.02)]))


@klang("knall", -11.5, 2, 2.8)
def _(z):  # Explosion, danach prasselt Schutt
    p = leer(2.3)
    dazu(p, druckwelle(5.5, 0.12), 0, 1.2)
    dazu(p, druckwelle(1.1), 0, 0.7)
    dazu(p, rauschen(z, 2.0, [(40, 160, 0.7, 1.1), (160, 600, 0.65, 0.7), (600, 2200, 0.45, 0.4), (2200, 8000, 0.25, 0.16)], 0.0003))
    dazu(p, ton(130, 38, 1.2, 0.8, 0.08), 0, 1.0)
    p = np.tanh(p * 2)
    p = verhallt(p, WEIT, 0.6)
    schutt = koerner(z, 1.7, 160, (500, 4200), 0.02, lambda r, m: r.beta(1.4, 3.6, m))
    return dazu(p, schutt, 0.22, 0.13)


@klang("zischen", -25)
def _(z):  # Rauch strömt aus
    d = 2.6
    n = int(d * HZ)
    t = zeit(n)
    p = rauschen(z, d, [(700, 2200, 0.5, 5), (2200, 6000, 0.45, 3.6), (6000, 12000, 0.2, 2.2)])
    u = filt(z.standard_normal(n), "tief", 14)
    p *= np.minimum(1, t / 0.04) * np.clip((d - t) / 0.9, 0, 1) ** 1.3 * (1 + 0.35 * u / np.std(u))
    dazu(p, koerper(z, 0.2, [(480, 1, 0.08), (900, 0.6, 0.05)]), 0, 0.9)
    return p


@klang("haken", -23, 2)
def _(z):  # Haken fliegt los, die Kette rasselt hinterher
    p = leer(0.7)
    dazu(p, klack(z, 1100, 1.0, 0.05))
    dazu(p, TOENE["hieb"][0](z), 0.0, 0.7)
    for i in range(15):
        t = 0.05 + i * 0.03 + z.uniform(-0.005, 0.005)
        dazu(p, bronze(z, z.uniform(2300, 4600), 0.1, 0.28 * (1 - i / 18), 0.7, 0.06), t)
    return p


@klang("haken_fest", -21, 2)
def _(z):  # Haken greift in Stein, die Kette strafft sich
    p = leer(0.75)
    dazu(p, klack(z, 1350, 1.4, 0.06))
    dazu(p, bronze(z, 1120, 0.6, 0.55, 0.8, 0.4))
    dazu(p, holz(z, 210, 0.15, 0.7, 0.06))
    for i in range(9):
        dazu(p, bronze(z, z.uniform(1900, 3600), 0.08, 0.22, 0.6, 0.05), 0.07 + 0.026 * i * (1 + i * 0.06))
    return dazu(p, saite(z, 68, 0.6, 0.5, 0.97), 0.05, 0.4)


@klang("aufheben", -28)
def _(z):  # Messer oder Bolzen aufheben
    p = leer(0.3)
    dazu(p, rauschen(z, 0.12, [(1800, 7000, 0.2, 0.14)], 0.04))
    return dazu(p, bronze(z, 2050, 0.25, 0.4, 0.5, 0.2), 0.05)


# Bewegung ----------------------------------------------------------------------

def nagelsohle(z, menge=1.0):
    """Römische Sandale: Ferse, dann Ballen, jeweils mit Eisennägeln."""
    p = leer(0.3)
    for ab, laut in [(0.0, 1.0), (z.uniform(0.055, 0.08), 0.6)]:
        for _ in range(z.integers(3, 6)):
            dazu(p, klack(z, z.uniform(2600, 5200), 0.28 * laut * menge, 0.014, 0.04), ab + z.uniform(0, 0.009))
    return p


@klang("schritt_stein", -30, 5)
def _(z):
    p = nagelsohle(z)
    dazu(p, koerper(z, 0.12, [(165, 1, 0.05), (340, 0.7, 0.035), (720, 0.35, 0.02)], 0.1), 0, 0.8)
    dazu(p, rauschen(z, 0.1, [(500, 2500, 0.3, 0.035)]))
    dazu(p, koerner(z, 0.12, 14, (2200, 7000), 0.005), 0.05, 0.12)
    return verhallt(p, ENG, 0.25)


@klang("schritt_holz", -29, 5)
def _(z):  # Hohle Planke
    p = nagelsohle(z, 0.35)
    f = z.uniform(118, 145)
    dazu(p, koerper(z, 0.28, [(f, 1, 0.16), (f * 1.9, 0.9, 0.12), (f * 3.1, 0.6, 0.08), (f * 5.2, 0.35, 0.04)], 0.04))
    dazu(p, koerper(z, 0.2, [(f * 1.12, 0.6, 0.12), (f * 2.3, 0.5, 0.08)]), 0.07, 0.6)
    return dazu(p, rauschen(z, 0.05, [(400, 1800, 0.3, 0.025)]))


@klang("schritt_sand", -31, 5)
def _(z):  # Arena: weich, knirscht
    p = leer(0.3)
    dazu(p, koerner(z, 0.2, 170, (1600, 6500), 0.006, lambda r, m: r.beta(1.6, 2.6, m)), 0, 0.5)
    dazu(p, rauschen(z, 0.2, [(900, 3200, 0.28, 0.14), (250, 700, 0.3, 0.07)], 0.012))
    return dazu(p, ton(150, 85, 0.12, 0.07), 0, 0.5)


@klang("schritt_erde", -31, 5)
def _(z):  # Waldboden, Heu, Stoff: dumpf mit trockenem Laub
    p = leer(0.32)
    dazu(p, ton(190, 95, 0.16, 0.09), 0, 1.0)
    dazu(p, rauschen(z, 0.18, [(200, 800, 0.5, 0.08), (800, 2400, 0.16, 0.08)], 0.006))
    return dazu(p, koerner(z, 0.24, 26, (2500, 8000), 0.009), 0.02, 0.4)


@klang("schritt_wasser", -28, 5)
def _(z):
    p = leer(0.5)
    dazu(p, rauschen(z, 0.3, [(500, 1800, 0.45, 0.16), (1800, 6500, 0.35, 0.12)], 0.012))
    for _ in range(9):
        dazu(p, blase(z.uniform(450, 1500), 0.07, 0.06, z.uniform(0.2, 0.9)), z.uniform(0.03, 0.34), z.uniform(0.15, 0.6))
    return p


@klang("landung", -26, 3)
def _(z):  # Gewicht kommt auf. Der Boden kommt als Schritt dazu.
    p = leer(0.35)
    dazu(p, ton(230, 78, 0.3, 0.17, 0.03), 0, 1.2)
    dazu(p, rauschen(z, 0.2, [(180, 700, 0.55, 0.09), (700, 2600, 0.25, 0.05)]))
    for _ in range(4):  # Rüstung
        dazu(p, bronze(z, z.uniform(1700, 3400), 0.09, 0.12, 0.6, 0.06), z.uniform(0.01, 0.09))
    return p


@klang("rutschen", -26, 2)
def _(z):  # Nägel kratzen über Stein
    d = 0.68
    n = int(d * HZ)
    t = zeit(n)
    h = np.minimum(1, t / 0.03) * np.clip((d - t) / 0.4, 0, 1)
    p = rauschen(z, d, [(350, 1200, 0.45, 3), (1200, 4200, 0.4, 2), (4200, 9000, 0.12, 1.5)]) * h
    u = filt(z.standard_normal(n), "tief", 55)
    p *= 1 + 0.6 * u / np.std(u)
    dazu(p, koerner(z, d, 130, (1800, 6000), 0.008, lambda r, m: r.beta(1.1, 2.0, m)), 0, 0.35)
    return p


@klang("platsch", -22, 2)
def _(z):
    p = leer(1.0)
    dazu(p, ton(210, 90, 0.2, 0.12), 0, 0.8)
    dazu(p, rauschen(z, 0.8, [(300, 1200, 0.6, 0.35), (1200, 4500, 0.45, 0.32), (4500, 11000, 0.2, 0.25)], 0.01))
    for _ in range(26):
        dazu(p, blase(z.uniform(280, 1500), 0.1, 0.09, z.uniform(0.2, 1.0)), 0.06 + z.beta(1.2, 2.4) * 0.75, z.uniform(0.15, 0.7))
    return p


# Treffer und Einschläge -----------------------------------------------------------

@klang("treffer", -23)
def _(z):  # Meißel auf Marmor: kurz und trocken
    p = leer(0.11)
    dazu(p, koerper(z, 0.1, [(1650, 1, 0.045), (2570, 0.6, 0.03), (4100, 0.35, 0.02)]))
    return dazu(p, rauschen(z, 0.05, [(1500, 7000, 0.35, 0.012)]))


@klang("kopf", -21)
def _(z):  # Derselbe Meißel, dazu ein heller Bronzeton
    p = leer(0.42)
    dazu(p, TOENE["treffer"][0](z), 0, 0.8)
    return dazu(p, bronze(z, 2640, 0.4, 0.9, 0.7, 0.32), 0.006)


@klang("kill", -17, 1, 1.3)
def _(z):  # Paukenschlag und zwei Bronzeschalen, eine Quinte auseinander
    p = leer(1.3)
    dazu(p, pauke(z, 92, 0.7, 1.0, 0.5))
    dazu(p, klack(z, 1500, 0.8, 0.04))
    dazu(p, bronze(z, 587.3, 1.0, 0.42, 0.7, 0.8), 0.05)
    return dazu(p, bronze(z, 880.0, 1.15, 0.62, 0.8, 1.1), 0.13)


@klang("schmerz", -21, 3)
def _(z):  # Schlag auf den Brustpanzer
    p = leer(0.32)
    dazu(p, ton(260, 105, 0.25, 0.13, 0.025), 0, 1.0)
    dazu(p, rauschen(z, 0.15, [(220, 900, 0.6, 0.06), (900, 2600, 0.2, 0.03)]))
    return dazu(p, bronze(z, 410 * z.uniform(0.95, 1.05), 0.3, 0.28, 0.4, 0.14))


@klang("stein", -26, 4)
def _(z):  # Kugel in Stein: Splitter spritzen
    p = leer(0.4)
    dazu(p, rauschen(z, 0.1, [(900, 6500, 0.7, 0.03), (300, 900, 0.4, 0.04)], 0.0002))
    dazu(p, koerper(z, 0.12, [(z.uniform(900, 1300), 1, 0.04), (2350, 0.5, 0.025)], 0.1), 0, 0.6)
    return dazu(p, koerner(z, 0.35, 28, (1800, 6500), 0.012, lambda r, m: r.beta(1, 2.6, m)), 0.012, 0.35)


@klang("holz", -26, 3)
def _(z):
    p = leer(0.3)
    dazu(p, holz(z, z.uniform(270, 350), 0.25, 1.2, 0.1))
    dazu(p, rauschen(z, 0.08, [(700, 4000, 0.4, 0.02)], 0.0002))
    return dazu(p, koerner(z, 0.18, 12, (1200, 4000), 0.008), 0.01, 0.35)


@klang("metall", -25, 3)
def _(z):  # Kohlebecken, Wanne, Kultbild
    p = leer(0.6)
    dazu(p, bronze(z, z.uniform(760, 1100), 0.55, 0.9, 1.0, 0.4))
    return dazu(p, rauschen(z, 0.05, [(2000, 9000, 0.4, 0.015)], 0.0002))


@klang("weich", -29, 2)
def _(z):  # Heu, Stoff, Laub
    p = leer(0.22)
    dazu(p, rauschen(z, 0.2, [(200, 900, 0.6, 0.06), (900, 3500, 0.25, 0.05)], 0.002))
    return dazu(p, koerner(z, 0.16, 14, (2500, 7000), 0.008), 0.01, 0.3)


@klang("steckt", -23, 2)
def _(z):  # Klinge oder Bolzen bleibt stecken und zittert nach
    p = leer(0.6)
    dazu(p, holz(z, 240, 0.25, 1.3, 0.1))
    dazu(p, klack(z, 1700, 0.5, 0.03))
    n = int(0.55 * HZ)
    t = zeit(n)
    f = 128 + 14 * np.exp(-t / 0.1)
    zittern = np.sin(2 * np.pi * np.cumsum(f) / HZ)
    return dazu(p, np.sign(zittern) * np.abs(zittern) ** 0.6 * abkling(n, 0.42), 0.008, 0.22)


@klang("fleisch", -24, 2)
def _(z):  # Bolzen oder Messer im Körper
    p = leer(0.25)
    dazu(p, ton(240, 110, 0.15, 0.09), 0, 1.0)
    dazu(p, rauschen(z, 0.14, [(250, 1100, 0.7, 0.06), (1100, 3200, 0.25, 0.035)], 0.002))
    return dazu(p, blase(520, 0.05, 0.05, -0.4), 0.02, 0.3)


@klang("bruch", -18, 2, 1.4)
def _(z):  # Die Statue zerspringt: Riss, große Brocken, kleine Scherben
    p = leer(1.9)
    dazu(p, druckwelle(1.6), 0, 0.8)
    dazu(p, rauschen(z, 0.4, [(200, 900, 0.7, 0.2), (900, 5000, 0.6, 0.1)], 0.0003))
    for _ in range(11):  # Brocken schlagen auf
        t = 0.06 + z.beta(1.3, 2.3) * 1.0
        f = z.uniform(240, 640)
        dazu(p, koerper(z, 0.16, [(f, 1, 0.07), (f * 2.3, 0.7, 0.05), (f * 4.1, 0.5, 0.035), (f * 6.7, 0.3, 0.02)], 0.06), t, z.uniform(0.3, 0.8) * (1.15 - t))
    dazu(p, koerner(z, 1.6, 230, (1300, 6500), 0.022, lambda r, m: r.beta(1.0, 3.2, m)), 0.01, 0.32)
    return verhallt(p, HOF, 0.3)


# Ablauf und Menü --------------------------------------------------------------------

@klang("klick", -31)
def _(z):  # Griffel tippt auf eine Wachstafel
    p = leer(0.1)
    dazu(p, holz(z, 980, 0.08, 1.0, 0.035))
    return dazu(p, rauschen(z, 0.03, [(1500, 5000, 0.12, 0.01)]))


@klang("karte", -23)
def _(z):  # tribut fällt: Steintafel wird gelegt, die Lyra sinkt
    p = leer(1.4)
    dazu(p, koerper(z, 0.25, [(210, 1, 0.11), (455, 0.7, 0.08), (1010, 0.45, 0.05), (2300, 0.25, 0.03)]), 0, 1.0)
    dazu(p, rauschen(z, 0.1, [(400, 3000, 0.4, 0.04)]))
    for i, f in enumerate([293.7, 233.1, 220.0]):
        dazu(p, saite(z, f, 1.0, 0.45, 0.992), 0.1 + i * 0.105, 0.55)
    return verhallt(p, HOF, 0.4)


@klang("upgrade", -22)
def _(z):  # Aufwertung: die Lyra steigt
    p = leer(1.7)
    for i, f in enumerate([293.7, 349.2, 440.0, 587.3]):
        dazu(p, saite(z, f, 1.3, 0.6, 0.995), i * 0.085, 0.6)
    dazu(p, bronze(z, 1174.7, 1.2, 0.2, 0.6, 1.0), 0.27)
    return verhallt(p, HOF, 0.45)


@klang("tick", -27)
def _(z):  # Krotala: Handklappern aus Holz
    p = leer(0.16)
    dazu(p, holz(z, 1240, 0.1, 1.0, 0.045))
    return dazu(p, holz(z, 1390, 0.1, 0.8, 0.04), 0.011)


@klang("los", -19)
def _(z):  # Kurzer Stoß ins Cornu
    p = leer(0.85)
    dazu(p, horn(z, 293.7, 0.42, 1.0, 0.85, 0.028, 0.1))
    dazu(p, pauke(z, 98, 0.45, 0.7))
    return verhallt(p, HOF, 0.55)


@klang("sieg", -17)
def _(z):  # Fanfare aus zwei Cornua mit Tympanon
    p = leer(3.4)
    for t, d, f, g in [(0.0, 0.17, 293.7, 0), (0.19, 0.17, 293.7, 0), (0.38, 0.3, 440.0, 293.7), (0.72, 0.17, 392.0, 261.6), (0.91, 1.25, 587.3, 440.0)]:
        dazu(p, horn(z, f, d, 0.9, 0.86, 0.03, min(0.35, d * 0.4)), t)
        if g:
            dazu(p, horn(z, g, d, 0.6, 0.78, 0.035, min(0.35, d * 0.4)), t + 0.008)
    dazu(p, horn(z, 146.8, 1.25, 0.6, 0.8, 0.05, 0.4), 0.91)
    for t, laut in [(0, 0.8), (0.38, 0.8), (0.72, 0.5), (0.815, 0.5), (0.91, 1.2)]:
        dazu(p, pauke(z, 88, 0.8, laut), t)
    dazu(p, bronze(z, 1174.7, 1.6, 0.16, 0.9, 1.5), 0.91)
    return verhallt(p, raum(z, 1.5, 9, 0.09, 5000), 0.55)


@klang("niederlage", -19)
def _(z):  # Aulos klagt abwärts, zwei dumpfe Schläge
    p = leer(3.0)
    dazu(p, pauke(z, 74, 1.0, 0.9, 0.15))
    for t, d, f, b in [(0.05, 0.36, 440.0, None), (0.42, 0.36, 392.0, None), (0.79, 0.36, 349.2, None), (1.16, 1.15, 311.1, 293.7)]:
        dazu(p, rohr(z, f, d, 0.8, 0.035, min(0.4, d * 0.35), b), t)
    dazu(p, saite(z, 146.8, 1.6, 0.3, 0.995), 1.16, 0.6)
    dazu(p, pauke(z, 74, 1.0, 0.8, 0.15), 1.16)
    return verhallt(p, raum(z, 1.6, 9, 0.09, 3800), 0.5)


# Nachladen: [Anteil der Ladezeit, Teil]. Der letzte Teil sitzt kurz vor dem Ende.
MAGAZIN = [[0.08, "lade_raus"], [0.55, "lade_rein"], [0.8, "lade_schluss"]]
RIEGEL = [[0.05, "lade_raus"], [0.3, "lade_patrone"], [0.45, "lade_patrone"], [0.6, "lade_patrone"], [0.82, "lade_schluss"]]
LADEN = {
    "wolf": MAGAZIN, "luchs": MAGAZIN, "wiesel": MAGAZIN, "falke": MAGAZIN, "adler": MAGAZIN,
    "gams": RIEGEL, "hirsch": RIEGEL,
    "dachs": [[0.08, "lade_patrone"], [0.24, "lade_patrone"], [0.4, "lade_patrone"], [0.56, "lade_patrone"], [0.8, "lade_schluss"]],
    "baer": [[0.05, "lade_auf"], [0.42, "lade_patrone"], [0.58, "lade_patrone"], [0.86, "lade_zu"]],
    "keiler": [[0.15, "lade_rakete"], [0.82, "lade_zu"]],
    "uhu": [[0.08, "lade_spannen"], [0.72, "lade_bolzen"]],
}


def baue(was):
    name, v = was
    f, laut, _, druck = TOENE[name]
    p = fertig(f(zufall(f"{name}{v}")), laut, druck)
    wavfile.write(WURZEL / "klang" / f"{name}_{v}.wav", HZ, (p * 32767).astype(np.int16))


def main():
    (WURZEL / "klang").mkdir(exist_ok=True)
    nur = sys.argv[1:]
    with Pool() as pool:
        pool.map(baue, [(n, v) for n, t in TOENE.items() if not nur or n in nur for v in range(t[2])], 1)
    daten = {"varianten": {n: t[2] for n, t in TOENE.items()}, "laden": LADEN}
    (WURZEL / "daten" / "klang.json").write_text(json.dumps(daten, ensure_ascii=False, indent=1) + "\n")


if __name__ == "__main__":
    main()
