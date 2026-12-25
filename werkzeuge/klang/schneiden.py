"""Schneidet die Geräusche von tribut aus freien Aufnahmen (CC0) nach klang/ und schreibt daten/klang.json.

Aufruf: python3 werkzeuge/klang/schneiden.py <Ordner mit den Quellen> [Name ...]   (braucht numpy, scipy, ffmpeg)
Der Ordner enthält Klone dieser Sammlungen, Herkunft und Lizenzen stehen in klang/HERKUNFT.md:
buddingmonkey/freefirearmssfxlibrary, robj1925/free-sfx-library, petroulacl/fps-asset-kit, sgossner/vsco-2-ce
"""
import json
import pathlib
import subprocess
import sys
from functools import lru_cache
from multiprocessing import Pool

import numpy as np
from scipy.io import wavfile

from mittel import HZ, dazu, fertig, filt, leer, raum, verhallt, zeit, zufall

WURZEL = pathlib.Path(__file__).resolve().parents[2]
QUELLE = pathlib.Path(sys.argv[1] if len(sys.argv) > 1 else ".")
WAFFEN = "buddingmonkey/freefirearmssfxlibrary/"
SCHUSS = WAFFEN + "Prepared SFX/"
GRIFF = WAFFEN + "Master Tracks/"
FREI = "robj1925/free-sfx-library/sounds/lavender-cc0-sounds/"
KENNEY = FREI + "kenney_impactsounds/Audio/"
RPG = FREI + "kenney_rpgaudio/Audio/"
WISCH = FREI + "Micro Pack - Organic Wooshes/"
FALL = FREI + "75-cc0-breaking-falling-hit-sfx/bfh1_"
MIX = FREI + "100-cc0-sfx-2/sfx100v2_"
FANTOZZI = "petroulacl/fps-asset-kit/sfx/footsteps/Fantozzi-footsteps/ogg/Fantozzi-"
VSCO = "sgossner/vsco-2-ce/"
TOENE = {}


@lru_cache(None)
def lade(datei):
    voll = QUELLE / datei
    if not voll.exists():
        raise FileNotFoundError(voll)
    roh = subprocess.run(["ffmpeg", "-v", "error", "-i", str(voll), "-ac", "2", "-ar", str(HZ), "-f", "f32le", "-"], capture_output=True, check=True).stdout
    x = np.frombuffer(roh, np.float32).reshape(-1, 2).astype(float)
    return x[:, np.argmax(np.sum(x ** 2, axis=0))]  # eine Seite, gemischt löschen sich Höhen aus


def ausschnitte(x, luecke=0.35, schwelle=0.12):
    """Anfänge und Enden der einzelnen Aufnahmen in einer Datei, in Sekunden."""
    w = HZ // 100
    e = np.array([np.max(np.abs(x[i:i + w])) for i in range(0, len(x), w)])
    o = []
    for i in np.nonzero(e > e.max() * schwelle)[0]:
        if not o or i / 100 - o[-1][1] > luecke:
            o.append([i / 100, i / 100])
        o[-1][1] = (i + 1) / 100
    return o


