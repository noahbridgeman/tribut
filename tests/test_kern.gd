extends SceneTree
## Prüft Stufen, tribut-Wahl, alle Waffen, Geschosse und Haken ohne Bild:
##   Godot --headless --path . -s tests/test_kern.gd

const DT := 1.0 / 120.0

var fehler := 0
var gezaehlt := 0  # bricht ein Skript ab, fehlen Prüfungen
var k: Karte


func _init() -> void:
	k = Karte.lade("siegerplatz")
	_wahl()
	_stufen()
	for id: String in Werte.WAFFEN:
		_kill(id)
	_besonderes()
	_geschosse()
	_haken()
	_raten()
	_zufallsduelle()
	pruefe(gezaehlt >= 70, "alle Teile gelaufen (%d Prüfungen)" % gezaehlt)
	print("FEHLER: %d" % fehler if fehler else "OK: alle Prüfungen bestanden")
	quit(1 if fehler else 0)


func pruefe(gut: bool, was: String) -> void:
	gezaehlt += 1
	if not gut:
		fehler += 1
	print(("ok    " if gut else "FALSCH ") + was)


func kampf(id := "wolf", abstand := 6.0) -> Duell:
	var d := Duell.new(k)
	d.zufall.seed = 11
	d.regeln.haken = 1
	d.beginne()
	d.phase = Duell.KAMPF
	d.spieler[0].neu(Vector3(-11, 0, -4), PI)
	d.spieler[1].neu(Vector3(-11, 0, -4 + abstand), 0.0)
	d.spieler[0].ruesten(id)
	return d


func laufe(d: Duell, zeit: float, dt := DT) -> void:
	for i in roundi(zeit / dt):
		d.tick(dt)


## Schild und Wurf der Bratpfanne
func _pfanne() -> void:
	# Schild: 0 schießt, 1 schützt sich
	for q: Array in [["Brust von vorn", 1.25, 0.0, true], ["Beine", 0.45, 0.0, false], ["Kopf", 1.65, 0.0, false], ["Rücken", 1.25, PI, false], ["Seite", 1.25, PI / 2, false]]:
		var d := kampf("gams", 6.0)
		var g := d.spieler[1]
		g.ruesten("karpfen")
		g.yaw = q[2]
		g.will_zielen = true
		d.spieler[0].will_zielen = true
		laufe(d, 0.7)
		var s := d.spieler[0]
		s.pitch = atan2(q[1] - Werte.AUGE, 6.0)
		var arten := []
		d.schuss.connect(func(_n: int, e: Array) -> void: arten.append(e[0][2]))
		s.will_feuern = true
		laufe(d, 0.05)
		pruefe((g.leben == 100.0) == q[3] and arten == [3 if q[3] else 1], "Pfanne als Schild, %s: %s" % [q[0], "gehalten" if q[3] else "getroffen"])
	# Hinter dem Schild wird nicht geschlagen, ohne Schild schon. Bolzen prallen ab, Raketen nicht
	var d := kampf("karpfen", 1.5)
	d.spieler[0].will_zielen = true
	laufe(d, 0.4)
	d.spieler[0].will_feuern = true
	d.spieler[0].will_schlagen = true
	laufe(d, 1.0)
	pruefe(d.spieler[1].leben == 100.0, "hinter der Pfanne kein Schlag")
	d.spieler[0].will_zielen = false
	laufe(d, 0.5)
	pruefe(d.spieler[1].leben < 100.0, "Schild unten: Schlag trifft")
	for id: String in ["uhu", "keiler"]:
		d = kampf(id, 8.0)
		var g := d.spieler[1]
		g.ruesten("karpfen")
		g.will_zielen = true
		d.spieler[0].will_zielen = true
		laufe(d, 0.8)
		d.spieler[0].pitch = atan2(1.2 - Werte.AUGE, 8.0)
		d.spieler[0].will_feuern = true
		laufe(d, 1.2)
		pruefe(g.lebt == (id == "uhu"), "Schild gegen %s" % Werte.WAFFEN[id]["name"])
	# Wurf: tötet, liegt danach am Boden, dazwischen nur Fäuste
	d = kampf("karpfen", 8.0)
	var s := d.spieler[0]
	s.pitch = -0.05
	s.will_werfen = true
	laufe(d, 0.1)
	pruefe(s.holt_aus == Werte.PFANNE and s.messer == 1, "Pfanne: ausgeholt")
	s.will_werfen = false
	laufe(d, 0.6)
	pruefe(not d.spieler[1].lebt and s.nur_faeuste(), "geworfene Pfanne tötet auf 8 m")
	d = kampf("karpfen", 8.0)
	s = d.spieler[0]
	s.pitch = -0.35
	s.will_werfen = true
	laufe(d, 0.1)
	s.will_werfen = false
	laufe(d, 4.0)
	pruefe(s.nur_faeuste() and d.geschosse.size() == 1 and d.geschosse[0].steckt and d.geschosse[0].ort.y < 0.1 and d.spieler[1].lebt, "Pfanne liegt am Boden und kommt nicht von selbst zurück")
	s.will_zielen = true
	laufe(d, 0.5)
	pruefe(s.anlegen == 0.0, "ohne Pfanne kein Schild")
	s.will_zielen = false
	var liegt := d.geschosse[0].ort
	d.spieler[1].ort = liegt * Vector3(1, 0, 1)
	laufe(d, 0.5)
	pruefe(d.geschosse.size() == 1, "der Gegner kann sie nicht aufheben")
	s.ort = d.spieler[1].ort + Vector3(0, 0, -1.6)
	var schaden := []
	d.treffer.connect(func(_v: int, _a: int, sch: float, _k: bool) -> void: schaden.append(sch))
	s.will_feuern = true
	laufe(d, 2.0)
	pruefe(schaden == [25.0, 25.0, 25.0], "Fäuste: 25 je Schlag, alle 0,8 s %s" % [schaden])
	s.will_feuern = false
	s.ort = liegt * Vector3(1, 0, 1)
	laufe(d, 0.1)
	pruefe(s.hat_pfanne() and d.geschosse.is_empty(), "Pfanne wieder aufgehoben")
	# Unerreichbar oder verschwunden: nach 2 s zurück
	s.messer = 0
	laufe(d, 1.8)
	pruefe(s.nur_faeuste(), "noch weg")
	laufe(d, 0.4)
	pruefe(s.hat_pfanne(), "verlorene Pfanne kommt zurück")
	# Würfe in alle Richtungen auf jeder Karte: Immer liegt sie greifbar oder ist wieder da
	for id: String in Karte.alle():
		var karte := Karte.lade(id)
		var fehlt := 0
		for i in 24:
			var w := Duell.new(karte)
			w.laedt_selbst = true
			w.beginne()
			w.phase = Duell.KAMPF
			var a := w.spieler[0]
			var p: Array = karte.starts[i % 2][i % 3]
			a.neu(Vector3(p[0], p[2] if p.size() > 2 else 0.0, p[1]), i * TAU / 12.0)
			w.spieler[1].lebt = false
			a.ruesten("karpfen")
			a.pitch = [0.9, 0.4, 0.1][i % 3]
			a.will_werfen = true
			w.tick(DT)
			a.will_werfen = false
			for z in 1000:
				w.tick(DT)
			if a.nur_faeuste() and not (w.geschosse.size() == 1 and w.geschosse[0].steckt):
				fehlt += 1
		pruefe(fehlt == 0, "Pfannenwürfe auf %s (%d verloren)" % [id, fehlt])


