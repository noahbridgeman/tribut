extends SceneTree
## Macht ein Bild aller Waffenmodelle: Godot --path . -s tests/waffen_bild.gd -- <Datei>


func _init() -> void:
	_los()


func _los() -> void:
	await process_frame
	root.size = Vector2i(1600, 1000)
	var w := Node3D.new()
	root.add_child(w)
	w.add_child(Kartenbild.fuer(Karte.lade("rom")))
	var c := Camera3D.new()
	c.projection = Camera3D.PROJECTION_ORTHOGONAL
	c.size = 2.4
	c.position = Vector3(50, 50, 0)
	w.add_child(c)
	c.look_at(Vector3(0, 50, 0))
	var i := 0
	var t := Time.get_ticks_usec()
	for id: String in Werte.WAFFEN:
		var m := WaffeModell.new(id, false)
		m.position = Vector3(0, 50.95 - (i / 3) * 0.44, 1.3 - (i % 3) * 1.25)
		m.rotation = Vector3(0, -0.35, 0)
		w.add_child(m)
		i += 1
	print("13 Modelle in ms: ", (Time.get_ticks_usec() - t) / 1000)
	for k in 10:
		await process_frame
	root.get_texture().get_image().save_jpg(OS.get_cmdline_user_args()[0], 0.92)
	quit()
