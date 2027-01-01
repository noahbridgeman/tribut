#!/usr/bin/env python3
"""Rechnet den Stein der Menüs: behauener Kalkstein mit Poren, Körnung und kleinen Ausbrüchen, ohne Adern.
Aus einem Höhenbild entsteht das Licht von links oben, wie bei der Schrift. Ergebnis: oberflaeche/stein.webp"""
import os
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter, rotate

B, H = 2560, 1440
zufall = np.random.default_rng(7)


def rauschen(hoch, breit, drehen=0.0):
    """Glattes Rauschen mit Streuung 1, Flecken so hoch und breit wie angegeben"""
    k = max(1, int(min(hoch, breit) / 3))  # große Flecken in kleiner Auflösung rechnen
    h, b = H // k + 2, B // k + 2
    if drehen:
        d = int(np.hypot(h, b)) + 2
        n = rotate(gaussian_filter(zufall.normal(size=(d, d)), (hoch / k, breit / k)), drehen, reshape=False, order=1, mode="wrap")
        n = n[(d - h) // 2:(d - h) // 2 + h, (d - b) // 2:(d - b) // 2 + b]
    else:
        n = gaussian_filter(zufall.normal(size=(h, b)), (hoch / k, breit / k))
    if k > 1:
        n = np.asarray(Image.fromarray(n.astype(np.float32)).resize((b * k, h * k), Image.BICUBIC))
    n = n[:H, :B]
    return (n - n.mean()) / n.std()


def stufe(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


# Höhe in Bildpunkten
haufen = rauschen(110, 170)  # wo der Stein poröser ist
poren = stufe(2.75, 3.6, rauschen(2.2, 4.2) + haufen * 0.42)
loecher = stufe(3.0, 3.4, rauschen(5.5, 9) + haufen * 0.3 + rauschen(1.6, 1.6) * 0.16)
hiebe = rauschen(3.4, 11, 52) * stufe(0.0, 1.4, rauschen(120, 120))  # Spuren vom Zahneisen
# Abgeplatzte Schichten: Stufen mit scharfer Kante, die sich immer wieder verlieren
b_ = rauschen(60, 95) * 0.9 + rauschen(14, 18) * 0.2 + rauschen(3, 3) * 0.045
platten = np.floor(b_) + stufe(0.0, 0.13, b_ % 1.0)
hoehe = (platten - b_) * 2.0 * stufe(-0.2, 1.0, rauschen(60, 80)) + rauschen(24, 30) * 0.8
hoehe += rauschen(7, 8) * 0.45 + rauschen(2.6, 2.8) * 0.3 + rauschen(1.2, 1.2) * 0.13 + hiebe * 0.3
hoehe -= poren * 2.0 + loecher * 4.2
hoehe = gaussian_filter(hoehe, 0.6)
dy, dx = np.gradient(hoehe)
licht = 1.0 + np.clip((dx * 0.55 + dy * 0.83) * 0.5, -0.34, 0.17)
tief = 1.0 - 0.2 * gaussian_filter(poren, 1.0) - 0.28 * gaussian_filter(loecher, 1.6)

flecken = rauschen(150, 260) * 0.022 + rauschen(38, 60) * 0.02 + rauschen(9, 24) * 0.012  # wolkig, leicht geschichtet
farbe = np.array([216, 208, 195.0]) * (1 + flecken[..., None]) + rauschen(120, 200)[..., None] * np.array([1.2, 0.3, -1.6])
bild = farbe * (licht * tief)[..., None]
ziel = os.path.join(os.path.dirname(__file__), "..", "oberflaeche", "stein.webp")
Image.fromarray(np.clip(bild, 0, 255).astype(np.uint8)).save(ziel, quality=86, method=6)
