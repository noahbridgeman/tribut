extends SceneTree
## Prüft die Karte mit den Floßketten: Mitfahren, Ertrinken, Umsteigen, Ladung, Haken, Geschosse und Bots mit Messern.
## Godot --headless --path . -s tests/test_floesse.gd

const DT := 1.0 / 60.0
var _fehler := 0


func _init() -> void:
	_fahrt()
	_wasser()
	_umsteigen()
	_ladung()
	_dinge()
	_messer()
	print("OK: alle Prüfungen bestanden" if _fehler == 0 else "FEHLER: %d" % _fehler)
	quit(_fehler)


func pruefe(ok: bool, t: String) -> void:
	if not ok:
		_fehler += 1
		print("FALSCH ", t)


func _duell() -> Duell:
	var d := Duell.new(Karte.lade("zug"))
	d.beginne()
	d.seite = 0  # Spieler 0 links auf der Kette bei z < 0
	d.aufstellen()
	d._setze(Duell.KAMPF, 0.0)
	for s in d.spieler:  # nur einer spielt mit, der andere steht weit weg
		s.stufen[Werte.TEMPO] = 0
	return d


func _lauf(d: Duell, sekunden: float) -> void:
	for i in roundi(sekunden / DT):
		d.tick(DT)


func _fahrt() -> void:
	var d := _duell()
	var a := d.spieler[0].ort
	var b := d.spieler[1].ort
	_lauf(d, 5.0)
	pruefe(absf(d.spieler[0].ort.x - a.x - 6.5) < 0.1 and absf(d.spieler[1].ort.x - b.x + 6.5) < 0.1, "wer steht, fährt mit: %s %s" % [d.spieler[0].ort - a, d.spieler[1].ort - b])
	pruefe(d.spieler[0].flach() < 0.01, "wer steht, hat auf dem Floß kein Tempo")
	d.spieler[0].will_springen = true
	_lauf(d, DT)
	d.spieler[0].will_springen = false
	var x := d.spieler[0].ort.x
	_lauf(d, 0.6)
	pruefe(absf(d.spieler[0].ort.x - x - 0.78) < 0.1, "im Sprung bleibt die Fahrt erhalten: %.2f" % (d.spieler[0].ort.x - x))
	# Am Ende hält die Wand auf, das Floß fährt darunter weiter
	var s := d.spieler[0]
	var weit := 0.0
	for i in 60 * 40:
		d.tick(DT)
		weit = maxf(weit, s.ort.x)
	pruefe(weit <= d.karte.halb_x - 0.34, "niemand fährt durch die Wand: %.2f" % weit)
	# Ein Umlauf später liegt alles wieder gleich
	var k := Karte.lade("zug")
	var vorher := k.von.duplicate()
	k.stelle(k.periode / 1.3)
	for i in k.fest:
		pruefe(vorher[i].distance_to(k.von[i]) < 0.01, "Umlauf passt nicht bei Kasten %d" % i)


func _wasser() -> void:
	var d := _duell()
	var s := d.spieler[0]
	s.ort = Vector3(-17, 1, -4)
	s.yaw = 0.0  # Blick nach -z, zum Ufer
	s.lauf = Vector2(0, 1)
	_lauf(d, 3.0)
	pruefe(s.ertrunken and not s.lebt, "im Wasser stirbt man, Ort %s" % s.ort)
	pruefe(d.punkte[1] == 1, "Ertrinken zählt für den Gegner")


func _umsteigen() -> void:
	var d := _duell()
	var s := d.spieler[0]
	var drueben := false
	for i in 60 * 30:  # am Rand stehen, bis gegenüber ein Floß liegt, dann gehen
		s.lauf = Vector2.ZERO
		s.yaw = PI
		if s.ort.z < -0.6 or d.karte.hoechste(s.ort.x, 0.9, 0.8, 1.0) >= 0.0 and d.karte.hoechste(s.ort.x, 1.01, 0.8, 1.8) < 0.0 or s.ort.z > 0.0 and s.ort.z < 1.0:
			s.lauf = Vector2(0, 0.6)
		d.tick(DT)
		if not s.lebt:
			break
		if s.ort.z > 0.9:
			drueben = true
			break
	pruefe(drueben and s.lebt and s.mit < 0.0, "umsteigen klappt: Ort %s, Fahrt %.1f" % [s.ort, s.mit])


