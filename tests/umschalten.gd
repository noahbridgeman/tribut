extends Node
## Stellt Look und Oberflächen mitten im Spiel um, auf alten und neuen Karten und beim Wechsel dazwischen.
## Mit Ordner und Fenster gibt es Bilder. Godot [--headless] --path . res://tests/umschalten.tscn [-- <Ordner>]

func _ready() -> void:
	var main: Node3D = load("res://main.tscn").instantiate()
	main.fernsteuerung = func(_s: Spieler) -> void: pass
	add_child(main)
	await main.bereit
	var a := OS.get_cmdline_user_args()
	var fehler := 0
	for id: String in ["toskana", "rom", "toskana", "zelle"]:
		main.einst.karte = id
		main._menueduell()
		while main._laedt:
			await get_tree().process_frame
		main._starte(main.UEBUNG)
		for look: int in Guete.LOOKS:
			for stufe: int in [0, 1, 2]:
				main.einst.look = look
				main.einst.grafik["flaechen"] = stufe
				main._wende_an()
				Kartenbild.look_neu()
				for i in 20:
					await get_tree().process_frame
				var b: Node = main._bild
				var gut: bool = Guete.look == look and Guete.wert("flaechen") == stufe and b.karte == main.karte and (not b is Neubild or b._laubstufe == stufe)
				fehler += int(not gut)
				print("%s %s look %d flaechen %d" % ["ok   " if gut else "FALSCH", id, look, stufe])
				if a:
					get_viewport().get_texture().get_image().save_jpg("%s/%s_%d%d.jpg" % [a[0], id, look, stufe], 0.9)
	print("FEHLER: %d" % fehler if fehler else "OK")
	get_tree().quit(mini(fehler, 1))
