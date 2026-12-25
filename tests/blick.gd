extends SceneTree
## Bilder und Grafikzeit einer Karte, unsichtbar gerechnet. STUFE=<Vorlage> ZEILEN=<Höhe>
## Godot --resolution 320x200 --path . -s tests/blick.gd -- <Ordner> <Karte>[:Bilder] …   Bilder: Ziffern aus 0 bis 6


func _init() -> void:
	_los()


func _los() -> void:
	await process_frame
	root.unfocusable = true
	var arg := OS.get_cmdline_user_args()
	var v := SubViewport.new()
	var h := int(OS.get_environment("ZEILEN")) if OS.has_environment("ZEILEN") else 1080
	v.size = Vector2i(h * 16 / 10, h)
	v.own_world_3d = true
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(v)
	var stufe := OS.get_environment("STUFE") if OS.has_environment("STUFE") else "hoch"
	Guete.stelle(Guete.VORLAGEN[stufe][1], v)
	RenderingServer.viewport_set_measure_render_time(v.get_viewport_rid(), true)
	for q in arg.slice(1):
		var id := q.get_slice(":", 0)
		var k := Karte.lade(id)
		var t := Time.get_ticks_msec()
		var bild := Kartenbild.fuer(k)
		v.add_child(bild)
		var bau := Time.get_ticks_msec() - t
		var netz := Wegenetz.von(k)
		var a: Array = k.starts[0][1]
		var b: Array = k.starts[0][0]
		var start := Vector3(a[0], (a[2] if a.size() > 2 else 0.0) + 1.64, a[1])
		var start2 := Vector3(b[0], (b[2] if b.size() > 2 else 0.0) + 1.64, b[1])
		var y := start.y
		var m1: Vector3 = netz.punkte[netz.nah(Vector3(-k.halb_x * 0.4, y - 1.64, k.halb_z * 0.55))] + Vector3(0, 1.64, 0)
		var m2: Vector3 = netz.punkte[netz.nah(Vector3(-k.halb_x * 0.3, y - 1.64, -k.halb_z * 0.2))] + Vector3(0, 1.64, 0)
		for i in 2:
			var f := Figur.new(Figur.FARBEN["blau" if i else "rot"], true, false, "hoplit" if i else "medusa")
			bild.add_child(f)
			var s := Spieler.new(i)
			s.neu(m1 - Vector3(-1.2 * i, 1.64, 0.4 * i), 0.6 - 3.6 * i)
			s.ruesten("falke" if i else "wolf")
			f.zeige(s, 0.016)
		var c := Camera3D.new()
		c.fov = 72.6
		c.near = 0.04
		c.far = 700.0
		bild.add_child(c)
		c.make_current()
		if Guete.look == 2:
			var q2 := MeshInstance3D.new()
			q2.mesh = QuadMesh.new()
			q2.extra_cull_margin = 9999.0
			q2.material_override = ShaderMaterial.new()
			q2.material_override.shader = load("res://grafik/tusche.gdshader")
			c.add_child(q2)
		var orte := [[start, Vector3(0, y, 0)], [start2, Vector3(0, y + 0.5, 3)], [m1 + Vector3(-1.5, 0, 2.2), Vector3(6, m1.y - 0.3, -4)], [m2, Vector3(-k.halb_x, m2.y + 0.3, -k.halb_z * 0.6)],
			[Vector3(k.halb_x * 0.2, y, k.halb_z * 0.75), Vector3(-2, y - 0.8, -k.halb_z)], [Vector3(k.halb_x * 0.9, 17, k.halb_z * 1.25), Vector3.ZERO], [m1 + Vector3(-0.9, 0.0, 1.9), m1 - Vector3(-0.6, 0.55, 0)]]
		var zeiten := []
		var nur := q.get_slice(":", 1) if ":" in q else "0123456"
		for i in orte.size():
			if not str(i) in nur:
				continue
			c.position = orte[i][0]
			c.look_at(orte[i][1])
			var w := []
			for n in 14:
				await process_frame
				w.append(RenderingServer.viewport_get_measured_render_time_gpu(v.get_viewport_rid()))
			w = w.slice(6)
			w.sort()
			zeiten.append("%.1f" % w[4])
			if arg[0] != "-":
				v.get_texture().get_image().save_jpg("%s/%s%d.jpg" % [arg[0], id, i], 0.93)
		print("%-10s Laden %d ms, Grafik %s ms, Aufrufe %d, Dreiecke %d" % [id, bau, " ".join(zeiten), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
		bild.queue_free()
		await process_frame
	quit()