## Das Gladiatorenschild: 0 schießt, 1 hält es
func _schild() -> void:
	for q: Array in [["Brust von vorn", 1.2, 0.0, false, true], ["Kopf von vorn", 1.65, 0.0, false, true], ["Füße", 0.2, 0.0, false, false], ["Seite", 1.2, PI / 2, false, false], ["Rücken", 1.2, PI, false, false],
			["im Sprint von vorn", 1.2, 0.0, true, false], ["im Sprint von links", 1.2, -PI / 2, true, true], ["im Sprint von rechts", 1.2, PI / 2, true, false], ["im Sprint links am Kopf", 1.65, -PI / 2, true, false]]:
		for id: String in ["gams", "uhu"]:
			var d := kampf(id, 6.0)
			var g := d.spieler[1]
			var s := d.spieler[0]
			g.ruesten("igel")
			g.yaw = q[2]
			s.will_zielen = true
			if q[3]:
				g.lauf = Vector2(0, 1)
				g.will_sprint = true
			var blocks := [0]
			d.schuss.connect(func(nr: int, enden: Array) -> void: blocks[0] += int(nr == 0 and enden[0][2] == 3))
			d.geblockt.connect(func(nr: int, _o: Vector3, _n: Vector3) -> void: blocks[0] += int(nr == 1))
			laufe(d, 0.8)
			for i in 24:  # genau zielen, auch auf den Läufer
				g.ort = Vector3(-11, 0, 2)
				s.rueck = Vector2.ZERO
				s.pitch = atan2(float(q[1]) - 1.64, 6.0 - (0.0 if q[1] == 1.65 else 0.3))
				s.will_feuern = i == 0
				d.tick(DT)
			pruefe((blocks[0] == 1 and g.leben == 100.0) if q[4] else (blocks[0] == 0 and g.leben < 100.0), "Gladiatorenschild, %s mit %s: %s" % [q[0], Werte.WAFFEN[id]["name"], "hält" if q[4] else "trifft"])
	# Tempo
	var tempo := []
	for id: String in ["wolf", "igel"]:
		for rennt: bool in [false, true]:
			var d := kampf(id)
			d.spieler[1].ort = Vector3(12, 0, 4)
			var s := d.spieler[0]
			s.lauf = Vector2(0, 1)
			s.will_sprint = rennt
			laufe(d, 0.8)
			tempo.append(s.flach())
	pruefe(absf(tempo[2] / tempo[0] - 0.85) < 0.02 and absf(tempo[3] / tempo[1] - 0.85) < 0.02 and tempo[2] < tempo[0] * Werte.RUECKWAERTS, "mit dem Schild etwas langsamer: %.1f statt %.1f, im Sprint %.1f statt %.1f m/s" % [tempo[2], tempo[0], tempo[3], tempo[1]])
	# Stoß mit beiden Tasten, danach kurz offen
	for taste: StringName in [&"will_feuern", &"will_schlagen"]:
		var d := kampf("igel", 1.5)
		var s := d.spieler[0]
		var f := d.spieler[1]
		laufe(d, 0.5)
		pruefe(not s.deckung().is_empty(), "Schild ist oben")
		s.set(taste, true)
		d.tick(DT)
		s.set(taste, false)
		pruefe(absf(f.leben - 45.0) < 0.01, "Stoß macht 55 Schaden (%s)" % taste)
		laufe(d, 0.3)
		pruefe(s.deckung().is_empty(), "nach dem Stoß offen")
		laufe(d, 0.5)
		pruefe(not s.deckung().is_empty() and f.leben == 45.0, "danach wieder zu")
	# Granate statt Messer, das Schild ist dabei unten. Explosionen gehen hindurch
	var d := kampf("igel", 6.0)
	var s := d.spieler[0]
	laufe(d, 0.5)
	s.will_werfen = true
	laufe(d, 0.3)
	pruefe(s.holt_aus == Werte.GRANATE and s.deckung().is_empty(), "beim Ausholen offen")
	s.will_werfen = false
	d.tick(DT)
	pruefe(s.granaten == 0 and d.geschosse.size() == 1 and d.geschosse[0].art == Werte.GRANATE, "wirft eine Granate")
	d = kampf("keiler", 8.0)
	d.spieler[1].ruesten("igel")
	laufe(d, 0.6)
	d.spieler[0].pitch = -0.08
	d.spieler[0].will_feuern = true
	laufe(d, 0.6)
	pruefe(not d.spieler[1].lebt, "Raketen gehen durch das Schild")
	d = kampf("wolf", 1.5)
	d.spieler[1].ruesten("igel")
	laufe(d, 0.6)
	d.spieler[0].will_schlagen = true
	d.tick(DT)
	pruefe(d.spieler[1].leben == 75.0, "ein Schlag trifft auch hinter das Schild")


