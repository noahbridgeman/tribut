class_name Belagerung
## Zahlen für den Modus Belagerung: Einer oder zwei halten zusammen gegen Wellen von Bots stand, so lange es geht.
## Jede Welle bringt einen Bot mehr. Alle sind gewöhnliche leichte Bots mit vollem Schaden. Man selbst beginnt fast ganz unten und steigt nach jeder Welle eine Stufe auf.
## Gastgeber und Gast rechnen aus der Nummer der Welle dasselbe aus.

## So viele Spieler hat das Duell: 0 und 2 verteidigen, die ungeraden sind die Bots, der Rest bleibt leer.
const PLAETZE := 10
const ZUGLEICH := PLAETZE / 2  # mehr stehen nie auf einmal da, die übrigen rücken nach
const MEISTE := 99  # so viele passen in eine Nachricht
const START: Array[int] = [3, 1, 5]  # Tempo, Leben, Waffe: Springen und Sprinten gehen, in der Hand nur ein Messer oder die Pfanne
const STAERKE := "leicht"
const ERSTE := 1.2  # nach dem Los bis zum ersten Gegner
const ABSTAND := 0.8  # zwischen zwei neuen
const LIEGT := 1.5  # so lange bleibt der Platz eines Gefallenen leer
const SPUER := 2.5  # so oft ahnen die Bots, wo jemand steckt, sonst suchen sie ewig
const WEIT := 12.0  # näher kommt niemand dazu
const VERRAET := 4.0  # sind nur noch wenige übrig, sieht man sie nach dieser Zeit durch Wände


## So viele Bots kommen in dieser Welle insgesamt: einer mehr als in der davor, zu zweit beginnt es mit zweien
static func anzahl(welle: int, zu_zweit: bool) -> int:
	return mini(welle + int(zu_zweit), MEISTE)


## In der ersten Welle haben auch sie nur eine Pfanne: Mit dem Messer wäre oft alles vorbei, bevor man die erste Schusswaffe hat.
## Danach kommt je Welle eine bessere Stufe dazu, ab der sechsten sind alle dabei.
static func waffe(welle: int, nr: int) -> String:
	if welle <= 1:
		return "karpfen"
	var l: Array = Werte.WAFFEN_STUFEN[maxi((welle + nr / 2) % 5, 6 - welle)]
	return l[(welle + nr / 2) % l.size()]
