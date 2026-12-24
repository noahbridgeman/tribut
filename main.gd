extends Node3D
## Setzt alles zusammen: Regeln (Duell), Netz, Grafik, Ton und Menüs.

enum { MENUE, UEBUNG, ONLINE }

const MAUS := 0.0022  # Bogenmaß je Mauseinheit bei Empfindlichkeit 1
const FARBE := [Color("3f7fd0"), Color("e07a2c")]  # Gastgeber, Gast
const SENDETAKT := 1.0 / 60.0

var einst := Einstellungen.new()
var karte: Karte
var duell: Duell
var modus := MENUE
var ich := 0
var pausiert := false
## Für Messungen und Tests: ersetzt Maus und Tastatur
var fernsteuerung := Callable()

var sicht := Sicht.new()
var effekte := Effekte.new()
var figuren: Array[Figur] = []
var anzeige := Anzeige.new()
var menue: Menue
var _gleiter := Gleiter.new()
var _maus := Vector2.ZERO
var _maus_neu := 0
var _takt := 0.0
var _zeitlupe := 0.0
var _zersprungen := -1
var _uebung_ziel := Vector3.ZERO
var _uebung_t := 0.0
var _speichern := 0.0
var _gegner := "Übung"
var _revanche := [false, false]
var _rundflug := 0.0
var _decke := ColorRect.new()
var _letzter_kopf := false
var _countdown := 0


func _ready() -> void:
	get_tree().auto_accept_quit = false
	einst.lade()
	karte = Karte.lade("rom")
	Forum.licht(self)
	add_child(Forum.new(karte))
	add_child(effekte)
	add_child(sicht)
	for f: Color in FARBE:
		var g := Figur.new(f)
		add_child(g)
		figuren.append(g)
	var ebene := CanvasLayer.new()
	add_child(ebene)
	ebene.add_child(anzeige)
	menue = Menue.new(einst)
	ebene.add_child(menue)
	_decke.color = Color("eee1ca")
	_decke.set_anchors_preset(Control.PRESET_FULL_RECT)
	ebene.add_child(_decke)
	_verbinde_signale()
	_wende_an()
	duell = Duell.new(karte)
	await _waerme_auf()
	_decke.queue_free()
	_menue_zeigen()
	bereit.emit()


signal bereit


