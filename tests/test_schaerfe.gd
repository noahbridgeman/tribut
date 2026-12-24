extends SceneTree
## Auflösung sinkt vor der Bildrate. Godot --headless --path . -s tests/test_schaerfe.gd

var fehler := 0


func soll(ok: bool, was: String) -> void:
	if not ok:
		fehler += 1
		print("FALSCH: ", was)


func _init() -> void:
	_los.call_deferred()


## Rechnet nach, was der Regler bei gegebener Grafiklast tut: fest + voll * Skala²
func spiele(hz: float, grenze: float, fest: float, voll: float, kampf := false, stufe := 0) -> Schaerfe:
	var s := Schaerfe.new()
	root.add_child(s)
	s.ziel = hz
	s.setze(stufe)
	s.im_kampf = kampf
	for i in 100:
		var g := fest + voll * pow(Schaerfe.STUFEN[s.stufe], 2.0)
		var takt := 1000.0 / grenze
		s.bewerte(ceilf(g / takt) * takt, g)
	return s


func _los() -> void:
	var s := spiele(120, 120, 1, 4)
	soll(s.stufe == 0 and s.ziel == 120, "genug Kraft: voll und 120")
	s = spiele(120, 120, 1, 11)
	soll(s.ziel == 120 and s.stufe > 0 and s.stufe <= 5, "etwas senken für 120, Stufe %d Ziel %.0f" % [s.stufe, s.ziel])
	s = spiele(120, 120, 4, 24)
	soll(s.ziel == 60, "viel zu viel für 120: 60, Stufe %d" % s.stufe)
	soll(4 + 24 * pow(Schaerfe.STUFEN[s.stufe], 2.0) < 16.7, "60 wird gehalten")
	s = spiele(120, 60, 2, 9)
	soll(s.ziel == 60 and s.stufe <= 1, "Bildschirm auf 60 gebremst: Stufe %d Ziel %.0f" % [s.stufe, s.ziel])
	s = spiele(60, 60, 2, 25)
	soll(s.stufe >= 2 and 2 + 25 * pow(Schaerfe.STUFEN[s.stufe], 2.0) < 16.7, "60 bei schwacher Grafik, Stufe %d" % s.stufe)
	s = spiele(60, 60, 1, 2, true, 4)
	soll(s.stufe == 4, "im Kampf nie erhöhen")
	s = spiele(60, 60, 1, 2, false, 4)
	soll(s.stufe == 0, "sonst wieder voll, Stufe %d" % s.stufe)
	# Von Hand gewählt
	var fenster := root
	fenster.size = Vector2i(3024, 1898)
	s = Schaerfe.new()
	fenster.add_child(s)
	s.stelle(1080, false)
	soll(s.fest and absi(s.groesse().y - 1080) <= 1, "Full HD, war %s" % s.groesse())
	s.neu()
	soll(absi(s.groesse().y - 1080) <= 1, "Full HD bleibt nach Kartenwechsel")
	soll(Vector2i(fenster.get_visible_rect().size) == s.groesse(), "das ganze Bild hat diese Größe, war %s" % fenster.get_visible_rect().size)
	s.stelle(0, false)
	soll(s.groesse() == Vector2i(3024, 1898), "Voll")
	s.stelle(1440, true)
	soll(absi(s.groesse().y - 1440) <= 1 and Engine.max_fps == 60 or s._hz <= 60.0, "WQHD und fest 60")
	fenster.size = Vector2i(1440, 810)
	s.neu()
	soll(s.groesse().y == 810 and fenster.content_scale_mode == Window.CONTENT_SCALE_MODE_CANVAS_ITEMS, "kleines Fenster wird nicht vergrößert")
	s.stelle(-1, false)
	soll(not s.fest and s.stufe == 0 and Engine.max_fps == 0, "zurück auf Automatik")
	s.stelle(-1, true)
	soll(s.ziel == 60.0, "Automatik mit fest 60")
	# Speichern und laden, in einem eigenen Ordner (HOME), nie bei den echten Einstellungen
	if OS.has_environment("TESTHEIM"):
		var e: Variant = load("res://oberflaeche/einstellungen.gd").new()
		e.zeilen = 1080
		e.fest60 = true
		e.speichere()
		var f: Variant = load("res://oberflaeche/einstellungen.gd").new()
		f.lade()
		soll(f.zeilen == 1080 and f.fest60, "Einstellung gespeichert")
		e.zeilen = 777
		e.speichere()
		f.lade()
		soll(f.zeilen == -1, "unbekannter Wert wird Automatik")
	print("OK: alle Prüfungen bestanden" if fehler == 0 else "FEHLER: %d" % fehler)
	quit(1 if fehler else 0)
