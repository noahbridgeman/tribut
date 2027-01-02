extends Node3D
## Setzt alles zusammen: Regeln (Duell), Netz, Grafik, Ton und Menüs.

enum { MENUE, UEBUNG, ONLINE }

const MAUS := 0.0022  # Bogenmaß je Mauseinheit bei Empfindlichkeit 1
const SENDETAKT := 1.0 / 60.0

var einst := Einstellungen.new()
var karte: Karte
var _bild: Kartenbild
var duell: Duell
var modus := MENUE
var ich := 0
var pausiert := false
## Für Messungen und Tests: ersetzt Maus und Tastatur
var fernsteuerung := Callable()

var sicht := Sicht.new()
var schaerfe := Schaerfe.new()
var effekte := Effekte.new()
## Je Platz die aus _alle_figuren, die gerade spielt. Die Plätze ab 4 gibt es nur in der Belagerung, dort bleiben die geraden leer.
var figuren: Array[Figur] = []
var _alle_figuren: Array[Dictionary] = []
var _ausstellung := Figurenhalle.new()  # die fünf Statuen der Figurenwahl
var _figurenwahl := false
var bots: Array[Bot] = []
var anzeige := Anzeige.new()
var wahl := Wahl.new()
var waffenwahl := Waffenwahl.new()
var kartenwahl := Kartenwahl.new()
var tafel := Tafel.new()
var _gespielt := {}  # Name des Gegners: die mit ihm gespielten Karten als Bits, solange das Programm läuft
var menue: Menue
## Was von einem Spieler auf einem anderen Rechner ankommt und nicht in Spieler steht
class Fern:
	var gleiter := Gleiter.new()
	var seil := false
	var seil_ort := Vector3.ZERO
	var zersprungen := -1  # in dieser Runde schon gezeigt
	var stockt := 0.0  # so lange kommt schon nichts mehr
	var uhr := 0.0  # Senderzeit des letzten Stands. Springt ein Bot ein, zählt er sie weiter


var _fern: Array[Fern] = []
var _bosse := {}  # Belagerung: id = Figur, schon beim Start gebaut
var _namen := ["Spieler", "Übung", "Bot", "Bot"]
var _zuschau := -1  # wessen Augen man nach dem eigenen Tod benutzt, -1 = die eigenen
var _tot_t := 0.0
var _maus := Vector2.ZERO  # Bewegung der Maus für dieses Bild
var _mausfluss := Mausfluss.new()
var pad := Controller.new()
var _ducken := Umschalter.new()  # Tastatur und Maus, der Controller hat eigene
var _zielen := Umschalter.new()
var _sprint_alt := false
var _sprint_taste := Doppeltipp.new()
var _markiert_alt := false
var _markiert_t := 0.0  # bis zum nächsten Markieren
var _stick := Vector2.ZERO  # Drehung durch den Controller für dieses Bild, im Bogenmaß
var _bild_t := 0  # Beginn des letzten Bildes in µs
var _abstand := 0.0  # längster Abstand zweier Bilder in ms, für die Anzeige der Bildrate
var _abstand_neu := 0.0
var _abstand_zeit := 0.0
var _maus_neu := 0
var _takt := 0.0
var _werte_t := 0.0
var _gemeldet := {}  # Nummer des Spielers: seine zuletzt gesendeten Werte
var _zeitlupe := 0.0
var _uebung_ziel := Vector3.ZERO
var _uebung_t := 0.0
var _speichern := 0.0
var _gegner := "Übung"  # Name des Gegners, zu viert „Die Gegner“
var _revanche := []
var _rundflug := 0.0
var _schweben := 0.0  # Uhr der leichten Bewegung hinter dem Menü
var _warm := false  # auf dieser Karte ist schon alles einmal gezeichnet
var _decke := ColorRect.new()
var _letzter_kopf := false
var _countdown := 0
var _lupe := 0.22  # Tempo der Zeitlupe
var _aufnahme := Aufnahme.new()
var _mitschnitt: Mitschnitt  # nur, wenn es in den Einstellungen an ist
var rekorde: Rekorde
var bestenliste: Bestenliste
var _lauf_rekord: Lauf  # misst die laufende Partie für die Bestenliste
var _rekordzeilen := []  # was dazu auf der Tafel am Ende steht
var _spielzeit := 0.0
var _kc := false  # Killcam läuft
var _kc_warte := 0.0
var _kc_nach := 0.0
var _kc_tot := false
var _kc_sieger := 0
var _flug := -1.0  # Sekunden seit Beginn des Kameraflugs am Ende, -1 = keiner
var _blende := ColorRect.new()  # weicher Schnitt zum Kameraflug
var _blendet: Tween
var _laedt := false  # eine Karte wird geladen, das Spiel steht hinter der Decke
var _lauf := 0  # wächst mit jedem Laden, damit überholte Abläufe sich beenden
var _endet := false  # das Spiel schließt gerade, es lädt keine Karte mehr und beginnt keinen Ton
var _schild := Steinwort.new("Tribun", Steinwort.Art.FREI, "mittel").schild()
var _flagge: Flagge
var _flagge_frei := false  # schon angesagt
var _flagge_wer := Duell.NIEMAND
var _flagge_ansage := 0.0  # so lange schweigt die nächste, falls jemand im Kreis hin und her läuft


func _ready() -> void:
	get_tree().auto_accept_quit = false
	einst.lade()
	karte = Karte.lade(Titelblick.waehle())
	_bild = Kartenbild.fuer(karte)
	add_child(_bild)
	add_child(effekte)
	add_child(sicht)
	if DisplayServer.get_name() != "headless":
		add_child(schaerfe)
		get_window().size_changed.connect(schaerfe.neu)
	figuren.resize(Belagerung.PLAETZE)
	_namen.resize(Belagerung.PLAETZE)
	_vergiss_revanche()
	for nr in Belagerung.PLAETZE:
		_fern.append(Fern.new())
		_alle_figuren.append({})
		var gestalten: Array = Figur.GESTALTEN.keys()
		if nr >= 4:
			_namen[nr] = "Barbar"
			if nr % 2 == 0:
				continue
			gestalten = [gestalten[nr / 2 % gestalten.size()]]
		for id: String in gestalten:
			var g := Figur.new(Figur.FARBEN["blau"], true, id)
			g.visible = false
			add_child(g)
			_alle_figuren[nr][id] = g
		_besetze(nr, "hoplit", "blau")
	for b: Dictionary in Belagerung.BOSSE:
		var g := Figur.als_boss(b, Figur.FARBEN["orange"])
		g.visible = false
		add_child(g)
		_bosse[b["id"]] = g
	_baue_ausstellung()
	var ebene := CanvasLayer.new()
	add_child(ebene)
	var flaeche := Flaeche.new()
	ebene.add_child(flaeche)
	flaeche.add_child(anzeige)
	flaeche.add_child(wahl)
	flaeche.add_child(waffenwahl)
	flaeche.add_child(kartenwahl)
	flaeche.add_child(tafel)
	_blende.color = Color(Stil.TINTE, 1.0)
	_blende.modulate.a = 0.0
	_blende.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_blende.set_anchors_preset(Control.PRESET_FULL_RECT)
	flaeche.add_child(_blende)
	menue = Menue.new(einst)
	rekorde = Rekorde.new()
	bestenliste = Bestenliste.new(rekorde)
	add_child(bestenliste)
	bestenliste.geholt.connect(menue.rekorde_geholt)
	menue.rekorde = rekorde
	menue.bestenliste = bestenliste
	flaeche.add_child(menue)
	_decke.color = Stil.TINTE
	_decke.set_anchors_preset(Control.PRESET_FULL_RECT)
	flaeche.add_child(_decke)
	add_child(pad)
	pad.gewechselt.connect(_beschrifte_tasten)
	pad.gewechselt.connect(_lass_los)
	Input.joy_connection_changed.connect(_controller_da)
	Input.set_ignore_joypad_on_unfocused_application(true)  # sonst steuert er weiter, während man etwas anderes macht
	Input.use_accumulated_input = false  # Mausfluss braucht jede Meldung einzeln
	_verbinde_signale()
	_wende_an()
	duell = Duell.new(karte)
	Wegenetz.von(karte)
	_flagge = Flagge.fuers_spiel()
	_flagge.rotation.y = PI / 2.0  # das Tuch zeigt zu beiden Seiten
	add_child(_flagge)
	_beschrifte_decke()
	_laedt = true
	await _waerme_auf(true)
	_warm = true
	_laedt = false
	_decke.hide()
	_menue_zeigen()
	bereit.emit()
	if OS.has_feature("template") and DisplayServer.get_name() != "headless":
		rekorde.taufe(einst.name)
		bestenliste.sende()
	if "--pruefung" in OS.get_cmdline_user_args():  # der Bau bei GitHub startet das fertige Spiel so einmal bis ins Menü
		print("Menü steht")
		beende()


signal bereit


func _besetze(nr: int, gestalt: String, farbe: String) -> void:
	if figuren[nr]:
		figuren[nr].visible = false
	figuren[nr] = _alle_figuren[nr].get(gestalt, _alle_figuren[nr].values()[0])
	figuren[nr].faerbe(Figur.FARBEN.get(farbe, Figur.FARBEN["orange"]))
	if nr == ich:
		sicht.setze(figuren[nr].gestalt, figuren[nr].akzent)


func _verstecke_figuren() -> void:
	for f in figuren:
		if f:
			f.visible = false


func _vergiss_revanche() -> void:
	_revanche.resize(Belagerung.PLAETZE)
	_revanche.fill(false)


## Zu viert zählt auf einen Blick, wer Freund ist: Der Mitspieler ist blau, die Gegner sind orange. Die Gestalt bleibt, wie gewählt.
func _besetze_team(nr: int, gestalt: String) -> void:
	_besetze(nr, gestalt, "blau" if Duell.team(nr) == Duell.team(ich) else "orange")


## Name für „… wählt“ und Ähnliches
func _name(nr: int) -> String:
	return _namen[nr] if nr >= 0 else _gegner


func _mein_team(nr: int) -> bool:
	return Duell.team(nr) == Duell.team(ich)


## Übungsgegner und Bots bekommen eine andere Gestalt und Farbe als man selbst
func _besetze_bot(nr: int) -> void:
	var g: Array = Figur.GESTALTEN.keys().filter(func(x: String) -> bool: return x != einst.gestalt)
	var f: Array = Figur.FARBEN.keys().filter(func(x: String) -> bool: return x != einst.farbe)
	_besetze(nr, g.pick_random(), f.pick_random())


func _baue_ausstellung() -> void:
	for id: String in Figur.GESTALTEN:
		var f := Figur.new(Color.WHITE, true, id, "wolf")
		f.name = id
		_ausstellung.add_child(f)
	_ausstellung.position = Vector3(0, 200, 0)  # weit über jeder Karte
	_ausstellung.zeige(false)
	add_child(_ausstellung)


func _zeige_ausstellung(dt: float) -> void:
	var i := 0
	var gewaehlt := maxi(0, Figur.GESTALTEN.keys().find(einst.gestalt))
	_ausstellung.ruecke(gewaehlt, menue.angeschaut, dt)
	for id: String in Figur.GESTALTEN:
		var f: Figur = _ausstellung.get_node(id)
		f.faerbe(Figur.FARBEN[einst.farbe])
		var s := Spieler.new(0)
		var vorn := i == gewaehlt
		s.neu(_ausstellung.stand(i), PI + (sin(_rundflug * 14.0) * 0.5 if vorn else 0.0))
		s.anlegen = 0.0
		f.zeige(s, dt)
		f.kraenze(vorn)
		i += 1
	_ausstellung.beleuchte(gewaehlt, dt)
	sicht.fov = Figurenhalle.BLICK
	var auge := Vector3((gewaehlt - 2) * 0.12, 1.75, Figurenhalle.abstand(get_viewport().get_visible_rect().size))
	sicht.position = _ausstellung.position + (sicht.position - _ausstellung.position).lerp(auge, minf(1.0, dt * 5.0))
	sicht.look_at(_ausstellung.position + Vector3(0, 1.08, 0))


