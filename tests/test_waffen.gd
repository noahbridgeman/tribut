extends SceneTree
## Waffen in der Hand: Abzugsbügel steckt im Gehäuse, die Faust sitzt am Griff, das Raketenrohr geht beim Laden aus dem Bild.
## Godot --headless --audio-driver Dummy --path . -s tests/test_waffen.gd

var fehler := 0


func pruefe(ok: bool, was: String) -> void:
	if not ok:
		fehler += 1
		print("FEHLER: ", was)


func _init() -> void:
	_los.call_deferred()


## Höchster Punkt des Bildes, den die Waffe samt Armen erreicht: 1 = oberer Rand, -1 = unterer Rand
func _hoch(knoten: Node3D, lage: Transform3D) -> float:
	var h := -INF
	if not knoten.visible:
		return h
	if knoten is MeshInstance3D and knoten.mesh:
		for i in (knoten.mesh as Mesh).get_surface_count():
			for v: Vector3 in knoten.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]:
				var p := lage * v
				if p.z < -0.02:
					h = maxf(h, p.y / -p.z / tan(deg_to_rad(29.0)))
	for k in knoten.get_children():
		if k is Node3D:
			h = maxf(h, _hoch(k, lage * k.transform))
	return h


## Größter Ausschlag der Visierung um die Bildmitte in Grad, beim Laufen und Umsehen
func _ausschlag(sicht: Sicht, s: Spieler, tempo: float, dreh: float) -> float:
	s.tempo = Vector3(tempo, 0, 0)
	s.boden = true
	var weit := 0.0
	for n in 480:
		sicht.zeige(s, 1.0 / 120.0, Vector2(dreh * sin(n / 120.0 * TAU) / 120.0, 0.0))
		if n >= 240:
			var auge: Vector3 = sicht.modell.transform * Vector3(0, sicht.modell.visier, 0)
			weit = maxf(weit, rad_to_deg(Vector2(auge.x, auge.y).length() / -auge.z))
	s.tempo = Vector3.ZERO
	return weit


func _los() -> void:
	# Abzugsbügel: seine Pfosten müssen oben in ein anderes Teil hineinragen
	for id: String in Werte.WAFFEN:
		if Werte.waffe(id)["nahkampf"] or id == "uhu":
			continue
		var w := WaffeModell.new(id, false)
		var schwarz: Material = WaffeModell.stoffe(false)["schwarz"]
		var oben := -INF
		var unten := INF
		for m: MeshInstance3D in w.find_children("", "MeshInstance3D", true, false):
			for v: Vector3 in m.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
				var f := -v.z
				if m.material_override == schwarz and absf(absf(v.x) - 0.00425) < 0.0002 and v.y < 0.04 and f > -0.012 and f < 0.07:
					oben = maxf(oben, v.y)
		for m: MeshInstance3D in w.find_children("", "MeshInstance3D", true, false):
			var d: PackedVector3Array = m.mesh.get_faces()
			for i in range(0, d.size(), 3):  # Unterseite des Gehäuses über dem Abzug
				if minf(d[i].x, minf(d[i + 1].x, d[i + 2].x)) < -0.006 or maxf(d[i].x, maxf(d[i + 1].x, d[i + 2].x)) > 0.006:
					var t: Variant = Geometry3D.segment_intersects_triangle(Vector3(0.0005, -0.005, -0.015), Vector3(0.0005, 0.06, -0.015), d[i], d[i + 1], d[i + 2])
					if t != null:
						unten = minf(unten, (t as Vector3).y)
		pruefe(oben > unten, "%s: Abzugsbügel schwebt (Bügel bis %.4f, Gehäuse ab %.4f)" % [id, oben, unten])
		w.free()

	var sicht := Sicht.new()
	root.add_child(sicht)
	var s := Spieler.new(0)
	s.neu(Vector3.ZERO, 0.0)
	for id: String in Werte.WAFFEN:
		s.ruesten(id)
		for n in 40:
			sicht.zeige(s, 0.03, Vector2.ZERO)
		var haltung: String = Haende.GRIFF[id][0]
		pruefe(haltung.begins_with("pistole") == sicht.modell.daten.has("faust"), id + ": Pistolengriff nur an Waffen mit Pistolengriff")
		pruefe(sicht.arme._hand[true].visible == (haltung != "") and sicht.arme._hand[false].visible == (Haende.GRIFF[id][1] != ""), id + ": Hände fehlen oder sind zu viel")
	# Angelegt bleibt die Waffe ruhig, steht aber nicht starr
	s.ruesten("wolf")
	s.will_zielen = true
	s.anlegen = 1.0
	var laufen := _ausschlag(sicht, s, 6.0, 0.0)
	var umsehen := _ausschlag(sicht, s, 0.0, 2.0)
	print("Angelegt: Laufen %.3f Grad, Umsehen %.3f Grad" % [laufen, umsehen])
	pruefe(laufen > 0.05 and laufen < 0.17, "Waffe schwankt angelegt beim Laufen falsch (%.3f Grad)" % laufen)
	pruefe(umsehen > 0.2 and umsehen < 0.8, "Waffe zieht angelegt beim Umsehen falsch nach (%.3f Grad)" % umsehen)
	s.will_zielen = false
	s.anlegen = 0.0
	print("Hüfte: Laufen und Umsehen %.3f Grad" % _ausschlag(sicht, s, 6.0, 2.0))
	s.ruesten("keiler")
	s.laden_dauer = 2.3
	for rp: float in [0.0, 0.25, 0.4, 0.49, 0.51, 0.6, 0.75, 0.999]:
		s.munition = 0
		s.laden = s.laden_dauer * (1.0 - rp)
		for n in 40:
			sicht.zeige(s, 0.03, Vector2.ZERO)
		var h := maxf(_hoch(sicht.modell, sicht.modell.transform), _hoch(sicht.arme, Transform3D.IDENTITY))
		if rp > 0.2 and rp < 0.8:
			pruefe(h < -1.0, "Raketenrohr bei %.2f noch im Bild (%.2f)" % [rp, h])
		else:
			pruefe(h > -0.6, "Raketenrohr bei %.2f nicht im Bild (%.2f)" % [rp, h])
	print("OK" if fehler == 0 else "%d Fehler" % fehler)
	quit(1 if fehler else 0)
