extends Node
## Treffen Mausklicks die Schrift auf der schrägen Steintafel, auch bei fester Auflösung? Kommen Tasten im Namensfeld an? HOME=<leerer Ordner> Godot --resolution 1600x1000 --path . res://tests/klick.tscn

func _ready() -> void:
	get_window().unfocusable = true
	var main: Node = load("res://main.tscn").instantiate()
	add_child(main)
	await main.bereit
	var gut := true
	for z: int in [720, 600, 0]:
		main.schaerfe.stelle(z, false)
		main.menue.grafik(main.menue.haupt)
		for i in 5:
			await get_tree().process_frame
		for text: String in ["Fest 60", "Maximal"]:
			var b: Button = main.menue.find_children("*", "Button", true, false).filter(func(x: Button) -> bool: return x.text == text and x.is_visible_in_tree() and not x.is_queued_for_deletion())[0]
			var ort := _ort(main, b)
			main.einst.zeilen = z
			await _klicke(ort)
			var ok: bool = main.einst.fest60 == (text == "Fest 60")
			gut = gut and ok
			print("%d Zeilen, %s bei %s, Bild %s: %s" % [z, text, ort.round(), get_window().get_visible_rect().size, "trifft" if ok else "FALSCH"])
	main.menue.spielen()
	for i in 5:
		await get_tree().process_frame
	var feld: LineEdit = main.menue._seite.find_children("*", "LineEdit", true, false)[0]
	feld.text = ""
	await _klicke(_ort(main, feld))
	for z: String in "Ada":
		var t := InputEventKey.new()
		t.unicode = z.unicode_at(0)
		t.keycode = OS.find_keycode_from_string(z)
		t.pressed = true
		Input.parse_input_event(t)
		await get_tree().process_frame
	print("Namensfeld: „%s“, gespeichert „%s“" % [feld.text, main.einst.name])
	gut = gut and main.einst.name == "Ada"
	print("OK" if gut else "FEHLER")
	main.beende()


## Wo etwas von der Menüseite auf dem Bildschirm liegt
func _ort(main: Node, c: Control) -> Vector2:
	var s: Stele = main.menue.stele
	var r := c.get_global_rect()
	return get_window().get_final_transform() * s.get_global_transform_with_canvas() * s.auf_bild(r.position + r.size * Vector2(0.85, 0.5))


func _klicke(ort: Vector2) -> void:
	for an in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = an
		e.position = ort
		e.global_position = ort
		Input.parse_input_event(e)
		await get_tree().process_frame
		await get_tree().process_frame