## Zeichnet alles einmal hinter der Ladedecke, damit im Kampf nichts zum ersten Mal erscheint.
func _waerme_auf(erstes: bool) -> void:
	var s := Spieler.new(0)
	var platz: Array = karte.starts[0][1]
	s.neu(Vector3(platz[0], platz[2] if platz.size() > 2 else 0.0, platz[1]), PI)
	anzeige.spieler = s
	anzeige.text("Kill", "0123456789 : / %")
	anzeige.getroffen_marke(true)
	anzeige.kill_marke(true)
	anzeige.wunde(30, Vector3.FORWARD)
	if erstes:
		await wahl.nimm_bilder_auf()
		waffenwahl.bilder = wahl.bilder
		menue.waffenbilder = wahl.bilder
	var alle: Array = Werte.WAFFEN.keys()
	var probewahl := Duell.new(karte)
	probewahl._setze(Duell.WAHL, 12.0)
	probewahl.opfer = 0
	wahl.zeige(probewahl, true, "Was verlierst du? Was verliert %s … Wähle dein Upgrade" % _gegner)
	anzeige.duell = probewahl
	for i in alle.size() * (2 if erstes else 1):
		_probe_wahl(probewahl, i)
		var id: String = alle[i % alle.size()]
		s.ruesten(id)
		s.yaw = PI + i * TAU / alle.size()
		if i % 4 == 3:  # auch von der anderen Seite und aus der Mitte
			s.ort = Vector3(-s.ort.x, s.ort.y, -s.ort.z)
		var o := s.auge()
		var d := s.blick()
		for k in _alle_figuren.size():
			if _alle_figuren[k].is_empty():
				continue
			# figuren bleibt unberührt, während des Ladens kann schon ein Duell feststehen
			for f: Figur in _alle_figuren[k].values():
				f.visible = false
			var probe_figur: Figur = _alle_figuren[k].values()[(i + k / 2) % _alle_figuren[k].size()]
			probe_figur.visible = true
			var g := Spieler.new(k)
			g.ruesten(id)
			g.neu(o + d * (2.5 + k / 2) + Vector3(k % 2 - 0.5, -1.6, 0), 0.0)
			probe_figur.zeige(g, 0.016)
		for b: Dictionary in Belagerung.BOSSE:
			var g := Spieler.new(1)
			g.ruesten(b["waffe"])
			g.neu(o + d * 4.0 + Vector3(Belagerung.BOSSE.find(b) - 1.0, -1.6, 0), 0.0)
			_bosse[b["id"]].visible = true
			_bosse[b["id"]].zeige(g, 0.016)
		sicht.zeige(s, 0.016, Vector2.ZERO)
		sicht.schuss()
		var p := o + d * 2.0
		effekte.spur(o + d, o + d * 6.0)
		effekte.einschlag(p, -d, true, ["stein", "holz", "metall", "weich"][i % 4])
		effekte.pulverdampf(p)
		effekte.blut(p, -d)
		effekte.leuchte(i % 4, p)
		effekte.huelse(p, sicht.basis, Vector3.ZERO)
		var probe: Array[Geschoss] = []
		for art: int in Werte.FLUG:
			for k in (2 if art >= Werte.RAKETE else Effekte.GESCHOSSE):
				var g := Geschoss.new()
				g.art = art
				g.ort = p + Vector3(0, k * 0.1 - 0.4, 0)
				g.tempo = d
				probe.append(g)
		effekte.zeige_geschosse(probe)
		effekte.zeige_wolken([[o + d * 7.0, 3.0, 1.0, 9.0], [o + d * 8.0, 3.0, 1.0, 9.0], [o + d * 9.0, 3.0, 1.0, 9.0], [o + d * 10.0, 3.0, 1.0, 9.0]] as Array[Array])
		s.holt_aus = [0, Werte.GRANATE, Werte.RAUCH, 0][i / 2 % 4]
		anzeige.kino = "Killcam Siegkill" if i > 20 else ""
		effekte.seil(i % 4, true, o + d, o + d * 4.0)
		if i % 6 == 0:
			effekte.knall(p, -d, i % 12 == 0)
		if i % 8 == 0:
			var t := Spieler.new(1)
			t.neu(p - Vector3(0, 1.4, 0), 0.0)
			effekte.zerspringe(t)
		if erstes:  # jeden Stand der Flagge einmal zeichnen
			_flagge.position = o + d * 6.0 - Vector3(0, 2.5, 0)
			_flagge.show()
			_flagge.stelle(1 + i / (Flagge.STUFEN + 1) % 2, float(i % (Flagge.STUFEN + 1)) / Flagge.STUFEN)
		if erstes and i % 5 == 4:
			waffenwahl.zeige(probewahl, 0, _gegner)
		await get_tree().process_frame
	for i in 4:  # vom Flug am Ende aus sieht man alles, was im Kampf verdeckt blieb
		Flug.stelle(sicht, karte.id, Flug.RUNDE * i / 4.0, 0.24)
		await get_tree().process_frame
	for alle_k: Dictionary in _alle_figuren:
		for f: Figur in alle_k.values():
			f.visible = false
	for f: Figur in _bosse.values():
		f.visible = false
	effekte.raeume_auf()
	effekte.verstecke_reste()
	_stelle_flagge()
	wahl.hide()
	waffenwahl.hide()
	anzeige.kino = ""
	anzeige.leere()
	anzeige.text("")
	# Auch mitten im Duell wird geladen, danach muss die Anzeige wieder den eigenen Spieler zeigen
	anzeige.duell = duell
	anzeige.namen = _namen
	anzeige.spieler = null if modus == MENUE else duell.spieler[ich]


func _beschrifte_decke() -> void:
	var mitte := CenterContainer.new()
	mitte.set_anchors_preset(Control.PRESET_FULL_RECT)
	_decke.add_child(mitte)
	mitte.add_child(_schild)


## Tauscht die Karte hinter der Ladedecke. Gibt false zurück, wenn inzwischen etwas anderes geladen wird.
## fuers_menue: Dort kämpft niemand, also muss auch nichts aufgewärmt werden. Im Duell lädt dieselbe Karte dann noch einmal richtig.
func _lade_karte(id: String, fuers_menue := false) -> bool:
	_lauf += 1
	var l := _lauf
	_laedt = true
	_flug_aus()
	_schild.setze("Tribun" if fuers_menue else Karte.name_von(id))
	if fuers_menue and menue.visible:
		_blende_auf(1.0, 0.0)  # das Menü bleibt stehen, nur das Bild dahinter wechselt
	else:
		_decke.show()
	for i in 2:
		await get_tree().process_frame
	if l != _lauf or _endet:
		return false
	if karte.id != id:
		karte = Karte.lade(id)
		remove_child(_bild)
		_bild.queue_free()
		_bild = Kartenbild.fuer(karte)
		add_child(_bild)
		Wegenetz.von(karte)
		_warm = false
	if not fuers_menue:
		await _waerme_auf(false)
		if l != _lauf:
			return false
		_warm = true
	_laedt = false
	sicht.zeige_waffe(modus != MENUE)
	_mausfluss.leere()
	_decke.hide()
	return true


## Der Gastgeber hat eine neue Karte gezogen
func _lade_fuers_duell() -> void:
	Netz.geduld(true)
	var d := duell
	var id := d.neue_karte
	if karte.id != id or not _warm:
		if not await _lade_karte(id):
			return
	else:
		_flug_aus()
	if d != duell or modus == MENUE:
		return
	_umgebung()
	duell.geladen(ich, karte)
	if modus == ONLINE and not duell.fuehrt:
		await Netz.ruhig()
		if d == duell and modus == ONLINE:
			Netz.sende_geladen(duell.runde)


## Leise Geräusche der Karte. Laufen sie schon, ändert sich nichts.
func _umgebung() -> void:
	if _endet:
		return
	Ton.ambiente.spiele(karte.id, _bild.has_node("regen"))


## Schriften und Formen der Karten in allen Stufen einmal zeichnen
func _probe_wahl(d: Duell, i: int) -> void:
	wahl._t = 2.0
	d.uhr = 12.0 - i % 12
	var st := i / 2 % 6
	d.spieler[0].stufen = [st, st, st]
	if i == 14:
		d.reihe = 1
		wahl.enthuelle("Du: 0123456789 % HP Tempo")
	if i > 14:
		wahl._seit = 1.0
	anzeige.text("Runde Getötet Los Kill", "Du wählst wählt", 1.0)


func _verbinde_signale() -> void:
	wahl.gewaehlt.connect(_waehle)
	waffenwahl.gewaehlt.connect(func(w: int) -> void:
		if duell.fuehrt:
			duell.waehle_waffe(ich, w)
		else:
			Netz.sende_waffe(duell.runde, w)
		if duell.phase == Duell.WAFFENWAHL and not fernsteuerung.is_valid():
			Ton.spiele("klick", 0.7))
	kartenwahl.gewaehlt.connect(func(k: int) -> void:
		if not fernsteuerung.is_valid():
			Ton.spiele("klick", 0.7)
		if duell.fuehrt:
			duell.waehle_karte(ich, k)
		else:
			Netz.sende_kartenstimme(k))
	Netz.kartenstimme_da.connect(func(nr: int, k: int) -> void:
		if modus == ONLINE and duell.fuehrt:
			duell.waehle_karte(nr, k))
	Netz.zeichen_da.connect(func(nr: int, r: int, ort: Vector3) -> void:
		if modus == ONLINE and r == duell.runde and duell.phase == Duell.KAMPF:
			anzeige.markiere(nr, ort)
			Ton.spiele("tick", 0.8))
	Netz.dazu_da.connect(func(nr: int, r: int, ort: Vector3, noch: int) -> void:
		if modus == ONLINE and not duell.fuehrt and duell.belagerung() and r == duell.runde and duell.phase == Duell.KAMPF:
			duell.kommt_dazu(nr, ort, noch))
	Netz.waffe_da.connect(func(nr: int, r: int, w: int) -> void:
		if modus == ONLINE and duell.fuehrt and r == duell.runde:
			duell.waehle_waffe(nr, w))
	Netz.geladen_da.connect(func(nr: int, r: int) -> void:
		var d := duell
		await Netz.ruhig()
		if d == duell and modus == ONLINE and duell.fuehrt and r == duell.runde:
			duell.geladen(nr))
	Netz.werte_da.connect(func(nr: int, w: PackedInt32Array) -> void:
		if modus == ONLINE:
			var g := duell.spieler[nr]
			g.schuesse = w[0]
			g.treffer = w[1]
			g.koepfe = w[2]
			g.schaden = w[3])
	Netz.bruch_da.connect(func(r: int, nr: int) -> void:
		var gilt := r == duell.runde or duell.regeln.modus == Regeln.GUNGAME and absi(r - duell.runde) <= 1  # dort beginnt mitten im Kampf eine neue Runde
		if modus == ONLINE and gilt and duell.karte.zerbrich(nr):
			_zeige_bruch(nr))
	Netz.wahl_da.connect(func(nr: int, r: int, reihe: int) -> void:
		if modus == ONLINE and duell.fuehrt and r == duell.runde:
			duell.waehle(nr, reihe))
	Netz.wurf_da.connect(func(nr: int, kennung: int, art: int, ort: Vector3, tempo: Vector3) -> void:
		if modus == ONLINE and duell.phase == Duell.KAMPF:
			duell.fremdes_geschoss(kennung, art, ort, tempo, nr))
	Netz.ende_da.connect(func(nr: int, kennung: int, was: int, ort: Vector3, n: Vector3) -> void:
		if modus == ONLINE:
			duell.fremdes_ende(kennung, was, ort, n, nr))
	menue.ueben.connect(func() -> void: _starte(UEBUNG))
	menue.eroeffnen.connect(func(oeffentlich: bool) -> void:
		_netz_vorbereiten()
		menue.warten("Einen Moment …")
		Netz.eroeffnen(oeffentlich, einst.karte, einst.regeln.modus, Belagerung.PLAETZE if einst.regeln.modus == Regeln.BELAGERUNG else 4 if einst.zu_viert else 2))
	menue.tauschen.connect(Netz.tausche)
	menue.los.connect(Netz.los)
	Netz.lobby_da.connect(_zeige_lobby)
	Netz.gegangen.connect(_gegangen)
	menue.beitreten_offen.connect(func(k: String) -> void:
		_netz_vorbereiten()
		Netz.beitreten_offen(k)  # vor dem Seitenwechsel, der die Liste leert
		menue.warten("Verbinde …"))
	menue.liste_an.connect(Netz.suche)
	Netz.offene_da.connect(menue.zeige_offene)
	menue.beitreten.connect(func(c: String) -> void:
		_netz_vorbereiten()
		menue.warten("Verbinde …")
		Netz.beitreten(c))
	menue.weiter.connect(func() -> void: _pausiere(false))
	menue.zum_menue.connect(func() -> void:
		Netz.trennen()
		_menue_zeigen())
	menue.beenden.connect(beende)
	if OS.has_feature("template") and DisplayServer.get_name() != "headless":  # nur in der fertigen App
		var n := Neueste.new()
		n.neuere_da.connect(menue.neuere_da)
		add_child(n)
		n.frage()
	menue.figurenwahl.connect(func(an: bool) -> void:
		_figurenwahl = an
		_ausstellung.zeige(an)
		_bild.visible = not an  # die Halle hat ihr eigenes Licht, die Karte ruht solange
		sicht.environment = _ausstellung.umwelt() if an else null
		if an:
			sicht.position = _ausstellung.position + Vector3(0, 1.75, 7.2)
			effekte.raeume_auf()
		else:
			Guete.karte(_bild._sonne, _bild._umwelt)
			_besetze(0, einst.gestalt, einst.farbe))
	menue.nochmal.connect(_revanche_wunsch)
	menue.geaendert.connect(func() -> void:
		_wende_an()
		_speichern = 0.5)
	Netz.code_da.connect(func(c: String, w: bool) -> void:
		menue.zeige_code(c, w)
		if Netz.groesse == 4:
			_zeige_lobby())
	Netz.verbunden.connect(func(_n: String) -> void: _starte(ONLINE))
	Netz.getrennt.connect(func(g: String) -> void:
		_menue_zeigen()
		menue.online(g))
	Netz.stand_da.connect(func(nr: int, w: PackedFloat64Array) -> void:
		_fern[nr].gleiter.dazu(w, _jetzt())
		_fern[nr].uhr = maxf(_fern[nr].uhr, w[0]))
	Netz.schuss_da.connect(_fremder_schuss)
	Netz.schlag_da.connect(func(nr: int) -> void:
		if modus == ONLINE and duell.spieler[nr].lebt:
			duell.spieler[nr].schutz = 0.0
			_zeige_schlag(nr, false))
	Netz.schaden_da.connect(_schaden_kommt)
	Netz.tod_da.connect(func(nr: int, r: int, art: int, von: int) -> void:
		if modus == ONLINE and r == duell.runde and duell.phase == Duell.KAMPF and not duell.ist_gezaehlt(nr):
			duell.spieler[nr].ertrunken = art == 1
			duell.spieler[nr].faust = art == 2
			_anderer_zerspringt(nr)
			duell.zaehle_tod(nr, von)
			if not duell.fuehrt:
				_gefallen(nr))
	Netz.phase_da.connect(_phase_kommt)
	Netz.flagge_da.connect(func(r: int, stand: float, wer: int) -> void:
		if modus == ONLINE:
			duell.uebernimm_flagge(r, stand, wer))
	Netz.revanche_da.connect(func(nr: int) -> void:
		_revanche[nr] = true
		if not _revanche[ich] or duell.zu_viert():
			menue.melde(_bereit_text())
		_revanche_pruefen())


