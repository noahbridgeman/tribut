extends Node
## Eine Seite eines Online-Duells ohne Bild. tests/netz.sh startet beide Seiten.
## Aufruf: Godot --headless --path . res://tests/netz_seite.tscn -- host|gast <Codedatei> [weitergeleitet|wlan|dritter]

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
	if art == "wlan":
		Netz.vermittler = ""
	if art == "weitergeleitet":
		Netz.wege = ["weitergeleitet"]
	Netz.getrennt.connect(func(g: String) -> void: schluss("GETRENNT " + g, 0 if art == "dritter" and g == Netz.M_VOLL else 1))
	Netz.verbunden.connect(func(n: String) -> void:
		print("verbunden mit ", n, " über ", Netz.weg)
		gestartet = true
		if ich == 0:
			duell.beginne())
	Netz.stand_da.connect(func(w: PackedFloat64Array) -> void:
		staende += 1
		gleiter.dazu(w, Time.get_ticks_usec() / 1e6))
	Netz.schaden_da.connect(func(r: int, s: float, _k: bool) -> void:
		if r == duell.runde:
			duell.verletze(duell.spieler[ich], s))
	Netz.tod_da.connect(func(r: int) -> void:
		if r == duell.runde:
			duell.zaehle_tod(1))
	duell.phase_neu.connect(func(_p: int) -> void:
		if ich == 0:
			Netz.sende_phase(duell_als_phase()))
	Netz.phase_da.connect(func(p: Dictionary) -> void:
		duell.runde = p["runde"]
		duell.seite = p["seite"]
		duell.plaetze = [p["p0"], p["p1"]]
		duell.punkte = [p["k0"], p["k1"]]
		duell.sieger = p["sieger"]
		if p["phase"] == Duell.COUNTDOWN:
			duell.aufstellen()
		duell._setze(p["phase"], p["uhr"]))
	duell.treffer.connect(func(_v: int, _a: int, s: float, k: bool) -> void: Netz.sende_schaden(duell.runde, s, k))
	duell.tod.connect(func(nr: int) -> void:
		if ich == 1 and nr == 1:
			Netz.sende_tod(duell.runde))
	if ich == 0:
		Netz.code_da.connect(func(c: String, _w: bool) -> void:
			print("Code ", c)
			var f := FileAccess.open(a[1], FileAccess.WRITE)
			f.store_string("127.0.0.1" if art == "wlan" else c))
		Netz.eroeffnen()
	else:
		Netz.beitreten(FileAccess.get_file_as_string(a[1]))


func duell_als_phase() -> Dictionary:
	return {"phase": duell.phase, "uhr": duell.uhr, "runde": duell.runde, "seite": duell.seite,
		"p0": duell.plaetze[0], "p1": duell.plaetze[1], "k0": duell.punkte[0], "k1": duell.punkte[1],
		"sieger": duell.sieger, "ziel": duell.ziel}


func schluss(t: String, code: int) -> void:
	print(t)
	set_process(false)
	await get_tree().create_timer(0.3).timeout
	get_tree().quit(code)


func _process(dt: float) -> void:
	ende -= dt
	if ende < 0.0:
		schluss("ZEIT ABGELAUFEN", 1)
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
	duell.tick(dt)
	takt += dt
	if takt > 1.0 / 60.0:
		takt = 0.0
		Netz.sende_stand([Time.get_ticks_usec() / 1e6, s.ort.x, s.ort.y, s.ort.z, s.tempo.x, s.tempo.y, s.tempo.z,
			s.yaw, s.pitch, s.duck, s.anlegen, s.leben, 0.0, duell.runde])
	if duell.phase == Duell.ENDE and duell.sieger >= 0:
		gestartet = false
		schluss("FERTIG Sieger %d Punkte %s Runden %d Stände %d" % [duell.sieger, duell.punkte, duell.runde, staende], 0)
