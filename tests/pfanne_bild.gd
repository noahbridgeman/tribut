extends SceneTree
## Der Pfannenhieb als Bildfolge mit 60 Bildern je Sekunde, aus der Ego-Sicht und von außen, unsichtbar gerechnet:
## Godot --resolution 320x200 --path . -s tests/pfanne_bild.gd -- <Ordner> <ego|vorn|seite> [erstes Bild] [Schritt] [letztes Bild] [Breite]

const VORLAUF := 12  # so viele Bilder in Ruhe, dann alle 46 Bilder ein Hieb


func _init() -> void:
	Engine.time_scale = 0.0  # Wolken und Flammen stehen, sonst flackern Teile, die getrennt gerechnet wurden
	_los()


func _los() -> void:
	await process_frame
	root.unfocusable = true
	var arg := OS.get_cmdline_user_args()
	var ego := arg[1] == "ego"
	var von := int(arg[2]) if arg.size() > 2 else 0
	var schritt := int(arg[3]) if arg.size() > 3 else 1
	var bis := int(arg[4]) if arg.size() > 4 else 103
	var breite := int(arg[5]) if arg.size() > 5 else 960
	var v := SubViewport.new()
	v.size = Vector2i(breite, breite * 9 / 16)
	v.own_world_3d = true
	v.render_target_update_mode = SubViewport.UPDATE_DISABLED
	root.add_child(v)
	Guete.stelle(Guete.VORLAGEN["hoch"][1], v)
	v.add_child(Kartenbild.fuer(Karte.lade("rom")))
	var s := Spieler.new(0)
	s.neu(Vector3(-15, 0, 9), -1.2)
	s.ruesten("karpfen")
	var g := Spieler.new(1)
	g.ruesten("karpfen")
	var vor := Vector3(-sin(s.yaw), 0, -cos(s.yaw))
	g.neu(s.ort + vor * (2.3 if ego else 2.9), s.yaw + PI - (0.0 if ego else 0.3 if arg[1] == "vorn" else -1.35))
	g.ruesten("karpfen")
	var feind := Figur.new(Figur.FARBEN["rot"], true, "caesar")
	v.add_child(feind)
	var sicht := Sicht.new()
	var c := Camera3D.new()
	c.fov = 46
	v.add_child(sicht)
	v.add_child(c)
	sicht.setze("hoplit", Figur.FARBEN["blau"])
	sicht.zeige_waffe(ego)
	(sicht if ego else c).make_current()
	c.position = s.ort + Vector3(0, 1.5, 0)
	c.look_at(g.ort + Vector3(0, 1.1, 0))
	for n in 60:
		sicht.zeige(s, 1.0 / 60.0, Vector2.ZERO)
		feind.zeige(g, 1.0 / 60.0)
	for n in bis + 1:
		if n >= VORLAUF and (n - VORLAUF) % 46 == 0 and n < VORLAUF + 92:
			if ego:
				sicht.hieb()
			else:
				feind.hieb()
		if ego:
			sicht.zeige(s, 1.0 / 60.0, Vector2.ZERO)
		feind.zeige(g, 1.0 / 60.0)
		sicht.modell.visible = ego
		sicht.arme.visible = ego
		if n < von or (n - von) % schritt:
			continue
		v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		for k in 2:
			await process_frame
		v.get_texture().get_image().save_jpg("%s/%s_%03d.jpg" % [arg[0], arg[1], n], 0.93)
		v.render_target_update_mode = SubViewport.UPDATE_DISABLED
	quit()
