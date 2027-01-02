extends SceneTree
## Die Bosse der Belagerung neben einem gewöhnlichen Bot, unsichtbar gerechnet:
## Godot --resolution 320x200 --path . -s tests/boss_bild.gd -- <Ordner> [Karte]


func _init() -> void:
	_los()


func _los() -> void:
	await process_frame
	root.unfocusable = true
	var a := OS.get_cmdline_user_args()
	var v := SubViewport.new()
	v.size = Vector2i(1280, 720)
	v.own_world_3d = true
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(v)
	Guete.stelle(Guete.VORLAGEN["hoch"][1], v)
	var karte := Karte.lade(a[1] if a.size() > 1 else "toskana")
	var bild := Kartenbild.fuer(karte)
	v.add_child(bild)
	var sonne: Vector3 = (bild.find_children("*", "DirectionalLight3D", true, false)[0] as Node3D).global_basis.z
	var vor := -Vector3(sonne.x, 0, sonne.z).normalized()  # mit der Sonne im Rücken
	var quer := vor.cross(Vector3.UP)
	var mitte := Vector3.ZERO
	for p in Wegenetz.von(karte).punkte:  # ebener, freier Platz in der Sonne
		if range(-3, 4).all(func(i: int) -> bool:
			var o := p + vor * 5.0 + quer * i * 0.9
			return karte.hoechste(o.x, p.y + 0.1, o.z, 2.3) < 0.0 and absf(karte.strahl(o + Vector3.UP, Vector3.DOWN, 9.0)["t"] - 1.0) < 0.05 and karte.frei(p + Vector3.UP * 0.5, o + Vector3.UP * 0.3) and karte.strahl(o + Vector3.UP, sonne, 60.0)["t"] >= 60.0):
			mitte = p
			break
	var c := Camera3D.new()
	c.fov = 40
	v.add_child(c)
	c.make_current()
	c.position = mitte + Vector3(0, 1.5, 0)
	c.look_at(mitte + vor * 5.0 + Vector3(0, 1.05, 0))
	var wer: Array[Figur] = []
	var stand: Array[Spieler] = []
	for i in 4:
		var s := Spieler.new(1)
		var b: Dictionary = {} if i == 3 else Belagerung.BOSSE[i]
		s.neu(mitte + vor * 5.0 + quer * (i - 1.5) * 1.25, atan2(vor.x, vor.z) + (0.9 if i == 1 else 0.3))
		s.groesse = 1.0
		if b:
			s.groesse = Belagerung.BOSS_GROSS
			s.ruesten(b["waffe"])
			s.anlegen = float(i == 1)
		var f := Figur.als_boss(b, Figur.FARBEN["orange"]) if b else Figur.new(Figur.FARBEN["orange"], true, "caesar")
		v.add_child(f)
		wer.append(f)
		stand.append(s)
	for n in 40:
		for i in 4:
			wer[i].zeige(stand[i], 0.017)
	await _knipse(v, a[0] + "/bosse.jpg")
	for i in 3:
		for k in 4:
			wer[k].visible = k == i
		c.position = stand[i].ort + Vector3(0, 1.45, 0) - vor * 2.9
		c.look_at(stand[i].ort + Vector3(0, 1.08, 0))
		await _knipse(v, "%s/%s.jpg" % [a[0], Belagerung.BOSSE[i]["id"]])
	wer[2].visible = false
	wer[0].visible = true
	c.position = stand[0].ort + Vector3(0, 1.45, 0) - vor * 2.9
	c.look_at(stand[0].ort + Vector3(0, 1.15, 0))
	stand[0].sprintet = true
	stand[0].tempo = -vor * 6.0
	for t: float in [0.12, 0.2, 0.3]:
		wer[0]._hieb = t
		wer[0].zeige(stand[0], 0.0)
		await _knipse(v, "%s/hieb_%d.jpg" % [a[0], roundi(t * 100)])
	quit()


func _knipse(v: SubViewport, datei: String) -> void:
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	v.get_texture().get_image().save_jpg(datei, 0.92)
