extends SceneTree
## Weingut: Der Grundriss stimmt mit den Umrissen überein, alle Wege, Brücken und Aufstiege sind begehbar, niemand kommt hinaus.
## Was man sieht, hält Kugeln auf. Godot --headless --path . -s tests/test_weingut.gd

const Plan := preload("res://logik/weingut_plan.gd")
const NAH := 0.5
const BREIT := 0.18

var _fehler := 0
var _formen: Array[TriangleMesh] = []
var _k: Karte


func _init() -> void:
	_k = Karte.lade("weingut")
	_umrisse()
	_wege()
	_klettern()
	_hinaus()
	if not OS.get_cmdline_user_args().has("ohne_bild"):
		_sicht()
	print("OK: alle Prüfungen bestanden" if _fehler == 0 else "FEHLER: %d" % _fehler)
	quit(mini(_fehler, 100))


## Die Kästen füllen die gemessenen Flächen und ragen nirgends heraus
func _umrisse() -> void:
	var hohe := Plan.hohe()
	var g := Plan.grenze()
	var falsch := 0
	for x in range(-126, 126):
		for z in range(-78, 80):
			var p := Vector2(x, z) * 0.2 + Vector2(0.03, 0.07)
			if not Geometry2D.is_point_in_polygon(p, g) or Plan._abstand(g, p) < 0.1:
				continue
			var innen := false
			var rand := INF
			for q in hohe:
				innen = innen or Geometry2D.is_point_in_polygon(p, q)
				rand = minf(rand, Plan._abstand(q, p))
			if rand < 0.1:
				continue
			var da := false
			for i in _k.fest:
				if _k.arten[i] == "erde" and p.x > _k.von[i].x and p.x < _k.bis[i].x and p.y > _k.von[i].z and p.y < _k.bis[i].z and _k._trifft(i, p.x, p.y, 0.0):
					da = true
			if da != innen:
				falsch += 1
				if falsch < 9:
					print("Umriss: ", p, " innen ", innen)
	_pruefe(falsch == 0, "Umriss weicht an %d Stellen ab" % falsch)


func _wege() -> void:
	var h := Plan.HOCH
	var b := h + 0.14
	for l: Array in [
			[Vector3(-22, 0, 0.3), Vector2(-15.5, 0.3), h], [Vector3(-15.5, h, 0.3), Vector2(-22, 0.3), 0.0],  # Rampe
			[Vector3(22, 0, 0.3), Vector2(15.5, 0.3), h], [Vector3(15.5, h, 0.3), Vector2(22, 0.3), 0.0],  # Treppe
			[Vector3(-12, h, -5.2), Vector2(-5.5, -4.8), h], [Vector3(-9, h, 3.8), Vector2(-2.6, 3.8), h], [Vector3(-2.6, h, 3.8), Vector2(-9, 3.8), h],
			[Vector3(2.5, h, -3.0), Vector2(8.7, -3.0), h], [Vector3(5, h, 5.5), Vector2(11.7, 5.5), h], [Vector3(11.7, h, 5.5), Vector2(5, 5.5), h],
			[Vector3(-17, h, 8.1), Vector2(-23.45, 8.1), h],
			[Vector3(-21.8, 0, 5.5), Vector2(-21.8, 11), 0.0], [Vector3(-21.8, 0, 11), Vector2(-21.8, 5.5), 0.0],  # unter der Brücke hindurch
			[Vector3(-9.1, 0, -7), Vector2(-8.6, -4.0), 0.0], [Vector3(-5.8, 0, 1.0), Vector2(-5.9, 8.5), 0.0], [Vector3(5.7, 0, -8), Vector2(5.7, -1), 0.0], [Vector3(8.5, 0, 3.4), Vector2(9.0, 8.6), 0.0],
			[Vector3(-17, 0, 13.4), Vector2(-9, 13.4), 0.0], [Vector3(17, 0, -12.4), Vector2(10.5, -12.4), 0.0],  # über die Schwellen
			[Vector3(21.2, 0, -8), Vector2(21.2, 12), 0.0]]:
		_lauf(l[0], l[1], l[2])
	var netz := Wegenetz.von(_k)
	print("%d Stellen im Wegenetz, %d Kästen" % [netz.punkte.size(), _k.fest])
	for a: Vector3 in [Vector3(-16, h, -8), Vector3(0, h, 0), Vector3(12, h, -7), Vector3(14, h, 9), Vector3(-22, 0, 12), Vector3(0, 0, -12.6), Vector3(20, 0, 13), Vector3(20.8, 0, -11)]:
		for s: Array in _k.starts[0] + _k.starts[1]:
			_pruefe(netz.verbunden(Vector3(s[0], 0, s[1]), a), "Bots kommen nicht von %s nach %s" % [s, a])
			_pruefe(netz.verbunden(a, Vector3(s[0], 0, s[1])), "Bots kommen nicht von %s nach %s" % [a, s])
	_pruefe(_k.strahl(Vector3(-22.6, 1.64, 0.6), Vector3(45.5, 0, -0.2).normalized(), 60.0)["t"] < 40.0, "Startplätze sehen einander")


