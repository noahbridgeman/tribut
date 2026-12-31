extends Node
## Lädt das echte Spiel ohne Bild und kämpft auf jeder Karte ein Stück gegen den Bot, samt Killcam. Prüft, dass Flöße und Logik zusammenpassen.
## Godot --headless --path . res://tests/spiel_karten.tscn [-- <Karte> …]

var main: Node3D


func _ready() -> void:
	main = load("res://main.tscn").instantiate()
	main.fernsteuerung = func(_s: Spieler) -> void: pass
	add_child(main)
	await main.bereit
	var e: Einstellungen = main.einst
	e.bot = "schwer"
	e.regeln = Regeln.new()
	var fehler := 0
	var a := OS.get_cmdline_user_args()
	for id: String in (a if a else Karte.alle()):
		e.karte = id
		main._menueduell()
		while main._laedt:
			await get_tree().process_frame
		main._starte(main.UEBUNG)
		var t := 0.0
		var himmel: bool = main.get_world_3d().environment == main._bild._umwelt  # nicht der einer anderen Karte oder der Figurenhalle
		var film := false
		var schief := 0.0
		while t < 120.0 and not film:
			await get_tree().process_frame
			t += get_process_delta_time()
			film = main._kc
			for q: Array in (main._bild._fahrende if not film else []):  # im Film zeigt das Bild eine frühere Zeit
				var soll: float = main.karte.einheit_x(q[1], main.karte.zeit) - q[2]
				schief = maxf(schief, absf(q[0].position.x - soll))
		for i in 30:
			await get_tree().process_frame
		var gut: bool = himmel and film and schief < 0.03 and main._bild.karte == main.karte and main.duell.karte == main.karte
		fehler += int(not gut)
		print("%s %-10s Killcam %s nach %.0f s, Flöße höchstens %.3f m daneben, eigener Himmel %s" % ["ok   " if gut else "FALSCH", id, film, t, schief, himmel])
	print("OK" if fehler == 0 else "FEHLER: %d" % fehler)
	get_tree().quit(fehler)
