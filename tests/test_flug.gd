extends SceneTree
## Der Kameraflug am Ende bleibt überall mindestens einen halben Meter von allem weg, was gezeichnet wird.
## Godot --headless --path . -s tests/test_flug.gd [-- <Karte> …]

const ABSTAND := 0.6
const SCHRITTE := 128


func _init() -> void:
	_los.call_deferred()


func _los() -> void:
	await process_frame
	var fehler := 0
	var karten: Array = Array(OS.get_cmdline_user_args()) if OS.get_cmdline_user_args() else Karte.alle()
	var strahlen: Array[Vector3] = []
	for x in [-1, 0, 1]:
		for y in [-1, 0, 1]:
			for z in [-1, 0, 1]:
				if x or y or z:
					strahlen.append(Vector3(x, y, z).normalized() * ABSTAND)
	for id: String in karten:
		if not Flug.BAHN.has(id):
			fehler += 1
			print("FEHLER: kein Flug für ", id)
			continue
		var bild := Kartenbild.fuer(Karte.lade(id))
		root.add_child(bild)
		var weg: Array[Vector3] = []
		var raum := AABB(Flug.ort(id, 0.0), Vector3.ZERO)
		for i in SCHRITTE:
			weg.append(Flug.ort(id, Flug.RUNDE * i / SCHRITTE))
			raum = raum.expand(weg[-1])
		var stellen := {}
		for m: MeshInstance3D in bild.find_children("*", "MeshInstance3D", true, false):
			if m.mesh == null or not (m.global_transform * m.get_aabb()).intersects(raum.grow(ABSTAND)):
				continue
			var netz := m.mesh.generate_triangle_mesh()
			if netz == null:
				continue
			var hin := m.global_transform.affine_inverse()
			for i in SCHRITTE:
				var a := hin * weg[i]
				if netz.intersect_segment(a, hin * weg[(i + 1) % SCHRITTE]):
					stellen[i] = m.name
				for r in strahlen:
					if netz.intersect_segment(a, hin * (weg[i] + r)):
						stellen[i] = m.name
		print("%-14s Weg %.0f m, %.1f bis %.1f m hoch %s" % [id, weg[0].distance_to(weg[SCHRITTE / 4]) * 4.0, raum.position.y, raum.end.y, "" if stellen.is_empty() else "FEHLER: stößt an " + str(stellen)])
		fehler += int(not stellen.is_empty())
		bild.queue_free()
		await process_frame
	print("FEHLER" if fehler else "OK")
	quit(mini(fehler, 1))