## Aus dem Weg kommt man nur dort hoch, wo Kisten und Fässer stehen
func _klettern() -> void:
	for q: Array in [["Kiste Nord", Vector3(-14.4, 0, -12.6), Vector2(-14.4, -9.5)], ["Kiste Süd", Vector3(-2.8, 0, 13.6), Vector2(-2.8, 10.0)], ["Kiste Ost", Vector3(14.1, 0, 13.6), Vector2(14.1, 10.5)], ["Fass", Vector3(-8.4, 0, -9.0), Vector2(-8.4, -12.4)]]:
		_pruefe(_springt(q[1], q[2]) > Plan.HOCH - 0.05, "%s: kommt nicht hinauf" % q[0])
	for q: Array in [[Vector3(-12.5, 0, -12.5), Vector2(-12.5, -9)], [Vector3(-5.9, 0, 6), Vector2(-9, 6)], [Vector3(5.8, 0, -7.6), Vector2(9, -7.6)], [Vector3(21, 0, 6), Vector2(17, 6)]]:
		_pruefe(_springt(q[0], q[1]) < 0.5, "Kante bei %s ist ohne Hilfe zu überspringen" % q[1])


func _springt(von: Vector3, bis: Vector2) -> float:
	var d := _duell(von)
	var s := d.spieler[0]
	s.yaw = atan2(von.x - bis.x, von.z - bis.y)
	var hoch := 0.0
	for i in 260:
		s.lauf = Vector2(0, 1)
		s.will_springen = i % 12 < 6
		d.tick(1.0 / 60.0)
		if s.boden:
			hoch = maxf(hoch, s.ort.y)
	return hoch


func _duell(ort: Vector3) -> Duell:
	var d := Duell.new(_k)
	d.beginne()
	d._setze(Duell.KAMPF, 0.0)
	d.spieler[1].ort = Vector3(-22.9, 0, -4.5) if ort.x > 0.0 else Vector3(23, 0, 5)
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


## Springend und rennend gegen die Grenze
func _hinaus() -> void:
	var w := RandomNumberGenerator.new()
	w.seed = 3
	var netz := Wegenetz.von(_k)
	var g := Plan.grenze()
	for i in 70:
		var ort := netz.punkte[w.randi() % netz.punkte.size()]
		if i % 5 == 0:
			ort = [Vector3(-6.5, Plan.HOCH, -13), Vector3(6.8, Plan.HOCH, 13.4), Vector3(-23.6, Plan.HOCH, 8.1)][i / 5 % 3]
		var d := _duell(ort)
		var s := d.spieler[0]
		s.yaw = w.randf() * TAU
		for t in 240:
			s.lauf = Vector2(0, 1)
			s.will_sprint = true
			s.will_springen = t % 20 < 10
			d.tick(1.0 / 60.0)
			var p := Vector2(s.ort.x - (0.4 if s.ort.x > 25.0 else 0.0), s.ort.z)
			if not Geometry2D.is_point_in_polygon(p, g) and Plan._abstand(g, p) > 0.05:  # die Nische vor dem Kellertor zählt mit
				_pruefe(false, "draußen bei %s, Start %s" % [s.ort, ort])
				break


func _sicht() -> void:
	var bild := Kartenbild.fuer(_k)
	for m in bild.get_children():
		if m is MeshInstance3D and m.mesh is ArrayMesh and (str(m.name).begins_with("matt") or str(m.name).begins_with("putz") or str(m.name).begins_with("boden")):
			_formen.append(m.mesh.generate_triangle_mesh())
	var netz := Wegenetz.von(_k)
	var g := Plan.grenze()
	var w := RandomNumberGenerator.new()
	w.seed = 5
	var zahl := 0
	for _n in 9000:
		var o: Vector3 = netz.punkte[w.randi() % netz.punkte.size()] + Vector3(0, w.randf_range(0.5, 1.7), 0)
		var d := Vector3(w.randfn(), w.randfn() * 0.35, w.randfn()).normalized()
		var u := _unterschied(o, d)
		if absf(u.x) < NAH:
			continue
		var p := o + d * u.y
		if p.y < 0.05 or p.y > 5.0 or not Geometry2D.is_point_in_polygon(Vector2(p.x, p.z), g):
			continue
		if u.x > 0.0 and p.y > Plan.HOCH + 1.9 and Plan.BAEUME.any(func(q: Array) -> bool: return Plan.ort(q).distance_to(Vector2(p.x, p.z)) < 1.8):
			continue  # Äste über den Köpfen
		var s := d.cross(Vector3.UP).normalized() * BREIT
		var h := s.cross(d)
		if [s, -s, h, -h].all(func(v: Vector3) -> bool: return absf(_unterschied(o + v, d).x) >= NAH and signf(_unterschied(o + v, d).x) == signf(u.x)):
			zahl += 1
			if zahl < 25:
				var i_: int = _k.strahl(o, d, 200.0)["i"]
				print("FALSCH %s bei %s, von %s" % ["Kugel fliegt durch" if u.x > 0.0 else "unsichtbar getroffen: " + (_k.arten[i_] if i_ >= 0 else "Boden"), p, o])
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
