extends SceneTree
## Das Gladiatorenschild aus der Ego-Sicht und von außen, unsichtbar gerechnet:
## Godot --resolution 320x200 --path . -s tests/schild_bild.gd -- <Ordner>

const POSEN := ["steht", "rennt", "stoesst", "wirft", "duckt"]


func _init() -> void:
	_los()


func _stelle(s: Spieler, wie: String) -> void:
	s.anlegen = 0.0 if wie in ["rennt", "wirft"] else 1.0
	s.sprintet = wie == "rennt"
	s.hebt = float(s.sprintet)
	s.duck = float(wie == "duckt")
	s.holt_aus = Werte.GRANATE if wie == "wirft" else 0
	s.tempo = Vector3(-sin(s.yaw), 0, -cos(s.yaw)) * (5.8 if s.sprintet else 0.0)


func _los() -> void:
	await process_frame
	root.unfocusable = true
	var ordner := OS.get_cmdline_user_args()[0]
	var v := SubViewport.new()
	v.size = Vector2i(1280, 720)
	v.own_world_3d = true
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(v)
	Guete.stelle(Guete.VORLAGEN["hoch"][1], v, int(OS.get_environment("LOOK")))
	v.add_child(Kartenbild.fuer(Karte.lade("rom")))
	var sicht := Sicht.new()
	v.add_child(sicht)
	sicht.make_current()
	sicht.setze("hoplit", Figur.FARBEN["blau"])
	var feind := Figur.new(Figur.FARBEN["rot"], true, "caesar")
	v.add_child(feind)
	var c := Camera3D.new()
	c.fov = 42
	v.add_child(c)
	for wie: String in POSEN:
		var s := Spieler.new(0)
		s.neu(Vector3(-15, 0, 9), -1.2)
		s.ruesten("igel")
		_stelle(s, wie)
		var g := Spieler.new(1)
		g.neu(s.ort + Vector3(-sin(s.yaw), 0, -cos(s.yaw)) * 5.0, s.yaw + PI)
		g.ruesten("igel")
		g.duck = s.duck
		_stelle(g, wie)
		sicht.zeige_waffe(true)
		sicht.make_current()
		for n in 40:
			sicht.zeige(s, 0.03, Vector2.ZERO)
			feind.zeige(g, 0.017)
		if wie == "stoesst":
			sicht.hieb()
			feind.hieb()
			sicht.zeige(s, 0.12, Vector2.ZERO)
			feind.zeige(g, 0.12)
		await _knipse(v, "%s/ego_%s.jpg" % [ordner, wie])
		sicht.zeige_waffe(false)
		c.make_current()
		c.position = s.ort + Vector3(0, 1.4, 0)
		g.ort = s.ort + Vector3(-sin(s.yaw), 0, -cos(s.yaw)) * 3.4
		for q: Array in [["vorn", 0.35], ["links", 1.35], ["hinten", 2.7]]:
			g.yaw = s.yaw + PI - q[1]
			feind.zeige(g, 0.0)
			c.look_at(g.ort + Vector3(0, 0.95, 0))
			await _knipse(v, "%s/figur_%s_%s.jpg" % [ordner, wie, q[0]])
	quit()


func _knipse(v: SubViewport, datei: String) -> void:
	for n in 5:
		await process_frame
	v.get_texture().get_image().save_jpg(datei, 0.9)
