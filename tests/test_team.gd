extends SceneTree
## 2 gegen 2: Regeln, Treffer, Übertragung an die Gäste, Startplätze und Bots auf jeder wählbaren Karte.
## Godot --headless --path . -s tests/test_team.gd [-- regeln | <Karte> …]

const DT := 1.0 / 60.0
var _fehler := 0


func _init() -> void:
	var a := OS.get_cmdline_user_args()
	if a.is_empty() or a[0] == "regeln":
		_runde()
		_treffer()
		_explosion()
		_modi()
		_gast()
	if a.is_empty() or a[0] != "regeln":
		for id: String in (a if a else PackedStringArray(Karte.angebot())):
			_karte(id)
	print("OK: alle Prüfungen bestanden" if _fehler == 0 else "FEHLER: %d" % _fehler)
	quit(_fehler)


func pruefe(ok: bool, t: String) -> void:
	print("ok    " if ok else "FALSCH ", t)
	_fehler += int(not ok)


func _kampf(modus := Regeln.KLASSISCH, fertig := true) -> Duell:
	var d := Duell.new(Karte.lade("rom"), 4)
	d.zufall.seed = 3
	d.regeln.modus = modus
	d.regeln.gemischt = 0
	d.beginne()
	if fertig:
		_bis_kampf(d)
	return d


func _bis_kampf(d: Duell) -> void:
	for i in 2000:
		if d.phase == Duell.KAMPF:
			return
		if d.phase == Duell.WAHL:
			d.waehle(d.waehler, 1)
		d.tick(0.05)


func _runde() -> void:
	var d := _kampf()
	pruefe(d.spieler[0].ort.x * d.spieler[2].ort.x > 0.0 and d.spieler[0].ort.x * d.spieler[1].ort.x < 0.0, "Mitspieler starten auf derselben Seite")
	pruefe(d.freund(0) == d.spieler[2] and d.freund(3) == d.spieler[1], "Mitspieler richtig zugeordnet")
	d.zaehle_tod(1, 2)
	pruefe(d.phase == Duell.KAMPF and not d.spieler[1].lebt and d.punkte == [0, 0], "nach dem ersten Toten geht die Runde weiter")
	d.zaehle_tod(1, 0)
	pruefe(d.kills == [1, 0] and d.spieler[2].kills == 1 and d.spieler[0].kills == 0, "derselbe Tod zählt nur einmal")
	d.zaehle_tod(0, 3)
	pruefe(d.phase == Duell.KAMPF, "einer gegen einen läuft weiter")
	d.zaehle_tod(3, 2)
	pruefe(d.phase == Duell.WAHL and d.punkte == [1, 0] and d.killer == 2 and d.letzter == 3, "der letzte Überlebende holt die Runde")
	pruefe(d.waehler == 3 and d.opfer % 2 == 0, "der zuletzt Gefallene wählt für die Sieger")
	pruefe(not d.waehle(1, 0) and d.waehle(3, 2), "nur er darf wählen")
	pruefe(d.spieler[0].stufen == [0, 0, 1] and d.spieler[2].stufen == [0, 0, 1] and d.spieler[1].stufen == [0, 0, 0], "die Stufe gilt für beide im Team")
	_bis_kampf(d)
	pruefe(d.spieler.all(func(s: Spieler) -> bool: return s.lebt) and d.runde == 2, "in der nächsten Runde leben alle")
	for i in 6:
		d.zaehle_tod(1, 0)
		d.zaehle_tod(3, 0)
		_bis_kampf(d) if d.phase != Duell.ENDE else null
	pruefe(d.phase == Duell.ENDE and d.sieger == 0 and d.punkte == [7, 0], "sieben Runden gewinnen das Duell")


