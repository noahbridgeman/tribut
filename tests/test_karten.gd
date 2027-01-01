extends SceneTree
## Prüft die Kartendaten: keine störenden Kleinteile, schräge Wände für Spieler und Kugeln, Anzahl der Karten.
## Godot --headless --path . -s tests/test_karten.gd

var _fehler := 0


func _init() -> void:
	pruefe(Karte.alle().size() == 18 and not "tempel" in Karte.alle() and not "siegerplatz" in Karte.alle(), "18 spielbare Karten: %s" % [Karte.alle()])
	pruefe(Karte.angebot() == ["rom", "wald", "zelle", "hafen", "toskana", "kolosseum", "weingut", "segelschiff", "steinbruch", "werft", "pantheon", "neapolis", "thermen"], "13 Karten im Angebot: %s" % [Karte.angebot()])
	for id: String in Karte.alle():
		_kleinteile(Karte.lade(id))
	_schraeg()
	_kerker()
	print("OK: alle Prüfungen bestanden" if _fehler == 0 else "FEHLER: %d" % _fehler)
	quit(_fehler)


func pruefe(ok: bool, t: String) -> void:
	if not ok:
		_fehler += 1
		print("FALSCH ", t)


## Was niedrig und schmal allein herumsteht, gibt keine Deckung und stört nur beim Laufen.
func _kleinteile(k: Karte) -> void:
	for i in k.fest:
		var g := k.kern_bis[i] - k.kern_von[i]
		if k.id == "hafen" and k.arten[i] in ["fass1", "rad"]:  # Noah will sie dort wie in der Vorlage
			continue
		if k.arten[i] == "luft" or k.von[i].y > 2.2 or maxf(g.x, g.z) >= 0.9 or g.y >= 1.2 or k.bis[i].y <= Werte.STUFE:  # über Niedriges läuft man einfach hinweg
			continue
		var frei := true  # gehört es zu etwas Größerem, etwa einer Treppe oder Kiste, stört es nicht
		for e in k.fest:
			if e != i and k.arten[e] != "luft" and k.von[e].x < k.bis[i].x + 0.15 and k.bis[e].x > k.von[i].x - 0.15 and k.von[e].z < k.bis[i].z + 0.15 and k.bis[e].z > k.von[i].z - 0.15 \
					and k.bis[e].y > k.von[i].y + 0.05 and k.von[e].y < k.bis[i].y + 0.05:
				frei = false
				break
		pruefe(not frei, "%s: Kleinteil %s bei %s, Größe %s" % [k.id, k.arten[i], k.von[i], g])


func _schraeg() -> void:
	var k := Karte.new()
	k.halb_x = 20.0
	k.halb_z = 20.0
	k._dazu("wand", Vector3(-3, 0, -0.2), Vector3(3, 3, 0.2), PI / 4)
	k.fest = 1
	# Bei 45 Grad läuft die Wand durch x = -z. Neben ihr, aber im umschließenden Kasten, ist frei.
	pruefe(k.hoechste(1.5, 0.0, 1.5, 1.8) < 0.0, "neben der schrägen Wand ist Platz")
	pruefe(k.hoechste(1.5, 0.0, -1.5, 1.8) == 3.0, "die schräge Wand hält auf")
	var t := k.strahl(Vector3(5, 1, 5), Vector3(-1, 0, -1).normalized(), 30.0)
	pruefe(t["i"] == 0 and absf(t["t"] - (sqrt(50.0) - 0.2)) < 0.01 and (t["n"] as Vector3).distance_to(Vector3(1, 0, 1).normalized()) < 0.01, "Kugel trifft die schräge Wand: %s" % t)
	pruefe(k.strahl(Vector3(5, 1, 1), Vector3(0, 0, 1), 10.0)["i"] == -2, "Kugel fliegt an der Wand vorbei")
	# Schräg dagegen laufen: entlanggleiten statt hängen bleiben
	var d := Duell.new(k_mit_starts(k))
	d.beginne()
	d._setze(Duell.KAMPF, 0.0)
	var s := d.spieler[0]
	s.ort = Vector3(-1.5, 0, 2.6)
	s.yaw = 0.0
	s.lauf = Vector2(0, 1)
	for i in 60:
		d.tick(1.0 / 60.0)
	pruefe(Vector2(s.ort.x + 1.5, s.ort.z - 2.6).length() > 2.0, "gleitet an der schrägen Wand entlang: %s" % s.ort)


