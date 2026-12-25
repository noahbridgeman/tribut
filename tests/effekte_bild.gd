extends SceneTree
## Alle Effekte zu vier Zeitpunkten nebeneinander, unsichtbar gerechnet. LOOK=<0|1>
## Godot --audio-driver Dummy --resolution 320x200 --path . -s tests/effekte_bild.gd -- <Datei>


func _init() -> void:
	_los()


func _los() -> void:
	await process_frame
	root.unfocusable = true
	var v := SubViewport.new()
	v.size = Vector2i(800, 450)
	v.own_world_3d = true
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(v)
	Guete.stelle(Guete.VORLAGEN["hoch"][1], v, int(OS.get_environment("LOOK")))
	v.add_child(Kartenbild.fuer(Karte.lade("kolosseum")))
	var e := Effekte.new()
	v.add_child(e)
	var c := Camera3D.new()
	c.fov = 60
	v.add_child(c)
	c.position = Vector3(-14, 1.7, 8)
	c.look_at(Vector3(-8, 1.2, 0))
	c.make_current()
	var m := c.position + (Vector3(-8, 1.2, 0) - c.position).normalized() * 4.5
	var r := c.basis.x
	var zurueck := c.basis.z
	for k in 20:
		await process_frame
	var blatt := Image.create(1600, 900, false, Image.FORMAT_RGB8)
	for k in 4:
		e.raeume_auf()
		if k < 2:
			e.leuchte(1, m - r * 2.0 + Vector3(0, 0.6, 0))
			var i := 0
			for s: String in ["stein", "holz", "metall", "weich"]:
				e.einschlag(m + r * (i - 1.2) + Vector3(0, 0.7, 0), zurueck, true, s)
				i += 1
			e.blut(m - r * 0.8 - Vector3(0, 0.4, 0), zurueck)
			e.spur(m - r * 3 + Vector3(0, -0.8, 0), m + r * 3 + Vector3(0, -0.8, 0))
		else:
			e.knall(m + Vector3(0, -0.4, 0), Vector3.UP)
		var ziel: float = [0.035, 0.13, 0.08, 0.4][k]
		var t := 0.0
		while t < ziel:
			await process_frame
			t += root.get_process_delta_time()
		await RenderingServer.frame_post_draw
		var b := v.get_texture().get_image()
		b.convert(Image.FORMAT_RGB8)
		blatt.blit_rect(b, Rect2i(0, 0, 800, 450), Vector2i(800 * (k % 2), 450 * (k / 2)))
		for n in 100:
			await process_frame
	blatt.save_jpg(OS.get_cmdline_user_args()[0], 0.92)
	quit()
