extends SceneTree
## Markieren: was man trifft, wo das Zeichen sitzt und dass ältere Einstellungen ihre Belegung behalten.
## HOME=<leerer Ordner> Godot --headless --path . -s tests/test_zeichen.gd

var _fehler := 0


func pruefe(ok: bool, t: String) -> void:
	print("ok    " if ok else "FALSCH ", t)
	_fehler += int(not ok)


func _init() -> void:
	_los.call_deferred()


func _los() -> void:
	_ziele()
	_belegung()
	print("OK: alle Prüfungen bestanden" if _fehler == 0 else "FEHLER: %d" % _fehler)
	quit(_fehler)


func _ziele() -> void:
	var d := Duell.new(Karte.lade("rom"), 4)
	d.beginne()
	d.phase = Duell.KAMPF
	var s := d.spieler[0]
	s.ort = Vector3(-3, 0, 6.5)
	s.yaw = -PI / 2.0
	s.pitch = -0.1
	d.spieler[2].ort = s.ort + Vector3(2, 0, 0)
	d.spieler[1].ort = s.ort + Vector3(4, 0, 0)
	d.spieler[3].ort = Vector3(-18, 0, 0)
	var z := d.zeigt_auf(s)
	pruefe(z.get("gegner", false) and (z["ort"] as Vector3).distance_to(d.spieler[1].ort) < 2.0, "durch den Mitspieler hindurch auf den Gegner")
	d.wolken.append([s.ort + Vector3(2.5, 1, 0), 2.0, 1.0, 9.0])
	pruefe(not d.zeigt_auf(s).get("gegner", false), "im Rauch wird niemand markiert")
	d.wolken.clear()
	d.spieler[1].lebt = false
	s.pitch = -0.6
	z = d.zeigt_auf(s)
	pruefe(z and not z["gegner"] and absf(z["ort"].y) < 0.6, "sonst die Stelle am Boden: %s" % z)
	s.pitch = 1.5
	pruefe(d.zeigt_auf(s).is_empty(), "am Himmel nichts")


func _belegung() -> void:
	var klasse: GDScript = load("res://oberflaeche/einstellungen.gd")  # erst hier, vorher kennt Godot Netz noch nicht
	var c := ConfigFile.new()
	c.set_value("tasten", "laden", [KEY_X])
	c.set_value("controller", "granate", JOY_BUTTON_DPAD_UP)
	c.save("user://einstellungen.cfg")
	var e: RefCounted = klasse.new()
	e.lade()
	pruefe(e.tasten["laden"] == [KEY_X] and e.tasten["markieren"] == [], "X bleibt beim Nachladen, Markieren ist erst einmal frei")
	pruefe(e.tastenname("markieren") == "–", "und heißt so")
	var werte: Array = e.knoepfe.values()
	pruefe(e.knoepfe["granate"] == JOY_BUTTON_DPAD_UP and e.knoepfe["markieren"] != JOY_BUTTON_DPAD_UP and werte.all(func(k: int) -> bool: return werte.count(k) == 1), "am Controller bleibt die eigene Belegung, kein Knopf doppelt")
	DirAccess.remove_absolute("user://einstellungen.cfg")
	e = klasse.new()
	e.lade()
	pruefe(e.tasten["markieren"] == [KEY_X] and e.knoepfe["markieren"] == JOY_BUTTON_DPAD_UP, "ab Werk X und Steuerkreuz hoch")
