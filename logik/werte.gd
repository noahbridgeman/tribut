class_name Werte
## Alle Zahlen der Balance an einer Stelle. Werte aus der Anforderungsanalyse.

const GEHEN := 5.4
const SPRINT := 1.185  # 6,4 m/s
## Taktischer Sprint nach Modern Warfare (2019), ausgelöst mit einem Doppeltipp. Tempo und TAKTIK_HEBEN sind dort gemessen,
## dort soll er 4 Sekunden halten. Noah will 2, unsere Karten sind kleiner. Zum Nachladen fand sich keine Zahl. Im Dauerlauf ist man damit im Schnitt nicht schneller als mit dem früheren Sprint (7,0 m/s).
const TAKTIK := 1.39  # 7,5 m/s
const TAKTIK_DAUER := 2.0
const TAKTIK_LADEN := 6.0  # von leer bis voll
const TAKTIK_AB := 1.0  # so viele Sekunden müssen für den nächsten übrig sein
const TAKTIK_HEBEN := 0.12  # so viel später ist die Waffe bereit als aus dem Sprint
const TAKTIK_RUF := 0.3  # so lange gilt der Doppeltipp, falls man gerade noch nicht rennt
const DUCKEN := 0.54
const ZIELEN := 0.7
const RUECKWAERTS := 0.88
const SPRUNG := 5.7
const SPRUNG_FOLGE := 1.15  # wer so bald nach einem Sprung wieder abspringt, wird langsamer: Dauerhüpfen bringt kein Tempo
const SPRUNG_REST := 0.85  # so viel bleibt ihm dann
const SCHWERKRAFT := 15.5
const RADIUS := 0.34
const STUFE := 0.46
const AUGE := 1.64
const HOEHE := 1.82
const DUCK_TIEFE := 0.68

## Hochziehen an Kanten: in der Luft davor vorwärts drücken und Springen halten. Höhen ab dem letzten Stand, etwas über den Kopf hinaus.
const KANTE_HOCH := 2.0
const KANTE_TIEF := 1.55  # darunter kommt man mit einem Sprung hinauf
const KANTE_HALTEN := 0.12  # wer Springen nur antippt, springt bloß
const KANTE_ZUG := 3.8
const KANTE_VOR := 3.4  # oben über die Kante
const KANTE_WEIT := 0.5
## Fenster: davor vorwärts drücken und springen, dann geht es geduckt in einem Zug hindurch
const FENSTER_AB := 0.9  # so nah muss die Brüstung sein
const FENSTER_TIEF := 1.7  # weiter ist der Weg über die Brüstung nie
const FENSTER_HUB := 5.5
const FENSTER_TEMPO := [4.6, 7.5]  # wer schneller ankommt, kommt auch schneller hindurch

const RUTSCH_DAUER := 0.62
const RUTSCH_PAUSE := 1.1
const RUTSCH_TEMPO := 1.3  # 7,0 m/s. Auch ein Sprung macht nie schneller, auch nicht aus dem taktischen Sprint

const LEBEN := 100.0
const REGEN_WARTEN := 4.0
const REGEN := 0.4  # Anteil des vollen Lebens je Sekunde
const KOPF := 1.6

const COUNTDOWN := 2.6
const PAUSE := 3.3
const SIEGKILLS := 7

## Drei Reihen je Spieler, Stufe 0 ist die beste, 5 die schlechteste.
enum { TEMPO, LEBENSPUNKTE, WAFFE }
const TIEFSTE := 5
const REIHEN := ["Tempo", "Leben", "Waffe"]
const TEMPO_STUFEN := [1.0, 0.93, 0.86, 0.78, 0.7, 0.6]
const LEBEN_STUFEN := [100.0, 88.0, 75.0, 62.0, 49.0, 36.0]
## Je Stufe die Standardwaffe und ihre Alternativen. Bei gemischten Waffen wird je Duell gelost.
const WAFFEN_STUFEN := [["wolf", "luchs"], ["wiesel", "falke"], ["gams", "hirsch", "keiler"], ["dachs", "baer"], ["adler", "uhu"], ["marder", "karpfen", "igel"]]
## Random würfelt das Tempo nur bis zu dieser Stufe: Sprinten, Springen und Rutschen gehen immer, nur der Haken bleibt Glückssache.
const RANDOM_TEMPO := 2
## Selten gibt es in Random sehr viel Leben: [Chance, kleinster, größter Wert in Schritten von 25]
const RANDOM_LEBEN := [[0.05, 200, 300], [0.1, 150, 200]]
const LEBEN_MAX := 300
## Was beim Schritt auf die nächste Tempo-Stufe wegfällt
const TEMPO_WEG := ["Haken nur 1×", "Kein Haken", "Kein Rutschen", "Kein Springen", "Kein Sprint"]