func _wahl() -> void:
	var d := Duell.new(k)
	d.ziel = 25
	d.beginne()
	pruefe(d.spieler[0].stufen == [0, 0, 0] and d.spieler[0].leben == 100.0, "Start auf Stufe 0")
	laufe(d, 2.7)
	d.verletze(d.spieler[1], 500)
	pruefe(d.phase == Duell.WAHL and d.waehler == 1 and d.opfer == 0, "nach dem Kill wählt der Getötete, es trifft den Killer")
	pruefe(not d.waehle(0, 1) and d.phase == Duell.WAHL, "der Killer darf nicht wählen")
	pruefe(not d.waehle(1, 7), "unbekannte Reihe wird abgelehnt")
	pruefe(d.waehle(1, 1) and d.spieler[0].stufen == [0, 1, 0] and d.phase == Duell.ENTHUELLT, "Leben gewählt")
	pruefe(not d.waehle(1, 1), "zweite Wahl wird abgelehnt")
	laufe(d, 1.8)
	pruefe(d.phase == Duell.COUNTDOWN and d.runde == 2 and d.spieler[0].leben == 88.0 and d.spieler[1].leben == 100.0, "nächste Runde mit 88 HP")
	laufe(d, 2.7)
	d.verletze(d.spieler[1], 500)
	laufe(d, 12.1)
	pruefe(d.phase == Duell.ENTHUELLT and d.spieler[0].stufen.reduce(func(a: int, b: int) -> int: return a + b) == 2, "nach 12 s wählt der Zufall")
	d.spieler[0].stufen = [5, 5, 4]
	d.naechste_runde()
	laufe(d, 2.7)
	d.verletze(d.spieler[1], 500)
	pruefe(not d.waehlbar(0) and d.waehlbar(2) and not d.waehle(1, 0), "Tiefpunkt ist gesperrt")
	d.waehle(1, 2)
	laufe(d, 1.8 + 2.7)
	pruefe(d.spieler[0].waffe["nahkampf"], "Stufe 5 ist eine Nahkampfwaffe")
	d.verletze(d.spieler[1], 500)
	pruefe(d.phase == Duell.PAUSE and d.waehler == -1, "ganz unten entfällt die Wahl")
	var gast := Duell.new(k)
	gast.fuehrt = false
	gast._setze(Duell.WAHL, 1.0)
	laufe(gast, 2.0)
	pruefe(gast.phase == Duell.WAHL and gast.uhr == 0.0, "der Gast entscheidet nichts selbst")


func _stufen() -> void:
	var erwartet := [[5.4, 7.02], [5.02, 6.53], [4.64, 6.04], [4.21, 5.48], [3.78, 4.91], [3.24, 3.24]]
	for st in 6:
		var d := kampf()
		var s := d.spieler[0]
		d.spieler[1].ort = Vector3(12, 0, 4)
		s.stufen[0] = st
		s.lauf = Vector2(0, 1)
		laufe(d, 0.7)
		var geht := s.flach()
		s.neu(Vector3(-11, 0, -4), PI)
		s.will_sprint = true
		laufe(d, 0.7)
		var rennt := s.flach()
		s.will_ducken = true
		d.tick(DT)
		var rutscht := s.rutscht > 0.0
		s.will_ducken = false
		s.will_sprint = false
		s.lauf = Vector2.ZERO
		laufe(d, 0.8)
		s.will_springen = true
		laufe(d, 0.1)
		var springt := s.ort.y > 0.2
		pruefe(absf(geht - erwartet[st][0]) < 0.06 and absf(rennt - erwartet[st][1]) < 0.08 and rutscht == (st < 3) and springt == (st < 4) and s.kann_haken() == [2, 1, 0, 0, 0, 0][st],
			"Tempo-Stufe %d: %.2f / %.2f m/s, Rutschen %s, Springen %s, Haken %d" % [st, geht, rennt, rutscht, springt, s.kann_haken()])
		s.stufen[1] = st
		s.neu(Vector3(-11, 0, -4), 0.0)
		pruefe(s.leben == [100.0, 88.0, 75.0, 62.0, 49.0, 36.0][st], "Leben-Stufe %d: %d HP" % [st, s.leben])
	var d := kampf()
	var s := d.spieler[0]
	s.stufen = [4, 3, 0]
	s.neu(Vector3(-11, 0, -4), 0.0)
	s.leben = 10.0
	s.treffer_t = 0.0
	laufe(d, 3.9)
	pruefe(s.leben == 10.0, "Leben füllt sich erst nach 4 s")
	laufe(d, 8.0)
	pruefe(s.leben == 62.0, "und nur bis zum eigenen Maximum")
	s.munition = 3
	s.will_laden = true
	d.tick(DT)
	pruefe(absf(s.laden_dauer - 2.0 / 0.7) < 0.001, "Nachladen dauert auf Tempo-Stufe 4 länger (%.2f s)" % s.laden_dauer)


