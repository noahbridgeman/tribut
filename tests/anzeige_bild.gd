extends SceneTree
## Bilder der Anzeige im Spiel über einem fertigen Bild einer Karte, unsichtbar gerechnet.
## Godot --resolution 320x200 --path . -s tests/anzeige_bild.gd -- <Ordner> <Hintergrund.jpg> [Höhe]

var _v := SubViewport.new()
var _a: Anzeige
var _s: Spieler
var _ordner := ""


func _init() -> void:
	_los()


func _los() -> void:
	await process_frame
	root.unfocusable = true
	var arg := OS.get_cmdline_user_args()
	_ordner = arg[0]
	var hoch := int(arg[2]) if arg.size() > 2 else 1890
	_v.size = Vector2i(hoch * 16 / 10, hoch)
	_v.disable_3d = true
	_v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_v)
	var grund := TextureRect.new()
	grund.texture = ImageTexture.create_from_image(Image.load_from_file(arg[1]))
	grund.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	grund.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	grund.size = _v.size
	_v.add_child(grund)
	var f := Control.new()
	var k := minf(_v.size.x / 1280.0, _v.size.y / 720.0)
	f.scale = Vector2(k, k)
	f.size = Vector2(_v.size) / k
	_v.oversampling_override = k
	_v.add_child(f)
	_a = Anzeige.new()
	f.add_child(_a)
	var d := Duell.new(Karte.lade("rom"))
	d.beginne()
	d.phase = Duell.KAMPF
	_s = d.spieler[0]
	_a.duell = d
	_a.spieler = _s
	_a.uhr = "1:07"
	_a.bis = "bis 5"
	_a.punkte = [2, 4]
	_a._punkte_alt = [2, 4]
	_s.stufen.assign([1, 0, 2])
	d.spieler[1].stufen.assign([3, 5, 1])
	_ruesten("wolf")
	_s.munition = 23
	await _bild("kampf")
	_s.leben = 21.0
	_s.max_leben = 74.0
	_a._rest_leben = 52.0
	_ruesten("falke")
	_s.munition = 2
	_s.rauch = 0
	_s.haken_t = Werte.HAKEN_LADEN * 0.4
	_a.selbst_geortet = true
	_a.serie = "Best of 3\n1 : 0"
	_a.uhr = "Runde 12"
	_a.wunde(20, Vector3(1, 0, 0))
	_a.text("Getötet", "Hektor wählt", 9.0)
	await _bild("getoetet")
	_a.leere()
	_a.serie = ""
	for hp: float in [300.0, 120.0]:
		_s.max_leben = 300.0
		_s.leben = hp
		_a._rest_leben = 300.0
		await _bild("viel_leben_%d" % hp)
	_s.leben = 100.0
	_s.max_leben = 100.0
	d.regeln.modus = Regeln.ARENA
	_ruesten("marder")
	_a.text("Los", "", 9.0)
	await _bild("arena")
	_a.text("", "", 0.0)
	_ruesten("uhu")
	_a.punkte = [10, 9]
	await _bild("bolzen")
	_a.kino = "Killcam"
	_a.kill_marke(true)
	await _bild("killcam")
	_a.kino = ""
	_a.spieler = null
	d.regeln.modus = Regeln.KLASSISCH
	var w := Wahl.new()
	f.add_child(w)
	await w.nimm_bilder_auf()
	d.uhr = 8.4
	for fall in 2:
		d.opfer = 1
		d.reihe = 1
		d.phase = Duell.ENTHUELLT if fall == 1 else Duell.WAHL
		w.zeige(d, fall == 0, "Was verliert Hektor?")
		w._t = 2.0
		if fall == 1:
			w.enthuelle("Hektor verliert Leben")
		await _bild("wahl_%d" % fall)
	w.hide()
	var ww := Waffenwahl.new()
	ww.bilder = w.bilder
	f.add_child(ww)
	d.regeln.modus = Regeln.ARENA
	d.verbraucht = [38, 0]
	ww.zeige(d, 0, "Hektor")
	await _bild("waffenwahl")
	ww.hide()
	quit()


func _ruesten(id: String) -> void:
	_s.ruesten(id)


func _bild(n: String) -> void:
	_s.lebt = true
	for i in 20:
		await process_frame
	RenderingServer.force_draw(false)
	_v.get_texture().get_image().save_jpg("%s/a_%s.jpg" % [_ordner, n], 0.93)