static func _jetzt() -> float:
	return Time.get_ticks_usec() / 1e6


func _netz_vorbereiten() -> void:
	Netz.mein_name = einst.name
	Netz.meine_figur = [einst.gestalt, einst.farbe]
	Netz.vermittler = einst.vermittler


func _wende_an() -> void:
	if not einst.mitschnitt:
		_ende_mitschnitt()
	sicht.sichtfeld = einst.sichtfeld
	Ton.lautstaerke(einst.laut)
	Ton.ambiente.lautstaerke(einst.umgebung)
	schaerfe.stelle(einst.zeilen, einst.fest60)
	Guete.stelle(einst.grafik, get_viewport())
	pad.belegung = einst.knoepfe
	pad.staerke = einst.stick
	pad.umgekehrt = einst.stick_umgekehrt
	pad.ruettelt = einst.vibration
	pad.ducken_umschalten = einst.ducken_umschalten[1]
	pad.zielen_umschalten = einst.zielen_umschalten[1]
	_beschrifte_tasten()


func _beschrifte_tasten() -> void:
	for a: String in anzeige.tasten:
		anzeige.tasten[a] = pad.knopfname(a) if pad.an else einst.tastenname(a).left(6)


## Geht der Controller mitten im Kampf aus, hält das Spiel an wie beim Wechsel in ein anderes Programm.
func _controller_da(nr: int, da: bool) -> void:
	if da or not pad.an or nr != pad.nr:
		return
	pad.an = false
	pad.loslassen()
	_beschrifte_tasten()
	if modus != MENUE and duell.phase != Duell.ENDE and not pausiert and not menue.visible and not fernsteuerung.is_valid():
		_pausiere(true)


func _ruettle(schwach: float, stark: float, dauer: float) -> void:
	if modus != MENUE and not _kc:
		pad.ruettle(schwach, stark, dauer)


func _menue_zeigen() -> void:
	_kc_aus()
	_ende_mitschnitt()
	_werte_lauf()
	_lauf_rekord = null
	modus = MENUE
	tafel.hide()
	pausiert = false
	ich = 0
	_zuschau = -1
	_verstecke_figuren()
	anzeige.spieler = null
	anzeige.leere()
	effekte.raeume_auf()
	wahl.hide()
	sicht.zeige_waffe(false)
	_besetze(0, einst.gestalt, einst.farbe)
	_besetze_bot(1)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	menue.haupt()
	_titelbild()


## Hinter dem Hauptmenü steht eine der schönsten Karten, still bis auf das, was sich auf ihr von selbst bewegt.
## Ohne id bleibt die Karte, wenn sie taugt, sonst entscheidet der Zufall. Im offenen Menü wechselt sie nicht, Laden hält alles an.
func _titelbild(id := "") -> void:
	bots.clear()
	duell = Duell.new(karte)
	_flagge.hide()
	_flug_aus()
	waffenwahl.hide()
	kartenwahl.hide()
	if id == "":
		id = karte.id if Titelblick.BLICKE.has(karte.id) else Titelblick.waehle()
	if karte.id != id:
		if not await _lade_karte(id, true) or modus != MENUE:
			return
		duell = Duell.new(karte)
	elif _laedt:  # ein anderes Laden ist überholt
		_lauf += 1
		_laedt = false
		_decke.hide()
	Ton.stumm = true
	_menue_bild(0.0)
	_umgebung()
	_blende_auf(0.0, 1.2 if _blende.modulate.a > 0.0 else 0.0)


func _starte(m: int) -> void:
	_kc_aus()
	_blende_auf(0.0, 0.0)
	if _laedt:  # das Menü wechselte gerade sein Bild
		_lauf += 1
		_laedt = false
		_decke.hide()
	_aufnahme.leere()
	_ende_mitschnitt()
	_gemeldet.clear()
	_lauf_rekord = null
	modus = m
	pausiert = false
	ich = Netz.mein_nr if m == ONLINE else 0
	var anzahl := Netz.groesse if m == ONLINE else Belagerung.PLAETZE if einst.regeln.modus == Regeln.BELAGERUNG else 4 if einst.zu_viert else 2
	duell = Duell.new(karte, anzahl)
	duell.laedt_selbst = false
	duell.kalt = not _warm
	duell.zu_zweit = m == ONLINE
	duell.fuehrt = ich == 0
	var belagerung := duell.belagerung()
	if belagerung:
		duell.spieler[2].dabei = m == ONLINE
	bots.clear()
	_verstecke_figuren()
	var staerke := einst.bot if einst.bot != "ziel" else "leicht" if m == UEBUNG else "mittel"
	for nr in anzahl:
		var mensch := nr == ich or m == ONLINE and Netz.mensch(nr)
		_fern[nr] = Fern.new()
		_namen[nr] = einst.name if nr == ich else Netz.sitze[nr]["name"] if mensch else "Barbar" if belagerung else "Bot"
		if not duell.spieler[nr].dabei:
			continue
		if nr == ich:
			_besetze(nr, einst.gestalt, einst.farbe)
		elif anzahl > 2:
			_besetze_team(nr, Netz.sitze[nr]["gestalt"] if mensch else Figur.GESTALTEN.keys()[(nr + 1) % Figur.GESTALTEN.size()])
		elif mensch:
			_besetze(nr, Netz.sitze[nr]["gestalt"], Netz.sitze[nr]["farbe"])
		else:
			_besetze_bot(nr)
		duell.spieler[nr].fern = nr != ich and (mensch or m == ONLINE and ich > 0)
		if not mensch and duell.fuehrt and (anzahl > 2 or einst.bot != "ziel"):
			if not nr in duell.helfer:
				duell.helfer.append(nr)
			bots.append(Bot.new(duell, nr, staerke))
	if anzahl > 2 and _namen.count("Bot") > 1:  # sonst weiß niemand, welcher gemeint ist
		var i := 0
		for nr in anzahl:
			if _namen[nr] == "Bot" and nr != ich:
				i += 1
				_namen[nr] = "Bot %d" % i
	_gegner = "Die Gegner" if anzahl > 2 else _namen[1 - ich]
	if ich == 0:
		duell.regeln.nimm(einst.regeln.als_liste())
		if belagerung:
			duell.regeln.fuer_belagerung()
		if einst.karte == "wahl" and not belagerung:
			duell.regeln.wechsel = Regeln.KARTENWAHL
			duell.gespielt = _gespielt.get(_runde_am_tisch(), 0)
		else:
			duell.neue_karte = Karte.angebot().pick_random() if einst.karte in ["zufall", "wahl"] else einst.karte
	Ton.stumm = false
	_zuschau = -1
	_vergiss_revanche()
	_miss_lauf(staerke)
	duell.kommt.connect(_kommt)
	duell.gefallen.connect(_gefallen)
	duell.phase_neu.connect(_phase)
	duell.abschuss.connect(_abschuss_gungame)
	duell.flagge_geholt.connect(_flagge_geholt)
	duell.wieder_da.connect(_wieder_da)
	duell.flagge_neu.connect(_flagge_neu)
	duell.schuss.connect(_schuss)
	duell.treffer.connect(_treffer)
	duell.stich.connect(_stich)
	duell.schlag.connect(_schlag)
	duell.wurf.connect(_wurf)
	duell.geschoss_ende.connect(_geschoss_ende)
	duell.abprall.connect(func(g: Geschoss) -> void:
		if g.art == Werte.PFANNE:
			_zeige_klonk(g.nr, g.ort, Vector3.UP, 0.6)
		else:
			Ton.spiele("abprall", 0.6, g.ort))
	duell.geblockt.connect(func(nr: int, ort: Vector3, n: Vector3) -> void:
		_block(nr, ort, n)
		if not _mein_team(nr) and duell.feinde(nr).all(func(f: Spieler) -> bool: return f.nr == ich):
			anzeige.abgewehrt_marke())
	duell.pfanne_da.connect(func(nr: int) -> void:
		if nr == ich:
			Ton.spiele("aufheben", 0.8))
	duell.haken_los.connect(func(nr: int) -> void: _ton(nr, "haken", 0.6))
	duell.platsch.connect(func(nr: int, stark: bool) -> void: _ton(nr, "platsch", 0.9 if stark else 0.5))
	duell.bricht.connect(func(nr: int, von: int) -> void:
		_zeige_bruch(nr)
		if modus == ONLINE and not duell.spieler[von].fern:
			Netz.sende_bruch(von, duell.runde, nr))
	duell.haken_fest.connect(func(nr: int) -> void:
		_ton(nr, "haken_fest", 0.7)
		if nr == ich:
			_ruettle(0.3, 0.35, 0.12))
	duell.tod.connect(_tod)
	duell.laedt.connect(_lade_ton)
	duell.leer.connect(func(nr: int) -> void: _ton(nr, "leer", 0.7))
	duell.klettern.connect(func(nr: int) -> void: _ton(nr, "rutschen", 0.4))
	duell.landung.connect(func(nr: int, w: float) -> void:
		_lande_ton(nr, w)
		if w > 5.0:
			effekte.staub(duell.spieler[nr].ort + Vector3(0, 0.08, 0)))
	duell.schritt.connect(func(nr: int) -> void:
		_schritt_ton(nr)
		_laufstaub(duell.spieler[nr]))
	duell.rutscht.connect(func(nr: int) -> void:
		_ton(nr, "rutschen", 0.6)
		effekte.staub(duell.spieler[nr].ort + Vector3(0, 0.08, 0)))
	if einst.mitschnitt and not fernsteuerung.is_valid() and (m == ONLINE or not bots.is_empty()):
		_mitschnitt = Mitschnitt.new(duell, ich, "online" if m == ONLINE else staerke, Mitschnitt.neue_datei())
	anzeige.spieler = duell.spieler[ich]
	anzeige.duell = duell
	wahl.hide()
	waffenwahl.hide()
	kartenwahl.hide()
	anzeige.leere()
	sicht.zeige_waffe(true)
	menue.hide()
	_fange_maus()
	if m == ONLINE:
		anzeige.text("Verbunden", "Mit %s" % _name(duell.freund(ich).nr) if anzahl > 2 else _gegner, 1.6)
	if duell.fuehrt:
		duell.beginne()


## Für die Bestenliste zählen die Belagerung und Gungame allein gegen Bots
func _miss_lauf(staerke: String) -> void:
	if fernsteuerung.is_valid():
		return
	if duell.belagerung():
		_lauf_rekord = Lauf.new(duell, "", duell.im_team(0).map(func(s: Spieler) -> String: return _namen[s.nr]))
		bestenliste.hole(Rekorde.brett_belagerung(_lauf_rekord.namen.size()))  # für den Platz am Ende
	elif modus == UEBUNG and not bots.is_empty() and duell.regeln.modus == Regeln.GUNGAME:
		_lauf_rekord = Lauf.new(duell, staerke, [einst.name])