## Treffer und Zeit bis zum Kill bei 100 HP auf 6 m, im Nahkampf 1,5 m
func _kill(id: String) -> void:
	var soll := {"wolf": [6, 0.42], "luchs": [5, 0.45], "wiesel": [7, 0.45], "falke": [3, 0.56], "gams": [2, 1.16], "hirsch": [2, 1.0], "keiler": [1, 0.16],
		"dachs": [2, 0.71], "baer": [1, 0.0], "adler": [3, 0.73], "uhu": [1, 0.12], "marder": [2, 0.57], "karpfen": [2, 0.77], "igel": [2, 1.0]}
	var w := Werte.waffe(id)
	var d := kampf(id, 1.5 if w["nahkampf"] else 6.0)
	var s := d.spieler[0]
	var f := d.spieler[1]
	s.will_zielen = not w["nahkampf"]  # mit der Pfanne wäre das der Schild
	s.pitch = atan2(0.95 - 1.64, 6.0) if not w["nahkampf"] else 0.0
	laufe(d, 0.6)
	var n := [0]
	d.treffer.connect(func(_v: int, _a: int, _s: float, _k: bool) -> void: n[0] += 1)
	var t := 0.0
	var tipp := 0
	while f.lebt and t < 6.0:
		s.rueck = Vector2.ZERO
		tipp += 1
		s.will_feuern = w["auto"] or tipp % 2 == 1
		d.tick(DT)
		t += DT
	pruefe(n[0] == soll[id][0] and absf(t - soll[id][1]) < 0.06 and d.punkte == [1, 0], "%s: Kill mit %d Treffern in %.2f s" % [w["name"], n[0], t])


func _besonderes() -> void:
	# Halbautomatik: Halten schießt einmal
	for id: String in ["falke", "adler", "gams", "baer"]:
		var d := kampf(id)
		d.spieler[1].ort = Vector3(12, 0, 4)
		d.spieler[0].will_feuern = true
		laufe(d, 1.5)
		pruefe(d.spieler[0].schuesse == 1, "%s schießt beim Halten nur einmal" % id)
	# Luchs: ein Tipp sind drei Schüsse
	var d := kampf("luchs")
	d.spieler[1].ort = Vector3(12, 0, 4)
	d.spieler[0].will_feuern = true
	d.tick(DT)
	d.spieler[0].will_feuern = false
	laufe(d, 1.0)
	pruefe(d.spieler[0].schuesse == 3, "Luchs: ein Tipp sind drei Schüsse")
	# Schuss aus dem Sprint wird gemerkt
	d = kampf("gams")
	var s := d.spieler[0]
	d.spieler[1].ort = Vector3(12, 0, 4)
	s.lauf = Vector2(0, 1)
	s.will_sprint = true
	laufe(d, 0.5)
	s.will_sprint = false
	s.will_feuern = true
	d.tick(DT)
	s.will_feuern = false
	pruefe(s.schuesse == 0, "aus dem Sprint schießt die Waffe nicht sofort")
	laufe(d, 0.3)
	pruefe(s.schuesse == 1, "der gemerkte Schuss kommt, wenn sie oben ist")
	# Abfall über die Entfernung
	d = kampf()
	pruefe(d._abfall(Werte.waffe("wolf"), 24.0) == 1.0 and absf(d._abfall(Werte.waffe("wolf"), 60.0) - 0.72) < 1e-6 and absf(d._abfall(Werte.waffe("dachs"), 23.0) - 0.725) < 1e-6, "Schaden fällt mit der Entfernung")
	_streuung()
	# Nahkampf trifft nur nach vorn
	d = kampf("marder", 1.5)
	d.spieler[0].yaw = 0.0
	d.spieler[0].will_feuern = true
	laufe(d, 0.4)
	pruefe(d.spieler[0].treffer == 0, "Dolch trifft nicht nach hinten")
	d.spieler[0].will_feuern = false
	d.spieler[1].ort = Vector3(12, 0, 4)
	d.spieler[0].yaw = PI
	d.spieler[0].lauf = Vector2(0, 1)
	laufe(d, 0.6)
	pruefe(absf(d.spieler[0].flach() - 5.4 * 1.08) < 0.05, "mit Nahkampfwaffe 8 % schneller")