func _treffer() -> void:
	var d := _kampf()
	var s := d.spieler[0]
	var frei: Array = [Vector3(-3, 0, 6.5), Vector3(3, 0, 6.5)]
	s.ort = frei[0]
	s.yaw = -PI / 2.0
	s.pitch = -0.1
	d.spieler[2].ort = s.ort + Vector3(2, 0, 0)
	d.spieler[1].ort = s.ort + Vector3(4, 0, 0)
	d.spieler[3].ort = s.ort + Vector3(5.5, 0, 0)
	var w := []
	d.treffer.connect(func(von: int, an: int, _x: float, _k: bool) -> void: w.append([von, an]))
	s.ruesten("wolf")
	s.anlegen = 1.0
	s.will_zielen = true
	s.will_feuern = true
	for i in 6:
		d.tick(DT)
	pruefe(d.karte.frei(s.auge(), d.spieler[3].brust()) and w.size() > 0 and w.all(func(q: Array) -> bool: return q == [0, 1]), "Kugeln gehen durch den Mitspieler und halten am ersten Gegner: %s" % [w])
	pruefe(d.spieler[2].leben == 100.0 and d.spieler[1].getroffen_von == 0, "der Mitspieler bleibt heil, der Schütze ist bekannt")
	s.will_feuern = false
	d.spieler[2].ort = s.ort + Vector3(1.2, 0, 0)
	d.spieler[1].ort = s.ort + Vector3(1.4, 0, 0)
	w.clear()
	s.will_schlagen = true
	for i in 3:
		d.tick(DT)
	pruefe(w == [[0, 1]], "die Faust trifft nur den Gegner: %s" % [w])


func _explosion() -> void:
	var d := _kampf()
	for i in 4:
		d.spieler[i].ort = Vector3(-1.5 + i, 0, 6.5)
	var g := Geschoss.new()
	g.nr = 0
	g.art = Werte.RAKETE
	g.ort = Vector3(0, 0.5, 6.5)
	d._knall(g, d.spieler[0])
	pruefe(d.spieler[1].leben < 100.0 and d.spieler[3].leben < 100.0 and d.spieler[2].leben == 100.0, "eine Explosion trifft beide Gegner, den Mitspieler nicht")
	d.spieler[2].ort = Vector3(0.4, 0, 6.5)
	d.spieler[0].ort = Vector3(-18, 0, 0)
	g = Geschoss.new()
	g.nr = 0
	g.art = Werte.GRANATE
	g.ort = Vector3(0, 0.1, 6.5)
	d.geschosse.append(g)
	pruefe(d.nahe_granaten(d.spieler[2]).is_empty() and d.nahe_granaten(d.spieler[1]).size() == 1, "vor der Granate des Mitspielers warnt nichts")


func _modi() -> void:
	var d := _kampf(Regeln.GUNGAME)
	d.zaehle_tod(1, 2)
	pruefe(d.punkte == [1, 0] and d.leiter_waffe(0) == d.leiter_waffe(2) and d.phase == Duell.KAMPF, "Gungame: das Team steigt gemeinsam auf")
	d.zaehle_tod(3, 0)
	for i in 400:
		d.tick(DT)
	pruefe(d.spieler.all(func(s: Spieler) -> bool: return s.lebt) and d.runde == 2, "Gungame: alle Toten kommen wieder")
	pruefe(d.spieler[1].ort.distance_to(d.spieler[3].ort) > 0.62, "Gungame: nicht ineinander")
	d = _kampf(Regeln.ARENA, false)
	for i in 3:
		d.waehle_waffe(i, i)
	pruefe(d.phase == Duell.WAFFENWAHL, "Arena wartet auf alle vier")
	d.waehle_waffe(3, 3)
	pruefe(d.phase == Duell.COUNTDOWN and range(4).all(func(i: int) -> bool: return d.spieler[i].waffe["id"] == Werte.WAFFEN.keys()[i]), "Arena: jeder hat seine eigene Waffe")
	_bis_kampf(d)
	d.zaehle_tod(1, 0)
	d.zaehle_tod(3, 0)
	pruefe(d.verbraucht == [1, 0, 4, 0], "Arena: beide Sieger haben ihre Waffe verbraucht")
	d = Duell.new(Karte.lade("rom"), 4)
	d.regeln.wechsel = Regeln.KARTENWAHL
	d.beginne()
	d.waehle_karte(0, d.freie_karten()[0])
	pruefe(d.phase == Duell.KARTENLOS and d.stimmen.min() >= 0, "Kartenwahl: Bots stimmen mit")
	d = _kampf()
	d.regeln.flagge = 1
	d.zaehle_tod(1, 0)
	d.zaehle_tod(3, 0)
	_bis_kampf(d)
	d.uhr = d.flagge_ab
	d.spieler[3].ort = d.flagge + Vector3(1.2, 0, 0)
	for i in 6000:
		if d.phase != Duell.KAMPF:
			break
		d.tick(DT)
	pruefe(d.durch_flagge and d.killer == 3 and d.punkte == [1, 1] and d.kills == [2, 0], "Flagge: einer erobert sie für sein Team")


