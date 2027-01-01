extends SceneTree
## Prüft Karte, Bewegung und Waffe ohne Bild:
##   Godot --headless --path . -s tests/test_logik.gd

var fehler := 0


func _init() -> void:
	var k := Karte.lade("siegerplatz")
	_karte(k)
	_bewegung(k)
	_waffe(k)
	_runde(k)
	_waffentafel()
	_regeneration(k)
	_bildraten(k)
	print("FEHLER: %d" % fehler if fehler else "OK: alle Prüfungen bestanden")
	quit(1 if fehler else 0)


func pruefe(gut: bool, was: String) -> void:
	if not gut:
		fehler += 1
	print(("ok    " if gut else "FALSCH ") + was)


func nah(a: float, b: float, tol: float) -> bool:
	return absf(a - b) <= tol


func kampf(k: Karte) -> Duell:
	var d := Duell.new(k)
	d.zufall.seed = 7
	d.regeln.gemischt = 0
	d.beginne()
	d.phase = Duell.KAMPF
	d.spieler[1].fern = true
	return d


func laufe(d: Duell, zeit: float, dt := 1.0 / 120.0) -> void:
	for i in roundi(zeit / dt):
		d.tick(dt)


func _karte(k: Karte) -> void:
	pruefe(k.fest == 80, "Forum hat 80 Kästen")
	for s in 2:
		for p: Array in k.starts[s]:
			pruefe(k.hoechste(p[0], 0.01, p[1], 1.82) < 0.0, "Start frei: %s" % [p])
	for a: Array in k.starts[0]:
		for b: Array in k.starts[1]:
			pruefe(not k.frei(Vector3(a[0], 1.64, a[1]), Vector3(b[0], 1.64, b[1])), "Starts sehen sich nicht: %s %s" % [a, b])
	# Kugeln fliegen durch die unsichtbare Grenze, prallen aber an der Mauer ab
	pruefe(k.strahl(Vector3(-15, 5, 0), Vector3(-1, 0, 0), 90)["i"] == -2, "Kugel fliegt über die Mauer hinaus")
	pruefe(nah(k.strahl(Vector3(-15, 1, -1), Vector3(-1, 0, 0), 90)["t"], 5.0, 0.01), "Kugel trifft die Mauer")
	# runde Säule: genau mittig nach r, an der Ecke des Kastens vorbei
	pruefe(nah(k.strahl(Vector3(-2.7, 3, 0), Vector3(0, 0, -1), 90)["t"], 3.2 - 0.375, 0.01), "Säule wird rund getroffen")
	pruefe(k.strahl(Vector3(-2.7 + 0.34, 3, 0), Vector3(0, 0, -1), 4.0)["t"] > 2.95, "Ecke der Säule fängt nichts ab")
	# erreichbar: Flutfüllung ohne Springen
	var gesehen := {}
	var q: Array[Vector3] = [Vector3(-18.4, 0, 0)]
	while q:
		var p: Vector3 = q.pop_back()
		for r: Vector3 in [Vector3(0.4, 0, 0), Vector3(-0.4, 0, 0), Vector3(0, 0, 0.4), Vector3(0, 0, -0.4)]:
			var n := p + r
			if absf(n.x) > 19.6 or absf(n.z) > 12.6:
				continue
			var top := k.hoechste(n.x, n.y + 0.002, n.z, 1.82)
			if top >= 0.0:
				if top - n.y > Werte.STUFE or k.hoechste(n.x, top + 0.002, n.z, 1.82) >= 0.0:
					continue
				n.y = top
			else:
				var u := 0.0
				while n.y > 0.0 and k.hoechste(n.x, n.y - 0.05, n.z, 1.82) < 0.0:
					n.y = maxf(u, n.y - 0.05)
			var key := Vector2i(roundi(n.x / 0.4), roundi(n.z / 0.4))
			if not gesehen.has(key):
				gesehen[key] = n.y
				q.append(n)
	for p: Array in k.starts[1]:
		var da := false
		for i in range(-1, 2):
			for j in range(-1, 2):
				da = da or gesehen.has(Vector2i(roundi(p[0] / 0.4) + i, roundi(p[1] / 0.4) + j))
		pruefe(da, "ohne Springen erreichbar: %s" % [p])
	var podest := false
	for y: float in gesehen.values():
		podest = podest or y > 0.8
	pruefe(podest, "Podest ohne Springen erreichbar")