## Trägt den Lauf ein, falls er zählt. Zu zweit meldet ihn nur der Gastgeber, der Gast merkt ihn sich nur selbst.
func _werte_lauf() -> void:
	_rekordzeilen = []
	var e := _lauf_rekord.ergebnis() if _lauf_rekord else {}
	if e.is_empty():
		return
	rekorde.dazu(e, duell.fuehrt)
	bestenliste.sende()
	_rekordzeilen = [["Zeit", Rekorde.zeit_text(e["zeit"])]]
	var platz := rekorde.platz(e)
	_rekordzeilen.append(["Bestenliste", "Platz %d" % platz] if platz else ["Dein Rekord", Rekorde.wert_text(rekorde.bester(e))])


## Mit wem man gerade spielt, damit „Beide wählen“ weiß, welche Karten schon dran waren
func _runde_am_tisch() -> String:
	return ",".join(PackedStringArray(_namen.slice(0, duell.spieler.size())))


func _zeige_lobby() -> void:
	if modus == MENUE:
		menue.lobby(Netz.sitze, Netz.mein_nr)


## Zu viert ist jemand mitten in der Partie gegangen: Beim Gastgeber springt ein Bot ein, genau dort, wo der andere stand.
func _gegangen(nr: int) -> void:
	if modus != ONLINE:
		return
	anzeige.text("", "%s ist weg, ein Bot übernimmt" % _name(nr), 2.4)
	_namen[nr] = "Bot %d" % nr
	if _lauf_rekord:
		_lauf_rekord.halte()
	if not duell.fuehrt:
		return
	var s := duell.spieler[nr]
	s.fern = false
	s.verschollen = false
	s.schuss_t = 99.0
	_fern[nr].uhr -= _jetzt()  # ab jetzt der Unterschied der Uhren, damit die Gäste den Bot nahtlos sehen
	if not nr in duell.helfer:
		duell.helfer.append(nr)
	bots.append(Bot.new(duell, nr, einst.bot if einst.bot != "ziel" else "mittel"))
	if duell.phase == Duell.KAMPF and not s.lebt and not duell.ist_gezaehlt(nr):
		duell.zaehle_tod(nr)
	duell.geladen(nr)
	_revanche_pruefen()


## Beim Sprinten wirbelt etwas Staub auf
func _laufstaub(s: Spieler) -> void:
	if s.sprintet and s.ort.y < 0.1:
		effekte.staub(s.ort - Vector3(s.tempo.x, 0, s.tempo.z).normalized() * 0.3 + Vector3(0, 0.06, 0))


func _fange_maus() -> void:
	if fernsteuerung.is_valid() or (wahl.visible and wahl.darf) or waffenwahl.visible or kartenwahl.visible:
		return
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_maus_neu = 2
	_mausfluss.leere()


func _pausiere(an: bool) -> void:
	pausiert = an
	_lass_los()
	_markiert_alt = true  # was beim Weiterspielen noch gedrückt ist, zählt nicht
	if an:
		pad.still()
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		menue.pause(modus == ONLINE)
	else:
		menue.hide()
		_fange_maus()


## Geordnet schließen: Netz trennen, Ton ausklingen lassen, dann erst beenden.
func _ende_mitschnitt() -> void:
	if _mitschnitt:
		_mitschnitt.warte()
	_mitschnitt = null


func beende(code := 0) -> void:
	_ende_mitschnitt()
	_werte_lauf()
	if _speichern > 0.0:
		einst.speichere()
	_endet = true
	set_process(false)
	Netz.trennen()
	Ton.beende()
	await get_tree().create_timer(0.25).timeout
	Neubild.raeume_auf()
	get_tree().quit(code)


func _notification(was: int) -> void:
	if was == NOTIFICATION_WM_CLOSE_REQUEST:
		beende()
	if was == NOTIFICATION_APPLICATION_FOCUS_OUT and duell and modus != MENUE and duell.phase != Duell.ENDE and not pausiert and not menue.visible and not fernsteuerung.is_valid():
		_pausiere(true)


func _unhandled_input(e: InputEvent) -> void:
	if modus == MENUE or _laedt or _flug >= 0.0:
		return
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var r: Vector2 = e.screen_relative
		if _maus_neu > 0:  # die ersten Ereignisse nach dem Einfangen können riesig sein
			_maus_neu -= 1
			return
		if r.length() > 1500.0:
			return
		_mausfluss.dazu(r)
	elif e is InputEventKey and e.pressed and not e.echo:
		if e.physical_keycode == KEY_ESCAPE and duell.phase != Duell.ENDE:
			_pausiere(not pausiert)
		elif e.physical_keycode == KEY_F3:
			einst.zeig_bilder = not einst.zeig_bilder
		elif e.physical_keycode >= KEY_1 and e.physical_keycode <= KEY_3 and not pausiert:
			wahl.versuche(e.physical_keycode - KEY_1)
	elif e is InputEventJoypadButton and e.pressed:
		if e.button_index == JOY_BUTTON_START and duell.phase != Duell.ENDE:
			_pausiere(not pausiert)
		elif e.button_index == JOY_BUTTON_A and not pausiert:
			for w: Control in _auswahlen():
				if w.visible:
					w.bestaetige()
		elif e.button_index in [JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT] and not e.button_index in einst.knoepfe.values():
			_probiere_waffe(1 if e.button_index == JOY_BUTTON_DPAD_RIGHT else -1)
	elif e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		_probiere_waffe(1 if e.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1)


## Alles, was man zwischen den Runden wählt
func _auswahlen() -> Array[Control]:
	return [wahl, waffenwahl, kartenwahl]


## Nur in der Übung: mit Mausrad oder Steuerkreuz alle Waffen ausprobieren
func _probiere_waffe(r: int) -> void:
	if modus == UEBUNG and bots.is_empty() and not pausiert and duell.phase == Duell.KAMPF:
		var alle: Array = Werte.WAFFEN.keys()
		var s := duell.spieler[ich]
		s.ruesten(alle[posmod(alle.find(s.waffe["id"]) + r, alle.size())])
		anzeige.text("", s.waffe["name"], 0.8)


## Umgeschaltetes Ducken, Zielen und Sprinten endet
func _lass_los() -> void:
	_ducken.aus()
	_zielen.aus()
	pad.loslassen()


func _eingabe(s: Spieler, dt: float) -> void:
	_stick = Vector2.ZERO
	if pausiert or menue.visible:
		s.lauf = Vector2.ZERO
		s.will_sprint = false
		s.will_taktik = false
		s.will_ducken = false
		s.will_springen = false
		s.will_feuern = false
		s.will_zielen = false
		s.will_laden = false
		s.will_werfen = false
		s.will_rauch = false
		s.will_schlagen = false
		s.will_haken = false
		return
	if fernsteuerung.is_valid():
		fernsteuerung.call(s)
		return
	s.lauf = Vector2(float(einst.gedrueckt("rechts")) - float(einst.gedrueckt("links")), float(einst.gedrueckt("vor")) - float(einst.gedrueckt("zurueck")))
	s.will_sprint = einst.gedrueckt("sprint")
	s.will_taktik = _sprint_taste.nimm(s.will_sprint)
	s.will_springen = einst.gedrueckt("springen")
	if not s.lebt or s.will_sprint and not _sprint_alt:
		_ducken.aus()
		_zielen.aus()
	_sprint_alt = s.will_sprint
	s.will_ducken = _ducken.nimm(einst.gedrueckt("ducken"), einst.ducken_umschalten[0])
	if s.will_springen and einst.ducken_umschalten[0]:  # aufstehen
		_ducken.aus()
		s.will_ducken = false
	s.will_laden = einst.gedrueckt("laden")
	s.will_haken = einst.gedrueckt("haken")
	s.will_werfen = einst.gedrueckt("granate")
	s.will_rauch = einst.gedrueckt("rauch")
	s.will_schlagen = einst.gedrueckt("schlagen")
	s.will_feuern = einst.gedrueckt("feuern")
	s.will_zielen = _zielen.nimm(einst.gedrueckt("zielen"), einst.zielen_umschalten[0])
	pad.steuere(s)
	var zoom := lerpf(1.0, float(s.waffe["zoom"]), s.anlegen)
	var f := MAUS * einst.maus * zoom
	_stick = pad.blick(dt, zoom)
	if s.lebt:
		s.yaw = wrapf(s.yaw - _maus.x * f + _stick.x, -PI, PI)
		s.pitch = clampf(s.pitch - _maus.y * f + _stick.y, -1.5, 1.5)


## Markieren: Zu viert sieht es der Mitspieler, zu zweit auch der Gegner. drueckt: die Taste ist unten
func _markiere(s: Spieler, drueckt: bool) -> void:
	var neu := drueckt and not _markiert_alt
	_markiert_alt = drueckt
	if not neu or _markiert_t > 0.0 or duell.phase != Duell.KAMPF or not s.lebt:
		return
	var ort := duell.zeigt_auf(s)
	if not ort.is_finite():
		return
	_markiert_t = Werte.ZEICHEN_PAUSE
	anzeige.markiere(s.nr, ort)
	Ton.spiele("tick", 0.6)
	if modus == ONLINE:
		Netz.sende_zeichen(s.nr, duell.runde, ort)


func _miss_abstand() -> void:
	var t := Time.get_ticks_usec()
	var ms := (t - _bild_t) / 1000.0
	_bild_t = t
	_abstand_neu = maxf(_abstand_neu, ms)
	_abstand_zeit += ms
	if _abstand_zeit > 1000.0:
		_abstand = _abstand_neu
		_abstand_neu = 0.0
		_abstand_zeit = 0.0


func _process(dt: float) -> void:
	_miss_abstand()
	if _speichern > 0.0:
		_speichern -= dt
		if _speichern <= 0.0:
			einst.speichere()
	if _laedt:
		return
	Netz.geduld(modus == ONLINE and duell.phase == Duell.LADEN)
	if _flug >= 0.0:
		_fliege(dt)
		return
	if modus == MENUE:
		_menue_bild(dt)
		return
	var s := duell.spieler[ich]
	_maus = _mausfluss.nimm(dt)
	_eingabe(s, dt)
	_markiert_t -= dt
	if not pausiert and not fernsteuerung.is_valid():
		_markiere(s, einst.gedrueckt("markieren") or pad.gedrueckt("markieren"))
	var schritt := pad.schritt(dt)
	for w: Control in _auswahlen():
		if w.visible:
			w.lenke(schritt, pad.bestaetigen() if pad.an and not pausiert else "")
	var maus := _maus * 0.0022 - _stick
	var spiel_dt := dt
	if _zeitlupe > 0.0:
		_zeitlupe -= dt
		spiel_dt = dt * _lupe
	if modus == ONLINE:
		for g in duell.spieler:
			if g.fern:
				_zeige_anderen(g)
		_bots_spielen(spiel_dt)
	elif bots.is_empty():
		_uebungsgegner(duell.spieler[1 - ich], dt)
	elif not pausiert:
		_bots_spielen(spiel_dt)
	if not (pausiert and modus == UEBUNG):
		duell.tick(spiel_dt)
		if _lauf_rekord:
			_lauf_rekord.nimm(spiel_dt)
		if _mitschnitt and not (pausiert and duell.phase == Duell.KAMPF):
			_mitschnitt.nimm(spiel_dt)
		if modus == ONLINE:
			_sende(dt)
	if not s.lebt:
		s.pitch = lerpf(s.pitch, -0.35, minf(1.0, dt * 3.0))
	_spielzeit += spiel_dt
	if duell.phase == Duell.KAMPF and not duell.belagerung():  # dort gibt es keine Killcam
		var seile := []
		for x in duell.spieler:
			seile.append(_seil_von(x))
		_aufnahme.nimm(_spielzeit, duell, seile)
	_zeige_flagge(dt)
	_anzeige(s)
	_zeige_tafel()
	if _killcam(dt):
		return
	_schaue_zu(s, dt)
	if _zuschau >= 0:
		sicht.zeige(duell.spieler[_zuschau], dt, Vector2.ZERO)
	else:
		sicht.zeige(s, dt, maus)
	for x in duell.spieler:
		if not x.dabei:
			continue
		var da := x.lebt and x.nr != ich and x.nr != _zuschau
		figuren[x.nr].visible = da
		if da:
			figuren[x.nr].zeige(x, spiel_dt)
	effekte.zeige_geschosse(duell.geschosse)
	effekte.zeige_wolken(duell.wolken)
	anzeige.nebel = Effekte.im_nebel(sicht.position, duell.wolken)
	_seile()


