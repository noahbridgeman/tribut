class_name Regeln
extends RefCounted
## Einstellungen einer Partie. Online gelten die des Gastgebers.

enum { KLASSISCH, REVERSE, RANDOM, ARENA, GUNGAME, BELAGERUNG }
enum { NIE, RUNDE, DUELL, KARTENWAHL }  # KARTENWAHL: vor jedem Duell wählen beide eine Karte, das Los entscheidet

const MODI := {KLASSISCH: "Klassisch", REVERSE: "Reverse", RANDOM: "Random", ARENA: "Arena", GUNGAME: "Gungame", BELAGERUNG: "Belagerung"}
## Name: [kleinster Wert, größter Wert]. In dieser Reihenfolge gehen sie auch übers Netz.
const FELDER := {"modus": [0, 5], "unfair": [0, 1], "ziel": [1, 25], "takt": [1, 3], "serie": [1, 5], "wechsel": [0, 3],
	"haken": [0, 1], "gemischt": [0, 1], "verbraucht": [0, 1], "flagge": [0, 1]}

var modus := KLASSISCH
var unfair := 0  # 1 = der Führende wird gestärkt statt gebremst
var ziel := Werte.SIEGKILLS
var takt := 1  # erst jeder wievielte Kill eines Spielers löst eine Wahl aus
var serie := 1  # Best of
var wechsel := NIE
var haken := 0  # der Enterhaken, nur auf Wunsch
var gemischt := 1
var verbraucht := 1  # Arena: Waffe nach einem Kill gesperrt
var flagge := 0  # 1 = wer die Flagge erobert, gewinnt die Runde, im Gungame die nächste Waffe


func als_liste() -> PackedInt32Array:
	var l := PackedInt32Array()
	for f: String in FELDER:
		l.append(get(f))
	return l


## Übernimmt eine Liste und begrenzt jeden Wert. Falsche Länge ändert nichts.
func nimm(l: PackedInt32Array) -> bool:
	if l.size() != FELDER.size():
		return false
	var i := 0
	for f: String in FELDER:
		set(f, clampi(l[i], FELDER[f][0], FELDER[f][1]))
		i += 1
	serie |= 1  # nur ungerade
	return true


func waehlt() -> bool:
	return modus == KLASSISCH or modus == REVERSE


func mit_flagge() -> bool:
	return flagge == 1 and modus != BELAGERUNG


## In der Belagerung gibt es weder Serie noch Flagge, und das Ziel steht fest
func fuer_belagerung() -> void:
	modus = BELAGERUNG
	ziel = Belagerung.WELLEN
	unfair = 0
	serie = 1
	flagge = 0
	if wechsel == KARTENWAHL:
		wechsel = NIE


## So viele Duelle gewinnen die Serie
func noetig() -> int:
	return serie / 2 + 1


func satz() -> String:
	match modus:
		REVERSE: return "Ganz unten starten. Der %s wird stärker." % ("Killer" if unfair else "Getötete")
		RANDOM: return "Jede Runde neu gewürfelt, für beide gleich."
		ARENA: return "Volle Stärke, freie Waffenwahl."
		BELAGERUNG: return "Allein oder zu zweit gegen Wellen von Bots. Ihr startet schwach und werdet nach jeder Welle stärker."
		GUNGAME: return "Jeder Kill bringt die nächste Waffe. Wer alle durch hat, gewinnt."
	return "Der Getötete wird schwächer, der Killer wählt." if unfair else "Der Killer wird schwächer, der Getötete wählt."


func kurz() -> String:
	if modus == BELAGERUNG:
		return "%d Wellen" % Belagerung.WELLEN + (" · mit Haken" if haken else "")
	return ("%d Waffen" % Werte.LEITER.size() if modus == GUNGAME else "bis %d" % ziel if ziel > 1 else "1 Punkt" if mit_flagge() else "1 Kill") + (" · Bo%d" % serie if serie > 1 else "") + (" · Flagge" if mit_flagge() else "") + (" · mit Haken" if haken else "")
