extends SceneTree
## Flagge als Regel: erobern, abnehmen, umkämpft, Übertragung an den Gast, Plätze auf allen Karten, Bots.
## Godot --headless --path . -s tests/test_flagge.gd [-- <Karte> …]

const DT := 1.0 / 60.0
var _fehler := 0


func _init() -> void:
	var karten := OS.get_cmdline_user_args()
	if karten.is_empty():
		karten = Karte.angebot()
		_aus()
		_erobern()
		_wegnehmen()
		_sieg_und_wahl()
		_serie_ohne_kill()
		_zeiten()
		_gungame()
		_gast()
	for id in karten:
		_platz(id)
		_bots(id)
		_bots_gungame(id)
	print("OK: alle Prüfungen bestanden" if _fehler == 0 else "FEHLER: %d" % _fehler)
	quit(_fehler)


func pruefe(ok: bool, t: String) -> void:
	if not ok:
		_fehler += 1
		print("FALSCH ", t)


func _neu(f := {}, id := "rom") -> Duell:
	var d := Duell.new(Karte.lade(id))
	d.zufall.seed = 5
	d.regeln.flagge = 1
	for k: String in f:
		d.regeln.set(k, f[k])
	d.beginne()
	return d


func _bis(d: Duell, phase: int) -> void:
	for i in 3000:
		if d.phase == phase:
			return
		d.tick(DT)
	pruefe(false, "Phase %d nicht erreicht, steht in %d" % [phase, d.phase])


func _lauf(d: Duell, sekunden: float) -> void:
	for i in roundi(sekunden / DT):
		d.tick(DT)


## Stellt den Spieler an die Flagge, oder weit weg
func _hin(d: Duell, nr: int, da := true) -> void:
	d.spieler[nr].ort = d.flagge + (Vector3(1.3 if nr else -1.3, 0, 0)) if da else Vector3(-18.0 if nr == 0 else 18.0, 0, 0)
	d.spieler[nr].tempo = Vector3.ZERO


func _aus() -> void:
	pruefe(not _neu({"flagge": 0}).flagge.is_finite(), "ohne Regel keine Flagge")
	var d := _neu({}, "markt")
	pruefe(not d.flagge.is_finite(), "ruhende Karte ohne Platz: keine Flagge")
	_bis(d, Duell.KAMPF)
	_lauf(d, 20.0)
	pruefe(d.phase == Duell.KAMPF, "ohne Platz geht der Kampf normal weiter")


func _erobern() -> void:
	var d := _neu()
	_bis(d, Duell.KAMPF)
	_hin(d, 0)
	_hin(d, 1, false)
	_lauf(d, d.flagge_ab - 0.5)
	pruefe(d.flaggen_stand == 0.0 and not d.flagge_offen(), "am Anfang gesperrt")
	_lauf(d, 1.0 + d.flagge_dauer * 0.5)
	pruefe(absf(d.flaggen_stand - 0.5 - 0.5 / d.flagge_dauer) < 0.03, "nach der halben Zeit gut halb: %.2f" % d.flaggen_stand)
	var alt := d.flaggen_stand
	_hin(d, 1)
	_lauf(d, 2.0)
	pruefe(d.flaggen_wer == Duell.BEIDE and absf(d.flaggen_stand - alt) < 0.02, "umkämpft steht es still")
	_hin(d, 0, false)
	_hin(d, 1, false)
	_lauf(d, 2.0)
	pruefe(d.flaggen_stand < alt - 0.15 and d.flaggen_stand > 0.0, "verlassen geht es langsam zurück")
	_lauf(d, 6.0)
	pruefe(d.flaggen_stand == 0.0 and d.phase == Duell.KAMPF, "bis null")


func _wegnehmen() -> void:
	var d := _neu()
	_bis(d, Duell.KAMPF)
	_hin(d, 0)
	_hin(d, 1, false)
	_lauf(d, d.flagge_ab + d.flagge_dauer * 0.5)
	_hin(d, 0, false)
	_hin(d, 1)
	_lauf(d, d.flagge_dauer * 0.5 / Werte.FLAGGE_WEG + 0.3)
	pruefe(d.flaggen_stand < 0.0 and d.flaggen_stand > -0.1, "der andere holt sie doppelt so schnell zurück: %.2f" % d.flaggen_stand)
	d.spieler[1].verschollen = true
	_lauf(d, 0.5)
	pruefe(d.flaggen_wer == Duell.NIEMAND, "bei stockender Leitung erobert niemand")