## Zeichnet alles einmal hinter der Ladedecke, damit im Kampf nichts zum ersten Mal erscheint.
func _waerme_auf() -> void:
	var l := Label.new()
	l.text = "tribut"
	l.add_theme_font_override("font", Anzeige.schrift(0.35))
	l.add_theme_font_size_override("font_size", 70)
	l.add_theme_color_override("font_color", Menue.ROT)
	l.set_anchors_preset(Control.PRESET_FULL_RECT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_decke.add_child(l)
	var s := Spieler.new(0)
	s.neu(Vector3(-11, 0, -4), PI)
	anzeige.spieler = s
	anzeige.text("Kill", "0123456789 : / %")
	anzeige.getroffen_marke(true)
	anzeige.kill_marke(true)
	anzeige.wunde(30, Vector3.FORWARD)
	for i in 24:
		s.yaw = PI + i * TAU / 24.0
		var o := s.auge()
		var d := s.blick()
		for k in 2:
			figuren[k].visible = true
			var g := Spieler.new(k)
			g.neu(o + d * 2.5 + Vector3(k - 0.5, -1.6, 0), 0.0)
			figuren[k].zeige(g, 0.016)
		sicht.schuss()
		sicht.zeige(s, 0.016, Vector2.ZERO)
		var p := o + d * 2.0
		effekte.spur(o + d, o + d * 6.0)
		effekte.einschlag(p, -d)
		effekte.blut(p, -d)
		effekte.leuchte(i % 2, p)
		effekte.huelse(p, sicht.basis, Vector3.ZERO)
		if i % 8 == 0:
			var t := Spieler.new(1)
			t.neu(p - Vector3(0, 1.4, 0), 0.0)
			effekte.zerspringe(t)
		await get_tree().process_frame
	effekte.raeume_auf()
	anzeige.leere()
	anzeige.spieler = null


func _verbinde_signale() -> void:
	menue.ueben.connect(func() -> void: _starte(UEBUNG))
	menue.eroeffnen.connect(func() -> void:
		_netz_vorbereiten()
		menue.warten("Einen Moment …")
		Netz.eroeffnen())
	menue.beitreten.connect(func(c: String) -> void:
		_netz_vorbereiten()
		menue.warten("Verbinde …")
		Netz.beitreten(c))
	menue.weiter.connect(func() -> void: _pausiere(false))
	menue.zum_menue.connect(func() -> void:
		Netz.trennen()
		_menue_zeigen())
	menue.beenden.connect(beende)
	menue.nochmal.connect(_revanche_wunsch)
	menue.geaendert.connect(func() -> void:
		_wende_an()
		_speichern = 0.5)
	Netz.code_da.connect(func(c: String, w: bool) -> void: menue.zeige_code(c, w))
	Netz.verbunden.connect(func(n: String) -> void:
		_gegner = n
		_starte(ONLINE))
	Netz.getrennt.connect(func(g: String) -> void:
		_menue_zeigen()
		menue.online(g))
	Netz.stand_da.connect(func(w: PackedFloat64Array) -> void: _gleiter.dazu(w, _jetzt()))
	Netz.schuss_da.connect(_fremder_schuss)
	Netz.schaden_da.connect(_schaden_kommt)
	Netz.tod_da.connect(func(r: int) -> void:
		if modus == ONLINE and r == duell.runde and duell.phase == Duell.KAMPF:
			_gegner_zerspringt()
			duell.zaehle_tod(1))
	Netz.phase_da.connect(_phase_kommt)
	Netz.revanche_da.connect(func() -> void:
		_revanche[1 - ich] = true
		menue.melde("%s will eine Revanche." % _gegner)
		_revanche_pruefen())


static func _jetzt() -> float:
	return Time.get_ticks_usec() / 1e6


func _netz_vorbereiten() -> void:
	Netz.mein_name = einst.name
	Netz.vermittler = einst.vermittler


func _wende_an() -> void:
	sicht.sichtfeld = einst.sichtfeld
	Ton.lautstaerke(einst.laut)


func _menue_zeigen() -> void:
	modus = MENUE
	pausiert = false
	duell = Duell.new(karte)
	anzeige.spieler = null
	anzeige.leere()
	effekte.raeume_auf()
	sicht.modell.visible = false
	for i in 2:
		figuren[i].visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	menue.haupt()


func _starte(m: int) -> void:
	modus = m
	pausiert = false
	ich = 0 if m == UEBUNG or Netz.gastgeber else 1
	if m == UEBUNG:
		_gegner = "Übung"
	duell = Duell.new(karte)
	duell.fuehrt = ich == 0
	duell.spieler[1 - ich].fern = m == ONLINE
	_gleiter.leere()
	_revanche = [false, false]
	duell.phase_neu.connect(_phase)
	duell.schuss.connect(_schuss)
	duell.treffer.connect(_treffer)
	duell.tod.connect(_tod)
	duell.laedt.connect(func(nr: int) -> void: _ton(nr, "laden", 0.7))
	duell.leer.connect(func(nr: int) -> void: _ton(nr, "leer", 0.7))
	duell.landung.connect(func(nr: int, w: float) -> void: _ton(nr, "landung", clampf(w / 9.0, 0.25, 0.9)))
	duell.schritt.connect(func(nr: int) -> void: _ton(nr, "schritt", 0.35))
	duell.rutscht.connect(func(nr: int) -> void: _ton(nr, "rutschen", 0.6))
	anzeige.spieler = duell.spieler[ich]
	anzeige.leere()
	sicht.modell.visible = true
	menue.hide()
	_fange_maus()
	if m == ONLINE:
		anzeige.text("Verbunden", _gegner, 1.6)
	if duell.fuehrt:
		duell.beginne()


func _fange_maus() -> void:
	if fernsteuerung.is_valid():
		return
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_maus_neu = 2


func _pausiere(an: bool) -> void:
	pausiert = an
	if an:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		menue.pause(modus == ONLINE)
	else:
		menue.hide()
		_fange_maus()


## Geordnet schließen: Netz trennen, Ton ausklingen lassen, dann erst beenden.
func beende(code := 0) -> void:
	if _speichern > 0.0:
		einst.speichere()
	set_process(false)
	Netz.trennen()
	Ton.beende()
	await get_tree().create_timer(0.25).timeout
	get_tree().quit(code)


func _notification(was: int) -> void:
	if was == NOTIFICATION_WM_CLOSE_REQUEST:
		beende()
	if was == NOTIFICATION_APPLICATION_FOCUS_OUT and duell and modus != MENUE and not pausiert and not menue.visible and not fernsteuerung.is_valid():
		_pausiere(true)


func _unhandled_input(e: InputEvent) -> void:
	if modus == MENUE:
		return
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var r: Vector2 = e.screen_relative
		if _maus_neu > 0:  # die ersten Ereignisse nach dem Einfangen können riesig sein
			_maus_neu -= 1
			return
		if r.length() > 1500.0:
			return
		_maus += r
	elif e is InputEventKey and e.pressed and not e.echo:
		if e.physical_keycode == KEY_ESCAPE and duell.phase != Duell.ENDE:
			_pausiere(not pausiert)
		elif e.physical_keycode == KEY_F3:
			einst.zeig_bilder = not einst.zeig_bilder


static func _taste(k: Key) -> bool:
	return Input.is_physical_key_pressed(k)


func _eingabe(s: Spieler) -> void:
	if pausiert or menue.visible:
		s.lauf = Vector2.ZERO
		s.will_sprint = false
		s.will_ducken = false
		s.will_springen = false
		s.will_feuern = false
		s.will_zielen = false
		s.will_laden = false
		return
	if fernsteuerung.is_valid():
		fernsteuerung.call(s)
		return
	s.lauf = Vector2(float(_taste(KEY_D)) - float(_taste(KEY_A)), float(_taste(KEY_W)) - float(_taste(KEY_S)))
	s.will_sprint = _taste(KEY_SHIFT)
	s.will_ducken = _taste(KEY_C) or _taste(KEY_CTRL)
	s.will_springen = _taste(KEY_SPACE)
	s.will_laden = _taste(KEY_R)
	s.will_feuern = Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	s.will_zielen = Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
	var f := MAUS * einst.maus * lerpf(1.0, float(Werte.WOLF["zoom"]), s.anlegen)
	if s.lebt:
		s.yaw = wrapf(s.yaw - _maus.x * f, -PI, PI)
		s.pitch = clampf(s.pitch - _maus.y * f, -1.5, 1.5)


func _process(dt: float) -> void:
	if _speichern > 0.0:
		_speichern -= dt
		if _speichern <= 0.0:
			einst.speichere()
	if modus == MENUE:
		_menue_bild(dt)
		return
	var s := duell.spieler[ich]
	var g := duell.spieler[1 - ich]
	_eingabe(s)
	var maus := _maus * 0.0022
	_maus = Vector2.ZERO
	var spiel_dt := dt
	if _zeitlupe > 0.0:
		_zeitlupe -= dt
		spiel_dt = dt * 0.22
	if modus == ONLINE:
		_zeige_gegner(g)
	else:
		_uebungsgegner(g, dt)
	if not (pausiert and modus == UEBUNG):
		duell.tick(spiel_dt)
		if modus == ONLINE:
			_sende(s, dt)
	if not s.lebt:
		s.pitch = lerpf(s.pitch, -0.35, minf(1.0, dt * 3.0))
	sicht.zeige(s, dt, maus)
	sicht.modell.visible = s.lebt
	figuren[ich].visible = false
	figuren[1 - ich].visible = g.lebt
	if g.lebt:
		figuren[1 - ich].zeige(g, spiel_dt)
	_anzeige(s)


func _menue_bild(dt: float) -> void:
	_rundflug += dt * 0.045
	var w := _rundflug + 0.6
	sicht.position = Vector3(sin(w) * 14.5, 3.6 + sin(w * 2.0) * 0.5, 3.2 + cos(w) * 7.0)
	sicht.look_at(Vector3(0, 1.7, -3.0))
	sicht.fov = 52.0
	for i in 2:
		var s := Spieler.new(i)
		s.neu(Vector3(-1.7 + i * 3.4, 0, 2.2), -PI / 2 + i * PI)
		s.anlegen = 1.0
		figuren[i].zeige(s, dt)


func _anzeige(s: Spieler) -> void:
	anzeige.stand = "%d : %d" % [duell.punkte[ich], duell.punkte[1 - ich]]
	anzeige.bis = "bis %d" % duell.ziel
	anzeige.uhr = "%02d:%02d" % [int(duell.uhr) / 60, int(duell.uhr) % 60] if duell.phase == Duell.KAMPF else "Runde %d" % duell.runde
	anzeige.streuung = duell.streuung(s)
	anzeige.sichtfeld = sicht.fov
	anzeige.bilder = "%d Bilder/s" % Engine.get_frames_per_second() if einst.zeig_bilder else ""
	if modus == ONLINE and einst.zeig_bilder:
		var p := multiplayer.multiplayer_peer as ENetMultiplayerPeer
		if p and Netz.gegner:
			anzeige.bilder += "   %d ms" % int(p.get_peer(Netz.gegner).get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME))
	if duell.phase == Duell.COUNTDOWN:
		var n := ceili(duell.uhr)
		if n != _countdown and n > 0:
			Ton.spiele("tick", 0.7)
		_countdown = n