## Was beim Schritt zurück auf diese Stufe wiederkommt
const TEMPO_DAZU := ["Haken lädt nach", "Haken 1×", "Rutschen", "Springen", "Sprint"]

## Gungame: alle Waffen von der leichtesten zur schwersten. Wer mit jeder getötet hat, gewinnt.
const LEITER := ["wolf", "luchs", "wiesel", "falke", "gams", "hirsch", "keiler", "dachs", "baer", "adler", "uhu", "igel", "karpfen", "marder"]
const WIEDER := 2.0  # so lange ist man im Gungame tot
const WIEDER_KURZ := 1.2  # mindestens so lange, wenn der andere schon länger tot ist
const SCHUTZ := 1.5  # danach so lange unverwundbar, oder bis man selbst angreift
const WIEDER_WEIT := 12.0  # näher an einem Gegner kommt niemand wieder, wenn es anders geht
const WIEDER_ANDERS := 6.0  # und auch nicht so nah an den eigenen letzten Plätzen
const WIEDER_MERKT := 3  # so viele davon zählen

## Flagge: Frei wird sie, wenn beide dort sein können und Zeit für ein erstes Gefecht war. Erobern dauert so lange, dass der andere
## von fast überall noch hinkommt und angreifen kann. Es zählt immer das Tempo des Langsameren, siehe Duell._stelle_flaggenzeit.
const FLAGGE_KAMPF := 4.0
const FLAGGE_LAENGSTENS := 15.0  # sonst steht man sich bei ganz lahmen Beinen die Füße in den Bauch
const FLAGGE_ALLES := 3.0  # so viel länger, wenn eine Runde das ganze Duell entscheidet
const FLAGGE_WEG := 2.0  # so viel schneller holt man die Eroberung des anderen wieder zurück
const FLAGGE_WEIT := 2.5
const FLAGGE_FREI := 3.0  # Gungame: So weit müssen beide weg sein, wo die nächste erscheint
const FLAGGE_STEIN := [0.55, 0.65]  # halbe Breite und Höhe des Steinhaufens
const FLAGGE_HOCH := 4.4  # samt etwas Luft
const FLAGGE_MAST := [0.1, 3.9]

## Markieren: So weit reicht es, so lange steht ein Zeichen und so bald geht das nächste
const ZEICHEN_WEIT := 120.0
const ZEICHEN_DAUER := 5.0
const ZEICHEN_PAUSE := 0.6

const WAHL := 12.0
const WAFFENWAHL := 14.0
const KARTENWAHL := 20.0
const KARTENLOS := 3.6  # das Los pendelt zwischen beiden Karten und zeigt dann das Ergebnis
const KARTENLOS_KURZ := 1.8  # es gibt nichts auszulosen
const ENTHUELLUNG := 1.7

const HAKEN_WEIT := 25.0
const HAKEN_FLUG := 85.0
const HAKEN_ZUG := 17.0
const HAKEN_SEITE := 12.5  # so schnell schwingt man höchstens seitlich um das Ziel
const HAKEN_LENKEN := 6.0  # wie rasch der Schwung dem Lenken folgt
const HAKEN_BLICK := 0.55  # Umsehen lenkt schwächer als die Tasten
const HAKEN_REST := 0.75  # so viel Fahrt bleibt beim Abspringen vom Seil
const HAKEN_LADEN := 6.0
const HAKEN_LEER := 0.8

