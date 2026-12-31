extends Node
## Bilder aller Menüs: Godot --path . tests/menue_bild.tscn -- <Ordner>

var _spiel: Node


func _ready() -> void:
	get_window().unfocusable = true
	get_window().size = Vector2i(1600, 1000) if OS.has_environment("ZEILEN") else Vector2i(1280, 720)
	_spiel = load("res://main.tscn").instantiate()
	add_child(_spiel)
	await _spiel.bereit
	if OS.has_environment("ZEILEN"):  # ganzes Bild in fester Größe, wie in den Einstellungen gewählt
		_spiel.schaerfe.stelle(int(OS.get_environment("ZEILEN")), false)
	var m: Menue = _spiel.menue
	await _bild("haupt", 500)
	m.neuere_da("0.99.9")
	await _bild("neuere", 5)
	m.neuere = ""
	for f in ["figur", "gegen_bot", "online", "karten", "regeln"]:
		m.call(f)
		await _bild(f, 50)
		if f == "online":
			m.zeige_offene([{"kennung": "a", "name": "Hektor", "karte": "hafen", "modus": 0, "passt": true},
				{"kennung": "b", "name": "Achilleus", "karte": "kolosseum", "modus": 3, "passt": true},
				{"kennung": "c", "name": "Paris", "karte": "zufall", "modus": 2, "passt": false}])
			await _bild("online_liste", 10)
			m.warten("")
			m.zeige_code("", false)
			await _bild("online_offen", 10)
		if f == "figur":
			m.figurenwahl.emit(false)
	m.einstellungen(m.haupt)
	await _bild("einstellungen", 5)
	m.grafik(m.haupt)
	await _bild("grafik", 5)
	m.waffen(m.haupt)
	await _bild("waffen", 5)
	m.steuerung(m.haupt)
	await _bild("steuerung", 5)
	m.controller(m.haupt)
	await _bild("controller", 5)
	m.warten("")
	m.zeige_code("K7XQ", false)
	await _bild("code", 5)
	m.pause(false)
	await _bild("pause", 5)
	_spiel._decke.show()
	_spiel._schild.text = "Kolosseum"
	await _bild("laden", 3)
	_spiel._decke.hide()
	_spiel.modus = _spiel.UEBUNG
	m.hide()
	_spiel._flug_an()
	m.ende("Gewonnen", "7 : 4", _spiel._werte(_spiel.duell.spieler[0]), "Revanche")
	await _bild("ende", 30)
	m.hide()
	_spiel._flug_aus()
	_spiel.duell.regeln.modus = Regeln.ARENA
	_spiel.duell.verbraucht = [38, 0]
	_spiel.waffenwahl.zeige(_spiel.duell, 0, "Bot")
	await _bild("waffenwahl", 30)
	_spiel.waffenwahl.hide()
	for fall in 3:  # Kartenwahl: offen, gewählt, ausgelost
		_spiel.duell.gespielt = 5
		_spiel.duell.stimmen = [2, 8]
		_spiel.duell.neue_karte = Karte.alle()[8]
		_spiel.duell.uhr = 14.0
		_spiel.duell.phase = Duell.KARTENLOS if fall == 2 else Duell.KARTENWAHL
		_spiel.kartenwahl.zeige(_spiel.duell, 0, "Hektor")
		_spiel.kartenwahl.fertig = 3 if fall == 1 else -1
		_spiel.kartenwahl._t = 3.0
		await _bild("kartenwahl_%d" % fall, 10)
	_spiel.kartenwahl.hide()
	_spiel.duell.regeln.modus = Regeln.KLASSISCH
	for fall in 3:  # tribut-Wahl: offen, aufgedeckt, fast ganz unten
		_spiel.duell.opfer = 1
		_spiel.duell.reihe = 1
		_spiel.duell.uhr = 8.4
		_spiel.duell.phase = Duell.ENTHUELLT if fall == 1 else Duell.WAHL
		_spiel.duell.spieler[1].stufen.assign([[1, 2, 0], [1, 3, 0], [5, 4, 3]][fall])
		_spiel.wahl.zeige(_spiel.duell, fall != 1, "Was verliert Hektor?")
		_spiel.wahl._t = 2.0
		if fall == 1:
			_spiel.wahl.enthuelle("Hektor verliert Leben")
		await _bild("wahl_%d" % fall, 40)
	_spiel.wahl.hide()
	_spiel.set_process(false)
	_spiel.anzeige.spieler = _spiel.duell.spieler[0]
	_spiel.anzeige.kino = "Killcam"
	_spiel.anzeige.kill_marke(false)
	await _bild("killcam", 12)
	_spiel.anzeige.kino = ""
	_spiel.anzeige.serie = "Best of 3\n1 : 0"
	_spiel.anzeige.text("Getötet", "Hektor wählt", 5.0)
	await _bild("getoetet", 12)
	_spiel.anzeige.spieler = null
	_spiel.set_process(true)
	_spiel.modus = _spiel.MENUE
	_spiel.einst.karte = "zelle"  # Figurenwahl auf einer engen Karte
	await _spiel._menueduell()
	m.figur()
	await _bild("figur_kerker", 90)
	_spiel.beende()


## Kein Kasten darf seinen Text abschneiden, keine Beschriftung die Spalte sprengen
func _pruefe(n: String) -> void:
	for b: Button in _spiel.menue.find_children("*", "Button", true, false):
		if b.clip_text and b.is_visible_in_tree():
			var platz := b.size.x - b.get_theme_stylebox("normal").get_minimum_size().x
			if b.get_theme_font("font").get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, b.get_theme_font_size("font_size")).x > platz:
				print("FALSCH: %s: „%s“ passt nicht" % [n, b.text])
	for l: Label in _spiel.menue.find_children("*", "Label", true, false):
		if l.is_visible_in_tree() and l.custom_minimum_size.x > 60 and l.size.x > l.custom_minimum_size.x + 1.0 and l.size_flags_horizontal == Control.SIZE_FILL:
			print("FALSCH: %s: „%s“ ist breiter als die Spalte" % [n, l.text])


func _bild(n: String, warten: int) -> void:
	for i in warten:
		await get_tree().process_frame
	_pruefe(n)
	RenderingServer.force_draw(false)  # macOS zeichnet verdeckte Fenster nicht
	get_viewport().get_texture().get_image().save_jpg(OS.get_cmdline_user_args()[0] + "/m_%s.jpg" % n, 0.9)
