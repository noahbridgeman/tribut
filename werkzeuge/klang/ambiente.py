"""Schneidet die Umgebungsgeräusche der Karten aus freien Aufnahmen (CC0) nach klang/ambiente/.

Aufruf: python3 werkzeuge/klang/ambiente.py <Ordner mit den Quellen> [Name ...]   (braucht numpy, scipy, ffmpeg mit libvorbis)
Der Ordner enthält Klone von funcoder/omarchy-ambient und robj1925/free-sfx-library, Herkunft in klang/HERKUNFT.md.
Welche Karte was wie laut spielt, steht in daten/ambiente.json.

Alle Schleifen sind gleich laut (RMS -26 dB) und schließen nahtlos. Ihre Längen sind verschieden, damit sich
die Mischung einer Karte nicht hörbar wiederholt. Schwankungen sind halbiert: keine Bö und keine Welle sticht heraus.
"""
import pathlib
import subprocess
import sys

import numpy as np
from scipy.ndimage import gaussian_filter1d
from scipy.signal import butter, sosfiltfilt

HZ = 44100
ZIEL = 10 ** (-26 / 20)
WURZEL = pathlib.Path(__file__).resolve().parents[2]
QUELLE = pathlib.Path(sys.argv[1])
WEIT = "funcoder/omarchy-ambient/sounds/"
ROT = "robj1925/free-sfx-library/sounds/redeclipse-ambience/"

# Name: (Datei, ab Sekunde, Länge der Schleife, Hochpass, Tiefpass)
SCHLEIFEN = {
    "wellen": (WEIT + "waves.ogg", 100, 47, 60, 3500),
    "wind": (WEIT + "wind.ogg", 55, 53, 70, 2500),
    "voegel": (WEIT + "birds.ogg", 52, 71, 300, 9000),
    "bach": (WEIT + "stream.ogg", 30, 31, 150, 5000),
    "grillen": (WEIT + "crickets.ogg", 225, 41, 1500, 7000),
    "zug": (WEIT + "wind.ogg", 5, 37, 70, 800),  # Luftzug in Räumen und Gruben
    "aehren": (WEIT + "wind.ogg", 110, 43, 700, 6000),  # Wind in Korn und Weinlaub
    "wasser": (WEIT + "stream.ogg", 90, 29, 120, 900),  # ruhiges Wasser an Mauer und Bordwand
    "regen": (WEIT + "rain.ogg", 60, 39, 150, 5000),
}
# Einzelne Klänge: (Datei, ab Sekunde, Dauer, Hochpass, Tiefpass, Einblenden, Ausblenden)
EINZELN = {
    "donner_0": (WEIT + "storm.ogg", 231, 22, 35, 500, 1.5, 8),
    "donner_1": (WEIT + "storm.ogg", 273.5, 26, 35, 420, 1.5, 8),
    "tropfen_0": (ROT + "water_drops.ogg", 0.62, 0.8, 200, 4000, 0.01, 0.5),
    "tropfen_1": (ROT + "water_drops.ogg", 2.88, 1.6, 200, 4000, 0.01, 1),
    "tropfen_2": (ROT + "water_drops.ogg", 7.58, 1.8, 200, 4000, 0.01, 1),
}


def lade(datei, ab=0.0, dauer=None):
    zeit = ["-ss", str(ab)] + (["-t", str(dauer)] if dauer else [])
    roh = subprocess.run(["ffmpeg", "-v", "error", *zeit, "-i", str(QUELLE / datei), "-ac", "2", "-ar", str(HZ), "-f", "f32le", "-"],
        capture_output=True, check=True).stdout
    return np.frombuffer(roh, np.float32).reshape(-1, 2).astype(float)


def filt(x, hoch, tief):
    x = sosfiltfilt(butter(2, hoch, "high", fs=HZ, output="sos"), x, axis=0)
    return sosfiltfilt(butter(2, tief, "low", fs=HZ, output="sos"), x, axis=0)


def rms(x):
    return np.sqrt(np.mean(x ** 2))


def ruhiger(x):
    """Langsame Schwankungen der Lautstärke halbieren (in dB)."""
    k = HZ // 20
    n = len(x) // k + 1
    e = np.array([rms(x[i * k:(i + 1) * k]) if i * k < len(x) else 0 for i in range(n)])
    e = np.sqrt(gaussian_filter1d(e ** 2, 12, mode="nearest")) + 1e-6
    g = np.interp(np.arange(len(x)), (np.arange(n) + 0.5) * k, (rms(x) / e) ** 0.5)
    return x * g[:, None]


def schleife(x, n):
    """Das Ende blendet in den Anfang über. x ist länger als n."""
    b = len(x) - n
    t = np.linspace(0, np.pi / 2, b)[:, None]
    y = x[:n].copy()
    y[:b] = x[:b] * np.sin(t) + x[n:] * np.cos(t)
    return y


def feuer(dauer=29):
    """Die Aufnahme ist nur 3 Sekunden lang: zufällige Stücke daraus, links und rechts verschieden, überblendet."""
    q = lade(ROT + "fire_loop.ogg")[:, 0]
    z = np.random.default_rng(7)
    l, h = int(1.6 * HZ), int(0.8 * HZ)
    n = round(dauer * HZ / h) * h
    huelle = np.sin(np.pi * (np.arange(l) + 0.5) / l)
    p = np.zeros((n, 2))
    for s in range(2):
        for i in range(0, n, h):
            a = z.integers(0, len(q) - l)
            p[(i + np.arange(l)) % n, s] += q[a:a + l] * huelle
    return p


def schreibe(name, x):
    spitze = np.max(np.abs(x))
    if spitze > 0.89:  # weich begrenzen statt übersteuern
        x = np.tanh(x / 0.89) * 0.89
    ziel = WURZEL / "klang" / "ambiente" / f"{name}.ogg"
    ziel.parent.mkdir(parents=True, exist_ok=True)
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(HZ), "-ac", "2", "-i", "-", "-map_metadata", "-1",
        "-fflags", "+bitexact", "-flags:a", "+bitexact", "-c:a", "libvorbis", "-q:a", "2", str(ziel)], input=x.astype(np.float32).tobytes(), check=True)
    print(f"{name}: {len(x) / HZ:.1f} s, RMS {20 * np.log10(rms(x)):.1f} dB, Spitze {20 * np.log10(np.max(np.abs(x))):.1f} dB, {ziel.stat().st_size // 1024} KB")


nur = sys.argv[2:]
for name, (datei, ab, laenge, hoch, tief) in SCHLEIFEN.items():
    if not nur or name in nur:
        x = ruhiger(filt(lade(datei, ab, laenge + 4), hoch, tief))
        x = schleife(x, laenge * HZ)
        schreibe(name, x * ZIEL / rms(x))
if not nur or "feuer" in nur:
    x = filt(feuer(), 90, 6000)
    schreibe("feuer", x * ZIEL / rms(x))
for name, (datei, ab, dauer, hoch, tief, ein, weg) in EINZELN.items():
    if not nur or name in nur:
        x = filt(lade(datei, ab, dauer), hoch, tief)
        t = np.arange(len(x)) / HZ
        x *= (np.clip(t / ein, 0, 1) * np.clip((dauer - t) / weg, 0, 1))[:, None]  # Donner rollt an, kein Schlag
        x *= ZIEL / rms(x)
        schreibe(name, x)