func _bewegung(k: Karte) -> void:
	var d := kampf(k)
	var s := d.spieler[0]
	s.neu(Vector3(-11, 0, -4), 0.0)
	s.yaw = PI
	s.lauf = Vector2(0, 1)
	laufe(d, 0.8)
	pruefe(nah(s.flach(), 5.4, 0.05), "Gehen 5,4 m/s (%.2f)" % s.flach())
	s.neu(Vector3(-11, 0, -4), PI)
	s.will_sprint = true
	laufe(d, 0.8)
	pruefe(nah(s.flach(), 7.02, 0.05), "Sprint 7,02 m/s (%.2f)" % s.flach())
	s.will_ducken = true
	d.tick(1.0 / 120.0)
	pruefe(s.rutscht > 0.0 and nah(s.flach(), 7.02 * Werte.RUTSCH_SCHUB, 0.2), "Rutschen startet im Sprinttempo (%.2f)" % s.flach())
	s.will_ducken = false
	for rennt: bool in [false, true]:  # Dauerhüpfen ist langsamer als Laufen
		s.neu(Vector3(-11, 0, -4), PI)
		s.will_sprint = rennt
		laufe(d, 0.3)
		s.will_springen = true
		laufe(d, 1.0)
		pruefe(s.flach() < (7.02 if rennt else 5.4) * 0.9, "Hüpfen macht langsamer (%.2f)" % s.flach())
		s.will_springen = false
	s.will_sprint = false
	s.lauf = Vector2.ZERO
	s.neu(Vector3(-11, 0, -4), 0.0)
	s.will_springen = true
	var hoch := 0.0
	for i in 60:
		d.tick(1.0 / 120.0)
		s.will_springen = false
		hoch = maxf(hoch, s.ort.y)
	pruefe(nah(hoch, 1.05, 0.05), "Sprunghöhe 1,05 m (%.2f)" % hoch)
	# Podest: zwei Stufen hinauf ohne Springen
	s.neu(Vector3(-6.4, 0, -4.5), 0.0)
	s.lauf = Vector2(0, 1)
	laufe(d, 0.55)
	pruefe(nah(s.ort.y, 0.84, 0.01), "Stufen steigen von selbst (%.2f)" % s.ort.y)
	# gegen die Wand laufen, nicht hindurch
	s.neu(Vector3(-18, 0, 0), PI / 2)
	s.will_sprint = true
	laufe(d, 1.0)
	pruefe(s.ort.x >= -19.66, "Mauer hält auf (%.2f)" % s.ort.x)


func _waffe(k: Karte) -> void:
	var d := kampf(k)
	var s := d.spieler[0]
	var f := d.spieler[1]
	s.neu(Vector3(-11, 0, -4), PI)
	f.neu(Vector3(-11, 0, 2), 0.0)
	s.anlegen = 1.0
	s.will_zielen = true
	s.pitch = -0.05
	var summe := [0.0, 0]
	d.treffer.connect(func(_v: int, _a: int, sch: float, _k: bool) -> void:
		summe[0] += sch
		summe[1] += 1)
	s.will_feuern = true
	var t := 0.0
	while summe[0] < 100.0 and t < 2.0:
		d.tick(1.0 / 120.0)
		t += 1.0 / 120.0
	pruefe(summe[1] in [4, 5, 6] and t < 0.45, "Kill in %d Treffern, %.2f s" % [summe[1], t])
	pruefe(f.leben == 100.0, "fremder Spieler verliert hier kein Leben")
	s.munition = 1
	laufe(d, 0.4)
	pruefe(s.laden > 0.0, "leeres Magazin lädt nach")
	s.will_feuern = false
	laufe(d, 2.0)
	pruefe(s.munition == 30, "Magazin wieder voll")


