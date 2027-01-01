#!/usr/bin/env python3
"""Rechnet den hellen Stein der Menüs aus den Marmorstoffen der Karten. Ergebnis: oberflaeche/stein.webp"""
import os
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter, map_coordinates

B, H = 2560, 1440
KACHEL = 1040.0  # so groß liegt der Stoff auf der Platte
ort = os.path.join(os.path.dirname(__file__), "..")


def stoff(name):
    return np.asarray(Image.open(os.path.join(ort, "grafik/stoffe", name)).convert("RGB"), float) / 255.0


def lege(bild, mal, weg):  # die Stoffe sind stark gepackt, daher geglättet
    bild = gaussian_filter(bild, (2.5, 2.5, 0), mode="wrap")
    y, x = np.mgrid[0:H, 0:B] / KACHEL * mal + weg
    return np.stack([map_coordinates(bild[..., k], [y * bild.shape[0], x * bild.shape[1]], order=1, mode="grid-wrap") for k in range(3)], -1)


def weich(a, b, t):
    t = np.clip((t - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


f, n = stoff("marmor_f.webp"), stoff("marmor_n.webp")
korn = lege(f, 1.0, 0.0) * 2.0
fleck = lege(f, 0.31, 0.37)[..., 1] * 2.0
rau = lege(n, 1.0, 0.0)[..., :2] - 0.5
licht = 1.0 + (-rau[..., 0] + rau[..., 1]) * 1.6  # von links oben
farbe = (np.array([222, 216, 207]) / 255.0) ** 2.2
fein = np.random.default_rng(3).normal(size=(H, B))
fein = fein * 0.006 + gaussian_filter(fein, 1.5) * 0.05  # feine Körnung
bild = farbe * (1 + (korn - 1) * 1.1) * (0.9 + 0.17 * weich(0.75, 1.25, fleck))[..., None] * (licht + fein)[..., None]
Image.fromarray((np.clip(bild, 0, 1) ** (1 / 2.2) * 255).astype(np.uint8)).save(os.path.join(ort, "oberflaeche/stein.webp"), quality=92, method=6)
