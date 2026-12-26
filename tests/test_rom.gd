extends SceneTree
## Forum: Was man auf dem Platz sieht, hält Kugeln auf, und nichts Unsichtbares hält sie auf. Dazu: kein Laub verdeckt Gegner.
## Godot --headless --path . -s tests/test_rom.gd

const NAH := 0.5  # so weit, entlang des Schusses gemessen, dürfen Form und Kasten auseinanderliegen
const BREIT := 0.13  # Schüsse, die nur eine Kante streifen, zählen nicht: ringsum so weit daneben muss es genauso sein

var _formen: Array[TriangleMesh] = []
var _k: Karte


func _init() -> void:
	_k = Karte.lade("rom")
	var bild := Kartenbild.fuer(_k)
	for m in bild.get_children():
		if m is MeshInstance3D and m.mesh is ArrayMesh and (str(m.name).begins_with("matt") or str(m.name).begins_with("putz")):
			_formen.append(m.mesh.generate_triangle_mesh())
	var netz := Wegenetz.von(_k)
	var w := RandomNumberGenerator.new()
	w.seed = 5
	var fehler := 0
	for i in 30000:
		var o: Vector3 = netz.punkte[w.randi() % netz.punkte.size()] + Vector3(0, w.randf_range(0.5, 1.7), 0)
		var d := Vector3(w.randfn(), w.randfn() * 0.45, w.randfn()).normalized()
		var u := _unterschied(o, d)
		if absf(u.x) < NAH:
			continue
		var p := o + d * u.y
		if p.y < 0.1 or bild._zum_rand(p) < 0.35 or (u.x > 0.0 and _duenn(p)):
			continue
		var s := d.cross(Vector3.UP).normalized() * BREIT
		var h := s.cross(d)
		if [s, -s, h, -h].all(func(v: Vector3) -> bool: return absf(_unterschied(o + v, d).x) >= NAH and signf(_unterschied(o + v, d).x) == signf(u.x)):
			fehler += 1
			print("FALSCH %s bei %s, von %s" % ["Kugel fliegt durch" if u.x > 0.0 else "unsichtbar getroffen: " + _k.arten[_k.strahl(o, d, 200.0)["i"]], p, o])
	fehler += _laub(bild, netz)
	bild.free()
	print("OK: alle Prüfungen bestanden" if fehler == 0 else "FEHLER: %d" % fehler)
	quit(mini(fehler, 100))


## x: wie viel weiter die Kugel fliegt, als man sieht. y: die kürzere der beiden Strecken
func _unterschied(o: Vector3, d: Vector3) -> Vector2:
	var sicht := 200.0
	for f in _formen:
		var q := f.intersect_ray(o, d)
		if not q.is_empty():
			sicht = minf(sicht, o.distance_to(q["position"]))
	var kugel: float = _k.strahl(o, d, 200.0)["t"]
	return Vector2(kugel - sicht, minf(kugel, sicht))


## Stangen und Seile an Gerüst und Kran sind zu dünn, um Kugeln aufzuhalten. Die Bretter und der Mast haben eigene Kästen.
func _duenn(p: Vector3) -> bool:
	var ausleger := Geometry3D.get_closest_point_to_segment(p, Vector3(-3.67, 4.9, 8.87), Vector3(-6.4, 9.8, 9.5))
	if p.distance_to(ausleger) < 0.3:
		return true
	for i in _k.fest:
		if _k.arten[i] == "luft" and absf(_k.winkel[i]) > 0.0 and absf(_k.winkel[i]) < 1.0:
			var q := _k._innen(i, p.x, p.z)
			var h := (_k.kern_bis[i] - _k.kern_von[i]) * 0.5
			if absf(q.x) < h.x + 0.15 and absf(q.y) < h.z + 0.15 and p.y > _k.von[i].y:
				return true
	return false


## Laub über Kniehöhe hängt dicht an einem Kasten
func _laub(bild: Neubild, netz: Wegenetz) -> int:
	var schlecht := 0
	for m in bild.get_children():
		if not m is MeshInstance3D or not str(m.name).begins_with("blatt"):
			continue
		for o: Vector3 in m.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			if o.y < 0.6 or o.y > 2.6 or bild._zum_rand(o) < 0.0:
				continue
			var q := netz.punkte[netz.nah(Vector3(o.x, 0, o.z))]
			if Vector2(q.x - o.x, q.z - o.z).length() < 0.4 and _k.hoechste(o.x, o.y - 0.3, o.z, 0.6, 0.6) < 0.0:
				schlecht += 1
				if schlecht < 20:
					print("FALSCH frei stehendes Laub bei ", o)
	return schlecht
