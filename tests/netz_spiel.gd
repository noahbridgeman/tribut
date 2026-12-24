extends Node
## Das ganze Spiel online, von selbst gespielt. Aufruf siehe netz_spiel.sh.
## Rollen: host, gast, dritter (muss abgewiesen werden).
## Mit "waffen" eine Partie, in der jede Runde eine andere besondere Waffe dran ist.

var main: Node3D
var rolle := ""
var datei := ""
var ordner := ""
var geht := ""  # diese Rolle verlässt das Duell in Runde 2
const BESONDERE := ["uhu", "keiler", "karpfen", "marder", "dachs"]
var waffen := false
var gesehen := {}
var partien := 0
var brueche := 0
var runden := 0
var _t := 0.0
var _bild := 0
var _ende_t := 0.0


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	rolle = a[0]
	datei = a[1]
	if a.size() > 2:
		geht = a[2].trim_prefix("geht:") if a[2].begins_with("geht:") else ""
		waffen = a[2] == "waffen"
		ordner = "" if geht or waffen else a[2]
	if a.size() > 3:
		ordner = a[3]
	get_tree().create_timer(105.0 if waffen else 70.0).timeout.connect(func() -> void:
		var x: Spieler = main.duell.spieler[main.ich]
		var y: Spieler = main.duell.spieler[1 - main.ich]
		_schluss(1, "Zeit abgelaufen: Partie %d Runde %d Phase %d Uhr %.1f, ich %s Leben %.0f Munition %d Schüsse %d, Gegner %s, freie Sicht %s" % [partien, main.duell.runde, main.duell.phase, main.duell.uhr, x.ort, x.leben, x.munition, x.schuesse, y.ort, main.karte.frei(x.auge(), y.ort + Vector3.UP)]))
	main = load("res://main.tscn").instantiate()
	main.fernsteuerung = _lenke
	add_child(main)
	await main.bereit
	main.einst.vermittler = "127.0.0.1"
	main.einst.name = {"host": "Ajax", "gast": "Hektor", "dritter": "Paris"}[rolle]
	Netz.getrennt.connect(func(g: String) -> void:
		if rolle == "dritter":
			_schluss(0 if g == Netz.M_VOLL else 1, g)
		elif geht:  # der andere ist mitten im Duell gegangen, wir müssen heil im Menü landen
			await get_tree().create_timer(1.0).timeout
			_schluss(0 if main.modus == main.MENUE and g == Netz.M_ABBRUCH else 1, "allein im Menü: " + g)
		elif partien < (1 if waffen else 2):
			_schluss(1, g))
	Netz.verbunden.connect(func(n: String) -> void:
		main.duell.ziel = 3 if waffen else 2
		Netz.wurf_da.connect(func(_k: int, art: int, _o: Vector3, _t: Vector3) -> void: _zaehle("Geschoss %d" % art))
		Netz.ende_da.connect(func(_k: int, was: int, _o: Vector3, _n: Vector3) -> void: _zaehle("Ende %d" % was))
		Netz.schuss_da.connect(func(e: Array) -> void: _zaehle("Schuss mit %d" % e.size()))
		main.duell.phase_neu.connect(_phase)
		print("verbunden mit ", n, " ", Netz.weg)
		if rolle == "dritter":
			_schluss(1, "Dritter wurde angenommen"))
	if rolle == "host":
		Netz.code_da.connect(func(c: String, _w: bool) -> void:
			await get_tree().create_timer(0.3).timeout
			_knipse("code")
			FileAccess.open(datei, FileAccess.WRITE).store_string(c))
		main.menue.eroeffnen.emit()
	else:
		main.menue.beitreten.emit(FileAccess.get_file_as_string(datei))


func _zaehle(was: String) -> void:
	gesehen[was] = gesehen.get(was, 0) + 1


func _knipse(n: String) -> void:
	if ordner:
		get_viewport().get_texture().get_image().save_jpg(ordner + "/" + n + ".jpg", 0.9)


