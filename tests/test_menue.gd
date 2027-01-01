extends SceneTree
## Jede Menüseite muss in 1280 × 720 passen, jede Karte braucht ihr Bild für die Auswahl. Godot --headless --path . -s tests/test_menue.gd

func _init() -> void:
	_los.call_deferred()


func _los() -> void:
	var fehler := 0
	root.size = Vector2i(1280, 720)
	await process_frame  # die Autoloads gibt es erst jetzt
	var m: Control = load("res://oberflaeche/menue.gd").new(load("res://oberflaeche/einstellungen.gd").new())
	root.add_child(m)
	m.neuere = "0.99.99"  # der Hinweis muss auch passen
	for f: String in ["haupt", "karten", "regeln", "spielen", "gegen_bot", "online", "waffen", "pause", "grafik", "steuerung", "controller", "einstellungen"]:
		if f in ["waffen", "grafik", "steuerung", "controller", "einstellungen"]:
			m.call(f, m.haupt)
		elif f == "pause":
			m.pause(false)
		else:
			m.call(f)
		for i in 3:
			await process_frame
		var g: Vector2 = m._seite.size
		print("%-14s %d × %d" % [f, g.x, g.y])
		for b: Button in m._seite.find_children("*", "Button", true, false):
			var breit := b.get_theme_font("font").get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, b.get_theme_font_size("font_size")).x
			if b.clip_text and breit > b.size.x - 8.0:
				fehler += 1
				print("FEHLER: abgeschnitten: ", b.text, " ", breit, " in ", b.size.x)
		if g.y > 720.0 - m.stele.OBEN - m.stele.UNTEN or g.x > 1280.0 - m.stele.LINKS - m.stele.RECHTS - 2.0 * m.stele.RAND:  # sonst würde die Seite verkleinert
			fehler += 1
			print("FEHLER: zu groß")
	for id: String in Karte.alle():
		if not ResourceLoader.exists(Kartenfeld.pfad(id)):
			fehler += 1
			print("FEHLER: kein Bild von ", id, ", siehe werkzeuge/kartenbilder.sh")
	m.haupt()
	var neues: GDScript = load("res://oberflaeche/neues.gd")  # nicht beim Namen nennen, sonst lädt es vor den Autoloads
	if neues.liste()[0].version != Neueste.eigene():
		fehler += 1
		print("FEHLER: in daten/neues.json fehlt oben ", Neueste.eigene())
	m._neues.klappe(true)
	for i in neues.liste().size():
		var n: Dictionary = neues.liste()[i]
		if n.punkte.size() > neues.ZEILEN or not ResourceLoader.exists(neues.pfad(n.version)):
			fehler += 1
			print("FEHLER: Neuigkeiten zu ", n.version, ": zu viele Zeilen oder kein Bild in oberflaeche/neues")
			continue
		m._neues.zeige(i)
		for k in 2:
			await process_frame
		if m._neues.size.x > neues.BREIT or m._neues.position.y < 0.0:
			fehler += 1
			print("FEHLER: Neuigkeiten zu ", n.version, " sind zu groß: ", m._neues.size)
	m._neues.klappe(false)
	# Hin und zurück: Ein Klick muss genau dort auf der Seite landen, wo sie zu sehen ist
	for seite: String in ["haupt", "waffen"]:
		if seite == "waffen":
			m.waffen(m.haupt)
		await process_frame
		for p: Vector2 in [Vector2(60, 60), Vector2(300, 400), Vector2(420, 650)]:
			if m.stele.auf_seite(m.stele.auf_bild(p)).distance_to(p) > 0.5:
				fehler += 1
				print("FEHLER: Klick auf ", seite, " landet falsch: ", p)
	print("FEHLER" if fehler else "OK")
	quit(mini(fehler, 1))