## Die Ladung der anderen Kette schiebt Spieler zur Seite, nie durch sie hindurch und nie aus der Karte.
func _ladung() -> void:
	var tief := 0.0
	var hinaus := 0
	var weg := 0.0
	for z0 in 12:
		var d := _duell()
		var s := d.spieler[0]
		s.ort = Vector3(20.5, 1.0, -0.4 - z0 * 0.45)
		for i in 60 * 45:
			var vor := s.ort
			d.tick(DT)
			if not s.lebt:
				break
			weg = maxf(weg, vor.distance_to(s.ort))
			hinaus += int(absf(s.ort.x) > d.karte.halb_x or absf(s.ort.z) > d.karte.halb_z)
			var drin := d.karte.hoechste(s.ort.x, s.ort.y + 0.5, s.ort.z, 1.2, 0.0)
			tief = maxf(tief, 0.0 if drin < 0.0 else 1.0)
	pruefe(hinaus == 0, "gedrängt, aber aus der Karte: %d Bilder" % hinaus)
	pruefe(weg < 0.4, "gedrängt mit einem Satz von %.2f m" % weg)
	pruefe(tief == 0.0, "die Mitte einer Figur steckt in einer Ladung")


func _dinge() -> void:
	var d := _duell()
	var s := d.spieler[0]
	var g := Geschoss.new()
	g.nr = 0
	g.art = Werte.RAUCH
	g.ort = s.ort + Vector3(0.6, 0.3, 0)
	d.geschosse.append(g)
	_lauf(d, 0.4)
	var x := g.ort.x - s.ort.x
	_lauf(d, 0.3)
	pruefe(absf(g.ort.x - s.ort.x - x) < 0.05, "eine liegende Granate fährt mit: %.2f" % (g.ort.x - s.ort.x - x))
	var b := Geschoss.new()
	b.nr = 1
	b.art = Werte.BOLZEN
	b.ort = s.ort + Vector3(0, 1.0, 0)
	b.tempo = Vector3(30, 0, 0)
	s.ort.z = -5.6
	d.geschosse.append(b)
	_lauf(d, 0.4)
	pruefe(b.steckt, "der Bolzen steckt in der Kiste")
	x = b.ort.x
	_lauf(d, 1.0)
	pruefe(absf(b.ort.x - x - 1.3) < 0.05, "der Bolzen fährt mit der Kiste: %.2f" % (b.ort.x - x))
	_lauf(d, 40.0)
	pruefe(not d.geschosse.has(b), "der Bolzen ist mit dem Floß verschwunden")


## Beide nur mit Nahkampfwaffen: Sie müssen einander über beide Ketten finden.
func _messer() -> void:
	var laengste := 0.0
	var ertrunken := 0
	var wechsel := 0
	for lauf in 8:
		var d := Duell.new(Karte.lade("zug"))
		d.zufall.seed = lauf
		d.beginne()
		for s in d.spieler:
			s.stufen[Werte.WAFFE] = Werte.TIEFSTE
		d.seite = 0
		d.aufstellen()
		d._setze(Duell.KAMPF, 0.0)
		var bots := [Bot.new(d, 0, "schwer"), Bot.new(d, 1, "schwer")]
		bots[0].saat(lauf)
		bots[1].saat(lauf + 50)
		var t := 0.0
		var seite := [false, true]
		while d.phase == Duell.KAMPF and t < 120.0:
			t += DT
			for b: Bot in bots:
				b.denke(DT)
			d.tick(DT)
			for s in d.spieler:
				if s.lebt and (s.ort.z > 0.6) != seite[s.nr] and absf(s.ort.z) > 0.6:
					seite[s.nr] = not seite[s.nr]
					wechsel += 1
		laengste = maxf(laengste, t)
		for s in d.spieler:
			ertrunken += int(s.ertrunken)
	print("Messer: längste Runde %.0f s, ertrunken %d von 8, Kette gewechselt %d mal" % [laengste, ertrunken, wechsel])
	pruefe(laengste < 90.0, "Nahkampf-Bots finden einander nicht: %.0f s" % laengste)
	pruefe(ertrunken <= 2, "Bots ertrinken zu oft: %d von 8" % ertrunken)
	pruefe(wechsel > 0, "kein Bot hat die Kette gewechselt")