## Zu viert schaut man nach dem eigenen Tod dem Mitspieler über die Augen zu, bis die Runde vorbei ist.
func _schaue_zu(s: Spieler, dt: float) -> void:
	_tot_t = 0.0 if s.lebt else _tot_t + dt
	var mit := duell.freund(ich)
	var wen := mit.nr if mit and mit.lebt and _tot_t > 1.3 and duell.phase == Duell.KAMPF else -1
	if wen == _zuschau:
		return
	if wen < 0 and not s.lebt and duell.phase != Duell.COUNTDOWN and _zuschau >= 0:
		return  # bis die Killcam übernimmt, bleibt das Bild stehen
	_zuschau = wen
	sicht.springe(duell.spieler[wen] if wen >= 0 else s)


# Killcam

## Zeigt den Tod noch einmal durch die Augen des Killers. Gibt true zurück, solange sie das Bild bestimmt.
func _killcam(dt: float) -> bool:
	if _kc_warte > 0.0:
		_kc_warte -= dt
		if _kc_warte <= 0.0 and _aufnahme.beginne(_kc_sieger, duell.letzter):
			_kc = true
			_kc_tot = false
			_kc_nach = 0.7
			_zeitlupe = 0.0
			effekte.raeume_auf()
			anzeige.leere()
			anzeige.kino = "Siegkill" if duell.phase == Duell.ENDE else "Killcam"
			wahl.klein = true
			sicht.springe(_aufnahme.koerper[_kc_sieger])
	if not _kc:
		return false
	var k := _aufnahme.killer
	var alt := _aufnahme.koerper[k].yaw
	var film_dt := dt * _aufnahme.gang()  # Zoom und Waffe laufen in der Zeitlupe mit
	var laeuft := _aufnahme.lauf(dt)
	_bild.film = _aufnahme.karten_zeit
	var s := _aufnahme.koerper[k]
	var o := _aufnahme.koerper[_aufnahme.opfer]
	if not laeuft:
		if not _kc_tot:
			_kc_tot = true
			anzeige.kill_marke(_letzter_kopf and k == ich)
			Ton.spiele("kill", 0.8)
			effekte.zerspringe(o)
			Ton.spiele("bruch", 0.9, o.ort + Vector3(0, 1, 0))
		_kc_nach -= dt
		if _kc_nach <= 0.0:
			_kc_aus()
			return false
	sicht.zeige(s, film_dt, Vector2(wrapf(alt - s.yaw, -PI, PI), 0.0))
	anzeige.fernrohr = sicht.im_rohr
	anzeige.sichtfeld = sicht.fov
	for x in duell.spieler:
		var da := x.nr != k and _aufnahme.koerper[x.nr].lebt and not (_kc_tot and x.nr == o.nr)
		figuren[x.nr].visible = da
		if da:
			figuren[x.nr].zeige(_aufnahme.koerper[x.nr], dt)
	effekte.zeige_geschosse(_aufnahme.geschosse)
	effekte.zeige_wolken(_aufnahme.wolken)
	anzeige.nebel = Effekte.im_nebel(sicht.position, _aufnahme.wolken)
	var l := _aufnahme.seile
	for i in l.size():
		effekte.seil(i, l[i][0], sicht.hand() if i == k else figuren[i].hand(), l[i][1])
	return true


func _kc_aus() -> void:
	if _kc:
		sicht.springe(duell.spieler[ich])
	_kc = false
	_bild.film = -1.0
	_kc_warte = 0.0
	anzeige.kino = ""
	wahl.klein = false


## [an, Ort der Spitze]. Bei anderen Rechnern aus ihrem letzten Stand, sonst aus der Logik
func _seil_von(s: Spieler) -> Array:
	if s.fern:
		return [_fern[s.nr].seil and s.lebt, _fern[s.nr].seil_ort]
	return [s.haken != null and s.lebt, _haken_spitze(s)]


func _seile() -> void:
	for s in duell.spieler:
		if not s.dabei:
			continue
		var l := _seil_von(s)
		effekte.seil(s.nr, l[0], sicht.hand() if s.nr in [ich, _zuschau] else figuren[s.nr].hand(), l[1])


func _haken_spitze(s: Spieler) -> Vector3:
	var k := s.haken
	if k == null or k.lage == Spieler.Haken.ZIEHT:
		return k.ort if k else Vector3.ZERO
	var von := sicht.hand() if s.nr == ich else figuren[s.nr].hand()
	if k.lage == Spieler.Haken.DANEBEN:  # hin und zurück
		return von.lerp(k.ort, sin(PI * clampf(1.0 - k.t / 0.28, 0.0, 1.0)))
	return k.ort - (k.ort - von).normalized() * minf(von.distance_to(k.ort), maxf(0.0, k.t) * Werte.HAKEN_FLUG)


func _menue_bild(dt: float) -> void:
	_rundflug += dt * 0.045
	if _figurenwahl:
		_zeige_ausstellung(dt)
		return  # der Hintergrundkampf ruht solange
	_schweben += dt
	Titelblick.stelle(sicht, karte.id, _schweben)


func _anzeige(s: Spieler) -> void:
	var wir := Duell.team(ich)
	anzeige.punkte = [duell.punkte[wir], duell.punkte[1 - wir]]
	anzeige.namen = _namen
	anzeige.kamera = sicht
	anzeige.zuschau = _name(_zuschau) if _zuschau >= 0 else ""
	anzeige.bis = "bis %d" % duell.ziel
	if duell.belagerung():
		anzeige.punkte = [duell.runde, duell.uebrig()]
		anzeige.bis = ""
	anzeige.serie = "Best of %d\n%d : %d" % [duell.regeln.serie, duell.duelle[wir], duell.duelle[1 - wir]] if duell.regeln.serie > 1 else ""
	anzeige.fernrohr = sicht.im_rohr and (s.lebt or _zuschau >= 0)
	anzeige.selbst_geortet = duell.geortet(ich)
	anzeige.ortungen.clear()
	anzeige.geworfen = Vector2.INF
	if s.waffe["nahkampf"] and s.messer == 0:  # wo das eigene Messer steckt oder die Pfanne liegt
		for g in duell.geschosse:
			if g.nr == ich and g.art in [Werte.MESSER, Werte.PFANNE] and g.steckt and sicht.is_position_in_frustum(g.ort):
				anzeige.geworfen = sicht.unproject_position(g.ort + Vector3(0, 0.35, 0)) * anzeige.size / Vector2(get_viewport().get_visible_rect().size)
	for f in duell.feinde(ich):
		if not duell.geortet(f.nr):
			continue
		var p := f.brust()
		var r := sicht.global_transform.affine_inverse() * p
		var m := anzeige.size / 2.0
		if r.z < -0.1 and sicht.is_position_in_frustum(p):
			anzeige.ortungen.append(sicht.unproject_position(p) * anzeige.size / Vector2(get_viewport().get_visible_rect().size))
		else:  # außerhalb des Bildes: Pfeil am Rand
			anzeige.ortungen.append(m + Vector2(r.x, -r.y).normalized() * m.y * 0.85)
	anzeige.uhr = "%d:%02d" % [int(duell.uhr) / 60, int(duell.uhr) % 60] if duell.phase == Duell.KAMPF else ("Welle %d" if duell.belagerung() else "Runde %d") % duell.runde
	anzeige.streuung = duell.streuung(s)
	anzeige.sichtfeld = sicht.fov
	anzeige.bilder = "%d Bilder/s · längstes %d ms · Maus %d/s · %d × %d" % [Engine.get_frames_per_second(), roundi(_abstand), roundi(_mausfluss.takt()), schaerfe.groesse().x, schaerfe.groesse().y] if einst.zeig_bilder else ""
	if modus == ONLINE and einst.zeig_bilder:
		var p := multiplayer.multiplayer_peer as ENetMultiplayerPeer
		var id := Netz.gegenstelle()
		if p and id:
			var luecken := duell.spieler.filter(func(x: Spieler) -> bool: return x.fern).map(func(x: Spieler) -> float: return _fern[x.nr].gleiter.luecke())
			anzeige.bilder += "   %d ms · Lücke %d ms" % [int(p.get_peer(id).get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME)), roundi(luecken.max() * 1000.0 if luecken else 0.0)]
	if duell.phase == Duell.COUNTDOWN:
		var n := ceili(duell.uhr)
		if n != _countdown and n > 0:
			Ton.spiele("tick", 0.7)
		_countdown = n


## Die Übersicht steht da, solange man die Taste hält, auch während der Killcam und der Wahl
func _zeige_tafel() -> void:
	var an := not pausiert and not menue.visible and (einst.gedrueckt("tafel") or pad.gedrueckt("tafel"))
	if an:
		tafel.zeige(duell, ich, _namen)
	tafel.visible = an
	anzeige.verdeckt = an


# Online

## Der eigene Stand, beim Gastgeber auch der seiner Bots
func _sende(dt: float) -> void:
	_takt += dt
	if _takt < SENDETAKT * 0.9:
		return
	_takt = 0.0
	_melde_werte()
	for s in duell.spieler:
		if not s.fern and s.dabei and (s.lebt or not duell.belagerung() or s.nr == ich):  # Gefallene Bots schweigen, bis der nächste ihren Platz nimmt
			_sende_einen(s)


## Treffer und Schaden kennt nur der Rechner des Schützen. Für die Übersicht der anderen schickt er sie jede Sekunde, wenn sich etwas geändert hat.
func _melde_werte() -> void:
	_werte_t += SENDETAKT
	if _werte_t < 1.0:
		return
	_werte_t = 0.0
	for s in duell.spieler:
		var w := [s.schuesse, s.treffer, s.koepfe, roundi(s.schaden)]
		if not s.fern and s.dabei and w != _gemeldet.get(s.nr):
			_gemeldet[s.nr] = w
			Netz.sende_werte(s)


func _sende_einen(s: Spieler) -> void:
	var fl := int(s.boden) | int(s.sprintet) << 1 | int(s.rutscht > 0.0) << 2 | int(s.laden > 0.0) << 3 | int(s.haken != null) << 4 | int(s.will_zielen) << 5 | int(s.messer > 0) << 6 | int(s.klettert) << 7 | int(s.taktisch) << 8
	var h := _haken_spitze(s)
	Netz.sende_stand(s.nr, [_jetzt() + (_fern[s.nr].uhr if s.nr != ich else 0.0), s.ort.x, s.ort.y, s.ort.z, s.tempo.x, s.tempo.y, s.tempo.z, s.yaw, s.pitch + s.rueck.x * 0.5,
		s.duck, s.anlegen, s.leben if s.lebt else 0.0, fl, duell.runde, h.x, h.y, h.z])


func _zeige_anderen(g: Spieler) -> void:
	var f := _fern[g.nr]
	if f.gleiter.leer() or not g.dabei or duell.belagerung() and g.nr % 2 == 1 and not g.lebt:
		return
	var w := f.gleiter.lies(_jetzt())
	g.verschollen = f.gleiter.stockt(_jetzt())
	if g.verschollen and duell.phase == Duell.KAMPF and g.lebt:
		f.stockt += get_process_delta_time()
		if f.stockt > 0.4:
			anzeige.text("", "Verbindung zu %s stockt" % _name(g.nr) if duell.zu_viert() else "Verbindung stockt", 0.3)
	else:
		f.stockt = 0.0
	if int(w[13]) != duell.runde:
		return  # Nachricht aus der alten Runde
	var fl := int(w[12])
	var fiel := -g.tempo.y
	var war := [g.boden, g.rutscht > 0.0, g.laden > 0.0, f.seil]
	g.ort = Vector3(clampf(w[1], -karte.halb_x, karte.halb_x), clampf(w[2], 0.0, 12.0), clampf(w[3], -karte.halb_z, karte.halb_z))
	g.tempo = Vector3(w[4], w[5], w[6]).limit_length(40.0)
	g.yaw = w[7]
	g.pitch = clampf(w[8], -1.54, 1.54)
	g.duck = clampf(w[9], 0.0, 1.0)
	g.anlegen = clampf(w[10], 0.0, 1.0)
	g.leben = clampf(w[11], 0.0, g.max_leben)
	g.boden = fl & 1
	g.sprintet = fl & 2
	g.taktisch = g.sprintet and fl & 256
	g.rutscht = 1.0 if fl & 4 else 0.0
	if not fl & 8:
		g.laden = 0.0
	elif g.laden <= 0.0:  # übertragen wird nur, dass er lädt. Den Fortschritt für die Killcam rechnen wir selbst mit
		g.laden_dauer = maxf(0.1, float(g.waffe["nachladen"]) / g.tempo_wert())
		g.laden = g.laden_dauer
	else:
		g.laden = maxf(0.001, g.laden - get_process_delta_time())
	f.seil = fl & 16
	g.will_zielen = fl & 32  # für die Killcam
	g.messer = 1 if fl & 64 else 0
	if fl & 128 and not g.klettert and g.lebt:
		_ton(g.nr, "rutschen", 0.4)
	g.klettert = fl & 128
	f.seil_ort = Vector3(w[14], w[15], w[16]).limit_length(120.0)
	if g.lebt and g.leben > 0.0:
		_andere_toene(g, war, fiel)
	if g.leben <= 0.0 and duell.phase != Duell.COUNTDOWN:
		_anderer_zerspringt(g.nr)
	if g.boden and g.lebt and g.rutscht <= 0.0:
		g.schritt += g.flach() * get_process_delta_time()
		if g.schritt > (2.5 if g.sprintet else 1.9):
			g.schritt = 0.0
			_laufstaub(g)
			if g.duck < 0.5:
				_schritt_ton(g.nr)