func _sieg_und_wahl() -> void:
	for nr in 2:
		var d := _neu()
		_bis(d, Duell.KAMPF)
		_hin(d, nr)
		_hin(d, 1 - nr, false)
		_lauf(d, d.flagge_ab + d.flagge_dauer + 0.2)
		pruefe(d.phase == Duell.WAHL and d.durch_flagge and d.punkte[nr] == 1 and d.kills == [0, 0], "Flagge zählt als Punkt, nicht als Kill")
		pruefe(d.killer == nr and d.opfer == nr and d.waehler == 1 - nr and d.spieler[1 - nr].lebt, "tribut wie nach einem Kill")
		var platz := d.flaggen_platz
		d.waehle(1 - nr, 0)
		_bis(d, Duell.COUNTDOWN)
		pruefe(d.flaggen_platz != platz and not d.durch_flagge and d.flaggen_stand == 0.0, "neue Runde, neuer Platz")
	var k := _neu({"ziel": 1})
	_bis(k, Duell.KAMPF)
	k.verletze(k.spieler[0], 500.0)
	pruefe(k.phase == Duell.ENDE and k.sieger == 1 and k.duelle == [0, 1], "bis 1: der erste Kill entscheidet")
	var e := _neu({"ziel": 1})
	_bis(e, Duell.KAMPF)
	_hin(e, 1)
	_hin(e, 0, false)
	_lauf(e, e.flagge_ab + e.flagge_dauer + 0.2)
	pruefe(e.phase == Duell.ENDE and e.sieger == 1, "die letzte Runde gewinnt das Duell")


## Gungame: Die Flagge bringt die nächste Waffe, ohne Pause, auch wenn der andere gerade tot ist. Jede Nachricht kommt doppelt an.
func _gungame() -> void:
	var h := Duell.new(Karte.lade("rom"))
	var g := Duell.new(Karte.lade("rom"))
	g.fuehrt = false
	h.regeln.modus = Regeln.GUNGAME
	h.regeln.flagge = 1
	h.regeln.ziel = 1  # gilt im Gungame nicht
	h.spieler[1].fern = true
	g.spieler[0].fern = true
	var schicke := func(_x: Variant) -> void:
		var n := h.als_nachricht()
		pruefe(Duell.nachricht_gut(n), "Gungame: Nachricht gültig")
		for i in 2:
			g.uebernimm(bytes_to_var(var_to_bytes(n)))
	h.phase_neu.connect(schicke)
	h.abschuss.connect(schicke)
	h.wieder_da.connect(schicke)
	h.flagge_geholt.connect(schicke)
	h.flagge_neu.connect(func(stand: float, wer: int) -> void: g.uebernimm_flagge(h.runde, stand, wer))
	var gast := {"geholt": 0, "tot": 0}
	g.flagge_geholt.connect(func(_nr: int) -> void: gast["geholt"] += 1)
	g.abschuss.connect(func(_nr: int) -> void: gast["tot"] += 1)
	h.beginne()
	_bis(h, Duell.KAMPF)
	var stufe := 0
	var vorher := -1
	while h.phase == Duell.KAMPF and stufe < 20:
		stufe += 1
		var platz := h.flaggen_platz
		pruefe(g.flaggen_platz == platz and absf(g.flagge_ab - h.flagge_ab) < 0.1 and g.flagge_dauer == h.flagge_dauer, "Gungame %d: gleiche Flagge" % stufe)
		pruefe(h.flagge_ab - h.uhr > 6.0 and h.flagge_dauer < 14.0, "Gungame: erst nach einer Weile frei")
		var tot := stufe == 3
		if stufe > 1 and stufe != 4 and h.karte.flaggen.size() == 3:  # stufe 4: Da war der andere tot
			var schief := func(i: int) -> float: return absf(h.spieler[0].ort.distance_to(h.karte.flaggen[i]) - h.spieler[1].ort.distance_to(h.karte.flaggen[i]))
			var andere: int = 3 - vorher - platz
			pruefe(schief.call(platz) <= schief.call(andere) + 1.0, "Gungame %d: nicht der gerechtere Platz" % stufe)
		vorher = platz
		for i in 60 * 40:
			for d: Duell in [h, g]:
				_hin(d, 1)
				if d.spieler[0].lebt:
					_hin(d, 0, false)
			if tot and h.flaggen_stand < -0.95:  # der andere ist gerade tot, wenn sie erobert wird
				tot = false
				for d: Duell in [h, g]:
					d.verletze(d.spieler[0], 500.0)
			h.tick(DT)
			g.tick(DT)
			if h.flaggen_platz != platz or h.phase != Duell.KAMPF:
				break
		for i in 3:
			h.tick(DT)
			g.tick(DT)
		pruefe(h.punkte == [0, stufe + int(stufe >= 3)] and g.punkte == h.punkte, "Gungame %d: Stufen %s und %s" % [stufe, h.punkte, g.punkte])
		if h.phase == Duell.KAMPF:
			pruefe(h.flaggen_platz != platz and g.spieler[1].waffe == h.spieler[1].waffe and h.spieler[1].waffe["id"] == h.leiter_waffe(1), "Gungame %d: neuer Platz und nächste Waffe" % stufe)
	pruefe(h.phase == Duell.ENDE and g.phase == Duell.ENDE and h.sieger == 1 and g.sieger == 1 and g.durch_flagge, "Gungame: die Flagge kann auch die letzte Stufe bringen")
	pruefe(gast["geholt"] == 12 and gast["tot"] == 2, "Gungame: jede Flagge einmal gemeldet, %s" % gast)


