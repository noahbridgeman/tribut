extends Node
## Bilder von Lobby und Anzeige bei 2 gegen 2, ohne Welt dahinter.
## Godot --resolution 1280x720 --path . res://tests/team_bild.tscn -- <Ordner>


func _ready() -> void:
	var root := get_window()
	await get_tree().process_frame
	root.disable_3d = true
	var ordner := OS.get_cmdline_user_args()[0]
	var grund := ColorRect.new()
	grund.color = Color(0.52, 0.55, 0.45)
	grund.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(grund)
	var m := Menue.new(Einstellungen.new())
	root.add_child(m)
	m.online()
	await _bild(ordner + "/online.png")
	m.gegen_bot()
	await _bild(ordner + "/bot.png")
	var sitze: Array[Dictionary] = [{"name": "Noah"}, {"name": "Hektor"}, {}, {"name": "Helena"}]
	m.zeige_code("K7PQ", false)
	m.lobby(sitze, 0)
	await _bild(ordner + "/lobby_host.png")
	m.lobby(sitze, 1)
	await _bild(ordner + "/lobby_gast.png")
	m.hide()
	var k := Camera3D.new()
	root.add_child(k)
	var a := Anzeige.new()
	root.add_child(a)
	var d := Duell.new(Karte.lade("rom"), 4)
	d.beginne()
	d.phase = Duell.KAMPF
	k.look_at_from_position(d.spieler[2].ort + Vector3(6, 2, 2), d.spieler[2].ort)
	a.namen = ["Noah", "Hektor", "Paris", "Helena"]
	a.kamera = k
	a.duell = d
	a.spieler = d.spieler[0]
	a.spieler.ruesten("wolf")
	a.uhr = "1:07"
	a.bis = "bis 5"
	a.punkte = [2, 4]
	d.spieler[3].lebt = false
	await _bild(ordner + "/spiel.png")
	d.spieler[0].lebt = false
	a.zuschau = "Paris"
	await _bild(ordner + "/zuschauen.png")
	get_tree().quit()


func _bild(datei: String) -> void:
	for i in 12:
		await get_tree().process_frame
	RenderingServer.force_draw(false)
	get_window().get_texture().get_image().save_png(datei)
