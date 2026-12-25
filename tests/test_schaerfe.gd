extends SceneTree
## Auflösung aus den Einstellungen. HOME=<leerer Ordner> TESTHEIM=1 Godot --headless --path . -s tests/test_schaerfe.gd

var fehler := 0


func soll(ok: bool, was: String) -> void:
	if not ok:
		fehler += 1
		print("FALSCH: ", was)


func _init() -> void:
	_los.call_deferred()


func _los() -> void:
	root.size = Vector2i(3024, 1898)
	var s := Schaerfe.new()
	root.add_child(s)
	soll(s.groesse() == Vector2i(1721, 1080), "Standard ist Full HD, war %s" % s.groesse())
	soll(root.content_scale_mode == Window.CONTENT_SCALE_MODE_CANVAS_ITEMS or root.content_scale_mode == Window.CONTENT_SCALE_MODE_DISABLED, "Schrift bleibt in voller Auflösung")
	soll(is_equal_approx(root.scaling_3d_scale, 1080.0 / 1898.0), "nur die Spielwelt wird kleiner gerechnet, war %s" % root.scaling_3d_scale)
	s.stelle(0, false)
	soll(s.groesse() == Vector2i(3024, 1898) and Engine.max_fps == 0, "Voll")
	s.stelle(1440, true)
	soll(s.groesse().y == 1440 and Engine.max_fps == 60, "WQHD und fest 60")
	root.size = Vector2i(1440, 810)
	s.neu()
	soll(s.groesse().y == 810 and root.scaling_3d_scale == 1.0, "kleines Fenster wird nicht vergrößert")
	s.stelle(720, false)
	soll(s.groesse() == Vector2i(1280, 720) and Engine.max_fps == 0, "HD und wieder ohne Grenze")
	# Speichern und laden, in einem eigenen Ordner, nie bei den echten Einstellungen
	if OS.has_environment("TESTHEIM"):
		var e: Variant = load("res://oberflaeche/einstellungen.gd").new()
		soll(e.zeilen == 1080, "neue Einstellungen: Full HD")
		var f: Variant = load("res://oberflaeche/einstellungen.gd").new()
		e.zeilen = 720
		e.fest60 = true
		e.speichere()
		f.lade()
		soll(f.zeilen == 720 and f.fest60, "Einstellung gespeichert")
		for alt: int in [-1, 777]:  # -1 war „Automatisch“ in Version 0.3.2
			e.zeilen = alt
			e.speichere()
			f.lade()
			soll(f.zeilen == 1080, "%d wird Full HD" % alt)
	print("OK: alle Prüfungen bestanden" if fehler == 0 else "FEHLER: %d" % fehler)
	quit(1 if fehler else 0)
