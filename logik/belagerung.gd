class_name Belagerung
## Zahlen für den Modus Belagerung: Einer oder zwei halten zusammen gegen Wellen von Bots stand, so lange es geht.
## Jede Welle bringt einen Bot mehr. Alle sind gewöhnliche leichte Bots mit vollem Schaden. Man selbst wählt eine Waffe, beginnt mit wenig Tempo und Leben und steigt nach jeder Welle bei einem davon eine Stufe auf.
## Gastgeber und Gast rechnen aus der Nummer der Welle dasselbe aus.

## So viele Spieler hat das Duell: 0 und 2 verteidigen, die ungeraden sind die Bots, der Rest bleibt leer.
const PLAETZE := 10
const ZUGLEICH := PLAETZE / 2  # mehr stehen nie auf einmal da, die übrigen rücken nach
const MEISTE := 99  # so viele passen in eine Nachricht
const START: Array[int] = [3, 3, 0]  # Tempo, Leben, Waffe: Springen und Sprinten gehen. Die Waffe wählt man vor der ersten Welle frei, sie bleibt
const WAFFEN := ["dachs", "adler", "wiesel", "uhu", "wolf"]  # die der Bots, in jeder Welle gemischt. Der allererste hat eine Pistole
const STAERKE := "leicht"
const ERSTE := 1.2  # nach dem Los bis zum ersten Gegner
const ABSTAND := 2.5  # zwischen zwei neuen
const LIEGT := 1.5  # so lange bleibt der Platz eines Gefallenen leer
const SPUER := 2.5  # so oft ahnen die Bots, wo jemand steckt, sonst suchen sie ewig
const NIE := 12.0  # so nah kommt niemand dazu, auch wenn er dafür zu sehen ist
const WEIT := 18.0  # näher soll niemand dazukommen
const RUECKEN := 8.0  # so viel weiter weg, wenn es genau hinter dem Rücken ist
const FERN := 30.0  # weiter weg dauert es zu lange, bis er da ist
const VERRAET := 4.0  # sind nur noch wenige übrig, sieht man sie nach dieser Zeit durch Wände


## So viele Bots kommen in dieser Welle insgesamt: einer mehr als in der davor, zu zweit beginnt es mit zweien
static func anzahl(welle: int, zu_zweit: bool) -> int:
	return mini(welle + int(zu_zweit), MEISTE)


static func waffe(welle: int, nr: int) -> String:
	return WAFFEN[(welle + nr / 2) % WAFFEN.size()]
