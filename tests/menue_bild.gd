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
	m.steuerung(m.haupt)
	await _bild("steuerung", 5)
	_spiel.modus = _spiel.UEBUNG
	m.hide()
	_spiel._ehrung.stelle("minotaur", Figur.FARBEN["rot"], "athene", Figur.FARBEN["blau"])
	_spiel._ehrung_an(_spiel.duell.spieler[0], false)
	await _bild("ehrung", 60)
	m.ende("Gewonnen", "7 : 4", _spiel._werte(_spiel.duell.spieler[0], true), "Revanche")
	await _bild("ende", 5)
	m.hide()
	_spiel._ehrung_aus()
	_spiel.duell.regeln.modus = Regeln.ARENA
	_spiel.duell.verbraucht = [38, 0]
	_spiel.waffenwahl.zeige(_spiel.duell, 0, "Bot")
	await _bild("waffenwahl", 30)
	_spiel.waffenwahl.hide()
	_spiel.modus = _spiel.MENUE
	_spiel.einst.karte = "zelle"  # Figurenwahl auf einer engen Karte
	await _spiel._menueduell()
	m.figur()
	await _bild("figur_kerker", 90)
	_spiel.beende()


func _bild(n: String, warten: int) -> void:
	for i in warten:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(OS.get_cmdline_user_args()[0] + "/m_%s.jpg" % n, 0.9)
