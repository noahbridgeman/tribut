extends Node
## Spielt das echte Spiel mit Bild von selbst: jeder Modus auf jeder Karte ein Stück, samt Laden, Serie und Kameraflug am Ende.
## Misst dabei jedes Bild im Kampf. Godot --path . [--disable-vsync] res://tests/spiel_modi.tscn -- <Ordner> [Sekunden je Karte] [Karte …]
## LOOK=<0|1> wählt den Look, WECHSEL=1 schaltet ihn mitten in jeder Karte einmal um

var main: Node3D
var ordner := ""
var je := 8.0
var karten := []
var _t := 0.0
var _letzte := 0
var _zeiten: Array[float] = []
var _lang := 0


func _ready() -> void:
	get_window().unfocusable = true
	var a := OS.get_cmdline_user_args()
	ordner = a[0]
	je = float(a[1]) if a.size() > 1 else je
	karten = Array(a.slice(2)) if a.size() > 2 else Karte.alle()
	main = load("res://main.tscn").instantiate()
	main.fernsteuerung = _lenke
	add_child(main)
	await main.bereit
	print("Fenster %s, Bildschirm %.0f Hz, Art %s" % [DisplayServer.window_get_size(), DisplayServer.screen_get_refresh_rate(), get_window().mode])
	if OS.has_environment("ZEILEN"):  # Auflösung, 0 = voll
		main.schaerfe.stelle(int(OS.get_environment("ZEILEN")), false)
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	var e: Einstellungen = main.einst
	e.bot = "mittel"
	if OS.has_environment("LOOK"):
		e.look = int(OS.get_environment("LOOK"))
		main._wende_an()
	e.regeln = Regeln.new()
	var i := 0
	for id: String in karten:
		e.karte = id
		e.regeln.modus = [Regeln.KLASSISCH, Regeln.REVERSE, Regeln.RANDOM, Regeln.ARENA, Regeln.GUNGAME][i % 5]
		e.regeln.ziel = 25
		var t0 := Time.get_ticks_msec()
		main._menueduell()
		while main._laedt:
			await get_tree().process_frame
		var lade := Time.get_ticks_msec() - t0
		await get_tree().create_timer(1.2).timeout
		_knipse(id + "_menue")
		main._starte(main.UEBUNG)
		_t = 0.0
		_zeiten.clear()
		_lang = 0
		_letzte = 0
		var bild := 0
		var programme := _programme()
		var offen := OS.has_environment("WECHSEL")
		while _t < je:
			await get_tree().process_frame
			if offen and _t > je * 0.5:
				offen = false
				print("   Look umgeschaltet bei %.2f s" % _t)
				e.look = 1 - e.look
				main._wende_an()
			if main.duell.phase == Duell.WAFFENWAHL and main.duell.arena[0] < 0:
				main.duell.waehle_waffe(0, main.duell.freie_waffen(0).size() - 1 if main.duell.waffe_frei(0, main.duell.freie_waffen(0).size() - 1) else 0)
			elif main.duell.phase == Duell.WAHL and main.duell.waehler == 0 and main.duell.uhr < 9.5:
				main._waehle([0, 1, 2].filter(main.duell.waehlbar)[0])
			var jetzt := Time.get_ticks_usec()
			if main.duell.phase != Duell.KAMPF:
				_letzte = 0
				continue
			var dt := (jetzt - _letzte) / 1000.0
			if _letzte:
				_zeiten.append(dt)
				_t += dt / 1000.0
				if dt > 16.7:
					_lang += 1
					print("   %.0f ms bei %.2f s, Phase %d, neu übersetzte Zeichenprogramme: %d" % [dt, _t, main.duell.phase, _programme() - programme])
					var bild_rid := get_viewport().get_viewport_rid()
					print("      %s.%03d Uhr, Skripte %.1f ms, Physik %.1f ms, Zeichnen vorbereiten %.1f + %.1f ms, Grafik %.1f ms, Effekte seit %s ms" % [Time.get_time_string_from_system(), int(fmod(Time.get_unix_time_from_system(), 1.0) * 1000.0), Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0,
						RenderingServer.viewport_get_measured_render_time_cpu(bild_rid), RenderingServer.get_frame_setup_time_cpu(), RenderingServer.viewport_get_measured_render_time_gpu(bild_rid), main.effekte._zeichen_t.filter(func(z: Vector2) -> bool: return z.x < z.y).map(func(z: Vector2) -> int: return int(z.x * 1000))])
				programme = _programme()
			_letzte = jetzt
			if not OS.has_environment("KURZ") and _t > (bild + 0.6) * je / 2.0:
				_knipse("%s_%d" % [id, bild])
				bild += 1
				_letzte = 0
		_zeiten.sort()
		var summe := 0.0
		for z in _zeiten:
			summe += z
		var gpu := 0.0
		for k in 20:
			await get_tree().process_frame
			gpu += RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid()) / 20.0
		print("   Grafik %.1f ms, Bild %s" % [gpu, main.schaerfe.groesse()])
		print("%-10s %-9s geladen in %4d ms, %3.0f Bilder/s, 99 %%: %.1f ms, längstes %.1f ms, über 16,7 ms: %d, Kills %s" % [id, Regeln.MODI[e.regeln.modus], lade, 1000.0 * _zeiten.size() / summe, _zeiten[int(_zeiten.size() * 0.99)], _zeiten[-1], _lang, main.duell.punkte])
		main._menue_zeigen()
		i += 1
	if OS.has_environment("KURZ"):
		main.beende()
		return
	# Serie bis zum Ende, jedes Duell auf einer anderen Karte
	e.karte = karten[0]
	e.regeln.modus = Regeln.KLASSISCH
	e.regeln.ziel = 1
	e.regeln.serie = 3
	e.regeln.wechsel = Regeln.DUELL
	main._starte(main.UEBUNG)
	var orte := []
	for n in 3:
		while main.duell.phase != Duell.KAMPF:
			await get_tree().process_frame
		orte.append(main.karte.id)
		main.duell.spieler[1].ort = main.duell.spieler[1].ort
		main.duell.verletze(main.duell.spieler[1], 500.0)
		if main.duell.phase == Duell.KAMPF:
			main.duell.zaehle_tod(1)
		if main.duell.serie_vorbei():
			break
		await _takt("Ende von Duell %d" % (n + 1), 6.2)
		_knipse("serie_%d" % n)
		main.menue.nochmal.emit()
	await _takt("Serienende", 5.0)
	_knipse("serie_flug")
	await _takt("Kameraflug", 3.4)
	_knipse("serie_ende")
	print("Serie auf ", orte, ", Flug ", main._flug >= 0.0, ", Menü ", main.menue.visible)
	main.menue.nochmal.emit()
	await get_tree().create_timer(4.0).timeout
	print("Revanche läuft: Phase ", main.duell.phase, " auf ", main.karte.id, ", Bild ", main._bild.karte.id, " sichtbar ", main._bild.is_inside_tree())
	main.beende()