## Lahme Beine, weite Wege und ein einziger Punkt brauchen mehr Zeit. Der Gast muss auf dieselben Werte kommen.
func _zeiten() -> void:
	for id: String in Karte.angebot():
		for modus in 4:
			for ziel in [1, 7]:
				var d := _neu({"modus": modus, "ziel": ziel}, id)
				var g := Duell.new(Karte.lade(id))
				g.fuehrt = false
				d.waehle_waffe(0, 0)
				d.waehle_waffe(1, Werte.WAFFEN.keys().find("igel"))
				for st: int in [0, 3, 5]:
					if modus < 2:
						d.spieler[1].stufen[Werte.TEMPO] = st
						d.aufstellen()
					g.uebernimm(d.als_nachricht())
					pruefe(g.flagge_ab == d.flagge_ab and g.flagge_dauer == d.flagge_dauer, "%s: Zeiten beim Gast gleich" % id)
					pruefe(d.flagge_ab >= 7.0 and d.flagge_ab <= 22.0 and d.flagge_dauer >= 7.0 and d.flagge_dauer <= 18.0, "%s: Zeiten %d und %d" % [id, d.flagge_ab, d.flagge_dauer])
					pruefe(d.flagge_ab + d.flagge_dauer < d.karte.ortung, "%s: entschieden, bevor beide geortet werden" % id)
	for k: String in Karte.angebot():
		var karte := Karte.lade(k)
		for i in karte.flaggen.size():
			for s: Array in karte.starts[0] + karte.starts[1]:
				pruefe(karte.flaggen_wege[i].x >= Vector2(s[0] - karte.flaggen[i].x, s[1] - karte.flaggen[i].z).length() - 1.0, "%s %d: Weg kürzer als die Luftlinie" % [k, i + 1])


## Ein Gast darf den Stand der Serie nicht verlieren, wenn noch niemand einen Kill hat.
func _serie_ohne_kill() -> void:
	var h := _neu({"takt": 3, "serie": 3})
	var g := Duell.new(Karte.lade("rom"))
	g.fuehrt = false
	h.phase_neu.connect(func(_p: int) -> void: g.uebernimm(bytes_to_var(var_to_bytes(h.als_nachricht()))))
	_bis(h, Duell.KAMPF)
	g.spieler[1].schuesse = 7
	_hin(h, 0)
	_hin(h, 1, false)
	_lauf(h, h.flagge_ab + h.flagge_dauer + 0.2)
	_bis(h, Duell.COUNTDOWN)
	pruefe(g.spieler[1].schuesse == 7 and g.punkte == [1, 0], "die Werte des Gastes bleiben")