## Host und drei Gäste, die nur Nachrichten bekommen
func _gast() -> void:
	var h := Duell.new(Karte.lade("rom"), 4)
	var gaeste := []
	for i in 3:
		var g := Duell.new(Karte.lade("rom"), 4)
		g.fuehrt = false
		gaeste.append(g)
	h.phase_neu.connect(func(_p: int) -> void:
		var n: Dictionary = bytes_to_var(var_to_bytes(h.als_nachricht()))
		pruefe(Duell.nachricht_gut(n), "Nachricht gültig") if not Duell.nachricht_gut(n) else null
		for g: Duell in gaeste:
			g.uebernimm(n))
	h.regeln.ziel = 3
	h.beginne()
	for r in 3:
		_bis_kampf(h)
		for g: Duell in gaeste:
			if g.phase != Duell.KAMPF or range(4).any(func(i: int) -> bool: return g.spieler[i].ort != h.spieler[i].ort or g.spieler[i].stufen != h.spieler[i].stufen):
				pruefe(false, "Gast steht anders als der Gastgeber")
		for nr: int in [0, 1, 3]:
			for g: Duell in gaeste:
				g.zaehle_tod(nr, 2 if nr else 1)
			h.zaehle_tod(nr, 2 if nr else 1)
	pruefe(gaeste.all(func(g: Duell) -> bool: return g.phase == Duell.ENDE and g.sieger == 0 and g.punkte == [3, 0] and g.kills == h.kills and range(4).all(func(i: int) -> bool: return g.spieler[i].kills == h.spieler[i].kills)), "alle Gäste haben denselben Endstand und dieselben Kills")
	var zuviel: Duell = gaeste[0]
	zuviel.spieler[1].kills += 1  # ein Kill, den der Gastgeber nicht mehr gewertet hat
	zuviel._gutschriften.append(1)
	zuviel.uebernimm(h.als_nachricht())
	pruefe(range(4).all(func(i: int) -> bool: return zuviel.spieler[i].kills == h.spieler[i].kills), "ein zu viel gezählter Kill verschwindet mit dem Endstand")
	var n := h.als_nachricht()
	for kaputt: Array in [["n", 3], ["n", 40], ["killer", 4], ["waehler", 4], ["p3", 3], ["o3", Vector3(NAN, 0, 0)], ["t2", 99], ["a2", 99]]:
		var m := n.duplicate()
		m[kaputt[0]] = kaputt[1]
		pruefe(not Duell.nachricht_gut(m), "abgewiesen: %s" % [kaputt])
	var zwei := Duell.new(Karte.lade("rom"))
	zwei.uebernimm(n)
	pruefe(zwei.runde == 0, "eine Nachricht für vier stört kein Duell zu zweit")


func _karte(id: String) -> void:
	var k := Karte.lade(id)
	for seite: Array in k.starts:
		for i in seite.size():
			for j in i:
				var ab := Vector2(seite[i][0], seite[i][1]).distance_to(Vector2(seite[j][0], seite[j][1]))
				if ab < 0.66:
					pruefe(false, "%s: Startplätze nur %.2f m auseinander" % [id, ab])
	var runden := 0
	var zeit := 0.0
	var laengste := 0.0
	var kills := [0, 0, 0, 0]
	var hinaus := 0
	for lauf in 2:
		var d := Duell.new(k, 4)
		d.zufall.seed = lauf
		d.ziel = 4
		d.beginne()
		var bots: Array[Bot] = []
		for nr in 4:
			bots.append(Bot.new(d, nr, "mittel"))
			bots[nr].saat(lauf * 10 + nr)
		var t := 0.0
		while d.phase != Duell.ENDE and t < 420.0:
			t += DT
			for b in bots:
				b.denke(DT)
				b.entscheide(DT)
			d.tick(DT)
			if d.phase == Duell.KAMPF:
				zeit += DT
				laengste = maxf(laengste, d.uhr)
				for s in d.spieler:
					hinaus += int(absf(s.ort.x) > k.halb_x + 0.01 or absf(s.ort.z) > k.halb_z + 0.01 or not s.ort.is_finite())
		runden += d.runde
		for s in d.spieler:
			kills[s.nr] += s.kills
		if d.phase != Duell.ENDE:
			pruefe(false, "%s: nicht fertig, %s" % [id, d.punkte])
	pruefe(hinaus == 0 and kills.min() > 0, "%-11s %d Runden, im Schnitt %.1f s, längste %.0f s, Kills %s" % [id, runden, zeit / runden, laengste, kills])