## Killcam, Blende und Kameraflug dürfen nicht stocken
func _takt(was: String, dauer: float) -> void:
	var vorher := _programme()
	var zeiten := []
	var alt := Time.get_ticks_usec()
	while dauer > 0.0:
		await get_tree().process_frame
		var jetzt := Time.get_ticks_usec()
		zeiten.append((jetzt - alt) / 1000.0)
		dauer -= zeiten[-1] / 1000.0
		if zeiten[-1] > 40.0:
			print("   %.0f ms, noch %.2f s, Killcam %s, Flug %.2f s, Skripte %.1f ms, Grafik %.1f ms" % [zeiten[-1], dauer, main._kc, main._flug, Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())])
		alt = jetzt
	zeiten.sort()
	print("%s auf %s: Mitte %.1f ms, 99 %%: %.1f ms, längstes %.1f ms, neu übersetzte Zeichenprogramme: %d" % [was, main.karte.id, zeiten[zeiten.size() / 2], zeiten[int(zeiten.size() * 0.99)], zeiten[-1], _programme() - vorher])


## So viele Zeichenprogramme hat Godot bisher übersetzt. Im Kampf darf keines dazukommen.
func _programme() -> int:
	var n := 0
	for w: int in [RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_CANVAS, RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_MESH, RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SURFACE, RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW]:
		n += RenderingServer.get_rendering_info(w)
	return n


func _knipse(n: String) -> void:
	get_viewport().get_texture().get_image().save_jpg(ordner + "/" + n + ".jpg", 0.85)


var _bot: Bot

## Der eigene Spieler wird von einem Bot gelenkt
func _lenke(_s: Spieler) -> void:
	if _bot == null or _bot.d != main.duell:
		_bot = Bot.new(main.duell, 0, "mittel")
	_bot.denke(get_process_delta_time())