func _gast() -> void:
	var h := Duell.new(Karte.lade("rom"))
	var g := Duell.new(Karte.lade("rom"))
	g.fuehrt = false
	h.regeln.flagge = 1
	h.phase_neu.connect(func(_p: int) -> void:
		var n := h.als_nachricht()
		pruefe(Duell.nachricht_gut(n), "Nachricht gültig")
		g.uebernimm(bytes_to_var(var_to_bytes(n))))
	h.flagge_neu.connect(func(stand: float, wer: int) -> void: g.uebernimm_flagge(h.runde, stand, wer))
	h.beginne()
	_bis(h, Duell.KAMPF)
	pruefe(g.flagge == h.flagge and g.karte.fest == h.karte.fest, "beide sehen dieselbe Flagge")
	_hin(h, 1)
	_hin(h, 0, false)
	var weit := 0.0
	for i in roundi((h.flagge_ab + h.flagge_dauer * 0.93) / DT):
		h.tick(DT)
		g.tick(DT)
		weit = maxf(weit, absf(h.flaggen_stand - g.flaggen_stand))
	pruefe(weit < 0.02 and h.flaggen_stand < -0.8, "der Gast rechnet mit, Abstand %.3f" % weit)
	g.uebernimm_flagge(h.runde - 1, 1.0, 0)
	pruefe(g.flaggen_stand < 0.0, "Meldung aus alter Runde ändert nichts")
	for i in 90:
		g.tick(DT)
	pruefe(g.phase == Duell.KAMPF, "der Gast entscheidet nichts selbst")
	h.tick(1.0)
	_lauf(h, 1.5)
	pruefe(g.punkte == [0, 1] and g.durch_flagge, "Sieg kommt beim Gast an")
	for falsch: Array in [["flagge", 10], ["flagge", -2], ["durch", 2], ["durch", 0.5]]:
		var n := h.als_nachricht()
		n[falsch[0]] = falsch[1]
		pruefe(not Duell.nachricht_gut(n), "Unsinn abgelehnt: %s" % [falsch])


## Auf jeder Karte: Platz zum Stehen, freie Wege von allen Starts, nichts versperrt. Die Wege der Bots sind gröber als die
## der Menschen (sie springen nirgends hinauf), ihre Länge steht darum nur in der Ausgabe.
func _platz(id: String) -> void:
	var k := Karte.lade(id)
	pruefe(not k.flaggen.is_empty(), "%s: keine Plätze" % id)
	var d := Duell.new(k)
	d.regeln.flagge = 1
	var w := Wegenetz.von(k)
	for i in k.flaggen.size():
		var f := k.flaggen[i]
		d.flaggen_platz = i
		var g := k.flaggen_groesse[i]
		k.stelle_flagge(Vector3.INF)
		pruefe(absf(k.hoechste(f.x, f.y - 0.05, f.z, 0.1, 0.05) - f.y) < 0.02 or f.y == 0.0, "%s %d: schwebt" % [id, i + 1])
		pruefe(k.hoechste(f.x, f.y + 0.02, f.z, 0.6 * g, Werte.FLAGGE_STEIN[0] * g) < 0.0, "%s %d: Steinhaufen steckt in etwas" % [id, i + 1])
		pruefe(g > 0.5, "%s %d: zu wenig Platz nach oben, Größe %.2f" % [id, i + 1, g])
		for s: float in [-0.75, 0.75]:
			pruefe(k.frei(f + Vector3(0, 2.6 * g, 0), f + Vector3(0, 2.6 * g, s * g)), "%s %d: Tuch steckt in etwas" % [id, i + 1])
		k.stelle_flagge(f, g)
		w.sperre(f)
		var stehen := 0
		var verdeckt := 0
		var kreis := Vector3.INF
		for p in w.punkte:
			if Vector2(p.x - f.x, p.z - f.z).length() > Werte.FLAGGE_WEIT or absf(p.y - f.y) > 0.5 or k.hoechste(p.x, p.y + 0.02, p.z, Werte.HOEHE) >= 0.0:
				continue
			d.spieler[0].ort = p
			d.spieler[0].lebt = true
			if d.bei_flagge(d.spieler[0]):
				stehen += 1
				if p.distance_to(f) < kreis.distance_to(f):
					kreis = p
			else:
				verdeckt += 1
		pruefe(stehen >= 18, "%s %d: nur %d Stellen im Kreis" % [id, i + 1, stehen])
		var lang := [0.0, 0.0]
		for seite in 2:
			for s: Array in k.starts[seite]:
				var weg := w.weg(Vector3(s[0], s[2] if s.size() > 2 else 0.0, s[1]), kreis)
				pruefe(not weg.is_empty(), "%s %d: kein Weg von %s" % [id, i + 1, s])
				for j in weg.size() - 1:
					lang[seite] += weg[j].distance_to(weg[j + 1]) / 3.0
		for a: Array in k.starts[0]:
			for b: Array in k.starts[1]:
				pruefe(w.verbunden(Vector3(a[0], a[2] if a.size() > 2 else 0.0, a[1]), Vector3(b[0], b[2] if b.size() > 2 else 0.0, b[1])), "%s %d: versperrt den Weg" % [id, i + 1])
		print("%-11s Platz %d: %d Stellen, %d hinter Wänden, Größe %.2f, Wege %.1f und %.1f m" % [id, i + 1, stehen, verdeckt, g, lang[0], lang[1]])
	w.sperre(Vector3.INF)
	k.stelle_flagge(Vector3.INF)


