extends SceneTree
## Kolosseum: Der raue Boden ist nur Bild. Gelaufen wird auf einer ganz flachen Ebene, unten und oben auf dem Podium.
## Rechnet mit der echten Bewegung des Spiels. Godot --headless --path . -s tests/test_kolosseum.gd

var _fehler := 0


func _init() -> void:
	var k := Karte.lade("kolosseum")
	# Quer über Platten, Fugen, Spuren und Bodenklappen, dann oben um den Koloss: [Start, Ziel, Höhe]
	for w: Array in [
			[Vector2(-27, 0), Vector2(-17.5, 6.5), 0.0], [Vector2(-22, -12), Vector2(-22, 12), 0.0], [Vector2(-27, 5), Vector2(-8, 10), 0.0],
			[Vector2(-17, 10.5), Vector2(17, 10.5), 0.0], [Vector2(-17, -10.5), Vector2(17, -10.5), 0.0], [Vector2(-7.6, -8), Vector2(-7.6, 8), 0.0],
			[Vector2(7.6, -8), Vector2(7.6, 8), 0.0], [Vector2(22, 12), Vector2(22, -12), 0.0], [Vector2(27, -5), Vector2(8, -10), 0.0], [Vector2(-4, 8.6), Vector2(4, 8.6), 0.0],
			[Vector2(-11, 0), Vector2(-4, 0), 2.7], [Vector2(-5, 4), Vector2(5, 4), 2.7], [Vector2(5, -4), Vector2(-5, -4), 2.7], [Vector2(4, 0), Vector2(11, 0), 2.7]]:
		_lauf(k, w[0], w[1], w[2])
	# Das Bild bleibt nah an der Ebene, sonst stünden Füße in der Luft oder im Boden
	var bild := Kartenbild.fuer(k)
	var tief := 0.0
	var hoch := 0.0
	for m in bild.get_children():
		if m is MeshInstance3D and str(m.name).begins_with("boden"):
			for p: Vector3 in m.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
				tief = minf(tief, p.y)
				hoch = maxf(hoch, p.y)
	bild.free()
	_pruefe(tief > -0.07 and hoch < 0.04, "Sand liegt zwischen %.3f und %.3f m" % [tief, hoch])
	# Was man sieht, hält Kugeln auf: Mauer bis 6 m, Sockel und Figur
	for y: float in [1.0, 3.6, 5.8]:
		_pruefe(_trifft(k, Vector3(-20, y, 9), Vector3(-1, 0, 0), 12.0), "Mauer hält in %.1f m Höhe nicht" % y)
	_pruefe(not _trifft(k, Vector3(-20, 6.3, 9), Vector3(-1, 0, 0), 12.0), "Über der Mauer hält etwas Unsichtbares Kugeln auf")
	for y: float in [3.5, 5.0, 6.5, 9.0, 11.0]:
		_pruefe(_trifft(k, Vector3(-8, y, 0.45), Vector3(1, 0, 0), 12.0), "Koloss hält in %.1f m Höhe nicht" % y)
	print("OK: alle Prüfungen bestanden (Sand %.1f bis %.1f cm)" % [tief * 100.0, hoch * 100.0] if _fehler == 0 else "FEHLER: %d" % _fehler)
	quit(mini(_fehler, 100))


func _trifft(k: Karte, o: Vector3, d: Vector3, weit: float) -> bool:
	return k.strahl(o, d, weit)["i"] >= 0


func _lauf(k: Karte, von: Vector2, bis: Vector2, y: float) -> void:
	var d := Duell.new(k)
	d.beginne()
	d._setze(Duell.KAMPF, 0.0)
	var s := d.spieler[0]
	d.spieler[1].ort = Vector3(27, 0, 0) if von.x < 20.0 else Vector3(-27, 0, 0)
	s.ort = Vector3(von.x, y, von.y)
	s.tempo = Vector3.ZERO
	var weg := (bis - von).normalized()
	s.yaw = atan2(-weg.x, -weg.y)
	var schief := 0.0
	var lang := 0.0
	for i in 900:
		lang = (Vector2(s.ort.x, s.ort.z) - von).dot(weg)
		if lang > von.distance_to(bis):
			break
		s.lauf = Vector2(0, 1)
		d.tick(1.0 / 60.0)
		schief = maxf(schief, maxf(absf(s.ort.y - y), absf(s.hub)))
	_pruefe(schief < 0.0001, "%s nach %s: Boden nicht flach, %.4f m Unterschied" % [von, bis, schief])
	_pruefe(lang > von.distance_to(bis) - 0.05, "%s nach %s: bleibt nach %.1f m hängen" % [von, bis, lang])


func _pruefe(ok: bool, t: String) -> void:
	if not ok:
		_fehler += 1
		print("FALSCH ", t)
