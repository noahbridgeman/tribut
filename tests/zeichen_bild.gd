extends Node
## Bild der Markierungen vor einer echten Karte.
## Godot --resolution 1280x720 --path . res://tests/zeichen_bild.tscn -- <Ordner> [Karte]


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var main: Node3D = load("res://main.tscn").instantiate()
	main.fernsteuerung = func(_s: Spieler) -> void: pass
	add_child(main)
	await main.bereit
	main.einst.karte = a[1] if a.size() > 1 else "toskana"
	main.einst.bot = "ziel"
	main.einst.zu_viert = false
	main._starte(main.UEBUNG)
	while main.duell.phase != Duell.KAMPF:
		await get_tree().process_frame
	var d: Duell = main.duell
	var s := d.spieler[0]
	main.set_process(false)
	var weit := 0.0
	for i in 32:  # dorthin schauen, wo es am weitesten ist
		var w: float = d.karte.strahl(s.auge(), Vector3(-sin(i * TAU / 32), -0.02, -cos(i * TAU / 32)), 60.0)["t"]
		if w > weit:
			weit = w
			s.yaw = i * TAU / 32
	s.pitch = -0.04
	main._namen[1] = "Noah"
	var g := d.spieler[1]
	g.ort = s.ort + s.blick() * minf(9.0, weit - 1.0)
	g.ort.y = s.ort.y
	g.yaw = s.yaw + PI
	main.figuren[1].visible = true
	main.figuren[1].zeige(g, 0.016)
	main.sicht.zeige(s, 0.016, Vector2.ZERO)
	main.anzeige.text("")
	main._markiere(s, true)
	main.anzeige.markiere(1, s.auge() + Vector3(s.blick().x, -0.1, s.blick().z).rotated(Vector3.UP, 0.45) * 8.0, false, "Noah")
	s.yaw += 0.2
	main.sicht.zeige(s, 0.016, Vector2.ZERO)
	for nr: int in main.anzeige.zeichen:  # eingeblendet und noch lange da
		main.anzeige.zeichen[nr][2] = Werte.ZEICHEN_DAUER - 0.7
	main.anzeige.set_process(false)
	main.anzeige.queue_redraw()
	for i in 4:
		await get_tree().process_frame
	RenderingServer.force_draw(false)
	get_window().get_texture().get_image().save_jpg(a[0] + "/zeichen.jpg", 0.9)
	get_tree().quit()
