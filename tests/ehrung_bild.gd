extends SceneTree
## Bild der Siegerehrung, unsichtbar gerechnet: Godot --resolution 320x200 --path . -s tests/ehrung_bild.gd -- <Datei>


func _init() -> void:
	_los()


func _los() -> void:
	await process_frame
	root.unfocusable = true
	var v := SubViewport.new()
	v.size = Vector2i(1600, 900)
	v.own_world_3d = true
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(v)
	Guete.stelle(Guete.VORLAGEN["hoch"][1], v)
	var rom := Kartenbild.fuer(Karte.lade("siegerplatz"))
	v.add_child(rom)
	rom.raeume_weg(true)
	var e := Siegerehrung.new()
	e.stelle("minotaur", Figur.FARBEN["rot"], "athene", Figur.FARBEN["blau"])
	v.add_child(e)
	var c := Camera3D.new()
	v.add_child(c)
	c.position = Vector3(-7.4, 1.65, 0.7)  # wie main.gd, _ehrungsbild
	c.look_at(Vector3(-7.45, 1.95, -6.2))
	c.fov = 38.0
	for n in 12:
		await process_frame
	v.get_texture().get_image().save_jpg(OS.get_cmdline_user_args()[0], 0.92)
	quit()
