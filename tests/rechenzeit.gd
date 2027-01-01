extends Node
## Was rechnet der Prozessor je Bild? Spielt zu viert gegen Bots und stoppt jeden Abschnitt. Ohne Bild, die Grafikkarte misst tests/kosten.gd.
## Godot --headless --fixed-fps 120 --path . res://tests/rechenzeit.tscn [-- <Karte> …]

func _ready() -> void:
	var main: Node3D = load("res://main.tscn").instantiate()
	main.set_script(load("res://tests/rechenzeit_main.gd"))
	add_child(main)
	await main.bereit
	main.einst.bot = "schwer"
	main.einst.zu_viert = true
	main.einst.regeln = Regeln.new()
	main.fernsteuerung = func(_s: Spieler) -> void: pass
	var a := OS.get_cmdline_user_args()
	for id: String in (a if a else Karte.angebot()):
		main.einst.karte = id
		main._menueduell()
		while main._laedt:
			await get_tree().process_frame
		main._starte(main.UEBUNG)
		main.duell.ziel = 99
		main.duell.helfer.append(0)
		main.bots.append(Bot.new(main.duell, 0, "schwer"))
		main.zeiten = {}
		for i in 120 * 40:
			await get_tree().process_frame
		print(id)
		for t: String in main.TEILE:
			var l: Array = main.zeiten.get(t, [0])
			l.sort()
			var summe := 0.0
			for x: int in l:
				summe += x
			print("  %-26s Mittel %6.3f  99 %% %6.3f  längstes %7.3f ms  (%d)" % [t, summe / l.size() / 1000.0, l[int(l.size() * 0.99)] / 1000.0, l[-1] / 1000.0, l.size()])
	get_tree().quit()