## Fliegende Geschosse
enum { KUGEL, MESSER, BOLZEN, RAKETE, GRANATE, RAUCH, PFANNE }
const FLUG := {
	MESSER: {"tempo": 31.0, "fall": 9.0, "dick": 0.07, "schaden": 100.0, "hoch": 0.035},
	BOLZEN: {"tempo": 50.0, "fall": 7.0, "dick": 0.035, "schaden": 100.0, "hoch": 0.005},
	RAKETE: {"tempo": 36.0, "fall": 2.2, "dick": 0.15, "schaden": 150.0, "hoch": 0.008},
	GRANATE: {"tempo": 24.0, "fall": 13.0, "dick": 0.07, "schaden": 200.0, "hoch": 0.13},
	RAUCH: {"tempo": 24.0, "fall": 13.0, "dick": 0.07, "schaden": 0.0, "hoch": 0.13},
	PFANNE: {"tempo": 22.0, "fall": 9.0, "dick": 0.12, "schaden": 100.0, "hoch": 0.05},
}
## Die Pfanne als Schild: hält Kugeln von vorn vom Oberkörper ab. Kopf, Beine, Seiten und Rücken bleiben frei.
const SCHILD_AB := 0.7  # so weit muss sie oben sein
const SCHILD_UNTEN := 0.42  # Anteil der Körperhöhe, darunter sind die Beine
const SCHILD_WINKEL := 0.5  # Kosinus: bis 60 Grad schräg von vorn
## Das Gladiatorenschild deckt im Stehen und Gehen alles von vorn außer den Füßen. Im Sprint hängt es links und deckt nur dort den Rumpf.
## Sein Tempo (lauf) bleibt unter RUECKWAERTS: Wer mit einer Schusswaffe zurückweicht, wird nicht eingeholt.
const SCHILD_FUESSE := 0.18  # darunter ist man zu treffen
const SCHILD_LINKS := [0.3, 0.64]  # im Sprint: Anteil der Körperhöhe, Kosinus (bis 50 Grad schräg von links)
const SCHILD_OFFEN := 0.5  # so lange bleibt es nach dem Stoß unten, danach kommt es erst wieder hoch
const PFANNE_ZURUECK := 2.0  # liegt sie unerreichbar, hat man sie nach dieser Zeit wieder
const WURF := 14.5
const GRANATE_ZEIT := 2.1
const GRANATE_TOD := 3.5  # so nah und ohne Deckung ist man sicher tot, auch der Werfer
const GRANATE_WEIT := 8.0  # bis hierhin fällt der Schaden ab
const GRANATE_RAND := [95.0, 15.0]  # Schaden gleich hinter dem tödlichen Bereich und ganz außen
const RAUCH_ZEIT := 1.1  # zündet danach, sobald er liegt
const RAUCH_WEIT := [3.5, 4.5]  # Radius auf kleinen und großen Karten
const RAUCH_ANTEIL := 0.09  # Radius im Verhältnis zur Kantenlänge einer gleich großen quadratischen Karte
const DAMPF_WEIT := 3.1
const RAUCH_DAUER := 9.0
const DAMPF_ALLE := 6.5
const DACH_ZEIT := 3.0
## Schlag mit der linken Faust, geht mit jeder Waffe und auch beim Nachladen
const SCHLAG := 25.0
const SCHLAG_WEIT := 2.1
const SCHLAG_PAUSE := 0.8  # bis zum nächsten Schlag
const SCHLAG_SPERRE := 0.45  # so lange schießt man danach nicht

const KNALL_WEIT := 6.2
const KNALL_SCHADEN := 95.0
const KNALL_SELBST := 24.0  # 60, davon trifft einen selbst nur 40 %

