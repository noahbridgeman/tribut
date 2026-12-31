"""Vergleicht je Karte die Umgebung (daten/ambiente.json) mit den Schritten eines Gegners in 20 m Entfernung.

Aufruf: python3 werkzeuge/klang/pegel.py [Lautstärke des Regens in dB]   (mit Regen, siehe REGEN in grafik/ambiente.gd; braucht numpy, scipy, ffmpeg)
Zeigt je Boden, wie viele dB der Schritt in seiner deutlichsten Oktave über der Umgebung liegt.
Mitgerechnet ist, dass die Umgebung vor den Schritten zurücktritt (Ambiente.WEICHT).
Auf den häufigsten Böden der Karte sollen es mindestens 10 dB sein.
"""
import json
import pathlib
import subprocess
import sys

import numpy as np
from scipy.signal import butter, sosfilt

HZ = 44100
WURZEL = pathlib.Path(__file__).resolve().parents[2]
OKTAVEN = [250, 500, 1000, 2000, 4000]
WEICHT = 7  # dB, gemessen bei Schritten in 10 bis 20 m
WEG = 20 * np.log10(0.56 * 1.6 * 9 / 20)  # main.gd: Schritt des Gegners, Ton: unit_size 9


def lade(datei):
    roh = subprocess.run(["ffmpeg", "-v", "error", "-i", str(datei), "-ac", "1", "-ar", str(HZ), "-f", "f32le", "-"], capture_output=True, check=True).stdout
    return np.frombuffer(roh, np.float32).astype(float)


def pegel(x, anteil):
    """Lautstärke je Oktave in dB, aus Fenstern von 50 ms. anteil: Prozentrang der Fenster."""
    k = HZ // 20
    aus = []
    for f in OKTAVEN:
        y = sosfilt(butter(2, [f / 2 ** 0.5, f * 2 ** 0.5], "band", fs=HZ, output="sos"), np.pad(x, (0, k)))
        e = np.array([np.mean(y[i:i + k] ** 2) for i in range(0, len(y) - k, k // 2)])
        aus.append(10 * np.log10(np.percentile(e, anteil) + 1e-12))
    return np.array(aus)


schritte = {}
for boden in ["stein", "sand", "holz", "erde", "wasser"]:
    l = [pegel(lade(d), 100) for d in sorted((WURZEL / "klang").glob(f"schritt_{boden}_*.wav"))]
    schritte[boden] = np.mean(l, axis=0) + WEG + WEICHT
schleifen = {}
for id_, karte in json.loads((WURZEL / "daten/ambiente.json").read_text()).items():
    summe = np.zeros(len(OKTAVEN))
    if len(sys.argv) > 1:
        karte["schleifen"]["regen"] = float(sys.argv[1])
    for name, db in karte["schleifen"].items():
        if name not in schleifen:
            schleifen[name] = pegel(lade(WURZEL / "klang/ambiente" / f"{name}.ogg"), 90)  # die lauteren Momente
        summe += 10 ** ((schleifen[name] + db) / 10)
    print(f"{id_:12}", "  ".join(f"{b} {np.max(s - 10 * np.log10(summe)):3.0f}" for b, s in schritte.items()))