## Zwischenwände verdecken Stehende ganz, wer springt, schaut darüber. Das Dach ist zu, und es ist überall hell genug.
func _kerker() -> void:
	var k := Karte.lade("zelle")
	var d := Duell.new(k)
	d.beginne()
	d._setze(Duell.KAMPF, 0.0)
	var s := d.spieler[0]
	var steht := s.auge().y
	var kopf := s.ort.y + s.hoehe()
	var hoch := steht
	s.will_springen = true
	for i in 90:
		d.tick(1.0 / 60.0)
		s.will_springen = false
		hoch = maxf(hoch, s.auge().y)
	var zahl := 0
	for i in k.fest:
		if k.arten[i] == "dusche":
			zahl += 1
			pruefe(k.bis[i].y > kopf + 0.15 and k.bis[i].y > steht and k.bis[i].y < hoch - 0.35, "Kerker: Wand %.2f, Kopf %.2f, Auge im Sprung %.2f" % [k.bis[i].y, kopf, hoch])
	pruefe(zahl == 12, "Kerker: 12 Zwischenwände, nicht %d" % zahl)
	var netz := Wegenetz.von(k)
	for p in netz.punkte:
		pruefe(k.strahl(Vector3(p.x, 5.5, p.z), Vector3.UP, 20.0)["i"] >= 0, "Kerker: Loch im Dach über %s" % p)
	# Licht der Lampen in Brusthöhe, auf eine Fläche, die zur jeweiligen Lampe schaut
	var bild := Kartenbild.fuer(k)
	var min_ := INF
	var ort := Vector3.ZERO
	var summe := 0.0
	for p in netz.punkte:
		var e := 0.0
		for l in bild._lampen:
			var w := l.position.distance_to(p + Vector3(0, 1.2, 0))
			if w < l.omni_range:
				e += l.light_energy * pow(1.0 - pow(w / l.omni_range, 4.0), 2.0) * pow(maxf(w, 0.3), -l.omni_attenuation)
		summe += e
		if e < min_:
			min_ = e
			ort = p
	print("Kerker: %d Lampen, dunkelste Stelle %.2f bei %s, im Mittel %.2f, Auge im Sprung %.2f" % [bild._lampen.size(), min_, ort, summe / netz.punkte.size(), hoch])
	pruefe(min_ > 0.35, "Kerker: zu dunkel bei %s: %.2f" % [ort, min_])
	_dicht(bild, netz)
	pruefe(bild._lampen.all(func(l: OmniLight3D) -> bool: return not l.shadow_enabled), "Kerker: Lampen werfen keine Schatten")
	bild.free()


## Nirgends darf man zwischen den Steinen hinaus ins Leere sehen: Jeder Blick endet auf der Vorderseite einer Fläche.
func _dicht(bild: Kartenbild, netz: Wegenetz) -> void:
	var formen: Array[TriangleMesh] = []
	for m in bild.get_children():
		if m is MeshInstance3D and m.mesh is ArrayMesh and str(m.name).begins_with("matt"):
			formen.append(m.mesh.generate_triangle_mesh())
	var w := RandomNumberGenerator.new()
	w.seed = 7
	var loch := 0
	for i in 12000:
		var p: Vector3 = netz.punkte[w.randi() % netz.punkte.size()] + Vector3(0, w.randf_range(0.8, 2.6), 0)
		var d := Vector3(w.randfn(), w.randfn(), w.randfn()).normalized()
		if formen.all(func(f: TriangleMesh) -> bool: return f.intersect_ray(p, d).is_empty()):
			loch += 1
			if loch < 6:
				print("Kerker: Blick ins Leere von %s nach %s" % [p, d])
	pruefe(loch == 0, "Kerker: %d von 12000 Blicken gehen ins Leere" % loch)


func k_mit_starts(k: Karte) -> Karte:
	k.starts = [[[-15, -15], [-15, -14], [-15, -13]], [[15, 15], [15, 14], [15, 13]]]
	return k
