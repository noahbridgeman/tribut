extends Node
## Spielt die Übung von selbst und misst jedes Bild. Optional mit Bildern in einen Ordner:
## Godot --path . res://tests/messen.tscn -- <Sekunden> [Ordner]    KARTE=<Kennung> davor wählt die Karte,
## STUFE=<sparsam|mittel|hoch|ultra> die Grafikstufe, OHNE=<figuren,sicht,effekte,anzeige> lässt etwas davon weg, um seine Kosten zu sehen

var main: Node3D
var dauer := 25.0
var ordner := ""
var zeiten: Array[float] = []
var gpu: Array[float] = []
var _letzte := 0
var _t := 0.0
var _bild := 0
var _dreh := 0.0


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0:
		dauer = float(a[0])
	if a.size() > 1:
		ordner = a[1]
	main = load("res://main.tscn").instantiate()
	main.fernsteuerung = _lenke
	add_child(main)
	await main.bereit
	if ordner:
		await get_tree().create_timer(0.6).timeout
		_knipse("menue")
	print("Laden bis Menü in ms: ", Time.get_ticks_msec())
	if OS.get_environment("KARTE"):
		main.einst.karte = OS.get_environment("KARTE")
	if OS.get_environment("STUFE"):
		main.einst.grafik = Guete.VORLAGEN[OS.get_environment("STUFE")][1].duplicate()
		Guete.stelle(main.einst.grafik, get_viewport())
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	main._starte(main.UEBUNG)
	main.duell.ziel = 99
	for teil: String in OS.get_environment("OHNE").split(",", false):
		if teil == "anzeige":
			main.anzeige.hide()
			continue
		var wo: Array = main.figuren if teil == "figuren" else [main.get(teil)]
		for n: Node in wo:  # auf keiner Ebene, denn sichtbar schaltet das Spiel sie selbst
			for g: VisualInstance3D in n.find_children("*", "GeometryInstance3D", true, false):
				g.layers = 0
	await get_tree().create_timer(0.5).timeout
	_letzte = Time.get_ticks_usec()


func _knipse(n: String) -> void:
	get_viewport().get_texture().get_image().save_jpg(ordner + "/" + n + ".jpg", 0.9)


func _lenke(s: Spieler) -> void:
	var g: Spieler = main.duell.spieler[1]
	var z := (g.ort + Vector3(0, 1.2, 0)) - s.auge()
	var sieht: bool = main.karte.frei(s.auge(), g.ort + Vector3(0, 1.3, 0)) and g.lebt
	if sieht:
		s.yaw = rotate_toward(s.yaw, atan2(-z.x, -z.z), 0.09)
		s.pitch = move_toward(s.pitch, atan2(z.y, Vector2(z.x, z.z).length()) - s.rueck.x, 0.05)
	else:
		_dreh = z.x
		s.yaw = rotate_toward(s.yaw, atan2(-z.x, -z.z) + sin(_t * 0.9) * 0.9, 0.05)
		s.pitch = move_toward(s.pitch, 0.0, 0.03)
	# alle Waffen der Reihe nach, jede zwei Sekunden
	var alle: Array = Werte.WAFFEN.keys()
	var id: String = alle[int(_t / 2.0) % alle.size()]
	if s.waffe["id"] != id:
		s.ruesten(id)
	s.will_haken = fmod(_t, 3.0) < 0.2
	s.will_werfen = fmod(_t, 2.0) > 1.2
	s.will_rauch = fmod(_t, 6.0) > 5.6
	s.lauf = Vector2(sin(_t * 1.7) * 0.8, 1.0 if z.length() > 7.0 else 0.0)
	s.will_sprint = not sieht
	s.will_zielen = sieht and fmod(_t, 6.0) > 2.5
	s.will_feuern = (s.waffe["auto"] or fmod(_t, 0.3) < 0.15)
	s.will_springen = fmod(_t, 5.0) < 0.1
	s.will_ducken = fmod(_t, 7.0) < 0.6


func _process(dt: float) -> void:
	if _letzte == 0:
		return
	var jetzt := Time.get_ticks_usec()
	zeiten.append((jetzt - _letzte) / 1000.0)
	_letzte = jetzt
	gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid()))
	if zeiten[-1] > 15.0 and zeiten.size() > 1:
		print("langes Bild %.1f ms bei %.2f s: Phase %d Uhr %.2f, %s" % [zeiten[-1], _t, main.duell.phase, main.duell.uhr, main.duell.spieler[0].waffe["id"]])
	_t += dt
	if main.duell.phase == Duell.WAHL and main.duell.uhr < 8.0:
		main._waehle(randi() % 3)
	if ordner and int(_t / 1.3) > _bild:
		_bild = int(_t / 1.3)
		_knipse("s%02d" % _bild)
		_letzte = Time.get_ticks_usec()
	if _t > dauer:
		set_process(false)
		zeiten.pop_front()
		var s := zeiten.duplicate()
		s.sort()
		var summe := 0.0
		for z in zeiten:
			summe += z
		print("Bilder: %d  Mittel: %.0f/s  Median %.2f ms  99 %%: %.2f ms  längstes %.2f ms" % [s.size(), 1000.0 * s.size() / summe, s[s.size() / 2], s[int(s.size() * 0.99)], s[-1]])
		gpu.sort()
		print("Grafikkarte: Median %.2f ms  99 %%: %.2f ms" % [gpu[gpu.size() / 2], gpu[int(gpu.size() * 0.99)]])
		print("über 16,7 ms: %d  über 33 ms: %d" % [s.filter(func(x: float) -> bool: return x > 17.5).size(), s.filter(func(x: float) -> bool: return x > 33.4).size()])
		print("Fenster: ", get_window().size, "  Aufrufe: ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
		print("Kills: ", main.duell.punkte, "  Schüsse: ", main.duell.spieler[0].schuesse)
		main.beende()