func _runde(k: Karte) -> void:
	var d := Duell.new(k)
	d.ziel = 2
	d.beginne()
	var start := d.spieler[0].ort
	d.spieler[0].lauf = Vector2(0, 1)
	laufe(d, 1.0)
	pruefe(d.spieler[0].ort == start, "im Countdown bewegt sich niemand")
	laufe(d, 1.7)
	pruefe(d.phase == Duell.KAMPF, "Kampf beginnt nach 2,6 s")
	d.verletze(d.spieler[1], 500)
	d.zaehle_tod(1)
	pruefe(d.punkte == [1, 0] and d.phase == Duell.WAHL, "ein Kill zählt genau einmal")
	d.waehle(1, 1)
	laufe(d, 1.75)
	pruefe(d.runde == 2 and d.phase == Duell.COUNTDOWN, "nächste Runde startet")
	laufe(d, 2.7)
	d.verletze(d.spieler[1], 500)
	pruefe(d.phase == Duell.ENDE and d.sieger == 0, "Siegkill beendet das Duell")


## Feuerrate und Laufweg dürfen nicht von der Bildrate abhängen
func _bildraten(k: Karte) -> void:
	var wege: Array[float] = []
	var kugeln: Array[int] = []
	for hz: float in [30.0, 60.0, 144.0, 240.0]:
		var d := kampf(k)
		var s := d.spieler[0]
		s.neu(Vector3(-11, 0, -4), PI)
		s.lauf = Vector2(0, 1)
		laufe(d, 1.0, 1.0 / hz)
		wege.append(s.ort.z)
		s.lauf = Vector2.ZERO
		s.will_feuern = true
		laufe(d, 2.0, 1.0 / hz)
		kugeln.append(30 - s.munition)
	pruefe(wege.max() - wege.min() < 0.05, "gleicher Weg bei 30 bis 240 Hz %s" % [wege])
	pruefe(kugeln.max() - kugeln.min() <= 1, "gleiche Feuerrate bei 30 bis 240 Hz %s" % [kugeln])


## Die Waffentafel rechnet dieselben Zahlen aus, die in der Anforderungsanalyse stehen
func _waffentafel() -> void:
	var soll := {"wolf": [6, 0.42], "wiesel": [7, 0.45], "falke": [3, 0.56], "adler": [3, 0.73], "gams": [2, 1.15], "hirsch": [2, 1.0],
		"keiler": [1, 0.0], "dachs": [2, 0.71], "baer": [1, 0.0], "uhu": [1, 0.0], "marder": [2, 0.57], "karpfen": [2, 0.77], "igel": [2, 1.0], "luchs": [5, 0.42]}
	for id: String in Werte.WAFFEN:
		var k := Werte.kennwerte(id)
		pruefe(k["treffer"] == soll[id][0] and absf(k["zeit"] - soll[id][1]) < 0.006, "%s: %s" % [id, Waffentafel.zellen(id).map(func(z: Array) -> String: return z[0])])


## Erst nach 4 s ohne Treffer kommt das Leben zurück, mit 40 % je Sekunde
func _regeneration(k: Karte) -> void:
	var d := kampf(k)
	var s := d.spieler[0]
	d.verletze(s, 60.0)
	laufe(d, 3.8)
	pruefe(s.leben == 40.0, "vor 4 s heilt nichts")
	laufe(d, 1.2)
	pruefe(absf(s.leben - 80.0) < 1.5, "danach 40 %% je Sekunde: %.1f" % s.leben)
