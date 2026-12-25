extends SceneTree
## Die Waffe in der eigenen Hand, unsichtbar gerechnet: aus der Hüfte, beim Laden und angelegt, in einem Bild.
## Godot --resolution 320x200 --path . -s tests/hand.gd -- <Datei> <Waffe> …


func _init() -> void:
	_los()


func _los() -> void:
	await process_frame
	root.unfocusable = true
	var arg := OS.get_cmdline_user_args()
	var v := SubViewport.new()
	v.size = Vector2i(960, 540)
	v.own_world_3d = true
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(v)
	Guete.stelle(Guete.VORLAGEN["hoch"][1], v, int(OS.get_environment("LOOK")))
	v.add_child(Kartenbild.fuer(Karte.lade("rom")))
	var sicht := Sicht.new()
	v.add_child(sicht)
	sicht.make_current()
	sicht.arme.setze("hoplit", Figur.FARBEN["blau"])
	var waffen := arg.slice(1)
	var blatt := Image.create(960 * 3, 540 * waffen.size(), false, Image.FORMAT_RGB8)
	for i in waffen.size():
		var s := Spieler.new(0)
		s.neu(Vector3(-15, 0, 9), -1.2)
		s.ruesten(waffen[i])
		for k in 3:
			s.will_zielen = k == 2
			s.anlegen = 1.0 if k == 2 else 0.0
			s.laden = s.laden_dauer * 0.55 if k == 1 else 0.0
			for n in 50:
				sicht.zeige(s, 0.03, Vector2.ZERO)
			for n in 5:
				await process_frame
			var b := v.get_texture().get_image()
			b.convert(Image.FORMAT_RGB8)
			blatt.blit_rect(b, Rect2i(0, 0, 960, 540), Vector2i(960 * k, 540 * i))
	blatt.save_jpg(arg[0], 0.9)
	quit()