## Angelegt: im Stehen am genauesten, Laufen, Springen und Dauerfeuer streuen mehr. Nur Gams und Hirsch bleiben immer genau. Der Rückstoß folgt einem Muster.
func _streuung() -> void:
	for id: String in Werte.WAFFEN:
		var w := Werte.waffe(id)
		if w["nahkampf"]:
			continue
		pruefe(int(w["kugeln"]) <= Werte.MEISTE_KUGELN, "%s: alle Kugeln kommen online an" % id)
		var d := kampf(id)
		var s := d.spieler[0]
		s.anlegen = 1.0
		s.boden = true
		var steht := d.streuung(s)
		s.tempo = Vector3(Werte.GEHEN * Werte.ZIELEN, 0, 0)
		var laeuft := d.streuung(s)
		s.boden = false
		var springt := d.streuung(s)
		if w["repetiert"]:
			pruefe(is_equal_approx(steht, w["visier"]) and steht < 0.0005 and laeuft == steht and springt == steht, "%s: angelegt auch im Laufen und Springen genau" % id)
		else:
			pruefe(is_equal_approx(steht, w["visier"]) and laeuft > steht and springt > laeuft, "%s: Stehen, Laufen, Sprung streuen immer mehr" % id)
		s.boden = true
		s.anlegen = 0.0
		pruefe(d.streuung(s) > laeuft, "%s: aus der Hüfte ungenauer als angelegt" % id)
	# Im Gehen und im Sprung gezielt geschossen: jeder Schuss sitzt am Kopf
	for id: String in ["gams", "hirsch"]:
		for hoch in [false, true]:
			var koepfe := 0
			for n in 30:
				var d := kampf(id, 14.0)
				d.zufall.seed = n
				var s := d.spieler[0]
				s.will_zielen = true
				laufe(d, 0.6)
				s.lauf = Vector2(1.0 if n % 2 else -1.0, 0)
				s.will_springen = hoch
				laufe(d, 0.12)
				var z := d.spieler[1].ort + Vector3(0, d.spieler[1].hoehe() - 0.17, 0) - s.auge() - s.tempo * DT + Vector3(0, s.hub, 0)
				s.yaw = atan2(-z.x, -z.z)
				s.pitch = atan2(z.y, Vector2(z.x, z.z).length())
				s.will_feuern = true
				d.tick(DT)
				koepfe += s.koepfe if s.flach() > 1.0 and s.boden != hoch else 0
			pruefe(koepfe == 30, "%s: %d von 30 Kopfschüssen im %s" % [id, koepfe, "Sprung" if hoch else "Gehen"])
	# Dauerfeuer: wird breiter, beruhigt sich, zieht bei jeder Salve gleich
	var zug := []
	for n in 2:
		var d := kampf("wolf")
		var s := d.spieler[0]
		d.spieler[1].ort = Vector3(12, 0, 4)
		s.will_zielen = true
		laufe(d, 0.5)
		s.will_feuern = true
		laufe(d, 0.45)
		zug.append(s.rueck)
		laufe(d, 0.5)
		pruefe(s.streu > 0.95 and d.streuung(s) > 0.015, "Wolf streut im Dauerfeuer deutlich mehr")
		s.will_feuern = false
		laufe(d, 1.0)
		pruefe(d.streuung(s) < 0.0045 and s.rueck.length() < 0.001, "nach einer Pause ist der Wolf wieder ruhig")
	pruefe((zug[0] as Vector2).distance_to(zug[1]) < 0.012 and (zug[0] as Vector2).x > 0.03 and (zug[0] as Vector2).y > 0.005, "Rückstoß folgt dem Muster")


