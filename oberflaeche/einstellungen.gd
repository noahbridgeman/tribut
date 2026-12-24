class_name Einstellungen
extends RefCounted
## Einstellungen des Spielers. Sie liegen nur auf dem eigenen Rechner.

const DATEI := "user://einstellungen.cfg"

var name := "Spieler"
var gestalt := "hoplit"
var farbe := "blau"
var bot := "mittel"
var sichtfeld := 105.0
var maus := 1.0
var laut := 0.8
var zeig_bilder := false
var vermittler := "127.0.0.1"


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
	if not Figur.GESTALTEN.has(gestalt):
		gestalt = "hoplit"
	if not Figur.FARBEN.has(farbe):
		farbe = "blau"
	sichtfeld = clampf(float(c.get_value("bild", "sichtfeld", sichtfeld)), 80, 120)
	zeig_bilder = bool(c.get_value("bild", "bildrate", zeig_bilder))
	maus = clampf(float(c.get_value("maus", "empfindlichkeit", maus)), 0.1, 3.0)
	laut = clampf(float(c.get_value("ton", "laut", laut)), 0, 1)
	vermittler = str(c.get_value("netz", "vermittler", vermittler))


func speichere() -> void:
	var c := ConfigFile.new()
	c.set_value("spieler", "name", name)
	c.set_value("spieler", "gestalt", gestalt)
	c.set_value("spieler", "farbe", farbe)
	c.set_value("duell", "bot", bot)
	c.set_value("bild", "sichtfeld", sichtfeld)
	c.set_value("bild", "bildrate", zeig_bilder)
	c.set_value("maus", "empfindlichkeit", maus)
	c.set_value("ton", "laut", laut)
	c.set_value("netz", "vermittler", vermittler)
	c.save(DATEI)