## auto: Halten schießt weiter. salve: Schüsse je Abzug. genau: für gezielte Einzelschüsse, Bots legen damit immer an.
## Streuung als Halbwinkel im Bogenmaß: huefte, visier (angelegt im Stehen). 0,0155 ist auf 20 m eine halbe Körperbreite.
## Angelegt kommt dazu: laufen (bei Gehtempo), sprung (in der Luft), feuer (bei vollem Dauerfeuer). hitze: Anteil davon je Schuss.
## Rückstoß je Schuss: stoss nach oben, seite nach Werte.MUSTER.
## Gams und Hirsch haben weder laufen noch sprung: Angelegt treffen sie auch in Bewegung genau das Fadenkreuz.
## repetiert: wird nach jedem Schuss durchgeladen. vorrat: Bolzen neben dem eingelegten.
const GRUND := {
	"auto": false, "salve": 1, "salven_pause": 0.0, "genau": false, "fernrohr": false, "repetiert": false, "leise": false,
	"flug": KUGEL, "vorrat": 0, "kugeln": 1, "nahkampf": false, "schild": false, "lauf": 1.0, "magazin": 0, "nachladen": 0.0,
	"huefte": 0.0, "visier": 0.0, "laufen": 0.0, "sprung": 0.0, "feuer": 0.0, "hitze": 0.2, "anlegen": 0.2, "zoom": 1.0, "heben": 0.1, "nah": 90.0, "fern": 99.0, "rest": 1.0,
}
## Seitlicher Rückstoß der Reihe nach, bei jeder Salve gleich: So lässt sich das Gegenhalten lernen.
const MUSTER := [0.0, 0.1, -0.2, 0.5, 0.8, 1.0, 0.7, 0.1, -0.5, -0.9, -1.0, -0.6, 0.0, 0.6]
const HITZE_HAELT := 0.09  # so lange nach einem Schuss bleibt die Streuung, dann beruhigt sie sich
const MEISTE_KUGELN := 14  # je Schuss. Mehr nimmt der andere Rechner nicht an, dann bliebe der Schuss dort unsichtbar
const WAFFEN := {
	"wolf": {"name": "Wolf", "auto": true, "schaden": 18.0, "rpm": 720.0, "magazin": 30, "nachladen": 2.0, "huefte": 0.04, "visier": 0.0035, "laufen": 0.016, "sprung": 0.028, "feuer": 0.013, "hitze": 0.125,
		"stoss": 0.013, "seite": 0.0065, "zoom": 0.68, "heben": 0.16, "nah": 24.0, "fern": 44.0, "rest": 0.72},
	"luchs": {"name": "Luchs", "auto": true, "salve": 3, "salven_pause": 0.23, "schaden": 20.0, "rpm": 940.0, "magazin": 30, "nachladen": 2.0, "huefte": 0.036, "visier": 0.002, "laufen": 0.014, "sprung": 0.028, "feuer": 0.008, "hitze": 0.175,
		"stoss": 0.0125, "seite": 0.005, "zoom": 0.66, "heben": 0.16, "nah": 28.0, "fern": 50.0, "rest": 0.75},
	"wiesel": {"name": "Wiesel", "auto": true, "schaden": 16.0, "rpm": 800.0, "magazin": 28, "nachladen": 1.8, "huefte": 0.036, "visier": 0.011, "laufen": 0.007, "sprung": 0.015, "feuer": 0.014, "hitze": 0.145,
		"stoss": 0.0105, "seite": 0.0095, "anlegen": 0.16, "zoom": 0.78, "heben": 0.12, "nah": 13.0, "fern": 32.0, "rest": 0.6},
	"falke": {"name": "Falke", "genau": true, "schaden": 36.0, "rpm": 215.0, "magazin": 12, "nachladen": 2.1, "huefte": 0.055, "visier": 0.0008, "laufen": 0.018, "sprung": 0.035, "feuer": 0.014, "hitze": 0.32,
		"stoss": 0.034, "seite": 0.008, "anlegen": 0.24, "zoom": 0.46, "heben": 0.19, "nah": 50.0, "fern": 90.0, "rest": 0.85},
	"gams": {"name": "Gams", "genau": true, "fernrohr": true, "repetiert": true, "schaden": 88.0, "rpm": 52.0, "magazin": 5, "nachladen": 2.5, "huefte": 0.09, "visier": 0.0003,
		"stoss": 0.085, "seite": 0.012, "anlegen": 0.21, "zoom": 0.3, "heben": 0.23},
	"hirsch": {"name": "Hirsch", "genau": true, "repetiert": true, "schaden": 88.0, "rpm": 60.0, "magazin": 5, "nachladen": 2.2, "huefte": 0.065, "visier": 0.0003,
		"stoss": 0.075, "seite": 0.012, "anlegen": 0.19, "zoom": 0.6, "heben": 0.2},
	"keiler": {"name": "Keiler", "flug": RAKETE, "schaden": 150.0, "rpm": 60.0, "magazin": 1, "nachladen": 2.3, "huefte": 0.03, "visier": 0.008, "laufen": 0.012, "sprung": 0.02,
		"stoss": 0.11, "seite": 0.025, "anlegen": 0.26, "zoom": 0.78, "heben": 0.25},
	"dachs": {"name": "Dachs", "kugeln": 9, "schaden": 9.0, "rpm": 84.0, "magazin": 6, "nachladen": 2.3, "huefte": 0.045, "visier": 0.024, "laufen": 0.016, "sprung": 0.022,
		"stoss": 0.055, "seite": 0.012, "zoom": 0.85, "heben": 0.15, "nah": 14.0, "fern": 32.0, "rest": 0.45},
	"baer": {"name": "Bär", "kugeln": 14, "schaden": 14.0, "rpm": 250.0, "magazin": 2, "nachladen": 2.2, "huefte": 0.062, "visier": 0.046, "laufen": 0.037, "sprung": 0.036,
		"stoss": 0.12, "seite": 0.03, "anlegen": 0.18, "zoom": 0.88, "heben": 0.16, "nah": 9.0, "fern": 18.0, "rest": 0.2},
	"adler": {"name": "Adler", "schaden": 42.0, "rpm": 165.0, "magazin": 7, "nachladen": 1.9, "huefte": 0.042, "visier": 0.006, "laufen": 0.01, "sprung": 0.022, "feuer": 0.02, "hitze": 0.35,
		"stoss": 0.075, "seite": 0.02, "zoom": 0.78, "heben": 0.12, "nah": 15.0, "fern": 36.0, "rest": 0.6},
	"uhu": {"name": "Uhu", "flug": BOLZEN, "leise": true, "vorrat": 5, "schaden": 100.0, "rpm": 60.0, "magazin": 1, "nachladen": 2.6, "huefte": 0.03, "visier": 0.0012, "laufen": 0.008, "sprung": 0.02,
		"stoss": 0.024, "seite": 0.004, "anlegen": 0.22, "zoom": 0.6, "heben": 0.19},
	"marder": {"name": "Marder", "nahkampf": true, "lauf": 1.08, "auto": true, "schaden": 60.0, "rpm": 105.0, "stoss": 0.012, "seite": 0.01, "nah": 2.6},
	"karpfen": {"name": "Karpfen", "nahkampf": true, "lauf": 1.08, "auto": true, "schaden": 80.0, "rpm": 78.0, "stoss": 0.02, "seite": 0.01, "nah": 2.7},
	"igel": {"name": "Igel", "nahkampf": true, "schild": true, "lauf": 0.85, "auto": true, "schaden": 55.0, "rpm": 60.0, "stoss": 0.02, "seite": 0.01, "anlegen": 0.22, "nah": 2.6},
}