func _geschosse() -> void:
	# Bolzen steckt, lässt sich aufheben, ohne Vorrat kein Nachladen
	var d := kampf("uhu")
	var s := d.spieler[0]
	d.spieler[1].ort = Vector3(12, 0, 4)
	s.pitch = -0.6
	s.vorrat = 0
	s.will_feuern = true
	d.tick(DT)
	s.will_feuern = false
	laufe(d, 1.0)
	pruefe(d.geschosse.size() == 1 and d.geschosse[0].steckt and s.munition == 0 and s.laden <= 0.0, "Bolzen steckt, ohne Vorrat kein Nachladen")
	s.ort = Vector3(d.geschosse[0].ort.x, 0, d.geschosse[0].ort.z)
	laufe(d, 0.3)
	pruefe(d.geschosse.is_empty() and s.laden > 0.0, "aufgehoben und nachgeladen")
	laufe(d, 2.7)
	pruefe(s.munition == 1 and s.vorrat == 0, "Bolzen eingelegt")
	# Wurfmesser
	d = kampf("marder", 8.0)
	s = d.spieler[0]
	s.pitch = -0.05
	s.will_werfen = true
	laufe(d, 0.1)
	pruefe(s.messer == 1 and s.holt_aus == Werte.MESSER, "geworfen wird erst beim Loslassen")
	s.will_werfen = false
	laufe(d, 0.5)
	pruefe(not d.spieler[1].lebt and s.messer == 0, "Wurfmesser tötet auf 8 m")
	_pfanne()
	_schild()
	# Kopftreffer mit dem Bolzen
	d = kampf("uhu", 8.0)
	s = d.spieler[0]
	s.will_zielen = true
	laufe(d, 0.4)
	var kopf := [false, 0.0]
	d.treffer.connect(func(_v: int, _a: int, sch: float, ko: bool) -> void:
		kopf[0] = ko
		kopf[1] = sch)
	s.pitch = 0.01
	s.will_feuern = true
	laufe(d, 0.4)
	pruefe(kopf[0] and kopf[1] == 160.0, "Bolzen in den Kopf: 160")
	# Rakete: Selbstschaden nie tödlich, Raketensprung
	d = kampf("keiler")
	s = d.spieler[0]
	d.spieler[1].ort = Vector3(12, 0, 4)
	s.leben = 5.0
	s.pitch = -1.5
	s.will_feuern = true
	var hoch := 0.0
	for i in 120:
		d.tick(DT)
		hoch = maxf(hoch, s.ort.y)
	pruefe(s.lebt and s.leben >= 1.0 and s.leben < 5.0 and hoch > 1.0, "Raketensprung %.2f m hoch, bleibt bei %.0f HP" % [hoch, s.leben])
	# Rakete neben den Gegner: Explosion
	d = kampf("keiler", 7.0)
	s = d.spieler[0]
	s.pitch = atan2(-1.6, 5.8)
	s.will_feuern = true
	laufe(d, 0.5)
	pruefe(d.spieler[1].leben < 60.0 and d.spieler[1].leben > 0.0, "Explosion daneben trifft (%.0f HP)" % d.spieler[1].leben)
	# Granate: springt, geht nach 2,1 s hoch, eine pro Runde
	d = kampf("wolf", 6.0)
	s = d.spieler[0]
	s.pitch = -1.0
	s.will_werfen = true
	d.tick(DT)
	s.will_werfen = false
	laufe(d, 2.0)
	pruefe(d.geschosse.size() == 1 and d.spieler[1].leben == 100.0 and s.granaten == 0, "Granate liegt noch")
	laufe(d, 0.2)
	pruefe(d.geschosse.is_empty() and d.spieler[1].leben < 60.0 and s.lebt, "geworfene Granate trifft hart (Gegner %.0f HP)" % d.spieler[1].leben)
	d = kampf("wolf", 12.0)
	s = d.spieler[0]
	var eigene := Geschoss.new()
	eigene.art = Werte.GRANATE
	eigene.ort = s.ort + Vector3(1.5, 0.07, 0)
	eigene.t = Werte.GRANATE_ZEIT
	d.geschosse.append(eigene)
	laufe(d, 0.05)
	pruefe(not s.lebt and d.spieler[1].lebt and d.punkte[1] == 1, "eigene Granate tötet auch den Werfer")
	pruefe(Duell.granatenschaden(3.5) >= 100.0 and absf(Duell.granatenschaden(3.5001) - 95.0) < 0.1 and Duell.granatenschaden(5.0) > Duell.granatenschaden(6.5) and Duell.granatenschaden(8.0) == 0.0,
		"Granate: sicher tödlich bis 3,5 m, dann abfallend bis 8 m")
	for q: Array in [[3.0, true], [5.0, false]]:  # Abstand am Boden zur Granate
		d = kampf("wolf", 6.0)
		s = d.spieler[0]
		s.ort.z = -12.0
		var g := Geschoss.new()
		g.art = Werte.GRANATE
		g.ort = d.spieler[1].ort + Vector3(0, 0.07, -q[0])
		g.t = Werte.GRANATE_ZEIT
		d.geschosse.append(g)
		laufe(d, 0.05)
		pruefe(d.spieler[1].lebt != q[1] and (q[1] or d.spieler[1].leben < 90.0), "Granate in %.0f m: %s" % [q[0], "tot" if q[1] else "verletzt, %.0f HP" % d.spieler[1].leben])
	# Warnung in der Anzeige: fremde Granate, Abstand, eigene erst nach dem Wurf, nie hinter einer Wand
	for q: Array in [[1, 0.0, 4.0, true], [1, 0.0, 9.0, false], [0, 0.1, 4.0, false], [0, 1.0, 4.0, true]]:
		d = kampf("wolf", 12.0)
		var w := Geschoss.new()
		w.art = Werte.GRANATE
		w.nr = q[0]
		w.t = q[1]
		w.ort = d.spieler[0].ort + Vector3(0, 0.07, q[2])
		d.geschosse.append(w)
		pruefe(d.nahe_granaten(d.spieler[0]).size() == int(q[3]), "Warnung vor %s Granate nach %.1f s in %.0f m: %s" % ["eigener" if q[0] == 0 else "fremder", q[1], q[2], "ja" if q[3] else "nein"])
		w.art = Werte.RAUCH
		pruefe(d.nahe_granaten(d.spieler[0]).is_empty(), "keine Warnung vor Rauch")
	var kolosseum := Duell.new(Karte.lade("kolosseum"))
	kolosseum.beginne()
	kolosseum.phase = Duell.KAMPF
	var gedeckt := 0
	for i in 400:
		var w := Geschoss.new()
		w.art = Werte.GRANATE
		w.nr = 1
		w.ort = kolosseum.spieler[0].ort + Vector3(kolosseum.zufall.randf_range(-7, 7), 0.07, kolosseum.zufall.randf_range(-7, 7))
		kolosseum.geschosse.assign([w])
		var frei := kolosseum.karte.frei(w.ort + Vector3(0, 0.25, 0), kolosseum.spieler[0].brust())
		if not frei:
			gedeckt += 1
			if not kolosseum.nahe_granaten(kolosseum.spieler[0]).is_empty():
				pruefe(false, "keine Warnung durch Wände")
	pruefe(gedeckt > 0, "keine Warnung durch Wände (%d Orte hinter Deckung)" % gedeckt)
	# Beide im Umkreis: Der Kill zählt für den Werfer
	d = kampf("wolf", 2.0)
	s = d.spieler[0]
	var beide := Geschoss.new()
	beide.art = Werte.GRANATE
	beide.ort = s.ort + Vector3(0, 0.07, 1)
	beide.t = Werte.GRANATE_ZEIT
	d.geschosse.append(beide)
	laufe(d, 0.05)
	pruefe(d.punkte == [1, 0] or Array(d.punkte) == [1, 0], "Granate zwischen beiden: Punkt für den Werfer")
	# Faustschlag: mit jeder Waffe, schwach, kurz, mit Pause
	for id: String in Werte.WAFFEN:
		d = kampf(id, 1.5)
		s = d.spieler[0]
		s.laden = 0.5 if s.waffe["magazin"] else 0.0
		s.will_schlagen = true
		laufe(d, 0.4)
		if id == "igel":  # schlägt stattdessen mit dem Schild
			continue
		pruefe(d.spieler[1].leben == 100.0 - Werte.SCHLAG and s.treffer == 1 and s.schuesse == 1, "Schlag mit %s: 25 Schaden, auch beim Laden" % id)
	d = kampf("wolf", 1.5)
	s = d.spieler[0]
	for i in 240:  # zwei Sekunden Dauerdrücken der Taste
		s.will_schlagen = i % 2 == 0
		d.tick(DT)
	pruefe(d.spieler[1].leben == 25.0, "höchstens alle 0,8 s ein Schlag (Gegner %.0f HP)" % d.spieler[1].leben)
	d = kampf("wolf", 1.5)
	s = d.spieler[0]
	s.will_schlagen = true
	s.will_feuern = true
	laufe(d, 0.4)
	pruefe(s.munition == 30, "nach dem Schlag kurz kein Schuss")
	d = kampf("wolf", 2.6)
	d.spieler[0].will_schlagen = true
	laufe(d, 0.2)
	pruefe(d.spieler[1].leben == 100.0, "Schlag reicht keine 2,6 m")
	# Rauch: nimmt die Sicht, hält keine Kugeln auf, ist nach 9 s weg
	d = kampf("wolf", 12.0)
	s = d.spieler[0]
	s.pitch = -0.5
	s.will_rauch = true
	d.tick(DT)
	s.will_rauch = false
	laufe(d, 4.0)
	pruefe(d.wolken.size() == 1 and s.rauch == 0, "Rauch hat gezündet")
	var w: Vector3 = d.wolken[0][0] + Vector3(0, 1, 0)
	var rand: float = d.karte.rauch_weit + 0.5
	pruefe(d.dicht(w - Vector3(9, 0, 0), w + Vector3(9, 0, 0)) and not d.dicht(w + Vector3(-9, 0, rand), w + Vector3(9, 0, rand)), "Rauch schluckt Sicht nur in der Wolke")
	pruefe(Karte.lade("hafen").rauch_weit == 3.5 and Karte.lade("toskana").rauch_weit == 4.5, "Rauch wächst mit der Karte, aber nicht ohne Grenze")
	laufe(d, 9.0)
	pruefe(d.wolken.is_empty(), "Rauch ist verflogen")
	# fremdes Geschoss macht hier keinen Schaden
	d = kampf("uhu", 6.0)
	d.spieler[0].fern = true
	d.fremdes_geschoss(5, Werte.BOLZEN, Vector3(-11, 1.2, -3), Vector3(0, 0, 50))
	laufe(d, 0.4)
	pruefe(d.spieler[1].leben == 100.0 and d.geschosse.size() == 1, "fremdes Geschoss schadet hier nicht")
	d.fremdes_ende(5, Geschoss.FLEISCH, Vector3.ZERO, Vector3.UP)
	pruefe(d.geschosse.is_empty(), "sein Ende meldet der Schütze")