# Online

func _sende(s: Spieler, dt: float) -> void:
	_takt += dt
	if _takt < SENDETAKT * 0.9:
		return
	_takt = 0.0
	var fl := int(s.boden) | int(s.sprintet) << 1 | int(s.rutscht > 0.0) << 2 | int(s.laden > 0.0) << 3
	Netz.sende_stand([_jetzt(), s.ort.x, s.ort.y, s.ort.z, s.tempo.x, s.tempo.y, s.tempo.z, s.yaw, s.pitch + s.rueck.x * 0.5,
		s.duck, s.anlegen, s.leben if s.lebt else 0.0, fl, duell.runde])


func _zeige_gegner(g: Spieler) -> void:
	if _gleiter.leer():
		return
	var w := _gleiter.lies(_jetzt())
	if int(w[13]) != duell.runde:
		return  # Nachricht aus der alten Runde
	var fl := int(w[12])
	g.ort = Vector3(clampf(w[1], -karte.halb_x, karte.halb_x), clampf(w[2], 0.0, 12.0), clampf(w[3], -karte.halb_z, karte.halb_z))
	g.tempo = Vector3(w[4], w[5], w[6]).limit_length(40.0)
	g.yaw = w[7]
	g.pitch = clampf(w[8], -1.54, 1.54)
	g.duck = clampf(w[9], 0.0, 1.0)
	g.anlegen = clampf(w[10], 0.0, 1.0)
	g.leben = clampf(w[11], 0.0, Werte.LEBEN)
	g.boden = fl & 1
	g.sprintet = fl & 2
	g.rutscht = 1.0 if fl & 4 else 0.0
	g.laden = 1.0 if fl & 8 else 0.0
	if g.leben <= 0.0 and duell.phase != Duell.COUNTDOWN:
		_gegner_zerspringt()
	if g.boden and g.lebt and g.rutscht <= 0.0:
		g.schritt += g.flach() * get_process_delta_time()
		if g.schritt > (2.5 if g.sprintet else 1.9):
			g.schritt = 0.0
			if g.duck < 0.5:
				_ton(g.nr, "schritt", 0.8)


