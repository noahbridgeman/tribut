extends Node
## Eine Seite eines Online-Duells ohne Bild. tests/netz.sh startet beide Seiten.
## Aufruf: Godot --headless --path . res://tests/netz_seite.tscn -- host|gast <Codedatei> [weitergeleitet|wlan|dritter|netz|offen]

var duell: Duell
var gleiter := Gleiter.new()
var ich := 0
var takt := 0.0
var gestartet := false
var staende := 0
var ende := 35.0


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	ich = 0 if a[0] == "host" else 1
	var art := a[2] if a.size() > 2 else ""
	duell = Duell.new(Karte.lade("rom"))
	duell.ziel = 2
	duell.fuehrt = ich == 0
	duell.spieler[1 - ich].fern = true
	Netz.mein_name = "Host" if ich == 0 else "Gast"
	Netz.vermittler = "" if art in ["wlan", "netz", "offen"] else "127.0.0.1"
	if OS.has_environment("BRETT"):
		Netz.treff.bretter = [OS.get_environment("BRETT")]
	ende += float(OS.get_environment("SPAET")) + (20.0 if Netz.vermittler.is_empty() else 0.0)
	Netz.internet = art in ["netz", "offen"]
	if art == "weitergeleitet":
		Netz.wege = ["weitergeleitet"]
	Netz.getrennt.connect(func(g: String) -> void: schluss("GETRENNT " + g, 0 if art == "dritter" and g == Netz.M_VOLL else 1))
	Netz.verbunden.connect(func(n: String) -> void:
		print("verbunden mit ", n, " über ", Netz.weg, " nach %.1f s" % (Time.get_ticks_msec() / 1000.0))
		gestartet = true
		if ich == 0:
			duell.beginne())
	Netz.stand_da.connect(func(_nr: int, w: PackedFloat64Array) -> void:
		staende += 1
		gleiter.dazu(w, Time.get_ticks_usec() / 1e6))
	Netz.schaden_da.connect(func(_von: int, _an: int, r: int, s: float, _k: int) -> void:
		if r == duell.runde:
			duell.verletze(duell.spieler[ich], s))
	Netz.tod_da.connect(func(_nr: int, r: int, _e: int, _von: int) -> void:
		if r == duell.runde:
			duell.zaehle_tod(1))
	duell.phase_neu.connect(func(_p: int) -> void:
		if ich == 0:
			Netz.sende_phase(duell.als_nachricht()))
	Netz.phase_da.connect(duell.uebernimm)
	Netz.wahl_da.connect(func(_nr: int, r: int, reihe: int) -> void:
		if r == duell.runde:
			duell.waehle(1, reihe))
	duell.regeln.gemischt = 0
	duell.treffer.connect(func(_v: int, _a: int, s: float, k: bool) -> void: Netz.sende_schaden(ich, 1 - ich, duell.runde, s, int(k)))
	duell.tod.connect(func(nr: int) -> void:
		if ich == 1 and nr == 1:
			Netz.sende_tod(nr, duell.runde))
	if ich == 0:
		Netz.code_da.connect(func(c: String, _w: bool) -> void:
			print("Code ", c)
			var f := FileAccess.open(a[1], FileAccess.WRITE)
			f.store_string("127.0.0.1" if art == "wlan" else (Netz.treff._kennung if art == "offen" else c)))
		Netz.eroeffnen(art == "offen", "hafen", 1)
	elif art == "offen":
		var kennung := FileAccess.get_file_as_string(a[1])
		Netz.offene_da.connect(func(l: Array, _da: bool) -> void:
			for e: Dictionary in l:
				if e["kennung"] == kennung and not gestartet and not Netz.multiplayer.multiplayer_peer is ENetMultiplayerPeer:
					print("nach %.1f s in der Liste: " % (Time.get_ticks_msec() / 1000.0), e)
					Netz.beitreten_offen(kennung))
		Netz.suche(true)
	else:
		Netz.beitreten(FileAccess.get_file_as_string(a[1]))


func schluss(t: String, code: int) -> void:
	print(t)
	set_process(false)
	await get_tree().create_timer(0.3).timeout
	get_tree().quit(code)


func _process(dt: float) -> void:
	ende -= dt
	if ende < 0.0:
		schluss("ZEIT ABGELAUFEN gestartet %s Runde %d Phase %d Stände %d" % [gestartet, duell.runde, duell.phase, staende], 1)
		return
	if not gestartet:
		return
	var s := duell.spieler[ich]
	var g := duell.spieler[1 - ich]
	if not gleiter.leer():
		var w := gleiter.lies(Time.get_ticks_usec() / 1e6)
		g.ort = Vector3(w[1], w[2], w[3])
		g.lebt = w[11] > 0.0 and int(w[13]) == duell.runde
	# Zum Treffen in die freie Mitte gestellt, der Gastgeber schießt schneller
	if duell.phase == Duell.KAMPF:
		if duell.uhr < 0.1:
			s.ort = Vector3(-11, 0, -4) if ich == 0 else Vector3(-11, 0, 2)
		var z := (g.ort + Vector3(0, 1.2, 0)) - s.auge()
		s.yaw = atan2(-z.x, -z.z)
		s.pitch = atan2(z.y, Vector2(z.x, z.z).length())
		s.will_zielen = true
		s.will_feuern = duell.uhr > (0.6 if ich == duell.runde % 2 else 1.6)
	if duell.phase == Duell.WAHL and duell.waehler == ich and duell.uhr < 11.5:
		if ich == 0:
			duell.waehle(0, 1)
		else:
			Netz.sende_wahl(duell.runde, 1)
	duell.tick(dt)
	takt += dt
	if takt > 1.0 / 60.0:
		takt = 0.0
		Netz.sende_stand(ich, [Time.get_ticks_usec() / 1e6, s.ort.x, s.ort.y, s.ort.z, s.tempo.x, s.tempo.y, s.tempo.z,
			s.yaw, s.pitch, s.duck, s.anlegen, s.leben, 0.0, duell.runde, 0.0, 0.0, 0.0])
	if duell.phase == Duell.ENDE and duell.sieger >= 0:
		gestartet = false
		schluss("FERTIG Sieger %d Punkte %s Runden %d Stufen %s %s Stände %d" % [duell.sieger, duell.punkte, duell.runde, duell.spieler[0].stufen, duell.spieler[1].stufen, staende], 0)