const ART := {
	"wolf": "Sturmgewehr", "luchs": "Sturmgewehr, 3er-Salve", "wiesel": "Maschinenpistole", "falke": "Selbstlader", "gams": "Repetierer mit Fernrohr",
	"hirsch": "Repetierer", "keiler": "Raketenrohr", "dachs": "Schrotflinte", "baer": "Doppelflinte", "adler": "Pistole",
	"uhu": "Armbrust, lautlos", "marder": "Dolch", "karpfen": "Bratpfanne", "igel": "Gladiatorenschild",
}

static var _voll := {}


## Alle Werte einer Waffe, fehlende kommen aus GRUND
static func waffe(id: String) -> Dictionary:
	if _voll.is_empty():
		for k: String in WAFFEN:
			var w: Dictionary = GRUND.duplicate()
			w.merge(WAFFEN[k], true)
			w["id"] = k
			_voll[k] = w
	return _voll[id]


## Mehr Schaden kann ein einziger Treffer dieser Waffe nie machen
static func hoechstschaden(w: Dictionary) -> float:
	if w["nahkampf"]:
		return maxf(w["schaden"], FLUG[GRANATE]["schaden"])
	return maxf(FLUG[GRANATE]["schaden"], float(w["schaden"]) * KOPF * int(w["kugeln"]))


## Für die Waffentafel: Schaden am Kopf (0 = zählt nicht extra), Treffer bis zum Kill bei vollem Leben aus der Nähe und die reine Feuerzeit dafür
static func kennwerte(id: String) -> Dictionary:
	var w := waffe(id)
	var schuss := float(w["schaden"]) * int(w["kugeln"])
	var n := ceili(LEBEN / schuss)
	var salve := int(w["salve"])
	var pausen := (n - 1) / salve if salve > 1 else 0
	var zeit := (n - 1 - pausen) * 60.0 / float(w["rpm"]) + pausen * float(w["salven_pause"])
	return {"kopf": 0.0 if w["nahkampf"] or w["flug"] == RAKETE else float(w["schaden"]) * KOPF, "treffer": n, "zeit": zeit}