## Einmal je Runde: Tod und Stand kommen auf verschiedenen Wegen an, in beliebiger Reihenfolge.
func _gegner_zerspringt() -> void:
	var g := duell.spieler[1 - ich]
	g.lebt = false
	if _zersprungen != duell.runde:
		_zersprungen = duell.runde
		_zerspringt(g)


func _fremder_schuss(ende: Vector3, n: Vector3, art: int) -> void:
	if modus == ONLINE and duell.spieler[1 - ich].lebt:
		_zeige_schuss(1 - ich, ende, n, art)


func _schaden_kommt(runde: int, sch: float, _kopf: bool) -> void:
	if modus != ONLINE or runde != duell.runde or duell.phase != Duell.KAMPF or not duell.spieler[ich].lebt:
		return
	_ich_getroffen(sch)
	duell.verletze(duell.spieler[ich], sch)


func _ich_getroffen(sch: float) -> void:
	anzeige.wunde(sch, duell.spieler[1 - ich].ort - duell.spieler[ich].ort)
	sicht.getroffen(sch)
	Ton.spiele("schmerz", 0.9)


func _sende_phase() -> void:
	Netz.sende_phase({"phase": duell.phase, "uhr": duell.uhr, "runde": duell.runde, "seite": duell.seite,
		"p0": duell.plaetze[0], "p1": duell.plaetze[1], "k0": duell.punkte[0], "k1": duell.punkte[1],
		"sieger": duell.sieger, "ziel": duell.ziel})