func _haken() -> void:
	var d := kampf()
	var s := d.spieler[0]
	d.spieler[1].ort = Vector3(12, 0, 4)
	# zur Außenmauer im Westen
	s.neu(Vector3(-11, 0, 0), PI / 2)
	s.will_haken = true
	d.tick(DT)
	s.will_haken = false
	pruefe(s.haken != null and s.haken.lage == Spieler.Haken.FLIEGT and s.haken_t > 5.9, "Haken fliegt")
	var schnell := 0.0
	var hin := s.haken.ziel
	for i in 90:
		d.tick(DT)
		schnell = maxf(schnell, s.tempo.length())
	pruefe(schnell > 15.0 and Vector2(s.ort.x - hin.x, s.ort.z - hin.z).length() < 2.0 and s.haken == null, "Haken zieht mit %.1f m/s zum Ziel %s, steht bei %s" % [schnell, hin, s.ort])
	s.will_haken = true
	d.tick(DT)
	pruefe(s.haken == null, "Abklingzeit sperrt den nächsten Haken")
	s.will_haken = false
	# Lenken: rechts und links schwingen gleich weit, nie schneller als der Zug, und man kommt trotzdem an
	var bogen := []
	for seite: float in [0.0, 1.0, -1.0]:
		var e := kampf()
		var p := e.spieler[0]
		e.spieler[1].ort = Vector3(12, 0, 8)
		p.neu(Vector3(0, 0, 0), PI / 2)
		e.tick(DT)
		var hk := Spieler.Haken.new()
		hk.ort = Vector3(-8, 5, 0)
		hk.ziel = hk.ort
		p.haken = hk
		p.ort = Vector3(8, 5, 0)
		p.lauf.x = seite
		var ab := 0.0
		var spitze := 0.0
		for i in 200:
			if p.haken == null:
				break
			ab = p.ort.z if absf(p.ort.z) > absf(ab) else ab
			e.tick(DT)
			if p.haken:
				spitze = maxf(spitze, p.tempo.length())
		bogen.append(ab)
		pruefe(p.haken == null and p.ort.distance_to(hk.ziel) < 2.0 and spitze < Werte.HAKEN_ZUG + 0.1, "Lenken %+.0f: Bogen %.1f m, Spitze %.1f m/s, Ende %.1f m vom Ziel" % [seite, ab, spitze, p.ort.distance_to(hk.ziel)])
	pruefe(absf(bogen[0]) < 0.1 and bogen[1] < -2.5 and absf(bogen[1] + bogen[2]) < 0.2, "gerade ohne Lenken, sonst Bogen %s" % [bogen])
	# in den Himmel: Fehlwurf
	s.neu(Vector3(-11, 0, 0), PI / 2)
	s.pitch = 1.3
	d.tick(DT)
	s.will_haken = true
	d.tick(DT)
	s.will_haken = false
	pruefe(s.haken and s.haken.lage == Spieler.Haken.DANEBEN and s.haken_t < 0.81, "Fehlwurf kostet 0,8 s")
	# Kante: hinauf auf eine Mauer unter 1,25 m über dem Treffpunkt
	var oben := 0.0
	for i in k.fest:
		var h := k.bis[i].y
		if k.arten[i] == "luft" or h < 1.4 or h > 2.4 or k.von[i].y > 0.1 or k.bis[i].z - k.von[i].z < 1.0:
			continue
		var z := (k.von[i].z + k.bis[i].z) * 0.5
		var x := k.von[i].x - 5.0
		if k.hoechste(x, 0.01, z, 1.8) >= 0.0 or not k.frei(Vector3(x, 1.64, z), Vector3(k.von[i].x - 0.05, h - 0.3, z)):
			continue
		s.neu(Vector3(x, 0, z), -PI / 2)
		s.pitch = atan2(h - 0.3 - 1.64, 5.0)
		s.will_haken = true
		laufe(d, 0.05)
		s.will_haken = false
		laufe(d, 1.2)
		oben = s.ort.y - h
		if absf(oben) < 0.02:
			pruefe(true, "Haken zieht auf die Mauer (%.2f m)" % h)
			break
	pruefe(absf(oben) < 0.02, "steht oben auf der Kante")
	# zum Gegner
	d = kampf("wolf", 9.0)
	s = d.spieler[0]
	s.pitch = -0.05
	s.will_haken = true
	laufe(d, 0.9)
	var weit := s.ort.distance_to(d.spieler[1].ort)
	pruefe(weit < 1.8, "Haken zieht zum Gegner (%.1f m)" % weit)
	# Stufe 1: einmal pro Runde. Stufe 2: gar nicht
	s.stufen[0] = 1
	s.neu(Vector3(-11, 0, 0), PI / 2)
	s.will_haken = false
	d.tick(DT)
	s.will_haken = true
	d.tick(DT)
	pruefe(s.haken_weg, "Stufe 1: ein Haken pro Runde")
	s.stufen[0] = 2
	s.neu(Vector3(-11, 0, 0), PI / 2)
	s.will_haken = false
	d.tick(DT)
	s.will_haken = true
	d.tick(DT)
	pruefe(s.haken == null, "Stufe 2: kein Haken")


