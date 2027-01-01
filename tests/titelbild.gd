extends Node
## Das Bild hinter dem Hauptmenü: eine der schönen Karten mit ihren Geräuschen, nach einer Weile eine andere.
## Auch wenn man genau während des Wechsels startet, muss das Duell normal beginnen.
## Godot --headless --path . res://tests/titelbild.tscn

var _fehler := 0


func _ready() -> void:
	var main: Node3D = load("res://main.tscn").instantiate()
	add_child(main)
	await main.bereit
	var war: String = main.karte.id
	_pruefe(Titelblick.BLICKE.has(war) and Ton.ambiente._karte == war, "Start mit %s" % war)
	var ort: Vector3 = main.sicht.position
	for i in 30:
		await get_tree().process_frame
	_pruefe(main.sicht.position != ort and main.sicht.position.distance_to(ort) < 1.0, "Kamera schwebt leicht")
	main.menue.spielen()
	await _warte(main)
	_pruefe(main.karte.id == war, "kein Wechsel, solange man im Menü etwas einstellt")
	main.menue.haupt()
	await _warte(main)
	_pruefe(main.karte.id != war and Titelblick.BLICKE.has(main.karte.id) and Ton.ambiente._karte == main.karte.id, "Wechsel von %s zu %s" % [war, main.karte.id])
	_pruefe(main._blende.modulate.a < 0.01 and main.menue.visible and not main._decke.visible, "Bild wieder hell")
	main.einst.karte = main.karte.id  # steht schon da, ist aber noch nicht aufgewärmt
	main.einst.bot = "leicht"
	main._titelbild(Titelblick.waehle(main.karte.id))
	await get_tree().process_frame
	main._starte(main.UEBUNG)
	for i in 20000:
		if main.duell.phase == Duell.KAMPF:
			break
		await get_tree().process_frame
	_pruefe(main.duell.phase == Duell.KAMPF and main.karte.id == main.einst.karte and main._warm and not main.menue.visible and main._blende.modulate.a < 0.01, "Start mitten im Wechsel (Phase %d, %s, warm %s, Menü %s, Blende %.2f)" % [main.duell.phase, main.karte.id, main._warm, main.menue.visible, main._blende.modulate.a])
	print("FEHLER" if _fehler else "OK")
	main.beende(1 if _fehler else 0)


func _warte(main: Node3D) -> void:
	main._titel_t = Titelblick.DAUER
	main._ruhe = 10.0
	await get_tree().create_timer(1.5).timeout
	while main._laedt:
		await get_tree().process_frame
	await get_tree().create_timer(1.5).timeout


func _pruefe(ok: bool, was: String) -> void:
	print("gut: " if ok else "FEHLER: ", was)
	_fehler += 0 if ok else 1