func _phase_kommt(p: Dictionary) -> void:
	if modus != ONLINE or duell.fuehrt:
		return
	duell.runde = p["runde"]
	duell.seite = p["seite"]
	duell.plaetze = [p["p0"], p["p1"]]
	duell.punkte = [p["k0"], p["k1"]]
	duell.ziel = clampi(p["ziel"], 1, 25)
	duell.sieger = p["sieger"]
	if p["phase"] == Duell.COUNTDOWN:
		if p["k0"] + p["k1"] == 0:
			for s in duell.spieler:
				s.schuesse = 0
				s.treffer = 0
				s.koepfe = 0
				s.schaden = 0.0
		duell.aufstellen()
	duell._setze(p["phase"], p["uhr"])


func _revanche_wunsch() -> void:
	if modus == UEBUNG:
		_starte(UEBUNG)
		return
	_revanche[ich] = true
	Netz.sende_revanche()
	menue.melde("Warte auf %s …" % _gegner)
	_revanche_pruefen()


func _revanche_pruefen() -> void:
	if modus == ONLINE and duell.fuehrt and duell.phase == Duell.ENDE and _revanche[0] and _revanche[1]:
		duell.beginne()


# Ereignisse des Duells

func _phase(p: int) -> void:
	if modus == ONLINE and duell.fuehrt:
		_sende_phase()
	match p:
		Duell.COUNTDOWN:
			_revanche = [false, false]
			_countdown = 0
			_zeitlupe = 0.0
			_zersprungen = -1
			anzeige.leere()
			effekte.raeume_auf()
			if not pausiert and menue.visible:
				menue.hide()
				_fange_maus()
			if duell.runde > 1 or modus == UEBUNG:
				anzeige.text("Runde %d" % duell.runde, "", 1.4)
			_uebung_t = 0.0
		Duell.KAMPF:
			anzeige.text("Los", "", 0.7)
			Ton.spiele("los", 0.8)
		Duell.PAUSE, Duell.ENDE:
			var gewonnen := duell.spieler[ich].lebt if duell.fuehrt or p == Duell.PAUSE else duell.sieger == ich
			if p == Duell.ENDE:
				gewonnen = duell.sieger == ich
			if gewonnen:
				anzeige.kill_marke(_letzter_kopf)
				Ton.spiele("kill")
				_zeitlupe = 0.62
			anzeige.text("Kill" if gewonnen else "Getötet", "%d : %d" % [duell.punkte[ich], duell.punkte[1 - ich]], 1.8)
			if p == Duell.ENDE:
				_zeige_ende(gewonnen, duell)


