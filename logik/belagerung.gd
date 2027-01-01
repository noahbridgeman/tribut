class_name Belagerung
## Zahlen für den Modus Belagerung: Einer oder zwei halten zusammen gegen Wellen von Bots stand.
## Man beginnt fast ganz unten und steigt nach jeder Welle eine Stufe auf. Die Bots werden dabei mehr und nur langsam besser.
## Gastgeber und Gast rechnen aus der Nummer der Welle dasselbe aus.

## So viele Spieler hat das Duell: 0 und 2 verteidigen, die ungeraden sind die Bots, der Rest bleibt leer.
const PLAETZE := 10
const WELLEN := 12
const START: Array[int] = [3, 4, 5]  # Tempo, Leben, Waffe: Springen und Sprinten gehen, in der Hand nur ein Messer oder die Pfanne
const ERSTE := 1.2  # nach dem Los bis zum ersten Gegner
const ABSTAND := [2.6, 1.1]  # zwischen zwei neuen, in der ersten und in der letzten Welle
const LIEGT := 1.5  # so lange bleibt der Platz eines Gefallenen leer
const SPUER := 2.5  # so oft ahnen die Bots, wo jemand steckt, sonst suchen sie ewig
const WEIT := 12.0  # näher kommt niemand dazu
const VERRAET := 4.0  # sind nur noch wenige übrig, sieht man sie nach dieser Zeit durch Wände
## In der ersten Welle treffen sie fast nichts und merken spät, dass jemand da ist
const ELEND := {"reagiert": 1.7, "dreht": 1.9, "fehler": 0.2, "ruhig": 1.8, "kopf": 0.0, "salve": [0.12, 0.25], "pause": [1.2, 2.2], "seite": 0.0, "granate": 0.0, "klug": 0.0}
## Je Welle die Waffen, reihum auf die Plätze verteilt
const WAFFEN := [["marder"], ["marder", "adler"], ["adler", "marder"], ["adler", "adler", "marder"], ["adler", "wiesel", "marder"], ["wiesel", "adler"],
	["wiesel", "dachs", "adler"], ["wiesel", "dachs", "wolf"], ["wolf", "wiesel", "igel"], ["wolf", "dachs", "luchs"], ["luchs", "wolf", "wiesel", "igel"], ["wolf", "luchs", "dachs", "wiesel"]]
const TEMPO := [5, 5, 4, 4, 4, 3, 3, 3, 2, 2, 2, 2]


## 0 in der ersten Welle, 1 in der letzten
static func _teil(welle: int) -> float:
	return clampf((welle - 1.0) / (WELLEN - 1.0), 0.0, 1.0)


## So viele Bots kommen in dieser Welle insgesamt
static func anzahl(welle: int, zu_zweit: bool) -> int:
	return roundi((1.7 + 1.1 * welle) * (1.5 if zu_zweit else 1.0))


## So viele stehen höchstens zugleich auf der Karte
static func zugleich(welle: int, zu_zweit: bool) -> int:
	return clampi(1 + (welle + 1) / 4 + int(zu_zweit), 1, PLAETZE / 2)


static func abstand(welle: int) -> float:
	return lerpf(ABSTAND[0], ABSTAND[1], _teil(welle))


static func leben(welle: int) -> int:
	return roundi(lerpf(30.0, 80.0, _teil(welle)))


## Mit so viel von ihrem Schaden treffen die Bots
static func wucht(welle: int) -> float:
	return lerpf(0.17, 0.36, _teil(welle))


static func waffe(welle: int, nr: int) -> String:
	var l: Array = WAFFEN[clampi(welle, 1, WELLEN) - 1]
	return l[nr / 2 % l.size()]


static func stufen(welle: int) -> Array[int]:
	return [TEMPO[clampi(welle, 1, WELLEN) - 1], 0, 0]


## Zwischen ELEND und einem leichten Bot, besser werden sie nie
static func staerke(welle: int) -> Dictionary:
	var t := _teil(welle)
	var aus := {}
	for k: String in ELEND:
		var a: Variant = ELEND[k]
		var b: Variant = Bot.STAERKEN["leicht"][k]
		aus[k] = [lerpf(a[0], b[0], t), lerpf(a[1], b[1], t)] if a is Array else lerpf(a, b, t)
	return aus
