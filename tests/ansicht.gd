extends SceneTree
## Macht Bilder aus festen Blickwinkeln: Godot --path . -s tests/ansicht.gd -- <Ordner>


func _init() -> void:
	_los()


func _los() -> void:
	await process_frame
	var ziel := OS.get_cmdline_user_args()[0]
	var w := Node3D.new()
	root.add_child(w)
	root.size = Vector2i(1600, 900)
	Forum.licht(w)
	w.add_child(Forum.new(Karte.lade("rom")))
	var f := Figur.new(Color("3f7fd0"))
	w.add_child(f)
	var s := Spieler.new(0)
	s.neu(Vector3(-11.2, 0, -2.6), PI * 0.9)
	f.zeige(s, 0.016)
	var e := Effekte.new()
	w.add_child(e)
	var c := Camera3D.new()
	c.fov = 72.6
	w.add_child(c)
	var i := 0
	for q: Array in [[Vector3(-18.4, 1.64, -2.1), Vector3(-6, 1.7, -6)], [Vector3(0, 1.64, 5), Vector3(0, 2.0, -12)], [Vector3(-2, 1.64, 12), Vector3(0, 2.0, 0)],
			[Vector3(-11.9, 1.5, 0.0), Vector3(-11.2, 1.0, -2.6)], [Vector3(-5.6, 1.6, 10.2), Vector3(-5.6, 1.3, 7.4)], [Vector3(16, 11, 12), Vector3(0, 0, 0)]]:
		c.position = q[0]
		c.look_at(q[1])
		for k in 12:
			if i == 4 and k == 4:  # Einschläge in Stein, Holz, Metall, Laub nebeneinander
				for m in 4:
					e.einschlag(Vector3(-7.4 + m * 1.1, 1.4, 7.375), Vector3.BACK, true, ["stein", "holz", "metall", "weich"][m])
			await process_frame
		root.get_texture().get_image().save_jpg(ziel + "/a%d.jpg" % i, 0.9)
		i += 1
	print("Aufrufe: ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " Dreiecke: ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	quit()