func _phase(p: int) -> void:
	var s: Spieler = main.duell.spieler[main.ich]
	if p == Duell.KAMPF and geht == rolle and main.duell.runde == 2:
		await get_tree().create_timer(0.3).timeout
		print("geht")
		main.menue.zum_menue.emit()
		_schluss(0, "weg")
		return
	if p == Duell.KAMPF and waffen:
		_t = 0.0
		for x: Spieler in main.duell.spieler:
			x.ruesten(BESONDERE[(main.duell.runde - 1) % BESONDERE.size()])
	if p == Duell.KAMPF:  # auf freie Sicht stellen, damit der Test kurz bleibt
		for z: float in [0.0, 2.0, 4.0, 6.0, 8.0, -2.0]:
			var o := Vector3(-4, 0, z)
			if main.karte.frei(o + Vector3.UP, Vector3(4, 1, z)) and main.karte.hoechste(-4, 0.01, z, 1.8) < 0.0 and main.karte.hoechste(4, 0.01, z, 1.8) < 0.0:
				s.ort = Vector3(-4 if main.ich == 0 else 4, 0, z)
				break
	elif p == Duell.WAHL or p == Duell.ENDE:
		get_tree().create_timer(0.4).timeout.connect(func() -> void:
			if main._zersprungen == main.duell.runde or not s.lebt:
				brueche += 1
			_knipse("runde%d" % main.duell.runde))
	if p == Duell.WAHL and main.duell.waehler == main.ich:
		await get_tree().create_timer(1.6).timeout
		_knipse("wahl%d" % partien)
		main._waehle(1 if waffen else partien % 3)
	if p == Duell.ENTHUELLT:
		var st := [main.duell.spieler[0].stufen, main.duell.spieler[1].stufen]
		print("Stufen: ", st)
		var soll := [0, 0, 0]
		soll[partien % 3] = 1
		if not waffen and st[main.duell.opfer] != soll:
			_schluss(1, "falsche Stufen")
	if p == Duell.ENDE:
		partien += 1
		runden += main.duell.runde  # jetzt merken, die Revanche setzt sie zurück
		print("Partie ", partien, ": ", main.duell.punkte, " Sieger ", main.duell.sieger, " Runden ", main.duell.runde)
		await get_tree().create_timer(2.6).timeout
		_knipse("ende")
		if waffen:
			gesehen.sort()
			print("vom Gegner gesehen: ", gesehen)
			var alles := gesehen.has("Geschoss %d" % Werte.BOLZEN) and gesehen.has("Geschoss %d" % Werte.RAKETE) and gesehen.has("Schuss mit 0")
			_schluss(0 if alles and brueche == runden else 1, "zersprungen: %d von %d" % [brueche, runden])
		elif partien < 2:
			main.menue.nochmal.emit()
		else:
			_schluss(0 if brueche == runden else 1, "zersprungen: %d von %d" % [brueche, runden])


func _schluss(code: int, t: String) -> void:
	print(t)
	main.beende(code)


func _lenke(s: Spieler) -> void:
	var g: Spieler = main.duell.spieler[1 - main.ich]
	var z := g.ort + Vector3(0, 1.2, 0) - s.auge()
	s.yaw = rotate_toward(s.yaw, atan2(-z.x, -z.z), 0.05)
	s.pitch = move_toward(s.pitch, atan2(z.y, Vector2(z.x, z.z).length()) - s.rueck.x, 0.03)
	_t += get_process_delta_time()
	s.lauf = Vector2(sin(_t * 2.3 + main.ich), 0)
	s.will_zielen = main.ich == 1
	if waffen:
		var weit := Vector2(z.x, z.z).length()
		s.lauf.y = 1.0 if s.waffe["nahkampf"] and weit > 1.8 else 0.0
		s.will_haken = fmod(_t, 2.0) < 0.2
		s.will_werfen = (s.waffe["id"] == "marder" or _t > 3.0) and fmod(_t, 1.0) < 0.5
		s.will_rauch = _t > 1.0 and _t < 1.2
	s.will_feuern = g.lebt and _t > 0.0 and fmod(_t, 1.0) < 0.6
	if ordner and int(_t / 2.0) > _bild:
		_bild = int(_t / 2.0)
		_knipse("o%02d" % _bild)
