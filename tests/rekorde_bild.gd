extends Node
## Bilder der Rekorde, mit eigenem HOME starten: trägt Läufe ein. Ohne Ordner und mit --headless stattdessen eine echte Belagerung bis zum Endstand.
## Godot --resolution 1280x720 --path . --fixed-fps 60 res://tests/rekorde_bild.tscn -- <Ordner>

var main: Node3D


func _ready() -> void:
	main = load("res://main.tscn").instantiate()
	main.einst.name = "Hektor"
	add_child(main)
	await main.bereit
	RenderingServer.render_loop_enabled = false
	var z := RandomNumberGenerator.new()
	z.seed = 5
	var waffen: Array = Werte.WAFFEN.keys()
	var karten := Karte.angebot()
	var namen := ["Hektor", "Achilleus", "Helena", "Paris", "Aias", "Odysseus", "Penelope", "Kassandra", "Nestor", "Priamos", "Andromache", "Patroklos"]
	for i in namen.size():
		var w := 19 - i - int(i > 3)
		var paar: Array = [waffen[z.randi() % waffen.size()], waffen[z.randi() % waffen.size()]]
		main.rekorde.dazu(Rekorde.eintrag("b1", [namen[(i + 9) % 12]], w * w * 2.6 + z.randf() * 30.0, w, karten[z.randi() % karten.size()], paar.slice(0, 1)))
		main.rekorde.dazu(Rekorde.eintrag("b2", [namen[i], namen[(i + 5) % 12]], w * w * 2.1 + z.randf() * 30.0, w + 2, karten[z.randi() % karten.size()], paar))
		main.rekorde.dazu(Rekorde.eintrag("g1_toskana_mittel", [namen[(i + 10) % 12]], 95.0 + i * 11.0 + z.randf() * 9.0, 0, "toskana", []))
	var m: Menue = main.menue
	if OS.get_cmdline_user_args().is_empty():
		await _ablauf()
		return
	if not "ende" in OS.get_cmdline_user_args():
		await _seiten(m)
	main.einst.name = "Hektor"
	var e := Rekorde.eintrag("b1", ["Hektor"], 1190.0, 24, "toskana", ["gams"])
	main.rekorde.dazu(e)
	main.duell = Duell.new(main.karte, Belagerung.PLAETZE)
	main.duell.spieler[2].dabei = true
	main._namen[2] = "Achilleus"
	main.modus = main.UEBUNG
	m.hide()
	main._rekordzeilen = [["Zeit", Rekorde.zeit_text(e["zeit"])], ["Bestenliste", "Platz %d" % main.rekorde.platz(e)]]
	main._flug_an()
	m.ende("Bis Welle", "24", main._werte(main.duell.spieler[0]), "Nochmal")
	await _bild("ende")
	get_tree().quit()


func _seiten(m: Menue) -> void:
	await _bild("haupt")
	m._brett = {"belagerung": true, "karte": "toskana", "stufe": "mittel", "groesse": 1}
	m.zeige_rekorde()
	await _bild("allein")
	m._brett.groesse = 2
	m.zeige_rekorde()
	await _bild("zu_zweit")
	m._brett.belagerung = false
	m._brett.groesse = 1
	m.zeige_rekorde()
	await _bild("gungame")
	m._brett.stufe = "schwer"
	main.einst.name = "Spieler"
	m.zeige_rekorde()
	await _bild("leer")


func _ablauf() -> void:
	var m: Menue = main.menue
	var waffen: Array = Werte.WAFFEN.keys()
	main.einst.name = "Hektor"
	main.einst.karte = main.karte.id
	main.einst.regeln.modus = Regeln.BELAGERUNG
	main._starte(main.UEBUNG)
	var d: Duell = main.duell
	await _bis(func() -> bool: return d.phase == Duell.WAFFENWAHL)
	d.waehle_waffe(0, waffen.find("gams"))
	for welle in 2:
		await _bis(func() -> bool:
			d.spieler[0].leben = d.spieler[0].max_leben
			for b in d.im_team(1):
				if b.lebt:
					d.zaehle_tod(b.nr, 0)
			return d.phase == Duell.WAHL)
		d.waehle(0, 0)
		await _bis(func() -> bool: return d.phase == Duell.KAMPF)
	d.zaehle_tod(0, 1)
	await _bis(func() -> bool: return m.visible)
	print("ok    " if main._rekordzeilen.size() == 2 and main.rekorde.offen[-1]["welle"] == 3 and main.rekorde.offen[-1]["waffen"] == ["gams"] else "FALSCH ", main._rekordzeilen, main.rekorde.offen[-1])
	get_tree().quit()


func _bis(f: Callable) -> void:
	for i in 60 * 60:
		if f.call():
			return
		await get_tree().process_frame
	print("FALSCH: nie erreicht")


func _bild(n: String) -> void:
	for i in 20:
		await get_tree().process_frame
	RenderingServer.force_draw(false)
	get_viewport().get_texture().get_image().save_jpg(OS.get_cmdline_user_args()[0] + "/r_%s.jpg" % n, 0.9)
