class_name Einstellungen
extends RefCounted
## Einstellungen des Spielers. Sie liegen nur auf dem eigenen Rechner.

const DATEI := "user://einstellungen.cfg"

## Aktion: [Beschriftung, Standardtasten]. Mausknöpfe stehen als negative Zahl da.
const TASTEN := {"vor": ["Vor", [KEY_W]], "zurueck": ["Zurück", [KEY_S]], "links": ["Links", [KEY_A]], "rechts": ["Rechts", [KEY_D]],
	"sprint": ["Sprint", [KEY_SHIFT]], "ducken": ["Ducken", [KEY_C, KEY_CTRL]], "springen": ["Springen", [KEY_SPACE]],
	"feuern": ["Schießen", [-MOUSE_BUTTON_LEFT]], "zielen": ["Zielen", [-MOUSE_BUTTON_RIGHT]], "laden": ["Nachladen", [KEY_R]], "schlagen": ["Schlagen", [KEY_V]],
	"granate": ["Granate", [KEY_G, -MOUSE_BUTTON_MIDDLE]], "rauch": ["Rauch", [KEY_F]], "haken": ["Haken", [KEY_E, KEY_Q]],
	"markieren": ["Markieren", [KEY_X]], "tafel": ["Übersicht", [KEY_TAB]]}
const GERAET := ["tastatur", "controller"]

var tasten := {}
var karte := "rom"  # oder "zufall" oder "wahl": beide wählen vor jedem Duell
var regeln := Regeln.new()
var zu_viert := false  # 2 gegen 2, online und gegen Bots
var name := "Spieler"
var gestalt := "hoplit"
var farbe := "blau"
var bot := "mittel"
var sichtfeld := 105.0
var maus := 1.0
var laut := 0.8
var umgebung := 1.0  # leise Geräusche der Karte, 0 = aus
var knoepfe: Dictionary = Controller.STANDARD.duplicate()  # Belegung am Controller
var stick := 1.0  # Empfindlichkeit am Controller
var stick_umgekehrt := false
var vibration := true
var ducken_umschalten := [false, true]  # je [Tastatur, Controller], sonst gilt es nur, solange man hält
var zielen_umschalten := [false, false]
var zeig_bilder := false
var mitschnitt := false  # Spielweise aufzeichnen, siehe Mitschnitt
var zeilen := Schaerfe.STANDARD  # Auflösung, siehe Schaerfe.WAHL
var fest60 := false
var grafik: Dictionary = Guete.pruefe({}, Guete.vorschlag())  # Grafikstufen, siehe Guete.FELDER
var vermittler := ""  # eigener noray-Server, leer = öffentliche Nachrichtenbretter


func _init() -> void:
	tasten_zurueck()


func tasten_zurueck() -> void:
	for a: String in TASTEN:
		tasten[a] = (TASTEN[a][1] as Array).duplicate()


## Belegt eine Aktion neu. Lag die Taste schon woanders, tauschen beide.
func belege(aktion: String, code: int) -> void:
	for a: String in tasten:
		if a != aktion and code in tasten[a]:
			tasten[a].erase(code)
			if tasten[a].is_empty():
				tasten[a] = tasten[aktion].duplicate()
				tasten[a].erase(code)
	tasten[aktion] = [code]


## Dasselbe am Controller, dort hat jede Aktion genau einen Knopf
func belege_knopf(aktion: String, knopf: int) -> void:
	for a: String in knoepfe:
		if a != aktion and knoepfe[a] == knopf:
			knoepfe[a] = knoepfe[aktion]
	knoepfe[aktion] = knopf


func gedrueckt(aktion: String) -> bool:
	for c: int in tasten[aktion]:
		if Input.is_mouse_button_pressed(-c) if c < 0 else Input.is_physical_key_pressed(c):
			return true
	return false


func tastenname(aktion: String) -> String:
	if tasten[aktion].is_empty():
		return "–"
	var c: int = tasten[aktion][0]
	if c < 0:
		return {-1: "Maus links", -2: "Maus rechts", -3: "Maus Mitte"}.get(c, "Maus %d" % -c)
	var k := c as Key
	match k:
		KEY_SPACE: return "Leertaste"
		KEY_SHIFT: return "Umschalt"
		KEY_CTRL: return "Strg"
		KEY_ALT: return "Wahl" if OS.get_name() == "macOS" else "Alt"
		KEY_META: return "Befehl" if OS.get_name() == "macOS" else "Windows"
		KEY_UP: return "↑"
		KEY_DOWN: return "↓"
		KEY_LEFT: return "←"
		KEY_RIGHT: return "→"
	if DisplayServer.get_name() != "headless":  # Beschriftung der eigenen Tastatur, z. B. Z statt Y
		k = DisplayServer.keyboard_get_keycode_from_physical(k)
	return OS.get_keycode_string(k)


