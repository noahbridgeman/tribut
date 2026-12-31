extends Node
## Das ganze Spiel online, von selbst gespielt. Aufruf siehe netz_spiel.sh.
## Rollen: host, gast, dritter (muss abgewiesen werden).
## Mit "waffen" eine Partie, in der jede Runde eine andere besondere Waffe dran ist.
## WAFFE=<Gastgeber>,<Gast> gibt dabei jedem fest eine Waffe, etwa WAFFE=wolf,igel.

var main: Node3D
var rolle := ""
var datei := ""
var ordner := ""
var geht := ""  # diese Rolle verlässt das Duell in Runde 2
var zoom := OS.has_environment("ZOOM")
const BESONDERE := ["uhu", "keiler", "karpfen", "marder", "dachs"]
var waffen := false
var modi := false
var random := false  # sehr viel Leben, beide Seiten müssen dasselbe sehen
var _hp_gegner := 0.0
var gungame := false  # ein ganzes Gungame, Bots spielen
var _wieder := 0
var flagge := false  # Runde 1 erobert der Gastgeber die Flagge, danach der Gast. Niemand schießt
var _meldungen := 0
var _geholt := 0
var offen := false  # über die öffentliche Liste, braucht Internet
var karten := {}
var fliegt := 0
var fertig := false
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
		modi = a[2] == "modi"
		offen = a[2] == "offen"
		gungame = a[2] == "gungame"
		random = a[2] == "random"
		flagge = a[2] == "flagge"
		ordner = "" if geht or waffen or modi or offen or gungame or random or flagge else a[2]
	if a.size() > 3:
		ordner = a[3]
	get_tree().create_timer(float(OS.get_environment("WARTE")) + (400.0 if gungame else 180.0 if OS.get_environment("LAUFEN") else 105.0 if waffen or modi or flagge else 70.0)).timeout.connect(func() -> void:
		var x: Spieler = main.duell.spieler[main.ich]
		var y: Spieler = main.duell.spieler[1 - main.ich]
		_schluss(1, "Zeit abgelaufen: Partie %d Runde %d Phase %d Uhr %.1f, ich %s Leben %.0f Munition %d Schüsse %d, Gegner %s, freie Sicht %s" % [partien, main.duell.runde, main.duell.phase, main.duell.uhr, x.ort, x.leben, x.munition, x.schuesse, y.ort, main.karte.frei(x.auge(), y.ort + Vector3.UP)]))
	main = load("res://main.tscn").instantiate()
	main.fernsteuerung = _lenke
	add_child(main)
	await main.bereit
	main.einst.vermittler = "" if offen else "127.0.0.1"
	main.einst.name = {"host": "Ajax", "gast": "Hektor", "dritter": "Paris"}[rolle]
	if rolle == "host" and OS.has_environment("WIRT"):
		main.einst.name = OS.get_environment("WIRT")
	main.einst.karte = OS.get_environment("KARTE") if OS.has_environment("KARTE") else ("hafen" if modi else "rom")
	main.einst.regeln.nimm(PackedInt32Array([Regeln.ARENA, 0, 2, 1, 3, Regeln.RUNDE, 1, 1, 1, 1] if modi and rolle == "host" else [0, 0, 3 if waffen else 2, 1, 1, 0, 1, 1, 1, 0]))
	if random and rolle == "host":
		main.einst.regeln.modus = Regeln.RANDOM
	if gungame and rolle == "host":
		main.einst.regeln.modus = Regeln.GUNGAME
	if (flagge or gungame) and rolle == "host":
		main.einst.regeln.flagge = 1
	Netz.flagge_da.connect(func(_r: int, _s: float, _w: int) -> void: _meldungen += 1)
	Netz.getrennt.connect(func(g: String) -> void:
		if rolle == "dritter":
			_schluss(0 if g == Netz.M_VOLL else 1, g)
		elif geht:  # der andere ist mitten im Duell gegangen, wir müssen heil im Menü landen
			await get_tree().create_timer(1.0).timeout
			_schluss(0 if main.modus == main.MENUE and g == Netz.M_ABBRUCH else 1, "allein im Menü: " + g)
		elif partien < (1 if waffen or gungame or random or flagge else 2) and not fertig:
			_schluss(1, g))
	Netz.verbunden.connect(func(n: String) -> void:
		Netz.wurf_da.connect(func(_nr: int, _k: int, art: int, _o: Vector3, _t: Vector3) -> void: _zaehle("Geschoss %d" % art))
		Netz.ende_da.connect(func(_nr: int, _k: int, was: int, _o: Vector3, _n: Vector3) -> void: _zaehle("Ende %d" % was))
		Netz.schuss_da.connect(func(_nr: int, e: Array) -> void:
			_zaehle("Schuss mit %d" % e.size())
			if e.any(func(q: Array) -> bool: return q[2] == 3):
				_zaehle("abgewehrt"))
		Netz.schlag_da.connect(func(_nr: int) -> void: _zaehle("Schlag"))
		main.duell.phase_neu.connect(_phase)
		main.duell.flagge_geholt.connect(func(_nr: int) -> void:
			_geholt += 1
			if main._flagge.position != main.duell.flagge:
				_schluss(1, "nächste Flagge fehlt im Bild"))
		main.duell.wieder_da.connect(func(wer: Array) -> void:
			_wieder += 1
			if main.anzeige.spieler != main.duell.spieler[main.ich] or not main.duell.spieler.all(func(q: Spieler) -> bool: return q.lebt):
				_schluss(1, "nach dem Wiederkommen fehlt jemand: %s" % [wer]))
		print("verbunden mit ", n, " ", Netz.weg)
		if rolle == "dritter":
			_schluss(1, "Dritter wurde angenommen"))
	if rolle == "host":
		Netz.code_da.connect(func(c: String, _w: bool) -> void:
			await get_tree().create_timer(0.3).timeout
			_knipse("code")
			FileAccess.open(datei, FileAccess.WRITE).store_string(Netz.treff._kennung if offen else c))
		main.menue.eroeffnen.emit(offen)
	elif offen:  # wie von Hand: Online-Seite öffnen, warten, in der Liste anklicken
		var k := FileAccess.get_file_as_string(datei)
		var wirt := OS.get_environment("WIRT")  # auf zwei Rechnern gibt es keine gemeinsame Datei, dann zählt der Name
		var fertig_ := [false]
		Netz.offene_da.connect(func(l: Array, _da: bool) -> void:
			for e: Dictionary in l:
				if (e["name"] == wirt if wirt else e["kennung"] == k) and not fertig_[0]:
					fertig_[0] = true
					main.menue.beitreten_offen.emit(e["kennung"]))
		main.menue.online()
	else:
		main.menue.beitreten.emit(FileAccess.get_file_as_string(datei))


