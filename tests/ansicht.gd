extends SceneTree
## Bilder einer Karte: Godot --path . -s tests/ansicht.gd -- <Ordner> <Karte> …
## Von beiden Starts, aus der Mitte und von oben. Meldet Zeichenaufrufe und Dreiecke. LOOK=<0|1> davor wählt den Look.


func _init() -> void:
	_los()


func _los() -> void:
	await process_frame
	var ziel := OS.get_cmdline_user_args()[0]
	# eigenes Bild statt des Fensters: macOS zeichnet verdeckte Fenster nicht neu
	var blick := SubViewport.new()
	blick.size = Vector2i(1600, 900)
	Guete.stelle(Guete.VORLAGEN["hoch"][1], blick, int(OS.get_environment("LOOK")))
	blick.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(blick)
	for id in OS.get_cmdline_user_args().slice(1):
		var k := Karte.lade(id)
		var t := Time.get_ticks_msec()
		var bild := Kartenbild.fuer(k)
		blick.add_child(bild)
		var bau := Time.get_ticks_msec() - t
		var f := Figur.new(Color("3f7fd0"))
		bild.add_child(f)
		var c := Camera3D.new()
		c.fov = 72.6
		bild.add_child(c)
		var netz := Wegenetz.von(k)
		var a: Array = k.starts[0][1]
		var b: Array = k.starts[0][0]
		var start := Vector3(a[0], (a[2] if a.size() > 2 else 0.0) + 1.64, a[1])
		var start2 := Vector3(b[0], (b[2] if b.size() > 2 else 0.0) + 1.64, b[1])
		var m1: Vector3 = netz.punkte[netz.nah(Vector3(-k.halb_x * 0.4, start.y - 1.64, k.halb_z * 0.55))] + Vector3(0, 1.64, 0)
		var m2: Vector3 = netz.punkte[netz.nah(Vector3(-k.halb_x * 0.3, start.y - 1.64, -k.halb_z * 0.2))] + Vector3(0, 1.64, 0)
		var s := Spieler.new(0)
		s.neu(m1 - Vector3(0, 1.64, 0), 1.0)
		f.zeige(s, 0.016)
		var i := 0
		for q: Array in [[start, Vector3(0, start.y, 0)], [start2, Vector3(0, start.y + 0.5, 3)], [m1 + Vector3(-1.5, 0, 2.2), Vector3(6, m1.y - 0.3, -4)], [m2, Vector3(-k.halb_x, m2.y + 0.3, -k.halb_z * 0.6)],
				[Vector3(k.halb_x * 0.2, 1.64 + start.y - 1.64, k.halb_z * 0.75), Vector3(-2, start.y + 0.8, -k.halb_z)], [Vector3(k.halb_x * 0.9, 17, k.halb_z * 1.25), Vector3(0, 0, 0)]]:
			c.position = q[0]
			c.look_at(q[1])
			c.make_current()
			for n in 10:
				await process_frame
				RenderingServer.force_draw(false)
			blick.get_texture().get_image().save_jpg("%s/%s%d.jpg" % [ziel, id, i], 0.9)
			i += 1
		print("%-10s Bau %d ms, Aufrufe %d, Dreiecke %d" % [id, bau, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
		bild.queue_free()
		await process_frame
	quit()