func lade() -> void:
	var c := ConfigFile.new()
	if c.load(DATEI) != OK:
		return
	name = Netz.putze(str(c.get_value("spieler", "name", name)))
	gestalt = str(c.get_value("spieler", "gestalt", gestalt))
	farbe = str(c.get_value("spieler", "farbe", farbe))
	bot = str(c.get_value("duell", "bot", bot))
	if not (Bot.STAERKEN.has(bot) or bot == "ziel"):
		bot = "mittel"
	zu_viert = bool(c.get_value("duell", "zu_viert", zu_viert))
	karte = str(c.get_value("duell", "karte", karte))
	if not karte in ["zufall", "wahl"] and not karte in Karte.angebot():
		karte = "rom"
	for f: String in Regeln.FELDER:
		regeln.set(f, int(c.get_value("regeln", _feld(f), regeln.get(f))))
	regeln.nimm(regeln.als_liste())  # begrenzt
	for a: String in TASTEN:
		var l: Variant = c.get_value("tasten", a, tasten[a])
		if l is Array and l.size() <= 3 and l.all(func(x: Variant) -> bool: return x is int):
			tasten[a] = l
	for neu: Array in [["schlagen", KEY_V], ["markieren", KEY_X], ["tafel", KEY_TAB]]:  # später dazugekommen: keine Taste wegnehmen, die schon belegt ist
		if not c.has_section_key("tasten", neu[0]):
			for a: String in tasten:
				if a != neu[0] and neu[1] in tasten[a]:
					tasten[neu[0]] = []
	if not Figur.GESTALTEN.has(gestalt):
		gestalt = "hoplit"
	if not Figur.FARBEN.has(farbe):
		farbe = "blau"
	sichtfeld = clampf(float(c.get_value("bild", "sichtfeld", sichtfeld)), 80, 120)
	zeig_bilder = bool(c.get_value("bild", "bildrate", zeig_bilder))
	zeilen = int(c.get_value("bild", "zeilen", zeilen))
	if not Schaerfe.WAHL.has(zeilen):
		zeilen = Schaerfe.STANDARD
	fest60 = bool(c.get_value("bild", "fest60", fest60))
	var g := {}
	for f: String in Guete.FELDER:
		if c.has_section_key("grafik", f):  # ältere Dateien kennen die Grafikstufen nicht
			g[f] = c.get_value("grafik", f)
	grafik = Guete.pruefe(g, Guete.vorschlag())
	maus = clampf(float(c.get_value("maus", "empfindlichkeit", maus)), 0.1, 3.0)
	mitschnitt = bool(c.get_value("spieler", "mitschnitt", mitschnitt))
	var belegt := {}
	var spaeter := ["markieren", "tafel"].filter(func(a: String) -> bool: return not c.has_section_key("controller", a))  # später dazugekommen: der erste Knopf, den noch nichts belegt
	var alt := Controller.STANDARD.keys().filter(func(a: String) -> bool: return not a in spaeter).map(func(a: String) -> Variant: return c.get_value("controller", a, knoepfe[a]))
	for a: String in spaeter:
		for k: int in [knoepfe[a]] + Controller.NAMEN.keys():
			if not k in alt:
				knoepfe[a] = k
				alt.append(k)
				break
	for a: String in Controller.STANDARD:
		belegt[c.get_value("controller", a, knoepfe[a])] = a
	if belegt.size() == knoepfe.size() and belegt.keys().all(func(k: Variant) -> bool: return k is int and Controller.NAMEN.has(k)):
		for k: int in belegt:
			knoepfe[belegt[k]] = k
	for i in 2:
		ducken_umschalten[i] = bool(c.get_value(GERAET[i], "ducken_umschalten", ducken_umschalten[i]))
		zielen_umschalten[i] = bool(c.get_value(GERAET[i], "zielen_umschalten", zielen_umschalten[i]))
	stick = clampf(float(c.get_value("controller", "empfindlichkeit", stick)), 0.3, 2.5)
	stick_umgekehrt = bool(c.get_value("controller", "umgekehrt", stick_umgekehrt))
	vibration = bool(c.get_value("controller", "vibration", vibration))
	laut = clampf(float(c.get_value("ton", "laut", laut)), 0, 1)
	umgebung = clampf(float(c.get_value("ton", "umgebung", umgebung)), 0, 1)
	vermittler = str(c.get_value("netz", "vermittler", vermittler))
	if vermittler == "127.0.0.1":  # früherer Standard, dort läuft bei niemandem einer
		vermittler = ""


## Der Haken war früher immer an und steht so in alten Dateien. Unter neuem Namen ist er für alle erst einmal aus.
func _feld(f: String) -> String:
	return "enterhaken" if f == "haken" else f


func speichere() -> void:
	var c := ConfigFile.new()
	c.set_value("spieler", "name", name)
	c.set_value("spieler", "gestalt", gestalt)
	c.set_value("spieler", "farbe", farbe)
	c.set_value("spieler", "mitschnitt", mitschnitt)
	c.set_value("duell", "bot", bot)
	c.set_value("duell", "karte", karte)
	c.set_value("duell", "zu_viert", zu_viert)
	for f: String in Regeln.FELDER:
		c.set_value("regeln", _feld(f), regeln.get(f))
	for a: String in tasten:
		c.set_value("tasten", a, tasten[a])
	c.set_value("bild", "sichtfeld", sichtfeld)
	c.set_value("bild", "bildrate", zeig_bilder)
	c.set_value("bild", "zeilen", zeilen)
	c.set_value("bild", "fest60", fest60)
	for f: String in Guete.FELDER:
		c.set_value("grafik", f, grafik[f])
	c.set_value("maus", "empfindlichkeit", maus)
	for a: String in knoepfe:
		c.set_value("controller", a, knoepfe[a])
	for i in 2:
		c.set_value(GERAET[i], "ducken_umschalten", ducken_umschalten[i])
		c.set_value(GERAET[i], "zielen_umschalten", zielen_umschalten[i])
	c.set_value("controller", "empfindlichkeit", stick)
	c.set_value("controller", "umgekehrt", stick_umgekehrt)
	c.set_value("controller", "vibration", vibration)
	c.set_value("ton", "laut", laut)
	c.set_value("ton", "umgebung", umgebung)
	c.set_value("netz", "vermittler", vermittler)
	c.save(DATEI)