def nimm(datei, dauer=None, nr=0, ton=1.0, vor=0.004, luecke=0.35):
    """Aufnahme nr aus der Datei, ab dem Anschlag. ton: Abspieltempo, unter 1 tiefer und länger. Spitze = 1."""
    x = lade(datei)
    l = ausschnitte(x, luecke)
    a, e = l[nr % len(l)]
    w = int(a * HZ)
    st = np.max(np.abs(x[w:int(e * HZ)]))
    an = w - HZ // 100 + int(np.argmax(np.abs(x[max(0, w - HZ // 100):int(e * HZ)]) > 0.1 * st)) - int(vor * HZ)
    an = max(0, an)
    n = int((dauer if dauer else e - a + 0.15) * HZ * ton)
    y = x[an:an + n].copy()
    y = y / (np.max(np.abs(y)) + 1e-9)
    if ton != 1.0:
        y = np.interp(np.arange(0, len(y) - 1, ton), np.arange(len(y)), y)
    k = min(len(y) // 2, int((0.25 if dauer and dauer > 0.5 else 0.03) * HZ))
    y[-k:] *= np.linspace(1, 0, k) ** 1.5
    r = min(len(y), int(0.001 * HZ))
    y[:r] *= np.linspace(0, 1, r)
    return y


def lage(*teile, dauer=None):
    """Übereinander: (Klang, Beginn, Stärke)."""
    n = max(int(t[1] * HZ) + len(t[0]) for t in teile)
    p = np.zeros(int(dauer * HZ) if dauer else n)
    for x, ab, laut in teile:
        dazu(p, x, ab, laut)
    return p


def klang(name, ziel, varianten=1, druck=1.0):
    def rahmen(f):
        TOENE[name] = (f, ziel, varianten, druck)
        return f
    return rahmen


# Schüsse: nahe Aufnahme für den Schlag, dazu dieselbe Waffe aus mittlerer Entfernung für Körper und Raum --------

def gewehr(nah, mitte, dauer, v, ton=1.0, versatz=0.0, daempfung=12):
    """versatz: so viel der mittleren Aufnahme überspringen (dort kommt der Überschallknall vor dem Mündungsknall).
    daempfung: dB je 0,1 s. Nimmt das Echo des Schießstands zurück, das sonst wie ein zweiter Schuss klingt."""
    s = ton * [1.0, 0.985, 1.015, 0.97][v % 4]
    fern = nimm(SCHUSS + mitte, dauer, v, s)[int(versatz * HZ):]
    wucht = filt(nimm(SCHUSS + mitte, dauer, v, s * 0.5)[int(versatz * 2 * HZ):], "tief", 170)  # eine Oktave tiefer, nur der Bass
    wucht *= 0.6 / np.max(np.abs(wucht))
    p = lage((nimm(SCHUSS + nah, dauer, v, s), 0, 1), (fern, 0.002, 0.8), (wucht, 0, 1), dauer=dauer)
    t = np.maximum(0, zeit(len(p)) - 0.05)
    return p * 10 ** (-daempfung * 10 * np.minimum(t, 0.12) / 20)


for name_, ziel_, anzahl_, druck_, werte_ in [
    ("wolf", -16, 4, 1.6, ("AK-47/C_28P.wav", "AK-47/C_31P.wav", 0.7, 1.0, 0.017, 4)),
    ("luchs", -16, 4, 1.6, ("AR-15/D_32P.wav", "AR-15/D_24P.wav", 0.6, 1.03, 0.033, 4)),
    ("wiesel", -17.5, 5, 1.5, ("PPSh/P_30P.wav", "Carl Gustav M45/G_20P.wav", 0.45, 1.05, 0, 0)),
    ("falke", -15.5, 3, 1.8, ("SKS/U_14P.wav", "SKS/U_19P.wav", 1.0, 1.0, 0, 6)),
    ("gams", -14, 2, 2.2, ("Tikka/W_29P.wav", "Tikka/W_24P.wav", 1.7, 0.95, 0, 3)),
    ("hirsch", -14.5, 3, 2.0, ("Mosin Nagant/M_21P.wav", "Mosin Nagant/M_26P.wav", 1.4, 1.0, 0, 5)),
    ("dachs", -14.5, 2, 2.0, ("Model 12/K_22P.wav", "Model 12/K_17P.wav", 1.0, 1.0, 0, 6)),
    ("baer", -13.5, 2, 2.4, ("CD/H_21P.wav", "CD/H_16P.wav", 1.2, 0.84, 0, 5)),
    ("adler", -15, 2, 1.8, ("1911/A_42P.wav", "1911/A_34P.wav", 0.8, 0.9, 0, 9)),
]:
    def _(z, v, w=werte_):
        return gewehr(*w[:3], v, *w[3:])
    klang("schuss_" + name_, ziel_, anzahl_, druck_)(_)


@klang("schuss_keiler", -15, 2, 1.8)
def _(z, v):  # Kanonenschlag, dahinter das Fauchen der Rakete
    luft = nimm(MIX + "air_01.ogg", 1.3, 0, 0.6 + 0.04 * v, luecke=2)
    luft *= 10 ** (-1.1 * zeit(len(luft)))
    return lage((nimm(FREI + "25-CC0-bang-sfx/cannon_02.ogg", 0.9, 0, 0.8 + 0.05 * v), 0, 1), (luft, 0.04, 0.22))


@klang("schuss_uhu", -21, 3)
def _(z, v):  # Eine tiefe Harfensaite schnalzt, der Bogen aus Holz schlägt an
    saite = nimm(VSCO + "Strings/Harp/KSHarp_C3_mf.wav", 0.25, 0, 0.8 + 0.02 * v)
    saite *= 10 ** (-10 * zeit(len(saite)))
    return lage((saite, 0, 0.7), (nimm(KENNEY + f"impactWood_medium_00{v}.ogg"), 0, 0.9),
        (nimm(WISCH + f"Swish {[1, 2, 6][v]}.wav", 0.14), 0.015, 0.6))


# Nachladen: für jede Waffe die Handgriffe einer echten. [Anteil der Ladezeit, Datei, Nummer, Dauer, Tempo] -----------

LADEN = {
    "wolf": [(0.06, "AK-47/C_11.wav", 0, 0.3, 1), (0.42, "AK-47/C_10.wav", 0, 0.35, 1), (0.7, "AK-47/C_14.wav", 0, 0.32, 1), (0.84, "AK-47/C_14.wav", 1, 0.32, 1)],
    "luchs": [(0.06, "AR-15/D_5.wav", 0, 0.45, 1), (0.4, "AR-15/D_4.wav", 0, 0.45, 1), (0.78, "AR-15/D_15.wav", 0, 0.35, 1)],
    "wiesel": [(0.06, "Carl Gustav M45_Swedish K/G_9.wav", 0, 0.3, 1), (0.42, "Carl Gustav M45_Swedish K/G_8.wav", 1, 0.3, 1), (0.76, "Carl Gustav M45_Swedish K/G_10.wav", 0, 0.35, 1)],
    "falke": [(0.06, "Mossberg/N_11.wav", 0, 0.35, 1), (0.42, "Mossberg/N_10.wav", 1, 0.4, 1), (0.78, "AR-15/D_14.wav", 0, 0.35, 1)],
    "adler": [(0.06, "1911/A_5.wav", 0, 0.35, 1), (0.45, "1911/A_4.wav", 0, 0.3, 1), (0.8, "1911/A_17.wav", 0, 0.3, 1)],
    "gams": [(0.05, "Tikka/W_5.wav", 0, 0.3, 1), (0.32, "Tikka/W_4.wav", 0, 0.4, 1), (0.6, "Tikka/W_16.wav", 0, 0.9, 1)],
    "hirsch": [(0.04, "Mosin Nagant/M_1.wav", 0, 0.5, 1), (0.28, "Mosin Nagant/M_1.wav", 1, 0.5, 1), (0.52, "Mosin Nagant/M_1.wav", 2, 0.55, 1), (0.84, "Mosin Nagant/M_7.wav", 0, 0.3, 1)],
    "dachs": [(0.03, "Model 12/K_3.wav", 0, 0.5, 1), (0.27, "Model 12/K_3.wav", 2, 0.45, 1), (0.5, "Model 12/K_3.wav", 3, 0.55, 1), (0.82, "Model 12/K_5.wav", 0, 0.3, 1)],
    "baer": [(0.04, "Charles Daly/H_4.wav", 0, 0.25, 0.85), (0.25, "Charles Daly/H_7.wav", 0, 0.5, 1), (0.52, "Model 12/K_13.wav", 0, 0.4, 1), (0.84, "Charles Daly/H_5.wav", 0, 0.25, 0.85)],
    "keiler": [(0.1, "Nova/O_3.wav", 0, 0.9, 0.6), (0.78, "Charles Daly/H_5.wav", 0, 0.35, 0.65)],
}
for waffe_, teile_ in LADEN.items():
    for i_, (_a, d_, nr_, l_, t_) in enumerate(teile_):
        def _(z, v, d=d_, nr=nr_, l=l_, t=t_):
            return nimm(GRIFF + d, l, nr, t, 0.008)
        klang(f"lade_{waffe_}{i_}", -25)(_)


@klang("lade_uhu0", -26)
def _(z, v):  # hölzerne Ratsche als Winde
    return nimm(VSCO + "Percussion/Ratchet1-Crank_v1_rr1_Sum.wav", 0.95)


@klang("lade_uhu1", -26)
def _(z, v):
    return lage((nimm(KENNEY + "impactWood_light_003.ogg"), 0.05, 1), (nimm(RPG + "metalLatch.ogg", 0.15), 0, 0.25))


@klang("leer", -26, 2)
def _(z, v):
    return nimm(GRIFF + ["1911/A_19.wav", "AK-47/C_7.wav"][v], 0.12)


@klang("kammer", -25, 2)
def _(z, v):  # im Spiel zugleich mit dem Schuss gestartet, deshalb die Pause davor
    return lage((nimm(GRIFF + ["Tikka/W_16.wav", "Tikka/W_15.wav"][v], 0.78, 0, 1.15), 0.24, 1))


@klang("pumpe", -24, 2)
def _(z, v):
    return lage((nimm(GRIFF + ["Charles Daly/H_6.wav", "Nova/O_6.wav"][v], 0.42), 0.2, 1))


# Nahkampf, Granaten, Haken --------------------------------------------------------------------------

@klang("hieb", -27, 3)
def _(z, v):
    return nimm(WISCH + f"Swish {[1, 2, 6][v]}.wav", 0.25, 0, 0.8)


@klang("klonk", -19, 2)
def _(z, v):
    return lage((nimm(KENNEY + f"impactPlate_heavy_00{v}.ogg"), 0, 0.8), (nimm(KENNEY + f"impactBell_heavy_00{v}.ogg", 0.7, 0, 1.25), 0, 1))


@klang("stift", -26)
def _(z, v):
    return lage((nimm(RPG + "metalLatch.ogg", 0.2), 0, 1), (nimm(MIX + "metal_hit_02.ogg", 0.15), 0.07, 0.5))


@klang("abprall", -26, 3)
def _(z, v):
    return lage((nimm(KENNEY + f"impactPlate_light_00{v}.ogg", 0.25), 0, 1), (nimm(FALL + "rock_hit_01.ogg"), 0, 0.6))


@klang("knall", -11.5, 2, 2.6)
def _(z, v):
    return lage((nimm(FREI + f"25-CC0-bang-sfx/bang_0{[9, 6][v]}.ogg", 0.9, 0, 0.72), 0, 1), (nimm(FREI + "25-CC0-bang-sfx/cannon_02.ogg", 0.9, 0, 0.55), 0.004, 0.9),
        (nimm(SCHUSS + "CD/H_16P.wav", 1.6, v, 0.6), 0, 0.7), (nimm(FALL + f"rock_falling_0{[1, 3][v]}.ogg", 1.2, 0, 0.8), 0.35, 0.14))


@klang("zischen", -25)
def _(z, v):
    return nimm(MIX + "air_01.ogg", 2.4, 0, 0.95, luecke=2)


@klang("haken", -23, 2)
def _(z, v):
    return lage((nimm(WISCH + f"Swish {v + 1}.wav", 0.25, 0, 0.7), 0, 0.8), (nimm(FREI + f"80-CC0-RPG-SFX/chain_0{[3, 1][v]}.ogg", 0.6, 0, 0.6), 0.03, 0.7))


@klang("haken_fest", -21, 2)
def _(z, v):
    return lage((nimm(FREI + f"100-CC0-wood-metal-SFX/metal_hit_0{[3, 1][v]}.ogg"), 0, 1), (nimm(FALL + "rock_hit_01.ogg", None, 0, 0.7), 0, 0.7),
        (nimm(FREI + "80-CC0-RPG-SFX/chain_02.ogg", 0.5, 0, 0.6), 0.06, 0.45))


@klang("steckt", -23, 2)
def _(z, v):
    return lage((nimm(KENNEY + f"impactPlank_medium_00{v}.ogg"), 0, 1), (nimm(RPG + "chop.ogg", 0.2), 0, 0.7))


@klang("fleisch", -24, 2)
def _(z, v):
    return lage((nimm(KENNEY + f"impactPunch_medium_00{v}.ogg"), 0, 1), (nimm(RPG + "knifeSlice.ogg", 0.12), 0, 0.12))


@klang("aufheben", -28)
def _(z, v):
    return nimm(FREI + "80-CC0-RPG-SFX/blade_01.ogg", 0.25)


# Bewegung ----------------------------------------------------------------------------------------

LR = ["L1", "R1", "L2", "R2", "L3", "R3"]


@klang("schritt_stein", -30, 6)
def _(z, v):
    return nimm(FANTOZZI + f"Stone{LR[v]}.ogg", 0.3)


@klang("schritt_sand", -31, 6)
def _(z, v):
    return nimm(FANTOZZI + f"Sand{LR[v]}.ogg", 0.32)


@klang("schritt_holz", -29, 5)
def _(z, v):
    return lage((nimm(KENNEY + f"footstep_wood_00{v}.ogg"), 0, 0.8), (nimm(KENNEY + f"impactWood_light_00{v}.ogg", None, 0, 0.75), 0, 0.5),
        (nimm(MIX + f"footstep_wood_0{[3, 1, 3, 4, 1][v]}.ogg", 0.2), 0, 0.6))


@klang("schritt_erde", -31, 5)
def _(z, v):
    return lage((nimm(KENNEY + f"footstep_grass_00{v}.ogg"), 0, 0.7), (nimm(RPG + f"footstep0{[0, 1, 2, 6, 9][v]}.ogg", 0.2), 0, 0.5))


@klang("schritt_wasser", -28, 5)
def _(z, v):
    return nimm([MIX + "footstep_wet_01.ogg", MIX + "footstep_wet_02.ogg", MIX + "footstep_wet_03.ogg", FREI + "40-cc0-water-splash-slime-sfx/splash_10.ogg",
        FREI + "40-cc0-water-splash-slime-sfx/splash_09.ogg"][v], 0.33)


@klang("landung", -26, 3)
def _(z, v):
    return lage((nimm(KENNEY + f"impactPunch_heavy_00{v}.ogg", 0.25), 0, 0.8), (nimm(KENNEY + f"footstep_carpet_00{[0, 1, 3][v]}.ogg"), 0, 0.8),
        (nimm(RPG + "handleSmallLeather.ogg", 0.2), 0.01, 0.35))


@klang("rutschen", -27, 2)
def _(z, v):
    p = lage(*[(nimm(FANTOZZI + f"Sand{LR[(k + v) % 6]}.ogg", 0.32, 0, 0.8), k * 0.085, 1 - k * 0.13) for k in range(6)])
    return dazu(p, nimm(FALL + f"rock_falling_0{[9, 3][v]}.ogg", 0.5), 0.02, 0.2)


@klang("platsch", -22, 2)
def _(z, v):
    return nimm(FREI + f"40-cc0-water-splash-slime-sfx/splash_0{[1, 5][v]}.ogg", 1.1, luecke=1)


# Treffer -------------------------------------------------------------------------------------------

@klang("treffer", -23)
def _(z, v):  # Stein auf Stein
    return nimm(FALL + "rock_hit_01.ogg", 0.09)


@klang("kopf", -21)
def _(z, v):  # dazu ein Amboss
    return lage((nimm(FALL + "rock_hit_01.ogg", 0.09), 0, 0.7), (nimm(VSCO + "Percussion/Anvil_Hit1_v2_Sum.wav", 0.55), 0, 0.8))


@klang("kill", -17, 1, 1.4)
def _(z, v):  # Kesselpauke und Amboss
    return lage((nimm(VSCO + "Percussion/Timpani/Timpani2_Hit_v4_rr1_Sum.wav", 1.2), 0, 1), (nimm(VSCO + "Percussion/Anvil_Hit1_v3_Sum.wav", 1.0, 0, 0.75), 0.02, 0.5),
        (nimm(FREI + "100-CC0-SFX/gong_02.ogg", 0.7), 0.1, 0.3))


@klang("schmerz", -21, 3)
def _(z, v):
    return lage((nimm(KENNEY + f"impactPunch_heavy_00{v}.ogg", 0.3), 0, 1), (nimm(KENNEY + f"impactPlate_light_00{v + 1}.ogg", 0.2), 0, 0.35))


@klang("bruch", -18, 2, 1.3)
def _(z, v):
    return lage((nimm(FALL + f"rock_breaking_0{v + 1}.ogg", 0.8, 0, 0.8), 0, 1), (nimm(KENNEY + f"impactMining_00{v}.ogg", 0.4), 0, 0.7),
        (nimm(FALL + "rock_falling_01.ogg", 0.7), 0.18, 0.7), (nimm(MIX + "stones_02.ogg", 0.5), 0.45, 0.4), (nimm(FALL + "rock_falling_09.ogg", 0.5), 0.7, 0.3))


@klang("stein", -26, 4)
def _(z, v):
    return lage((nimm(FALL + "rock_hit_01.ogg", None, 0, [1, 0.9, 1.1, 0.8][v]), 0, 1), (nimm(FALL + f"rock_falling_0{[4, 6, 8, 5][v]}.ogg", 0.28), 0.008, 0.45))


@klang("holz", -26, 3)
def _(z, v):
    return lage((nimm(FALL + f"wood_breaking_0{[1, 2, 4][v]}.ogg", 0.25), 0, 0.7), (nimm(KENNEY + f"impactWood_medium_00{v}.ogg"), 0, 0.9))


@klang("metall", -25, 3)
def _(z, v):
    return nimm(KENNEY + f"impactMetal_light_00{[0, 2, 3][v]}.ogg", 0.3)


@klang("weich", -29, 2)
def _(z, v):
    return lage((nimm(KENNEY + f"impactSoft_medium_00{v}.ogg"), 0, 0.7), (nimm(FANTOZZI + f"Sand{LR[v]}.ogg", 0.15), 0, 0.6))


# Ablauf und Menü: echte Instrumente -------------------------------------------------------------------

HALLE = raum(zufall("halle"), 1.5, 9, 0.09, 5000)


@lru_cache(None)
def grundton(datei):
    x = nimm(datei, 0.9)[int(0.25 * HZ):int(0.6 * HZ)]
    s = np.abs(np.fft.rfft(x * np.hanning(len(x)), 1 << 18))
    f = np.fft.rfftfreq(1 << 18, 1 / HZ)
    wahl = np.exp(np.linspace(np.log(60), np.log(1100), 4000))
    # Frequenz, bei der die ersten Obertöne zusammen am stärksten sind
    guete = sum(np.log(np.interp(wahl * k, f, s) + 1e-3 * s.max()) for k in range(1, 7))
    return wahl[np.argmax(guete)]


def note(dateien, f, dauer):
    """Spielt die Tonhöhe f mit der nächstgelegenen Aufnahme."""
    d = min(dateien, key=lambda x: abs(np.log(grundton(x) / f)))
    return nimm(d, dauer, 0, f / grundton(d), luecke=9)


HARFE = [VSCO + f"Strings/Harp/KSHarp_{n}_mf.wav" for n in ("G3", "B3", "D4", "F4", "A4", "C5")]
HORN = [VSCO + f"Brass/F Horn/sus/MOHorn_sus_{n}_v3_1.wav" for n in ("D2", "F2", "A2", "C3")]
OBOE = [VSCO + f"Woodwinds/Oboe/Sus/Oboe_Sus_{n}_v1_Main.wav" for n in ("D3", "F3", "A#3", "D4", "F4")]
PAUKE = VSCO + "Percussion/Timpani/Timpani4_Hit_v4_rr1_Sum.wav"


def lied(noten, dauer, hall):
    p = leer(dauer)
    for instr, t, f, d, laut in noten:
        x = nimm(PAUKE, d) if instr is None else note(instr, f, d)
        dazu(p, x, t, laut)
    return verhallt(p, HALLE, hall)


@klang("klick", -31)
def _(z, v):
    return nimm(KENNEY + "impactWood_light_000.ogg", 0.06, 0, 1.6)


@klang("tick", -27)
def _(z, v):  # Klanghölzer
    return nimm(VSCO + "Percussion/Claves1_Hit_v2_rr1_Sum.wav", 0.14)


@klang("los", -19)
def _(z, v):
    return lied([(HORN, 0, 293.7, 0.6, 1), (None, 0, 0, 0.8, 0.7)], 1.3, 0.35)


@klang("karte", -23)
def _(z, v):
    p = lied([(HARFE, 0.1, 293.7, 1.1, 0.7), (HARFE, 0.21, 233.1, 1.1, 0.7), (HARFE, 0.32, 220.0, 1.2, 0.8)], 1.7, 0.3)
    return dazu(p, nimm(KENNEY + "impactMining_001.ogg", 0.3), 0, 0.8)


@klang("upgrade", -22)
def _(z, v):
    return lied([(HARFE, 0, 293.7, 1.2, 0.7), (HARFE, 0.09, 349.2, 1.2, 0.7), (HARFE, 0.18, 440.0, 1.3, 0.75), (HARFE, 0.27, 587.3, 1.4, 0.8)], 1.9, 0.35)


@klang("sieg", -17)
def _(z, v):
    n = [(HORN, 0, 293.7, 0.24, 0.9), (HORN, 0.2, 293.7, 0.24, 0.9), (HORN, 0.4, 440.0, 0.36, 0.9), (HORN, 0.4, 293.7, 0.36, 0.6), (HORN, 0.74, 392.0, 0.24, 0.8),
        (HORN, 0.94, 587.3, 1.5, 0.9), (HORN, 0.94, 440.0, 1.5, 0.7), (HORN, 0.94, 146.8, 1.5, 0.7)]
    return lied(n + [(None, t, 0, 0.9, l) for t, l in ((0, 0.6), (0.4, 0.6), (0.94, 1))], 3.4, 0.4)


@klang("niederlage", -19)
def _(z, v):
    n = [(OBOE, 0.05, 440.0, 0.45, 0.8), (OBOE, 0.42, 392.0, 0.45, 0.8), (OBOE, 0.79, 349.2, 0.45, 0.8), (OBOE, 1.16, 293.7, 1.4, 0.9), (HARFE, 1.16, 146.8, 1.6, 0.6)]
    return lied(n + [(None, 0, 0, 0.9, 0.5), (None, 1.16, 0, 1.2, 0.5)], 3.2, 0.4)


def baue(was):
    name, v = was
    f, laut, _, druck = TOENE[name]
    p = fertig(f(zufall(f"{name}{v}"), v), laut, druck)
    wavfile.write(WURZEL / "klang" / f"{name}_{v}.wav", HZ, (p * 32767).astype(np.int16))


def main():
    nur = sys.argv[2:]
    (WURZEL / "klang").mkdir(exist_ok=True)
    if not nur:
        for alt in (WURZEL / "klang").glob("*.wav"):
            alt.unlink()
    with Pool() as pool:
        pool.map(baue, [(n, v) for n, t in TOENE.items() if not nur or n in nur for v in range(t[2])], 2)
    laden = {w: [[t[0], f"lade_{w}{i}"] for i, t in enumerate(l)] for w, l in LADEN.items()}
    laden["uhu"] = [[0.08, "lade_uhu0"], [0.72, "lade_uhu1"]]
    daten = {"varianten": {n: t[2] for n, t in TOENE.items()}, "laden": laden}
    (WURZEL / "daten" / "klang.json").write_text(json.dumps(daten, ensure_ascii=False, indent=1) + "\n")


if __name__ == "__main__":
    main()
