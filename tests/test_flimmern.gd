extends SceneTree
## Sucht auf allen Karten Flächen, die genau aufeinander liegen, in dieselbe Richtung zeigen und
## verschieden aussehen: Sie würden flimmern. Godot --headless --path . -s tests/test_flimmern.gd [-- <Karte> …]

const NAH := 0.0015


func _init() -> void:
	var karten := OS.get_cmdline_user_args()
	if karten.is_empty():
		karten = Karte.alle()
	var summe := 0
	for id in karten:
		summe += _karte(id)
	print("OK: nichts flimmert" if summe == 0 else "FEHLER: %d Stellen" % summe)
	quit(mini(summe, 100))


func _karte(id: String) -> int:
	var k := Karte.lade(id)
	var bild := Kartenbild.fuer(k)
	var ebenen := {}  # [Achse, Seite, Lage] -> [[Rechteck, Stoff, Dreieck]]
	for m in bild.get_children():
		if not (m is MeshInstance3D) or not (m.mesh is ArrayMesh) or m.name == "laub" or m.name == "stoff" \
				or m.material_override in [Neubild.werk("rauch"), Neubild.werk("vogel")]:  # Rauch und Vögel bewegt erst der Shader an ihren Platz
			continue
		if m.material_override is ShaderMaterial and m.material_override.shader.resource_path.contains("thermen_wasser"):  # dieses Wasser formt erst der Shader
			continue
		var f: Array = m.mesh.surface_get_arrays(0)
		var p: PackedVector3Array = f[Mesh.ARRAY_VERTEX]
		var c: PackedColorArray = f[Mesh.ARRAY_COLOR]
		if f[Mesh.ARRAY_INDEX] != null and not f[Mesh.ARRAY_INDEX].is_empty():  # geteilte Ecken: wieder ein Dreieck nach dem anderen
			var p2 := PackedVector3Array()
			var c2 := PackedColorArray()
			for e: int in f[Mesh.ARRAY_INDEX]:
				p2.append(p[e])
				c2.append(c[e])
			p = p2
			c = c2
		for i in range(0, p.size(), 3):
			var n := (p[i + 2] - p[i]).cross(p[i + 1] - p[i]).normalized()
			var ax := -1
			for a in 3:
				if absf(n[a]) > 0.9999:
					ax = a
			if ax < 0 or absf(p[i].x) > k.halb_x + 25.0 or (ax == 1 and n.y < 0.0 and p[i].y < 0.3):
				continue
			var l := roundi(p[i][ax] / 0.01)
			var ecken := PackedVector2Array()
			for e in 3:
				ecken.append(Vector2(p[i + e][(ax + 1) % 3], p[i + e][(ax + 2) % 3]))
			var r := Rect2(ecken[0], Vector2.ZERO).expand(ecken[1]).expand(ecken[2])
			var schl := [ax, signf(n[ax]), l]
			if not ebenen.has(schl):
				ebenen[schl] = []
			ebenen[schl].append([r, m.name + str(c[i].to_html()), ecken, p[i][ax]])
	var funde := {}
	for schl: Array in ebenen:
		var l: Array = ebenen[schl]
		for i in l.size():
			for j in range(i + 1, l.size()):
				if l[i][1] == l[j][1] or absf(l[i][3] - l[j][3]) > NAH or not l[i][0].intersects(l[j][0]):
					continue
				for s in Geometry2D.intersect_polygons(l[i][2], l[j][2]):
					var fl := 0.0
					var mi := Vector2.ZERO
					for e in s.size():
						fl += s[e].cross(s[(e + 1) % s.size()]) * 0.5
						mi += s[e] / s.size()
					if absf(fl) < 0.004:
						continue
					var o := Vector3.ZERO
					o[schl[0]] = l[i][3] + schl[1] * 0.012
					o[(schl[0] + 1) % 3] = mi.x
					o[(schl[0] + 2) % 3] = mi.y
					if absf(o.x) > k.halb_x + 0.01 or absf(o.z) > k.halb_z + 0.01 or _verdeckt(k, o):  # von außen sieht niemand hin
						continue
					var name_ := "%s / %s" % [str(l[i][1]).left(-8), str(l[j][1]).left(-8)]
					var art := k.stoff_bei(o)
					if not funde.has(name_):
						funde[name_] = [0, o, art]
					funde[name_][0] += 1
	var n := 0
	for f: String in funde:
		n += funde[f][0]
		print("  %s: %s, %d mal, etwa bei %s" % [id, f, funde[f][0], funde[f][1]])
	print("%-10s %s" % [id, "gut" if n == 0 else "%d Stellen" % n])
	bild.free()
	return n


## Liegt die Stelle im Inneren eines anderen Kastens, sieht sie niemand.
func _verdeckt(k: Karte, p: Vector3) -> bool:
	for i in k.fest:
		if k.arten[i] != "luft" and p.x > k.von[i].x and p.x < k.bis[i].x and p.y > k.von[i].y and p.y < k.bis[i].y and p.z > k.von[i].z and p.z < k.bis[i].z and k._trifft(i, p.x, p.z, 0.0):
			return true
	return p.y < 0.0