## Was der Gegner online tut, ist nur an seinem Stand zu erkennen: Kippt ein Zustand, gehört ein Geräusch dazu.
func _andere_toene(g: Spieler, war: Array, fiel: float) -> void:
	if g.boden and not war[0] and fiel > 1.0:
		_lande_ton(g.nr, fiel)
	if g.rutscht > 0.0 and not war[1]:
		_ton(g.nr, "rutschen", 0.6)
	if g.laden > 0.0 and not war[2]:
		_lade_ton(g.nr)
	if _fern[g.nr].seil and not war[3]:
		_ton(g.nr, "haken", 0.6)
	var nass := karte.nass(g.ort.x, g.ort.y, g.ort.z) < 1.0
	if nass and not g.im_wasser:
		_ton(g.nr, "platsch", 0.9 if fiel > 3.0 else 0.5)
	g.im_wasser = nass


## Einmal je Runde: Tod und Stand kommen auf verschiedenen Wegen an, in beliebiger Reihenfolge.
func _anderer_zerspringt(nr: int) -> void:
	var g := duell.spieler[nr]
	g.lebt = false
	if _fern[nr].zersprungen != duell.runde:
		_fern[nr].zersprungen = duell.runde
		_zerspringt(g)


func _fremder_schuss(nr: int, enden: Array) -> void:
	if modus != ONLINE or not duell.spieler[nr].lebt:
		return
	duell.spieler[nr].schutz = 0.0
	if enden.is_empty():
		_zeige_stich(nr, false)
	else:
		_zeige_schuss(nr, enden)


## an: ich oder beim Gastgeber einer seiner Bots
func _schaden_kommt(von: int, an: int, runde: int, sch: float, art: int) -> void:
	if modus != ONLINE or runde != duell.runde or duell.phase != Duell.KAMPF or not duell.spieler[an].lebt or duell.spieler[an].fern:
		return
	sch = minf(sch, Werte.hoechstschaden(duell.spieler[von].waffe))
	if an == ich:
		_ich_getroffen(von, sch)
	duell.spieler[an].faust = art == 2
	duell.spieler[an].getroffen_von = von
	duell.verletze(duell.spieler[an], sch)


func _ich_getroffen(von: int, sch: float) -> void:
	anzeige.wunde(sch, duell.spieler[von].ort - duell.spieler[ich].ort)
	sicht.getroffen(sch)
	Ton.spiele("schmerz", 0.9)
	_ruettle(0.4, clampf(sch / 60.0, 0.3, 1.0), 0.2)


func _phase_kommt(p: Dictionary) -> void:
	if modus == ONLINE and not duell.fuehrt:
		duell.uebernimm(p)


## Eigene Wahl. In der Übung wählt man für sich selbst, der Übungsgegner hat keine Meinung.
func _waehle(r: int) -> void:
	if modus == UEBUNG:
		if duell.waehlt(ich):
			duell.waehle(ich, r)
		elif bots.is_empty():
			duell.waehle(duell.waehler, r)
	elif duell.waehlt(ich) and duell.waehlbar(r, ich if duell.belagerung() else duell.opfer):
		if duell.fuehrt:
			duell.waehle(ich, r)
		else:
			Netz.sende_wahl(duell.runde, r)


func _revanche_wunsch() -> void:
	if duell.phase != Duell.ENDE:
		return
	if modus == UEBUNG:
		duell.beginne()
		return
	_revanche[ich] = true
	Netz.sende_revanche()
	menue.melde("Warte auf die anderen …" if duell.zu_viert() else "Warte auf %s …" % _gegner)
	_revanche_pruefen()


func _revanche_pruefen() -> void:
	if modus == ONLINE and duell.fuehrt and duell.phase == Duell.ENDE and range(duell.spieler.size()).all(func(nr: int) -> bool: return _revanche[nr] or nr in duell.helfer):
		duell.beginne()


# Ereignisse des Duells

## Alles aus der letzten Runde verschwindet
func _raeume_runde() -> void:
	_stelle_flagge()
	_vergiss_revanche()
	_countdown = 0
	_zeitlupe = 0.0
	_zuschau = -1
	for f in _fern:
		f.zersprungen = -1
		f.seil = false
	_kc_aus()
	_flug_aus()
	_aufnahme.leere()
	_bild.heil()
	wahl.hide()
	kartenwahl.hide()
	anzeige.leere()
	effekte.raeume_auf()
	if not pausiert:
		menue.hide()  # sonst bliebe die Tafel vom letzten Duell über der Waffenwahl stehen


func _phase(p: int) -> void:
	if modus == ONLINE and duell.fuehrt:
		Netz.sende_phase(duell.als_nachricht())
	if p == Duell.ENDE:
		_werte_lauf()
	if p in [Duell.WAFFENWAHL, Duell.COUNTDOWN, Duell.KAMPF]:  # LADEN entfällt, wenn die Karte schon im Menü stand
		_umgebung()
	match p:
		Duell.LADEN:
			_raeume_runde()
			_lade_fuers_duell()
		Duell.KARTENWAHL, Duell.KARTENLOS:
			if not kartenwahl.visible:
				_raeume_runde()
				if not pausiert:
					menue.hide()
			kartenwahl.zeige(duell, ich, "" if duell.zu_viert() else _gegner)
			kartenwahl.namen = _namen
			if not fernsteuerung.is_valid():
				Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		Duell.WAFFENWAHL:
			_raeume_runde()
			waffenwahl.zeige(duell, ich, _name(duell.freund(ich).nr) if duell.belagerung() and duell.freund(ich) else "" if duell.zu_viert() else _gegner)
			if not fernsteuerung.is_valid():
				Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		Duell.COUNTDOWN:
			_raeume_runde()
			_lass_los()
			waffenwahl.hide()
			if not pausiert:
				_fange_maus()
			var unter := ""
			if duell.regeln.modus == Regeln.RANDOM:
				var s := duell.spieler[ich]
				unter = "%s   %d HP   %d %% Tempo" % [s.waffe["name"], int(s.max_leben), roundi(s.tempo_wert() * 100)]
			if duell.regeln.modus == Regeln.GUNGAME:
				anzeige.text("Gungame", duell.spieler[ich].waffe["name"], 2.2)
			elif duell.belagerung():
				anzeige.text("Welle %d" % duell.runde, ("%s führt sie an" % Belagerung.boss(duell.runde)["name"]) if Belagerung.boss(duell.runde) else "%d Gegner · %s" % [duell.rest, duell.spieler[ich].waffe["name"]], 2.2)
			elif duell.runde > 1 or modus == UEBUNG or unter:
				anzeige.text("Runde %d" % duell.runde, unter, 2.2 if unter else 1.4)
			_uebung_t = 0.0
		Duell.KAMPF:
			anzeige.text("Los", "", 0.7)
			Ton.spiele("los", 0.8)
		Duell.ENTHUELLT:
			_kc_aus()
			Ton.spiele("upgrade" if duell.besser() else "karte", 0.8)
			wahl.enthuelle(_ergebnis())
			if not pausiert:
				_fange_maus()
		Duell.PAUSE, Duell.ENDE, Duell.WAHL when duell.belagerung():
			_welle_aus(p)
		Duell.PAUSE, Duell.ENDE, Duell.WAHL:
			var ich_war_es := duell.killer == ich
			var gewonnen := _mein_team(duell.killer)
			var nass := duell.letzter >= 0 and duell.spieler[duell.letzter].ertrunken
			if duell.durch_flagge:  # niemand ist gefallen: kein Kranz, keine Killcam
				Ton.spiele("upgrade" if gewonnen else "karte", 0.8)
			elif gewonnen:
				if ich_war_es:
					anzeige.kill_marke(_letzter_kopf)
				Ton.spiele("kill")
				_zeitlupe = 0.62
				_lupe = 0.22
			elif p == Duell.ENDE:
				_zeitlupe = 0.5
				_lupe = 0.3
			_kc_sieger = duell.killer
			_kc_warte = (0.85 if gewonnen else 0.6) + (0.2 if p == Duell.ENDE else 0.0)
			var wir := Duell.team(ich)
			var unter := "%d : %d" % [duell.punkte[wir], duell.punkte[1 - wir]]
			if p == Duell.WAHL and not (modus == UEBUNG and bots.is_empty()):
				unter = "Du wählst" if duell.waehler == ich else "%s wählt" % _name(duell.waehler)
			elif p == Duell.PAUSE and duell.regeln.waehlt() and duell.punkte[Duell.team(duell.killer)] % duell.regeln.takt:
				var n: int = duell.regeln.takt - duell.punkte[Duell.team(duell.killer)] % duell.regeln.takt
				unter = "tribut in %d %s" % [n, "Kill" if n == 1 else "Kills"]
			if nass or duell.durch_flagge:
				_kc_warte = 0.0
			var titel := "Ertrunken" if nass and not gewonnen else ("Kill" if gewonnen else "Getötet")
			if duell.zu_viert():
				titel = "Runde gewonnen" if gewonnen else "Runde verloren"
			if duell.durch_flagge:
				titel = "Flagge erobert" if gewonnen else "Flagge verloren"
			anzeige.text(titel, unter, Wahl.VORLAUF if p == Duell.WAHL else 1.8)
			if p == Duell.WAHL:
				_zeige_wahl()
			if p == Duell.ENDE:
				if duell.regeln.wechsel == Regeln.KARTENWAHL:
					_gespielt[_runde_am_tisch()] = duell.gespielt
				if modus == ONLINE:
					for s in duell.spieler:
						if not s.fern:
							Netz.sende_werte(s)
				_zeige_ende(gewonnen, duell, 1.7 if nass or duell.durch_flagge else 3.9)


# Belagerung

func _kommt(nr: int, ort: Vector3, noch: int) -> void:
	if modus == ONLINE and duell.fuehrt:
		Netz.sende_dazu(nr, duell.runde, ort, noch)
	_besetze_horde(duell.spieler[nr])
	_fern[nr].gleiter.leere()
	_fern[nr].zersprungen = -1
	_fern[nr].stockt = 0.0
	effekte.staub(ort + Vector3(0, 0.1, 0))


## Der Boss hat seine eigene Figur. Fällt er, gehört der Platz wieder einem gewöhnlichen Bot.
func _besetze_horde(s: Spieler) -> void:
	figuren[s.nr].visible = false
	if s.boss:
		figuren[s.nr] = _bosse[s.boss]
		_namen[s.nr] = Belagerung.boss(duell.runde)["name"]
		anzeige.text(_namen[s.nr], "", 1.6)
		Ton.spiele("karte")
	elif _bosse.values().has(figuren[s.nr]):
		_besetze_team(s.nr, Figur.GESTALTEN.keys()[(s.nr + 1) % Figur.GESTALTEN.size()])
		_namen[s.nr] = "Barbar"


## Die Welle ist geschafft oder alle sind gefallen
func _welle_aus(p: int) -> void:
	var geschafft := p != Duell.ENDE
	if geschafft:
		if duell.killer == ich and duell.fuehrt:  # ein Gast hat seinen Kill schon gesehen
			anzeige.kill_marke(_letzter_kopf)
			Ton.spiele("kill")
		_zeitlupe = 0.62
		_lupe = 0.22
	var unter := ("Ihr wählt beide" if duell.freund(ich) else "Du wählst") if p == Duell.WAHL else ""
	if geschafft:
		anzeige.text("Welle geschafft", unter, Wahl.VORLAUF if p == Duell.WAHL else 1.8)
	else:
		anzeige.text("Überrannt", "in Welle %d" % duell.runde, 1.8)
	if p == Duell.WAHL:
		_zeige_wahl()
	if p == Duell.ENDE:
		if modus == ONLINE:
			for s in duell.spieler:
				if not s.fern and s.nr % 2 == 0 and s.dabei:
					Netz.sende_werte(s)
		_zeige_ende(false, duell, 1.9)


