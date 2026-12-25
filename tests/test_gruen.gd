extends SceneTree
## Pflanzen verdecken niemanden: Was höher ist als eine geduckte Figur, hängt an einer Wand oder über den Köpfen.
## Das gilt für alle Grafikstufen, auch mit den breiteren Blättern der niedrigen.
## Godot --headless --path . -s tests/test_gruen.gd

const HOCH := Werte.HOEHE - Werte.DUCK_TIEFE
const UEBER := 2.6
const NAH := 0.6  # so weit darf eine Ranke von der Wand abstehen


func _init() -> void:
	var fehler := 0
	var k := Karte.lade("toskana")
	var bild: Neubild = Kartenbild.fuer(k)
	var zahl := [0, 0]
	for m in bild.get_children():
		if not m is MeshInstance3D or not m.name.begins_with("blatt"):
			continue
		var a: Array = m.mesh.surface_get_arrays(0)
		var p: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var b: Variant = a[Mesh.ARRAY_CUSTOM0]
		var fein: bool = m.name.begins_with("blattfein")
		zahl[0] += p.size() / 3
		zahl[1] += 0 if fein else p.size() / 3
		for i in p.size():
			for stufe in (1 if fein else 2):
				var o := p[i]
				if stufe:
					o += Vector3(b[i * 3], b[i * 3 + 1], b[i * 3 + 2])
				if o.y > HOCH and o.y < UEBER and _drinnen(k, o) and not _an_wand(k, o):
					fehler += 1
					if fehler < 200:
						print("FALSCH frei stehendes Laub bei ", o, " in ", m.name)
	print("Laub nah: %d Dreiecke, auf niedrigen Stufen %d" % zahl)
	bild.stelle_laub(0)
	var weg := bild._feines.filter(func(m: MeshInstance3D) -> bool: return m.visible).size()
	if weg or bild._feines.is_empty():
		fehler += 1
		print("FALSCH feines Laub bleibt auf niedrigen Stufen stehen")
	bild.free()
	print("OK: alle Prüfungen bestanden" if fehler == 0 else "FEHLER: %d" % fehler)
	quit(1 if fehler else 0)


## Innerhalb der Gartenmauer? Von dort sieht man zu jedem Startplatz über das Wegenetz hinweg.
func _drinnen(k: Karte, o: Vector3) -> bool:
	var n := Wegenetz.von(k)
	var q := n.punkte[n.nah(Vector3(o.x, 0, o.z))]
	return Vector2(q.x - o.x, q.z - o.z).length() < 0.4


func _an_wand(k: Karte, o: Vector3) -> bool:
	for i in k.fest:
		if k.arten[i] == "luft" or k.bis[i].y < o.y - 0.4 or k.von[i].y > o.y + 0.4:
			continue
		if o.x + NAH > k.von[i].x and o.x - NAH < k.bis[i].x and o.z + NAH > k.von[i].z and o.z - NAH < k.bis[i].z and k._trifft(i, o.x, o.z, NAH):
			return true
	return false
