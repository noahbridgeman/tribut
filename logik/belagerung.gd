class_name Belagerung
## Zahlen für den Modus Belagerung: Einer oder zwei halten zusammen gegen Wellen von Bots stand, so lange es geht.
## Jede Welle bringt einen Bot mehr. Alle sind gewöhnliche leichte Bots mit vollem Schaden. Man selbst wählt eine Waffe, beginnt mit wenig Tempo und Leben und steigt nach jeder Welle bei einem davon eine Stufe auf.
## Jede fünfte Welle führt ein Boss an, er kommt als Erster und ersetzt einen der Bots.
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
const BOSS_ALLE := 5
const BOSS_GROSS := 1.15  # so viel größer ist er, zu sehen wie zu treffen. Durch Türen passt er wie jeder andere
const BOSS_VORSPRUNG := 8.0  # so lange hat man ihn für sich, bis der Nächste dazukommt
const BOSS_MEHR := 0.25  # so viel Leben kommt bei jedem weiteren dazu
const BOSS_ZU_ZWEIT := 1.6
const BOSS_STAERKE := ["leicht", "leicht", "mittel", "mittel", "schwer"]  # vom ersten an, danach bleibt es dabei
## Sie kommen der Reihe nach und dann von vorn. Bosse heilen nicht. anders: was an ihrer Waffe anders ist, form: wie sie aussieht, stein: woraus sie gehauen sind
const BOSSE := [
	{"id": "minotaurus", "name": "Minotaurus", "gestalt": "minotaur", "leben": 300, "waffe": "marder", "anders": {"schaden": 35.0, "rpm": 55.0, "lauf": 0.95}, "form": "axt", "stein": Color("9a6a62")},  # rennt auf einen zu
	{"id": "murmillo", "name": "Murmillo", "gestalt": "hoplit", "leben": 200, "waffe": "igel", "anders": {"schaden": 40.0}, "form": "igel", "stein": Color("7b9a8a")},  # hinter dem Schild: von der Seite, auf die Füße oder mit Granaten
	{"id": "medusa", "name": "Medusa", "gestalt": "medusa", "leben": 190, "waffe": "falke", "anders": {"schaden": 26.0}, "form": "falke", "stein": Color("8f95a8")},  # schießt genau und aus der Ferne
]
const VERRAET := 4.0  # sind nur noch wenige übrig, sieht man sie nach dieser Zeit durch Wände


## So viele Bots kommen in dieser Welle insgesamt: einer mehr als in der davor, zu zweit beginnt es mit zweien
static func anzahl(welle: int, zu_zweit: bool) -> int:
	return mini(welle + int(zu_zweit), MEISTE)


static func waffe(welle: int, nr: int) -> String:
	return WAFFEN[(welle + nr / 2) % WAFFEN.size()]


## Wer diese Welle anführt, leer = niemand
static func boss(welle: int) -> Dictionary:
	return BOSSE[(welle / BOSS_ALLE - 1) % BOSSE.size()] if welle > 0 and welle % BOSS_ALLE == 0 else {}


static func boss_leben(welle: int, zu_zweit: bool) -> int:
	return roundi(float(boss(welle)["leben"]) * (1.0 + BOSS_MEHR * (welle / BOSS_ALLE - 1)) * (BOSS_ZU_ZWEIT if zu_zweit else 1.0))


static func boss_staerke(welle: int) -> String:
	return BOSS_STAERKE[clampi(welle / BOSS_ALLE - 1, 0, BOSS_STAERKE.size() - 1)]


static func boss_waffe(b: Dictionary) -> Dictionary:
	return Werte.waffe(b["waffe"]).merged(b["anders"], true)
