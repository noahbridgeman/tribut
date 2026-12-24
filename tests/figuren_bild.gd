extends SceneTree
## Bild aller Gestalten von vorn und hinten: Godot --path . -s tests/figuren_bild.gd -- <Datei>


func _init() -> void:
	_los()


func _los() -> void:
	await process_frame
	root.size = Vector2i(1600, 1000)
	var w := Node3D.new()
	root.add_child(w)
	w.add_child(Kartenbild.fuer(Karte.lade("rom")))
	var c := Camera3D.new()
	c.position = Vector3(0, 51.6, 9.4)
	c.fov = 27
	w.add_child(c)
	c.look_at(Vector3(0, 51.05, 0))
	var f := Figur.FARBEN.values()
	var i := 0
	for z in 2:
		for id: String in Figur.GESTALTEN:
			var g := Figur.new(f[i % f.size()], true, true, id)
			w.add_child(g)
			var s := Spieler.new(0)
			s.neu(Vector3((i % 5 - 2) * 1.35, 50.0 + z * 0.0, -z * 2.6), PI + 0.35 if z == 0 else 0.5)
			s.ort.y += 0.9 * z
			s.ruesten(Werte.WAFFEN.keys()[i])
			g.zeige(s, 0.016)
			i += 1
	for k in 10:
		await process_frame
	root.get_texture().get_image().save_jpg(OS.get_cmdline_user_args()[0], 0.92)
	quit()
