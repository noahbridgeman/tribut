extends Node
## Bilder der Übersicht über dem laufenden Spiel, mit ausgedachten Zahlen.
## Godot --resolution 1280x720 --path . --fixed-fps 60 res://tests/tafel_bild.tscn -- <Ordner> [Karte] [nur dieses Bild]

const FAELLE := {"team": [Regeln.KLASSISCH, true, 0], "duell": [Regeln.ARENA, false, 1], "gungame": [Regeln.GUNGAME, true, 0], "belagerung": [Regeln.BELAGERUNG, false, 0]}

var main: Node3D


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	main = load("res://main.tscn").instantiate()
	main.fernsteuerung = func(s: Spieler) -> void: s.leben = s.max_leben
	add_child(main)
	await main.bereit
	RenderingServer.render_loop_enabled = false  # nur mit --fixed-fps, sonst zählt die Zeit falsch
	main.einst.name = "Noah"
	main.einst.karte = a[1] if a.size() > 1 else "toskana"
	main.einst.bot = "leicht"
	for n: String in FAELLE:
		if a.size() > 2 and a[2] != n:
			continue
		main.einst.regeln.modus = FAELLE[n][0]
		main.einst.zu_viert = FAELLE[n][1]
		main.einst.regeln.flagge = FAELLE[n][2]
		main.einst.regeln.ziel = 5
		main._starte(main.UEBUNG)
		var d: Duell = main.duell
		while d.phase != Duell.KAMPF:
			if d.phase == Duell.WAFFENWAHL and d.arena[0] < 0:
				d.waehle_waffe(0, 0)
			await get_tree().process_frame
		for i in 60:
			await get_tree().process_frame
		var z := [[7, 4, 812, 61, 24, 5], [5, 6, 655, 70, 21, 3], [4, 5, 498, 55, 15, 1], [6, 4, 702, 64, 22, 4]]
		for s in d.spieler:
			var w: Array = z[s.nr % 4]
			s.kills = w[0]
			s.tode = w[1]
			s.schaden = w[2]
			s.schuesse = w[3]
			s.treffer = w[4]
			s.koepfe = w[5]
			s.flaggen = w[5] / 2
		d.punkte = [3, 2]
		_halte(true)
		await _bild(a[0] + "/tafel_%s.jpg" % n)
		_halte(false)
	get_tree().quit()


func _halte(unten: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = KEY_TAB
	e.pressed = unten
	Input.parse_input_event(e)
	Input.flush_buffered_events()


func _bild(datei: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_window().get_texture().get_image().save_jpg(datei, 0.9)
	RenderingServer.render_loop_enabled = false