func _bots(id: String) -> void:
	var k := Karte.lade(id)
	var runden := 0
	var flaggen := 0
	var beide := 0
	var hin := 0  # Runden, in denen jemand angefangen hat
	var laengste := 0.0
	var zeit := 0.0
	var fest := 0.0
	for lauf in int(OS.get_environment("LAEUFE")) if OS.has_environment("LAEUFE") else 2:
		var d := Duell.new(k)
		d.zufall.seed = lauf
		d.regeln.flagge = int(OS.get_environment("FLAGGE")) if OS.has_environment("FLAGGE") else 1
		d.ziel = 8
		d.beginne()
		var bots := [Bot.new(d, 0, "schwer"), Bot.new(d, 1, "mittel" if lauf % 2 else "schwer")]
		bots[0].saat(lauf)
		bots[1].saat(lauf + 50)
		var t := 0.0
		var um := false
		var an := false
		while d.phase != Duell.ENDE and t < 500.0:
			t += DT
			for b: Bot in bots:
				b.denke(DT)
				b.entscheide(DT)
			var war := d.phase
			var uhr := d.uhr
			d.tick(DT)
			if war == Duell.KAMPF:
				um = um or d.flaggen_wer == Duell.BEIDE
				an = an or d.flaggen_stand != 0.0
				if d.phase != Duell.KAMPF:
					runden += 1
					flaggen += int(d.durch_flagge)
					beide += int(um)
					hin += int(an)
					um = false
					an = false
					zeit += uhr
					laengste = maxf(laengste, uhr)
		pruefe(d.phase == Duell.ENDE, "%s: Duell %d nicht fertig, %s" % [id, lauf, d.punkte])
	pruefe(laengste < 75.0, "%s: längste Runde %.0f s" % [id, laengste])
	print("%-11s Bots: %d Runden, %.1f s im Schnitt, längste %.0f s, erobern begonnen %d, umkämpft %d, durch Flagge gewonnen %d" % [id, runden, zeit / maxi(1, runden), laengste, hin, beide, flaggen])


func _bots_gungame(id: String) -> void:
	var d := Duell.new(Karte.lade(id))
	d.zufall.seed = 3
	d.regeln.flagge = 1
	d.regeln.modus = Regeln.GUNGAME
	var flaggen := [0]
	d.flagge_geholt.connect(func(_nr: int) -> void: flaggen[0] += 1)
	d.beginne()
	var bots := [Bot.new(d, 0, "schwer"), Bot.new(d, 1, "mittel")]
	var t := 0.0
	var steckt := 0.0
	for b: Bot in bots:
		b.saat(b.ich.nr)
	while d.phase != Duell.ENDE and t < 900.0:
		t += DT
		for b: Bot in bots:
			b.denke(DT)
		d.tick(DT)
		for s in d.spieler:
			if s.lebt and d.phase == Duell.KAMPF and d.karte.hoechste(s.ort.x, s.ort.y + 0.02, s.ort.z, s.hoehe() - 0.02) >= 0.0:
				steckt += DT
	pruefe(d.phase == Duell.ENDE, "%s: Gungame nicht fertig, %s" % [id, d.punkte])
	pruefe(steckt < 0.5, "%s: Gungame, steckt %.1f s in einem Kasten" % [id, steckt])
	print("%-11s Gungame: %.0f s, %s, Flaggen erobert %d" % [id, t, d.punkte, flaggen[0]])