func _zeige_ende(gewonnen: bool, d: Duell) -> void:
	await get_tree().create_timer(1.7).timeout
	if d != duell or duell.phase != Duell.ENDE or modus == MENUE:
		return
	pausiert = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Ton.spiele("sieg" if gewonnen else "niederlage", 0.8)
	menue.ende(gewonnen, "%d : %d" % [duell.punkte[ich], duell.punkte[1 - ich]], duell.spieler[ich])
	if _revanche[1 - ich]:
		menue.melde("%s will eine Revanche." % _gegner)


func _ton(nr: int, n: String, laut: float) -> void:
	Ton.spiele(n, laut if nr == ich else minf(1.0, laut * 1.6), null if nr == ich else duell.spieler[nr].ort + Vector3(0, 1, 0))


func _schuss(nr: int, e: Array) -> void:
	_zeige_schuss(nr, e[0], e[1], e[2])
	if nr == ich and modus == ONLINE:
		Netz.sende_schuss(e[0], e[1], e[2])


## art: 0 = Wand, 1 = Spieler, 2 = Himmel
func _zeige_schuss(nr: int, ende: Vector3, n: Vector3, art: int) -> void:
	var von: Vector3
	if nr == ich:
		sicht.schuss()
		von = sicht.muendung()
		effekte.huelse(sicht.global_transform * (sicht.modell.position + sicht.modell.basis * WaffeModell.HUELSE), sicht.basis, duell.spieler[ich].tempo)
	else:
		figuren[nr].stoss()
		von = figuren[nr].muendung()
	effekte.leuchte(nr, von)
	effekte.spur(von, ende)
	Ton.spiele("schuss", 0.75 if nr == ich else 1.0, null if nr == ich else von)
	if art == 0:
		effekte.einschlag(ende, n)
		if ende.distance_to(sicht.position) < 14.0:
			Ton.spiele("stein", 0.35, ende)
	elif art == 1 and nr == ich:
		effekte.blut(ende, (von - ende).normalized())


func _treffer(von: int, _an: int, sch: float, kopf: bool) -> void:
	if von != ich:
		_ich_getroffen(sch)
		return
	_letzter_kopf = kopf
	anzeige.getroffen_marke(kopf)
	Ton.spiele("kopf" if kopf else "treffer", 0.8)
	if modus == ONLINE:
		Netz.sende_schaden(duell.runde, sch, kopf)


func _tod(nr: int) -> void:
	_zerspringt(duell.spieler[nr])
	if modus == ONLINE and nr == ich and not duell.fuehrt:
		Netz.sende_tod(duell.runde)


func _zerspringt(s: Spieler) -> void:
	effekte.zerspringe(s)
	Ton.spiele("bruch", 0.9, s.ort + Vector3(0, 1, 0))


# Übung: Der Gegner läuft umher, schießt aber nicht

func _uebungsgegner(g: Spieler, dt: float) -> void:
	_uebung_t -= dt
	var weg := _uebung_ziel - g.ort
	weg.y = 0.0
	if _uebung_t <= 0.0 or weg.length() < 0.6:
		_uebung_t = randf_range(1.2, 3.0)
		var a := duell.spieler[ich].ort
		_uebung_ziel = Vector3(clampf(lerpf(g.ort.x, a.x, 0.25) + randf_range(-6, 6), -17, 17), 0, randf_range(-5, 12))
		g.will_springen = randf() < 0.15
		g.will_sprint = randf() < 0.4
	else:
		g.will_springen = false
	if g.flach() < 0.5 and duell.phase == Duell.KAMPF and _uebung_t < 1.0:
		_uebung_t = 0.0
	var z := duell.spieler[ich].ort - g.ort
	g.yaw = rotate_toward(g.yaw, atan2(-z.x, -z.z), dt * 5.0)
	var r := weg.normalized()
	g.lauf = Vector2(r.x * cos(g.yaw) - r.z * sin(g.yaw), -r.x * sin(g.yaw) - r.z * cos(g.yaw))
	g.will_sprint = g.will_sprint and g.lauf.y > 0.5
