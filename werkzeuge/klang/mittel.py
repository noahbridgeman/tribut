"""Werkzeugkasten für die Geräusche von tribut: Rauschen, Körper, Saiten, Bläser, Raum.

Alles wird berechnet, es stecken keine fremden Aufnahmen darin.
"""
import zlib

import numpy as np
from scipy.signal import butter, fftconvolve, lfilter, sosfilt, sosfiltfilt

HZ = 48000


def zufall(name):
    """Jedes Geräusch hat seinen eigenen, immer gleichen Zufall."""
    return np.random.default_rng(zlib.crc32(name.encode()))


def leer(dauer):
    return np.zeros(int(dauer * HZ))


def zeit(n):
    return np.arange(n) / HZ


def dazu(p, x, ab=0.0, laut=1.0):
    i = int(ab * HZ)
    n = min(len(x), len(p) - i)
    if n > 0:
        p[i:i + n] += x[:n] * laut
    return p


def filt(x, art, f, grad=2):
    f = np.clip(np.asarray(f, float), 15, HZ * 0.49)
    return sosfilt(butter(grad, f, {"tief": "low", "hoch": "high", "band": "band"}[art], fs=HZ, output="sos"), x)


def abkling(n, t60):
    return 10 ** (-3 * zeit(n) / t60)


def rauschen(z, dauer, baender, an=0.0004):
    """Summe aus Rauschbändern [von, bis, Stärke, Nachhallzeit]. Hohe Bänder klingen meist schneller ab."""
    n = int(dauer * HZ)
    p = np.zeros(n)
    for f0, f1, laut, t60 in baender:
        x = filt(z.standard_normal(n), "band", [f0, f1])
        x /= np.sqrt(np.mean(x ** 2)) + 1e-9
        p += x * laut * abkling(n, t60)
    return p * np.minimum(1, zeit(n) / an)


def koerper(z, dauer, moden, streu=0.0):
    """Angeschlagener Körper: Moden [Frequenz, Stärke, Nachhallzeit]."""
    n = int(dauer * HZ)
    t = zeit(n)
    p = np.zeros(n)
    for f, laut, t60 in moden:
        f *= 1 + z.uniform(-streu, streu)
        if f < HZ * 0.45:
            p += laut * np.sin(2 * np.pi * f * t + z.uniform(0, 0.6)) * abkling(n, t60)
    return p * np.minimum(1, t / 0.0002)


def ton(f0, f1, dauer, t60, kurve=0.03):
    """Tiefer Schlag, dessen Tonhöhe schnell von f0 auf f1 fällt."""
    n = int(dauer * HZ)
    t = zeit(n)
    f = f1 + (f0 - f1) * np.exp(-t / kurve)
    return np.sin(2 * np.pi * np.cumsum(f) / HZ) * abkling(n, t60) * np.minimum(1, t / 0.0008)


def druckwelle(ms, dauer=0.05):
    """Friedlander-Kurve: der Druckstoß an einer Mündung."""
    t = zeit(int(dauer * HZ)) / (ms / 1000)
    return (1 - t) * np.exp(-t)


