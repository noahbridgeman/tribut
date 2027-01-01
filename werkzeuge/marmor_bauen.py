#!/usr/bin/env python3
"""Rechnet den hellen Marmor der Menüs: ruhige Fläche, wenige weiche Adern. Ergebnis: oberflaeche/marmor.webp"""
import os
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter, zoom

B, H = 2560, 1440
zufall = np.random.default_rng(11)


def wolke(weit, stufen=5):
    """Glattes Rauschen zwischen -1 und 1, weit = Größe der größten Flecken in Punkten"""
    s, a = np.zeros((H, B)), 1.0
    for _ in range(stufen):
        n = zufall.normal(size=(int(H / weit) + 4, int(B / weit) + 4))
        s += a * zoom(n, weit, order=3)[int(weit):int(weit) + H, int(weit):int(weit) + B]
        weit, a = max(weit / 2, 2), a * 0.5
    return s / np.abs(s).max()


y, x = np.mgrid[0:H, 0:B].astype(float)
weg = (x * 0.8 + y * 0.55) / 900.0  # Hauptrichtung: schräg, damit sich keine Adern zu Ringen schließen
ader = np.zeros((H, B))
schleier = np.zeros((H, B))
for staerke, breite, biegung, dichte in [(1.0, 0.0035, 0.34, 1.0), (0.55, 0.0022, 0.42, 1.9), (0.3, 0.002, 0.5, 3.1)]:
    w = weg * dichte + wolke(900) * biegung + wolke(210, 7) * 0.075 + zufall.random()
    d = np.abs((w % 1.0) - 0.5)
    wo = np.clip(wolke(480) * 2.2 + 0.35, 0, 1)  # Adern verlieren sich und tauchen wieder auf
    ader += staerke * wo * np.exp(-d / breite)
    schleier += staerke * wo * np.exp(-d / (breite * 16))
t = np.clip(gaussian_filter(ader, 0.8) * 0.5 + schleier * 0.2, 0, 0.7)[..., None]
hell = 1.0 + wolke(900) * 0.018 + zufall.normal(size=(H, B)) * 0.003
grund = np.array([243, 241, 237.0])
grau = np.array([148, 148, 152.0])
bild = (grund * (1 - t) + grau * t) * hell[..., None]
ziel = os.path.join(os.path.dirname(__file__), "..", "oberflaeche", "marmor.webp")
Image.fromarray(np.clip(bild, 0, 255).astype(np.uint8)).save(ziel, quality=88, method=6)