## Zu viert: Einer ist gefallen, die Runde läuft weiter
func _gefallen(nr: int) -> void:
	if duell.belagerung() and nr % 2 == 1:
		if duell.killer == ich and duell.phase == Duell.KAMPF:
			anzeige.kill_marke(_letzter_kopf)
			Ton.spiele("kill", 0.8)
		if duell.spieler[nr].boss and duell.phase == Duell.KAMPF:
			anzeige.text("", "%s ist gefallen" % _name(nr), 1.6)
		return
	if duell.phase != Duell.KAMPF or duell.regeln.modus == Regeln.GUNGAME or not duell.im_team(Duell.team(nr)).any(func(x: Spieler) -> bool: return x.lebt):
		return
	var s := duell.spieler[nr]
	if nr == ich:
		anzeige.text("Ertrunken" if s.ertrunken else "Getötet", "" if s.ertrunken else "von %s" % _name(duell.killer), 1.6)
	elif s.ertrunken:
		anzeige.text("", "%s ist ertrunken" % _name(nr), 1.6)
	elif duell.killer == ich:
		anzeige.kill_marke(_letzter_kopf)
		Ton.spiele("kill")
		anzeige.text("", "%s getötet" % _name(nr), 1.4)
	else:
		anzeige.text("", "%s tötet %s" % [_name(duell.killer), _name(nr)], 1.6)


# Flagge

## Zu Beginn der Runde an ihren Platz. Gebaut ist sie seit dem Start des Spiels.
func _stelle_flagge() -> void:
	var o := duell.flagge if modus != MENUE and duell.phase != Duell.LADEN else Vector3.INF
	_flagge.visible = o.is_finite()
	_flagge_frei = false
	_flagge_wer = Duell.NIEMAND
	_flagge_ansage = 0.0
	if _flagge.visible:
		_flagge.position = o
		_flagge.scale = Vector3.ONE * duell.karte.flaggen_groesse[duell.flaggen_platz]
		_flagge.stelle(Flagge.NIEMAND, 0.0)


func _zeige_flagge(dt: float) -> void:
	anzeige.flagge = Vector3.INF
	if not _flagge.visible:
		return
	_flagge_ansage -= dt
	var stand := duell.flaggen_stand if Duell.team(ich) == 0 else -duell.flaggen_stand
	var wem := Flagge.NIEMAND if absf(stand) < 0.001 else Flagge.ICH if stand > 0.0 else Flagge.GEGNER
	_flagge.stelle(wem, absf(stand))
	if duell.phase == Duell.KAMPF and duell.flagge_offen() and not _flagge_frei:
		_flagge_frei = true
		anzeige.text("", "Flagge frei: %d Sekunden halten" % duell.flagge_dauer, 1.8)
		Ton.spiele("los", 0.5)
	if duell.phase != Duell.KAMPF and duell.phase != Duell.COUNTDOWN:
		return
	anzeige.flagge = _flagge.position
	anzeige.flaggen_hoch = _flagge.scale.y
	anzeige.flaggen_wem = wem
	anzeige.flaggen_anteil = absf(stand)
	anzeige.flaggen_lage = ""
	var hier := duell.phase == Duell.KAMPF and duell.bei_flagge(duell.spieler[ich])
	if not duell.flagge_offen():
		if hier:
			anzeige.flaggen_lage = "Frei in %d" % ceili(duell.flagge_ab - duell.uhr)
	elif duell.flaggen_wer == Duell.BEIDE:
		anzeige.flaggen_lage = "Umkämpft"
	elif duell.flaggen_wer == Duell.team(ich):
		anzeige.flaggen_lage = "Du eroberst die Flagge" if duell.bei_flagge(duell.spieler[ich]) or not duell.zu_viert() else "%s erobert die Flagge" % _name(duell.freund(ich).nr)
	elif duell.flaggen_wer == 1 - Duell.team(ich):
		if duell.zu_viert():
			anzeige.flaggen_lage = "Die Gegner holen sie zurück" if wem == Flagge.ICH else "Die Gegner erobern die Flagge"
		else:
			anzeige.flaggen_lage = ("%s holt sie zurück" if wem == Flagge.ICH else "%s erobert die Flagge") % _gegner


## Der Gastgeber meldet jeden Stand weiter. Zu hören ist nur, wenn einer anfängt.
func _flagge_neu(stand: float, wer: int) -> void:
	if modus == ONLINE and duell.fuehrt:
		Netz.sende_flagge(duell.runde, stand, wer)
	if wer != _flagge_wer and wer in [0, 1] and _flagge_ansage <= 0.0:
		_flagge_ansage = 1.5
		Ton.spiele("aufheben" if wer == Duell.team(ich) else "karte", 0.8)
	_flagge_wer = wer


## Gungame: Es geht ohne Pause weiter, die nächste Flagge steht schon
func _flagge_geholt(nr: int) -> void:
	if modus == ONLINE and duell.fuehrt:
		Netz.sende_phase(duell.als_nachricht())
	_stelle_flagge()
	Ton.spiele("upgrade" if _mein_team(nr) else "karte", 0.8)
	if not _mein_team(nr):
		anzeige.text("", "%s haben die Flagge erobert" % _gegner if duell.zu_viert() else "%s hat die Flagge erobert" % _gegner, 1.6)
		return
	var waffe: String = Werte.waffe(duell.leiter_waffe(ich))["name"]
	anzeige.text("Flagge erobert", ("Letzte Waffe: %s" if duell.punkte[Duell.team(ich)] == duell.ziel - 1 else "%s") % waffe, 1.6)


## Gungame: Der Kampf läuft weiter, also keine Zeitlupe und keine Killcam
func _abschuss_gungame(nr: int) -> void:
	if modus == ONLINE and duell.fuehrt:
		Netz.sende_phase(duell.als_nachricht())
	var s := duell.spieler[nr]
	var waffe: String = Werte.waffe(duell.leiter_waffe(ich))["name"]
	var letzte: int = duell.ziel - 1
	var wir := Duell.team(ich)
	if nr == ich:
		var unter := "Zurück auf %s" % waffe if s.faust or s.ertrunken else ("%s haben die letzte Waffe" if duell.zu_viert() else "%s hat die letzte Waffe") % _gegner if duell.punkte[1 - wir] == letzte else ""
		anzeige.text("Ertrunken" if s.ertrunken else "Getötet", unter, 1.8)
		return
	if s.ertrunken:
		anzeige.text("", "%s ist ertrunken" % _name(nr), 1.6)
		return
	if _mein_team(nr):
		anzeige.text("", "%s ist gefallen" % _name(nr), 1.4)
		return
	if duell.killer == ich:
		anzeige.kill_marke(_letzter_kopf)
		Ton.spiele("kill")
	if s.faust:
		anzeige.text("", "%s fällt eine Waffe zurück" % _name(nr), 1.6)
	else:
		anzeige.text("", ("Letzte Waffe: %s" if duell.punkte[wir] == letzte else "%s") % waffe, 1.4)


func _wieder_da(wer: Array) -> void:
	if modus == ONLINE and duell.fuehrt:
		Netz.sende_phase(duell.als_nachricht())
	_aufnahme.leere()  # die Killcam am Ende soll nicht über das Wiederkommen springen
	if ich in wer:
		anzeige.leere()
		anzeige.text("", duell.spieler[ich].waffe["name"], 1.2)
		sicht.springe(duell.spieler[ich])


func _zeige_wahl() -> void:
	if duell.belagerung():  # jeder für sich
		var f := duell.freund(ich)
		var noch := "%s wählt noch …" % _name(f.nr) if f else ""
		wahl.zeige(duell, duell.waehlt(ich), "Wähle dein Upgrade" if duell.waehlt(ich) else noch, ich, noch if f and duell.waehlt(f.nr) else "")
		if wahl.darf and not fernsteuerung.is_valid():
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		return
	var darf := duell.waehler == ich or (modus == UEBUNG and bots.is_empty())
	var titel := "%s wählt …" % _name(duell.waehler)
	var fuer_uns := _mein_team(duell.opfer)
	if duell.besser() and darf:
		titel = "Wähle dein Upgrade" if fuer_uns else "Upgrade für den Bot"
	elif darf and duell.zu_viert():
		titel = "Was verliert ihr beide?" if fuer_uns else "Was verlieren die Gegner?"
	elif darf:
		titel = "Was verlierst du?" if duell.opfer == ich else "Was verliert %s?" % ("der Bot" if modus == UEBUNG else _gegner)
	wahl.zeige(duell, darf, titel)
	if wahl.darf and not fernsteuerung.is_valid():
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _ergebnis() -> String:
	if duell.belagerung():
		return "  ·  ".join(duell.im_team(0).filter(func(s: Spieler) -> bool: return duell.gewaehlt(s.nr) >= 0).map(func(s: Spieler) -> String:
			return "%s: %s" % ["Du" if s.nr == ich else _name(s.nr), _stufenwert(s, duell.gewaehlt(s.nr))]))
	var wert := _stufenwert(duell.spieler[duell.opfer], duell.reihe)
	return "%s: %s" % [("Ihr beide" if duell.freund(ich) else "Du") if _mein_team(duell.opfer) else _gegner, wert]


func _stufenwert(s: Spieler, r: int) -> String:
	var st: int = s.stufen[r]
	return ["%d %% Tempo" % roundi(Werte.TEMPO_STUFEN[st] * 100), "%d HP" % int(Werte.LEBEN_STUFEN[st]), str(Werte.waffe(duell.waffe_der_stufe(st))["name"])][r]


func _zeige_ende(gewonnen: bool, d: Duell, warte: float) -> void:
	var gilt := func() -> bool: return d == duell and duell.phase == Duell.ENDE and modus != MENUE
	await get_tree().create_timer(warte).timeout
	if not gilt.call():
		return
	_blende_auf(1.0, 0.3)
	await get_tree().create_timer(0.35).timeout
	if not gilt.call():
		return
	pausiert = false
	menue.hide()
	_kc_aus()
	_flug_an()
	_blende_auf(0.0, 0.9)
	Ton.spiele("sieg" if gewonnen else "niederlage", 0.8)
	await get_tree().create_timer(1.3).timeout  # erst gehört das Bild einen Moment der Karte allein
	if not gilt.call():
		return
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var lang := duell.regeln.serie > 1
	var titel := "Gewonnen" if gewonnen else "Verloren"
	if lang:
		titel = ("Serie " if duell.serie_vorbei() else "Duell ") + titel.to_lower()
	var stand := duell.duelle if lang and duell.serie_vorbei() else duell.punkte
	if duell.belagerung():
		menue.ende("Bis Welle", str(duell.runde), _werte(duell.spieler[ich]), "Nochmal")
	else:
		menue.ende(titel, "%d : %d" % [stand[Duell.team(ich)], stand[1 - Duell.team(ich)]], _werte(duell.spieler[ich]), "Revanche" if duell.serie_vorbei() else "Nächstes Duell")
	if true in _revanche:
		menue.melde(_bereit_text())


## Was auf der Tafel unter dem Ergebnis steht
func _werte(s: Spieler) -> Array:
	var l := [["Trefferquote", "%d %%" % roundi(100.0 * s.treffer / s.schuesse if s.schuesse else 0.0)], ["Kopftreffer", str(s.koepfe)], ["Schaden", str(roundi(s.schaden))]]
	if duell.zu_viert():  # alle vier mit ihren Kills, das eigene Team zuerst
		var alle := duell.im_team(Duell.team(ich))
		if not duell.belagerung():
			alle += duell.feinde(ich)
		alle.reverse()
		for x in alle:
			l.push_front([_name(x.nr), "%d %s" % [x.kills, "Kill" if x.kills == 1 else "Kills"]])
	elif duell.regeln.serie > 1:
		l.push_front(["Kills", str(s.kills)])
	if duell.regeln.serie > 1:
		if not duell.serie_vorbei():
			l.push_front(["Serie", "%d : %d" % [duell.duelle[Duell.team(s.nr)], duell.duelle[1 - Duell.team(s.nr)]]])
	return _rekordzeilen + l


func _bereit_text() -> String:
	if duell.zu_viert():
		var n := range(duell.spieler.size()).filter(func(nr: int) -> bool: return _revanche[nr] or nr in duell.helfer).size()
		return "%s ist bereit." % _name(duell.freund(ich).nr) if duell.belagerung() else "%d von 4 sind bereit." % n
	return "%s will eine Revanche." % _gegner if duell.serie_vorbei() else "%s ist bereit." % _gegner


# Kameraflug am Ende eines Duells

func _flug_an() -> void:
	effekte.raeume_auf()
	wahl.hide()
	tafel.hide()
	_verstecke_figuren()
	sicht.zeige_waffe(false)
	anzeige.leere()
	anzeige.hide()
	_flug = 0.0
	_fliege(0.0)


func _fliege(dt: float) -> void:
	_flug += dt
	_bild.film = karte.zeit + _flug  # Flöße treiben weiter
	Flug.stelle(sicht, karte.id, _flug, 0.24)


func _flug_aus() -> void:
	_blende_auf(0.0, 0.0)
	if _flug < 0.0:
		return
	_flug = -1.0
	_bild.film = -1.0
	anzeige.show()
	sicht.zeige_waffe(modus != MENUE)