func _zaehle(was: String) -> void:
	gesehen[was] = gesehen.get(was, 0) + 1


func _knipse(n: String) -> void:
	if ordner:
		get_viewport().get_texture().get_image().save_jpg(ordner + "/" + n + ".jpg", 0.9)


func _phase(p: int) -> void:
	var s: Spieler = main.duell.spieler[main.ich]
	if gungame:
		if p == Duell.ENDE:
			partien += 1
			print("Gungame: ", main.duell.punkte, " Sieger ", main.duell.sieger, " Kills ", main.duell.kills, " Flaggen ", _geholt, " wiedergekommen ", _wieder, ", Uhr %d s" % main.duell.uhr)
			var d: Duell = main.duell  # festhalten: Ist der andere zuerst weg, läuft hier schon das Duell im Menü
			await get_tree().create_timer(3.0).timeout
			_schluss(0 if _wieder == d.runde - 1 and d.punkte.max() == 14 and s.schuesse > 0 else 1, "Runden %d" % d.runde)
		return
	if flagge:
		_flaggen_phase(p)
		return
	if p in [Duell.COUNTDOWN, Duell.KAMPF, Duell.WAHL, Duell.WAFFENWAHL]:
		if main.anzeige.spieler != s or main.anzeige.duell != main.duell or not main.anzeige.is_visible_in_tree():
			_schluss(1, "Runde %d, Phase %d: Anzeige fehlt" % [main.duell.runde, p])
		if main.menue.visible and not main.pausiert:
			_schluss(1, "Runde %d, Phase %d: Menü liegt noch über dem Spiel" % [main.duell.runde, p])
		if main.figuren[1 - main.ich].gestalt != Netz.sitze[1 - main.ich]["gestalt"]:
			_schluss(1, "Runde %d, Phase %d: Gegner sieht falsch aus" % [main.duell.runde, p])
	if p == Duell.KAMPF and geht == rolle and main.duell.runde == 2:
		await get_tree().create_timer(0.3).timeout
		print("geht")
		main.menue.zum_menue.emit()
		_schluss(0, "weg")
		return
	if p == Duell.WAFFENWAHL and modi:
		await get_tree().create_timer(0.3 + 0.4 * main.ich).timeout
		var frei: Array = main.duell.freie_waffen(main.ich)
		for id: String in ["wolf", "luchs", "falke", "wiesel", "adler"]:
			if id in frei:
				main.waffenwahl.gewaehlt.emit(Werte.WAFFEN.keys().find(id))
				break
		return
	if p == Duell.KARTENWAHL:  # KARTE=wahl: jeder nimmt eine andere, Gespieltes muss weg sein
		var frei: Array = main.duell.freie_karten()
		if frei.size() != Karte.angebot().size() - partien or not main.kartenwahl.visible or main.menue.visible:
			_schluss(1, "Kartenwahl falsch: %d Karten frei" % frei.size())
		await get_tree().create_timer(0.3 + 0.4 * main.ich).timeout
		main.kartenwahl.gewaehlt.emit(frei[main.ich])
		return
	if p == Duell.KARTENLOS:
		print("Los: ", main.duell.stimmen, " wird ", main.duell.neue_karte)
	if p == Duell.COUNTDOWN and main.einst.karte == "wahl" and rolle == "host":
		karten[main.karte.id] = true
		if karten.size() != partien + 1 or main.kartenwahl.visible:
			_schluss(1, "Karte doppelt oder Wahl noch offen")
	if p == Duell.COUNTDOWN and modi:
		karten[main.duell.karte.id] = true
		if main.karte.id != main.duell.karte.id or main._bild.karte.id != main.karte.id or not main._bild.is_inside_tree():
			_schluss(1, "falsche Karte im Bild")
	if random and rolle == "host" and p == Duell.PAUSE:  # die nächste Runde soll sehr viel Leben bringen
		var probe := Duell.new(Karte.lade(main.duell.karte.id))
		probe.regeln.modus = Regeln.RANDOM
		var k := 0
		while probe.spieler[0].viel_leben <= 200:
			k += 1
			probe.zufall.seed = k
			probe.naechste_runde()
		main.duell.zufall.seed = k
	if random and p == Duell.KAMPF:
		_t = 0.0
		_hp_gegner = 0.0
		print("Runde %d mit %d und %d HP, %s" % [main.duell.runde, main.duell.spieler[0].max_leben, main.duell.spieler[1].max_leben, main.duell.spieler[0].waffe["id"]])
		for x: Spieler in main.duell.spieler:
			x.ruesten("wolf")
	if random and p in [Duell.PAUSE, Duell.ENDE] and _hp_gegner < s.max_leben * 0.99:
		_schluss(1, "Gegner hatte höchstens %d statt %d HP" % [_hp_gegner, s.max_leben])
	if p == Duell.KAMPF and zoom:
		_t = 0.0
		for x: Spieler in main.duell.spieler:
			x.ruesten("gams")
	if p == Duell.KAMPF and waffen:
		_t = 0.0
		for x: Spieler in main.duell.spieler:
			var fest := OS.get_environment("WAFFE").split(",", false)
			x.ruesten(fest[x.nr % fest.size()] if fest else BESONDERE[(main.duell.runde - 1) % BESONDERE.size()])
	if p == Duell.KAMPF and (modi or main.karte.einheiten):
		_t = 0.0
		var netz := Wegenetz.von(main.karte)
		s.ort = _freier_platz(netz, main.ich)
	elif p == Duell.KAMPF:  # auf freie Sicht stellen, damit der Test kurz bleibt
		for z: float in [0.0, 2.0, 4.0, 6.0, 8.0, -2.0]:
			var o := Vector3(-4, 0, z)
			if main.karte.frei(o + Vector3.UP, Vector3(4, 1, z)) and main.karte.hoechste(-4, 0.01, z, 1.8) < 0.0 and main.karte.hoechste(4, 0.01, z, 1.8) < 0.0:
				s.ort = Vector3(-4 if main.ich == 0 else 4, 0, z)
				break
	elif p in [Duell.WAHL, Duell.PAUSE, Duell.ENDE]:
		get_tree().create_timer(0.4).timeout.connect(func() -> void:
			if main._fern[1 - main.ich].zersprungen == main.duell.runde or not s.lebt:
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
		if modi:
			if not main.duell.serie_vorbei():
				while not main.menue.visible:  # wie von Hand: erst wenn die Tafel steht
					await get_tree().process_frame
				main.menue.nochmal.emit()
				return
			await get_tree().create_timer(3.8).timeout  # Killcam, Blende, dann erst die Tafel
			fliegt = int(main._flug > 0.0 and main.menue.visible and not main.anzeige.visible)
			var g: Spieler = main.duell.spieler[1 - main.ich]
			print("Serie ", main.duell.duelle, " Karten ", karten.keys(), " Werte des Gegners ", [g.schuesse, g.treffer, roundi(g.schaden)])
			fertig = true
			await get_tree().create_timer(1.0).timeout
			_schluss(0 if fliegt and karten.size() == runden and g.schuesse > 0 and brueche == runden else 1, "fliegt %d, zersprungen %d von %d" % [fliegt, brueche, runden])
		elif waffen:
			gesehen.sort()
			print("vom Gegner gesehen: ", gesehen)
			_schluss(0 if brueche == runden else 1, "zersprungen: %d von %d" % [brueche, runden])
		elif random:
			_schluss(0 if brueche == runden else 1, "zersprungen: %d von %d" % [brueche, runden])
		elif partien < 2:
			main.menue.nochmal.emit()
		else:
			_schluss(0 if brueche == runden else 1, "zersprungen: %d von %d" % [brueche, runden])


func _flaggen_phase(p: int) -> void:
	var d: Duell = main.duell
	var holt := 0 if d.runde == 1 else 1
	if p == Duell.KAMPF:
		if not main._flagge.visible or main._flagge.position != d.flagge:
			_schluss(1, "Flagge steht nicht im Bild")
		if main.ich == holt:
			d.spieler[main.ich].ort = d.flagge + Vector3(1.3, 0, 0)
	elif p in [Duell.WAHL, Duell.ENDE]:
		print("Runde %d: Platz %d, durch Flagge %s, Punkte %s, Stand %.2f, gezeigt %d %.2f" % [d.runde, d.flaggen_platz, d.durch_flagge, d.punkte, d.flaggen_stand, main.anzeige.flaggen_wem, main.anzeige.flaggen_anteil])
		var soll := Flagge.ICH if main.ich == holt else Flagge.GEGNER
		if not d.durch_flagge or d.killer != holt or main.anzeige.flaggen_wem != soll or main.anzeige.flaggen_anteil < 0.9 or main._kc:
			_schluss(1, "Eroberung falsch gezeigt")
		elif p == Duell.WAHL and d.waehler == main.ich:
			main._waehle(0)
		elif p == Duell.ENDE:
			partien += 1
			await get_tree().create_timer(3.5).timeout
			_schluss(0 if d.punkte == [1, 2] and d.kills == [0, 0] and (rolle == "host" or _meldungen > 90) else 1, "Meldungen vom Gastgeber: %d" % _meldungen)


## Zwei Plätze mit freier Sicht, auf beiden Rechnern dieselben
func _freier_platz(n: Wegenetz, wer: int) -> Vector3:
	for i in n.punkte.size():
		for j in range(i + 1, n.punkte.size()):
			var a: Vector3 = n.punkte[i]
			var b: Vector3 = n.punkte[j]
			if maxf(absf(a.x), absf(b.x)) < main.karte.halb_x and a.distance_to(b) > 4.0 and a.distance_to(b) < 6.0 and absf(a.y - b.y) < 0.1 and main.karte.frei(a + Vector3(0, 0.4, 0), b + Vector3(0, 0.4, 0)) and main.karte.frei(a + Vector3(0, 1.6, 0), b + Vector3(0, 1.6, 0)):
				return b if wer else a
	return Vector3.ZERO


func _schluss(code: int, t: String) -> void:
	if zoom:
		print("Killcams durchs Fernrohr: eigene %d, fremde %d" % _filme)
		if code == 0 and rolle != "dritter" and _filme[0] + _filme[1] == 0:
			code = 1
	print(t)
	main.beende(code)


## Mit ZOOM=1: Jede Killcam muss so gezoomt sein wie der Schütze, bei eigenen und fremden Kills
var _filme := [0, 0]  # Killcams mit Blick durchs Fernrohr: eigene, fremde
var _im_film := false
var _rohr := false
var _schief := 0.0


var _lahm := OS.has_environment("LANGSAM")


func _process(dt: float) -> void:
	if _lahm and rolle == "host" and is_instance_valid(main) and main.modus == main.ONLINE and main._laedt:
		_lahm = false
		print("lädt absichtlich 10 Sekunden länger")
		OS.delay_msec(10000)
	if not zoom or not is_instance_valid(main) or main.duell == null:
		return
	var k: int = main._aufnahme.killer
	if main._kc and not _im_film:
		_rohr = false
		_schief = 0.0
	if main._kc:
		var s: Spieler = main._aufnahme.koerper[k]
		_rohr = _rohr or main.sicht.im_rohr and main.anzeige.fernrohr and main.sicht.fov < 25.0
		_schief = _schief + dt if s.will_zielen and s.anlegen > 0.99 and not main.sicht.im_rohr or s.anlegen < 0.01 and main.sicht.im_rohr else 0.0
		if _schief > 0.3:
			_schluss(1, "Killcam ist nicht gezoomt wie der Schütze")
	elif _im_film:
		_filme[int(k != main.ich)] += int(_rohr)
	_im_film = main._kc


var _bot: Bot


func _lenke(s: Spieler) -> void:
	if flagge:
		return
	if gungame or OS.get_environment("LAUFEN"):  # auf großen Karten sehen sich zwei Stehende nie
		if _bot == null or _bot.d != main.duell:
			_bot = Bot.new(main.duell, main.ich, "schwer")
		_bot.denke(get_process_delta_time())
		return
	var g: Spieler = main.duell.spieler[1 - main.ich]
	_hp_gegner = maxf(_hp_gegner, g.leben)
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
		s.will_schlagen = _t > 0.6 and _t < 0.7
	if zoom:  # rein und raus, geschossen wird nur gezoomt
		s.will_zielen = fmod(_t, 2.0) > 0.7
		s.will_feuern = g.lebt and s.anlegen > 0.9 and fmod(_t, 2.0) > 1.6
		return
	s.will_feuern = g.lebt and _t > 0.0 and fmod(_t, 1.0) < 0.6
	if ordner and int(_t / 2.0) > _bild:
		_bild = int(_t / 2.0)
		_knipse("o%02d" % _bild)
