extends Node
## Umgebungsgeräusche im echten Spiel: Sie müssen auch laufen, wenn die Karte schon im Menü stand, und nach jedem Kartenwechsel.
## Godot --headless --path . res://tests/spiel_ambiente.tscn

var _fehler := 0


func _ready() -> void:
	var main: Node3D = load("res://main.tscn").instantiate()
	add_child(main)
	await main.bereit
	var um: Ambiente = Ton.ambiente
	main.einst.regeln = Regeln.new()
	for schritt: Array in [["werft", true], ["hafen", false], ["toskana", true]]:  # Karte, vorher im Menü gewesen
		main.einst.karte = schritt[0]
		if schritt[1]:
			main._menue_zeigen()
			while main._laedt or not Titelblick.BLICKE.has(main.karte.id):
				await get_tree().process_frame
			_pruefe(um._karte == main.karte.id, "im Menü mit %s läuft „%s“" % [main.karte.id, um._karte])
		main._starte(main.UEBUNG)
		for i in 3000:
			if main.duell.phase == Duell.KAMPF:
				break
			await get_tree().process_frame
		var l := um.find_children("*", "AudioStreamPlayer", true, false).filter(func(a: AudioStreamPlayer) -> bool: return a.playing)
		_pruefe(main.duell.phase == Duell.KAMPF and um._karte == schritt[0] and l.size() >= 2, "%s, vorher im Menü: %s, es laufen %d Klänge" % [schritt[0], schritt[1], l.size()])
	print("Umgebung im Spiel: %d Fehler" % _fehler)
	main.beende(1 if _fehler else 0)


func _pruefe(ok: bool, was: String) -> void:
	if not ok:
		_fehler += 1
		print("FEHLER: ", was)
