extends SceneTree
## Segelschiff: Alle Wege der Vorlage sind begehbar, Treppen und Planken ohne Hängenbleiben, niemand kommt über Bord.
## Was man sieht, hält Kugeln auf. Godot --headless --path . -s tests/test_segelschiff.gd

const NAH := 0.5
const BREIT := 0.18  # runde Fässer stehen in eckigen Kästen, so schmale Streifen zählen nicht

var _fehler := 0
var _formen: Array[TriangleMesh] = []
var _k: Karte


func _init() -> void:
	_k = Karte.lade("segelschiff")
	for s: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			_lauf(Vector3(s * 22, 1.3, z * 11), Vector2(s * 11, z * 11), 0.0)  # Planke hinunter
			_lauf(Vector3(s * 11, 0, z * 11), Vector2(s * 22, z * 11), 1.3)  # und hinauf
			_lauf(Vector3(s * 13.5, 0, z * 3.9), Vector2(s * 7, z * 3.9), 2.2)  # Treppe hinauf
			_lauf(Vector3(s * 7, 2.2, z * 3.9), Vector2(s * 14, z * 3.9), 0.0)
			_lauf(Vector3(s * 9.5, 0, z * 9.0), Vector2(-s * 9.5, z * 9.0), 0.0)  # längs zwischen Fässern und Ballen
			_lauf(Vector3(s * 5, 0, z * 13.4), Vector2(-s * 5, z * 13.4), 0.0)  # außen um die Fässer
		_lauf(Vector3(s * 16.5, 0, 8), Vector2(s * 16.5, -8), 0.0)  # quer hinter dem Deckshaus
		_lauf(Vector3(s * 21.5, 1.3, 11.5), Vector2(s * 21.5, -11.5), 1.3)
		_lauf(Vector3(s * 21, 1.3, 0), Vector2(s * 17.2, 0), 0.0)  # hinunterspringen zwischen den mittleren Pfosten
	_lauf(Vector3(-5.1, 2.2, -2.06), Vector2(5.1, 2.06), 2.2)  # durch das schräge Haus
	_lauf(Vector3(-7, 2.2, 4.6), Vector2(7, 4.6), 2.2)
	_lauf(Vector3(-7, 2.2, -4.6), Vector2(7, -4.6), 2.2)
	_ueber_bord()
	_sicht()
	print("OK: alle Prüfungen bestanden" if _fehler == 0 else "FEHLER: %d" % _fehler)
	quit(mini(_fehler, 100))


func _duell(ort: Vector3) -> Duell:
	var d := Duell.new(_k)
	d.beginne()
	d._setze(Duell.KAMPF, 0.0)
	d.spieler[1].ort = Vector3(-23.5, 1.3, 0) if ort.x > 0.0 else Vector3(23.5, 1.3, 0)
	d.spieler[0].ort = ort
	d.spieler[0].tempo = Vector3.ZERO
	return d


func _lauf(von: Vector3, bis: Vector2, hoehe: float) -> void:
	var d := _duell(von)
	var s := d.spieler[0]
	var weg := (bis - Vector2(von.x, von.z)).normalized()
	var l := bis.distance_to(Vector2(von.x, von.z))
	s.yaw = atan2(-weg.x, -weg.y)
	var weit := 0.0
	for i in 480:
		s.lauf = Vector2(0, 1)
		d.tick(1.0 / 60.0)
		weit = (Vector2(s.ort.x, s.ort.z) - Vector2(von.x, von.z)).dot(weg)
		if weit > l:
			break
	for i in 40:
		s.lauf = Vector2.ZERO
		d.tick(1.0 / 60.0)
	_pruefe(weit > l, "von %s nach %s: hängt nach %.1f von %.1f m" % [von, bis, weit, l])
	_pruefe(absf(s.ort.y - hoehe) < 0.01, "von %s nach %s: Höhe %.2f statt %.2f" % [von, bis, s.ort.y, hoehe])