## Dunkelt das Bild unter den Menüs ab oder gibt es wieder frei
func _blende_auf(dunkel: float, dauer: float) -> void:
	if _blendet:
		_blendet.kill()
	if dauer <= 0.0:
		_blende.modulate.a = dunkel
		return
	_blendet = create_tween()
	_blendet.tween_property(_blende, "modulate:a", dunkel, dauer).set_trans(Tween.TRANS_SINE)


## Durch wessen Augen man gerade schaut: die eigenen oder in der Killcam die des Killers
func _augen() -> int:
	return _aufnahme.killer if _kc else (-1 if modus == MENUE else _zuschau if _zuschau >= 0 else ich)


func _koerper(nr: int) -> Spieler:
	return _aufnahme.koerper[nr] if _kc else duell.spieler[nr]


func _ton(nr: int, n: String, laut: float) -> void:
	if _kc_warte > 0.0 or duell.phase == Duell.KAMPF:
		_merke(nr, _ton_jetzt.bind(nr, n, laut))
	_ton_jetzt(nr, n, laut)


func _ton_jetzt(nr: int, n: String, laut: float) -> void:
	var selbst := nr == _augen()
	Ton.spiele(n, laut if selbst else minf(1.0, laut * 1.6), null if selbst else _koerper(nr).ort + Vector3(0, 1, 0))


## Schritte klingen nach dem Boden. Der Gegner ist deutlich lauter als man selbst, damit man ihn orten kann.
func _schritt_ton(nr: int, laut := 1.0) -> void:
	_ton(nr, "schritt_" + karte.tritt_bei(duell.spieler[nr].ort), (0.4 if nr == ich else 0.3 if _mein_team(nr) and modus != MENUE else 0.56) * laut)


func _lande_ton(nr: int, wucht: float) -> void:
	_ton(nr, "landung", clampf(wucht / 9.0, 0.25, 0.9))
	_schritt_ton(nr, 1.1)


## Nachladen besteht aus Einzelteilen und dauert genau so lang wie das Laden selbst.
func _lade_ton(nr: int) -> void:
	var s := duell.spieler[nr]
	var id := str(s.waffe["id"])
	var d := duell
	var runde := duell.runde
	for t: Array in Ton.ladefolge(id, float(s.waffe["nachladen"]) / s.tempo_wert()):
		get_tree().create_timer(t[0], false).timeout.connect(func() -> void:
			if d == duell and (runde == duell.runde or d.regeln.modus == Regeln.GUNGAME) and s.lebt and s.laden > 0.0 and s.waffe["id"] == id:
				_ton(nr, t[1], 0.7))


## Der Gegner wird online leicht verzögert gezeigt, also auch seine Schüsse in der Killcam.
func _merke(nr: int, was: Callable) -> void:
	if not _kc and duell.phase == Duell.KAMPF and not duell.belagerung():
		_aufnahme.merke(_spielzeit + (_fern[nr].gleiter.verzug() if modus == ONLINE and duell.spieler[nr].fern else 0.0), was)


func _schuss(nr: int, enden: Array) -> void:
	_zeige_schuss(nr, enden)
	if nr == ich and enden.any(func(e: Array) -> bool: return e[2] == 3):
		anzeige.abgewehrt_marke()
	if modus == ONLINE:
		Netz.sende_schuss(nr, enden)


## Rückstoß, Mündungsfeuer und Knall. Gibt den Ort der Mündung zurück.
func _abschuss(nr: int) -> Vector3:
	var w := _koerper(nr).waffe
	if nr == ich:  # schwere Waffen rütteln stärker und länger
		_ruettle(0.25, clampf(float(w["stoss"]) * 7.0, 0.1, 0.85), 0.07 + float(w["stoss"]))
	var von: Vector3
	if nr == _augen():
		sicht.nimm(w["id"])
		sicht.schuss(not w["leise"])
		von = sicht.muendung()
	else:
		figuren[nr].nimm(w["id"])
		if not w["leise"]:
			figuren[nr].stoss()
		von = figuren[nr].muendung()
	if not w["leise"]:
		effekte.leuchte(nr, von)
		effekte.pulverdampf(von)
	if nr == _augen():
		Ton.spiele("schuss_" + str(w["id"]), 0.75)
	elif not w["leise"]:  # die Armbrust hört nur, wer sie abschießt
		Ton.spiele("schuss_" + str(w["id"]), 1.0, von)
	if w["repetiert"] or w["id"] == "dachs":  # Durchladen: Geräusch gleich mit Vorlauf, Hülse später
		_ton_jetzt(nr, "kammer" if w["repetiert"] else "pumpe", 0.5)
		if nr == _augen():
			get_tree().create_timer(0.4).timeout.connect(_huelse.bind(w["id"]))
	elif nr == _augen():
		_huelse(w["id"])
	return von


func _huelse(id: String) -> void:
	if modus != MENUE and sicht.modell.id == id and sicht.modell.huelse.is_finite():
		effekte.huelse(sicht.global_transform * (sicht.modell.position + sicht.modell.basis * sicht.modell.huelse), sicht.basis, _koerper(_augen()).tempo)


## enden: je Kugel [Ort, Normale, Art]. Art: 0 = Wand, 1 = Spieler, 2 = Himmel, 3 = von Pfanne oder Schild abgewehrt
func _zeige_schuss(nr: int, enden: Array) -> void:
	_merke(nr, _zeige_schuss.bind(nr, enden))
	var von := _abschuss(nr)
	var toene := 0
	for e: Array in enden:
		var ende: Vector3 = e[0]
		effekte.spur(von, ende)
		if e[2] == 0:
			var stoff := karte.stoff_bei(ende - e[1] * 0.02)
			effekte.einschlag(ende, e[1], stoff != "weich" and karte.tempo_bei(ende, 0.05) == 0.0, stoff)
			if toene < 2 and ende.distance_to(sicht.position) < 14.0:
				toene += 1
				Ton.spiele("weich" if ende.y < 0.03 and karte.tritt_bei(ende) != "stein" else stoff, 0.5, ende)
		elif e[2] == 1 and nr == _augen():
			effekte.blut(ende, (von - ende).normalized())
		elif e[2] == 3:
			effekte.einschlag(ende, e[1], false, "metall")
			if toene < 1:
				toene += 1
				_pfanne_klingt(duell.feind_bei(nr, ende).nr, ende, 0.9)


## Etwas prallt an der Pfanne oder dem Schild von nr ab
func _pfanne_klingt(nr: int, ort: Vector3, laut: float) -> void:
	if _koerper(nr).hat_schild():
		Ton.spiele("metall", laut, ort)
		laut *= 0.5
	Ton.spiele("klonk", laut, ort)
	if nr == _augen():
		sicht.getroffen(9.0)
		_ruettle(0.5, 0.3, 0.12)


func _block(nr: int, ort: Vector3, n: Vector3) -> void:
	var schuetzen := duell.feinde(nr)
	_merke(ich if schuetzen.any(func(s: Spieler) -> bool: return s.nr == ich) else schuetzen[0].nr, _block.bind(nr, ort, n))
	effekte.einschlag(ort, n, false, "metall")
	_pfanne_klingt(nr, ort, 0.9)


## Die geworfene Pfanne schlägt irgendwo auf
func _zeige_klonk(nr: int, ort: Vector3, n: Vector3, laut: float) -> void:
	_merke(nr, _zeige_klonk.bind(nr, ort, n, laut))
	effekte.einschlag(ort, n, false, "metall")
	Ton.spiele("klonk", laut, ort)


func _stich(nr: int, trifft: bool) -> void:
	_zeige_stich(nr, trifft)
	if modus == ONLINE:
		Netz.sende_schuss(nr, [])


func _zeige_stich(nr: int, trifft: bool) -> void:
	_merke(nr, _zeige_stich.bind(nr, trifft))
	if nr == _augen():
		sicht.hieb()
	else:
		figuren[nr].hieb()
	_ton_jetzt(nr, "hieb", 0.6)
	if trifft:
		var g := _koerper(duell.feind_bei(nr, _koerper(nr).ort).nr)
		effekte.blut(g.brust(), (_koerper(nr).brust() - g.brust()).normalized())
		if _koerper(nr).waffe["id"] in ["karpfen", "igel"]:
			_ton_jetzt(nr, "klonk", 0.9)


func _schlag(nr: int, trifft: bool) -> void:
	_zeige_schlag(nr, trifft)
	if modus == ONLINE:
		Netz.sende_schlag(nr)


func _zeige_schlag(nr: int, trifft: bool) -> void:
	_merke(nr, _zeige_schlag.bind(nr, trifft))
	if nr == _augen():
		sicht.schlag()
	else:
		figuren[nr].schlag()
	_ton_jetzt(nr, "hieb", 0.5)
	if trifft:
		_ton_jetzt(nr, "fleisch", 0.8)


func _wurf(g: Geschoss) -> void:
	_zeige_wurf(g.nr, g.art)
	if not g.fern and modus == ONLINE:
		Netz.sende_wurf(g)


func _zeige_wurf(nr: int, art: int) -> void:
	_merke(nr, _zeige_wurf.bind(nr, art))
	if art in [Werte.BOLZEN, Werte.RAKETE]:
		_abschuss(nr)
		return
	if nr == _augen():
		sicht.wirf()
	else:
		figuren[nr].hieb()
	_ton_jetzt(nr, "hieb", 0.7)
	if art in [Werte.GRANATE, Werte.RAUCH]:
		_ton_jetzt(nr, "stift", 0.6)


func _geschoss_ende(g: Geschoss, was: int, n: Vector3) -> void:
	if not g.fern and modus == ONLINE:
		Netz.sende_ende(g, was, n)
	if was == Geschoss.WEG:
		if g.steckt and g.nr == ich:
			Ton.spiele("aufheben", 0.8)
		return
	if g.art == Werte.PFANNE and was == Geschoss.STECKT:
		_zeige_klonk(g.nr, g.ort, n, 0.5)
		return
	_zeige_einschlag(g.nr, g.ort, was, n, g.art == Werte.GRANATE)


func _zeige_einschlag(nr: int, ort: Vector3, was: int, n: Vector3, granate := false) -> void:
	_merke(nr, _zeige_einschlag.bind(nr, ort, was, n, granate))
	match was:
		Geschoss.KNALL:
			effekte.knall(ort, n, granate)
			Ton.spiele("knall", 1.0, ort)
			var weit := ort.distance_to(sicht.position)
			var spuerbar := 18.0 if granate else 12.0
			if weit < spuerbar:
				sicht.getroffen((42.0 if granate else 30.0) * (1.0 - weit / spuerbar))
				_ruettle(0.6, 1.0 - weit / spuerbar, 0.35)
		Geschoss.STECKT:
			effekte.einschlag(ort, n, false)
			Ton.spiele("steckt", 0.7, ort)
		Geschoss.FLEISCH:
			effekte.blut(ort, n)
			Ton.spiele("fleisch", 0.7, ort)
		Geschoss.NEBEL:
			Ton.spiele("zischen", 0.8, ort)


func _treffer(von: int, an: int, sch: float, kopf: bool) -> void:
	if duell.spieler[an].fern:
		Netz.sende_schaden(von, an, duell.runde, sch, 2 if duell.spieler[an].faust else int(kopf))
	elif an == ich:
		_ich_getroffen(von, sch)
	if von != ich:
		return
	_letzter_kopf = kopf
	anzeige.getroffen_marke(kopf)
	Ton.spiele("kopf" if kopf else "treffer", 0.8)


func _tod(nr: int) -> void:
	_zerspringt(duell.spieler[nr])
	var s := duell.spieler[nr]
	if modus == ONLINE:
		Netz.sende_tod(nr, duell.runde, 1 if s.ertrunken else 2 if s.faust else 0, s.getroffen_von)
		if not duell.fuehrt and duell.zu_viert():  # der Gastgeber erfährt es über das Signal gefallen
			_gefallen.call_deferred(nr)


## Ein Standbild zerspringt wie ein Spieler
func _zeige_bruch(nr: int) -> void:
	var s := Spieler.new(0)
	s.ort = _bild.zerbrich(nr)
	effekte.zerspringe(s)
	Ton.spiele("bruch", 0.9, s.ort + Vector3(0, 1, 0))


func _zerspringt(s: Spieler) -> void:
	effekte.zerspringe(s, Belagerung.boss(duell.runde)["stein"] if s.boss else Effekte.MARMOR)
	Ton.spiele("bruch", 0.9, s.ort + Vector3(0, 1, 0))


## Bots drücken ihre Tasten und treffen ihre Wahl
func _bots_spielen(dt: float) -> void:
	for b in bots:
		b.denke(dt)
		b.entscheide(dt)


# Übungsziel: Der Gegner läuft umher, schießt aber nicht

func _uebungsgegner(g: Spieler, dt: float) -> void:
	if duell.phase == Duell.WAFFENWAHL and duell.arena[g.nr] < 0:
		duell.waehle_waffe(g.nr, randi() % Werte.WAFFEN.size())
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
