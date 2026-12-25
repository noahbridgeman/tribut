extends Node
## Das Gladiatorenschild im echten Spiel: Schuss prallt ab, Stoß, Killcam durch die Augen des Schildträgers, Waffenwahl und Waffenseite.
## Godot --path . res://tests/schild_spiel.tscn -- <Ordner>    WAFFE=karpfen davor zeigt dasselbe mit der Bratpfanne

var main: Node3D
var ordner := ""
var waffe := OS.get_environment("WAFFE") if OS.has_environment("WAFFE") else "igel"


func _ready() -> void:
	get_window().unfocusable = true
	ordner = OS.get_cmdline_user_args()[0]
	main = load("res://main.tscn").instantiate()
	main.fernsteuerung = func(_s: Spieler) -> void: pass
	add_child(main)
	await main.bereit
	main.einst.bot = "ziel"
	main.menue.waffen(main.menue.haupt)
	await _warte(0.4)
	_knipse("seite_waffen")
	main._starte(main.UEBUNG)
	var d: Duell = main.duell
	await _warte(3.2)
	var s := d.spieler[0]
	var g := d.spieler[1]
	s.ruesten("wolf")
	g.ruesten(waffe)
	g.will_zielen = waffe != "igel"  # die Pfanne deckt nur mit Rechtsklick
	await _stelle(0.6, 5.0)
	s.will_feuern = true
	await _stelle(0.3, 5.0)
	_knipse("abgeprallt")
	var heil := g.leben == 100.0
	s.will_feuern = false
	s.ruesten(waffe)
	await _stelle(0.7, 5.0)
	_knipse("hand")
	s.will_zielen = true
	await _stelle(0.6, 5.0)
	_knipse("hand_deckt")
	s.will_zielen = false
	s.ruesten("wolf")
	g.will_zielen = false
	await _stelle(0.3, 1.9)
	for i in 2:
		g.will_feuern = true
		await _stelle(0.12, 1.9)
		_knipse("stoss%d" % i)
		g.will_feuern = false
		await _stelle(1.0, 1.9)
	var t := 0.0
	while not main._kc and t < 4.0:
		t += get_process_delta_time()
		await get_tree().process_frame
	var film: bool = main._kc
	await _warte(0.5)
	_knipse("killcam1")
	await _warte(0.75)
	_knipse("killcam2")
	main.waffenwahl.zeige(d, 0, "Bot")
	await _warte(0.4)
	_knipse("waffenwahl")
	print("Schüsse abgeprallt: %s, tot nach zwei Stößen: %s, Killcam: %s" % [heil, d.punkte[1] == 1, film])
	main.beende(0 if heil and d.punkte[1] == 1 and film else 1)


func _warte(zeit: float) -> void:
	await get_tree().create_timer(zeit).timeout


func _stelle(zeit: float, weit: float) -> void:
	var d: Duell = main.duell
	while zeit > 0.0 and d.spieler[0].lebt:
		zeit -= get_process_delta_time()
		for s in d.spieler:
			s.lauf = Vector2.ZERO
			s.ort = Vector3(-11, 0, -4 + weit * s.nr)
			s.yaw = 0.0 if s.nr else PI
			s.pitch = -0.08
			s.rueck = Vector2.ZERO
		main._uebung_ziel = d.spieler[1].ort
		await get_tree().process_frame


func _knipse(n: String) -> void:
	get_viewport().get_texture().get_image().save_jpg(ordner + "/" + n + ".jpg", 0.9)
