extends SceneTree
## Bots kämpfen ohne Bild auf jeder Karte gegeneinander, in jeder Stärke. Prüft auch die Karten selbst.
## Godot --headless --path . -s tests/test_bots.gd [-- <Karte> …]

const DT := 1.0 / 60.0
var _fehler := 0


func _init() -> void:
	var karten := OS.get_cmdline_user_args()
	if karten.is_empty():
		karten = JSON.parse_string(FileAccess.get_file_as_string(Karte.DATEI))["karten"].keys()
	for id in karten:
		_karte(id)
	for paar: Array in [["leicht", "mittel"], ["mittel", "schwer"], ["leicht", "schwer"]]:
		_staerken(paar[0], paar[1])
	print("OK: alle Prüfungen bestanden" if _fehler == 0 else "FEHLER: %d" % _fehler)
	quit(_fehler)


func pruefe(ok: bool, t: String) -> void:
	if not ok:
		_fehler += 1
		print("FALSCH ", t)


func _karte(id: String) -> void:
	var k := Karte.lade(id)
	var t0 := Time.get_ticks_msec()
	var n := Wegenetz.von(k)
	var bau := Time.get_ticks_msec() - t0
	for a: Array in k.starts[0]:
		for b: Array in k.starts[1]:
			var p := Vector3(a[0], a[2] if a.size() > 2 else 0.0, a[1])
			var q := Vector3(b[0], b[2] if b.size() > 2 else 0.0, b[1])
			pruefe(n.verbunden(p, q), "%s: kein Weg von %s nach %s" % [id, a, b])
			pruefe(not k.frei(p + Vector3(0, 1.64, 0), q + Vector3(0, 1.5, 0)), "%s: freie Sicht zwischen den Startplätzen %s und %s" % [id, a, b])
	# Vier Duelle mit allen Stufen
	var kills := 0
	var zeit := 0.0
	var tote := 0
	var hinaus := 0
	var fest := 0.0
	var laengste := 0.0
	var schleppt := 0
	for lauf in 4:
		var d := Duell.new(k)
		d.zufall.seed = lauf
		d.ziel = 6
		d.beginne()
		var bots := [Bot.new(d, 0, "schwer"), Bot.new(d, 1, "mittel")]
		bots[0].saat(lauf)
		bots[1].saat(lauf + 50)
		var ort := [Vector3.ZERO, Vector3.ZERO]
		var steht := [0.0, 0.0]
		var t := 0.0
		var in_runde := 0.0
		while d.phase != Duell.ENDE and t < 420.0:
			t += DT
			if d.phase == Duell.WAHL:
				d.waehle(d.waehler, bots[d.waehler].waehle_reihe(d.spieler[d.opfer]))
			for b: Bot in bots:
				b.denke(DT)
			d.tick(DT)
			if d.phase == Duell.KAMPF:
				in_runde += DT
				for s in d.spieler:
					if absf(s.ort.x) > k.halb_x + 0.01 or absf(s.ort.z) > k.halb_z + 0.01 or s.ort.y < -0.01 or s.ort.y > 14.0 or not s.ort.is_finite():
						hinaus += 1
					if s.ort.distance_to(ort[s.nr]) > 0.6:
						ort[s.nr] = s.ort
						steht[s.nr] = 0.0
					steht[s.nr] += DT
					fest = maxf(fest, steht[s.nr])
					tote += int(s.ertrunken and not s.lebt)
			else:
				if in_runde > 90.0:
					schleppt += 1
				laengste = maxf(laengste, in_runde)
				in_runde = 0.0
				steht = [0.0, 0.0]
		kills += d.punkte[0] + d.punkte[1]
		zeit += t
		pruefe(d.phase == Duell.ENDE, "%s: Duell %d nicht fertig nach %.0f s, %s" % [id, lauf, t, d.punkte])
	pruefe(hinaus == 0, "%s: %d Bilder außerhalb der Karte" % [id, hinaus])
	pruefe(fest < 25.0, "%s: Bot stand %.1f s still" % [id, fest])
	print("%-10s Netz %d Punkte in %d ms, %d Kills, %.1f s je Runde, längste %.0f s, längster Stillstand %.1f s, ertrunken %d" % [id, n.punkte.size(), bau, kills, zeit / maxi(1, kills), laengste, fest, tote])


func _staerken(a: String, b: String) -> void:
	var k := Karte.lade("rom")
	var sieg := [0, 0]
	for lauf in 40:
		var d := Duell.new(k)
		d.zufall.seed = lauf * 7
		d.ziel = 1
		d.beginne()
		var bots := [Bot.new(d, 0, a), Bot.new(d, 1, b)]
		bots[0].saat(lauf)
		bots[1].saat(lauf + 90)
		var t := 0.0
		while d.phase != Duell.ENDE and t < 200.0:
			t += DT
			for q: Bot in bots:
				q.denke(DT)
			d.tick(DT)
		if d.sieger >= 0:
			sieg[d.sieger] += 1
	print("%s gegen %s: %d zu %d" % [a, b, sieg[0], sieg[1]])
	pruefe(sieg[1] > sieg[0], "%s sollte %s schlagen" % [b, a])