func _raten() -> void:
	for id: String in ["luchs", "wiesel", "marder"]:
		var n: Array[int] = []
		for hz: float in [30.0, 60.0, 144.0, 240.0]:
			var d := kampf(id)
			d.spieler[1].ort = Vector3(12, 0, 4)
			d.spieler[0].will_feuern = true
			laufe(d, 1.2, 1.0 / hz)
			n.append(d.spieler[0].schuesse)
		pruefe(n.max() - n.min() <= 1, "%s: gleiche Rate bei 30 bis 240 Hz %s" % [id, n])


## Ganze Duelle mit zufälligen Eingaben: Nichts darf hängen bleiben oder die Karte verlassen
func _zufallsduelle() -> void:
	var gut := true
	var waffen := {}
	var kills := 0
	for n in 6:
		seed(n)
		var d := Duell.new(k)
		d.zufall.seed = n
		d.ziel = 12
		d.beginne()
		var letzte := 0.0
		for i in 60 * 60 * 6:
			if d.phase == Duell.ENDE:
				break
			if d.phase == Duell.WAHL and d.uhr < 11.5:
				d.waehle(d.waehler, randi() % 3)
			letzte = letzte + 1.0 / 60 if d.phase == Duell.KAMPF else 0.0
			for s in d.spieler:
				var f := d.spieler[1 - s.nr]
				var z := f.ort - s.ort
				s.yaw = atan2(-z.x, -z.z) + randf_range(-0.03, 0.03)
				s.pitch = atan2(f.ort.y - s.ort.y - 0.5, maxf(1.0, z.length()))
				if i % 20 == s.nr * 7:
					s.lauf = Vector2(randf_range(-1, 1), randf_range(-0.2, 1))
					s.will_sprint = randf() < 0.5
					s.will_springen = randf() < 0.3
					s.will_ducken = randf() < 0.2
					s.will_haken = randf() < 0.3
					s.will_werfen = randf() < 0.3
					s.will_rauch = randf() < 0.1
					s.will_zielen = randf() < 0.6
				s.will_feuern = k.frei(s.auge(), f.brust()) and i % 3 > 0
				waffen[s.waffe["id"]] = true
				gut = gut and s.ort.is_finite() and absf(s.ort.x) <= k.halb_x and absf(s.ort.z) <= k.halb_z and s.ort.y >= 0.0 and s.ort.y < 14.0
			if letzte > 12.0:  # Bots ohne Wegsuche: Runde entscheiden
				d.verletze(d.spieler[i % 2], 999)
			d.tick(1.0 / 60.0)
		if d.phase != Duell.ENDE or not gut:
			print("  Duell %d: Phase %d Punkte %s gut %s Orte %s %s" % [n, d.phase, d.punkte, gut, d.spieler[0].ort, d.spieler[1].ort])
		gut = gut and d.phase == Duell.ENDE
		kills += d.punkte[0] + d.punkte[1]
	pruefe(gut and waffen.size() >= 11, "6 Zufallsduelle zu Ende gespielt, %d Kills, %d Waffen im Einsatz" % [kills, waffen.size()])
