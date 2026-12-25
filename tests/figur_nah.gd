extends SceneTree
## Nahaufnahmen der Gestalten vor neutralem Himmel, unsichtbar gerechnet: Godot --resolution 320x200 --path . -s tests/figur_nah.gd -- <Ordner> [<Gestalt> …]


func _init() -> void:
	_los()


func _los() -> void:
	await process_frame
	root.unfocusable = true
	var arg := OS.get_cmdline_user_args()
	var v := SubViewport.new()
	v.size = Vector2i(1800, 1100)
	v.own_world_3d = true
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(v)
	Guete.stelle(Guete.VORLAGEN["hoch"][1], v)
	var bild := Kartenbild.fuer(Karte.lade("rom"))
	v.add_child(bild)
	var c := Camera3D.new()
	c.fov = 30
	bild.add_child(c)
	c.make_current()
	for id: String in (arg.slice(1) if arg.size() > 1 else PackedStringArray(Figur.GESTALTEN.keys())):
		var alle := []
		for i in 3:
			var f := Figur.new(Figur.FARBEN[["blau", "rot", "gelb"][i]], true, i == 0, id)
			bild.add_child(f)
			var s := Spieler.new(0)
			s.neu(Vector3((i - 1) * 1.1, 30.0, 0), [PI + 0.5, 0.4, PI - 0.9][i])
			s.ruesten(["wolf", "gams", "wiesel"][i])
			f.zeige(s, 0.016)
			alle.append(f)
		for q: Array in [["ganz", Vector3(0, 31.2, 4.4), Vector3(0, 30.95, 0)], ["kopf", Vector3(-1.45, 31.75, 1.25), Vector3(-1.1, 31.5, 0)]]:
			c.position = q[1]
			c.look_at(q[2])
			for k in 8:
				await process_frame
			v.get_texture().get_image().save_jpg("%s/%s_%s.jpg" % [arg[0], id, q[0]], 0.92)
		for f: Node in alle:
			f.queue_free()
	quit()