def koerner(z, dauer, menge, f, t60, huelle=None, streu=0.5):
    """Viele kleine Körner: Sand, Kies, Splitter. f = [tiefste, höchste] Frequenz."""
    n = int(dauer * HZ)
    p = np.zeros(n + HZ // 4)
    m = z.poisson(menge)
    wo = np.sort(z.uniform(0, 1, m)) if huelle is None else np.clip(huelle(z, m), 0, 1)
    for u in wo:
        l = int(HZ * t60 * z.uniform(1 - streu, 1 + streu) * 1.2) + 8
        t = zeit(l)
        fr = np.exp(z.uniform(np.log(f[0]), np.log(f[1])))
        k = np.sin(2 * np.pi * fr * t + z.uniform(0, 6)) * np.exp(-t * 6.9 / t60)
        k += 0.6 * z.standard_normal(l) * np.exp(-t * 14 / t60)
        i = int(u * (n - 1))
        l = min(l, len(p) - i)
        p[i:i + l] += k[:l] * z.uniform(0.15, 1) ** 2
    return p[:n]


def blase(f, dauer, t60, steigt=0.5):
    """Luftblase im Wasser: klingt und steigt dabei an."""
    n = int(dauer * HZ)
    t = zeit(n)
    return np.sin(2 * np.pi * np.cumsum(f * (1 + steigt * t / dauer)) / HZ) * abkling(n, t60) * np.minimum(1, t / 0.001)


def saite(z, f, dauer, hell=0.5, daempf=0.996):
    """Gezupfte Darmsaite (Karplus-Strong)."""
    n = int(dauer * HZ)
    per = HZ / f - 0.5
    N = int(per)
    b = per - N
    x = np.zeros(n)
    s = filt(z.standard_normal(N * 3), "tief", 900 + 7000 * hell)[N * 2:]
    s -= np.roll(s, max(1, N // 5))  # Zupfstelle
    x[:N] = s / (np.max(np.abs(s)) + 1e-9)
    # Schleife: Mittelung (Dämpfung der Höhen) und Bruchteil der Laufzeit
    c = np.convolve([0.5, 0.5], [1 - b, b]) * daempf
    a = np.zeros(N + 3)
    a[0] = 1
    a[N:N + 3] = -c
    return lfilter([1], a, x)


def horn(z, f, dauer, laut=1.0, scharf=0.8, an=0.045, ab=0.09, von=0.94):
    """Römisches Blechhorn (Cornu): je lauter, desto mehr Obertöne."""
    n = int(dauer * HZ)
    t = zeit(n)
    h = np.minimum(1, t / an) ** 1.4 * np.minimum(1, (dauer - t) / ab)
    h *= 0.82 + 0.18 * np.exp(-t / 0.12)
    beben = 1 + 0.004 * np.sin(2 * np.pi * 5.3 * t) * np.minimum(1, t / 0.35)
    wackeln = filt(z.standard_normal(n), "tief", 12)
    wackeln /= np.std(wackeln) + 1e-9
    fr = f * beben * (1 - (1 - von) * np.exp(-t / 0.022)) * (1 + 0.0016 * wackeln)
    ph = 2 * np.pi * np.cumsum(fr) / HZ
    p = np.zeros(n)
    for k in range(1, 22):
        if f * k > 11000:
            break
        # Trichter hebt um 500 bis 1300 Hz an
        form = 1 / (1 + (k * f / 1500) ** 2) + 0.5 * np.exp(-((k * f - 850) / 420) ** 2)
        p += np.sin(k * ph + 0.3 * k) * form * h ** (1 + (k - 1) * (1 - scharf) * 0.9)
    luft = filt(z.standard_normal(n), "band", [700, 3500]) * h * 0.03
    return (p * 0.35 + luft) * laut


def rohr(z, f, dauer, laut=1.0, an=0.03, ab=0.08, bis=None):
    """Aulos: Doppelrohrblatt, näselnd."""
    n = int(dauer * HZ)
    t = zeit(n)
    fr = np.full(n, f) if bis is None else f * (bis / f) ** (t / dauer) ** 2.5
    fr = fr * (1 + 0.007 * np.sin(2 * np.pi * 5.6 * t) * np.minimum(1, t / 0.3))
    ph = np.cumsum(fr) / HZ % 1
    x = np.where(ph < 0.32, np.sin(np.pi * ph / 0.32), -0.25)
    x = x + 0.05 * z.standard_normal(n)
    y = filt(x, "band", [900, 1500]) * 1.1 + filt(x, "band", [2300, 3200]) * 0.45 + filt(x, "tief", 900) * 0.6
    h = np.minimum(1, t / an) * np.minimum(1, (dauer - t) / ab)
    return y * h * laut * 0.5


def pauke(z, f, dauer, laut=1.0, hell=0.4):
    """Rahmentrommel (Tympanon) mit Fell."""
    n = int(dauer * HZ)
    t = zeit(n)
    p = np.zeros(n)
    for v, a, d in [(1, 1, 0.55), (1.59, 0.55, 0.32), (2.14, 0.4, 0.25), (2.65, 0.28, 0.18), (3.16, 0.2, 0.14), (4.06, 0.12, 0.1)]:
        fr = f * v * (1 + 0.12 * np.exp(-t / 0.025))
        p += a * np.sin(2 * np.pi * np.cumsum(fr) / HZ) * abkling(n, d * dauer * 1.4)
    p += rauschen(z, dauer, [(300, 2400, hell, 0.05), (2000, 7000, hell * 0.4, 0.02)])
    return p * laut * np.minimum(1, t / 0.0006)


def bronze(z, f, dauer, laut=1.0, hell=1.0, t60=None):
    """Bronzeschale: leicht verstimmte Teiltöne, die schweben."""
    t60 = t60 or dauer
    moden = []
    for v, a, d in [(1, 1, 1), (2.03, 0.42, 0.75), (2.74, 0.5 * hell, 0.55), (3.9, 0.22 * hell, 0.4), (5.38, 0.3 * hell, 0.28), (7.9, 0.16 * hell, 0.16), (10.7, 0.09 * hell, 0.1)]:
        moden += [(f * v, a, t60 * d), (f * v * 1.0032, a * 0.45, t60 * d * 0.9)]
    return koerper(z, dauer, moden) * laut * 0.5


def holz(z, f, dauer=0.2, laut=1.0, t60=0.09):
    return koerper(z, dauer, [(f, 1, t60), (f * 1.83, 0.6, t60 * 0.7), (f * 2.9, 0.45, t60 * 0.5), (f * 4.6, 0.3, t60 * 0.3), (f * 7.1, 0.18, t60 * 0.2)], 0.04) * laut * 0.6


def klack(z, f, laut=1.0, t60=0.05, dauer=0.12):
    """Metall auf Metall: Teile einer Mechanik."""
    p = koerper(z, dauer, [(f, 0.7, t60), (f * 1.47, 0.6, t60 * 0.8), (f * 2.09, 0.55, t60 * 0.6), (f * 2.83, 0.4, t60 * 0.45), (f * 3.91, 0.3, t60 * 0.3)], 0.05)
    p += rauschen(z, dauer, [(f, min(f * 5, 15000), 0.5, 0.014)])
    p += rauschen(z, dauer, [(250, 900, 0.35, 0.03)])
    return p * laut * 0.4


def raum(z, hall=0.9, frueh=8, weite=0.05, hoch=5000, dichte=1.0):
    """Impulsantwort eines steinernen Hofes: einzelne Echos, dann dichter Nachhall."""
    n = int(hall * 1.1 * HZ)
    ir = np.zeros(n)
    for _ in range(frueh):
        d = z.uniform(0.007, weite)
        ir[int(d * HZ)] += z.choice([-1, 1]) * 0.55 * np.exp(-d * 14)
    x = rauschen(z, hall * 1.1, [(170, 500, 0.7, hall), (500, 1500, 0.8, hall * 0.85), (1500, 4000, 0.7, hall * 0.65), (4000, 9000, 0.4, hall * 0.4)])
    x *= np.minimum(1, zeit(n) / 0.03)
    ir += x * 0.03 * dichte
    ir = filt(filt(ir, "tief", hoch), "hoch", 170, 1)
    return ir / np.sqrt(np.sum(ir ** 2))  # gleich viel Energie, egal wie lang


def verhallt(p, ir, menge):
    return p + fftconvolve(p, ir)[:len(p)] * menge


def pegel(p):
    """Gehörte Lautstärke in dB: lautester Zehntel-Sekunden-Abschnitt, Tiefen wie im Ohr abgeschwächt."""
    x = filt(filt(p, "hoch", 180, 1), "tief", 9000, 1)
    f = int(0.1 * HZ)
    e = np.convolve(np.r_[x, np.zeros(f)] ** 2, np.ones(f) / f)
    return 10 * np.log10(np.max(e) + 1e-12)


def begrenzer(p, decke=0.93):
    """Schaut voraus und senkt Spitzen weich, statt sie abzuschneiden."""
    w = int(0.0015 * HZ)
    a = np.abs(p)
    spitze = np.max(np.lib.stride_tricks.sliding_window_view(np.pad(a, w), 2 * w + 1), axis=1)
    g = np.minimum(1, decke / np.maximum(spitze, 1e-9))
    g = np.convolve(np.pad(g, w, mode="edge"), np.ones(2 * w + 1) / (2 * w + 1), "valid")
    return np.clip(p * g, -decke, decke)


def fertig(p, ziel, druck=1.0):
    """Tiefstes Rumpeln weg, sättigen, auf die Ziel-Lautstärke bringen, Ende ausblenden."""
    p = sosfiltfilt(butter(1, 28, "high", fs=HZ, output="sos"), p)
    p = p / (np.max(np.abs(p)) + 1e-9)
    if druck > 1:
        p = np.tanh(p * druck) / np.tanh(druck)
    for _ in range(4):
        p = begrenzer(p * 10 ** ((ziel - pegel(p)) / 20))
    # Stille am Ende abschneiden
    laut = np.nonzero(np.abs(p) > 0.0006)[0]
    p = p[:min(len(p), laut[-1] + int(0.01 * HZ))]
    n = min(len(p), int(0.03 * HZ))
    p[-n:] *= np.linspace(1, 0, n) ** 1.5
    return p
