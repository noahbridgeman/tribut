extends SceneTree
## Spielt mit einem nachgemachten Controller: Sticks, Knöpfe, Umschalten, Auswahl zwischen den Runden, Umbelegen, Pause.
## HOME=<leerer Ordner> Godot --headless --path . -s tests/test_controller.gd

const NR := 0
var fehler := 0


func soll(ok: bool, was: String) -> void:
	if not ok:
		fehler += 1
	print("ok      " if ok else "FEHLER: ", was)


func _init() -> void:
	_los.call_deferred()


func _achse(a: JoyAxis, w: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.device = NR
	e.axis = a
	e.axis_value = w
	Input.parse_input_event(e)
	Input.flush_buffered_events()


func _knopf(k: JoyButton, an: bool) -> void:
	var e := InputEventJoypadButton.new()
	e.device = NR
	e.button_index = k
	e.pressed = an
	Input.parse_input_event(e)
	Input.flush_buffered_events()


func _tippe(k: JoyButton) -> void:
	_knopf(k, true)
	await _bilder(2)
	_knopf(k, false)
	await _bilder(2)


func _bilder(n: int) -> void:
	for i in n:
		await process_frame


func _warte(d: Callable, sekunden: float) -> bool:
	var bis := Time.get_ticks_msec() + sekunden * 1000.0
	while Time.get_ticks_msec() < bis:
		if d.call():
			return true
		await process_frame
	return false


func _los() -> void:
	await process_frame
	_rechnen()
	await _spiel()
	print("FEHLER" if fehler else "OK")
	quit(mini(fehler, 1))


func _rechnen() -> void:
	soll(Controller.stick(Vector2(0.1, 0.05), 0.2) == Vector2.ZERO, "Ruhezone")
	soll(absf(Controller.stick(Vector2(0.0, 1.0), 0.2).length() - 1.0) < 0.001, "voller Ausschlag ist 1")
	var felder: Array[Rect2] = []
	for i in 3:
		felder.append(Rect2(i * 100, 0, 80, 100))
	var frei: Array[bool] = [true, false, true]
	soll(Controller.naechstes(felder, frei, -1, Vector2i.ZERO) == 0, "Auswahl beginnt beim ersten freien Feld")
	soll(Controller.naechstes(felder, frei, 0, Vector2i.RIGHT) == 2, "gesperrtes Feld wird übersprungen")
	soll(Controller.naechstes(felder, frei, 2, Vector2i.RIGHT) == 2, "am Rand bleibt die Auswahl stehen")
	soll(Controller.ist_playstation("PS5 Controller") and Controller.ist_playstation("DualSense Wireless Controller") and not Controller.ist_playstation("Xbox Wireless Controller"), "Name des Controllers erkannt")
	var alle := Waffenwahl.new()
	alle.set_anchors_preset(Control.PRESET_TOP_LEFT)
	alle.size = Vector2(1280, 720)
	felder.clear()
	frei.clear()
	for i in Werte.WAFFEN.size():
		felder.append(alle._feld(i))
		frei.append(true)
	var erreicht := {0: true}
	var offen := [0]
	while offen:
		var i: int = offen.pop_back()
		for r: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var j := Controller.naechstes(felder, frei, i, r)
			if not erreicht.has(j):
				erreicht[j] = true
				offen.append(j)
	soll(erreicht.size() == Werte.WAFFEN.size(), "alle %d Waffen erreichbar" % Werte.WAFFEN.size())
	alle.free()


func _spiel() -> void:
	var m: Node = load("res://main.tscn").instantiate()
	root.add_child(m)
	await m.bereit
	m.einst.bot = "ziel"
	m.einst.regeln = Regeln.new()
	m._starte(m.UEBUNG)
	soll(await _warte(func() -> bool: return m.duell.phase == Duell.KAMPF, 60.0), "Kampf beginnt")
	var s: Spieler = m.duell.spieler[0]
	soll(m.anzeige.tasten["haken"] == "E", "erst gilt die Tastatur")
	_achse(JOY_AXIS_LEFT_Y, -1.0)
	await _bilder(3)
	soll(m.pad.an and m.anzeige.tasten["haken"] == "LB", "Controller übernimmt, Anzeige zeigt seine Knöpfe")
	soll(s.lauf.y > 0.99, "linker Stick läuft")
	await _tippe(JOY_BUTTON_LEFT_STICK)
	soll(s.will_sprint, "Sprint bleibt nach dem Eindrücken an")
	await _tippe(JOY_BUTTON_B)
	soll(s.will_ducken and not s.will_sprint, "Ducken schaltet um")
	await _tippe(JOY_BUTTON_A)
	soll(not s.will_ducken, "Springen richtet auf")
	_achse(JOY_AXIS_LEFT_Y, 0.0)
	await _bilder(2)
	soll(s.lauf == Vector2.ZERO, "losgelassen steht er")
	var yaw := s.yaw
	_achse(JOY_AXIS_RIGHT_X, 1.0)
	await _warte(func() -> bool: return wrapf(yaw - s.yaw, -PI, PI) > 0.2, 2.0)
	_achse(JOY_AXIS_RIGHT_X, 0.0)
	soll(wrapf(yaw - s.yaw, -PI, PI) > 0.2, "rechter Stick dreht nach rechts")
	var pitch := s.pitch
	_achse(JOY_AXIS_RIGHT_Y, -1.0)
	await _warte(func() -> bool: return s.pitch > pitch + 0.1, 2.0)
	_achse(JOY_AXIS_RIGHT_Y, 0.0)
	soll(s.pitch > pitch + 0.1, "Stick nach oben schaut nach oben")
	var schuesse := s.munition
	_achse(JOY_AXIS_TRIGGER_RIGHT, 1.0)
	await _warte(func() -> bool: return s.munition < schuesse, 2.0)
	_achse(JOY_AXIS_TRIGGER_RIGHT, 0.0)
	soll(s.munition < schuesse, "rechte hintere Taste schießt")
	_achse(JOY_AXIS_TRIGGER_LEFT, 1.0)
	await _bilder(2)
	soll(s.will_zielen, "linke hintere Taste zielt")
	_achse(JOY_AXIS_TRIGGER_LEFT, 0.0)
	_knopf(JOY_BUTTON_RIGHT_SHOULDER, true)
	await _bilder(3)
	soll(s.holt_aus == Werte.GRANATE and s.granaten == 1, "Granate wird gehalten")
	_knopf(JOY_BUTTON_RIGHT_SHOULDER, false)
	await _bilder(3)
	soll(s.granaten == 0, "und beim Loslassen geworfen")
	var waffe: String = s.waffe["id"]
	await _tippe(JOY_BUTTON_DPAD_RIGHT)
	soll(s.waffe["id"] != waffe, "Steuerkreuz wechselt beim Übungsziel die Waffe")
	await _tippe(JOY_BUTTON_START)
	soll(m.pausiert, "Start hält an")
	await _tippe(JOY_BUTTON_START)
	soll(not m.pausiert, "Start spielt weiter")
	# Umbelegen in der Pause
	await _tippe(JOY_BUTTON_START)
	var e: RefCounted = m.einst
	m.menue.controller(m.menue.haupt)
	var klick := func(aktion: String) -> void:
		var n: Array = Controller.NAMEN[e.knoepfe[aktion]]
		for b: Button in m.menue._seite.find_children("*", "Button", true, false):
			if b.text == "%s / %s" % n:
				b.pressed.emit()
	klick.call("haken")
	await _tippe(JOY_BUTTON_X)
	soll(e.knoepfe["haken"] == JOY_BUTTON_X and e.knoepfe["laden"] == JOY_BUTTON_LEFT_SHOULDER, "belegter Knopf tauscht")
	soll(m.anzeige.tasten["haken"] == "X", "Anzeige zeigt den neuen Knopf")
	klick.call("springen")
	_achse(JOY_AXIS_TRIGGER_RIGHT, 1.0)
	await _bilder(2)
	_achse(JOY_AXIS_TRIGGER_RIGHT, 0.0)
	await _bilder(2)
	soll(e.knoepfe["springen"] == Controller.RT and e.knoepfe["feuern"] == JOY_BUTTON_A, "hintere Taste und Knopf tauschen")
	klick.call("rauch")
	await _tippe(JOY_BUTTON_START)
	soll(e.knoepfe["rauch"] == JOY_BUTTON_Y and m.pausiert, "Start bricht nur das Belegen ab")
	e.speichere()
	var neu: RefCounted = load("res://oberflaeche/einstellungen.gd").new()
	neu.lade()
	soll(neu.knoepfe == e.knoepfe, "Belegung wird gespeichert")
	await _tippe(JOY_BUTTON_START)
	s.munition = 5
	_knopf(JOY_BUTTON_A, true)
	await _bilder(2)
	soll(s.will_feuern and not s.will_springen, "neue Belegung gilt im Kampf")
	_knopf(JOY_BUTTON_A, false)
	_achse(JOY_AXIS_TRIGGER_RIGHT, 1.0)
	await _bilder(2)
	soll(s.will_springen, "Springen auf der hinteren Taste")
	_achse(JOY_AXIS_TRIGGER_RIGHT, 0.0)
	await _bilder(2)
	# tribut-Wahl
	s.leben = 100.0
	m.duell.verletze(m.duell.spieler[1], 999.0)
	soll(await _warte(func() -> bool: return m.wahl.visible, 5.0), "tribut-Wahl erscheint")
	await _tippe(JOY_BUTTON_A)
	soll(m.duell.phase == Duell.WAHL, "zu früh gedrückt wählt nicht")
	soll(await _warte(func() -> bool: return m.wahl.auswahl == 0, 5.0), "erste Karte ist angesteuert")
	await _tippe(JOY_BUTTON_DPAD_RIGHT)
	soll(m.wahl.auswahl == 1, "Steuerkreuz geht genau eine Karte weiter")
	_achse(JOY_AXIS_LEFT_X, 1.0)
	await _bilder(3)
	_achse(JOY_AXIS_LEFT_X, 0.0)
	await _bilder(2)
	soll(m.wahl.auswahl == 2, "der Stick auch")
	await _tippe(JOY_BUTTON_A)
	soll(m.duell.reihe == 2 and m.duell.phase == Duell.ENTHUELLT, "Bestätigen wählt")
	# Controller geht aus
	soll(await _warte(func() -> bool: return m.duell.phase == Duell.KAMPF, 20.0), "nächste Runde")
	m._controller_da(NR, false)
	soll(m.pausiert and not m.pad.an and m.anzeige.tasten["haken"] == "E", "ohne Controller hält das Spiel an")
	m._pausiere(false)
	# Arena
	m.einst.regeln.modus = Regeln.ARENA
	m._starte(m.UEBUNG)
	soll(await _warte(func() -> bool: return m.waffenwahl.visible, 60.0), "Waffenwahl erscheint")
	_achse(JOY_AXIS_LEFT_X, 0.0)
	await _tippe(JOY_BUTTON_DPAD_RIGHT)
	soll(await _warte(func() -> bool: return m.waffenwahl.auswahl >= 0, 3.0), "eine Waffe ist angesteuert")
	await _tippe(JOY_BUTTON_DPAD_DOWN)
	var i: int = m.waffenwahl.auswahl
	soll(i >= 5 and i < 10, "Steuerkreuz geht in die zweite Reihe")
	await _tippe(JOY_BUTTON_A)
	soll(m.duell.arena[0] == i or m.duell.phase != Duell.WAFFENWAHL, "Waffe gewählt")
	# Beide wählen eine Karte
	m.einst.karte = "wahl"
	m._starte(m.UEBUNG)
	soll(await _warte(func() -> bool: return m.kartenwahl.visible and m.kartenwahl.auswahl == 0, 20.0), "erste Karte ist angesteuert")
	await _tippe(JOY_BUTTON_DPAD_RIGHT)
	await _tippe(JOY_BUTTON_A)
	soll(m.kartenwahl.fertig == m.kartenwahl._karten[1], "Karte gewählt")
	m.queue_free()
	await _bilder(3)