## Springend und rennend gegen die Bordwand, auch von den Fässern, Ballen und Pfosten aus
func _ueber_bord() -> void:
	var w := RandomNumberGenerator.new()
	w.seed = 3
	var netz := Wegenetz.von(_k)
	print("%d Stellen im Wegenetz" % netz.punkte.size())
	for a: Vector3 in [Vector3(-22, 1.3, 11), Vector3(0, 2.2, 4), Vector3(0, 0, -13.4), Vector3(17, 0, 0), Vector3(0, 0, 13.4)]:
		_pruefe(netz.verbunden(Vector3(22.6, 1.3, 0), a), "Bots kommen nicht nach %s" % a)
	for i in 60:
		var ort := netz.punkte[w.randi() % netz.punkte.size()]
		if i % 3 == 0:
			ort = [Vector3(2.35, 2.25, 11), Vector3(-2.35, 2.25, -11), Vector3(14, 1.0, 12), Vector3(-21, 4.65, 12)][i / 3 % 4]
		var d := _duell(ort)
		var s := d.spieler[0]
		s.yaw = w.randf() * TAU
		for t in 240:
			s.lauf = Vector2(0, 1)
			s.will_sprint = true
			s.will_springen = t % 20 < 10
			d.tick(1.0 / 60.0)
			var x := absf(s.ort.x)
			var rand := 13.0 if x > 11.6 else (15.0 if x < 6.35 else 15.0 - (x - 6.35) * 0.381)
			if absf(s.ort.z) > rand - 0.2 or x > 24.2:
				_pruefe(false, "über Bord bei %s, Start %s" % [s.ort, ort])
				break


func _sicht() -> void:
	var bild := Kartenbild.fuer(_k)
	for m in bild.get_children():
		if m is MeshInstance3D and m.mesh is ArrayMesh and (str(m.name).begins_with("matt") or str(m.name).begins_with("putz")):
			_formen.append(m.mesh.generate_triangle_mesh())
	var netz := Wegenetz.von(_k)
	var w := RandomNumberGenerator.new()
	w.seed = 5
	var zahl := 0
	for i in 12000:
		var o: Vector3 = netz.punkte[w.randi() % netz.punkte.size()] + Vector3(0, w.randf_range(0.5, 1.7), 0)
		var d := Vector3(w.randfn(), w.randfn() * 0.35, w.randfn()).normalized()
		var u := _unterschied(o, d)
		if absf(u.x) < NAH:
			continue
		var p := o + d * u.y
		if p.y < 0.05 or p.y > 5.0 or absf(p.x) > 24.2 or absf(p.z) > 14.8 or absf(p.z) > 12.9 and absf(p.x) > 6.0:
			continue
		var s := d.cross(Vector3.UP).normalized() * BREIT
		var h := s.cross(d)
		if [s, -s, h, -h].all(func(v: Vector3) -> bool: return absf(_unterschied(o + v, d).x) >= NAH and signf(_unterschied(o + v, d).x) == signf(u.x)):
			zahl += 1
			if zahl < 25:
				var i_: int = _k.strahl(o, d, 200.0)["i"]
				print("FALSCH %s bei %s, von %s" % ["Kugel fliegt durch" if u.x > 0.0 else "unsichtbar getroffen: " + _k.arten[i_], p, o])
	_fehler += zahl
	bild.free()


## x: wie viel weiter die Kugel fliegt, als man sieht. y: die kürzere der beiden Strecken
func _unterschied(o: Vector3, d: Vector3) -> Vector2:
	var sicht := 200.0
	for f in _formen:
		var q := f.intersect_ray(o, d)
		if not q.is_empty():
			sicht = minf(sicht, o.distance_to(q["position"]))
	var kugel: float = _k.strahl(o, d, 200.0)["t"]
	return Vector2(kugel - sicht, minf(kugel, sicht))


func _pruefe(ok: bool, t: String) -> void:
	if not ok:
		_fehler += 1
		print("FALSCH ", t)
