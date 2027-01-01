extends "res://main.gd"
## Das echte Spiel mit Stoppuhr zwischen den Abschnitten eines Bildes, siehe tests/rechenzeit.gd

const TEILE := ["Eingabe", "Bots", "Spiellogik, Aufnahme", "Flagge", "Anzeige füllen", "Killcam", "Waffe, Figuren, Geschosse", "Seile", "ganzes Bild"]
var zeiten := {}
var _seit := 0


func _nimm(teil: String) -> void:
	var t := Time.get_ticks_usec()
	zeiten.get_or_add(teil, []).append(t - _seit)
	_seit = t


func _process(dt: float) -> void:
	var t := Time.get_ticks_usec()
	_seit = t
	super(dt)
	if duell and duell.phase == Duell.KAMPF and not _kc and not _laedt:
		zeiten.get_or_add("ganzes Bild", []).append(Time.get_ticks_usec() - t)


func _eingabe(s: Spieler, dt: float) -> void:
	super(s, dt)
	_nimm("Eingabe")


func _bots_spielen(dt: float) -> void:
	_seit = Time.get_ticks_usec()
	super(dt)
	_nimm("Bots")


func _zeige_flagge(dt: float) -> void:
	_nimm("Spiellogik, Aufnahme")
	super(dt)
	_nimm("Flagge")


func _anzeige(s: Spieler) -> void:
	super(s)
	_nimm("Anzeige füllen")


func _killcam(dt: float) -> bool:
	_seit = Time.get_ticks_usec()
	var an := super(dt)
	_nimm("Killcam")
	return an


func _seile() -> void:
	_nimm("Waffe, Figuren, Geschosse")
	super()
	_nimm("Seile")
