extends Node
## Bilder jeder Waffe: angelegt und in der Hand des Gegners, dazu Explosion und Haken.
## Godot --path . res://tests/waffen_ansicht.tscn -- <Ordner>

var main: Node3D
var ordner := ""


func _ready() -> void:
	ordner = OS.get_cmdline_user_args()[0]
	main = load("res://main.tscn").instantiate()
	main.fernsteuerung = func(_s: Spieler) -> void: pass
	add_child(main)
	await main.bereit
	main._starte(main.UEBUNG)
	var d: Duell = main.duell
	await get_tree().create_timer(2.8).timeout
	var s := d.spieler[0]
	var g := d.spieler[1]
	for id: String in Werte.WAFFEN:
		s.ruesten(id)
		g.ruesten(id)
		s.will_zielen = true
		await _warte(0.75, s, g)
		_knipse("z_" + id)
		s.will_zielen = false
		s.laden = s.laden_dauer * 0.55 if s.waffe["magazin"] else 0.0
		await _warte(0.06, s, g)
		_knipse("l_" + id)
	s.ruesten("keiler")
	await _warte(0.5, s, g)
	for i in 6:
		if i == 0:
			main.effekte.knall(Vector3(-11, 0.02, 3), Vector3.UP)
		await _warte(0.07 if i < 4 else 0.25, s, g)
		_knipse("x_%d" % i)
	s.haken_erlaubt = true
	s.will_haken = true
	await _warte(0.06, s, g)
	_knipse("y_haken1")
	main.beende()


func _warte(zeit: float, s: Spieler, g: Spieler) -> void:
	while zeit > 0.0:
		zeit -= get_process_delta_time()
		s.ort = Vector3(-11, 0, -4)
		s.yaw = PI
		s.pitch = -0.06
		s.rueck = Vector2.ZERO
		g.ort = Vector3(-11.9, 0, 0.2)
		g.lauf = Vector2.ZERO
		g.leben = 100.0
		main._uebung_ziel = g.ort
		await get_tree().process_frame


func _knipse(n: String) -> void:
	get_viewport().get_texture().get_image().save_jpg(ordner + "/" + n + ".jpg", 0.9)
